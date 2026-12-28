-- Where recipes are met, each read when the game opens it: vendors, trainers, the auction house, loot, quest rewards
-- (the quest window's and the log's) and the bags; and what the character knows, from the professions window and the spellbook. Every read writes only
-- the addon's own table, through the model, and one visit makes at most one chat line.
local _, ns = ...

local Scan = {}
ns.Scan = Scan

local Game = ns.Game
local EMPTY = {}

-- Every handler waits for the model: events that fire while the game loads, before PLAYER_LOGIN makes it
-- (SKILL_LINES_CHANGED, BAG_UPDATE_DELAYED), or after the saved data was refused, change nothing. Scan.AtLogin reads
-- what the first ones would have.
local function on(event, fn)
    ns.On(event, function(...)
        if ns.book then
            fn(...)
        end
    end)
end

-- (each key's wrapper made once: the events come again and again. Kept by its key, not by its function: two callers
-- gave a function made anew at each event, each kept with its wrapper for the session, 230 bytes a skill point
-- gained or a spell learned: the review of 2026-12-21)
local wrappers, asked = {}, {}
local function later(key, fn)
    asked[key] = fn
    local wrapper = wrappers[key]
    if not wrapper then
        wrapper = function()
            if ns.book then
                asked[key]()
            end
        end
        wrappers[key] = wrapper
    end
    ns.Later(key, wrapper)
end

-- How each trainer recipe was recognised this session, for the API check: by the tooltip's spell, by the item it
-- makes, by its name, or not at all.
Scan.trainerStats = { tooltip = 0, product = 0, name = 0, other = 0, none = 0 }
-- The auction house: when the addon's own query went out, and whether results came after it. queued: another query
-- was going when it left (Auctionator's scans), so the game holds it and answers when it will. waited: how long the
-- house stayed open after it, noted when it closes with no answer yet.
Scan.ah = { queried = nil, answered = nil, refused = nil, queued = nil, waited = nil }
-- A query the game was free to take, still unanswered after the house stayed open this long, is one it didn't answer.
-- Closed sooner, nothing can be said: the answer was still due (the API check called that "no answer" before).
Scan.ANSWER_WAIT = 15

local function changed()
    ns.book:Invalidate()
    ns.Changed()
end

-- Notes a sighting; a new one this character doesn't know joins the visit's chat line and sound.
local function note(visit, spell, s)
    local m = ns.book
    local isNew, what = m:Note(spell, s, time())
    if isNew and visit and not m:Knows(m.me, spell) then
        visit:Add(spell, what, s)
    end
    return isNew
end

-- Who the unit is, by its NPC number, its name kept. Where the game hides a unit's identity (ns.Plain: a dungeon, a
-- battleground), nobody: the sighting is still noted, without its NPC.
local function npcOf(unit)
    local npc = Game.NPCFromGUID(ns.Plain(UnitGUID(unit)))
    if npc then
        ns.DB.SetName(ns.db, "npc", npc, (ns.Plain(UnitName(unit))))
    end
    return npc
end

-- ---------- Vendors ----------

-- What the vendor asks for slot i (Ikar, 2026-11-10: "store the cost"): the money, in copper, and each token or item
-- of an extended cost, { n, item or currency, tex }, as the merchant window reads them.
-- info: the game's answer for the slot, read once by the caller (it makes a table at each call), or nil.
function Scan.MerchantPrice(i, info)
    info = info or ns.Call(C_MerchantFrame and C_MerchantFrame.GetItemInfo, i)
    if type(info) ~= "table" then
        return nil, nil
    end
    local costs
    if info.hasExtendedCost then
        for c = 1, ns.Call(GetMerchantItemCostInfo, i) or 0 do
            local tex, n, link = ns.Call(GetMerchantItemCostItem, i, c)
            if type(n) == "number" and n > 0 then
                local currency = type(link) == "string" and tonumber(link:match("currency:(%d+)"))
                costs = costs or {}
                costs[#costs + 1] = { n = n, item = not currency and Game.ItemFromLink(link) or nil, currency = currency,
                    tex = type(tex) == "number" and tex or nil }
            end
        end
    end
    return (type(info.price) == "number" and info.price > 0) and info.price or nil, costs
end

