-- Copied from shared/tests/Commands.lua by tools/sync_shared.py: edit the source, not this copy.
-- Commands for testing alone, here in the test addon and never in the addon players get (Ikar 2026-12-07: "I would
-- prefer it in my test addon, not on the public one"): the addon's slash command hands a word it doesn't know to
-- <Addon>Tests.Commands, loading this addon for it. Loaded after the harness by each <Addon>_Tests.
local ADDON = ...
local BASE = ADDON:gsub("_Tests$", "")
local T = _G[BASE .. "Tests"]
local ns = _G[BASE .. "Dev"].ns
T.Commands = T.Commands or {}

-- The game's own settings for testing addons all on, or all off when any is on (ns.Commands.RESTRICTIONS), through
-- `cvar`, the game's C_CVar or a test's own: the line that says it. On, the game hides values from addons all the time,
-- as in a fight, an encounter, a Mythic+ key, a PvP match, on a restricted map and in chat lockdown, so a while played
-- meets every hidden value an addon may get (a player's error of 2026-12-06), the attributes "—" the while; the game
-- forgets them when it closes. Fewer on than asked: the game refused the addon (/console <name> 1 then sets each).
-- `want` "on" or "off" puts them so whatever they were: a toggle macro's two commands (KaLi HUD's « Tests » folder,
-- Ikar 2026-12-07), its icon read from them at each login (KaLiHUD_Tests/Folder.lua). Typed in capitals, the same
-- (the review of 2026-12-07: /kh restrict ON put them off).
function T.Restrict(cvar, want)
    local names = ns.Commands.RESTRICTIONS
    local function on()
        local n = 0
        for _, name in ipairs(names) do
            if ns.Call(cvar.GetCVar, name) == "1" then
                n = n + 1
            end
        end
        return n
    end
    local value
    want = type(want) == "string" and want:lower() or want
    if want == "on" or want == "off" then
        value = want == "on" and "1" or "0"
    else
        value = on() == 0 and "1" or "0"
    end
    for _, name in ipairs(names) do
        ns.Call(cvar.SetCVar, name, value)
    end
    local now = on()
    if now == 0 then
        return "forced restrictions off: /reload to read everything again."
    end
    return string.format("forced restrictions %d of %d on: the game hides values from addons as in a fight, till %s "
        .. "restrict again or the game closes.", now, #names, ns.SLASH)
end
-- /kh restrict, /kq restrict, /kr restrict; restrict on, restrict off
function T.Commands.restrict(rest)
    ns.Say(T.Restrict(C_CVar, rest))
end

T.Add("commands", "restrict: the game's forced restrictions all on, all off when any is, or as asked, each time "
    .. "said", function()
    local cvars = {}
    local cvar = { GetCVar = function(name) return cvars[name] end, SetCVar = function(name, v) cvars[name] = v end }
    local names = ns.Commands.RESTRICTIONS
    local function on()
        local n = 0
        for _, name in ipairs(names) do
            n = n + (cvars[name] == "1" and 1 or 0)
        end
        return n
    end
    local said = T.Restrict(cvar)
    T.Eq(on(), #names, "all on")
    T.True(said:find(#names .. " of " .. #names .. " on", 1, true), "on, not said: " .. said)
    for i, name in ipairs(names) do
        cvars[name] = i == 1 and "1" or "0"
    end
    said = T.Restrict(cvar)
    T.Eq(on(), 0, "all off, one being on")
    T.True(said:find("off", 1, true), "off, not said: " .. said)
    T.Restrict(cvar, "on")
    T.Restrict(cvar, "on")
    T.Eq(on(), #names, "on, asked twice")
    T.Restrict(cvar, "off")
    T.Restrict(cvar, "off")
    T.Eq(on(), 0, "off, asked twice")
    T.Restrict(cvar, "on")
    T.Restrict(cvar, "ON")
    T.Eq(on(), #names, "on, asked in capitals")
    T.Restrict(cvar, "Off")
    T.Eq(on(), 0, "off, asked in capitals")
end)

-- The words the addon's slash command loads this addon for (its Commands.TEST_WORDS) are this addon's commands, each
-- (the review of 2026-12-07): one missing there is never loaded for, one there with no command here loads it for nothing.
T.Add("commands", "the words that load this addon from the addon's slash command are its commands, each", function()
    for word in pairs(T.Commands) do
        T.True(ns.Commands.TEST_WORDS[word], word .. ": not among the words the slash command loads this addon for")
    end
    for word in pairs(ns.Commands.TEST_WORDS) do
        T.True(T.Commands[word] ~= nil, word .. ": loads this addon, which has no such command")
    end
end)
