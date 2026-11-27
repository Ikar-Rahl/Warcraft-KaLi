-- KaLi Quest's profile in the fake game, piece by piece (quest/tools/profile.py runs this after loading the addon; Ikar
-- 2026-11-27: "Take a look now more in depth for the 2 other add-ons. You know the drill"). Each piece run with the
-- collector stopped, every allocation charged to the addon's line that made it (F.Trace, the family's fake's,
-- tools/lua/fakewow.lua), on a log as in play: 25 quests under 7 headers, ten of them tracked, three in a group of the
-- player's own, everything open, two achievements tracked. PROFILE_RESULTS: each piece { name, total KB, the addon's
-- lines { key "file:line", KB, runs } }, for profile.py to print with each line's text. PROFILE_OUT: the lines it
-- prints as they are.
local F = FakeWoW
PROFILE_OUT, PROFILE_RESULTS = {}, {}
local function print(text)
    PROFILE_OUT[#PROFILE_OUT + 1] = text
end
-- A piece traced and kept for profile.py: its name, its whole, its lines.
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

-- ---------- The log, as in play ----------
local function header(title)
    return { isHeader = true, title = title }
end
local function quest(id, title, extra)
    local row = { questID = id, title = title, level = 30, difficultyLevel = 30, suggestedGroup = 0, frequency = 0,
        isHeader = false }
    for k, v in pairs(extra or {}) do
        row[k] = v
    end
    return row
end
local rows, id = {}, 1000
for h, name in ipairs({ "Les Carmines", "Marais des Chagrins", "Strangleronce", "Désolace", "Guerrier", "Rotfang",
    "Divers" }) do
    rows[#rows + 1] = header(name)
    for _ = 1, h <= 4 and 5 or 2 do
        id = id + 1
        if id <= 1025 then
            local objectives = {}
            for o = 1, (id % 3) + 1 do
                local need = 4 + o * 2
                local have = (id + o) % need
                objectives[o] = { text = string.format("Objectif %d de la quête %d : %d/%d", o, id, have, need),
                    count = have, required = need, finished = false }
            end
            rows[#rows + 1] = quest(id, "Quête numéro " .. id, { objectives = objectives,
                item = id % 5 == 0 and 5000 + id or nil, complete = id % 9 == 0 or nil })
        end
    end
end
F.SetLog(rows)
F.tags = { [1004] = { tagID = 81, tagName = "Donjon" }, [1017] = { tagID = 1, tagName = "Élite" } }
F.achievements = { 501, 502 }
F.achievementInfo[501] = { name = "Explorer les Carmines", description = "Explorer les Carmines.",
    criteria = { { text = "Lac Everstill" }, { text = "Tour d'Ilgalar", done = true }, { text = "Gué de Stonewatch" } } }
F.achievementInfo[502] = { name = "Cinquante quêtes", description = "Terminer 50 quêtes.",
    criteria = { { text = "Quêtes terminées" } } }

-- the game's tickers, kept to play a second passing (each at its own rate)
local tickers, newTicker = {}, C_Timer.NewTicker
C_Timer.NewTicker = function(every, fn, iterations)
    tickers[#tickers + 1] = { every = every, fn = fn }
    return newTicker(every, fn, iterations)
end
F.Fire("ADDON_LOADED", "KaLiQuest")
piece("login (PLAYER_LOGIN to the world entered, the log read, its timers run)", function()
    F.Fire("PLAYER_LOGIN")
    F.Fire("VARIABLES_LOADED")
    F.Fire("PLAYER_ENTERING_WORLD", true, false)
    F.Fire("QUEST_LOG_UPDATE")
    F.RunTimers()
end)
C_Timer.NewTicker = newTicker
local ns = KaLiQuestDev.ns
local db = KaLiQuestCharDB
-- ten tracked, in Quêtes, three moved into a group of their own; everything open
for i = 1001, 1010 do
    C_QuestLog.AddQuestWatch(i)
end
F.RunTimers()
local group = ns.model:CreateGroup("Donjons")
ns.model:MoveQuests({ 1011, 1012, 1013 }, group.id)
for _, c in ipairs(ns.Categories.ORDER) do
    db.open.categories[c] = true
end
db.open.categories.journal, db.open.categories.mine = true, true
for _, g in ipairs(db.groups) do
    db.open.groups[g.id] = true
end
for _, r in ipairs(rows) do
    if r.isHeader then
        db.open.headers[r.title] = true
    end
end
F.Fire("QUEST_LOG_UPDATE")
F.RunTimers()
local function memory()
    collectgarbage("collect")
    collectgarbage("collect")
    return collectgarbage("count")
end
print(string.format("== After login: %.0f KB in all (the fake game's with it); %d lines drawn", memory(),
    #ns.Tracker.lines))

-- ---------- The pieces ----------
local function fire(event, ...)
    local args = { ... }
    return function()
        F.Fire(event, unpack(args))
        F.RunTimers()
    end
end
local logUpdate = fire("QUEST_LOG_UPDATE")
logUpdate()
piece("QUEST_LOG_UPDATE, nothing changed (the log redrawn)", logUpdate)
local money = fire("PLAYER_MONEY")
money()
piece("PLAYER_MONEY (a redraw, no log event)", money)
-- an objective's count up by one, as a kill makes it
local function progress()
    local o = rows[2].objectives[1]
    o.count = (o.count + 1) % 6
    o.text = "Objectif 1 de la quête 1001 : " .. o.count .. "/6"
    F.Fire("QUEST_LOG_UPDATE")
    F.RunTimers()
end
progress()
piece("an objective progressed, QUEST_LOG_UPDATE", progress)

-- a second passing: each frame's OnUpdate sixty times, each ticker as many times as it ticks in a second
local updating = {}
for _, frame in ipairs(F.frames) do
    if frame.scripts.OnUpdate then
        updating[#updating + 1] = frame
    end
end
local ticket = { cancelled = false, Cancel = function() end }
local function second()
    for _ = 1, 60 do
        for _, frame in ipairs(updating) do
            if frame.scripts.OnUpdate and frame:IsShown() then
                F.RunScript(frame, "OnUpdate", 0.016)
            end
        end
    end
    for _, t in ipairs(tickers) do
        for _ = 1, math.floor(1 / (t.every or 1) + 0.5) do
            t.fn(ticket)
        end
    end
    F.RunTimers()
end
second()
piece("a second, nothing happening (" .. #updating .. " frames' OnUpdate sixty times, " .. #tickers .. " tickers)",
    second)

-- a quest's row hovered and left, and the Ctrl key pressed over it
local row = ns.Tracker.QuestRows()[1003]
local function hovered()
    F.RunScript(row, "OnEnter")
    F.RunScript(row, "OnLeave")
    F.RunTimers()
end
hovered()
piece("a quest's row hovered and left", hovered)
local function ctrl()
    F.RunScript(row, "OnEnter")
    F.Fire("MODIFIER_STATE_CHANGED", "LCTRL", 1)
    F.Fire("MODIFIER_STATE_CHANGED", "LCTRL", 0)
    F.RunScript(row, "OnLeave")
    F.RunTimers()
end
ctrl()
piece("a row hovered, Ctrl pressed and let go over it", ctrl)
-- the player's group closed and opened again
local function groupFrame()
    for _, f in ipairs(ns.Tracker.pools.group.frames) do
        if f:IsShown() and f.line and f.line.group and f.line.group.id == group.id then
            return f
        end
    end
end
local function toggled()
    F.RunScript(groupFrame(), "OnClick", "LeftButton")
    F.RunTimers()
    F.RunScript(groupFrame(), "OnClick", "LeftButton")
    F.RunTimers()
end
toggled()
piece("a group closed and opened again", toggled)
local function fought()
    F.combat = true
    F.Fire("PLAYER_REGEN_DISABLED")
    F.RunTimers()
    F.combat = false
    F.Fire("PLAYER_REGEN_ENABLED")
    F.RunTimers()
end
fought()
piece("a fight begun and ended", fought)
local function wheel()
    F.RunScript(ns.Tracker.frames.scroll, "OnMouseWheel", -1)
    F.RunTimers()
    F.RunScript(ns.Tracker.frames.scroll, "OnMouseWheel", 1)
    F.RunTimers()
end
wheel()
piece("the list scrolled down and up", wheel)

-- each event the addon listens to, once, as the game sends it in play (a unit's for the player's)
local events = {}
for _, frame in ipairs(F.frames) do
    for event in pairs(frame.events or {}) do
        events[event] = true
    end
end
local skip = { ADDON_LOADED = true, PLAYER_LOGIN = true, PLAYER_ENTERING_WORLD = true, PLAYER_LOGOUT = true,
    VARIABLES_LOADED = true, QUEST_REMOVED = true, QUEST_TURNED_IN = true, QUEST_ACCEPTED = true,
    PLAYER_REGEN_DISABLED = true, PLAYER_REGEN_ENABLED = true, ACHIEVEMENT_EARNED = true }
local names = {}
for event in pairs(events) do
    if not skip[event] then
        names[#names + 1] = event
    end
end
table.sort(names)
-- (with what the game sends with them, where the addon reads it)
local payloads = { QUEST_DATA_LOAD_RESULT = { 1001, true }, QUEST_WATCH_LIST_CHANGED = { 1001, true },
    PLAYER_INSIDE_QUEST_BLOB_STATE_CHANGED = { 1001, true }, CVAR_UPDATE = { "questPOI", "1" },
    MODIFIER_STATE_CHANGED = { "LSHIFT", 1 } }
local byEvent = {}
for _, event in ipairs(names) do
    local f = fire(event, unpack(payloads[event] or { event:find("^UNIT_") and "player" or nil }))
    f()
    byEvent[#byEvent + 1] = { event = event, kb = piece("event " .. event, f) }
end
table.sort(byEvent, function(a, b)
    return a.kb > b.kb
end)
print("== Each event once, what the addon allocates for it (KB), the most first")
for _, e in ipairs(byEvent) do
    print(string.format("  %8.2f  %s", e.kb, e.event))
end

-- the time of a redraw, the collector running
collectgarbage("collect")
local t = os.clock()
for _ = 1, 20 do
    logUpdate()
end
print(string.format("== Time: a redraw of the log %.2f ms (the fake game's: Lua slower than the game's, its global "
    .. "lookups through a metatable)", (os.clock() - t) * 1000 / 20))