-- How many the vendor has left of slot i, as the game gives it (numAvailable): -1 when there's no limit, else the
-- count, 0 once sold out. Ikar, 2026-11-13: "we should store the full information when visiting"; the notebook keeps
-- the highest seen at each vendor (Model's Note).
function Scan.MerchantStock(i, info)
    info = info or ns.Call(C_MerchantFrame and C_MerchantFrame.GetItemInfo, i)
    local n = type(info) == "table" and info.numAvailable
    if ns.Finite(n) and n >= -1 then
        return math.floor(n)
    end
end

local merchant
local function scanMerchant()
    if not merchant then
        return
    end
    local any = false
    for i = 1, GetMerchantNumItems() or 0 do
        local item = GetMerchantItemID(i)
        local spell = item and ns.RECIPE_ITEMS[item]
        if spell then
            local info = ns.Call(C_MerchantFrame and C_MerchantFrame.GetItemInfo, i)
            local cost, costs = Scan.MerchantPrice(i, info)
            any = note(merchant.visit, spell, { k = "vendor", npc = merchant.npc, map = merchant.map, x = merchant.x, y = merchant.y,
                item = item, cost = cost, costs = costs, stock = Scan.MerchantStock(i, info) }) or any
        elseif item and Game.UnknownRecipe(item) then
            Game.unknownRecipeItems[item] = true
        end
    end
    if any then
        changed()
    end
end

on("MERCHANT_SHOW", function()
    local npc = npcOf("npc")
    ns.DB.Visit(ns.db, npc, Game.Key(), time())
    local map, x, y = Game.Spot()
    merchant = { npc = npc, map = map, x = x, y = y }
    merchant.visit = ns.Chat.Visit({ k = "vendor", npc = npc, map = map })
    scanMerchant()
end)
on("MERCHANT_UPDATE", function()
    later("merchant", scanMerchant)
end)
on("MERCHANT_CLOSED", function()
    if merchant then
        merchant.visit:Flush()
    end
    merchant = nil
end)

-- ---------- Trainers ----------

local function bySpellName(name, skill)
    local folded = ns.Fold(name)
    local found
    for spell, row in pairs(ns.RECIPES) do
        if (not skill or row[1] == skill) and ns.Fold(ns.book.game:SpellName(spell)) == folded then
            if found then
                return nil -- two recipes share the name: no guess
            end
            found = spell
        end
    end
    return found
end

-- The trainer's profession, by the skill its recipes require: the name the game gives in GetTrainerServiceSkillReq.
local function skillByName(name)
    if not name then
        return nil
    end
    local folded = ns.Fold(name)
    for skill in pairs(ns.PROFESSION_ICONS) do
        if ns.Fold(Game.ProfName(skill)) == folded then
            return skill
        end
    end
end

-- A trainer service's recipe spell: the tooltip's spell first, then the one recipe that makes its item, then its
-- name among the trainer's profession's recipes.
function Scan.TrainerSpell(i, name, skill)
    local data = ns.Call(C_TooltipInfo and C_TooltipInfo.GetTrainerService, i)
    local id = data and ns.Plain(data.id)
    if type(id) == "number" then
        -- A spell that isn't a recipe: the profession's next rank, a gathering skill.
        return ns.RECIPES[id] and id or nil, ns.RECIPES[id] and "tooltip" or "other"
    end
    local item = Game.ItemFromLink(ns.Call(GetTrainerServiceItemLink, i))
    local makers = item and ns.book:SpellsMaking(item)
    if makers then
        local fit = {}
        for _, spell in ipairs(makers) do
            if not skill or ns.RECIPES[spell][1] == skill then
                fit[#fit + 1] = spell
            end
        end
        if #fit == 1 then
            return fit[1], "product"
        end
    end
    local spell = name and bySpellName(name, skill)
    if spell then
        return spell, "name"
    end
    return nil, "none"
end

local trainer
local function scanTrainer()
    if not trainer or (IsTradeskillTrainer and not IsTradeskillTrainer()) then
        return
    end
    local c = Game.Record(ns.db)
    local any = false
    for i = 1, GetNumTrainerServices() or 0 do
        local name, _, kind = GetTrainerServiceInfo(i)
        if name and kind ~= "header" and not trainer.done[i .. name] then
            trainer.done[i .. name] = true
            local skillName, rank = GetTrainerServiceSkillReq(i)
            local skill = skillByName(skillName)
            local spell, how = Scan.TrainerSpell(i, name, skill)
            Scan.trainerStats[how] = Scan.trainerStats[how] + 1
            if spell then
                if type(rank) == "number" and rank > 0 and ns.db.reqs[spell] ~= rank then
                    ns.db.reqs[spell] = rank
                    any = true
                end
                if kind == "used" and c then
                    any = Game.SetKnown(c, spell, true) or any
                end
                -- What the trainer asks, in copper, as its window reads it (Ikar, 2026-11-10). Nothing noted when free.
                local cost = ns.Call(GetTrainerServiceCost, i)
                cost = type(cost) == "number" and cost > 0 and cost or nil
                any = note(trainer.visit, spell, { k = "trainer", npc = trainer.npc, map = trainer.map, x = trainer.x, y = trainer.y,
                    cost = cost }) or any
            end
        end
    end
    if any then
        changed()
    end
end

on("TRAINER_SHOW", function()
    local npc = npcOf("npc")
    local map, x, y = Game.Spot()
    trainer = { npc = npc, map = map, x = x, y = y, done = {} }
    trainer.visit = ns.Chat.Visit({ k = "trainer", npc = npc, map = map })
    scanTrainer()
end)
on("TRAINER_UPDATE", function()
    later("trainer", scanTrainer)
end)
on("TRAINER_CLOSED", function()
    if trainer then
        trainer.visit:Flush()
    end
    trainer = nil
end)

-- ---------- The auction house ----------

-- The rows the house lists: a search's first page comes whole (AUCTION_HOUSE_BROWSE_RESULTS_UPDATED, the list read
-- then), each page after it as the rows it adds, which its event carries (AUCTION_HOUSE_BROWSE_RESULTS_ADDED, as
-- Blizzard's own list takes them). Reading the whole list again for every page made a long search, such as
-- Auctionator's scans, cost the square of its length.
local ah
local function readBrowse(results)
    if not (ah and type(results) == "table") then
        return
    end
    if Scan.ah.queried and not Scan.ah.answered then
        Scan.ah.answered = time()
    end
    local any = false
    for _, r in ipairs(results) do
        local item = type(r) == "table" and r.itemKey and r.itemKey.itemID
        local spell = item and ns.RECIPE_ITEMS[item]
        if spell then
            any = note(ah.visit, spell, { k = "ah", item = item }) or any
        end
    end
    if any then
        changed()
    end
end
local function browseList()
    return ns.Call(C_AuctionHouse and C_AuctionHouse.GetBrowseResults)
end

-- A search on the whole Recipes category, sent only by a click on the addon's button. It was sent by itself when the
-- house opened (the ruling of 2026-11-09), and replaced whatever the player was looking at, their own searches
-- included. Ikar, 2026-11-10: "it should never take control over the user". Like the game's own search button, it
-- doesn't wait for the game's throttle: the game queues it.
function Scan.QueryAuctions()
    local AH = C_AuctionHouse
    if not (AH and AH.SendBrowseQuery and Enum.ItemClass) then
        return false
    end
    local sorts = {}
    if Enum.AuctionHouseSortOrder then
        sorts[1] = { sortOrder = Enum.AuctionHouseSortOrder.Name, reverseSort = false }
    end
    local free = ns.Call(AH.IsThrottledMessageSystemReady)
    local ok, err = pcall(AH.SendBrowseQuery, { searchString = "", sorts = sorts, filters = {},
        itemClassFilters = { { classID = Enum.ItemClass.Recipe } } })
    Scan.ah.queried, Scan.ah.answered, Scan.ah.waited = time(), nil, nil
    Scan.ah.queued = free == false or nil
    if not ok then
        Scan.ah.refused = tostring(err)
    end
    return ok
end

-- Opening the house sends nothing. What the game lists, by the player's searches, Auctionator's scans or the addon's
-- button, is read as it comes, recipes and all.
on("AUCTION_HOUSE_SHOW", function()
    ah = { visit = ns.Chat.Visit({ k = "ah" }) }
end)
on("AUCTION_HOUSE_BROWSE_RESULTS_UPDATED", function()
    readBrowse(browseList())
end)
on("AUCTION_HOUSE_BROWSE_RESULTS_ADDED", function(_, added)
    -- The rows added, as the event gives them; were it ever to come without them, the list as before.
    readBrowse(type(added) == "table" and added or browseList())
end)
on("AUCTION_HOUSE_CLOSED", function()
    if ah then
        ah.visit:Flush()
    end
    ah = nil
    local a = Scan.ah
    if a.queried and not a.answered and not a.waited then
        a.waited = time() - a.queried
    end
end)

-- ---------- Loot ----------

-- The name of what was looted, when it is the target or under the pointer. A hidden GUID or name (ns.Plain) is no
-- match and no name: comparing one would be an error, and the drop lost with it.
local function sourceName(guid)
    for _, unit in ipairs({ "target", "mouseover" }) do
        if guid and ns.Plain(UnitGUID(unit)) == guid then
            return (ns.Plain(UnitName(unit)))
        end
    end
end

on("LOOT_READY", function()
    local map, x, y = Game.Spot()
    local visit
    local any = false
    for slot = 1, GetNumLootItems() or 0 do
        local item = Game.ItemFromLink(GetLootSlotLink(slot))
        local spell = item and ns.RECIPE_ITEMS[item]
        if spell then
            local guid = ns.Plain(ns.Call(GetLootSourceInfo, slot))
            local npc = Game.NPCFromGUID(guid)
            if npc then
                ns.DB.SetName(ns.db, "npc", npc, sourceName(guid))
            end
            visit = visit or ns.Chat.Visit({ k = "drop", npc = npc, map = map })
            any = note(visit, spell, { k = "drop", npc = npc, map = map, x = x, y = y, item = item }) or any
        end
    end
    if visit then
        visit:Flush()
    end
    if any then
        changed()
    end
end)

-- ---------- Quest rewards ----------

-- Each recipe among a quest's rewards, as the vendors' are: noted from place (k, q and where its giver stands), its
-- line and sound through the visit (Ikar, 2026-11-15: "same behaviour as the rest, sound, log line"). q: a quest of the
-- log, else the quest window's. Returns whether something was new, and whether every reward named its item: the game
-- may send a reward's data a moment later.
local function readRewards(place, visit, q)
    local any, whole = false, true
    for _, kind in ipairs({ "reward", "choice" }) do
        for i = 1, Game.QuestRewardCount(kind, q) do
            local item = Game.QuestItem(kind, i, q)
            whole = whole and item ~= nil
            local spell = item and ns.RECIPE_ITEMS[item]
            if spell then
                any = note(visit, spell, { k = "quest", q = place.q, npc = place.npc, map = place.map, x = place.x, y = place.y,
                    item = item }) or any
            end
        end
    end
    return any, whole
end

-- Who offers the quest in its window: a creature, by its NPC number, whose place is the quest's; an object, as a
-- wanted poster, whose place is too, with no number (an object's isn't an NPC's); or nobody to place: an item, a
-- party member's share.
local function giver()
    local unit = ns.Plain(UnitGUID("questnpc")) and "questnpc" or "npc"
    local kind = tostring(ns.Plain(UnitGUID(unit)) or ""):match("^(%a+)%-")
    if kind == "Creature" or kind == "Vehicle" then
        return npcOf(unit), true
    end
    return nil, kind == "GameObject"
end

-- The quest window's quest, from its offer (QUEST_DETAIL) or its turn-in (QUEST_COMPLETE) until it closes.
local offer

local function readOffer()
    if offer and readRewards(offer.place, offer.visit) then
        changed()
    end
end

local function closeOffer()
    if offer then
        offer.visit:Flush()
    end
    offer = nil
end

local function openOffer(turnIn)
    closeOffer()
    local q = ns.Call(GetQuestID)
    if not ns.DB.IsID(q) then
        return
    end
    ns.DB.SetName(ns.db, "quest", q, ns.Call(GetTitleText))
    local place = { q = q }
    -- The offer's place is its giver's. Not a turn-in's: the one who ends a quest is often another, so the giver and
    -- place noted at its offer stay.
    if not turnIn then
        local npc, placed = giver()
        if placed then
            place.npc = npc
            place.map, place.x, place.y = Game.Spot()
        end
    end
    offer = { place = place, visit = ns.Chat.Visit({ k = "quest", q = q, npc = place.npc, map = place.map }) }
    readOffer()
end

on("QUEST_DETAIL", function()
    openOffer(false)
end)
on("QUEST_COMPLETE", function()
    openOffer(true)
end)
-- A reward's data come after the window opened: Blizzard's quest window shows its rewards again then.
on("QUEST_ITEM_UPDATE", function()
    later("questoffer", readOffer)
end)
on("QUEST_FINISHED", closeOffer)

-- The quests of the log show their rewards there, offers never seen included: accepted before the addon, shared by a
-- party member, or taken without the quest window. Each is read until every reward named its item, at login and as
-- the log changes. Silently, but for a quest accepted this session: nothing said at login.
local logRead = {} -- questID -> true: every reward read
local accepted = {} -- questID -> true: accepted this session

-- Each row is known by its quest's ID (GetQuestIDForLogIndex, none for a header); only a quest not read whole yet
-- is read as GetInfo gives it, for its title: GetInfo makes a table of 27 fields at each call, and the log read
-- whole at each of its events made 42 KB of them for 25 quests (the profile of 2026-11-27).
local function readLog()
    local any = false
    for i = 1, ns.Call(C_QuestLog.GetNumQuestLogEntries) or 0 do
        local id = ns.Call(C_QuestLog.GetQuestIDForLogIndex, i)
        local info = id and id ~= 0 and not logRead[id] and ns.DB.IsID(id) and ns.Call(C_QuestLog.GetInfo, i)
        local q = type(info) == "table" and not info.isHeader and info.questID
        if ns.DB.IsID(q) and not logRead[q] then
            ns.DB.SetName(ns.db, "quest", q, info.title)
            local visit = accepted[q] and ns.Chat.Visit({ k = "quest", q = q }) or nil
            local new, whole = readRewards({ q = q }, visit, q)
            any = new or any
            logRead[q] = whole or nil
            if visit then
                visit:Flush()
            end
        end
    end
    if any then
        changed()
    end
end
Scan.ReadLog = readLog

on("QUEST_ACCEPTED", function(_, q)
    if ns.DB.IsID(q) then
        accepted[q] = true
    end
    later("questlog", readLog)
end)
on("QUEST_LOG_UPDATE", function()
    later("questlog", readLog)
end)

-- ---------- Bags and bank ----------

local bankOpen = false

local function readBags()
    local db = ns.db
    local any, counts = Game.ReadBags(db, false)
    if bankOpen then
        any = Game.ReadBags(db, true) or any
    end
    -- A recipe that arrived in the bags without being seen anywhere: mail, a trade, a crafted scroll. Where the player
    -- is, read for one alone (the game's position is a table).
    local map, x, y, placed
    for item in pairs(counts or EMPTY) do
        local spell = ns.RECIPE_ITEMS[item]
        if spell and not ns.book:Seen(spell) then
            if not placed then
                map, x, y = Game.Spot()
                placed = true
            end
            any = note(nil, spell, { k = "bags", map = map, x = x, y = y, item = item }) or any
        end
    end
    if any then
        changed()
    end
end
Scan.ReadBags = readBags

on("BAG_UPDATE_DELAYED", function()
    later("bags", readBags)
end)
on("BANKFRAME_OPENED", function()
    bankOpen = true
    later("bags", readBags)
end)
on("PLAYERBANKSLOTS_CHANGED", function()
    later("bags", readBags)
end)
on("BANKFRAME_CLOSED", function()
    bankOpen = false
end)

-- ---------- What the character knows ----------

local function readTradeSkill()
    if Game.ReadTradeSkill(ns.db) then
        changed()
    else
        ns.Changed()
    end
end
on("TRADE_SKILL_SHOW", function()
    later("tradeskill", readTradeSkill)
end)
on("TRADE_SKILL_LIST_UPDATE", function()
    later("tradeskill", readTradeSkill)
end)
on("TRADE_SKILL_DATA_SOURCE_CHANGED", function()
    later("tradeskill", readTradeSkill)
end)
on("NEW_RECIPE_LEARNED", function(_, spell)
    local c = Game.Record(ns.db)
    if c and ns.RECIPES[spell] and Game.SetKnown(c, spell, true) then
        changed()
    end
end)
-- The professions as the game lists them. A list empty while the character had professions may be the game not ready:
-- read once more a little later, and believed only if still empty then.
local recheckPending = false
local function readProfessions()
    local any, unsure = Game.ReadProfessions(ns.db)
    if unsure and not recheckPending then
        recheckPending = true
        C_Timer.After(Game.EMPTY_RECHECK, function()
            recheckPending = false
            ns.SafeCall(function()
                if ns.book and Game.ReadProfessions(ns.db, true) then
                    changed()
                end
            end)
        end)
    end
    return any
end
Scan.ReadProfessions = readProfessions

local function professionsChanged()
    if readProfessions() then
        changed()
    end
end
on("SKILL_LINES_CHANGED", function()
    later("professions", professionsChanged)
end)
local function spellsLearned()
    if Game.ReadKnownSpells(ns.db) then
        changed()
    end
end
on("LEARNED_SPELL_IN_SKILL_LINE", function()
    later("spells", spellsLearned)
end)

-- At login: the character's professions and bags at once, the spellbook a moment later, once it has loaded.
function Scan.AtLogin()
    readProfessions()
    readBags()
    readLog()
    C_Timer.After(3, function()
        ns.SafeCall(function()
            readProfessions()
            Game.ReadKnownSpells(ns.db)
            changed()
        end)
    end)
end
