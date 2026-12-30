-- The client as the model sees it (names, counts), and the current character as the addon keeps it: professions
-- and ranks, known recipes, recipe items in bags and bank. Everything here reads the game and writes only the
-- addon's own saved table.
local _, ns = ...

local Game = {}
ns.Game = Game

-- ---------- The model's game object ----------

local world = {}
Game.World = world

function world:SpellName(spell)
    return ns.Call(C_Spell and C_Spell.GetSpellName, spell)
end

-- Item names load on demand: asked once, the game fires GET_ITEM_INFO_RECEIVED and the addon redraws.
local asked = {}
function world:ItemName(item)
    local name = ns.Call(C_Item.GetItemNameByID, item)
    if not name and not asked[item] then
        asked[item] = true
        ns.Call(C_Item.RequestLoadItemDataByID, item)
    end
    return name
end

-- Bags and bank, as the professions window counts reagents.
function world:ItemCount(item)
    return ns.Call(C_Item.GetItemCount, item, true) or 0
end

-- A recipe's reagents as the game itself says them, { { item, count } } in the professions window's order: Blizzard
-- corrects them without a new build (26 of December 2026's are in no table of its), so the data may be behind. Learned
-- or not, its window open or not. nil where the game doesn't answer, or asks for something else than plain items: the
-- data's are read then.
function world:Reagents(spell)
    local s = ns.Call(C_TradeSkillUI and C_TradeSkillUI.GetRecipeSchematic, spell, false)
    local slots = type(s) == "table" and s.reagentSlotSchematics
    if type(slots) ~= "table" or #slots == 0 then
        return nil
    end
    local out = {}
    for _, slot in ipairs(slots) do
        if slot.reagentType == Enum.CraftingReagentType.Basic then
            local r = type(slot.reagents) == "table" and slot.reagents[1]
            local item, count = r and r.itemID, slot.quantityRequired
            if not (ns.DB.IsID(item) and ns.Finite(count) and count > 0) then
                return nil
            end
            out[#out + 1] = { item, count }
        elseif slot.required then
            return nil
        end
    end
    return #out > 0 and out or nil
end

-- Places as the world map names them (Ikar's principle: « Sombrivage », not « Sombrivage (Darkshore) »). Each read
-- once (the notebook's rows name their places at each drawing, a table of the game's each time).
local mapNames = {}
function world:MapName(map)
    local name = mapNames[map]
    if name == nil then
        local info = ns.Call(C_Map.GetMapInfo, map)
        name = info and info.name or false
        mapNames[map] = name
    end
    return name or nil
end

-- No function names an NPC from its number alone: the addon keeps the name the game gave when it was met.
function world:NPCName()
    return nil
end

function world:QuestName(id)
    local name = ns.Call(C_QuestLog.GetTitleForQuestID, id)
    return name ~= "" and name or nil
end

-- A category's name, once the game gives it (the professions window's profession's alone), kept: the notebook names
-- its categories at each drawing, a table of the game's each time.
local categoryNames = {}
function world:CategoryName(cat)
    local name = categoryNames[cat]
    if name then
        return name
    end
    local info = ns.Call(C_TradeSkillUI.GetCategoryInfo, cat)
    name = info and info.name ~= "" and info.name or nil
    categoryNames[cat] = name
    return name
end

-- ---------- Small readers ----------

-- A currency's name as the game gives it (« Faveur marchande », « Points d'honneur »), and its icon.
function Game.Currency(id)
    local info = ns.Call(C_CurrencyInfo and C_CurrencyInfo.GetCurrencyInfo, id)
    if info then
        return info.name ~= "" and info.name or nil, info.iconFileID
    end
end

-- The NPC number in a creature's GUID: "Creature-0-3110-0-47-1234-0000ABCDEF" gives 1234.
function Game.NPCFromGUID(guid)
    local kind, id = tostring(guid or ""):match("^(%a+)%-[^-]*%-[^-]*%-[^-]*%-[^-]*%-(%d+)")
    if kind == "Creature" or kind == "Vehicle" then
        return tonumber(id)
    end
end

function Game.ItemFromLink(link)
    return tonumber(tostring(link or ""):match("|Hitem:(%d+)"))
end

-- The sixth thing fn gives, which ns.Call doesn't reach.
local function sixth(fn, ...)
    if type(fn) ~= "function" then
        return nil
    end
    local ok, _, _, _, _, _, v = pcall(fn, ...)
    return ok and v or nil
end

-- A quest reward's item, kind "reward" or "choice": its number as Blizzard's quest window reads it (the sixth thing
-- GetQuestItemInfo gives), else its link's, which the game may not have made yet. With q, a quest of the log, read
-- with the log's own pair, as Blizzard's QuestUtils does; without, the quest window's.
function Game.QuestItem(kind, i, q)
    local item
    if q then
        item = sixth(kind == "reward" and GetQuestLogRewardInfo or GetQuestLogChoiceInfo, i, q)
    else
        item = sixth(GetQuestItemInfo, kind, i)
    end
    if ns.DB.IsID(item) then
        return item
    end
    if q then
        return Game.ItemFromLink(ns.Call(GetQuestLogItemLink, kind, i, q))
    end
    return Game.ItemFromLink(ns.Call(GetQuestItemLink, kind, i))
end

-- How many rewards of a kind the quest has: the log's quest q, or the quest window's.
function Game.QuestRewardCount(kind, q)
    local n
    if q then
        n = ns.Call(kind == "reward" and GetNumQuestLogRewards or GetNumQuestLogChoices, q)
    else
        n = ns.Call(kind == "reward" and GetNumQuestRewards or GetNumQuestChoices)
    end
    return ns.Finite(n) and n > 0 and math.floor(n) or 0
end

-- Where the player stands: the map's number and the position on it, from 0 to 1, rounded.
function Game.Spot()
    local map = ns.Call(C_Map.GetBestMapForUnit, "player")
    if not map then
        return nil
    end
    local pos = ns.Call(C_Map.GetPlayerMapPosition, map, "player")
    local x, y
    if pos and pos.GetXY then
        x, y = pos:GetXY()
    end
    if type(x) == "number" and type(y) == "number" and (x > 0 or y > 0) then
        return map, math.floor(x * 10000 + 0.5) / 10000, math.floor(y * 10000 + 0.5) / 10000
    end
    return map
end

function Game.Key()
    return UnitGUID("player")
end

-- A profession's name: the game's for this character's own, else the client's for that skill line, else the data's.
function Game.ProfName(skill)
    local info = ns.Call(C_TradeSkillUI.GetProfessionInfoBySkillLineID, skill)
    if info and info.professionName and info.professionName ~= "" then
        return info.professionName
    end
    local name = ns.Call(C_TradeSkillUI.GetTradeSkillDisplayName, skill)
    if name and name ~= "" then
        return name
    end
    local names = ns.PROFESSION_NAMES[ns.LOCALE] or ns.PROFESSION_NAMES.enUS
    return names[skill] or ("#" .. tostring(skill))
end

-- One of the addon's skill lines (the base professions' numbers, 185 for cooking): the number the game gave, its
-- parent's when it's an expansion's own line, or the profession's name. Lines that match none are noted for the API
-- check. 0 is the game's own "no profession" (the professions window, closed, answers it, and Blizzard's code reads
-- it so): nothing, and nothing to note.
Game.unknownSkillLines = {}
function Game.Skill(id, name)
    if id == 0 then
        id = nil
    end
    if id and ns.PROFESSION_ICONS[id] then
        return id
    end
    local info = id and ns.Call(C_TradeSkillUI.GetProfessionInfoBySkillLineID, id)
    local parent = info and info.parentProfessionID
    if parent and ns.PROFESSION_ICONS[parent] then
        return parent
    end
    if name and name ~= "" then
        local folded = ns.Fold(name)
        for _, names in pairs(ns.PROFESSION_NAMES) do
            for skill, n in pairs(names) do
                if ns.Fold(n) == folded then
                    return skill
                end
            end
        end
    end
    if id then
        Game.unknownSkillLines[id] = name or true
    end
