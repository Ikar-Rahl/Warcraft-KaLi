-- A folder as a text, and a text made a folder again (UI/Hub/FolderShare.lua; Ikar 2026-12-10: "on folder, I want an
-- export option, that give you a string, and right click, next to create new folder, import new folder"). Its menu's
-- « Exporter… » shows its text to copy, one line under its head; the bar's menu's « Importer un dossier… », next to
-- « Nouveau dossier… », makes it anew: its settings, its folders, macros, notes, actions, separators and copies new
-- ones in their order, a macro's seed gone; KaLi HUD's folder of a role and the elements the player has moved in, a
-- copy of ours that stands in a locked folder, the place of what isn't here saved. What isn't a folder's text, one cut
-- and one from a newer version told apart, under the box, the window staying; wrong values dropped; the player's own
-- made things never moved by a text naming their ids. One holding macros asked first. One action to undo; not in a
-- fight.
local F = FakeWoW
local L = ns.L
login()
local Folders, Hub, Macros, History, Share = ns.Folders, ns.Hub, ns.Macros, ns.History, ns.FolderShare
local CLOCK = "KaLiHUD_Clock"

-- a folder of the player's, its settings set: a macro (as KaLi HUD makes one), a note, a separator with its title, a
-- spell, a folder of its own holding a macro, the clock, « Emote », a copy of one of the attributes
local id = Folders.Create("Partage")
Hub.Insert(id, "left", 1)
local f = Folders.Get(id)
f.style, f.perLine, f.hideValues, f.icon, f.opened = "text", 3, true, ns.ICONS[2][1], true
local macro = Macros.Create({ name = "Salut", text = "/wave", seed = "emotes:wave" })
local note = Macros.Create({ name = "Pense-bête", text = "Acheter du pain", note = true })
local sep = ns.Separators.Make({ name = "Bas", line = true })
local spell = ns.Actions.Create({ spell = 13262 })
local inner = Folders.Create("Dedans")
local deep = Macros.Create({ name = "Danse", text = "/dance" })
local emotes, stats = Folders.ByRole("emotes"), Folders.ByRole("stats")
local stat
for _, e in ipairs(Hub.InFolder(stats)) do
    if e.ours and not stat then
        stat = e.name
    end
end
local copy = stat and Hub.NewCopy(stat)
for _, name in ipairs({ macro, note, sep, spell, inner, CLOCK, emotes, copy }) do
    Hub.InsertIntoFolder(name, id)
end
Hub.InsertIntoFolder(deep, inner)
-- (and the place of what isn't here now, an addon not loaded, between the separator and the spell)
local ABSENT = "Absent_Launcher"
Hub.Write(ABSENT, { side = "folder", folder = id, order = 35 })
-- (how the macro and the spell show, not as new ones do: its icon alone, its name and its icon, its value hidden)
Hub.SetShows(macro, "name", false)
Hub.SetShows(spell, "name", true)
Hub.SetShows(spell, "value", false)
F.RunTimers()
expect(#Hub.InFolder(id) == 8 and Hub.Entry(deep).folder == inner and stat,
    "setup: a folder holding eight elements, one of them a folder holding a macro")

-- its menu: « Exporter… », its text in the window, to copy
local menu = F.MenuDescription()
ns.HubMenus.Element(id, menu)
local exporting = F.MenuItem(L.FOLDER_EXPORT, menu)
if exporting then
    exporting.choose()
end
local taker = _G.KaLiHUDSetImport
local text = taker and taker:IsShown() and taker.Box:GetText()
expect(exporting and text and taker.Title:GetText() == string.format(L.FOLDER_EXPORT_TITLE, "Partage")
    and text:find("^KaLiHUDFolder:1:") and not text:find("%s") and not taker.Take:IsShown(),
    "a folder's « Exporter… » doesn't show its text to copy, one line under its head")
if taker then
    taker:Hide()
end
text = text or ""

-- what isn't a folder's text (a set's), one cut, one from a newer version; the blanks of a chat or a mail
local _, why = Share.Read(ns.Sets.Export(ns.Sets.Capture()))
local _, short = Share.Read(text:sub(1, #text - 7))
local _, later = Share.Read("KaLiHUDFolder:2:" .. (text:match(":1:(.+)$") or ""))
expect(why == "not" and short == "cut" and later == "newer" and Share.Read(nil) == nil
    and Share.Read(text:sub(1, 30) .. "\n  " .. text:sub(31)) ~= nil,
    "a text that isn't a folder's, one cut and one from a newer version aren't told apart: " .. tostring(why) .. ", "
    .. tostring(short) .. ", " .. tostring(later))

-- the bar's menu: « Importer un dossier… » after « Nouveau dossier… »; the window says what's wrong under the box
local folders, steps = #Folders.List(), History.Count()
F.cursorX = (UIParent:GetWidth() - 2) * UIParent:GetEffectiveScale()
F.cursorY = ns.InfoBar.Top() / 2 * UIParent:GetEffectiveScale()
F.RunScript(ns.InfoBar.frame, "OnMouseUp", "RightButton")
F.cursorX, F.cursorY = nil, nil
local bar, after = F.lastMenu, nil
for i, item in ipairs(bar and bar.items or {}) do
    if item.text == L.FOLDER_CREATE then
        after = bar.items[i + 1]
    end
end
expect(after and after.text == L.FOLDER_IMPORT, "« Importer un dossier… » isn't next to « Nouveau dossier… »")
if after then
    after.choose()
end
-- (the window, made by the first that opened it)
taker = taker or _G.KaLiHUDSetImport
local function paste(t)
    taker.Box:SetText(t)
    F.RunScript(taker.Take, "OnClick", "LeftButton")
    F.RunTimers()
end
expect(taker:IsShown() and taker.Title:GetText() == L.FOLDER_IMPORT_TITLE and taker.Take:IsShown(),
    "« Importer un dossier… » opens no window to paste a text in")
paste("Bonjour, voici mon dossier")
local said = taker.Wrong:GetText()
paste(text:sub(1, #text - 7))
expect(said == L.FOLDER_IMPORT_not and taker.Wrong:GetText() == L.FOLDER_IMPORT_cut and taker:IsShown()
    and #Folders.List() == folders, "a wrong text isn't said under the box, the window staying, nothing made")

-- one holding a macro: asked first, the window shut
paste(text)
local asked = F.popup and F.popup.text
expect(not taker:IsShown() and asked == L.FOLDER_IMPORT_MACROS and #Folders.List() == folders,
    "a folder holding macros is made without being asked first")
if F.popup then
    F.AcceptPopup()
end
F.RunTimers()

-- made anew, its settings, all it holds in order: new ones of the player's, the clock and « Emote » moved in
local new
for _, other in ipairs(Folders.List()) do
    if other ~= id and Folders.Get(other).name == "Partage" then
        new = other
    end
end
local nf, list = Folders.Get(new) or {}, new and Hub.InFolder(new) or {}
local function at(i)
    return list[i] and list[i].name
end
local m1, n1, s1, a1, i1 = Macros.Get(at(1)), Macros.Get(at(2)), at(3), ns.Actions.Get(at(4) or ""), at(5)
expect(new ~= id and nf.name == "Partage" and nf.style == "text" and nf.perLine == 3 and nf.hideValues
    and nf.icon == f.icon and not nf.opened and not nf.role,
    "a folder imported hasn't the settings it was exported with, or is open")
expect(m1 and m1.iconOnly == true and m1.nameOnly == nil and a1 and a1.iconOnly == nil and a1.hideValue == true,
    "a macro or an action imported doesn't show as it was exported, but as a new one does")
expect(#list == 8 and at(1) ~= macro and m1 and m1.text == "/wave" and m1.seed == nil and at(2) ~= note and n1
    and n1.note and n1.text == "Acheter du pain" and s1 ~= sep and ns.Separators.IsId(s1)
    and ns.Separators.Name(s1) == "Bas" and ns.Separators.StartsLine(s1) and at(4) ~= spell and a1
    and a1.spell == 13262 and i1 ~= inner and Folders.IsFolder(i1) and Folders.Get(i1).name == "Dedans"
    and at(6) == CLOCK and at(7) == emotes and at(8) ~= copy and Hub.CopyOf(at(8)) == stat,
    "a folder imported doesn't hold new ones of what it held, in their order, the clock and « Emote » moved in: "
    .. table.concat((function()
        local t = {}
        for i = 1, #list do
            t[i] = list[i].name
        end
        return t
    end)(), " "))
local held = i1 and Hub.InFolder(i1)[1]
expect(held and held.name ~= deep and Macros.Get(held.name).text == "/dance" and Hub.Entry(deep).folder == inner,
    "a folder in the folder imported doesn't hold a new one of its macro")
-- what isn't here now in its text, its place saved in the new one where it stood (the review of 2026-12-11: left out)
local away = Hub.Saved(ABSENT)
expect(away and away.folder == new and at(4) and Hub.Saved(at(3)).order < away.order
    and away.order < Hub.Saved(at(4)).order, "what isn't here now isn't in a folder's text where it stood")
expect(History.Count() == steps + 1, "a folder imported isn't one action to undo")
History.Undo()
F.RunTimers()
expect(Folders.Get(new) == nil and #Folders.List() == folders and Hub.Entry(CLOCK).folder == id
    and Hub.Entry(emotes).folder == id and Macros.Get(at(1)) == nil and Hub.Saved(ABSENT).folder == id,
    "a folder imported isn't undone whole, what moved in back where it was")

-- a text made by hand: its wrong values dropped; one of ours standing in a locked folder a copy, the attribute
-- staying; an id of the player's own named with no row in the text never moved; what isn't here its place saved
local E = C_EncodingUtil
local function written(data)
    return "KaLiHUDFolder:1:" .. E.EncodeBase64(E.CompressString(E.SerializeCBOR(data)))
end
local function row(order)
    return { side = "folder", folder = "KaLiHUD_Folder900", order = order }
end
local odd = Share.Read(written({ addon = "9.9", db = ns.DB.VERSION, folder = "KaLiHUD_Folder900", settings = {
    folders = { KaLiHUD_Folder900 = { name = "Bizarre", style = "weird", perLine = 99, junk = { deep = true } } },
    macros = { KaLiHUD_Macro900 = { name = "Mot", note = true, text = "x", icon = "no-such-icon" } },
    items = { Absent_Addon = row(5), KaLiHUD_Macro900 = row(10), [stat] = row(20), [deep] = row(30) },
} }))
expect(odd and odd.settings.folders.KaLiHUD_Folder900.style == nil and odd.settings.macros.KaLiHUD_Macro900.icon == nil
    and not Share.HasMacros(odd), "a text's wrong values aren't dropped as it is read, or a note taken for a macro")
local made = odd and Share.Import(odd)
F.RunTimers()
list = made and Hub.InFolder(made) or {}
local saved = Hub.Saved("Absent_Addon")
expect(made and Folders.Get(made).name == "Bizarre" and Folders.Setting(made, "style") == "icons" and #list == 2
    and Macros.Get(at(1)).note and Hub.CopyOf(at(2)) == stat and Hub.Entry(stat).folder == stats
    and Hub.Entry(deep).folder == inner and saved and saved.folder == made,
    "a text's folder doesn't take a copy of what stands in a locked folder, moves the player's own by its id, or "
    .. "forgets what isn't here")
-- (what no version knows of a folder not saved: the review of 2026-12-11)
expect(made and Folders.Get(made).junk == nil, "a key of a text's folder that's no setting is saved as it came")
-- (what isn't here first in the text: first once here, not after the next)
local firstHere = list[1] and Hub.Saved(list[1].name)
expect(saved and firstHere and saved.order < firstHere.order and firstHere.order < Hub.Saved(list[2].name).order,
    "what isn't here, first in a text's folder, isn't saved before the rest: " .. tostring(saved and saved.order)
    .. " " .. tostring(firstHere and firstHere.order))
History.Undo()
F.RunTimers()

-- in a fight: none made, its window not opened
F.combat = true
local refused = Share.Import(Share.Read(text)) == nil and not Share.AskImport()
F.combat = false
expect(refused and #Folders.List() == folders, "a folder is imported during a fight")
-- a fight begun with the window open: said under the box, the text kept, nothing made
Share.AskImport()
taker.Box:SetText(text)
F.EnterCombat()
F.RunScript(taker.Take, "OnClick", "LeftButton")
F.RunTimers()
local kept = taker:IsShown() and taker.Box:GetText() == text and taker.Wrong:GetText() == ERR_NOT_IN_COMBAT
F.LeaveCombat()
taker:Hide()
expect(kept and #Folders.List() == folders, "a fight begun with the window open loses the text pasted, or makes it")
expect(errors() == 0, "a folder as a text errs: " .. select(2, errors()))
