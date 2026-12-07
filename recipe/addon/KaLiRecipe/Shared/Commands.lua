-- Copied from shared/addon/Commands.lua by tools/sync_shared.py: edit the source, not this copy.
-- Slash commands, shared by the KaLi addons: the dispatcher, and the commands every addon has for debugging (debug,
-- log, errors, clear, test, report). The addon's Core/Commands.lua adds its own with Commands.Add, sets
-- ns.Commands.StatusText for /status and the report, then calls Commands.Register.
local ADDON, ns = ...
local L = ns.L

local Commands = {}
ns.Commands = Commands

local say = ns.Say
local COMMANDS = {}
-- Commands that run before the saved data has loaded and been accepted; the others wait for it.
local ANYTIME = {}

-- fn(rest), rest being what follows the command's word. anytime: it doesn't need the saved data.
function Commands.Add(name, fn, anytime)
    COMMANDS[name] = fn
    ANYTIME[name] = anytime or nil
end

function Commands.OnOff(v)
    return v and L.ON or L.OFF
end

local function runTests()
    local loaded, reason = C_AddOns.LoadAddOn(ADDON .. "_Tests")
    local tests = _G[ADDON .. "Tests"]
    if not loaded or not tests then
        say(string.format(L.TESTS_MISSING, tostring(reason)))
        return
    end
    local report = tests.Run()
    -- With the game's build: a run is the game's own word on that build, and a later patch may answer otherwise.
    ns.DevDB().lastTests = { when = date("%Y-%m-%d %H:%M:%S"), version = ns.VERSION, build = select(2, GetBuildInfo()),
        summary = report.summary, text = report.text }
    say(report.summary)
    ns.Debug.ShowText("tests", report.text)
end

Commands.Add("report", function()
    ns.Report.Open()
end, true)
Commands.Add("debug", function(rest)
    local d = ns.DevDB()
    if rest == "on" or rest == "off" then
        d.debug = rest == "on"
    elseif rest == "events" then
        d.events = not d.events
    elseif rest == "chat" then
        d.chat = not d.chat
    end
    say(string.format(L.DEBUG, Commands.OnOff(d.debug), Commands.OnOff(d.events), Commands.OnOff(d.chat)))
end, true)
Commands.Add("log", function()
    ns.Debug.ShowText("log", ns.Debug.LogText())
end, true)
Commands.Add("errors", function()
    ns.Debug.ShowText("errors", ns.Debug.ErrorsText())
end, true)
Commands.Add("clear", function()
    ns.Debug.Clear()
    say(L.DONE)
end, true)
Commands.Add("test", runTests, true)

-- The game's own settings for testing addons (Blizzard's CVars list): each makes it restrict addons, and hide values
-- from them, all the time, as in a fight, an encounter, a Mythic+ key, a PvP match, on a restricted map or in chat
-- lockdown. The test addon puts them on and off (its /restrict); the report says how many are on, whoever did it.
Commands.RESTRICTIONS = { "addonCombatRestrictionsForced", "addonEncounterRestrictionsForced",
    "addonChallengeModeRestrictionsForced", "addonPvPMatchRestrictionsForced", "addonMapRestrictionsForced",
    "addonChatRestrictionsForced" }
-- How many of them are on, of how many.
function Commands.Forced()
    local on = 0
    for _, name in ipairs(Commands.RESTRICTIONS) do
        if ns.Call(C_CVar.GetCVar, name) == "1" then
            on = on + 1
        end
    end
    return on, #Commands.RESTRICTIONS
end

-- A word the addon doesn't know may be one of its test addon's commands (<Addon>Tests.Commands), for testing alone and
-- never in the addon players get (Ikar 2026-12-07: "I would prefer it in my test addon, not on the public one"): the
-- test addon is loaded for it where it's installed, for one of its words alone (TEST_WORDS, which a test of
-- shared/tests/Commands.lua checks against its commands): a word mistyped loaded it whole for the session (the review
-- of 2026-12-07).
Commands.TEST_WORDS = { restrict = true }
local function testCommand(cmd)
    if cmd == "" then
        return nil
    end
    if not _G[ADDON .. "Tests"] then
        if not Commands.TEST_WORDS[cmd] then
            return nil
        end
        ns.Call(C_AddOns.LoadAddOn, ADDON .. "_Tests")
    end
    local tests = _G[ADDON .. "Tests"]
    local commands = type(tests) == "table" and tests.Commands
    return type(commands) == "table" and commands[cmd] or nil
end

-- id: the SlashCmdList key ("KALIQUEST"); slashes: { "/kq", "/kaliquest" }. o.ready() says whether the saved data
-- has loaded and been accepted; o.unknown(word) answers a word no command has.
function Commands.Register(id, slashes, o)
    for i, slash in ipairs(slashes) do
        _G["SLASH_" .. id .. i] = slash
    end
    SlashCmdList[id] = function(input)
        local cmd, rest = (input or ""):match("^[ \t]*([^ \t]*)[ \t]*(.-)[ \t]*$")
        cmd = cmd:lower()
        local fn, anytime = COMMANDS[cmd], ANYTIME[cmd]
        if not fn then
            fn, anytime = testCommand(cmd), true
        end
        if not fn then
            o.unknown(cmd)
            return
        end
        if not anytime and not o.ready() then
            say(string.format(L.DB_REFUSED, tostring(ns.disabled)))
            return
        end
        ns.SafeCall(fn, rest)
    end
end
