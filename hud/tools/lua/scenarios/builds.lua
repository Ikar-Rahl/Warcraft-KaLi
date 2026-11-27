-- The hub's list of elements built no more than it must (UI/Hub/Hub.lua's build, Hub.builds): each build makes a
-- table for each of its hundred and fifty elements. At a first login the locked folders' seeding (UI/Hub/Seeds.lua)
-- had built it again for each folder it made and placed, seventeen times; at each login after, once more for nothing,
-- the seeding drawing the hub again with nothing changed (Ikar 2026-11-27: "Why the entries are built 15 times ? Seems
-- suspicious no ?"). Now: at a first login, the first, the left side read once, the bar's first drawing, other
-- addons' buttons collected; the seeding again with nothing changed, none.
local F = FakeWoW
login()
local first = ns.Hub.builds
expect(first <= 4, "a first login builds the hub's list " .. first .. " times (4: the first, the left side, the "
    .. "bar's drawing, other addons' buttons)")
local before = ns.Hub.builds
ns.Seeds.Sync()
F.RunTimers()
expect(ns.Hub.builds == before, "the locked folders' seeding, nothing changed, builds the hub's list again "
    .. (ns.Hub.builds - before) .. " times")
-- two of the left side's folders made again, the sword skill (its home the weapons') on the left meanwhile: the
-- weapons' folder takes it back as it's made, and the next one placed leaves it there (the seeding's own list of the
-- left side read again once it no longer holds: Seeds.lua's leftOf)
local Folders, Hub = ns.Folders, ns.Hub
Folders.Delete(Folders.ByRole("weapons"))
Folders.Delete(Folders.ByRole("professions"))
F.RunTimers()
Hub.PlaceAt("KaLiHUD_Skill_43", "left", 5)
Hub.Changed()
F.RunTimers()
local onLeft = Hub.Entry("KaLiHUD_Skill_43").side
ns.Seeds.Sync()
F.RunTimers()
local weapons, professions = Folders.ByRole("weapons"), Folders.ByRole("professions")
local sword, w, p = Hub.Entry("KaLiHUD_Skill_43"), weapons and Hub.Entry(weapons), professions and Hub.Entry(professions)
expect(onLeft == "left" and sword.side == "folder" and sword.folder == weapons and w and w.side == "left" and p
    and p.side == "left" and w.order < p.order,
    "folders made again on the left, an item of the first's home on the left meanwhile, aren't each in its place: "
    .. tostring(onLeft) .. ", " .. tostring(sword.side) .. " " .. tostring(sword.folder) .. ", "
    .. tostring(w and w.side) .. " " .. tostring(p and p.side))
-- three of ours whose home is the attributes' folder, which its list doesn't name: after it, as the hub's list orders
-- them (their own order, 60 before 70), none this character hasn't (Hub.Homed, as the list it reads no more)
local function item(label, available)
    return { type = "data source", text = "", label = label, home = "stats", available = available }
end
Hub.Add("KaLiHUD_TestHomeA", item("Test A"), "right", 70)
Hub.Add("KaLiHUD_TestHomeB", item("Test B"), "right", 60)
Hub.Add("KaLiHUD_TestHomeC", item("Test C", function()
    return false
end), "right", 65)
F.RunTimers()
ns.Seeds.Sync()
F.RunTimers()
local a, b = Hub.Saved("KaLiHUD_TestHomeA"), Hub.Saved("KaLiHUD_TestHomeB")
local stats = Folders.ByRole("stats")
expect(a and b and a.folder == stats and b.folder == stats and a.order - b.order == 10
    and Hub.Saved("KaLiHUD_TestHomeC") == nil,
    "ours by the attributes' home its list doesn't name aren't after it in their order, or one not had is among them: "
    .. tostring(a and a.order) .. " / " .. tostring(b and b.order) .. " / "
    .. tostring(Hub.Saved("KaLiHUD_TestHomeC") and Hub.Saved("KaLiHUD_TestHomeC").order))
expect(errors() == 0, "the seeding errs: " .. select(2, errors()))
