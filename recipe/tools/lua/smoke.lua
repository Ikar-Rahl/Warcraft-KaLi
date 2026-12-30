-- Starts KaLi Recipe and its probe on the fake API the way the game does, plays a session (a vendor, a trainer, the
-- auction house, loot, a quest reward, the bags, the professions window), opens every window and runs every slash
-- command. Run by recipe/tools/run_tests.py after the addons' files are loaded. Returns a list of failures.
local F = FakeWoW
local failures = {}
local function expect(ok, what)
    if not ok then
        failures[#failures + 1] = what
    end
end
local function chatHas(text)
    for _, line in ipairs(F.chat) do
        if line.text:find(text, 1, true) then
            return true
        end
    end
    return false
end
local function tooltipHas(text)
    for _, line in ipairs(F.tooltip.lines) do
        if tostring(line):find(text, 1, true) then
            return true
        end
    end
    return false
end
local function run(fn, ...)
    local ok, err = pcall(fn, ...)
    expect(ok, "error: " .. tostring(err))
end
local function slash(text)
    run(SlashCmdList.KALIRECIPE, text)
    F.RunTimers()
end
-- The addon's sounds since the last call, as "kit,kit", a stopped one as "kit/fade", one at a volume asked of the game
-- as "kit@volume", on another channel than the effects' "kit@volume!channel" (the collapse toggles' click left out).
local function heard()
    local out = {}
    for _, s in ipairs(F.sounds) do
        if s.kit ~= SOUNDKIT.IG_MAINMENU_OPTION_CHECKBOX_ON then
            local fade = F.stopped[s.handle]
            out[#out + 1] = s.kit .. (s.volume and ("@" .. s.volume) or "") .. (s.volume and s.channel ~= "SFX" and ("!" .. tostring(s.channel)) or "")
                .. (fade and ("/" .. fade) or "")
        end
    end
    F.sounds = {}
    return table.concat(out, ",")
end
-- The quill to its end, the quill stopped early and fading out, a parchment laid down: at the default 200 %, twice
-- each kit's own volume, the parchment's capped at full.
local QUILL, STROKE, PARCHMENT = "3093@0.6", "3093@0.6/200", "1209@1"

local ns = KaLiRecipeDev.ns
local L = ns.L
-- The options window (Ikar, 2026-11-13: "dans une fenêtre séparée"): a row of it, and a value set as its control sets
-- it, the change made in the window.
local options = ns.Options.handle
local function optionRow(key)
    for _, section in ipairs(options:Sections()) do
        for _, row in ipairs(section.rows) do
            if row.key == key then
                return row
            end
        end
    end
end
local function setOption(key, value)
    local row = optionRow(key)
    if not row then
        error("the options window has no row " .. key)
    end
    options:Set(row, value)
end
local function defaultOption(key)
    setOption(key, options:Default(optionRow(key)))
end
-- The frame showing a row, once the window is built.
local function windowRow(key)
    for _, f in ipairs(KaLiRecipeOptions and KaLiRecipeOptions.rows or {}) do
        if f.row.key == key then
            return f
        end
    end
end

-- Names the game would give.
F.itemNames[2889] = "Recette : Côtes de sanglier à la bière"
F.itemNames[728] = "Recette : Ragoût de la marche de l'Ouest"
F.itemNames[2598] = "Patron : Robe rouge en lin"
F.itemNames[6326] = "Recette : Maquereau ombré"
F.itemNames[16110] = "Recette : Rôti de raptor"
F.itemNames[2406] = "Patron : Bottes en cuir fin"
F.itemNames[159] = "Eau douce"
F.itemNames[2886] = "Côtes de sanglier"
F.itemNames[2888] = "Côtes de sanglier à la bière"
F.itemTooltips[2886] = { "Côtes de sanglier", "Composant d’artisanat" }
F.spellNames[2795] = "Côtes de sanglier à la bière"
F.spellNames[2543] = "Ragoût de la marche de l'Ouest"
F.spellNames[2541] = "Steak de coyote"
F.spellNames[2389] = "Robe rouge en lin"
for _, item in ipairs({ 2889, 728, 2598, 6326, 16110, 2406, 21099 }) do
    F.itemClass[item] = 9
end
F.mapID, F.playerPos = 1457, { 0.5, 0.4 }

-- ---------- Login ----------
F.Fire("ADDON_LOADED", "KaLiRecipe")
-- Events the game fires while it loads, before PLAYER_LOGIN makes the model: nothing breaks, nothing is lost.
for _, event in ipairs({ "SKILL_LINES_CHANGED", "BAG_UPDATE_DELAYED", "TRADE_SKILL_LIST_UPDATE", "LEARNED_SPELL_IN_SKILL_LINE" }) do
    F.Fire(event)
end
F.RunTimers()
expect(next(KaLiRecipeDevDB.errors or {}) == nil, "events before login: no error, got " .. tostring(next(KaLiRecipeDevDB.errors or {})))
F.Fire("PLAYER_LOGIN")
F.RunTimers()
expect(ns.db ~= nil, "saved data loaded")
expect(KaLiRecipeDB == ns.db, "the saved table is the addon's")
expect(ns.book ~= nil, "the model made")
local me = ns.Game.Key()
local c = ns.db.chars[me]
expect(c ~= nil and c.name == "Ikar", "the character recorded")
expect(c and c.profs[185] == 56 and c.profs[333] == 18, "its professions and ranks")
expect(F.settingsRegistered ~= nil, "the options page registered")
local written = {}
for key in pairs(ns.db.options) do
    written[#written + 1] = key
end
expect(#written == 0, "the options page writes no default into the saved data: " .. table.concat(written, ", "))
expect(ns.tooltipsOn == true, "tooltip post-calls added")
expect(#F.postCalls[0] == 1 and #F.postCalls[1] == 1, "one item and one spell post-call")
expect(type(KaLiRecipeDevDB.apiChecks) == "table" and #KaLiRecipeDevDB.apiChecks == 1, "the API check kept for this build")

-- ---------- A vendor ----------
F.npc, F.npcName = "Creature-0-1-0-1-4223-0001", "Ellandrieth"
F.merchant = { 159, 2889, 728, 2598 }
-- What the vendor asks: money for the ribs, three tokens for the stew.
F.merchantPrices[2889] = 1250
F.merchantCosts[728] = { { 133784, 3, "|cffffffff|Hitem:20558::|h[Marque]|h|r" } }
-- One left of the ribs; the stew without limit (Ikar, 2026-11-13: store it, show a grey clock when limited).
F.merchantStock[2889] = 1
F.chat = {}
heard()
F.Fire("MERCHANT_SHOW")
F.RunTimers()
F.Fire("MERCHANT_CLOSED")
expect(heard() == QUILL, "recipes new to the notebook: the quill, once for the visit")
local s = ns.db.sightings[2795] and ns.db.sightings[2795][1]
expect(s and s.k == "vendor" and s.npc == 4223 and s.map == 1457 and s.x == 0.5, "the vendor's recipe noted with NPC and spot")
expect(ns.db.sightings[2543] and ns.db.sightings[2389], "every recipe item noted")
expect(ns.db.sightings[159] == nil, "water isn't a recipe")
expect(ns.db.sightings[2795][1].cost == 1250, "the vendor's price kept with the sighting")
local tokens = ns.db.sightings[2543] and ns.db.sightings[2543][1].costs
expect(tokens and tokens[1].n == 3 and tokens[1].item == 20558 and tokens[1].tex == 133784, "and its tokens, by item")
expect(ns.db.sightings[2795][1].stock == 1 and ns.db.sightings[2543][1].stock == -1,
    "the vendor's stock as the game gives it: 1 left of the ribs, no limit on the stew")
expect(F.chat[1] and F.chat[1].text:find("[Recette : Côtes de sanglier à la bière]|h|r " .. ns.Text.CLOCK_MARKUP, 1, true)
    and select(2, F.chat[1].text:gsub(ns.Text.CLOCK_MARKUP:gsub("%p", "%%%0"), "")) == 1,
    "the visit's line puts the grey clock after the limited recipe's link only: " .. tostring(F.chat[1] and F.chat[1].text))
expect(#F.chat == 1, "one chat line for the visit, got " .. #F.chat)
expect(chatHas(string.format(L.CHAT_MANY, 3, string.format(L.AT_NPC, "Ellandrieth", "Darnassus"), "")
    :sub(1, 20)), "the line counts three recipes: " .. tostring(F.chat[1] and F.chat[1].text))
expect(F.chat[1] and F.chat[1].b == 1, "in the SKILL colour")
F.chat = {}
F.Advance(3)
F.merchantStock[2889] = 0
F.Fire("MERCHANT_SHOW")
F.RunTimers()
F.Fire("MERCHANT_CLOSED")
expect(#F.chat == 0, "a second visit says nothing new")
expect(ns.db.sightings[2795][1].stock == 1, "sold out at the second visit, the highest seen stays")
F.merchantStock[2889] = nil
expect(heard() == "", "and plays nothing")
-- Its marks.
MerchantFrame:Show()
run(MerchantFrame_UpdateMerchantInfo)
local o = MerchantItem2ItemButton.fakeChildren and MerchantItem2ItemButton.fakeChildren[1]
expect(o and o.badge and o.badge:IsShown(), "the learnable recipe's rank badge on the vendor's slot")
local o3 = MerchantItem3ItemButton.fakeChildren and MerchantItem3ItemButton.fakeChildren[1]
expect(o3 and o3.badge:IsShown() and o3.badge.text:GetText() == "75", "the rank too low, its number")
local o1 = MerchantItem1ItemButton.fakeChildren and MerchantItem1ItemButton.fakeChildren[1]
expect(o1 and not o1.badge:IsShown() and not o1.check:IsShown(), "nothing on water")
MerchantFrame:Hide()

-- ---------- A trainer ----------
F.npc, F.npcName = "Creature-0-1-0-1-5000-0001", "Maître queux"
F.trainer = {
    { "Steak de coyote", "available", "Cuisine", 50, 2541, nil, 450 },
    { "Côtes de sanglier à la bière", "used", "Cuisine", 25, nil, "|Hitem:2888::|h" },
    { "Cuisinier compagnon", "available", "Cuisine", 50, 19887, nil },
}
F.chat = {}
F.Advance(3)
F.Fire("TRAINER_SHOW")
F.RunTimers()
F.Fire("TRAINER_CLOSED")
expect(heard() == QUILL, "the trainer's steak, new to the notebook: the quill")
expect(ns.db.reqs[2541] == 50, "the trainer's required rank kept")
expect(c.known[2795] == true, "« Déjà connu » at the trainer: known")
expect(ns.Scan.trainerStats.tooltip == 1 and ns.Scan.trainerStats.product == 1 and ns.Scan.trainerStats.other == 1,
    "recognised by tooltip and by item; the rank isn't a recipe")
expect(#F.chat == 1 and chatHas("Maître queux"), "one line: the steak, the known ribs left out")
local steak = ns.db.sightings[2541] and ns.db.sightings[2541][1]
expect(steak and steak.cost == 450, "the trainer's price kept")
expect(steak and ns.Text.Price(steak) ~= nil, "and shown")

-- ---------- The auction house ----------
F.chat = {}
F.Advance(3)
-- Opening the house sends nothing, however long it stays open: the addon never searches in the player's place (Ikar,
-- 2026-11-10). Its button does, on a click; it's there from the start, at the bottom right, with the browse list only.
AuctionHouseFrame:Show()
F.ahQuery = nil
F.Fire("AUCTION_HOUSE_SHOW")
F.Advance(120)
F.RunTimers()
expect(F.ahQuery == nil, "the house open two minutes: no search sent")
local ahButton = ns.Markers.AuctionButton()
expect(ahButton and ahButton:IsShown(), "the button, there from the start")
local point, rel, relPoint
if ahButton then
    point, rel, relPoint = ahButton:GetPoint()
end
expect(point == "BOTTOMRIGHT" and rel == AuctionHouseFrame and relPoint == "BOTTOMRIGHT", "at the bottom right, by the money")
expect(ahButton and ahButton:GetParent() == AuctionHouseFrame, "the auction house's, so its dialogs cover it")
AuctionHouseFrame.BrowseResultsFrame:Hide()
expect(not ahButton:IsShown(), "another page: the button goes")
AuctionHouseFrame.BrowseResultsFrame:Show()
expect(ahButton:IsShown(), "back to the list: it's back")
-- The player's own search: the stew, seen at the vendor, at a new place; the known ribs say nothing. Nothing sent after.
F.ahResults = { { itemKey = { itemID = 2889 } }, { itemKey = { itemID = 728 } } }
F.Fire("AUCTION_HOUSE_BROWSE_RESULTS_UPDATED")
F.Advance(120)
F.RunTimers()
expect(heard() == STROKE, "a new place for a recipe in the notebook: a stroke, the quill stopped early")
expect(F.ahQuery == nil, "the player's search answered: still nothing sent")
-- The click, Auctionator busy: the Recipes category all the same, as the game's own search button would send.
-- A recipe never met: the bigger sound may follow the smaller, past the quiet gap.
F.ahBusy = true
ahButton:GetScript("OnClick")(ahButton)
F.ahBusy = nil
expect(F.ahQuery and F.ahQuery.itemClassFilters[1].classID == 9, "clicked, another addon busy: a search on the Recipes category")
expect(ahButton:IsShown(), "and the button stays, for another")
F.Advance(3)
-- Its answer's next page: the event carries the rows it adds, as the game's does, and those are what is read. The
-- whole list isn't read again for each page (a long search would cost the square of its length).
F.ahResults = { { itemKey = { itemID = 2889 } }, { itemKey = { itemID = 728 } }, { itemKey = { itemID = 6326 } } }
local listReads, browseResults = 0, C_AuctionHouse.GetBrowseResults
C_AuctionHouse.GetBrowseResults = function()
    listReads = listReads + 1
    return browseResults()
end
F.Fire("AUCTION_HOUSE_BROWSE_RESULTS_ADDED", { { itemKey = { itemID = 6326 } } })
F.RunTimers()
C_AuctionHouse.GetBrowseResults = browseResults
expect(heard() == QUILL, "then a recipe new to the notebook: the whole quill")
expect(listReads == 0, "a page added to the list: its own rows read, not the whole list again: " .. listReads)
expect(ns.Scan.ah.answered ~= nil, "the search's answer noted")
expect(ns.db.sightings[7752] and ns.db.sightings[7752][1].k == "ah", "a recipe listed at the auction house noted")
-- No marks on the list's rows, Blizzard's or Auctionator's (Ikar, 2026-11-13): the recipe's tooltip says it all.
F.AuctionRow(2889, 3)
F.AuctionRow(728, 3)
F.AuctionRow(728, 139)
AuctionHouseFrame.BrowseResultsFrame.ItemList:CallRefreshCallback()
local marked = 0
for _, row in ipairs(F.ahRows) do
    marked = marked + #(row.fakeChildren or {}) - #row.cells
end
expect(marked == 0, "nothing of the addon's on the auction house's rows: " .. marked)
-- A recipe listed again is noted again, at its place's later date.
local function ahSighting()
    for _, s in ipairs(ns.db.sightings[ns.RECIPE_ITEMS[728]] or {}) do
        if s.k == "ah" then
            return s
        end
    end
end
-- Its date put back a minute, rather than the clock moved on: the loot below counts on the last sound being recent.
local before = ahSighting() and ahSighting().t - 60
if before then
    ahSighting().t = before
end
F.ahResults = { { itemKey = { itemID = 728 } } }
F.Fire("AUCTION_HOUSE_BROWSE_RESULTS_UPDATED")
F.RunTimers()
expect(before and ahSighting().t > before, "the recipes listed again are noted again")
expect(ahButton:IsShown(), "the button still there, with no option to take it away")
F.Fire("AUCTION_HOUSE_CLOSED")
AuctionHouseFrame:Hide()
expect(#F.chat == 2 and chatHas(L.AT_AH), "a line for each of the auction house's pages that noted something: " .. #F.chat)
expect(heard() == "", "and no sound more when it closes")

-- ---------- Loot ----------
F.chat = {}
local kobold = "Creature-0-1-0-1-1234-0002"
F.unitGUIDs.target, F.unitNames.target = kobold, "Kobold"
F.loot = { { "|Hitem:16110::|h[Recette]|h", kobold } }
F.Fire("LOOT_READY")
F.RunTimers()
expect(heard() == "", "a recipe looted less than the quiet gap after the last sound: none")
-- The sound is its own option: with the chat line off, it still plays.
ns.db.options.chat = false
F.Advance(3)
F.loot = { { "|Hitem:2697::|h[Recette]|h", kobold } }
F.Fire("LOOT_READY")
F.RunTimers()
expect(heard() == QUILL and #F.chat == 1, "the chat line off: no line, the sound still")
ns.db.options.chat = true
local drop = ns.db.sightings[15933] and ns.db.sightings[15933][1]
expect(drop and drop.k == "drop" and drop.npc == 1234, "the looted recipe noted with its mob")
expect(ns.DB.Name(ns.db, "npc", 1234) == "Kobold", "the mob's name kept")
expect(#F.chat == 1 and chatHas(string.format(L.AT_LOOT, "Kobold", "Darnassus")), "one line, the mob and the place")

-- ---------- Quest rewards ----------
-- Ikar, 2026-11-15: "same behaviour as the rest, sound, log line, harden the logic ... an icon ... with quest giver,
-- and zone".
F.chat = {}
F.Advance(3)
heard()
-- The sound a visit noting spell should make: the quill for a recipe new to the notebook, else a stroke.
local function soundFor(spell)
    return (ns.book:Seen(spell) or #ns.book:Knowers(spell) > 0) and STROKE or QUILL
end
-- An offer, its reward named by its item's number before the game made its link.
local expected = soundFor(25704)
F.npc, F.npcName = "Creature-0-1-0-1-6000-0001", "Alanndarian Nightsong"
F.questID, F.questTitle = 99, "Une quête"
F.questRewards = { { id = 21099 } }
F.Fire("QUEST_DETAIL")
F.RunTimers()
local reward = ns.db.sightings[25704] and ns.db.sightings[25704][1]
expect(reward and reward.k == "quest" and reward.q == 99 and reward.item == 21099,
    "an offer's recipe noted by its item's number, the link not made yet")
expect(reward and reward.npc == 6000 and reward.map == 1457 and reward.x == 0.5 and reward.y == 0.4,
    "with its giver and where the giver stands")
expect(ns.DB.Name(ns.db, "npc", 6000) == "Alanndarian Nightsong", "the giver's name kept")
expect(heard() == expected, "its sound, as at a vendor")
local questAt = ns.Text.QUEST_MARKUP .. " " .. string.format(L.AT_QUEST_NPC, "Une quête", "Alanndarian Nightsong", "Darnassus")
expect(#F.chat == 1 and chatHas(questAt), "one line, the quest's mark first, then the quest, its giver and zone")
F.Fire("QUEST_FINISHED")
-- Another offer, its reward's data not sent yet: read again when the game sends it, as Blizzard's quest window does.
F.chat = {}
F.Advance(3)
F.questID, F.questTitle = 98, "Le brouet"
F.questRewards = { {} }
expected = soundFor(6416)
F.Fire("QUEST_DETAIL")
F.RunTimers()
expect(not ns.db.sightings[6416] and #F.chat == 0, "a reward whose data hasn't come: nothing yet")
F.questRewards = { { link = "|Hitem:5486::|h[Recette : Brouet de trotteur]|h" } }
F.Fire("QUEST_ITEM_UPDATE")
F.RunTimers()
local stew = ns.db.sightings[6416] and ns.db.sightings[6416][1]
expect(stew and stew.q == 98 and stew.npc == 6000, "read when the game sends it, by its link this time")
expect(#F.chat == 1 and heard() == expected, "its line and its sound")
F.Fire("QUEST_FINISHED")
-- Its turn-in, to another NPC elsewhere: the giver and place of its offer stay, and nothing new to say.
F.chat = {}
F.npc, F.npcName = "Creature-0-1-0-1-6001-0001", "Le cuisinier"
F.playerPos = { 0.9, 0.9 }
F.Fire("QUEST_COMPLETE")
F.RunTimers()
expect(stew and stew.npc == 6000 and stew.x == 0.5 and stew.y == 0.4 and #ns.db.sightings[6416] == 1,
    "turned in to another NPC elsewhere: the giver and place of the offer stay")
expect(#F.chat == 0, "and nothing said: the reward was seen")
F.Fire("QUEST_FINISHED")
F.playerPos = { 0.5, 0.4 }
-- A wanted poster: its place, no NPC. A party member's share: neither.
F.npc = "GameObject-0-1-0-1-7000-0001"
F.questID, F.questTitle = 97, "Avis de recherche"
F.questRewards = { { id = 6368 } }
F.Fire("QUEST_DETAIL")
F.RunTimers()
F.Fire("QUEST_FINISHED")
local poster = ns.db.sightings[7827] and ns.db.sightings[7827][1]
expect(poster and poster.npc == nil and poster.map == 1457 and poster.x == 0.5, "an object's offer: its place, no NPC")
expect(poster and ns.Text.Where(ns.book, poster) == ns.Text.QUEST_MARKUP .. " " .. string.format(L.WHERE_QUEST_AT,
    "Avis de recherche", "Darnassus"), "written with its zone")
F.npc = "Player-1234-0ABCDEF1"
F.questID, F.questTitle = 96, "Partagée"
F.questRewards = { { id = 6369 } }
F.Fire("QUEST_DETAIL")
F.RunTimers()
F.Fire("QUEST_FINISHED")
local shared = ns.db.sightings[7828] and ns.db.sightings[7828][1]
expect(shared and shared.npc == nil and shared.map == nil and shared.x == nil, "a party member's share: no place")
expect(shared and ns.Text.Where(ns.book, shared) == ns.Text.QUEST_MARKUP .. " " .. string.format(L.WHERE_QUEST, "Partagée"),
    "written with the quest alone")
F.npc, F.questRewards = nil, {}
-- The log: a quest there at login, its offer never seen, is read silently; one accepted now says its line, once the
-- game has sent its reward's data.
local log = F.entries
F.chat = {}
F.Advance(3)
heard()
F.SetLog({ { title = "Sombrivage", isHeader = true }, { questID = 95, title = "Déjà là" }, { questID = 94, title = "Acceptée" } })
F.logRewards[95] = { { id = 5484 } }
F.logChoices[94] = { {} }
F.Fire("QUEST_LOG_UPDATE")
F.RunTimers()
local before = ns.db.sightings[6414] and ns.db.sightings[6414][1]
expect(before and before.q == 95 and before.map == nil, "a quest of the log: its recipe noted, with no place")
expect(#F.chat == 0 and heard() == "", "silently, as it was there before")
expect(not ns.db.sightings[6501], "a log reward whose data hasn't come: nothing yet")
F.Fire("QUEST_ACCEPTED", 94)
expected = soundFor(6501)
F.logChoices[94] = { { link = "|Hitem:5528::|h[Recette]|h" } }
F.Fire("QUEST_LOG_UPDATE")
F.RunTimers()
expect(ns.db.sightings[6501] and ns.db.sightings[6501][1].q == 94, "accepted now, read once the game sends the reward")
expect(#F.chat == 1 and chatHas(ns.Text.QUEST_MARKUP .. " " .. string.format(L.AT_QUEST, "Acceptée")) and heard() == expected,
    "with its line and sound")
F.SetLog(log)
F.logRewards, F.logChoices = {}, {}

-- ---------- Where the game hides who a unit is ----------
-- In a dungeon or a battleground a unit's GUID and name come as secret values: kept and passed on, but an error to
-- compare, turn to text or look inside. Each read goes through ns.Plain, which gives nil for one: the recipe is still
-- noted, without the NPC nobody could name, and no error.
do
    local function errors()
        return ns.Count(KaLiRecipeDevDB.errors)
    end
    local function placed(spell, kind, test)
        for _, s in ipairs(ns.db.sightings[spell] or {}) do
            if s.k == kind and test(s) then
                return s
            end
        end
    end
    local before = errors()
    expect(issecretvalue(F.SECRET) and ns.Plain(F.SECRET) == nil and select("#", ns.Plain(1, F.SECRET, "a")) == 3
        and select(3, ns.Plain(1, F.SECRET, "a")) == "a" and ns.Plain("Kobold") == "Kobold",
        "ns.Plain: nil in place of each hidden value, every other as it is")
    F.identitySecret = true
    F.Advance(3)
    F.npc, F.npcName = "Creature-0-1-0-1-4224-0001", "Un marchand de donjon"
    F.merchant = { 2598 }
    F.Fire("MERCHANT_SHOW")
    F.RunTimers()
    F.Fire("MERCHANT_CLOSED")
    expect(placed(2389, "vendor", function(s)
        return s.npc == nil and s.map == 1457
    end), "a vendor whose identity the game hides: its recipe noted at its place, with no NPC")
    expect(ns.DB.Name(ns.db, "npc", 4224) == nil, "and no name kept for it")
    local ogre = "Creature-0-1-0-1-1235-0003"
    F.unitGUIDs.target, F.unitNames.target = ogre, "Ogre"
    F.loot = { { "|Hitem:16110::|h[Recette]|h", ogre } }
    F.Fire("LOOT_READY")
    F.RunTimers()
    expect(placed(15933, "drop", function(s)
        return s.npc == 1235
    end) or placed(ns.RECIPE_ITEMS[16110], "drop", function(s)
        return s.npc == 1235
    end), "a recipe looted where the target's identity is hidden: noted with the mob the loot names")
    expect(ns.DB.Name(ns.db, "npc", 1235) == nil, "its name, the target's, not read")
    F.npc, F.npcName = "Creature-0-1-0-1-6002-0001", "Un donneur de quête"
    F.questID, F.questTitle = 93, "Dans le donjon"
    F.questRewards = { { id = 2889 } }
    F.Fire("QUEST_DETAIL")
    F.RunTimers()
    F.Fire("QUEST_FINISHED")
    expect(placed(2795, "quest", function(s)
        return s.q == 93 and s.npc == nil and s.map == nil
    end), "a quest offered by a giver the game hides: its reward noted, with the quest alone")
    F.Fire("TRAINER_SHOW")
    F.RunTimers()
    F.Fire("TRAINER_CLOSED")
    expect(errors() == before, "and not one error for any of it: " .. tostring(next(KaLiRecipeDevDB.errors)))
    F.identitySecret = nil
    F.npc, F.npcName, F.questRewards, F.loot, F.merchant = nil, nil, {}, {}, {}
    F.unitGUIDs.target, F.unitNames.target = "Creature-0-1-0-1-1234-0002", "Kobold"
    F.chat = {}
    heard()
end

-- ---------- Bags ----------
F.bags[0] = { 2889, 2406, false, 2697 }
F.itemTooltips[2889] = { "Déjà connu" }
-- The looted recipe, known already, its item's data not loaded yet: read once it has.
F.itemTooltips[2697] = { "Déjà connu" }
F.itemUnloaded[2697] = true
F.Fire("BAG_UPDATE_DELAYED")
F.RunTimers()
expect(c.known[2542] == nil, "a recipe item whose tooltip hasn't loaded: nothing read from it yet")
F.itemUnloaded[2697] = nil
F.Fire("BAG_UPDATE_DELAYED")
F.RunTimers()
expect(c.known[2542] == true, "read once it has: « Déjà connu »")
expect(c.bags[2889] == 1 and c.bags[2406] == 1, "recipe items in the bags counted")
expect(ns.db.sightings[2158] and ns.db.sightings[2158][1].k == "bags", "a recipe arrived in the bags noted")
local b1 = F.BagButton(0, 1)
F.BagButton(0, 2)
ContainerFrame1:Show()
ContainerFrame1:UpdateItems()
local bo = b1.fakeChildren and b1.fakeChildren[1]
expect(bo and bo.check:IsShown(), "the known recipe's check in the bag")
expect(bo and not bo.mine:IsShown(), "no « you hold it » in your own bags")
-- The bank, while it's open.
-- Forever's tab bank: this character's first tab is bag 6 (Enum.BagIndex.CharacterBankTab_1); -1 is the keyring and
-- 15 the account's first tab, neither counted.
F.bags[Enum.BagIndex.CharacterBankTab_1] = { 2598 }
F.bags[Enum.BagIndex.Keyring] = { 2406 }
F.bags[Enum.BagIndex.AccountBankTab_1] = { 728 }
F.Fire("BANKFRAME_OPENED")
F.RunTimers()
expect(c.bank[2598] == 1, "the bank's tab counted while open")
expect(c.bank[2406] == nil and c.bags[2406] == 1 and c.bank[728] == nil, "neither the keyring nor the account's tab")
F.Fire("BANKFRAME_CLOSED")
F.bags[Enum.BagIndex.Keyring], F.bags[Enum.BagIndex.AccountBankTab_1] = nil, nil

-- ---------- Baganator's bags: the friend icon and the slot's count ----------
-- Ikar, 2026-12-21: "alt icon conflict with numbers". Baganator shows one widget per corner, the first of its list
-- with something to show, and the friend icon went in ahead of the count, bottom right. No recipe stacks, but
-- Baganator's category view groups identical items under one count (its default): two of a recipe another character
-- holds too showed the friend icon and no number.
do
    local m, db, B = ns.book, ns.db, F.baganator
    expect(ns.Markers.baganator == true and B.widgets.kalirecipe_state ~= nil and B.widgets.kalirecipe_alt ~= nil,
        "Baganator there at login: the state's widget and the other character's registered")
    expect(B.corners.bottom_right[1] == "kalirecipe_alt" and B.corners.bottom_right[2] == "quantity",
        "setup: the friend icon's widget ahead of the count in its corner, as an installed copy has it")
    local other = "Player-1234-0B22"
    db.chars[other] = { name = "Elorah", class = "MAGE", seen = 100, known = {}, bags = { [2889] = 1 }, bank = {},
        profs = {}, maxRanks = {} }
    m:Invalidate()
    local slot, corners = F.BaganatorSlot(), B.corners
    local alt, counted, state = slot.widgets.kalirecipe_alt, slot.widgets.kalirecipe_alt_counted,
        slot.widgets.kalirecipe_state
    local function put(count)
        return F.BaganatorSet(slot, { itemID = 2889, itemCount = count })
    end
    local shown = put(1)
    local topLeft = shown.top_left
    expect(shown.bottom_right == "kalirecipe_alt" and alt.o.alt:IsShown(),
        "one recipe another character holds too: the friend icon, bottom right")
    expect(shown.bottom_left == nil and not state.o.alt:IsShown(), "and once: in no other of the addon's marks")
    shown = put(2)
    expect(shown.bottom_right == "quantity",
        "two of it grouped under one count: the number keeps its corner, got " .. tostring(shown.bottom_right))
    expect(shown.bottom_left == "kalirecipe_alt_counted" and counted.o.alt:IsShown() and not state.o.alt:IsShown(),
        "and the friend icon moves to the bottom left: " .. tostring(shown.bottom_left))
    expect(shown.top_left == topLeft, "the top left's own mark stays as it was: " .. tostring(shown.top_left))
    shown = put(1)
    expect(shown.bottom_right == "kalirecipe_alt" and alt.o.alt:IsShown() and shown.bottom_left == nil,
        "the count gone, the friend icon is back in its corner, once")
    -- the corners are the player's: the count moved bottom left, then the friend icon with it, then taken out of all
    corners.bottom_right = { "kalirecipe_alt" }
    corners.bottom_left = { "kalirecipe_alt_counted", "quantity" }
    shown = put(2)
    expect(shown.bottom_left == "quantity" and shown.bottom_right == "kalirecipe_alt",
        "the count moved to the bottom left: it keeps that corner, the friend icon its own: "
            .. tostring(shown.bottom_left) .. ", " .. tostring(shown.bottom_right))
    corners.bottom_right, corners.bottom_left = {}, { "kalirecipe_alt_counted", "kalirecipe_alt", "quantity" }
    shown = put(2)
    expect(shown.bottom_left == "quantity", "all three in one corner: the number, got " .. tostring(shown.bottom_left))
    corners.bottom_right, corners.bottom_left = { "quantity" }, { "kalirecipe_alt_counted" }
    shown = put(2)
    expect(shown.bottom_right == "quantity" and shown.bottom_left == nil,
        "the friend icon taken out of the corners by the player: none beside a count either")
    corners.bottom_right = {}
    shown = put(2)
    expect(shown.bottom_left == nil, "the friend icon and the count both taken out of the corners: none comes back")
    corners.bottom_right, corners.bottom_left = { "kalirecipe_alt" }, { "kalirecipe_alt_counted" }
    shown = put(2)
    expect(shown.bottom_right == "kalirecipe_alt" and shown.bottom_left == nil,
        "the count taken out of the corners: the friend icon stays in its own")
    -- (a Baganator that can't say where a mark is: each in the corner it was registered for)
    corners.bottom_right, corners.bottom_left = { "kalirecipe_alt", "quantity" }, { "kalirecipe_alt_counted" }
    local ask = Baganator.API.GetCurrentCornerForWidget
    Baganator.API.GetCurrentCornerForWidget = nil
    shown = put(2)
    expect(shown.bottom_right == "quantity" and shown.bottom_left == "kalirecipe_alt_counted",
        "a Baganator that doesn't say the corners: " .. tostring(shown.bottom_right) .. ", "
            .. tostring(shown.bottom_left))
    Baganator.API.GetCurrentCornerForWidget = ask
    db.options.mAlt = false
    shown = put(2)
    expect(shown.bottom_right == "quantity" and shown.bottom_left == nil,
        "« Sur un autre personnage » off: the count alone")
    db.options.mAlt = nil
    shown = F.BaganatorSet(slot, { itemID = 159, itemCount = 20 })
    expect(shown.bottom_right == "quantity" and shown.top_left == nil and shown.bottom_left == nil,
        "a stack of water: its count, and no mark")
    db.chars[other] = nil
    m:Invalidate()
end

-- ---------- The professions window ----------
F.openProfession = 185
F.windowRecipes = { 2795, 2541 }
ProfessionsFrame:Show()
F.Fire("TRADE_SKILL_SHOW")
F.RunTimers()
expect(c.known[2541] == true, "the window's learned recipes")
-- A profession the game lists under a number and a name the addon doesn't know: none is taken as given up, so the
-- cooking it may be keeps its recipes.
local cooking = F.professions[2]
F.professions[2] = { "Cuisine ?", 133971, 56, 75, 99999 }
F.Fire("SKILL_LINES_CHANGED")
F.RunTimers()
expect(c.profs[185] == 56 and c.known[2541] == true, "a misread profession forgets nothing")
F.professions[2] = cooking
F.Fire("SKILL_LINES_CHANGED")
F.RunTimers()
ns.Game.unknownSkillLines[99999] = nil -- made on purpose: not for the API check
-- No profession listed at all while the character has some may be the game not ready: nothing is given up then, and
-- the list is read again later. Back by then, nothing has changed; still empty, it's believed.
local slots, knownBefore = F.profSlots, ns.DeepCopy(c.known)
F.profSlots = {}
F.Fire("SKILL_LINES_CHANGED")
F.RunFrame()
expect(c.profs[185] == 56 and c.known[2541] == true, "an empty list of professions forgets nothing at once")
F.profSlots = slots
F.RunTimers()
expect(c.profs[185] == 56 and c.profs[333] == 18 and c.known[2541] == true, "read again with the list back, nothing has changed")
F.profSlots = {}
F.Fire("SKILL_LINES_CHANGED")
F.RunTimers()
expect(next(c.profs) == nil and c.known[2541] == nil, "still empty when read again, the professions are given up")
F.profSlots = slots
F.Fire("SKILL_LINES_CHANGED")
F.RunTimers()
expect(c.profs[185] == 56 and c.profs[333] == 18, "and taken up again, they're back")
for spell, v in pairs(knownBefore) do
    c.known[spell] = v
end
-- A rank gained in a profession, nothing else changed: read as a change (what the rank opens is drawn again); read
-- again, nothing has (no test asked the answer, till the review of 2026-12-21)
do
    local enchanting = F.professions[1]
    ns.Game.ReadProfessions(ns.db)
    enchanting[3] = enchanting[3] + 1
    local gained = ns.Game.ReadProfessions(ns.db)
    local again = ns.Game.ReadProfessions(ns.db)
    enchanting[3] = enchanting[3] - 1
    ns.Game.ReadProfessions(ns.db)
    expect(gained == true, "a profession's rank gained isn't read as a change")
    expect(again == false, "the professions read again with nothing changed are said to have changed")
end
ns.book:Invalidate()
local line = ProfessionsFrame.CraftingPage.RankBar
local countLine
for _, frame in ipairs(F.frames) do
    if frame.text and frame.skill == 185 and frame:IsShown() then
        countLine = frame
    end
end
expect(countLine ~= nil, "« Carnet : … » under the rank bar")
expect(countLine and countLine.text:GetText():find(L.CARNET_PREFIX, 1, true), "its text: " .. tostring(countLine and countLine.text:GetText()))
if countLine then
    countLine:GetScript("OnEnter")(countLine)
    expect(tooltipHas(L.CLICK_OPEN), "its tooltip")
    countLine:GetScript("OnClick")(countLine)
    expect(ns.Notebook.IsShown(), "a click opens the notebook")
    ns.Notebook.Close()
end
expect(line ~= nil, "the rank bar")
ns.db.options.a1 = false
ns.CountLines.Refresh()
expect(countLine and not countLine:IsShown(), "the option hides the line")
ns.db.options.a1 = true
ns.CountLines.Refresh()
expect(countLine and countLine:IsShown(), "and shows it again")
-- « Suivre »: on, the notebook opens docked; the window's close takes it along.
ns.Follow.Set(true)
F.RunTimers()
expect(ns.Notebook.IsShown() and ns.Follow.IsDocked(), "docked on the professions window")
ns.Notebook.Close()
expect(not ns.Follow.IsDocked(), "closed by hand: let go")
F.Fire("TRADE_SKILL_LIST_UPDATE")
F.RunTimers()
expect(not ns.Notebook.IsShown(), "and it stays closed while the window is open")
ProfessionsFrame:Hide()
F.Fire("TRADE_SKILL_CLOSE")
F.RunTimers()
ProfessionsFrame:Show()
F.Fire("TRADE_SKILL_SHOW")
F.RunTimers()
expect(ns.Notebook.IsShown() and ns.Follow.IsDocked(), "the next opening docks it again")
ProfessionsFrame:Hide()
F.Fire("TRADE_SKILL_CLOSE")
F.RunTimers()
expect(not ns.Notebook.IsShown(), "closes with the window")
ns.Follow.Set(false)
F.openProfession = nil
-- The window shown before it knows its profession answers profession 0, the game's "none": nothing for the API check
-- to note (the assumptions are tried further down).
F.Fire("TRADE_SKILL_SHOW")
F.RunTimers()

-- ---------- The professions book ----------
local content = ProfessionsBookFrame.ProfessionsContentFrame
content.PrimaryProfession1.skillLine = 333
content.SecondaryProfession1.skillLine = 185
ProfessionsBookFrame:Show()
F.RunTimers()
local bookLines = 0
for _, frame in ipairs(F.frames) do
    if frame.text and frame:IsShown() and (frame.skill == 333 or frame.skill == 185 or frame.others) then
        bookLines = bookLines + 1
    end
end
expect(bookLines >= 3, "a line per profession in the book, and one for the others: " .. bookLines)
ProfessionsBookFrame:Hide()

-- ---------- The notebook ----------
slash("")
expect(ns.Notebook.IsShown(), "/kr opens the notebook")
local nb = ns.Notebook.Frame()
expect(#nb.rows.used > 0, "rows drawn")
local first = nb.rows.used[1]
local clicked = first.spell
first:GetScript("OnClick")(first, "LeftButton")
expect(clicked ~= nil and ns.Notebook.View().selected == clicked, "a click selects")
expect(nb.detail:IsShown(), "the detail below the list")
first:GetScript("OnEnter")(first)
expect(#F.tooltip.lines > 0, "the row's tooltip")
first:GetScript("OnClick")(first, "RightButton")
expect(F.MenuItem(L.PLACE_WAYPOINT) ~= nil and F.MenuItem(L.LINK_CHAT) ~= nil, "the row's menu")
F.MenuItem(L.LINK_CHAT).choose()
expect(F.inserted ~= nil, "linked in the chat")
local sel = ns.Notebook.View().selected
for _, r in ipairs(nb.rows.used) do
    if r.spell == sel then
        r:GetScript("OnClick")(r, "LeftButton")
        break
    end
end
expect(ns.Notebook.View().selected == nil, "a second click on the same recipe closes the detail")
expect(not nb.detail:IsShown(), "and the detail goes")
-- Every profession tab, both styles, the smallest and largest sizes.
for _, tab in ipairs(nb.tabs.used) do
    run(tab:GetScript("OnClick"), tab)
end
for _, style in ipairs({ "book", "clean" }) do
    ns.db.options.style = style
    for _, size in ipairs({ { 460, 600 }, { 900, 1080 } }) do
        ns.db.options.width, ns.db.options.height = size[1], size[2]
        run(ns.Notebook.Refresh)
    end
end
ns.db.options.width, ns.db.options.height = 560, 820
-- The corner grip: the notebook follows as it's dragged, within the ranges, and keeps the size in the options.
do
    ns.Notebook.Show(185)
    local grip = nb.grip
    expect(grip and grip:GetFrameLevel() >= 500, "a corner grip, above the window's border")
    if grip then
        local function drag(w, h)
            nb:SetSize(w, h)
            F.RunScript(nb, "OnSizeChanged", w, h)
            F.RunTimers()
        end
        ns.Options.Open()
        F.RunScript(grip, "OnMouseDown")
        drag(700.4, 900.6)
        expect(ns.db.options.width == 700.4 and math.abs(nb.content:GetWidth() - (700.4 - 62)) < 0.01,
            "dragged: the list laid out at the new width")
        drag(2000, 300)
        expect(nb:GetWidth() == 900 and nb:GetHeight() == 600, "held within the ranges: " .. nb:GetWidth() .. " by " .. nb:GetHeight())
        drag(700.4, 900.6)
        F.RunScript(grip, "OnMouseUp")
        expect(ns.db.options.width == 700 and ns.db.options.height == 901, "let go: kept in whole units: "
            .. ns.db.options.width .. " by " .. ns.db.options.height)
        expect(windowRow("width") and windowRow("width"):IsShown() and windowRow("width").Slider:GetValue() == 700,
            "and the options window's slider, open beside it, says so")
        ns.Options.Close()
        -- Docked, it goes back on the professions window.
        ProfessionsFrame:Show()
        ns.Notebook.Dock(ProfessionsFrame, 48)
        F.RunScript(grip, "OnMouseDown")
        nb:ClearAllPoints()
        nb:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", 10, 10)
        drag(600, 820)
        F.RunScript(grip, "OnMouseUp")
        local _, rel = nb:GetPoint()
        expect(rel == ProfessionsFrame, "docked: back on the professions window")
        ns.Notebook.Dock(nil)
        ProfessionsFrame:Hide()
    end
    ns.db.options.width, ns.db.options.height = 560, 820
end
-- « Monnaies » in the filter (Ikar 2026-12-02: "filter by currency (gold, merchant, honor etc)"): what the
-- profession's vendors and trainers were seen asking, by the game's names and icons; a recipe kept when one of its
-- prices takes a checked one.
do
    local folded = ns.db.ui.open.known
    ns.db.ui.open.known = true -- the learnt recipes, folded above
    F.currencies = { [3402] = { name = "Faveur marchande", iconFileID = 135725 }, [1792] = { name = "Points d'honneur" } }
    ns.book:Note(2546, { k = "vendor", npc = 4224, map = 1457, x = 0.3, y = 0.6,
        costs = { { n = 3, currency = 3402, tex = 135725 } } }, time())
    local function menu(skill)
        ns.Notebook.Show(skill)
        F.lastMenu = nil
        nb.filter:GetScript("OnClick")(nb.filter)
        local texts, byText = {}, {}
        for _, item in ipairs(F.lastMenu.items) do
            texts[#texts + 1] = item.text or ""
            byText[item.text or ""] = item
        end
        return texts, byText
    end
    local function listed()
        local set = {}
        for _, r in ipairs(nb.rows.used) do
            set[r.spell] = true
        end
        return set
    end
    local GOLD = "|TInterface\\MoneyFrame\\UI-GoldIcon:0|t " .. ns.G("BONUS_ROLL_REWARD_MONEY", "Or")
    local FAVOUR = "|T135725:0|t Faveur marchande"
    local texts, byText = menu(185)
    local at = {}
    for i, text in ipairs(texts) do
        at[text] = at[text] or i
        if text:find("^|T133784:0|t ") then
            at.token = i
        end
    end
    local title = at[ns.G("CURRENCY", "Monnaies")]
    expect(title and at[L.FILTER_SOURCES] < title and title < at[L.FILTER_OWNED], "« Monnaies » between « Sources » and « Possession »")
    expect(title and at[GOLD] == title + 1 and at[FAVOUR] == title + 2 and at.token == title + 3,
        "gold first, then the currency, then the item given in exchange: " .. table.concat(texts, " / "))
    expect(not table.concat(texts, "/"):find("Points d'honneur", 1, true), "a currency no recipe was seen asking isn't listed")
    if byText[FAVOUR] and byText[GOLD] and at.token then
        byText[FAVOUR].choose()
        local seen = listed()
        expect(seen[2546] and not seen[2795] and not seen[2543], "« Faveur marchande » checked: its recipe alone")
        byText[FAVOUR].choose()
        byText[GOLD].choose()
        seen = listed()
        expect(seen[2795] and not seen[2546] and not seen[2543], "« Or » checked: the recipe sold for gold, not the others")
        F.lastMenu.items[at.token].choose()
        seen = listed()
        expect(seen[2795] and seen[2543] and not seen[2546], "and the token too: either price keeps a recipe")
        byText[GOLD].choose()
        F.lastMenu.items[at.token].choose()
        byText[FAVOUR].choose()
        texts, byText = menu(171)
        expect(byText[FAVOUR] and byText[FAVOUR].isSelected(),
            "checked, it stays listed in a profession that has none, with the game's icon, to be unchecked")
        expect(not byText[GOLD], "no « Or » where no price in gold was seen")
        byText[FAVOUR].choose()
        texts = menu(171)
        expect(not table.concat(texts, "/"):find("Faveur marchande", 1, true), "unchecked there, it goes")
    end
    texts, byText = menu(185)
    if byText[L.FILTER_RESET] then
        byText[L.FILTER_RESET].choose()
    end
    ns.db.sightings[2546] = nil
    ns.book:Invalidate()
    F.currencies, ns.db.ui.open.known = {}, folded
    ns.Notebook.Show(185)
end
-- Auctionator's « Coût » and « Gains » under « Composants » (Ikar 2026-12-02: "the summ of componant that we see in
-- the craft journal"): its figures as it works them out on Forever, its words, its options.
do
    AUCTIONATOR_L_TO_CRAFT_COLON, AUCTIONATOR_L_PROFIT_COLON = "Coût :", "Gains :"
    AUCTIONATOR_L_PROFIT_WARNING_MISSING = "(pas de données sur les prix)"
    AUCTIONATOR_L_PROFIT_WARNING_AGE = "(données de prix datant d'au moins 10 jours)"
    local auction, vendor, age, off, onUpdate = {}, {}, {}, {}, nil
    Auctionator = {
        API = { v1 = {
            GetAuctionPriceByItemID = function(_, item)
                return auction[item]
            end,
            GetVendorPriceByItemID = function(_, item)
                return vendor[item]
            end,
            GetAuctionAgeByItemID = function(_, item)
                return age[item]
            end,
            RegisterForDBUpdate = function(caller, fn)
                onUpdate = type(caller) == "string" and fn or nil
            end,
        } },
        Config = {
            Options = { CRAFTING_INFO_SHOW = "show", CRAFTING_INFO_SHOW_COST = "cost", CRAFTING_INFO_SHOW_PROFIT = "profit" },
            Get = function(option)
                return not off[option]
            end,
        },
    }
    ns.Detail.WatchPrices()
    -- Côtes de sanglier à la bière: a rib (30 at the house) and a malt (50 at a vendor, 40 at the house: the lower).
    auction[2886], vendor[2894], auction[2894], auction[2888], age[2888] = 30, 50, 40, 200, 2
    local function page()
        ns.Notebook.Select(2795)
        local labels, chips = {}, {}
        for _, fs in ipairs(nb.detail.labels.used) do
            labels[#labels + 1] = fs:GetText()
        end
        for _, c in ipairs(nb.detail.chips.used) do
            chips[#chips + 1] = c.text:GetText() or ""
        end
        return table.concat(labels, "|"), "|" .. table.concat(chips, "|") .. "|"
    end
    local labels, chips = page()
    expect(labels:find(L.D_COMPONENTS .. "|Coût :|Gains :", 1, true) == 1, "« Coût » and « Gains » right under « Composants »: " .. labels)
    expect(chips:find("|" .. GetMoneyString(70, true) .. "|" .. GetMoneyString(200 * 0.95 - 70, true) .. "|", 1, true),
        "the reagents' cost, the lower of vendor and house, and the gains after the house's cut: " .. chips)
    age[2888] = 12
    labels, chips = page()
    expect(chips:find("|" .. AUCTIONATOR_L_PROFIT_WARNING_AGE .. "|", 1, true), "a price 10 days old said so, as Auctionator does")
    auction[2888], age[2888] = nil, nil
    labels, chips = page()
    expect(chips:find("|-" .. GetMoneyString(70, true) .. "|" .. AUCTIONATOR_L_PROFIT_WARNING_MISSING .. "|", 1, true),
        "no price for what it makes: the cost as a loss, and why: " .. chips)
    -- Blizzard's corrections (Ikar 2026-12-15: "you said there was updates for kali receipe ?"): the page's amounts and
    -- cost are the game's own; what it doesn't say whole, or asks for beside plain items, leaves the data's; an
    -- optional slot isn't a reagent
    do
        local auctionOf = auction[2888]
        local function corrected(list)
            F.corrected[2795] = list
            ns.book.infos[2795] = nil
            ns.book:Invalidate()
            return select(2, page())
        end
        local three = corrected({ { 2886, 3 }, { 2894, 1 }, { 4306, 1, kind = 0 } })
        local unread = corrected({ { 2886, 3 }, { nil, 1 } })
        local special = corrected({ { 2886, 3 }, { 4306, 1, kind = 0, required = true } })
        F.corrected[2795] = { { 2886, 3 }, { 2894, 1 } }
        local looked, wrong, note = ns.SelfCheck.Schematics()
        F.corrected[2795] = { { 2886, 3 }, { nil, 1 } }
        local _, unreadWrong = ns.SelfCheck.Schematics()
        local plain = corrected(nil)
        expect(three:find("/3 ", 1, true) and three:find("|" .. GetMoneyString(130, true) .. "|", 1, true)
            and select(2, three:gsub("%d+/%d+ ", "")) == 2, "a corrected recipe's amounts and cost aren't the game's: " .. three)
        expect(unread == plain and special == plain and plain:find("|" .. GetMoneyString(70, true) .. "|", 1, true),
            "reagents the game doesn't say whole aren't the data's: " .. unread .. " / " .. special)
        expect(looked > 0 and #wrong == 0 and note:find("1 corrected since the data", 1, true),
            "a correction of Blizzard's is said wrong by the API check, or not noted: " .. tostring(wrong[1]) .. " / " .. note)
        expect(#unreadWrong == 1 and unreadWrong[1]:find("2795", 1, true),
            "reagents that can't be read aren't said by the API check: " .. tostring(unreadWrong[1]))
        auction[2888] = auctionOf
    end
    local kabob = ns.Detail.CraftPrices(ns.book:Info(2549))
    auction[1015], auction[2678], auction[1017], age[1017] = 10, 5, 20, 1
    local cost, gains = ns.Detail.CraftPrices(ns.book:Info(2549))
    expect(kabob == 0 and cost == 25 and gains == 20 * 3 * 0.95 - 25, "three made by one craft: three sold: " .. tostring(gains))
    -- A scan: the recipe shown drawn again with the new prices.
    auction[2886] = 60
    expect(onUpdate ~= nil, "Auctionator told to call back after a scan")
    if onUpdate then
        onUpdate()
        F.RunTimers()
        chips = "|" .. table.concat((function()
            local t = {}
            for _, c in ipairs(nb.detail.chips.used) do
                t[#t + 1] = c.text:GetText() or ""
            end
            return t
        end)(), "|") .. "|"
        expect(chips:find("|" .. GetMoneyString(100, true) .. "|", 1, true), "after a scan, the page's cost is the new one: " .. chips)
    end
    -- When Auctionator breaks: no line rather than a wrong sum, and its own check says what: in chat by a sentence of
    -- its own, once, and in the bug report; never by the API check's, which says the game.
    local function assumed()
        local looked, wrong, note = ns.Detail.CheckAuctionator()
        return { looked = looked, wrong = wrong, note = note }
    end
    local function said(text)
        local n = 0
        for _, line in ipairs(F.printed) do
            if line:find(text, 1, true) then
                n = n + 1
            end
        end
        return n
    end
    local changed = L.AUCTIONATOR_CHANGED:match("^[^%(]+")
    local check = assumed()
    expect(check and check.looked == 11 and #check.wrong == 0 and check.note == "Auctionator 0.1.0-test",
        "Auctionator's check: its 4 functions, 3 options and 4 words, its version: " .. tostring(check and check.note))
    local saidBefore, gameBefore = said(changed), said(L.API_NOT_AS_ASSUMED)
    ns.Detail.TellAuctionator()
    expect(said(changed) == saidBefore and ns.Report.Text():find("Auctionator 0.1.0-test: 11 things read of it, all as expected", 1, true),
        "all there: nothing said in chat, and the bug report says so")
    for _, a in ipairs((ns.SelfCheck.Assumptions())) do
        expect(a.name ~= "auctionator", "Auctionator isn't among the API check's assumptions, whose sentence says the game")
    end
    local api = Auctionator.API.v1
    local getPrice, getAge = api.GetAuctionPriceByItemID, api.GetAuctionAgeByItemID
    api.GetAuctionPriceByItemID = function(_, item)
        if item == 2886 then
            error("renamed inside")
        end
        return auction[item]
    end
    labels = page()
    expect(not labels:find("Coût :", 1, true), "one reagent's price that fails: no line, not a sum short of it")
    api.GetAuctionPriceByItemID = function()
        error("renamed inside")
    end
    labels = page()
    check = assumed()
    expect(not labels:find("Coût :", 1, true) and check.wrong[1] == "Auctionator.API.v1.GetAuctionPriceByItemID fails, or answers something else than a number",
        "a price that fails: no line, and its check names it: " .. labels)
    ns.Detail.TellAuctionator()
    ns.Detail.TellAuctionator()
    local line = F.printed[#F.printed] or ""
    expect(said(changed) == saidBefore + 1 and line:find("Auctionator.API.v1.GetAuctionPriceByItemID fails", 1, true)
        and line:find(L.REPORT_TITLE, 1, true),
        "said in chat once for these versions, naming Auctionator, what changed and the bug report: " .. line)
    expect(said(L.API_NOT_AS_ASSUMED) == gameBefore, "never by the sentence that says the game")
    expect(ns.Report.Text():find("Auctionator 0.1.0-test: 11 things read of it, Auctionator.API.v1.GetAuctionPriceByItemID fails", 1, true),
        "and the bug report carries it")
    api.GetAuctionPriceByItemID = function()
        return "12 po"
    end
    labels = page()
    expect(not labels:find("Coût :", 1, true), "a price that isn't a number: no line")
    api.GetAuctionPriceByItemID, api.GetAuctionAgeByItemID = getPrice, nil
    auction[2888] = 200
    labels, chips = page()
    check = assumed()
    expect(labels:find("Gains :", 1, true) and not chips:find("(données", 1, true) and not chips:find("(pas de", 1, true)
        and check.wrong[1] == "Auctionator.API.v1.GetAuctionAgeByItemID is missing",
        "its ages gone: the gains without a warning, and its check names it: " .. chips)
    auction[2888] = nil
    labels, chips = page()
    expect(chips:find("|" .. AUCTIONATOR_L_PROFIT_WARNING_MISSING .. "|", 1, true), "but still the missing price's")
    api.GetAuctionAgeByItemID = getAge
    AUCTIONATOR_L_PROFIT_COLON = nil
    labels = page()
    check = assumed()
    expect(labels:find("Coût :", 1, true) and not labels:find("Gains", 1, true) and check.wrong[1] == "AUCTIONATOR_L_PROFIT_COLON is missing",
        "a word gone: its line alone goes, and its check names it")
    AUCTIONATOR_L_PROFIT_COLON = "Gains :"
    off.profit = true
    labels = page()
    expect(labels:find("Coût :", 1, true) and not labels:find("Gains :", 1, true), "its « Gains » turned off: the cost alone")
    off.show = true
    labels = page()
    expect(not labels:find("Coût :", 1, true), "its crafting lines turned off: none")
    Auctionator = nil
    off.show, off.profit = nil, nil
    labels = page()
    expect(not labels:find("Coût :", 1, true), "no Auctionator: none")
    saidBefore = said(changed)
    ns.Detail.TellAuctionator()
    expect(assumed().looked == 0 and #assumed().wrong == 0 and said(changed) == saidBefore
        and ns.Report.Text():find("== auctionator ==\nnot loaded", 1, true) ~= nil,
        "and its check looks at nothing, says nothing, the bug report « not loaded »")
    KaLiRecipeDevDB.auctionatorTold = nil
    AUCTIONATOR_L_TO_CRAFT_COLON, AUCTIONATOR_L_PROFIT_COLON = nil, nil
    AUCTIONATOR_L_PROFIT_WARNING_MISSING, AUCTIONATOR_L_PROFIT_WARNING_AGE = nil, nil
    ns.Notebook.Select(nil)
end
-- Each profession its art in both styles (Ikar, 2026-11-10): Book's quest page, Clean's card, each an atlas this
-- build has.
do
    local W, known = ns.Widgets, {}
    for _, name in ipairs(ns.NEEDS.atlases) do
        known[name] = true
    end
    for skill in pairs(ns.PROFESSION_ICONS) do
        expect(known[W.QUEST_BG[skill]], "Book's page for profession " .. skill .. ": " .. tostring(W.QUEST_BG[skill]))
        expect(known[W.CARD[skill]], "Clean's card for profession " .. skill .. ": " .. tostring(W.CARD[skill]))
    end
    -- Clean: the card in the inset, cropped from the top and the left, so the profession drawn bottom right stays.
    local coords
    function nb.card:SetTexCoord(...)
        coords = { ... }
    end
    F.missingAtlases = {}
    ns.db.options.style = "clean"
    ns.Notebook.Show(185)
    expect(nb.card:IsShown() and coords and coords[2] == 1 and coords[4] == 1 and (coords[1] > 0 or coords[3] > 0),
        "Clean's card, its bottom right kept: " .. table.concat(coords or {}, ", "))
    F.missingAtlases[W.CARD[185]] = true
    ns.Notebook.Refresh()
    expect(not nb.card:IsShown(), "a card the build lacks: none, the inset as it is")
    F.missingAtlases = {}
    ns.db.options.style = nil
end
ns.Notebook.Show(185)
-- Sections fold and unfold.
local section = nb.sections.used[1]
section:GetScript("OnClick")(section)
expect(ns.db.ui.open[section.key] == false, "a section folds")
section:GetScript("OnClick")(section)
-- The search and the filter.
nb.search:SetText("zzz")
F.RunScript(nb.search, "OnTextChanged")
F.RunTimers()
expect(nb.empty:IsShown(), "nothing matches")
nb.search:SetText("")
F.RunScript(nb.search, "OnTextChanged")
F.RunTimers()
-- A sighting's line longer than the detail's room: cut with the ellipsis, whole on hover.
local longName = string.rep("Ellandrieth ", 8)
ns.DB.SetName(ns.db, "npc", 4223, longName)
ns.db.options.width = 460
ns.Notebook.Select(2795)
local cutChip
for _, chip in ipairs(nb.detail.chips.used) do
    if (chip.text:GetText() or ""):find(longName, 1, true) then
        cutChip = chip
    end
end
expect(cutChip and cutChip.text:GetWidth() > 0 and cutChip.text:GetWidth() < cutChip.text:GetStringWidth(), "a line too long for the detail is cut")
if cutChip then
    F.tooltip = { lines = {} }
    cutChip:GetScript("OnEnter")(cutChip)
    expect(tooltipHas(longName), "and whole on hover")
end
ns.DB.SetName(ns.db, "npc", 4223, "Ellandrieth")
ns.db.options.width = 560
-- The detail of a recipe with reagents and a vendor's spot.
ns.Notebook.Select(2795)
expect(nb.detail:IsShown() and #nb.detail.chips.used >= 3, "reagents and sightings in the detail")
local pinned
for _, chip in ipairs(nb.detail.chips.used) do
    if chip.pin:IsShown() then
        pinned = chip
    end
end
expect(pinned ~= nil, "a pin on a sighting with a spot")
local priced = false
for _, chip in ipairs(nb.detail.chips.used) do
    priced = priced or (chip.text:GetText() or ""):find(GetMoneyString(1250), 1, true) ~= nil
end
expect(priced, "the vendor's price beside it")
if pinned then
    pinned.pin:GetScript("OnClick")(pinned.pin)
    expect(F.waypoint and F.waypoint.uiMapID == 1457, "the pin places the game's waypoint")
end
F.openedSkill, F.combat = nil, true
local errorsBefore = #F.uiErrors
nb.head.hammer:GetScript("OnClick")()
F.combat = false
expect(F.openedSkill == nil and #F.uiErrors == errorsBefore + 1, "in a fight the hammer opens nothing, and says why")
nb.head.hammer:GetScript("OnClick")()
expect(F.openedSkill == 185, "the hammer opens the professions window on the profession")
-- The shared fake doesn't keep a texture's desaturation: this one records it.
local followTex = nb.head.follow.tex
function followTex:SetDesaturated(on)
    self.desaturated = on
end
nb.head.follow:GetScript("OnClick")()
expect(ns.db.options.follow == true, "the follow button turns « Suivre » on")
-- On, the normal art in colour: the pressed art, its arrow a pixel off, only while the mouse holds it down.
expect(followTex.atlas == ns.Widgets.ATLAS.follow and not followTex.desaturated, "« Suivre » on: the normal art, in colour")
nb.head.follow:GetScript("OnMouseDown")(nb.head.follow)
expect(followTex.atlas == ns.Widgets.ATLAS.followDown, "held down: the pressed art")
nb.head.follow:GetScript("OnMouseUp")(nb.head.follow)
expect(followTex.atlas == ns.Widgets.ATLAS.follow, "let go: the normal art again")
nb.head.follow:GetScript("OnClick")()
expect(followTex.atlas == ns.Widgets.ATLAS.follow and followTex.desaturated, "« Suivre » off: the normal art, gray")
-- A recipe with no rank anywhere yet (a trainer's, met before the addon): the detail says where to read it.
local steakReq = ns.db.reqs[2541]
ns.db.reqs[2541] = nil
ns.book:Invalidate()
ns.Notebook.Select(2541)
local hint = false
for _, chip in ipairs(nb.detail.chips.used) do
    hint = hint or (chip.text:GetText() or ""):find(USED, 1, true) ~= nil
end
expect(hint, "no rank yet: the detail names the trainer filter's « Déjà connu »")
ns.db.reqs[2541] = steakReq
ns.book:Invalidate()
-- The gear, top right, drawn over the window's border as its close button is: straight to the options, no menu (Ikar,
-- 2026-11-13: "Pas besoin de option et signaler un bug, ca peux directement ouvrir les option").
expect(nb.gear:GetFrameLevel() > nb.NineSlice:GetFrameLevel(), "the gear above the window's border, not under it")
do
    local uiWidth, uiHeight, left, top = UIParent.width, UIParent.height, nb.left, nb.top
    UIParent.width, UIParent.height = 1920, 1080
    nb.left, nb.top = 100, 900
    F.settingsOpened, F.lastMenu = nil, nil
    nb.gear:GetScript("OnClick")(nb.gear)
    expect(ns.Options.IsShown() and F.lastMenu == nil and ns.Notebook.IsShown() and F.settingsOpened == nil,
        "the gear opens the options window, no menu, and the notebook stays open")
    local point, rel, relPoint, x, y = KaLiRecipeOptions:GetPoint()
    expect(point == "TOPLEFT" and rel == UIParent and relPoint == "BOTTOMLEFT" and x == 100 + nb:GetWidth() + 10 and y == 900,
        "beside the notebook, on its right: " .. tostring(point) .. " " .. tostring(x) .. " " .. tostring(y))
    nb.gear:GetScript("OnClick")(nb.gear)
    expect(not ns.Options.IsShown(), "a second click closes it")
    nb.left = 1920 - nb:GetWidth() - 5
    nb.gear:GetScript("OnClick")(nb.gear)
    point, rel, relPoint, x, y = KaLiRecipeOptions:GetPoint()
    expect(point == "TOPRIGHT" and x == nb.left - 10 and y == 900, "or on its left when the screen runs out: " .. tostring(point))
    ns.Options.Close()
    UIParent.width, nb.left = 1200, 300
    nb.gear:GetScript("OnClick")(nb.gear)
    point, rel, relPoint = KaLiRecipeOptions:GetPoint()
    expect(point == "CENTER" and rel == UIParent and relPoint == "CENTER", "and in the middle of the screen when neither side has room: "
        .. tostring(point))
    ns.Options.Close()
    UIParent.width, UIParent.height, nb.left, nb.top = uiWidth, uiHeight, left, top
end
-- The bug report, from the options' last section.
ns.Options.Open()
local reportRow
for _, f in ipairs(KaLiRecipeOptions.rows) do
    if f.row.kind == "button" and f.row.name == L.REPORT_TITLE then
        reportRow = f
    end
end
if reportRow then
    F.RunScript(reportRow.Button, "OnClick")
end
local reportWindow = ns.Report.Frame()
expect(reportRow and reportWindow and reportWindow:IsShown()
    and reportWindow.URL:GetText():find("^https://github.com/Ikar%-Rahl/Warcraft%-KaLi/issues/new%?title=KaLi%%20Recipe"),
    "the options' « Signaler un bug » opens the report's window, with the link")
ns.Options.Close()
if reportWindow then
    reportWindow:Hide()
end
F.tooltip = { lines = {} }
nb.gear:GetScript("OnEnter")(nb.gear)
expect(tooltipHas(L.OPEN_OPTIONS), "and says so")
slash("")
expect(not ns.Notebook.IsShown(), "/kr closes it")

-- ---------- Tooltips ----------
GameTooltip:SetOwner(UIParent)
GameTooltip:SetItemByID(728)
expect(tooltipHas(L.UNKNOWN_TO_ALL), "a recipe's tooltip says who knows it")
expect(tooltipHas(string.format(L.WHERE_VENDOR, "Ellandrieth", "Darnassus")) and not tooltipHas(ns.Text.CLOCK_MARKUP),
    "and where, with no clock for a vendor without limit")
GameTooltip:SetOwner(UIParent)
GameTooltip:SetItemByID(2889)
expect(tooltipHas(string.format(L.WHERE_VENDOR, "Ellandrieth " .. ns.Text.CLOCK_MARKUP, "Darnassus")),
    "and the grey clock after the name of a vendor whose stock was limited")
GameTooltip:SetOwner(UIParent)
GameTooltip:SetItemByID(21099)
expect(tooltipHas(ns.Text.QUEST_MARKUP .. " " .. string.format(L.WHERE_QUEST_NPC, "Une quête", "Alanndarian Nightsong", "Darnassus")),
    "a quest reward's tooltip: the quest's mark first, then the quest, its giver and zone")
GameTooltip:SetOwner(UIParent)
GameTooltip:SetItemByID(2886)
expect(tooltipHas(L.USED_IN), "a reagent's « Utilisé dans »")
GameTooltip:SetOwner(UIParent)
GameTooltip:SetItemByID(2888)
expect(tooltipHas(L.MADE_BY), "a crafted item's « Fabriqué par »")
GameTooltip:SetOwner(UIParent)
GameTooltip:SetSpellByID(2541)
expect(tooltipHas(L.CARNET), "a trainer's recipe, by its spell")
ShoppingTooltip1 = CreateFrame("GameTooltip", "ShoppingTooltip1")
F.tooltip = { lines = {} }
for _, fn in ipairs(F.postCalls[0]) do
    fn(ShoppingTooltip1, { type = 0, id = 728, lines = {} })
end
expect(#F.tooltip.lines == 0, "no lines on the comparison tooltips")
-- An item's or a spell's id the game hides (Ikar's error of 2026-12-24, a spell hovered in a fight: "attempted to index
-- a table that cannot be indexed with secret keys"): as in the game, a table asked with one as its key errs.
do
    local keyed, hidden = { ns.RECIPES, ns.RECIPE_ITEMS }, F.Secret("number")
    local errors = ns.Count(KaLiRecipeDevDB.errors or {})
    for _, t in ipairs(keyed) do
        setmetatable(t, { __index = function(_, k)
            if issecretvalue(k) then
                error("attempted to index a table that cannot be indexed with secret keys", 2)
            end
        end })
    end
    GameTooltip:SetOwner(UIParent)
    for kind = 0, 1 do
        for _, fn in ipairs(F.postCalls[kind]) do
            fn(GameTooltip, { type = kind, id = hidden, lines = {} })
        end
    end
    local service = C_TooltipInfo.GetTrainerService
    C_TooltipInfo.GetTrainerService = function()
        return { id = hidden, lines = {} }
    end
    local ok, spell = pcall(ns.Scan.TrainerSpell, 1, nil, 185)
    C_TooltipInfo.GetTrainerService = service
    for _, t in ipairs(keyed) do
        setmetatable(t, nil)
    end
    expect(ns.Count(KaLiRecipeDevDB.errors or {}) == errors and #F.tooltip.lines == 0,
        "a tooltip whose id the game hides errs: " .. tostring(next(KaLiRecipeDevDB.errors or {})))
    expect(ok, "a trainer's service whose id the game hides errs: " .. tostring(spell))
end

-- The tooltips' lines are kept until the notebook changes (the game sets a hovered item's tooltip again every 0.2 s):
-- a vendor's name the notebook takes anew, and a name that loads, show at the next tooltip.
do
    local npc = ns.db.sightings[2543] and ns.db.sightings[2543][1].npc
    GameTooltip:SetOwner(UIParent)
    GameTooltip:SetItemByID(728)
    ns.DB.SetName(ns.db, "npc", npc, "Ellandrieth la Neuve")
    GameTooltip:SetOwner(UIParent)
    GameTooltip:SetItemByID(728)
    expect(tooltipHas(string.format(L.WHERE_VENDOR, "Ellandrieth la Neuve", "Darnassus")),
        "a vendor's name taken anew shows at the recipe's next tooltip")
    ns.DB.SetName(ns.db, "npc", npc, "Ellandrieth")
    -- « Utilisé dans » names a recipe by its spell, else by what it makes: neither known, then what it makes loading
    local spellName, itemName = F.spellNames[2795], F.itemNames[2888]
    F.spellNames[2795], F.itemNames[2888] = nil, nil
    ns.book:Invalidate()
    GameTooltip:SetOwner(UIParent)
    GameTooltip:SetItemByID(2886)
    local before = tooltipHas("#2795")
    F.itemNames[2888] = "Côtes en cours de chargement"
    F.Fire("GET_ITEM_INFO_RECEIVED", 2888, true)
    GameTooltip:SetOwner(UIParent)
    GameTooltip:SetItemByID(2886)
    expect(before and tooltipHas("Côtes en cours de chargement"), "a name that loads shows at the next tooltip")
    F.spellNames[2795], F.itemNames[2888] = spellName, itemName
    ns.book:Invalidate()
end

-- An item's name that loads lets go what holds names, or an order by them, and keeps the rest (Ikar 2026-11-27, in game:
-- "kali receipt 18mb when opened": each name had let the whole cache go, and the notebook, open, worked every recipe
-- out again for each).
do
    local m = ns.book
    m:Info(2795)
    m:UsedIn(2886)
    m:MadeBy(2888)
    GameTooltip:SetOwner(UIParent)
    GameTooltip:SetItemByID(2886)
    m.cache.mapSpots = m.cache.mapSpots or {}
    local info, split, tips = m:Info(2795), m:Split(m.me, 185), m.cache.tips
    -- (one the data doesn't name: the game sends it for every item any addon asks about)
    expect(not m:HasItem(99999), "setup: item 99999 is none of the data's")
    F.Fire("GET_ITEM_INFO_RECEIVED", 99999, true)
    expect(tips ~= nil and m.cache.tips == tips, "an item's name that loads, one the data doesn't name, lets the tooltips' lines go")
    F.Fire("GET_ITEM_INFO_RECEIVED", 2888, true)
    expect(m.cache.tips == nil and m.cache.usedIn == nil and m.cache.madeBy == nil and m.cache.mapSpots == nil,
        "an item's name that loads lets go the tooltips' lines, « Utilisé dans », « Fabriqué par », the map's spots")
    expect(m:Info(2795) == info and m:Split(m.me, 185) == split,
        "an item's name that loads keeps the recipes' info and the notebook's lists")
    F.RunTimers()
end

-- The recipes' info kept past the notebook's changes, none of which changes it; a rank or a category noted for a
-- recipe (a trainer's, the professions window's) read at once.
do
    local m = ns.book
    local info = m:Info(2795)
    m:Invalidate()
    expect(m:Info(2795) == info, "a change of the notebook makes the recipes' info again")
    local req, cat = ns.db.reqs[2795], ns.db.cats[2795]
    -- (each alone, so neither is read for the other)
    ns.db.cats[2795] = 9999
    local filed = m:Info(2795).cat
    ns.db.cats[2795] = cat
    m:Info(2795)
    ns.db.reqs[2795] = 77
    local noted = m:Info(2795).req
    ns.db.reqs[2795] = req
    expect(noted == 77, "a rank noted for a recipe, its info kept, isn't read: " .. tostring(noted))
    expect(filed == 9999, "a category noted for a recipe, its info kept, isn't read: " .. tostring(filed))
    expect(m:Info(2795).req == (req or (ns.RECIPES[2795][2] > 0 and ns.RECIPES[2795][2] or nil)),
        "a rank noted then gone isn't read")
    m:Invalidate()
end

-- The professions window reads each recipe whole once a session (each is a table of 42 fields): one the character gave
-- up, which the window lists learned again, is read again and known.
do
    F.openProfession = 185
    F.windowRecipes = { 2795, 2541 }
    ProfessionsFrame:Show()
    F.Fire("TRADE_SKILL_SHOW")
    F.RunTimers()
    local was = c.known[2541]
    c.known[2541] = nil
    F.Fire("TRADE_SKILL_LIST_UPDATE")
    F.RunTimers()
    expect(was == true and c.known[2541] == true, "a recipe given up, listed learned again by the window, is known again")
    ProfessionsFrame:Hide()
    F.Fire("TRADE_SKILL_CLOSE")
    F.RunTimers()
end

-- A profession's recipe the data doesn't know, met at a vendor or in the bags, is noted, and the API check says the
-- data needs making again; a book the data lacks isn't (a class's or a pet's own, most of them). The class had been read
-- through ns.Call, which gives back three values: none was ever noted (Ikar 2026-11-27: "Yes, fix it").
do
    F.itemClass[90001], F.itemSubclass[90001] = 9, 5
    F.itemClass[90002], F.itemSubclass[90002] = 9, 0
    F.itemClass[90003], F.itemSubclass[90003] = 9, 2
    F.itemClass[16084], F.itemSubclass[16084] = 9, 7
    local merchantBefore = F.merchant
    F.merchant = { 90001, 90002, 16084 }
    F.Fire("MERCHANT_SHOW")
    F.RunTimers()
    F.Fire("MERCHANT_CLOSED")
    F.RunTimers()
    F.merchant = merchantBefore
    local slot = #F.bags[0] + 1
    F.bags[0][slot] = 90003
    F.Fire("BAG_UPDATE_DELAYED")
    F.RunTimers()
    F.bags[0][slot] = nil
    F.Fire("BAG_UPDATE_DELAYED")
    F.RunTimers()
    local unknown = ns.Game.unknownRecipeItems
    local said
    for _, a in ipairs(ns.SelfCheck.Assumptions()) do
        if a.name == "recipe items" then
            said = table.concat(a.wrong, " | ")
        end
    end
    expect(unknown[90001] and unknown[90003] and not unknown[90002] and said and said:find("item 90001", 1, true)
        and said:find("item 90003", 1, true) and not said:find("90002", 1, true) and not said:find("16084", 1, true),
        "a profession's recipe the data lacks is noted at a vendor and in the bags, a book isn't: " .. tostring(said))
    unknown[90001], unknown[90003] = nil, nil
end

-- ---------- A vendor, on hover (Ikar 2026-11-21: "vu (gray) or jamais visite) green") ----------
do
    local UNIT = Enum.TooltipDataType.Unit
    local function hover(npc, file)
        local guid = "Creature-0-1-0-1-" .. npc .. "-0001"
        F.unitGUIDs.mouseover, F.cursorIcons.mouseover, F.tooltipUnit = guid, file, "mouseover"
        GameTooltip:SetOwner(UIParent)
        for _, fn in ipairs(F.postCalls[UNIT] or {}) do
            fn(GameTooltip, { type = UNIT, guid = guid, lines = {} })
        end
        F.tooltipUnit = nil
        return table.concat(F.tooltip.lines, "\n")
    end
    local seller = "Cursor\\Crosshair_UnablePickup_64"
    expect(ns.db.visits[4223] and ns.db.visits[4223][ns.book.me], "the vendor opened is kept, by character")
    expect(hover(4223, nil):find(string.format(L.VENDOR_MANY, 3), 1, true), "a vendor opened: its recipes")
    expect(hover(9001, seller):find(L.VENDOR_NEVER, 1, true), "one never opened with the game's vendor icon, out of reach")
    expect(hover(9001, "Cursor\\Crosshair_UnableInnkeeper_64"):find(L.VENDOR_NEVER, 1, true), "an innkeeper sells too")
    expect(hover(9001, "Cursor\\Crosshair_UnableQuest_64") == "", "a quest giver: nothing")
    ns.db.visits[9002] = { ["Player-1234-0A17"] = 1 }
    expect(hover(9002, seller):find("|A:" .. ns.Widgets.ATLAS.friend, 1, true), "one another character opened: the friend icon")
    ns.db.options.mAlt = false
    expect(hover(9002, seller):find(L.VENDOR_NEVER, 1, true), "« Sur un autre personnage » off: never visited by this one")
    ns.db.options.mAlt = nil
    ns.db.visits[9002] = nil
end
expect(KaLiRecipeDevDB.reagentColor ~= nil, "the game's « Composant d'artisanat » colour read")

-- ---------- The map ----------
WorldMapFrame:Show()
run(ns.MapPins.Refresh)
expect(#F.pins >= 1, "pins where unknown recipes were seen: " .. #F.pins)
local questPin, otherPin
for _, p in ipairs(F.pins) do
    if p.spot.s.k == "quest" then
        questPin = p
    else
        otherPin = p
    end
end
expect(questPin and questPin.Icon.atlas == ns.Text.QUEST and otherPin and otherPin.Icon.atlas == "Waypoint-MapPin-Untracked",
    "a quest giver's pin is the map's own « ! » for a quest offered, the others the template's pin")
local pin = F.pins[1]
if pin then
    expect(pin.startScale == 1 and pin.endScale == 1.2, "the pin keeps its size at any zoom")
    F.tooltip = { lines = {} }
    F.RunScript(pin, "OnEnter")
    expect(tooltipHas(L.PLACE_WAYPOINT), "hovering a pin: its recipes, through the map's own OnEnter")
    F.waypoint = nil
    F.RunScript(pin, "OnMouseUp", "LeftButton")
    expect(F.waypoint and F.waypoint.uiMapID == 1457, "a click on a pin places the waypoint")
end
expect(pin and pin.passThroughButtons and pin.passThroughButtons[1] == "RightButton",
    "a pin lets right clicks through to the map, which zooms out on them, as the map asks of each pin")
ns.db.options.pins = false
ns.MapPins.Refresh()
expect(#F.pins == 0, "none when off")
ns.db.options.pins = true
-- The map opened in a fight: the game refuses an addon's code the call that lets right clicks through a pin, and the
-- map makes it for each pin it hands the addon's provider. Nothing is asked then, so nothing is blocked; the pins
-- are there all the same, and are told once the fight ends.
F.combat = true
F.Fire("PLAYER_REGEN_DISABLED")
F.blocked = {}
run(ns.MapPins.Refresh)
expect(#F.pins >= 1 and #F.blocked == 0,
    "the map shown in a fight: its pins, and no action of the addon's blocked: " .. table.concat(F.blocked, ", "))
expect(F.pins[1] and F.pins[1].passThroughButtons == nil, "a pin made in a fight waits to be told")
local blamed = false
for _, w in ipairs(KaLiRecipeDevDB.gameWarnings or {}) do
    blamed = blamed or w.kind == "blocked"
end
expect(not blamed, "and the game blamed the addon for nothing")
F.combat = false
F.Fire("PLAYER_REGEN_ENABLED")
expect(F.pins[1] and F.pins[1].passThroughButtons and F.pins[1].passThroughButtons[1] == "RightButton",
    "the fight over, it lets right clicks through as the others")
-- The notebook's X in a fight (Ikar 2026-11-22: "I waans't able to close kali receipe I opened during a fight"): the
-- template's own click goes through HideUIPanel, which the game refuses an addon's window then; the notebook's own
-- closes it.
ns.Notebook.Show(185)
F.combat = true
local panelsRefused = #F.panelsRefused
run(F.RunScript, ns.Notebook.Frame().CloseButton, "OnClick", "LeftButton", false)
expect(not ns.Notebook.IsShown() and #F.panelsRefused == panelsRefused, "in a fight the notebook's X closes it")
F.combat = false
-- The map refreshes every provider in one loop: an error in the addon's stays there, kept like any other.
local book = ns.book
ns.book = setmetatable({}, { __index = function()
    error("broken on purpose")
end })
local contained = pcall(WorldMapFrame.provider.RefreshAllData, WorldMapFrame.provider)
ns.book = book
expect(contained, "an error in the pins doesn't reach the map's loop")
local keptIt = false
for msg in pairs(KaLiRecipeDevDB.errors) do
    if tostring(msg):find("broken on purpose", 1, true) then
        keptIt = true
        KaLiRecipeDevDB.errors[msg] = nil
    end
end
expect(keptIt, "and is kept for the report")
for i = #F.errors, 1, -1 do
    if tostring(F.errors[i]):find("broken on purpose", 1, true) then
        table.remove(F.errors, i)
    end
end
WorldMapFrame:Hide()

-- The notebook dragged: its place is the addon's to keep (the saved data's), and nothing of it is left for the game's
-- own layout file, which would put it back there itself.
do
    ns.Notebook.Open()
    local notebook = ns.Notebook.Frame()
    F.RunScript(notebook, "OnDragStart", "LeftButton")
    F.RunScript(notebook, "OnDragStop")
    expect(notebook.dontSavePosition == true and notebook.userPlaced == false and type(ns.db.ui.pos) == "table",
        "the notebook dragged keeps its place in the addon's data, none in the game's layout file")
    ns.Notebook.Close()
end

-- ---------- Options and the compartment ----------
-- In a window of their own beside the notebook (Ikar, 2026-11-13), as KaLi Quest's dialog in Edit Mode.
ns.Options.Open()
local window = KaLiRecipeOptions
-- What each row shows on opening, defaults read through.
local held = {}
for _, row in ipairs(options:Rows()) do
    held[row.key] = ns.db.options[row.key]
end
local function shownKeys()
    local list = {}
    for _, f in ipairs(window.rows) do
        if f:IsShown() then
            list[#list + 1] = f.row.key or f.row.text
        end
    end
    return table.concat(list, ",")
end
expect(window and window:IsShown() and window.Title:GetText() == ns.TITLE and #window.sections == 7
    and window.sections[4].Text:GetText() == L.OPT_NOTEBOOK
    and shownKeys() == "style,follow,width,height,nbOwned,nbAlt," .. L.OPT_FORGET_CHAR_PICK,
    "the options window: the addon's name, seven sections, the notebook's open first: " .. shownKeys())
-- In the notebook's « Épuré » look, whatever the notebook's style (Ikar, 2026-11-13): a game window, the notebook's own
-- section headers, a − on the open one.
expect(window.template == "ButtonFrameTemplate" and window.sections[4].Sign:GetText() == "–" and window.sections[1].Sign:GetText() == "+"
    and window.sections[4].Line ~= nil, "a game window, as the notebook « Épuré », with the notebook's section headers")
F.RunScript(window.sections[4], "OnClick")
expect(shownKeys() == "" and window.sections[4].Sign:GetText() == "+", "a click on the open header closes it")
F.RunScript(window.sections[4], "OnClick")
local special = false
for _, name in ipairs(UISpecialFrames) do
    special = special or name == "KaLiRecipeOptions"
end
expect(special, "Escape closes it, as it closes the game's windows")
F.RunScript(window.sections[1], "OnClick")
expect(windowRow("chat"):IsShown() and not windowRow("width"):IsShown(), "a section's bar opens it, and closes the one open")
local chat = windowRow("chat")
chat.Button:SetChecked(false)
F.RunScript(chat.Button, "OnClick")
expect(ns.db.options.chat == false and window.Revert:IsEnabled(), "a check box writes the option, and « Annuler les modifications » lights")
F.RunScript(window.Revert, "OnClick")
expect(ns.db.options.chat == held.chat and not window.Revert:IsEnabled(), "which puts it back as it was when the window opened")
local w = options:Range(optionRow("width"))
expect(w and w[1] == 460 and w[2] == 900, "the width slider's range")
F.RunScript(window.sections[4], "OnClick")
ns.Notebook.Show(185)
windowRow("width").Slider:SetValue(600)
F.RunTimers()
expect(ns.db.options.width == 600 and nb:GetWidth() == 600, "the width slider sizes the notebook, open beside it")
F.RunScript(window.Revert, "OnClick")
F.RunTimers()
expect(ns.db.options.width == held.width, "and back")
ns.Notebook.Close()
-- The sounds: picking one plays it; « Aucun » plays nothing and the visits stay quiet.
F.RunScript(window.sections[1], "OnClick")
expect(optionRow(ns.Sounds.OPTION.recipe) and optionRow(ns.Sounds.OPTION.place), "the two sound lists")
heard()
local radios = F.MenuRadios(windowRow(ns.Sounds.OPTION.recipe).Dropdown)
for _, r in ipairs(radios) do
    if r.text == L.SOUND_parchment then
        r.pick()
    end
end
expect(heard() == PARCHMENT, "picking a sound plays it")
setOption(ns.Sounds.OPTION.place, "note")
F.RunTimers()
expect(heard() == STROKE, "picking a short one plays it short, stopped by its timer")
setOption(ns.Sounds.OPTION.recipe, "none")
expect(heard() == "" and not ns.Sounds.Play("recipe"), "« Aucun »: nothing")
-- « Annuler les modifications » puts them back without playing them.
F.RunScript(window.Revert, "OnClick")
expect(ns.db.options[ns.Sounds.OPTION.recipe] == held[ns.Sounds.OPTION.recipe], "« Annuler les modifications » restores the sound")
expect(heard() == "", "quietly")
-- Under each sound list, « Écouter » plays the chosen sound again.
local plays = {}
for _, f in ipairs(window.rows) do
    if f.row.kind == "button" and f.row.text == L.SOUND_PLAY then
        plays[#plays + 1] = f
    end
end
local function play(i)
    F.RunScript(plays[i].Button, "OnClick")
    F.RunTimers()
end
expect(#plays == 2 and plays[1]:IsShown(), "an « Écouter » row under each sound list: " .. #plays)
if #plays == 2 then
    play(1)
    expect(heard() == QUILL, "the first plays the new recipe's quill")
    play(2)
    expect(heard() == STROKE, "the second the new place's stroke, whatever the quiet gap")
end
-- « Volume des sons » (Ikar, 2026-11-12): a share of each kit's own volume, asked of the game; at 100 % nothing asked.
-- 200 % by default (2026-11-13), so the visits above played at it.
local volume = optionRow(ns.Sounds.VOLUME)
local vo = volume and options:Range(volume)
expect(vo and vo[1] == 0 and vo[2] == 300 and volume.step == 10, "the volume slider, 0 to 300 in steps of 10")
expect(volume and volume.format and volume.format(35) == "35%", "shown as a percentage, as the game's own: "
    .. tostring(volume and volume.format and volume.format(35)))
if volume and #plays == 2 then
    windowRow(ns.Sounds.VOLUME).Slider:SetValue(50)
    expect(ns.db.options[ns.Sounds.VOLUME] == 50 and heard() == "", "dragging it plays nothing")
    play(1)
    expect(heard() == "3093@0.15", "at 50 %, half the quill's own 0.3, on the effects' channel")
    play(2)
    expect(heard() == "3093@0.15/200", "the stroke too, still stopped early")
    setOption(ns.Sounds.VOLUME, 0)
    play(1)
    expect(heard() == "" and not ns.Sounds.Play("recipe", true), "at 0 %: nothing, not even asked")
    setOption(ns.Sounds.VOLUME, 50)
    local setVolume = C_Sound.PlaySoundWithOptions
    C_Sound.PlaySoundWithOptions = nil
    play(1)
    expect(heard() == "3093", "a game without a volume per sound: the game's own level")
    C_Sound.PlaySoundWithOptions = setVolume
    setOption(ns.Sounds.VOLUME, 100)
    play(1)
    expect(heard() == "3093", "at 100 %: no volume asked, the game's own level")
    setOption(ns.Sounds.VOLUME, 300)
    play(1)
    expect(heard() == "3093@0.9", "at 300 %: the quill at 0.9 of full")
    setOption(ns.Sounds.OPTION.recipe, "parchment")
    heard()
    play(1)
    expect(heard() == "1209@1", "the parchment, whose own is 0.5: no more than full")
    F.RunScript(window.Revert, "OnClick")
    expect(ns.db.options[ns.Sounds.VOLUME] == 200 and ns.db.options[ns.Sounds.OPTION.recipe] == ns.Sounds.DEFAULTS.recipe
        and heard() == "", "« Annuler les modifications » puts it back to 200 %, quietly")
    play(1)
    expect(heard() == QUILL, "and the quill at twice its own")
end
-- « Par défaut »: every option back to its default, quietly, which « Annuler les modifications » gives back.
setOption("chat", false)
setOption("usedInMax", 3)
heard()
F.RunScript(window.Defaults, "OnClick")
F.RunTimers()
local off = {}
for _, row in ipairs(options:Rows()) do
    if ns.db.options[row.key] ~= ns.DB.DEFAULTS[row.key] then
        off[#off + 1] = row.key
    end
end
expect(#off == 0 and heard() == "", "« Par défaut » puts every option back to its default, quietly: " .. table.concat(off, ", "))
F.RunScript(window.Revert, "OnClick")
F.RunTimers()
expect(ns.db.options.chat == held.chat and ns.db.options.usedInMax == held.usedInMax and ns.db.options.width == held.width,
    "« Annuler les modifications » gives back what the window opened on")
-- « Suivre » ticked there docks the notebook on the professions window, and unticked lets it go.
do
    ProfessionsFrame:Show()
    ns.Notebook.Show(185)
    local follow = windowRow("follow")
    follow.Button:SetChecked(true)
    F.RunScript(follow.Button, "OnClick")
    expect(ns.db.options.follow == true and ns.Follow.IsDocked(), "« Suivre » ticked in the window docks the notebook")
    follow.Button:SetChecked(false)
    F.RunScript(follow.Button, "OnClick")
    expect(ns.db.options.follow == false and not ns.Follow.IsDocked(), "and unticked lets it go")
    ns.Notebook.Close()
    ProfessionsFrame:Hide()
end
-- A character the player no longer has, taken out of the notebook from the window's « Carnet » section (the review of
-- 2026-12-21: one deleted stayed on the others' lists for good): the others in a menu, each asked first; yes takes out
-- what it knows and visited, with a mark that keeps a copy of the notebook from bringing it back.
do
    local m, db = ns.book, ns.db
    local ghost = "Player-1234-0A17"
    local function elorah()
        return { name = "Elorah", class = "MAGE", seen = 100, known = { [2795] = true }, bags = {}, bank = {},
            profs = { [185] = 10 }, maxRanks = {} }
    end
    db.chars[ghost] = elorah()
    db.visits[9002] = { [ghost] = 1 }
    m:Invalidate()
    local pick
    for _, f in ipairs(window.rows) do
        if f.row.kind == "button" and f.row.text == L.OPT_FORGET_CHAR_PICK then
            pick = f
        end
    end
    expect(pick and pick.Button:GetText() == L.OPT_FORGET_CHAR_PICK, "the options window has no button to forget a character")
    local function menuEntry(text)
        F.lastMenu = nil
        if pick then
            F.RunScript(pick.Button, "OnClick")
        end
        return F.MenuItem(text)
    end
    local entry = menuEntry("Elorah")
    expect(entry and not F.MenuItem(m:CharName(m.me)) and not F.MenuItem(L.FORGET_CHAR_NONE),
        "the menu to forget a character doesn't list the other characters, and them alone")
    F.popup = nil
    if entry then
        entry.choose()
    end
    expect(F.popup and tostring(F.popup.text):find("Elorah", 1, true) and db.chars[ghost] ~= nil,
        "forgetting a character isn't asked first, or it is gone before the answer")
    -- no: it stays
    F.popup = nil
    expect(db.chars[ghost] ~= nil and db.forgottenChars[ghost] == nil, "a character is forgotten without a yes")
    -- yes: out of the notebook, said in the chat
    entry = menuEntry("Elorah")
    if entry then
        entry.choose()
    end
    F.printed = {}
    if F.popup then
        F.AcceptPopup()
    end
    F.RunTimers()
    expect(db.chars[ghost] == nil and db.forgottenChars[ghost] ~= nil and db.visits[9002] == nil,
        "a character forgotten is still in the notebook, or has no mark")
    expect(tostring(F.printed[#F.printed]):find(string.format(L.FORGET_CHAR_DONE, "Elorah"), 1, true),
        "nothing says the character is out of the notebook: " .. tostring(F.printed[#F.printed]))
    -- another character's copy of the notebook still holds it: it stays out
    local copy = ns.DB.Load({ version = ns.DB.VERSION, chars = { [ghost] = elorah() }, visits = { [9002] = { [ghost] = 1 } } },
        time())
    ns.DB.Merge(db, copy)
    expect(db.chars[ghost] == nil and db.visits[9002] == nil, "a copy of the notebook brings back a character forgotten")
    -- none left to forget: the menu says so, greyed
    local none = menuEntry(L.FORGET_CHAR_NONE)
    expect(none and not none:IsEnabled(), "no other character: the menu doesn't say so, greyed")
    db.forgottenChars[ghost] = nil
    m:Invalidate()
end
-- The notebook's own « Suivre » shows in the window.
F.RunScript(window.sections[4], "OnClick")
local followed = ns.db.options.follow
nb.head.follow:GetScript("OnClick")(nb.head.follow)
expect(ns.db.options.follow == not followed and windowRow("follow").Button:GetChecked() == not followed,
    "the notebook's « Suivre » ticks the window's box")
nb.head.follow:GetScript("OnClick")(nb.head.follow)
-- The trainer's price has its own option; the vendor's stays.
setOption("priceTrainer", false)
expect(steak and ns.Text.Price(steak) == nil, "the trainer's price hidden by its option")
expect(ns.Text.Price({ k = "vendor", cost = 1250 }) ~= nil, "the vendor's still shown")
defaultOption("priceTrainer")
expect(steak and ns.Text.Price(steak) ~= nil, "and back")
-- The page under AddOns: a frame of the addon's own, with nothing in the game's own lists of settings. What an addon
-- puts in those, the game's pages and its search then work with, and the game blames the addon for what they do
-- (KaLi Quest, for the Social page's Discord rows, 2026-11-12). On it, a button to the window, as FlareUI's page is to
-- its own.
local page = ns.Options.page
expect(page and F.settingsLayout == nil and F.settingsRegistered == page.category and #F.settingsPages == 1,
    "the page under AddOns is a frame of the addon's own: nothing of it in the game's lists of settings")
ns.Options.Close()
expect(page:Open() and SettingsPanel:IsShown() and F.settingsPage == page.category and page.frame:IsShown(),
    "it opens in the game's options")
local pageOpen = F.PageRow(page.category, L.OPTIONS)
expect(pageOpen and pageOpen.Button:GetText() == L.OPTIONS_OPEN and page.frame.Title:GetText() == ns.TITLE,
    "its title, and a button to the window")
local pageReport = F.PageRow(page.category, L.REPORT_TITLE)
expect(pageReport and pageReport.Button:GetText() == L.REPORT_OPEN, "and one to report a bug, as KaLi Quest's page has")
if pageReport then
    F.RunScript(pageReport.Button, "OnClick")
    local report = ns.Report.Frame()
    expect(report and report:IsShown(), "which opens the bug report")
    if report then
        report:Hide()
    end
end
if pageOpen then
    F.RunScript(pageOpen.Hover, "OnEnter")
    expect(tooltipHas(L.OPTIONS) and tooltipHas(L.OPTIONS_OPEN_TIP) and pageOpen.Light:IsShown(),
        "the row lights up under the pointer and says what it does")
    F.RunScript(pageOpen.Hover, "OnLeave")
    expect(not pageOpen.Light:IsShown() and not F.tooltip.shown, "and no more once it has left")
    F.RunScript(pageOpen.Button, "OnClick")
    expect(not SettingsPanel:IsShown() and SettingsPanel.skippedTransition and ns.Options.IsShown(),
        "which closes the game's options, without their game menu, and opens it")
    ns.Options.Close()
    page:Open()
    F.unapplied = true
    F.RunScript(pageOpen.Button, "OnClick")
    expect(SettingsPanel:IsShown() and F.popup and F.popup.which == "GAME_SETTINGS_CONFIRM_DISCARD" and not ns.Options.IsShown(),
        "with a change waiting for « Appliquer », the game asks first and the window waits")
    F.unapplied, F.popup = nil, nil
    SettingsPanel:Hide()
end
-- The game's options don't open from an addon in a fight: the page says so with the game's own line.
F.combat = true
local refusedBefore = #F.uiErrors
expect(page and not page:Open() and not SettingsPanel:IsShown() and #F.uiErrors == refusedBefore + 1,
    "in a fight the page doesn't open, and the game's line says why")
F.combat = false
ns.Options.Close()
run(KaLiRecipe_OnAddonCompartmentEnter, "KaLiRecipe", UIParent)
expect(tooltipHas(L.COMPARTMENT_CLICK), "the compartment's tooltip")
run(KaLiRecipe_OnAddonCompartmentClick, "KaLiRecipe", "LeftButton")
expect(ns.Notebook.IsShown(), "the compartment opens the notebook")
run(KaLiRecipe_OnAddonCompartmentClick, "KaLiRecipe", "RightButton")
expect(ns.Options.IsShown(), "a right click opens the options")
ns.Options.Close()
ns.Notebook.Close()

-- ---------- The minimap button and the information bars ----------
local mb = KaLiRecipeMinimapButton
expect(mb and mb:IsShown() and mb:GetParent() == Minimap, "the minimap button, on the minimap, shown by default")
local launcher = F.ldb.objects[ns.TITLE]
expect(launcher and launcher.type == "launcher" and launcher.label == ns.TITLE and launcher.icon, "a launcher for the bars (Titan Panel)")
if mb then
    run(mb:GetScript("OnClick"), mb, "LeftButton")
    expect(ns.Notebook.IsShown(), "the button opens the notebook")
    run(mb:GetScript("OnClick"), mb, "LeftButton")
    expect(not ns.Notebook.IsShown(), "and closes it")
    run(mb:GetScript("OnClick"), mb, "RightButton")
    expect(ns.Options.IsShown(), "a right click: the options")
    ns.Options.Close()
    run(mb:GetScript("OnEnter"), mb)
    expect(tooltipHas(L.COMPARTMENT_CLICK) and tooltipHas(L.DRAG_MOVE), "its tooltip, with the drag hint")
    run(mb:GetScript("OnLeave"), mb)
    run(mb:GetScript("OnDragStart"), mb)
    expect(mb.dragging, "a drag starts")
    run(ns.MinimapButton.DragTo, 90)
    run(mb:GetScript("OnDragStop"), mb)
    local _, rel, _, x, y = mb:GetPoint()
    expect(ns.db.ui.minimap == 90 and rel == Minimap and math.abs(x) < 0.001 and math.abs(y - 104) < 0.001,
        "dragged to the top, on the edge: " .. tostring(x) .. ", " .. tostring(y))
    setOption("minimapLock", true)
    run(mb:GetScript("OnDragStart"), mb)
    expect(not mb.dragging, "locked: a drag doesn't move it")
    run(mb:GetScript("OnEnter"), mb)
    expect(not tooltipHas(L.DRAG_MOVE), "and its tooltip doesn't offer it")
    defaultOption("minimapLock")
    setOption("minimap", false)
    expect(not mb:IsShown(), "the option hides it")
    defaultOption("minimap")
    expect(mb:IsShown(), "and shows it again, where it was")
end
if launcher then
    run(launcher.OnClick, UIParent, "LeftButton")
    expect(ns.Notebook.IsShown(), "the bar's button opens the notebook")
    ns.Notebook.Close()
    GameTooltip:SetOwner(UIParent)
    run(launcher.OnTooltipShow, GameTooltip)
    expect(tooltipHas(L.COMPARTMENT_CLICK) and tooltipHas(L.RIGHT_CLICK_OPTIONS) and not tooltipHas(L.DRAG_MOVE), "the bar's tooltip")
end

-- ---------- Commands, the report, the API check ----------
for _, command in ipairs({ "help", "options", "status", "data", "seen", "char", "forget", "forget 2543", "forget nothing", "report",
    "debug on", "debug events", "debug chat", "log", "errors", "clear", "debug off", "test", "bogus" }) do
    slash(command)
end
expect(ns.db.sightings[2543] == nil, "/kr forget forgets")
expect(type(ns.db.forgotten[2543]) == "number", "and leaves its mark")
expect(ns.Commands.DataText():find("recipes forgotten 1", 1, true), "/kr data counts it")
local report = ns.Report.Text()
expect(report:find("== api check ==", 1, true) and report:find("== notebook ==", 1, true), "the report's parts")
expect(not report:find("Ikar", 1, true) and not report:find("Ellandrieth", 1, true), "no character or NPC name in the report")
local r = ns.SelfCheck.Run()
expect(r.checked > 0, "the API check looks for things")
expect(#r.missing == 0, "nothing missing on the fake: " .. table.concat(r.missing, ", "))
local notAsAssumed = {}
for _, a in ipairs(r.assumed) do
    for _, w in ipairs(a.wrong) do
        notAsAssumed[#notAsAssumed + 1] = a.name .. ": " .. w
    end
end
expect(r.failing == 0, "every assumption holds on the fake: " .. table.concat(notAsAssumed, "; "))
-- The auction house's answer. A search whose answer was still due when the house closed isn't one the game left
-- unanswered, which the API check said of it before, with its chat line; only one the game was free to take, still
-- unanswered after the house stayed open long enough, is.
do
    local function ahCheck()
        for _, a in ipairs((ns.SelfCheck.Assumptions())) do
            if a.name == "auction house" then
                return a
            end
        end
    end
    local clock, later = time, 0
    time = function()
        return clock() + later
    end
    local function visit(busy, stay)
        AuctionHouseFrame:Show()
        F.Fire("AUCTION_HOUSE_SHOW")
        F.ahBusy = busy
        ns.Scan.QueryAuctions()
        F.ahBusy = nil
        later = later + stay
        F.Fire("AUCTION_HOUSE_CLOSED")
        AuctionHouseFrame:Hide()
        F.RunTimers()
        return ahCheck()
    end
    local quick = visit(nil, 2)
    expect(quick and #quick.wrong == 0 and tostring(quick.note):find("closed 2 s after the query", 1, true),
        "the house closed two seconds after the search: its answer was still due, nothing wrong: " .. tostring(quick and quick.wrong[1]))
    local behind = visit(true, 60)
    expect(behind and #behind.wrong == 0 and tostring(behind.note):find("sent behind another", 1, true),
        "sent behind another addon's search, the house closed a minute later: still due: " .. tostring(behind and behind.wrong[1]))
    local silent = visit(nil, 20)
    expect(silent and silent.wrong[1] == "the query had no answer in 20 s",
        "the game free to take it, the house open twenty seconds, no answer: named: " .. tostring(silent and silent.wrong[1]))
    AuctionHouseFrame:Show()
    F.Fire("AUCTION_HOUSE_SHOW")
    F.ahResults = {}
    F.Fire("AUCTION_HOUSE_BROWSE_RESULTS_UPDATED")
    F.Fire("AUCTION_HOUSE_CLOSED")
    AuctionHouseFrame:Hide()
    F.RunTimers()
    expect(#ahCheck().wrong == 0, "and its answer, come at the next visit, clears it")
    time = clock
end

-- ---------- Saved data refused: the model never made ----------
-- The addon then does nothing: a vendor, a loot, the bags and the professions window raise no error.
local bookKept = ns.book
ns.book = nil
F.Fire("MERCHANT_SHOW")
F.Fire("LOOT_READY")
F.Fire("BAG_UPDATE_DELAYED")
F.Fire("TRADE_SKILL_SHOW")
F.Fire("SKILL_LINES_CHANGED")
F.RunTimers()
F.Fire("MERCHANT_CLOSED")
ns.book = bookKept
expect(next(KaLiRecipeDevDB.errors or {}) == nil, "with no model, the events do nothing: " .. tostring(next(KaLiRecipeDevDB.errors or {})))

-- ---------- The probe ----------
if SlashCmdList.KRPROBE then
    for _, command in ipairs({ "", "window", "spellbook", "tooltip 2889", "trainer", "ah", "bank", "sounds", "volume", "show" }) do
        run(SlashCmdList.KRPROBE, command)
        F.RunTimers()
    end
    expect(type(KaLiRecipeProbeDB) == "table", "the probe keeps its report")
    local probed = KaLiRecipeProbeDB.report and KaLiRecipeProbeDB.report.volume
    expect(probed and tostring(probed.verdict):find("replaces", 1, true),
        "the probe's volume verdict, on the fake's game that replaces a kit's volume: " .. tostring(probed and probed.verdict))
end

-- ---------- Logout: the files as the game writes them ----------
-- The runner reads them back for the next sessions (run_tests.py, restart_problems).
F.Fire("PLAYER_LOGOUT")
local copy = KaLiRecipeCopyDB
expect(type(copy) == "table" and copy.owner == me and copy.writer == ns.VERSION, "this character's file gets its copy")
expect(copy and copy.data ~= ns.db and copy.data.sightings ~= ns.db.sightings, "a copy apart from the notebook")
local inNotebook, inCopy = 0, 0
for _ in pairs(ns.db.sightings) do
    inNotebook = inNotebook + 1
end
for _ in pairs(copy and copy.data.sightings or {}) do
    inCopy = inCopy + 1
end
expect(inNotebook > 0 and inCopy == inNotebook, "the copy holds every recipe: " .. inCopy .. " of " .. inNotebook)
expect(ns.db.meta.writer == ns.VERSION and type(ns.db.meta.written) == "number", "the notebook says who wrote it, and when")
local atDefault = {}
for key, v in pairs(ns.db.options) do
    if v == ns.DB.DEFAULTS[key] then
        atDefault[#atDefault + 1] = key
    end
end
expect(#atDefault == 0, "no option at its default stays in the file: " .. table.concat(atDefault, ", "))

-- ---------- Nothing went wrong on the way ----------
expect(#F.errors == 0, "errors reached the game's handler: " .. tostring(F.errors[1]))
expect(#F.templateErrors == 0, "template errors: " .. tostring(F.templateErrors[1]))
local distinct = 0
for msg in pairs(KaLiRecipeDevDB.errors or {}) do
    distinct = distinct + 1
    failures[#failures + 1] = "error kept: " .. tostring(msg)
end
return failures
