-- The map's zoom buttons as the options say: always, on hover or never. The game's own map shows them as the pointer
-- comes on it and hides them as it leaves (MinimapMixin:OnEnter, OnLeave); shown « always », they blinked off each
-- time the pointer left the map, back a moment later (the review of 2026-12-21).
local F = FakeWoW
login()
local map = Minimap
local function shown()
    return map.ZoomIn:IsShown() and map.ZoomOut:IsShown()
end
local function hidden()
    return not map.ZoomIn:IsShown() and not map.ZoomOut:IsShown()
end
local function set(mode)
    ns.db.options.minimapZoom = mode
    ns.ApplyAll()
    F.RunTimers()
end
local function enter()
    map.mouseOver = true
    F.RunScript(map, "OnEnter")
end
local function leave()
    map.mouseOver = nil
    F.RunScript(map, "OnLeave")
end
expect(ns.Minimap.Owned() and ns.db.options.minimapZoom == "off" and hidden(),
    "setup: the map ours, its zoom buttons off by default")
enter()
local never = hidden()
leave()
F.RunTimers()
expect(never and hidden(), "the zoom buttons set never to show come with the pointer on the map")

set("always")
local atRest = shown()
enter()
leave()
local atOnce = shown()
F.RunTimers()
expect(atRest and atOnce and shown(), "the zoom buttons shown always blink off as the pointer leaves the map: at rest "
    .. tostring(atRest) .. ", as it leaves " .. tostring(atOnce))

set("hover")
local rest = hidden()
enter()
local over = shown()
leave()
F.RunTimers()
expect(rest and over and hidden(), "the zoom buttons shown on hover don't follow the pointer: at rest hidden "
    .. tostring(rest) .. ", on the map shown " .. tostring(over) .. ", after it hidden " .. tostring(hidden()))
expect(errors() == 0, "the zoom buttons err: " .. select(2, errors()))
