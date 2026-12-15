-- How an element shows, the same for every one but a separator (Ikar 2026-12-02: "All shoudl have the same exact basic
-- functionality. Seperator are an exception ... Folder and macro should have the same menu option. User shoudl not
-- have to care what category an element is to understand what they can or cannot do with it"; "So 2 checkbos, show
-- name, show icon. 4 combinations"): in its menu « Affichage », its name shown and its icon shown, its value shown
-- (Ikar 2026-12-07: "the value is not always necessary"; none: its box greyed saying so), then « Renommer… » and
-- « Changer l'icône… ». Never nothing, what it shows alone kept, that box greyed saying so; no icon yet, the icon's box greyed
-- saying how to have one. Greyed saying why for the frames others draw and what a locked folder holds ("fine for
-- external sources"). Each one action, undone as one; kept where it moves, a reset alone taking them; a look saved the
-- earlier way read once.
local F = FakeWoW
local L = ns.L
login()
local Hub, Buttons, Menus, Folders, Macros, History = ns.Hub, ns.HubButtons, ns.HubMenus, ns.Folders, ns.Macros,
    ns.History
local GOLD = "KaLiHUD_Gold"
-- its menu, as a right-click opens it
local function menuOf(name)
    local root = F.MenuDescription()
    Menus.Element(name, root)
    return root
end
-- « Affichage »'s two boxes, its name's and its icon's; « Renommer… », « Changer l'icône… »
local function entries(name)
    local menu = menuOf(name)
    local look = F.MenuItem(L.LOOK, menu)
    return look and F.MenuItem(L.LOOK_NAME, look), look and F.MenuItem(L.LOOK_ICON, look),
        F.MenuItem(L.ITEM_RENAME, menu), F.MenuItem(L.ITEM_ICON, menu)
end
-- « Affichage »'s value box
local function valueBox(name)
    local look = F.MenuItem(L.LOOK, menuOf(name))
    return look and F.MenuItem(L.LOOK_VALUE, look)
end
-- a box ticked or unticked from the menu, where it can be
local function tick(name, which)
    local n, i = entries(name)
    local box = i
    if which == "name" then
        box = n
    elseif which == "value" then
        box = valueBox(name)
    end
    if not (box and box:IsEnabled()) then
        return false
    end
    box.choose()
    F.RunTimers()
    return true
end
-- whether an entry's tooltip says `text`
local function says(item, text)
    if not (item and type(item.tooltip) == "function") then
        return false
    end
    GameTooltip:ClearLines()
    item.tooltip(GameTooltip, item)
    for _, line in ipairs(F.tooltip.lines) do
        if line == text then
            return true
        end
    end
    return false
end
-- its button on the bar: its icon shown, its text, its width
local function shows(name)
    local b = Buttons.Get(name)
    return b.Icon:IsShown(), tostring(b.Text:GetText() or ""), b:GetWidth()
end
local function wrapped(text)
    return NORMAL_FONT_COLOR:WrapTextInColorCode(text)
end

-- Gold on the bar: its icon and its value as it comes, its name not; both boxes there, as they come out.
Hub.Insert(GOLD, "right", 1)
F.RunTimers()
local gold = Hub.Object(GOLD)
local label, value = gold.label, Hub.Value(gold)
local icon0, text0, w0 = shows(GOLD)
local n, i, rename, iconing = entries(GOLD)
expect(icon0 and value and text0 == value and n and not n.isSelected() and n:IsEnabled() and i and i.isSelected()
    and i:IsEnabled() and rename and rename:IsEnabled() and iconing and iconing:IsEnabled(),
    "gold's menu hasn't every element's « Affichage », its name unticked and its icon ticked, « Renommer… » and "
    .. "« Changer l'icône… »: " .. text0)

-- Its icon hidden: its value alone, narrower; one action, undone as one.
expect(tick(GOLD, "icon"), "gold's icon can't be hidden")
local icon1, text1, w1 = shows(GOLD)
expect(not icon1 and text1 == value and w1 < w0 and ns.db.items[GOLD].showIcon == false,
    "gold told to hide its icon keeps it, or loses its value: " .. text1)
History.Undo()
F.RunTimers()
expect(select(1, shows(GOLD)) and ns.db.items[GOLD].showIcon == nil, "gold's icon hidden isn't one action, undone as one")

-- Its name shown: its name before its value, its icon kept; then its icon hidden, its name and its value: the four.
expect(tick(GOLD, "name"), "gold's name can't be shown")
local icon2, text2 = shows(GOLD)
expect(icon2 and text2 == label .. " " .. value and ns.db.items[GOLD].showName == true,
    "gold told to show its name doesn't, or loses its icon: " .. text2)
expect(tick(GOLD, "icon"), "gold's icon can't be hidden with its name shown")
local icon3, text3 = shows(GOLD)
expect(not icon3 and text3 == label .. " " .. value, "gold shows its icon, or not its name and its value: " .. text3)
-- neither: its value alone, the boxes still there (it has a value, so neither is the last)
expect(tick(GOLD, "name") and select(2, shows(GOLD)) == value and not select(1, shows(GOLD)),
    "gold with neither its name nor its icon doesn't show its value alone")
expect(tick(GOLD, "icon") and ns.db.items[GOLD].showName == nil and ns.db.items[GOLD].showIcon == nil
    and select(2, shows(GOLD)) == text0,
    "gold back as it comes keeps a choice saved")

-- Its value hidden (Ikar 2026-12-07: "some like the professions may be used just with the icon, so the value is not
-- always necessary"): its icon alone, narrower; one action, undone as one; the icon then the last it shows, its box
-- greyed saying so; its name shown, the icon's box free again, the name alone without its value.
local vb = valueBox(GOLD)
expect(vb and vb.isSelected() and vb:IsEnabled(), "gold's menu hasn't its value's box, ticked")
expect(tick(GOLD, "value"), "gold's value can't be hidden")
local icon5, text5, w5 = shows(GOLD)
n, i = entries(GOLD)
expect(icon5 and text5 == "" and w5 < w0 and ns.db.items[GOLD].showValue == false and not valueBox(GOLD).isSelected()
    and not i:IsEnabled() and says(i, L.LOOK_LAST_TIP),
    "gold told to hide its value keeps it, or its icon can be hidden then: " .. text5)
History.Undo()
F.RunTimers()
expect(select(2, shows(GOLD)) == text0 and ns.db.items[GOLD].showValue == nil, "gold's value hidden isn't one action, undone as one")
expect(tick(GOLD, "value") and tick(GOLD, "name") and tick(GOLD, "icon") and select(2, shows(GOLD)) == label
    and not select(1, shows(GOLD)) and not entries(GOLD):IsEnabled(),
    "gold showing its name alone shows its value, or its name can be hidden: " .. select(2, shows(GOLD)))
-- (asked anyway, the last stays; a file with the three off: its name)
Hub.SetShows(GOLD, "name", false)
expect(select(2, shows(GOLD)) == label, "gold's last shown hidden anyway")
local hand = ns.db.items[GOLD]
hand.showName, hand.showIcon, hand.showValue = false, false, false
Hub.Changed()
F.RunTimers()
expect(select(2, shows(GOLD)) == label and not select(1, shows(GOLD)), "gold with nothing to show shows nothing")
hand.showName, hand.showIcon = true, false
Hub.Changed()
F.RunTimers()
expect(tick(GOLD, "icon") and tick(GOLD, "name") and tick(GOLD, "value") and ns.db.items[GOLD].showValue == nil
    and ns.db.items[GOLD].showName == nil and ns.db.items[GOLD].showIcon == nil
    and select(2, shows(GOLD)) == text0, "gold back as it comes keeps its value's choice saved")

-- Renamed: its own name in place of the game's wherever it says it, the bar, its menu's title, a folder's list; its
-- own name given back, none kept.
History.Do("rename", GOLD, Hub.Rename, GOLD, "Mes sous")
tick(GOLD, "name")
local _, text4 = shows(GOLD)
local title = menuOf(GOLD).items[1]
expect(text4 == "Mes sous " .. value and Hub.Label(GOLD) == "Mes sous" and title and title.text == "Mes sous",
    "gold renamed doesn't say its new name: " .. text4)
Hub.Rename(GOLD, label)
F.RunTimers()
expect(ns.db.items[GOLD].label == nil and select(2, shows(GOLD)) == label .. " " .. value,
    "gold given its own name back keeps another saved")
tick(GOLD, "name")

-- An icon of the library's: drawn in place of its own, tinted as a folder's for a white glyph; one action, undone.
local atlas = ns.ICONS[1][1]
History.Do("edit", GOLD, Hub.SetIcon, GOLD, atlas)
F.RunTimers()
expect(Buttons.Get(GOLD).Icon._atlas == atlas and Hub.ChosenIcon(GOLD) == atlas,
    "gold given an icon of the library's doesn't show it: " .. tostring(Buttons.Get(GOLD).Icon._atlas))
History.Undo()
F.RunTimers()
expect(Buttons.Get(GOLD).Icon._atlas ~= atlas and ns.db.items[GOLD].icon == nil, "an icon chosen isn't undone as one")
-- Its own icon back from the library (Ikar 2026-12-02, "Fix all": gold had no way back to its coin but its reset):
-- « Icône d'origine » over the library while it wears one of the library's, one action; not offered wearing its own.
History.Do("edit", GOLD, Hub.SetIcon, GOLD, atlas)
Hub.PickIcon(GOLD)
local ownRow = KaLiHUDIconPicker.Own
local offered = ownRow:IsShown() and ownRow.Text:GetText() == L.ICON_OWN
F.RunScript(ownRow, "OnClick", "LeftButton")
F.RunTimers()
Hub.PickIcon(GOLD)
expect(offered and Hub.ChosenIcon(GOLD) == nil and Buttons.Get(GOLD).Icon._atlas ~= atlas and not ownRow:IsShown(),
    "gold given another icon can't have its own back from the library, or is offered it wearing its own")
ns.IconPicker.Close()

-- Kept where it moves, its place reset, its place saved anew; taken by its reset alone (asked first).
Hub.Rename(GOLD, "Mes sous")
Hub.SetShows(GOLD, "value", false)
Hub.Insert(GOLD, "left", 1)
Hub.Reset(GOLD)
Hub.PlaceAt(GOLD, "right", 1)
expect(Hub.Label(GOLD) == "Mes sous" and ns.db.items[GOLD].showValue == false,
    "gold's own name or its value hidden is lost when it moves, or its place is reset")
Hub.Reset(GOLD)
expect(Hub.Saved(GOLD) == nil and Hub.Label(GOLD) == "Mes sous",
    "gold with its name alone saved has a place, or lost its name")
ns.Seeds.ResetItem(GOLD)
F.RunTimers()
expect(ns.db.items[GOLD] == nil and Hub.Label(GOLD) == label, "gold's reset keeps the name it was given")

-- Another addon's launcher, no value: its icon alone as it comes; its name with it; its name alone, its box then
-- greyed saying why (it would show nothing); its icon back, its name hidden: as it comes, nothing saved.
local LAUNCHER = "Lanceur d'essai"
F.ldb:NewDataObject(LAUNCHER, { type = "launcher", label = LAUNCHER, icon = 134400 })
Hub.Insert(LAUNCHER, "right", 1)
F.RunTimers()
local li, lt = shows(LAUNCHER)
n, i = entries(LAUNCHER)
expect(li and lt == "" and not n.isSelected() and i.isSelected() and not i:IsEnabled() and says(i, L.LOOK_LAST_TIP),
    "a launcher showing its icon alone can hide it, or doesn't say why not")
local lv = valueBox(LAUNCHER)
expect(lv and not lv.isSelected() and not lv:IsEnabled() and says(lv, L.LOOK_NO_VALUE_TIP),
    "a launcher's value box can be ticked, or doesn't say it has none")
expect(tick(LAUNCHER, "name") and tick(LAUNCHER, "icon"), "a launcher's name can't be shown, or its icon hidden then")
li, lt = shows(LAUNCHER)
n = entries(LAUNCHER)
expect(not li and lt == LAUNCHER and not n:IsEnabled() and says(n, L.LOOK_LAST_TIP),
    "a launcher showing its name alone shows its icon, or its name can be hidden: " .. lt)
expect(tick(LAUNCHER, "icon") and tick(LAUNCHER, "name") and ns.db.items[LAUNCHER].showName == nil
    and ns.db.items[LAUNCHER].showIcon == nil and select(1, shows(LAUNCHER)) and select(2, shows(LAUNCHER)) == "",
    "a launcher back to its icon alone keeps a choice saved")

-- Another addon's readout, no icon: its name in gold before its value as it comes; its icon's box greyed saying how
-- to have one, until it's given one.
local READOUT = "Releve d'essai"
F.ldb:NewDataObject(READOUT, { type = "data source", label = "Relevé", text = "12" })
Hub.Insert(READOUT, "right", 1)
F.RunTimers()
local ri, rt = shows(READOUT)
n, i = entries(READOUT)
expect(not ri and rt == wrapped("Relevé") .. " 12" and n.isSelected() and n:IsEnabled() and not i:IsEnabled()
    and says(i, L.LOOK_NO_ICON_TIP), "a readout with no icon offers to show one, or shows its name wrong: " .. rt)
-- « Changer l'icône… »: the library opens by it; an icon clicked there is its own, one action
local _, _, _, choosing = entries(READOUT)
choosing.choose()
F.RunTimers()
local cell = ns.IconPicker.Current() == READOUT and KaLiHUDIconPicker.cells[1]
if cell then
    F.RunScript(cell, "OnClick", "LeftButton")
    F.RunTimers()
end
n, i = entries(READOUT)
expect(cell and Hub.ChosenIcon(READOUT) == cell.atlas and select(1, shows(READOUT)) and i:IsEnabled() and i.isSelected(),
    "a readout given an icon from its menu doesn't show it, or its box stays greyed")
ns.IconPicker.Close()

-- A folder and a macro: the same entries, kept in their own records.
local mine = Folders.Create("Essai")
Hub.Insert(mine, "right", 1)
local macro = Macros.Create({ name = "Salut", icon = "common-icon-speak", text = "/salut" })
Hub.Insert(macro, "right", 1)
F.RunTimers()
local fn, fi, fr, fc = entries(mine)
local mn, mi, mr, mc = entries(macro)
expect(fn and fn.isSelected() and fi and fi.isSelected() and fr and fr:IsEnabled() and fc and fc:IsEnabled()
    and mn and mn.isSelected() and mi and mi.isSelected() and mr and mr:IsEnabled() and mc and mc:IsEnabled(),
    "a folder's or a macro's menu isn't every element's")
local fv = valueBox(mine)
Hub.SetShows(mine, "value", false)
expect(fv and not fv:IsEnabled() and says(fv, L.LOOK_NO_VALUE_TIP) and select(3, Hub.Shows(mine)) == false
    and (ns.db.items[mine] or {}).showValue == nil and Folders.Get(mine).iconOnly == nil
    and Folders.Get(mine).nameOnly == nil, "a folder's value box can be ticked, or a value's choice saved for it")
expect(tick(mine, "name") and Folders.Get(mine).iconOnly == true and ns.db.items[mine].showName == nil
    and tick(macro, "icon") and Macros.Get(macro).nameOnly == true and ns.db.items[macro].showIcon == nil,
    "a folder's or a macro's choice isn't kept in its own record")
Hub.Rename(mine, "Essai 2")
Hub.Rename(macro, "Coucou")
expect(Folders.Get(mine).name == "Essai 2" and Macros.Get(macro).name == "Coucou" and ns.db.items[mine].label == nil
    and ns.db.items[macro].label == nil, "a folder or a macro renamed isn't so in its own record")

-- Both boxes from one open menu (a box ticked keeps it open): the folder's icon hidden, its name's box greys there and
-- then, saying why; asked to hide its name anyway, it keeps it, never its two choices off at once (its icon's box,
-- ticked next, had hidden its name).
Hub.SetShows(mine, "name", true)
local look = F.MenuItem(L.LOOK, menuOf(mine))
local nameBox, iconBox = F.MenuItem(L.LOOK_NAME, look), F.MenuItem(L.LOOK_ICON, look)
iconBox.choose()
F.RunTimers()
local greyed = not nameBox:IsEnabled() and says(nameBox, L.LOOK_LAST_TIP) and iconBox:IsEnabled()
Hub.SetShows(mine, "name", false)
local folder = Folders.Get(mine)
expect(greyed and folder.nameOnly == true and not folder.iconOnly and nameBox.isSelected() and not iconBox.isSelected(),
    "a folder's name box stays usable in the menu its icon was hidden from, or both its choices go off")
Hub.SetShows(mine, "icon", true)

-- « Renommer… » asks a new name, a folder's its folder's name; a note's deletion says it's a note's (Ikar 2026-12-02:
-- "why a note type is marked "macro" ?").
local function asked(fn, ...)
    fn(...)
    local p = F.popup
    if p then
        StaticPopup_Hide(p.which)
    end
    return p and StaticPopupDialogs[p.which].text
end
local note = Macros.Create({ name = "Pense-bête", text = "", note = true })
Hub.Insert(note, "right", 1)
F.RunTimers()
local deleting = F.MenuItem(L.NOTE_DELETE, menuOf(note))
expect(asked(Hub.AskName, GOLD) == L.ITEM_NAME_ASK and asked(Hub.AskName, mine) == L.FOLDER_NAME_ASK
    and asked(Hub.AskName, note) == L.ITEM_NAME_ASK, "« Renommer… » asks a folder's name of what isn't a folder")
expect(deleting and F.MenuItem(L.MACRO_DELETE, menuOf(note)) == nil and asked(deleting.choose) == L.NOTE_DELETE_ASK
    and F.MenuItem(L.MACRO_DELETE, menuOf(macro)) ~= nil and asked(Macros.AskDelete, macro) == L.MACRO_DELETE_ASK,
    "a note's menu deletes it as a macro, or asks so")

-- In a folder's list, the folder's style decides (Ikar 2026-12-02: "Element in the folder have their style, set in the
-- folder setting, separate from the settings of how to display the folder itself"): gold's icon hidden on the bar,
-- there in a list of icons and texts, its text the list's.
Hub.SetShows(GOLD, "icon", false)
Hub.SetShows(GOLD, "name", true)
Hub.InsertIntoFolder(GOLD, mine)
Folders.Get(mine).style = "text"
Folders.SetOpen(mine, true)
F.RunTimers()
expect(Hub.Entry(GOLD).folder == mine and Buttons.Get(GOLD).Icon:IsShown() and select(2, shows(GOLD)) == text0,
    "gold's icon hidden and its name shown on the bar follow it into a folder's list of icons and texts: "
    .. select(2, shows(GOLD)))
Folders.SetOpen(mine, false)
Folders.Get(mine).style = nil
Hub.SetShows(GOLD, "icon", true)
Hub.SetShows(GOLD, "name", false)

-- What others draw (Blizzard's calendar), what a locked folder holds: all greyed, saying why; in a folder, nothing of how
-- it shows, which its folder says (Ikar 2026-12-09: "The affichage ... of an element inside a folder make no sense"). A
-- separator: none.
local calendar = ns.Natives.NAME.CALENDAR
Hub.Insert(calendar, "left", 1)
F.RunTimers()
n, i, rename, iconing = entries(calendar)
expect(n and not n:IsEnabled() and says(n, L.LOOK_THEIRS_TIP) and i and not i:IsEnabled() and rename
    and not rename:IsEnabled() and says(rename, L.LOOK_THEIRS_TIP) and iconing and not iconing:IsEnabled(),
    "Blizzard's calendar's look, name or icon can be changed, or its menu doesn't say why not")
local held
for _, e in ipairs(Hub.InFolder(Folders.ByRole("stats"))) do
    if not e.isSeparator then
        held = held or e
    end
end
n, i, rename = entries(held and held.name)
expect(held and not n and not i and rename and not rename:IsEnabled() and says(rename, L.FOLDER_LOCKED_TIP),
    "what a locked folder holds can be renamed, or its menu says how it shows, or doesn't say why not")
local sep = ns.Separators.Make({})
Hub.InsertIntoFolder(sep, mine)
F.RunTimers()
expect(F.MenuItem(L.LOOK, menuOf(sep)) == nil and F.MenuItem(L.ITEM_RENAME, menuOf(sep)) == nil,
    "a separator offers how it shows or a name")

-- A look saved the earlier way (`look`), read once: gold's text alone, its icon hidden; the launcher's name with its
-- icon; gone from the saved file.
ns.db.items[GOLD] = { side = "right", order = 1, look = "text" }
ns.db.items[LAUNCHER] = { side = "right", order = 2, look = "both" }
Hub.Changed()
F.RunTimers()
expect(ns.db.items[GOLD].look == nil and ns.db.items[GOLD].showIcon == false and not select(1, shows(GOLD))
    and ns.db.items[LAUNCHER].look == nil and ns.db.items[LAUNCHER].showName == true
    and select(2, shows(LAUNCHER)) == LAUNCHER, "a look saved the earlier way isn't read as the two choices")
-- « Icône seule » on one whose text starts with its name (a resistance's « Feu 12 »): its icon by its value alone.
local COUNT = "Compte d'essai"
F.ldb:NewDataObject(COUNT, { type = "data source", label = "Compte", text = "Compte 12", icon = 134400 })
ns.db.items[COUNT] = { side = "right", order = 3, look = "icon" }
Hub.Changed()
F.RunTimers()
expect(ns.db.items[COUNT].look == nil and ns.db.items[COUNT].showName == false and select(1, shows(COUNT))
    and select(2, shows(COUNT)) == "12", "« Icône seule » of before shows the name of one whose text starts with it: "
    .. select(2, shows(COUNT)))
expect(errors() == 0, "an error: " .. select(2, errors()))
