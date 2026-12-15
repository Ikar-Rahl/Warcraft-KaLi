-- Another addon's map (Ikar 2026-12-09, after the bars found by their buttons: "let's go for 1"), whichever, by no
-- name (Core/Frames.lua, Frames.MapAway): one that takes it out of Blizzard's cluster for a while (a farming HUD), or
-- one that shapes it (what its GetMinimapShape answers: FlareUI's square map). The HUD doesn't dress it then, nor
-- touches its shape or its mask, and the plate is drawn without the dome (Ikar: "if there is no minimap, there should
-- be no dome no ?"), the freeze keeping the map's place; one made meanwhile is made again as the map comes back.
local F = FakeWoW
local Plate = ns.Plate
login()
local ROUND = "ui-hud-minimap-frame-generic-mask"
local function taken(name)
    for _, f in ipairs(Plate.last and Plate.last.taken or {}) do
        if f.key == name then
            return f
        end
    end
end
local function record(name)
    for _, f in ipairs(Plate.Frozen() and Plate.Frozen().frames or {}) do
        if f.key == name then
            return f
        end
    end
end
local function relog()
    F.Fire("PLAYER_ENTERING_WORLD", true, false)
    F.RunTimers()
end
local function dressed()
    return ns.Minimap.Owned() and GetMinimapShape ~= nil and GetMinimapShape() == "ROUND" and Minimap.mask == ROUND
        and GameTimeFrame:GetParent() == UIParent
end
-- what a farming HUD does past every hook: the frame's own method
local setParent = getmetatable(Minimap).__index(Minimap, "SetParent")
local home = Minimap:GetParent()
expect(dressed() and taken("MinimapCluster") and Plate.Frozen().mapAway == false,
    "setup: the map Blizzard's, on the plate and dressed")

-- A farming HUD switched on: the map in its frame, masked its way. Given back to it, its mask left; the plate drawn
-- without the dome, the freeze kept, a loading screen meanwhile too.
local hud = CreateFrame("Frame", "SomeFarmingHUD", UIParent)
local frozenAt = Plate.Frozen()
Minimap:SetParent(hud)
Minimap:SetMaskTexture("farming-hud-mask")
F.RunTimers()
expect(not ns.Minimap.Owned() and GetMinimapShape == nil and GameTimeFrame:GetParent() == MinimapCluster,
    "the map in a farming HUD, KaLi HUD still dresses it")
expect(Minimap.mask == "farming-hud-mask", "the map in a farming HUD, its mask isn't left as the HUD put it: "
    .. tostring(Minimap.mask))
expect(not taken("MinimapCluster") and Plate.last.dome == nil, "the map in a farming HUD, the plate keeps its dome")
F.Fire("PLAYER_ENTERING_WORLD", false, false)
F.RunTimers()
Plate.Request()
F.RunTimers()
expect(Plate.Frozen() == frozenAt and record("MinimapCluster") and not taken("MinimapCluster")
    and not ns.Minimap.Owned(), "the map in a farming HUD, the plate made again, or drawn with the dome")

-- Switched off, giving the map back past the hook, hiding and showing it as it does: the dome back, dressed again.
Minimap:Hide()
F.RunTimers()
setParent(Minimap, home)
Minimap:Show()
F.RunTimers()
expect(dressed() and taken("MinimapCluster"), "the map given back by a farming HUD, no dome or not dressed again")

-- One that hides the map as it takes it, past the hook: noticed as it hides.
setParent(Minimap, hud)
Minimap:Hide()
F.RunTimers()
expect(not ns.Minimap.Owned(), "a farming HUD hiding the map as it takes it isn't noticed")
setParent(Minimap, home)
Minimap:Show()
F.RunTimers()
expect(dressed(), "setup: the map back from the farming HUD, dressed")

-- One that takes it past the hook, hiding nothing: found by the next dressing asked for, which leaves the map to it
-- and gives up the HUD's hold on it; an auto zoom out started as it took the map leaves its zoom alone. Given back,
-- dressed again at the next redraw.
local o = ns.db.options
local autoZoom = o.minimapAutoZoom
o.minimapAutoZoom = 5
setParent(Minimap, hud)
Minimap:SetMaskTexture("farming-hud-mask")
ns.Minimap.Request()
Minimap:SetZoom(3)
F.Fire("MINIMAP_UPDATE_ZOOM")
F.RunTimers()
o.minimapAutoZoom = autoZoom
expect(Minimap.mask == "farming-hud-mask", "a map in a farming HUD dressed as asked for: " .. tostring(Minimap.mask))
expect(not ns.Minimap.Owned() and not taken("MinimapCluster"),
    "a map in a farming HUD given back as asked for, the HUD still holding it or the plate its dome")
expect(Minimap:GetZoom() == 3, "a farming HUD's zoom undone by the auto zoom out")
setParent(Minimap, home)
Plate.Request()
F.RunTimers()
expect(dressed(), "the map back past the hooks isn't dressed again at the next redraw")

-- Edit Mode closed while a farming HUD has the map: the plate frozen without it, and again with it as soon as the HUD
-- gives it back, not at the next login.
local function frozenAway()
    Minimap:SetParent(hud)
    F.RunTimers()
    F.EnterEditMode()
    F.ExitEditMode()
    F.RunTimers()
    expect(Plate.Frozen().mapAway == true and not record("MinimapCluster") and not ns.Minimap.Owned(),
        "setup: frozen while a farming HUD has the map")
end
frozenAway()
Minimap:SetParent(home)
F.RunTimers()
expect(Plate.Frozen().mapAway == false and record("MinimapCluster") and dressed(),
    "the map back from a farming HUD, the plate frozen without it isn't made again with it")
-- given back past every hook: after the next loading screen
frozenAway()
setParent(Minimap, home)
F.Fire("PLAYER_ENTERING_WORLD", false, false)
F.RunTimers()
expect(Plate.Frozen().mapAway == false and record("MinimapCluster") and dressed(),
    "the map back past the hooks, a loading screen keeps the plate frozen without it")

-- A map addon switched on: its own shape and mask. At the login the plate is drawn without the dome, the freeze
-- kept, the map left to it, and the report says so.
frozenAt = Plate.Frozen()
local function theirShape()
    return "SQUARE"
end
GetMinimapShape = theirShape
Minimap:SetMaskTexture("square-mask")
relog()
expect(Plate.Frozen() == frozenAt and record("MinimapCluster") and not taken("MinimapCluster"),
    "a map addon switched on, the plate made again, or drawn with the dome")
expect(not ns.Minimap.Owned() and GetMinimapShape == theirShape and Minimap.mask == "square-mask",
    "a map addon switched on, its map isn't left as it shaped it")
expect(Plate.Text():find("MinimapCluster: its map another addon's", 1, true) ~= nil,
    "a map addon's map, the status doesn't say so:\n" .. Plate.Text())

-- Switched off again: the dome back at the login, the map dressed.
GetMinimapShape = nil
relog()
expect(Plate.Frozen() == frozenAt and taken("MinimapCluster") and dressed(),
    "the map addon switched off, the map isn't the plate's again at the login")

-- An addon that defines GetMinimapShape and leaves the map round, Blizzard's (FlareUI 7.3.10 with its own map off;
-- Ikar 2026-12-15: "we have just lost the map from kali hud"): the map the plate's, its function left in place; a
-- freeze made without the map, taking that addon for the map's, made again with it at the login.
local function theirRound()
    return "ROUND"
end
local without = Plate.Frozen()
without.mapAway = true
for i = #without.frames, 1, -1 do
    if without.frames[i].key == "MinimapCluster" then
        table.remove(without.frames, i)
    end
end
ns.db.options.minimap = false
Plate.Request()
F.RunTimers()
expect(not ns.Minimap.Owned() and GetMinimapShape == nil, "setup: the map given back, no shape of the HUD's left")
GetMinimapShape = theirRound
ns.db.options.minimap = true
relog()
expect(Plate.Frozen().mapAway == false and record("MinimapCluster") and taken("MinimapCluster") and dressed(),
    "an addon that says the map is round has the map taken from the plate")
expect(GetMinimapShape == theirRound, "an addon's own GetMinimapShape, answering round, replaced by the HUD's")
ns.db.options.minimap = false
Plate.Request()
F.RunTimers()
expect(not ns.Minimap.Owned() and GetMinimapShape == theirRound,
    "the map given back, another addon's GetMinimapShape gone with it")
ns.db.options.minimap = true
GetMinimapShape = nil
expect(errors() == 0, "errors: " .. select(2, errors()))
