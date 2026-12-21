-- The bar overflowing for the first time while the folder the player told to take what doesn't fit stands hidden:
-- « Suite » is made for it (UI/Hub/Seeds.lua's Overflow) and is, from then on, the one folder that takes it. Both
-- stayed flagged, and the hidden one, the first made, kept being asked: « Suite » stayed empty and what didn't fit
-- showed nowhere (the review of 2026-12-21).
local F = FakeWoW
login()
local Folders, Hub, InfoBar = ns.Folders, ns.Hub, ns.InfoBar
expect(Folders.ByRole("overflow") == nil and not ns.db.seeds.overflow,
    "setup: « Suite » is made before anything overflows")
local mine = Folders.Create("Essai")
Hub.Insert(mine, "left", 1)
Folders.SetOverflow(mine, true)
Hub.SetShown(mine, false)
-- no room left on the bar
local spacing = Hub.Spacing
Hub.Spacing = function()
    return 400
end
ns.ApplyAll()
F.RunTimers()
local suite = Folders.ByRole("overflow")
local flagged = {}
for _, id in ipairs(Folders.List()) do
    if Folders.Get(id).overflow then
        flagged[#flagged + 1] = id
    end
end
expect(suite ~= nil and Folders.Overflow() == suite and #flagged == 1,
    "« Suite », made while the player's own folder for it stood hidden, isn't the one folder that takes what doesn't "
    .. "fit: " .. tostring(Folders.Overflow()) .. " asked, " .. table.concat(flagged, " and ") .. " flagged")
local taken = 0
for _, where in pairs(InfoBar.Unfitted()) do
    taken = taken + (where == suite and 1 or 0)
end
expect(suite ~= nil and taken > 0, "what doesn't fit on the bar doesn't go into « Suite »: "
    .. ns.Count(InfoBar.Unfitted()) .. " without room, " .. taken .. " in it")
Hub.Spacing = spacing
expect(errors() == 0, "« Suite » made the first time errs: " .. select(2, errors()))
