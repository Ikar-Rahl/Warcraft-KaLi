-- KaLi HUD's tests' own folder on the info bar, « Tests » (Ikar 2026-12-07: "The test addon can add element to the
-- info bar ? It own folder, toggle macros ?"): a locked folder as KaLi HUD's own (UI/Hub/Seeds.lua's Register; "I am
-- fine it bein a locked folder"), its buttons « Macro verrouillée », made again as this file says at each login while
-- this addon is there, so the addon players get has none. Its buttons, a click each: the game's
-- forced restrictions on, then off, its icon filled while on (/kh restrict on and off), read from the game at each
-- login, which forgets them when it closes (the review of 2026-12-07: lit after a restart, they were off);
-- the tests run (/kh test); the interface reloaded; the debug log on, then off, its icon filled while on, read from
-- the log's setting at each login. Typed rather than clicked, the toggles' icons follow once the command is done (the
-- review of 2026-12-07: lit after /kh debug off, the next click put it off again). This addon loads with KaLi HUD for
-- it, before the login, where it waited for /kh test before.
local ADDON = ...
local BASE = ADDON:gsub("_Tests$", "")
local ns = _G[BASE .. "Dev"].ns
local SLASH = ns.SLASH

-- Its left button on while any of the game's forced restrictions is: its click then puts them all off.
local function restricted()
    for _, name in ipairs(ns.Commands.RESTRICTIONS) do
        if C_CVar.GetCVar(name) == "1" then
            return "left"
        end
    end
    return nil
end
-- Its left button on while the debug log is.
local function debugging()
    return ns.DevDB().debug and "left" or nil
end

-- After /kh restrict or /kh debug, each toggle's icon read again (Seeds.Sync reads each isOn, as at a login): the next
-- frame, out of a click's own commands, which its button has already switched.
local FOLLOWED = { restrict = true, debug = true }
local function follow()
    ns.SafeCall(ns.Seeds.Sync)
end
hooksecurefunc(SlashCmdList, "KALIHUD", function(input)
    local word = tostring(input or ""):match("^%s*(%S*)")
    if FOLLOWED[word:lower()] then
        C_Timer.After(0, follow)
    end
end)

ns.Seeds.Register({ role = "tests", name = function() return "Tests" end, icon = "GM-icon-readyCheck" }, {
    { seed = "restrict", name = "Restrictions", icon = "uitools-icon-warning", text = SLASH .. " restrict on",
        leftToggle = true, leftOff = SLASH .. " restrict off", leftIcon = "uitools-icon-warning-fill",
        isOn = restricted },
    { seed = "test", name = "Tests", icon = "common-icon-checkmark", text = SLASH .. " test" },
    { seed = "reload", name = "Reload", icon = "uitools-icon-refresh", text = "/reload" },
    { seed = "debug", name = "Debug", icon = "uitools-icon-error", text = SLASH .. " debug on", leftToggle = true,
        leftOff = SLASH .. " debug off", leftIcon = "uitools-icon-error-fill", isOn = debugging },
})
