-- What the addon allocates on its hot paths, held under budgets (Ikar 2026-11-27: "Take a look now more in depth for
-- the 2 other add-ons. You know the drill", after KaLi HUD's lean scenario; the profile of that day,
-- recipe/tools/profile.py: a hovered material's tooltip, set again by the game every 0.2 s, made 56 KB each time for one
-- of 310 recipes, each QUEST_LOG_UPDATE 42 KB of the game's tables, each update of the professions window's list one
-- table of 42 fields for each of its recipes). A game of its own, the addon alone, the collector stopped while each
-- runs: what the addon's lines allocate (F.Trace, the family's fake's: what the game's calls make for them with it, the
-- fake frames' setters, the game's C, without), once warmed. The game's next-frame timer is 16 bytes in the fake.
-- Returns its failures, as a smoke does.
local F = FakeWoW
local failures = {}
local function expect(ok, what)
    if not ok then
        failures[#failures + 1] = what
    end
end

-- An account as in play: five characters knowing some hundred recipes each, three hundred recipes seen at forty
-- vendors, five bags full with two recipes in them, a full quest log.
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
local items, spells = {}, {}
for item in pairs(ns.RECIPE_ITEMS) do
    items[#items + 1] = item
end
table.sort(items)
for spell in pairs(ns.RECIPES) do
    spells[#spells + 1] = spell
end
table.sort(spells)
for bag = 0, 4 do
    F.bags[bag] = {}
    for slot = 1, 16 do
        F.bags[bag][slot] = 30000 + bag * 100 + slot
        F.BagButton(bag, slot)
    end
end
F.bags[0][3], F.bags[2][5] = items[10], items[20]
-- (their data loaded: their tooltips say more than their names, as a loaded recipe's does)
F.itemTooltips[items[10]], F.itemTooltips[items[20]] = { "Recette", "Apprend une recette." }, { "Recette" }
-- an item a known recipe makes, so the bags' marks look for who makes it
local crafted
for _, spell in ipairs(spells) do
    local product = ns.RECIPES[spell][6]
    if product and product ~= 0 then
        crafted = product
        break
    end
end
F.bags[1][7] = crafted
F.Fire("PLAYER_LOGIN")
F.RunTimers()
-- (the world map shut, as most of the time: open, its pins follow each change)
WorldMapFrame:Hide()
local db = ns.db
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

-- what fn's lines of the addon allocate, in KB, once warmed, and those lines, the most first
local function allocated(fn)
    fn()
    local kb, _, _, addon = F.Trace(fn)
    local lines = {}
    for key, v in pairs(kb) do
        lines[#lines + 1] = { key, v }
    end
    table.sort(lines, function(a, b)
        return a[2] > b[2]
    end)
    for i, l in ipairs(lines) do
        lines[i] = string.format("%s %.0f bytes", l[1], l[2] * 1024)
    end
    return addon, table.concat(lines, ", ", 1, math.min(#lines, 4))
end
local function fire(event, ...)
    local args = { ... }
    return function()
        F.Fire(event, unpack(args))
        F.RunTimers()
    end
end
-- (timers: the game's ones the path asks for, 16 bytes each in the fake)
local function timersAlone(what, timers, kb, most)
    expect(kb * 1024 <= 16 * timers, string.format("%s makes %.0f bytes, the game's timers alone (the most: %s)", what,
        kb * 1024, most))
end
local function within(budget, what, kb, most)
    expect(kb <= budget, string.format("%s allocates %.1f KB, its budget %d KB (the most: %s)", what, kb, budget, most))
end
local BUDGET_PROFESSIONS, BUDGET_SPELLS = 736, 16
local function bytes(budget, what, kb, most)
    expect(kb * 1024 <= budget, string.format("%s makes %.0f bytes, its budget %d (the most: %s)", what, kb * 1024, budget,
        most))
end

-- The tooltips, each set again as the game does every 0.2 s while hovered: the lines the notebook kept, written again.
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
-- (its tooltip says « Composant d'artisanat » in the game's blue, whose colour the addon notes)
F.itemTooltips[material] = { "Composant d’artisanat" }
PROFESSIONS_USED_IN_COOKING = "Composant d’artisanat"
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
timersAlone("a recipe's item's tooltip set again", 0, allocated(tip("item", items[30])))
timersAlone("the tooltip of a material of " .. most .. " recipes set again", 0, allocated(tip("item", material)))
timersAlone("an item's of no profession set again", 0, allocated(tip("item", 30001)))
timersAlone("a recipe's spell's tooltip set again", 0, allocated(tip("spell", spells[9])))
expect(F.tooltip.lines[2] ~= nil, "setup: the spell's tooltip has the notebook's lines")
-- The log's events, read already: nothing made, and the game's GetInfo not asked (a table of 27 fields each).
timersAlone("QUEST_LOG_UPDATE, the log read already", 2, allocated(fire("QUEST_LOG_UPDATE")))
do
    local getInfo, calls = C_QuestLog.GetInfo, 0
    C_QuestLog.GetInfo = function(...)
        calls = calls + 1
        return getInfo(...)
    end
    F.Fire("QUEST_LOG_UPDATE")
    F.RunTimers()
    C_QuestLog.GetInfo = getInfo
    expect(calls == 0, "the log read already reads " .. calls .. " rows whole at QUEST_LOG_UPDATE")
end
-- A skill point gained, a spell learned, the professions and the spells read already: nothing made but what the
-- reading itself makes, and nothing kept. Each event made a function anew and kept it with its wrapper for the session
-- (the review of 2026-12-21: 230 bytes an event, 3.5 MB after fifteen thousand).
do
    bytes(BUDGET_PROFESSIONS, "SKILL_LINES_CHANGED, the professions read already", allocated(fire("SKILL_LINES_CHANGED")))
    bytes(BUDGET_SPELLS, "LEARNED_SPELL_IN_SKILL_LINE, the spells read already",
        allocated(fire("LEARNED_SPELL_IN_SKILL_LINE")))
    local function kept(event)
        collectgarbage("collect")
        local before = collectgarbage("count")
        for _ = 1, 200 do
            F.Fire(event)
            F.RunTimers()
        end
        collectgarbage("collect")
        return (collectgarbage("count") - before) * 1024 / 200
    end
    for _, event in ipairs({ "SKILL_LINES_CHANGED", "LEARNED_SPELL_IN_SKILL_LINE" }) do
        local each = kept(event)
        expect(each < 8, string.format("%s keeps %.0f bytes each time, for the whole session", event, each))
    end
end
-- A loot (BAG_UPDATE_DELAYED): the bags read again, the game's table read for each recipe's slot alone (two here), and
-- nothing made of the addon's own (the game's tables counted apart, by a stand-in that makes none).
do
    local slotInfo, kept, calls = C_Container.GetContainerItemInfo, {}, 0
    C_Container.GetContainerItemInfo = function(bag, slot)
        calls = calls + 1
        local key = bag * 100 + slot
        kept[key] = kept[key] or slotInfo(bag, slot)
        return kept[key]
    end
    timersAlone("a loot, the bags full", 2, allocated(fire("BAG_UPDATE_DELAYED")))
    C_Container.GetContainerItemInfo = slotInfo
    expect(calls == 4, "a loot reads " .. (calls / 2) .. " bags' slots whole, the two recipes' alone in each run")
end
-- The bags open, their buttons marked again at each of the bags' updates: nothing made for one.
ContainerFrame1:Show()
timersAlone("the open bags' 80 buttons marked again", 0, allocated(function()
    ContainerFrame1:UpdateItems()
end))
-- The professions window, its list updated (at each craft, each change of the bags while it shows): each recipe read
-- whole once a session, its category read with it.
F.openProfession = 185
F.windowRecipes = {}
for i = 1, 150 do
    F.windowRecipes[i] = spells[i]
end
ProfessionsFrame:Show()
F.Fire("TRADE_SKILL_SHOW")
F.RunTimers()
do
    local recipeInfo, calls = C_TradeSkillUI.GetRecipeInfo, 0
    C_TradeSkillUI.GetRecipeInfo = function(...)
        calls = calls + 1
        return recipeInfo(...)
    end
    F.Fire("TRADE_SKILL_LIST_UPDATE")
    F.RunTimers()
    C_TradeSkillUI.GetRecipeInfo = recipeInfo
    expect(calls == 0, "the window's list updated reads " .. calls .. " of its 150 recipes whole again")
end
-- (the game's list of the window's recipes, a table, made by a stand-in that makes none)
do
    local filtered = C_TradeSkillUI.GetFilteredRecipeIDs
    local list = filtered()
    C_TradeSkillUI.GetFilteredRecipeIDs = function()
        return list
    end
    timersAlone("the professions window's list updated", 4, allocated(fire("TRADE_SKILL_LIST_UPDATE")))
    C_TradeSkillUI.GetFilteredRecipeIDs = filtered
end
-- The notebook's index of the data (which items teach, make or use what), made at login and kept: an entry of one
-- value holds the value, not a list (some 400 KB less, 2026-11-27).
do
    local m = ns.book
    m.index = nil
    local kb = select(4, F.Trace(function()
        m:ItemsForSpell(spells[1])
    end))
    within(600, "the notebook's index", kb, "")
end
ProfessionsFrame:Hide()
F.Fire("TRADE_SKILL_CLOSE")
F.RunTimers()
-- The notebook open, an item's name loading (the game's GET_ITEM_INFO_RECEIVED, many while it shows: Ikar 2026-11-27,
-- in game, "kali receipt 18mb when opened"): the list drawn again, what holds names let go, the recipes' info kept
-- (each name had let the whole cache go, every recipe of the profession worked out again: 700 KB a name in the profile).
do
    -- (the categories' names as the game gives them once the professions window has shown the profession, and the
    -- places', a table of the game's each time: counted by stand-ins)
    local categoryInfo, mapInfo, calls = C_TradeSkillUI.GetCategoryInfo, C_Map.GetMapInfo, 0
    C_TradeSkillUI.GetCategoryInfo = function(cat)
        calls = calls + 1
        return { categoryID = cat, name = "Catégorie " .. cat }
    end
    C_Map.GetMapInfo = function(map)
        calls = calls + 1
        return mapInfo(map)
    end
    ns.Notebook.Open(185)
    F.RunTimers()
    local shown = ns.book:Split(ns.book.me, 185).known[1]
    local info = shown and ns.book:Info(shown)
    calls = 0
    bytes(13824, "the notebook open, a name the data names loading", allocated(fire("GET_ITEM_INFO_RECEIVED", material, true)))
    expect(calls == 0, "the notebook drawn again asks the game " .. calls .. " times for its categories' and places' names")
    expect(info ~= nil and ns.book:Info(shown) == info, "an item's name that loads lets the recipes' info go")
    -- (another item's: the game sends one for every item any addon asks about)
    timersAlone("the notebook open, another item's name loading", 0, allocated(fire("GET_ITEM_INFO_RECEIVED", 30001, true)))
    -- a change of the notebook (a recipe noted, learnt, an item moved): its list drawn again, the recipes' info kept
    bytes(98304, "the notebook open, a change of it", allocated(function()
        ns.book:Invalidate()
        ns.Changed()
        F.RunTimers()
    end))
    expect(ns.book:Info(shown) == info, "a change of the notebook makes the recipes' info again")
    C_TradeSkillUI.GetCategoryInfo, C_Map.GetMapInfo = categoryInfo, mapInfo
    ns.Notebook.Close()
    F.RunTimers()
end
expect(next(KaLiRecipeDevDB.errors or {}) == nil, "the lean paths err: " .. tostring(next(KaLiRecipeDevDB.errors or {})))
return failures