end

function Game.ProfIcon(skill)
    return ns.PROFESSION_ICONS[skill] or 134400
end

-- ---------- The current character ----------

local function record(db)
    local key = Game.Key()
    if not key then
        return nil
    end
    local c = db.chars[key]
    if not c then
        c = { known = {}, bags = {}, bank = {}, profs = {}, maxRanks = {} }
        db.chars[key] = c
    end
    return c, key
end
Game.Record = record

-- Seconds before an empty list of professions, where some were noted, is read again to be believed.
Game.EMPTY_RECHECK = 10

-- Name and class, and the professions with their ranks, from the professions book's own functions. Returns whether
-- they changed, and true when the game listed no profession at all while the character had some: that can be the game
-- not ready yet, so nothing is given up then, and the caller reads again later with trustEmpty to believe it.
function Game.ReadProfessions(db, trustEmpty)
    local c = record(db)
    if not c then
        return false
    end
    c.name = UnitName("player") or c.name
    local _, classFile = UnitClass("player")
    c.class = classFile
    c.seen = time()
    local profs, maxes = {}, {}
    local unread, listed = 0, 0
    local list = { GetProfessions() }
    for i = 1, 6 do
        local index = list[i]
        if index then
            listed = listed + 1
            local name, _, rank, maxRank, _, _, line = GetProfessionInfo(index)
            local skillLine = Game.Skill(line, name)
            if skillLine and rank then
                profs[skillLine], maxes[skillLine] = rank, maxRank or 0
            else
                unread = unread + 1
            end
        end
    end
    -- Giving up a profession forgets its recipes, so a list that may be a misreading gives up none.
    if listed == 0 and next(c.profs) and not trustEmpty then
        return false, true
    end
    -- A profession listed but not recognised may be one the character had: then none is taken as given up.
    if unread > 0 then
        for skill, rank in pairs(c.profs) do
            if not profs[skill] then
                profs[skill], maxes[skill] = rank, c.maxRanks[skill] or 0
            end
        end
    end
    local changed = false
    for skill, rank in pairs(profs) do
        changed = changed or c.profs[skill] ~= rank
    end
    for skill in pairs(c.profs) do
        if not profs[skill] then
            changed = true
            -- A profession given up: what it knew is gone with it.
            for spell in pairs(c.known) do
                local row = ns.RECIPES[spell]
                if row and row[1] == skill then
                    c.known[spell] = nil
                end
            end
        end
    end
    c.profs, c.maxRanks = profs, maxes
    return changed
