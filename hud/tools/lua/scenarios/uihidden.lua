-- The whole interface out of sight (a cinematic at a first login, a movie, the player's Alt+Z) as the plate is frozen:
-- nothing shows then, and the freeze held no frame at all. Saved for the character, and fitting the screen, it was
-- never made again: the plate took no bar, chat nor map, session after session (the review of 2026-12-21). The freeze
-- waits for the interface instead, and is made as it shows again.
local F = FakeWoW
-- a first login with the intro still playing: no freeze before the interface shows
F.HideUI()
login()
local Plate = ns.Plate
local key = ns.CharKey()
expect(Plate.Frozen() == nil and ns.db.plates[key] == nil,
    "a first login with the interface out of sight freezes the plate, round "
    .. tostring(Plate.Frozen() and #Plate.Frozen().frames) .. " frames")
F.ShowUI()
F.RunTimers()
local first = Plate.Frozen()
local frames = first and #first.frames or 0
expect(frames > 0 and ns.db.plates[key] == first,
    "the plate isn't frozen round the frames once the interface shows: " .. frames .. " frames")
-- out of sight again: the command, a change of scale, Edit Mode closing freeze nothing, the last freeze kept
F.HideUI()
SlashCmdList.KALIHUD("redraw")
F.Fire("UI_SCALE_CHANGED")
F.RunTimers()
expect(first and Plate.Frozen() == first and #first.frames == frames and ns.db.plates[key] == first,
    "the plate frozen with the interface out of sight keeps no frame: "
    .. tostring(Plate.Frozen() and #Plate.Frozen().frames) .. " of " .. frames)
-- back: frozen anew, round the same frames
F.ShowUI()
F.RunTimers()
local again = Plate.Frozen()
expect(again ~= first and again and #again.frames == frames and ns.db.plates[key] == again,
    "the freeze that waited isn't made as the interface shows again: "
    .. tostring(again and #again.frames) .. " frames, the same freeze " .. tostring(again == first))
-- nothing waits any more: shown once more, nothing is frozen again
F.HideUI()
F.ShowUI()
F.RunTimers()
expect(Plate.Frozen() == again, "the interface shown again freezes the plate with nothing waiting")
expect(errors() == 0, "the interface out of sight errs: " .. select(2, errors()))
