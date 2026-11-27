-- What the tracker allocates on its hot paths, held under budgets (Ikar 2026-11-27: "Take a look now more in depth for
-- the 2 other add-ons. You know the drill", after KaLi HUD's lean scenario; the profile of that day,
-- quest/tools/profile.py: each redraw of a 25 quests' log made 210 KB, a redraw that changed nothing included, at
-- each of the log's events, PLAYER_MONEY's, a zone's, the group's). A game of its own, the addon alone, the collector
-- stopped while each runs: what the addon's lines allocate (F.Trace, the family's fake's: what the game's calls make
-- for them with it, the fake frames' setters, the game's C, without), measured at its second run, the first after a
-- full collection paying for the Lua stack it gives back. The game's next-frame timer is 16 bytes in the fake: a path
-- that makes nothing is held to 32. Returns its failures, as a smoke does.
local F = FakeWoW
local failures = {}
local function expect(ok, what)
    if not ok then
        failures[#failures + 1] = what
    end
end

-- A log as in play: 25 quests under 7 headers, one to three objectives each, five with an item, two done, a tag on two;
-- ten tracked, three of them in a group of the player's own; everything open; two achievements tracked.
local rows, id = {}, 1000
for h, name in ipairs({ "Les Carmines", "Marais des Chagrins", "Strangleronce", "Désolace", "Guerrier", "Rotfang",
    "Divers" }) do
    rows[#rows + 1] = { isHeader = true, title = name }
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
            rows[#rows + 1] = { questID = id, title = "Quête numéro " .. id, level = 30, difficultyLevel = 30,
                suggestedGroup = 0, frequency = 0, isHeader = false, objectives = objectives,
                item = id % 5 == 0 and 5000 + id or nil, complete = id % 9 == 0 or nil }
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
local tickers, newTicker = {}, C_Timer.NewTicker
C_Timer.NewTicker = function(every, fn, iterations)
    tickers[#tickers + 1] = { every = every, fn = fn }
    return newTicker(every, fn, iterations)
end
F.Fire("ADDON_LOADED", "KaLiQuest")
F.Fire("PLAYER_LOGIN")
F.Fire("VARIABLES_LOADED")
F.Fire("PLAYER_ENTERING_WORLD", true, false)
F.Fire("QUEST_LOG_UPDATE")
F.RunTimers()
C_Timer.NewTicker = newTicker
local ns = KaLiQuestDev.ns
local db = KaLiQuestCharDB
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
local drawn = #ns.Tracker.lines
expect(drawn > 40, "setup: the whole log drawn, " .. drawn .. " lines")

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
-- (timers: the game's ones the path asks for, 16 bytes each in the fake, two at most but where said)
local function timersAlone(what, timers, kb, most)
    expect(kb * 1024 <= 16 * timers, string.format("%s makes %.0f bytes, the game's timers alone (the most: %s)", what,
        kb * 1024, most))
end
local function nothing(what, kb, most)
    timersAlone(what, 2, kb, most)
end
local function within(budget, what, kb, most)
    expect(kb <= budget, string.format("%s allocates %.1f KB, its budget %d KB (the most: %s)", what, kb, budget, most))
end

-- The log's events that change nothing, and the others the tracker redraws on (the game sends them all the time:
-- an objective anyone in the group moves, money looted, a subzone): every row drawn again, nothing made.
nothing("a redraw of the log at QUEST_LOG_UPDATE that changes nothing", allocated(fire("QUEST_LOG_UPDATE")))
nothing("UNIT_QUEST_LOG_CHANGED's redraw", allocated(fire("UNIT_QUEST_LOG_CHANGED", "player")))
nothing("PLAYER_MONEY's redraw", allocated(fire("PLAYER_MONEY")))
nothing("a subzone's redraw", allocated(fire("ZONE_CHANGED")))
nothing("a tracked achievement's redraw", allocated(fire("TRACKED_ACHIEVEMENT_UPDATE")))
expect(#ns.Tracker.lines == drawn, "the redraws draw the same lines")
-- and the game's own tables the log is read with: GetInfo makes one of 27 fields at each call, GetQuestObjectives and
-- GetQuestTagInfo one each, and they're read once a quest (QuestLog, Motion's scan through the leaderboards)
do
    local getInfo, objectives, tags = C_QuestLog.GetInfo, C_QuestLog.GetQuestObjectives, C_QuestLog.GetQuestTagInfo
    local calls = { info = 0, objectives = 0, tags = 0 }
    C_QuestLog.GetInfo = function(...)
        calls.info = calls.info + 1
        return getInfo(...)
    end
    C_QuestLog.GetQuestObjectives = function(...)
        calls.objectives = calls.objectives + 1
        return objectives(...)
    end
    C_QuestLog.GetQuestTagInfo = function(...)
        calls.tags = calls.tags + 1
        return tags(...)
    end
    F.Fire("QUEST_LOG_UPDATE")
    F.RunTimers()
    C_QuestLog.GetInfo, C_QuestLog.GetQuestObjectives, C_QuestLog.GetQuestTagInfo = getInfo, objectives, tags
    expect(calls.info == 0 and calls.objectives == 0 and calls.tags == 0, string.format(
        "a redraw of a log already read reads %d rows whole, %d quests' objectives and %d tags", calls.info,
        calls.objectives, calls.tags))
end
-- an objective's count up by one, as a kill makes it: its line written again, nothing made but its text, the game's
local function progress()
    local o = rows[2].objectives[1]
    o.count = (o.count + 1) % 6
    o.text = "Objectif 1 de la quête 1001 : " .. o.count .. "/6"
    F.Fire("QUEST_LOG_UPDATE")
    F.RunTimers()
end
nothing("an objective's progress", allocated(progress))
-- a quest tracked or untracked elsewhere: the model's settle, two sets and a list of its own
local function tracked()
    C_QuestLog.RemoveQuestWatch(1010)
    F.RunTimers()
    C_QuestLog.AddQuestWatch(1010)
    F.RunTimers()
end
-- (its line in Suivi let go while it isn't there, made again as it comes back)
within(1, "a quest untracked and tracked again", allocated(tracked))
-- a second passing: each frame's OnUpdate sixty times (the item buttons' range, their watcher), the area's ticker once
local updating = {}
for _, frame in ipairs(F.frames) do
    if frame.scripts.OnUpdate then
        updating[#updating + 1] = frame
    end
end
local ticket = { cancelled = false, Cancel = function() end }
nothing("a second passing", allocated(function()
    for _ = 1, 60 do
        for _, frame in ipairs(updating) do
            if frame:IsShown() then
                F.RunScript(frame, "OnUpdate", 0.016)
            end
        end
    end
    for _, t in ipairs(tickers) do
        t.fn(ticket)
    end
    F.RunTimers()
end))
-- a row hovered and left, Ctrl pressed over it
local row = ns.Tracker.QuestRows()[1003]
nothing("a row hovered, Ctrl pressed over it", allocated(function()
    F.RunScript(row, "OnEnter")
    F.Fire("MODIFIER_STATE_CHANGED", "LCTRL", 1)
    F.Fire("MODIFIER_STATE_CHANGED", "LCTRL", 0)
    F.RunScript(row, "OnLeave")
    F.RunTimers()
end))
-- (a budget in bytes, for the paths that make next to nothing)
local function bytes(budget, what, kb, most)
    expect(kb * 1024 <= budget, string.format("%s makes %.0f bytes, its budget %d (the most: %s)", what, kb * 1024, budget,
        most))
end
-- a fight begun and ended (the coverage of Blizzard's sections looked at again after it: the game's list of tasks a
-- table, GetTasksTable's)
bytes(256, "a fight begun and ended", allocated(function()
    F.combat = true
    F.Fire("PLAYER_REGEN_DISABLED")
    F.RunTimers()
    F.combat = false
    F.Fire("PLAYER_REGEN_ENABLED")
    F.RunTimers()
end))
-- the wheel, down and up (two timers each step: the next frame's, the bar's fade's)
timersAlone("the list scrolled down and up", 4, allocated(function()
    F.RunScript(ns.Tracker.frames.scroll, "OnMouseWheel", -1)
    F.RunTimers()
    F.RunScript(ns.Tracker.frames.scroll, "OnMouseWheel", 1)
    F.RunTimers()
end))
-- a zone entered: the API check's assumptions tried again (by design, the log's headers read whole there), and a redraw
within(30, "a zone entered", allocated(fire("ZONE_CHANGED_NEW_AREA")))
-- two of what it runs then, alone: the game's numbers held against the addon's (its list made once, the list of what
-- doesn't hold a table each time) and the coverage of Blizzard's other sections (the game's list of tasks, a table)
bytes(64, "the API check's game numbers tried again", allocated(function()
    ns.SelfCheck.Numbers()
end))
bytes(64, "the coverage of Blizzard's sections looked at again", allocated(function()
    ns.Coverage.Check()
end))
expect(next(KaLiQuestDevDB.errors or {}) == nil, "the lean paths err: " .. tostring(next(KaLiQuestDevDB.errors or {})))
return failures