end

local function setKnown(c, spell, on)
    if (c.known[spell] == true) ~= on then
        c.known[spell] = on or nil
        return true
    end
    return false
end
Game.SetKnown = setKnown

-- Recipes of this character's professions the spellbook says it knows. Only adds: the professions window is the one
-- that can say a recipe isn't known.
function Game.ReadKnownSpells(db)
    local c = record(db)
    local isKnown = C_SpellBook and C_SpellBook.IsSpellKnown
    if not c or not isKnown then
        return false
    end
    local changed = false
    for spell, row in pairs(ns.RECIPES) do
        if c.profs[row[1]] and not c.known[spell] and ns.Call(isKnown, spell) then
            changed = setKnown(c, spell, true) or changed
        end
    end
    return changed
end

-- The professions window, when it shows this character's own profession: its learned recipes, and the category
-- the game files each under. It reads the list as Blizzard's own does (GetFilteredRecipeIDs, so the window's search
-- and filters apply): a recipe listed as not learned is taken off, one not listed is left as it was. Forever lists no
-- unlearned recipe: it hides them.
-- A recipe read whole this session and still known isn't read again (GetRecipeInfo makes a table of 42 fields, three
-- lists among them, at each call; the window's list comes again at each craft and each change of the bags while it
-- shows): its category doesn't change, and a recipe learned after comes with NEW_RECIPE_LEARNED (Scan). One no longer
-- known, its profession given up, is read again.
local recipeRead = {}
function Game.ReadTradeSkill(db)
    if not (C_TradeSkillUI and ns.Call(C_TradeSkillUI.IsTradeSkillReady)) or ns.Call(C_TradeSkillUI.IsTradeSkillLinked)
        or ns.Call(C_TradeSkillUI.IsTradeSkillGuild) or ns.Call(C_TradeSkillUI.IsNPCCrafting) then
        return false
    end
    local c = record(db)
    local ids = c and ns.Call(C_TradeSkillUI.GetFilteredRecipeIDs)
    if type(ids) ~= "table" then
        return false
    end
    local changed = false
    for _, id in ipairs(ids) do
        local info = not (recipeRead[id] and c.known[id]) and ns.Call(C_TradeSkillUI.GetRecipeInfo, id)
        recipeRead[id] = recipeRead[id] or info and true
        if info and ns.RECIPES[id] then
            changed = setKnown(c, id, info.learned == true) or changed
            local row = ns.RECIPES[id]
            local cat = info.categoryID
            if type(cat) == "number" and cat > 0 and cat ~= row[5] and ns.CATEGORIES[cat] then
                db.cats[id] = cat
            end
        end
    end
    return changed
