-- Copied from shared/tests/Hidden.lua by tools/sync_shared.py: edit the source, not this copy.
-- Values the game hides from addons ("secret" values), made as the game makes them: with secretwrap, which an addon may
-- call (FrameScriptDocumentation). In game they are the game's own, so what an addon may do with one is the game's
-- rule, not the fake's idea of it: a player's error of 2026-12-06 came from a hidden value no offline test had,
-- UNIT_AURA's isFullUpdate, tested. Loaded after the harness by each <Addon>_Tests.
local ADDON = ...
local BASE = (ADDON:gsub("_Tests$", ""))
local T = _G[BASE .. "Tests"]
local ns = _G[BASE .. "Dev"].ns

T.Add("hidden", "an event's payload reaches its handlers without what the game hid", function()
    T.True(type(secretwrap) == "function" and type(issecretvalue) == "function", "this client makes no hidden values")
    local hidden = secretwrap(false)
    T.True(issecretvalue(hidden), "a value secretwrap made isn't hidden")
    local open = { isFullUpdate = false, updatedAuraInstanceIDs = { 4, 7 } }
    local unit, info, kept, ids, count, last = ns.Payload("player", { isFullUpdate = hidden, addedAuras = {} }, open,
        { updatedAuraInstanceIDs = { 4, secretwrap(7) } }, secretwrap(3), 5)
    T.Eq(unit, "player", "a value the game didn't hide")
    T.Eq(info, nil, "a table with a hidden value in it")
    T.True(kept == open, "a table with none isn't the one that came")
    T.Eq(ids, nil, "a table with a hidden value in one of its values")
    T.Eq(count, nil, "a hidden value")
    T.Eq(last, 5, "the value after a hidden one")
end)
