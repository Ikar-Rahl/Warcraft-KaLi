-- A folder as a text, and a text made a folder again (Ikar 2026-12-10: "on folder, I want an export option, that give
-- you a string, and right click, next to create new folder, import new folder").
-- A folder's menu's « Exporter… » writes it and all it holds, however deep, as saved data of its own: its record (not
-- whether it's open, nor what the bar asks of it, where other addons' buttons land or what doesn't fit goes; nor its
-- role: copied, it is the player's), the folders, macros, notes, actions, separators and copies in it, and where each
-- stands. KaLi HUD's own folders in it (UI/Hub/Seeds.lua) go by their role alone; what neither KaLi HUD nor the player
-- made (ours, another addon's, Blizzard's) by its name, one not here now too (an addon not loaded). Written as a set is
-- (Core/Sets.lua), under a head of its own, so that neither is taken for the other.
-- The bar's menu's « Importer un dossier… » reads one back, brought up to date and repaired as the file's own data is
-- (DB.Repaired), so nothing of a text reaches the HUD unchecked, and makes it anew where the menu was opened, one
-- action to undo: each folder, macro, note, action, separator and copy a new one of the player's (a macro's seed gone:
-- none is KaLi HUD's); KaLi HUD's folder of each role and the elements the player has moved in, a copy of ours made
-- where it stands in a locked folder, which nothing leaves; what isn't here now (an addon not loaded) its place saved
-- in it. One holding macros asks first: their commands run when clicked. Not during a fight.
local _, ns = ...

local Share = {}
ns.FolderShare = Share

local Hub, DB = ns.Hub, ns.DB
local L = ns.L

Share.FORMAT = 1
local HEAD = "KaLiHUDFolder:"
-- What of a folder's record stays behind: whether it's open, the bar's (Folders.SetDefault, SetOverflow), its role,
-- which way its list opened before 2026-12-09.
local LEFT = { opened = true, default = true, overflow = true, role = true, dir = true }
-- What of a text's folder a new one takes (settle): its settings this version knows and repairs (Core/DB.lua's: its
-- choices, as many to a line, its boxes), but those that stay behind; nothing else a text may hold, which no repair
-- looks at (the review of 2026-12-11: any key was saved as it came).
local SETTINGS = { perLine = true }
for key in pairs(DB.FOLDER_CHOICES) do
    SETTINGS[key] = not LEFT[key]
end
for _, key in ipairs(DB.FOLDER_FLAGS) do
    SETTINGS[key] = not LEFT[key]
end
-- What of a macro's: its seed (one KaLi HUD made), which of its toggles is on (a copy starts off).
local MACRO_LEFT = { seed = true, on = true }

local function copyOf(t, left)
    local c = {}
    for k, v in pairs(t) do
        if not (left and left[k]) then
            c[k] = type(v) == "table" and copyOf(v) or v
        end
    end
    return c
end

local function inOrder(a, b)
    if a.order ~= b.order then
        return a.order < b.order
    end
    return a.name < b.name
end

-- What stands in folder `id`, in its order (the hub's: Hub.InFolder): what's here, and by its saved place what isn't
-- now (an addon not loaded), its name alone (the review of 2026-12-11: it was left out, where an import keeps it).
local function standing(id)
    local list = {}
    for _, e in ipairs(Hub.InFolder(id)) do
        list[#list + 1] = { name = e.name, order = e.order, e = e }
    end
    for name, saved in Hub.EachSaved() do
        if saved.side == "folder" and saved.folder == id and not Hub.Entry(name) then
            list[#list + 1] = { name = name, order = type(saved.order) == "number" and saved.order or math.huge }
        end
    end
    table.sort(list, inOrder)
    return list
end

-- Folder `id` and all it holds, however deep, into `s`: the tables of a set, its own rows alone.
local function gather(id, s)
    s.folders[id] = copyOf(ns.Folders.Get(id), LEFT)
    for i, member in ipairs(standing(id)) do
        local name, e = member.name, member.e or {}
        if e.isFolder and ns.Seeds.FolderSpec(name) then
            local f = ns.Folders.Get(name)
            s.folders[name] = { name = f.name, role = f.role }
        elseif e.isFolder then
            gather(name, s)
        elseif e.isMacro then
            s.macros[name] = copyOf(ns.Macros.Get(name), MACRO_LEFT)
        elseif e.isAction then
            s.actions[name] = copyOf(ns.Actions.Get(name))
        elseif e.isSeparator then
            local title, line = ns.Separators.Name(name), ns.Separators.StartsLine(name) or nil
            s.separators[name] = (title or line) and { name = title, line = line } or true
        elseif e.isCopy then
            s.copies[name] = { of = Hub.CopyOf(name) }
        end
        s.items[name] = { side = "folder", folder = id, order = i * 10 }
    end
end

-- Folder `id` as a text to copy: one line, its head first. Nil when it can't be made one.
function Share.Export(id)
    local E = C_EncodingUtil
    if not ns.Folders.Get(id) or not (E and E.SerializeCBOR and E.CompressString and E.EncodeBase64) then
        return nil
    end
    local s = { folders = {}, macros = {}, actions = {}, separators = {}, copies = {}, items = {} }
    gather(id, s)
    local ok, text = pcall(function()
        return E.EncodeBase64(E.CompressString(E.SerializeCBOR({ addon = ns.VERSION, db = DB.VERSION, folder = id,
            settings = s })))
    end)
    return ok and type(text) == "string" and (HEAD .. Share.FORMAT .. ":" .. text) or nil
end

-- A text's folder: { folder, its id in the text; settings, its tables repaired }; or nil and why: "not" a folder's
-- text, "cut", or from a "newer" version. The blanks a chat or a mail put in it don't count.
function Share.Read(text)
    if type(text) ~= "string" then
        return nil, "not"
    end
    text = text:gsub("%s+", "")
    local format, body = text:match("^" .. HEAD .. "(%d+):(.+)$")
    if not format then
        return nil, "not"
    end
    if tonumber(format) > Share.FORMAT then
        return nil, "newer"
    end
    local E = C_EncodingUtil
    local ok, data = pcall(function()
        return E.DeserializeCBOR(E.DecompressString(E.DecodeBase64(body)))
    end)
    if not ok or type(data) ~= "table" or type(data.settings) ~= "table" or type(data.db) ~= "number" then
        return nil, "cut"
    end
    if data.db > DB.VERSION then
        return nil, "newer"
    end
    local s = DB.Repaired(data.settings, data.db)
    if not (s and data.folder ~= nil and s.folders[data.folder]) then
        return nil, "cut"
    end
    return { folder = data.folder, settings = s }
end

-- Whether a text's folder holds a macro: its commands run when clicked (a note runs nothing).
function Share.HasMacros(data)
    for _, m in pairs(data.settings.macros) do
        if not m.note then
            return true
        end
    end
    return false
end

-- What stands in the text's folder `id`, in its order.
local function members(s, id)
    local list = {}
    for name, item in pairs(s.items) do
        if item.side == "folder" and item.folder == id then
            list[#list + 1] = name
        end
    end
    table.sort(list, function(a, b)
        local x, y = s.items[a].order or 0, s.items[b].order or 0
        if x ~= y then
            return x < y
        end
        return a < b
    end)
    return list
end

-- Whether a name is one of the ids the hub makes (Core/DB.lua's IDS): in the text, one of its own rows; one with no
-- row there (dropped as it was read) is the player's own here, never moved.
local function made(name)
    for _, prefix in pairs(DB.IDS) do
        if name:find("^" .. prefix .. "%d+$") then
            return true
        end
    end
    return false
end

-- A new folder's settings, the text's folder `f`'s.
local function settle(id, f)
    for key, v in pairs(f) do
        if SETTINGS[key] then
            ns.Folders.Set(id, key, v)
        end
    end
end

-- A new macro's or action's look, the text's row's (`row`): what of it shows, an item's count hidden; each made as new
-- shows as a new one does (the review of 2026-12-10).
local function dress(record, row, kind)
    if record then
        record.iconOnly, record.nameOnly = row.iconOnly, row.nameOnly
        if kind == ns.Actions then
            record.hideValue = row.hideValue
        end
    end
end

local fill

-- Member `name` of the text, made anew or found here, last in folder `into`: the name it stands under here (its new
-- id, or its own), nil for none.
local function take(s, name, into, seen)
    local f, m, a, sep, c = s.folders[name], s.macros[name], s.actions[name], s.separators[name], s.copies[name]
    local id
    if f and f.role then
        id = ns.Folders.ByRole(f.role)
    elseif f then
        id = ns.Folders.Create(f.name)
        settle(id, f)
    elseif m or a then
        local kind = m and ns.Macros or ns.Actions
        if m then
            id = ns.Macros.Create(copyOf(m, MACRO_LEFT))
        else
            id = ns.Actions.Create(a)
        end
        if id then
            dress(kind.Get(id), m or a, kind)
            kind.Redress(id)
        end
    elseif sep then
        id = ns.Separators.Make(sep ~= true and sep or nil)
    elseif c then
        id = Hub.NewCopy(c.of)
    elseif not made(name) then
        local e = Hub.Entry(name)
        if not e then
            -- not here now: there once it is (its place in the text's order: fill)
            return name
        elseif e.ours and (ns.Seeds.InLockedFolder(name) or ns.Seeds.HomeLocked(e.obj)) then
            id = Hub.NewCopy(name)
        elseif not (Hub.IsFixed(name) or ns.Seeds.InLockedFolder(name)) then
            id = name
        end
    end
    if not (id and Hub.InsertIntoFolder(id, into)) then
        return nil
    end
    if f and not f.role then
        fill(s, name, id, seen)
    end
    return id
end

-- What stands in the text's folder `from`, into folder `into`, in the text's order, what isn't here now among the rest
-- (InsertIntoFolder numbers only what's here: one not here, saved first, came after the next; the review of
-- 2026-12-10); a folder of the text once only.
function fill(s, from, into, seen)
    if seen[from] then
        return
    end
    seen[from] = true
    local placed = {}
    for _, name in ipairs(members(s, from)) do
        placed[#placed + 1] = take(s, name, into, seen)
    end
    for i, name in ipairs(placed) do
        Hub.Write(name, { side = "folder", folder = into, order = i * 10 })
    end
    Hub.Changed()
end

-- A text's folder (Read's) made anew at `at` ({ x, y }: where the bar's menu was opened, HubDrag.PlaceAt), else at the
-- bar's right end: one action. Its id; nil during a fight, when the bar holds still.
function Share.Import(data, at)
    if ns.CombatRefused() then
        return nil
    end
    local s, root = data.settings, data.settings.folders[data.folder]
    local id = ns.History.Do("create", nil, function()
        local id = ns.Folders.Create(root.name)
        settle(id, root)
        if at then
            ns.HubDrag.PlaceAt(id, at[1], at[2])
        else
            Hub.Insert(id, "right", 1)
        end
        fill(s, data.folder, id, {})
        return id
    end)
    -- the menu that asked for it gone: lit where it was made
    if id then
        ns.InfoBar.Flash(id)
    end
    return id
end

-- « Exporter… »: its text in the window to copy it from (UI/SetWindow.lua's); said when it can't be made.
function Share.Give(id)
    local text = Share.Export(id)
    if not text then
        ns.Say(L.FOLDER_EXPORT_FAILED)
        return false
    end
    ns.SetWindow.ShowText(string.format(L.FOLDER_EXPORT_TITLE, ns.Folders.Get(id).name), text)
    return true
end

-- « Importer un dossier… »: the window to paste a text in, what's wrong with one said under it, the window staying; one
-- that reads made a folder at `at`, asked first when it holds macros. A fight begun since it opened: said so under it,
-- the text kept (it was lost with the window, nothing made; the review of 2026-12-10).
function Share.AskImport(at)
    return ns.SetWindow.AskText(L.FOLDER_IMPORT_TITLE, L.FOLDER_IMPORT_HINT, function(text)
        if ns.InCombat() then
            return ns.G("ERR_NOT_IN_COMBAT", "Impossible de faire ceci tout en combattant.")
        end
        local data, why = Share.Read(text)
        if not data then
            return L["FOLDER_IMPORT_" .. why]
        end
        if Share.HasMacros(data) then
            ns.Ask(L.FOLDER_IMPORT_MACROS, function()
                Share.Import(data, at)
            end)
        else
            Share.Import(data, at)
        end
    end)
end