end

-- The bags the game counts: backpack, bags and reagent bag; the bank's while it's open. Forever's bank is the tab bank
-- (Camelot's BankFrame.lua): this character's tabs are CharacterBankTab_1 and on. The account's tabs hold what every
-- character shares, so they'd show as one character's; they're left out, as is the keyring (-1 in this build).
-- (made once for each, the game's numbers staying as they are)
local bagLists = {}
local function bagIDs(bank)
    bank = bank == true
    if bagLists[bank] then
        return bagLists[bank]
    end
    local ids = {}
    local E = Enum and Enum.BagIndex
    if E then
        for name, id in pairs(E) do
            local isBank = name:find("^CharacterBankTab_%d+$") ~= nil
            local isBag = name == "Backpack" or name:find("^Bag_%d+$") ~= nil or name == "ReagentBag"
            if bank and isBank or not bank and isBag then
                ids[#ids + 1] = id
            end
        end
    elseif not bank then
        -- No enum: the backpack and its four bags. The bank's numbers aren't guessed (the old -1 is the keyring here).
        for i = 0, NUM_BAG_SLOTS or 4 do
            ids[#ids + 1] = i
        end
    end
    table.sort(ids)
    bagLists[bank] = ids
    return ids
end
Game.BagIDs = bagIDs

-- Counts the recipe items in the bags or the bank; returns the counts and the items whose tooltip says this
-- character knows them already (ITEM_SPELL_KNOWN), checked once per item a session, once its tooltip has loaded.
-- What a read makes is kept for the next (a loot makes one, BAG_UPDATE_DELAYED): the counts in the spare table of
-- their field, which takes the saved one's place when they changed (ReadBags), the two others emptied.
local knownChecked = {}
local spareCounts, knowing, unknowing = { bags = {}, bank = {} }, {}, {}
local function readContainers(bank)
    local counts, knows, unknownRecipes = wipe(spareCounts[bank and "bank" or "bags"]), wipe(knowing), wipe(unknowing)
    for _, bag in ipairs(bagIDs(bank)) do
        for slot = 1, ns.Call(C_Container.GetContainerNumSlots, bag) or 0 do
            local item = ns.Call(C_Container.GetContainerItemID, bag, slot)
            if item and ns.RECIPE_ITEMS[item] then
                local info = ns.Call(C_Container.GetContainerItemInfo, bag, slot)
                counts[item] = (counts[item] or 0) + (info and info.stackCount or 1)
                if not knownChecked[item] then
                    local data = ns.Call(C_TooltipInfo and C_TooltipInfo.GetBagItem, bag, slot)
                    -- Before the item's data has loaded the tooltip holds its name at most: asked again next time.
                    knownChecked[item] = data and data.lines and #data.lines > 1 or nil
                    for _, line in ipairs(data and data.lines or {}) do
                        if line.leftText == ITEM_SPELL_KNOWN then
                            knows[item] = true
                        end
                    end
                end
            elseif item and Game.UnknownRecipe(item) then
                unknownRecipes[item] = true
            end
        end
    end
    return counts, knows, unknownRecipes
end

local function sameCounts(a, b)
    for k, v in pairs(a) do
        if b[k] ~= v then
            return false
        end
    end
    for k in pairs(b) do
        if a[k] == nil then
            return false
        end
    end
    return true
end

-- Recipe items the data doesn't know, this session: a patch added recipes, so the data needs making again.
Game.unknownRecipeItems = {}

-- An item's class and subclass, GetItemInfoInstant's sixth and seventh values, read once an item: they never change.
-- (ns.Call gives back three: read through it, the class had always been nil, and no recipe the data lacks was ever
-- noted, at a vendor nor in the bags; Ikar 2026-11-27: "Yes, fix it".)
local classes, subclasses = {}, {}
function Game.ItemClass(item)
    local class = classes[item]
    if class == nil then
        local ok, _, _, _, _, _, classID, subclassID = pcall(C_Item and C_Item.GetItemInfoInstant, item)
        class = ok and classID or false
        classes[item], subclasses[item] = class, ok and subclassID or false
    end
    return class or nil, subclasses[item] or nil
end

-- A profession's recipe the data doesn't know: the game's recipe class, in a profession's subclass. Not a book
-- (subclass 0): this build's 900 books hold 8 of the data's recipes, the rest a class's or a pet's own (Item.csv,
-- 2026-11-27), so a book the data lacks says nothing of it. Nor one of the three that open a profession's next rank,
-- which the game files with its recipes: Expert Cookbook, Expert Fishing, Expert First Aid (the last in Ikar's bags had
-- the check ask for the data to be made again, 2026-12-29).
local RANK_BOOKS = { [16072] = true, [16083] = true, [16084] = true }
function Game.UnknownRecipe(item)
    local class, subclass = Game.ItemClass(item)
    return class ~= nil and class == (Enum and Enum.ItemClass and Enum.ItemClass.Recipe or 9) and subclass ~= nil
        and subclass ~= (Enum and Enum.ItemRecipeSubclass and Enum.ItemRecipeSubclass.Book or 0)
        and not ns.RECIPE_ITEMS[item] and not RANK_BOOKS[item]
end

-- Returns whether anything changed, and the recipe items now in the bags.
function Game.ReadBags(db, bank)
    local c = record(db)
    if not c then
        return false
    end
    local counts, knows, unknown = readContainers(bank)
    for item in pairs(unknown) do
        Game.unknownRecipeItems[item] = true
    end
    local changed = false
    local field = bank and "bank" or "bags"
    if not sameCounts(counts, c[field]) then
        -- (the saved table becomes the spare, filled at the next read)
        spareCounts[field] = type(c[field]) == "table" and c[field] or {}
        c[field] = counts
        changed = true
    end
    if bank then
        c.bankSeen = time()
    end
    for item in pairs(knows) do
        changed = setKnown(c, ns.RECIPE_ITEMS[item], true) or changed
    end
    return changed, counts
end

-- The profession the professions window shows, as one of the addon's skill lines: the base profession's number,
-- or its parent's when the window gives an expansion's own line.
-- Kept while the window shows the same profession: the game's two answers are tables, and the count lines, the
-- notebook's following and the API check ask at each update of the window's list. What changes the profession it
-- shows lets it go, first among each event's handlers (Game loads before them).
local openSkill -- the profession read, false for none, nil to read again
local function openSkillRead()
    local info = ns.Call(C_TradeSkillUI.GetBaseProfessionInfo)
    local skill = info and (Game.Skill(info.professionID, info.professionName) or Game.Skill(info.parentProfessionID,
        info.parentProfessionName))
    if skill then
        return skill
    end
    local child = ns.Call(C_TradeSkillUI.GetChildProfessionInfo)
    return child and (Game.Skill(child.parentProfessionID, child.parentProfessionName) or Game.Skill(child.professionID,
        child.professionName))
end
function Game.OpenSkill()
    if openSkill == nil then
        openSkill = openSkillRead() or false
    end
    return openSkill or nil
end
for _, event in ipairs({ "TRADE_SKILL_SHOW", "TRADE_SKILL_DATA_SOURCE_CHANGED", "TRADE_SKILL_CLOSE",
    "SKILL_LINES_CHANGED" }) do
    ns.On(event, function()
        openSkill = nil
    end)
end
