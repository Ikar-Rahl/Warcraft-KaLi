-- KaLi Recipe's profile in the fake game, piece by piece (recipe/tools/profile.py runs this after loading the addon; Ikar
-- 2026-11-27: "Take a look now more in depth for the 2 other add-ons. You know the drill"). Each piece run with the
-- collector stopped, every allocation charged to the addon's line that made it (F.Trace, the family's fake's,
-- tools/lua/fakewow.lua), on an account as in play: five characters knowing some hundred recipes each, three hundred
-- recipes seen at forty vendors, five bags full with two recipes in them, a full quest log. A hovered item's tooltip is
-- set again every 0.2 s by the game (its button's UpdateTooltip, ContainerFrame.lua), so each tooltip piece is that once.
-- PROFILE_RESULTS: each piece { name, total KB, the addon's lines { key "file:line", KB, runs } }. PROFILE_OUT: the
-- lines it prints as they are.
local F = FakeWoW
PROFILE_OUT, PROFILE_RESULTS = {}, {}
local function print(text)
    PROFILE_OUT[#PROFILE_OUT + 1] = text
end
local function piece(name, fn)
    local ok, kb, runs, total = pcall(F.Trace, fn)
    if not ok then
        print("  ! " .. name .. ": the piece raised: " .. tostring(kb))
        kb, runs, total = {}, {}, 0
    end
    local list, attributed = {}, 0
    for key, v in pairs(kb) do
        list[#list + 1] = { key = key, kb = v, runs = runs[key] or 0 }
        attributed = attributed + v
    end
    PROFILE_RESULTS[#PROFILE_RESULTS + 1] = { name = name, total = total, attributed = attributed, lines = list }
    return total
end

-- ---------- The account, as in play ----------
F.mapID, F.playerPos = 1457, { 0.5, 0.4 }
local rows = {}
for h = 1, 6 do
    rows[#rows + 1] = { isHeader = true, title = "Zone " .. h }
    for q = 1, 5 do
        if #rows < 31 then
            rows[#rows + 1] = { questID = 2000 + h * 10 + q, title = "Quête " .. h .. q, level = 30, isHeader = false }
        end
    end
end
F.SetLog(rows)
F.Fire("ADDON_LOADED", "KaLiRecipe")
local ns = KaLiRecipeDev.ns
local items = {}
for item in pairs(ns.RECIPE_ITEMS) do
    items[#items + 1] = item
end
table.sort(items)
for bag = 0, 4 do
    F.bags[bag] = {}
    for slot = 1, 16 do
        F.bags[bag][slot] = 30000 + bag * 100 + slot
    end
end
F.bags[0][3], F.bags[2][5] = items[10], items[20]
piece("login (PLAYER_LOGIN, its timers run)", function()
    F.Fire("PLAYER_LOGIN")
    F.RunTimers()
end)
local db = ns.db
local spells = {}
for spell in pairs(ns.RECIPES) do
    spells[#spells + 1] = spell
end
table.sort(spells)
for c = 1, 5 do
    local key = c == 1 and ns.Game.Key() or ("Player-1-" .. c)
    local ch = db.chars[key] or { known = {}, bags = {}, bank = {}, profs = {}, maxRanks = {} }
    ch.name = ch.name or ("Alt" .. c)
    db.chars[key] = ch
    ch.profs[185], ch.profs[197] = 150, 200
    for i = c, #spells, 7 do
        if i < 700 then
            ch.known[spells[i]] = true
        end
    end
end
for i = 1, 300 do
    db.sightings[spells[i * 3]] = { { k = "vendor", npc = 4000 + i % 40, map = 1457, x = 0.5, y = 0.5 } }
end
ns.book:Invalidate()
F.RunTimers()
local function memory()
    collectgarbage("collect")
    collectgarbage("collect")
    return collectgarbage("count")
end
print(string.format("== After login: %.0f KB in all (the fake game's with it)", memory()))

-- ---------- The pieces ----------
local function fire(event, ...)
    local args = { ... }
    return function()
        F.Fire(event, unpack(args))
        F.RunTimers()
    end
end
-- the tooltips: a recipe's item, the material the most recipes use, an item of no profession, a recipe's spell
local uses = {}
for _, row in pairs(ns.RECIPES) do
    for i = 7, #row, 2 do
        uses[row[i]] = (uses[row[i]] or 0) + 1
    end
end
local material, most = nil, 0
for item, n in pairs(uses) do
    if n > most or n == most and item < material then
        material, most = item, n
    end
end
local function tip(kind, id)
    return function()
        GameTooltip:ClearLines()
        F.tooltip.lines = {}
        if kind == "item" then
            GameTooltip:SetItemByID(id)
        else
            GameTooltip:SetSpellByID(id)
        end
    end
end
local tips = { { "a recipe's item", tip("item", items[30]) }, { "a material used in " .. most .. " recipes",
    tip("item", material) }, { "an item of no profession", tip("item", 30001) },
    { "a recipe's spell", tip("spell", spells[9]) } }
for _, t in ipairs(tips) do
    t[2]()
    piece("a tooltip set again (every 0.2 s while hovered): " .. t[1], t[2])
end

local bags = fire("BAG_UPDATE_DELAYED")
bags()
piece("BAG_UPDATE_DELAYED, five bags full, two recipes", bags)
-- the bags open, their buttons marked at each of the bags' updates (Blizzard's UpdateItems, hooked)
for bag = 0, 4 do
    for slot = 1, 16 do
        F.BagButton(bag, slot)
    end
end
ContainerFrame1:Show()
local function bagsDrawn()
    ContainerFrame1:UpdateItems()
end
bagsDrawn()
piece("the bags open, their 80 buttons marked again (UpdateItems)", bagsDrawn)
-- a vendor's window with ten items, two recipes among them, drawn again (MerchantFrame_UpdateMerchantInfo, hooked)
F.npc, F.npcName = "Creature-0-1-0-1-4223-0001", "Ellandrieth"
F.merchant = { 159, items[40], 2589, items[41], 2592, 2996, 4306, 2321, 4291, 2605 }
MerchantFrame:Show()
F.Fire("MERCHANT_SHOW")
F.RunTimers()
local function vendorDrawn()
    MerchantFrame_UpdateMerchantInfo()
    F.Fire("MERCHANT_UPDATE")
    F.RunTimers()
end
vendorDrawn()
piece("a vendor's window drawn again, its slots marked (MERCHANT_UPDATE)", vendorDrawn)
F.Fire("MERCHANT_CLOSED")
MerchantFrame:Hide()
F.RunTimers()
local log = fire("QUEST_LOG_UPDATE")
log()
piece("QUEST_LOG_UPDATE, 25 quests read already", log)

-- The notebook (Ikar 2026-11-27, in game: "kali receipt 18mb when opened"): opened on cooking, its rows drawn; the
-- item names it shows loading meanwhile, the game's GET_ITEM_INFO_RECEIVED one a frame, thirty of them; a letter
-- typed in its search. Each piece's whole, and what stays once the collector has run (the rows' frames, kept).
do
    local nb
    local before = memory()
    piece("the notebook opened on cooking, its rows drawn", function()
        ns.Notebook.Open(185)
        F.RunTimers()
    end)
    print(string.format("== The notebook opened: %.0f KB more kept (its frames, its rows)", memory() - before))
    local function namesLoading()
        for i = 1, 30 do
            F.Fire("GET_ITEM_INFO_RECEIVED", 30000 + i, true)
            F.RunTimers()
        end
    end
    namesLoading()
    piece("the notebook open, 30 item names loading (one a frame)", namesLoading)
    nb = ns.Notebook.Frame()
    local function typed()
        nb.search:SetText("pa")
        F.RunScript(nb.search, "OnTextChanged")
        F.RunTimers()
        nb.search:SetText("")
        F.RunScript(nb.search, "OnTextChanged")
        F.RunTimers()
    end
    typed()
    piece("the notebook's search: two letters typed and taken back", typed)
    local refresh = function()
        ns.Notebook.Refresh()
    end
    refresh()
    piece("the notebook drawn again, nothing changed (each change of the notebook while open)", refresh)
    ns.Notebook.Close()
    F.RunTimers()
end

-- each event the addon listens to, once (the windows' own pieces open them first: a vendor, a trainer, the house)
local events = {}
for _, frame in ipairs(F.frames) do
    for event in pairs(frame.events or {}) do
        events[event] = true
    end
end
local skip = { ADDON_LOADED = true, PLAYER_LOGIN = true, PLAYER_LOGOUT = true, MERCHANT_SHOW = true,
    TRAINER_SHOW = true, AUCTION_HOUSE_SHOW = true, LOOT_READY = true, QUEST_DETAIL = true, QUEST_COMPLETE = true }
local names = {}
for event in pairs(events) do
    if not skip[event] then
        names[#names + 1] = event
    end
end
table.sort(names)
local byEvent = {}
for _, event in ipairs(names) do
    local f = fire(event)
    pcall(f)
    byEvent[#byEvent + 1] = { event = event, kb = piece("event " .. event, f) }
end
table.sort(byEvent, function(a, b)
    return a.kb > b.kb
end)
print("== Each event once, what the addon allocates for it (KB), the most first")
for _, e in ipairs(byEvent) do
    print(string.format("  %8.2f  %s", e.kb, e.event))
end
