-- Saved data, account-wide (KaLiHUDDB): the options, where each info bar item shows, the folders, the macros, other
-- addons' minimap buttons left to them, where the status bars were dragged in Edit Mode, each character's gold for the
-- gold item, each character's plate as frozen leaving Edit Mode (UI/Plate.lua), and what was made once for the player
-- (`seeds`: « Suite »), so a deleted one isn't made again. And, since 2026-11-19 (Core/Sets.lua): a
-- character's own settings where it has some (`chars`), the account's set aside while such a character plays
-- (`account`, `live`), and the sets of settings kept under a name (`presets`).
-- Rules, as the family's other addons (the format, its versions and these rules: docs/saved-data.md):
-- - Opening works on a copy: the steps from the file's version to this one (DB.STEPS), then the repairs. The copy is
--   used only if all of them succeed. Data from a newer version, or one a step or a repair fails on, is left as it is
--   and the addon does nothing (ns.disabled).
-- - What this version doesn't know (an option, an earlier build's pins, an item's field) stays as it is, unread.
-- - What it can't use is set aside (`setAside`) with where it was and why, never deleted. An option's value set aside
--   comes back once a version that can use it opens the file.
-- - Options hold only what the player changed; defaults are read through.
local _, ns = ...

local DB = {}
ns.DB = DB

DB.VERSION = 2
-- At most this many things set aside, the oldest going first (counted in `setAsideDropped`): only a damaged file, or a
-- bug writing nonsense at every logout, fills it.
DB.SET_ASIDE_MAX = 500
-- maxCorners at this, the slider's top: no limit
DB.UNLIMITED_CORNERS = 40
-- chatShowTime at this, the slider's top: the chat shown for a message doesn't fold back by itself (Ikar 2026-12-01:
-- "repli apres shoudl also have an infinit value"); its foot, 3 s ("make the minimum opening 3sec")
DB.CHAT_SHOW_FOREVER = 61
-- A character's trigger words, commas between them (`chatWords`, by character): the most bytes they hold.
DB.WORDS_BYTES = 400

-- The kinds of message that may show the folded chat by themselves (UI/Windows.lua; Ikar 2026-12-01: "let's have
-- option, first, by type, then, for each type "including NCP", and "Only when your are trigger words""), in the order
-- the page lists them. Each: its key, which names its three options (chatShow<key>, chatShow<key>Npc where creatures
-- have messages of the kind, chatShow<key>Word), the players' events and the creatures', the game's word for it
-- (`label`, a global's name), and how it starts: on, creatures' too, only with a trigger word.
DB.CHAT_KINDS = {
    { key = "Whisper", label = "WHISPER", on = true, npc = true, word = false,
        events = { "CHAT_MSG_WHISPER", "CHAT_MSG_BN_WHISPER" },
        creatures = { "CHAT_MSG_MONSTER_WHISPER", "CHAT_MSG_RAID_BOSS_WHISPER" } },
    { key = "Party", label = "PARTY", on = true, npc = false, word = false,
        events = { "CHAT_MSG_PARTY", "CHAT_MSG_PARTY_LEADER" }, creatures = { "CHAT_MSG_MONSTER_PARTY" } },
    { key = "Raid", label = "RAID", on = true, word = false,
        events = { "CHAT_MSG_RAID", "CHAT_MSG_RAID_LEADER", "CHAT_MSG_RAID_WARNING" } },
    { key = "Instance", label = "INSTANCE_CHAT", on = true, word = false,
        events = { "CHAT_MSG_INSTANCE_CHAT", "CHAT_MSG_INSTANCE_CHAT_LEADER" } },
    { key = "Guild", label = "GUILD_CHAT", on = true, word = true, events = { "CHAT_MSG_GUILD" } },
    { key = "Officer", label = "OFFICER_CHAT", on = true, word = true, events = { "CHAT_MSG_OFFICER" } },
    { key = "Say", label = "SAY", on = true, npc = false, word = true,
        events = { "CHAT_MSG_SAY" }, creatures = { "CHAT_MSG_MONSTER_SAY" } },
    { key = "Yell", label = "YELL", on = true, npc = false, word = true,
        events = { "CHAT_MSG_YELL" }, creatures = { "CHAT_MSG_MONSTER_YELL" } },
    -- (its third option isn't a trigger word but an emote aimed at you: Ikar 2026-12-01, "for emote, the trigegr
    -- worlds rule shoudl be replaced by the "emote targeting you". Trigger world make no sense here")
    -- (on as it starts, aimed at you only: Ikar 2026-12-01, "theses two checkbox shoudl alos be on by default")
    { key = "Emote", label = "EMOTE", on = true, npc = false, word = true, target = true,
        events = { "CHAT_MSG_EMOTE", "CHAT_MSG_TEXT_EMOTE" },
        creatures = { "CHAT_MSG_MONSTER_EMOTE", "CHAT_MSG_RAID_BOSS_EMOTE" } },
    { key = "Channel", label = "CHANNELS", on = true, word = true, events = { "CHAT_MSG_CHANNEL" } },
}

-- reach: how far above the plate, in UIParent's units, a frame may stand and still be taken.
-- bridge: the widest horizontal gap between covered pieces (or a screen edge) that closes up to its lower side.
DB.DEFAULTS = {
    -- Plate & silhouette
    plate = true, reach = 40, bridge = 40,
    corner = 8, fillet = 10, cornerStyle = ns.LOOK.corners, maxCorners = DB.UNLIMITED_CORNERS,
    footGroove = true,
    -- the minimap pockets' free places marked as small recesses while the slots are unlocked
    pocketMarks = true,
    -- Per-component margins & slot padding
    marginBars = 7, padBars = 1,
    marginBags = 7,
    marginStatus = 7,
    -- Minimap ownership & dressing
    minimap = true, minimapRing = "blizzard", minimapHeader = false,
    minimapAutoZoom = 0, minimapZoom = "off",
    -- the day/night ring round the map, % of the icon size
    minimapDielScale = 100,
    -- Unified slot hub (info bar + dome space + minimap pockets + minimap ring)
    slotsLocked = true,
    -- The KaLi border (the shipped look's, Data/Look.lua) and the background: a colour, a material imprinted into it;
    -- colours "rrggbb". Ikar's sizes and opacities (2026-11-15); the colours, the material, the map's ring, the
    -- cartouche and the corners the first style's, « Blizzard - cuivre » (Data/Presets.lua; Ikar 2026-11-17: the
    -- defaults "blizard"), the border copper where it was his dark bronze, now « Steampunk - bronze »'s.
    borderSize = 65, borderAlpha = 75, borderColor = "c4977c",
    bgStyle = "stone", bgIntensity = 50, bgColor = "4a3a2a", bgAlpha = 90,
    -- the style last applied (Data/Presets.lua): what a value the player changed since is told from
    preset = "blizzard",
    -- Windows
    cleanBarArt = true,
    windowFold = true, chatFolded = false, meterFolded = false,
    chatPeekOnType = true, meterUnfoldCombat = false,
    -- the folded chat shown for a message of a kind that is on (each kind's three options below, from
    -- DB.CHAT_KINDS): for this many seconds after the last such message, at its range's top until its arrow folds
    -- it back
    chatShowTime = 15,
    -- a fold animated or not (the darkening blind; the plain one gone, Ikar 2026-11-18: "remove the non darkening
    -- folding, replace the list with a checkbox") and its sound as clicked (ns.FOLD_SOUNDS' or "none")
    foldAnim = true, foldSound = "tome",
    -- what folds them: a cartouche (Data/Cartouches.lua) or "arrow", the arrow alone; lift: its flat line over its place
    foldArt = "bronze1", foldArtWidth = 50, foldArtLift = 0,
    -- Status bars, each its own settings (Ikar 2026-11-15: "make all the setting local to each bar"): its height
    -- follows its text's size; width 0: from the map's ring out to the far end of the bars above it
    statusLeft = "xp", statusRight = "rep",
    statusLeftText = "hover", statusRightText = "hover",
    statusLeftTexture = "forever", statusRightTexture = "forever",
    statusLeftTicks = true, statusRightTicks = true,
    statusLeftNumbers = "values", statusRightNumbers = "values",
    statusLeftFontSize = 11, statusRightFontSize = 11,
    statusLeftWidth = 0, statusRightWidth = 0,
    -- each bar's end cap at the map's side, its shape the corners' ("auto"); its fill towards the map unless reversed
    statusLeftCap = "right", statusRightCap = "left", statusLeftCapShape = "auto", statusRightCapShape = "auto",
    statusLeftReverse = false, statusRightReverse = false,
    -- one for both: Blizzard's and FlareUI's bars hidden while one of ours shows
    hideExternalXP = true,
    -- the mana's regeneration a second's, not in 5 s as the sheet's (Ikar 2026-11-23: "Add an option to show mana as per
    -- second in the settigns menu")
    manaPerSecond = false,
    -- Info bar & items: one size, its text's (Ikar 2026-11-15), the bar's height, the icons and the spacing following
    infoBar = true, infoSize = 10, infoSpacing = 10,
    copper = false, bagsFree = false,
    -- a folder's list opened or shut by a click: ns.FOLDER_SOUNDS' or "none"
    folderSound = "submenu",
    -- in a fight, every folder closing once the pointer has left it, one opening on a click too (Ikar 2026-11-16)
    folderCombatClose = true,
}

for _, kind in ipairs(DB.CHAT_KINDS) do
    kind.show, kind.showWord = "chatShow" .. kind.key, "chatShow" .. kind.key .. "Word"
    kind.showNpc = kind.creatures and "chatShow" .. kind.key .. "Npc" or nil
    DB.DEFAULTS[kind.show], DB.DEFAULTS[kind.showWord] = kind.on, kind.word
    if kind.showNpc then
        DB.DEFAULTS[kind.showNpc] = kind.npc
    end
end

DB.RANGES = {
    reach = { 0, 400 },
    bridge = { 0, 400 },
    corner = { 0, 24 },
    fillet = { 0, 24 },
    maxCorners = { 0, DB.UNLIMITED_CORNERS },
    marginBars = { 0, 32 },
    padBars = { 0, 16 },
    marginBags = { 0, 32 },
    marginStatus = { 0, 24 },
    minimapAutoZoom = { 0, 20 },
    chatShowTime = { 3, DB.CHAT_SHOW_FOREVER },
    minimapDielScale = { 50, 125 },
    foldArtWidth = { 20, 100 },
    foldArtLift = { -20, 20 },
    statusLeftWidth = { 0, 1200 },
    statusRightWidth = { 0, 1200 },
    statusLeftFontSize = { 6, 16 },
    statusRightFontSize = { 6, 16 },
    infoSize = { 6, 20 },
    infoSpacing = { 6, 28 },
    borderSize = { 50, 100 },
    borderAlpha = { 0, 100 },
    bgIntensity = { 0, 100 },
    bgAlpha = { 0, 100 },
}

local SHOW_MODES = { always = true, hover = true, off = true }
local CAP_ENDS = { right = true, left = true, none = true }
local CAP_SHAPES = { auto = true, bevel = true, round = true, square = true }
local STATUS_TEXT = { hover = true, always = true }
local STATUS_TEXTURES = { forever = true, striped = true, flat = true }
local STATUS_NUMBERS = { values = true, percent = true, both = true, remaining = true }
local FOLD_ARTS = { arrow = true }
for _, id in ipairs(ns.CARTOUCHE_ORDER) do
    FOLD_ARTS[id] = true
end
-- The map's ring: KaLi's border, Blizzard's, Blizzard's classic recess, or one of Ikar's (Data/MinimapRings.lua).
local MINIMAP_RINGS = { kali = true, blizzard = true, none = true }
for id in pairs(ns.MINIMAP_RINGS) do
    MINIMAP_RINGS[id] = true
end
local FOLD_SOUNDS, FOLDER_SOUNDS = { none = true }, { none = true }
for key in pairs(ns.FOLD_SOUNDS) do
    FOLD_SOUNDS[key] = true
end
for key in pairs(ns.FOLDER_SOUNDS) do
    FOLDER_SOUNDS[key] = true
end
DB.CHOICES = {
    statusLeft = { xp = true, rep = true, honor = true, none = true },
    statusRight = { xp = true, rep = true, honor = true, none = true },
    statusLeftCap = CAP_ENDS, statusRightCap = CAP_ENDS,
    statusLeftCapShape = CAP_SHAPES, statusRightCapShape = CAP_SHAPES,
    statusLeftText = STATUS_TEXT, statusRightText = STATUS_TEXT,
    statusLeftTexture = STATUS_TEXTURES, statusRightTexture = STATUS_TEXTURES,
    statusLeftNumbers = STATUS_NUMBERS, statusRightNumbers = STATUS_NUMBERS,
    minimapRing = MINIMAP_RINGS,
    minimapZoom = SHOW_MODES,
    bgStyle = { smooth = true, rock = true, stone = true, darkstone = true, marble = true, leather = true, wood = true,
        planks = true, masonry = true, parchment = true },
    cornerStyle = { round = true, square = true, bevel = true },
    foldArt = FOLD_ARTS,
    foldSound = FOLD_SOUNDS,
    folderSound = FOLDER_SOUNDS,
    preset = ns.PRESET_BY_ID,
}
-- Colours: "rrggbb".
DB.COLORS = { borderColor = true, bgColor = true }
local function isColor(v)
    return type(v) == "string" and v:match("^%x%x%x%x%x%x$") ~= nil
end
local OPTIONS = { __index = DB.DEFAULTS }

local finite, deepCopy = ns.Finite, ns.DeepCopy

-- Why this version can't use a saved option's value, or nil: an option it doesn't know is never judged.
local function optionWrong(key, v)
    local default = DB.DEFAULTS[key]
    if default == nil then
        return nil
    elseif type(v) ~= type(default) then
        return "not a " .. type(default)
    elseif DB.CHOICES[key] and not DB.CHOICES[key][v] then
        return "not a choice of this version"
    elseif DB.COLORS[key] and not isColor(v) then
        return "not a colour"
    end
    local range = DB.RANGES[key]
    if range and not (finite(v) and v >= range[1] and v <= range[2]) then
        return "out of range"
    end
end

DB.SIDES = {
    left = true, free = true, centre = true, right = true,
    pocketLeft = true, pocketRight = true, ring = true,
    folder = true, hidden = true,
}
DB.SHOW_MODES = { always = true, hover = true }
-- An element's look on the bar as it was saved until 2026-12-02 (`look`), read once as its two choices (UI/Hub/Hub.lua's
-- LookOnce).
DB.ITEM_LOOKS = { both = true, icon = true, text = true }
-- A folder's settings (UI/Hub/Folders.lua): what its list shows, which way it runs, how it opens, the icon it wears
-- (Data/Icons.lua's). `dir`, which way its list opened until 2026-12-09 (each now opens up and to the right): no longer
-- read, kept as it was saved.
DB.FOLDER_CHOICES = {
    style = { icons = true, text = true, names = true },
    flow = { horizontal = true, vertical = true },
    dir = { upleft = true, upright = true, downleft = true, downright = true },
    open = { click = true, persist = true, leave = true, hover = true },
    icon = {},
}
for _, icon in ipairs(ns.ICONS) do
    DB.FOLDER_CHOICES.icon[icon[1]] = true
end
-- A folder's boxes, each true or nothing: its list open, where other addons' buttons land, where what doesn't fit on
-- the bar goes (UI/Hub/InfoBar.lua's fit), its icon alone or its name alone, its list's values hidden, aligned on its
-- right, those that say nothing in grey (UI/Hub/Folders.lua).
DB.FOLDER_FLAGS = { "opened", "default", "overflow", "iconOnly", "nameOnly", "hideValues", "align", "dim" }
-- How many to a line of a folder's list: a slider up to 25 (Ikar 2026-11-20: "Ça doit être un slider avec la limite
-- max à 25"), a column of the character's attributes holding fourteen.
DB.PER_LINE = { 1, 25 }
-- What the hub makes is saved under an id, its kind's prefix and a number (UI/Hub/Hub.lua's Made): a folder, a macro
-- or a separator under any other key goes at load. A folder so saved had a plain button where its code takes a
-- secure one for granted, and raised an error at every layout (the review of 2026-11-18).
-- A copy (UI/Hub/Hub.lua's copies): one of our items shown once more, out of the locked folder it stands in. An action
-- (UI/Hub/Actions.lua): what an action bar's slot holds, let go on the hub.
DB.IDS = { folders = "KaLiHUD_Folder", macros = "KaLiHUD_Macro", separators = "KaLiHUD_Separator",
    copies = "KaLiHUD_Copy", actions = "KaLiHUD_Action" }
local function isId(kind, id)
    return type(id) == "string" and id:find("^" .. DB.IDS[kind] .. "%d+$") ~= nil
end
DB.NAME_BYTES = 120
-- A macro's own commands: the game's 255 letters (MACROFRAME_CHAR_LIMIT), each up to 4 bytes; a note's text, 1000.
DB.MACRO_BYTES = 1020
DB.NOTE_BYTES = 4000
-- A macro's button's description: one line of 40 letters (UI/Hub/Macros.lua's DESC_LETTERS), each up to 4 bytes.
DB.DESC_BYTES = 160
-- A folder's role (UI/Hub/Seeds.lua's: "weapons", "stats"...), at most this long.
DB.ROLE_BYTES = 40
-- The status bars dragged in Edit Mode, by side: { x, y, w }, their bottom left and the width they had.
DB.PLACES = { left = true, right = true }

local function blank()
    return { version = DB.VERSION, options = {}, items = {}, folders = {}, macros = {}, separators = {}, copies = {},
        actions = {}, buttonsLeft = {}, statusPlaces = {}, gold = {}, plates = {}, seeds = {}, cvars = {}, chars = {},
        presets = {}, chatWords = {}, setAside = {} }
end
-- Tables a later build added: missing from an older file, they are made, not repaired.
local ADDED = { folders = true, macros = true, separators = true, buttonsLeft = true, statusPlaces = true, plates = true,
    seeds = true, cvars = true, chars = true, presets = true, copies = true, chatWords = true, setAside = true,
    actions = true }
-- What the settings are made of (Core/Sets.lua): the tables a character has of its own when it leaves the account's,
-- and a set kept under a name holds. Not the gold, the plates, the game's settings kept: each character's as it is.
DB.SET_FIELDS = { "options", "items", "folders", "macros", "separators", "copies", "actions", "buttonsLeft",
    "statusPlaces", "seeds" }
-- The game's own settings the HUD turns off while it has their part of the screen (`cvars`): each one's value as the
-- player had it, put back when the HUD gives that part back (UI/Minimap.lua: the coordinates under the map), and at
-- each logout, marked so (":back") to be taken again at the next login.
DB.KEPT_CVARS = { minimapShowPlayerCoords = true }

-- The repairs below take `drop(t, key, where, why)`, Open's: t[key] set aside, with where it was and why, and taken out.

-- A character's frozen plate: the screen's size it was made at, when, and the frames, each a name and a rectangle.
local function plateWhole(p)
    return type(p) == "table" and finite(p.W) and finite(p.H) and type(p.frames) == "table"
end

-- A plate's part that isn't so goes aside, the rest stays: a frame, its date, what a status bar showed.
local function repairPlate(p, where, drop)
    local keys = {}
    for i, f in pairs(p.frames) do
        if finite(i) and type(f) == "table" and type(f.key) == "string" and finite(f.x) and finite(f.y) and finite(f.w)
            and finite(f.h) then
            keys[#keys + 1] = i
        else
            drop(p.frames, i, where .. ".frames." .. tostring(i), "not a frame")
        end
    end
    table.sort(keys)
    local frames = {}
    for n, i in ipairs(keys) do
        frames[n] = p.frames[i]
    end
    p.frames = frames
    if p.t ~= nil and not finite(p.t) then
        drop(p, "t", where .. ".t", "not a date")
    end
    -- what each status bar showed: { kind, shows }
    if p.bars ~= nil and type(p.bars) ~= "table" then
        drop(p, "bars", where .. ".bars", "not a table")
    end
    for side, b in pairs(p.bars or {}) do
        if not DB.PLACES[side] or type(b) ~= "table" or type(b.kind) ~= "string" or type(b.shows) ~= "boolean" then
            drop(p.bars, side, where .. ".bars." .. tostring(side), "not a bar's")
        end
    end
end

local function badFolder(id, f)
    return not isId("folders", id) or type(f) ~= "table" or type(f.name) ~= "string" or f.name == ""
        or #f.name > DB.NAME_BYTES
end

-- A folder's settings put right.
local function repairFolder(f, where, drop)
    for key, choices in pairs(DB.FOLDER_CHOICES) do
        if f[key] ~= nil and not choices[f[key]] then
            drop(f, key, where .. "." .. key, "not a choice of this version")
        end
    end
    local n = f.perLine
    if n ~= nil and not (finite(n) and n % 1 == 0 and n >= DB.PER_LINE[1] and n <= DB.PER_LINE[2]) then
        drop(f, "perLine", where .. ".perLine", "out of range")
    end
    for _, key in ipairs(DB.FOLDER_FLAGS) do
        if f[key] ~= nil and f[key] ~= true then
            drop(f, key, where .. "." .. key, "not true")
        end
    end
    DB.RepairLook(f, where, drop)
    if f.role ~= nil and not (type(f.role) == "string" and f.role ~= "" and #f.role <= DB.ROLE_BYTES) then
        drop(f, "role", where .. ".role", "not a role")
    end
end

-- A macro (UI/Hub/Macros.lua): its name, its icon (the library's, else none), and what it runs, its own commands or
-- one of the game's macros by name, or nothing (a note, its text longer); one made by KaLi HUD, its seed (UI/Hub/
-- Seeds.lua's "<role>:<key>"). One with no name goes; a field that can't be goes, the rest stays.
local function badMacro(id, m)
    return not isId("macros", id) or type(m) ~= "table" or type(m.name) ~= "string" or m.name == ""
        or #m.name > DB.NAME_BYTES
end

-- A folder's, a macro's or an action's look (UI/Hub/Hub.lua's Hub.Shows): its icon alone or its name alone, true,
-- never both (its name alone goes aside); but an action's (`valued`), whose item's count may show alone (the review of
-- 2026-12-10: set so, it went aside at the next login).
function DB.RepairLook(t, where, drop, valued)
    for _, key in ipairs({ "iconOnly", "nameOnly" }) do
        if t[key] ~= nil and t[key] ~= true then
            drop(t, key, where .. "." .. key, "not true")
        end
    end
    if t.iconOnly and t.nameOnly and not valued then
        drop(t, "nameOnly", where .. ".nameOnly", "with its icon alone")
    end
end

local function repairMacro(m, where, drop)
    DB.RepairLook(m, where, drop)
    if m.icon ~= nil and not DB.FOLDER_CHOICES.icon[m.icon] then
        drop(m, "icon", where .. ".icon", "not an icon of this version")
    end
    if m.note ~= nil and m.note ~= true then
        drop(m, "note", where .. ".note", "not true")
    end
    local most = m.note and DB.NOTE_BYTES or DB.MACRO_BYTES
    if m.text ~= nil and not (type(m.text) == "string" and #m.text <= most) then
        drop(m, "text", where .. ".text", "not a text or too long")
    end
    if m.macro ~= nil and not (type(m.macro) == "string" and m.macro ~= "" and #m.macro <= DB.NAME_BYTES) then
        drop(m, "macro", where .. ".macro", "not a macro's name")
    end
    -- its right-click's own commands, as long as its own; its own tooltip, as long as a note's text (Ikar 2026-11-17)
    if m.right ~= nil and not (type(m.right) == "string" and m.right ~= "" and #m.right <= DB.MACRO_BYTES) then
        drop(m, "right", where .. ".right", "not a text or too long")
    end
    if m.tip ~= nil and not (type(m.tip) == "string" and m.tip ~= "" and #m.tip <= DB.NOTE_BYTES) then
        drop(m, "tip", where .. ".tip", "not a text or too long")
    end
    -- its buttons' descriptions, a line each (Ikar 2026-11-18)
    for _, key in ipairs({ "leftDesc", "rightDesc" }) do
        local d = m[key]
        if d ~= nil and not (type(d) == "string" and d:find("%S") and not d:find("[\r\n]") and #d <= DB.DESC_BYTES) then
            drop(m, key, where .. "." .. key, "not a line or too long")
        end
    end
    if m.seed ~= nil and not (type(m.seed) == "string" and m.seed:find("^[^:]+:.") and #m.seed <= DB.NAME_BYTES) then
        drop(m, "seed", where .. ".seed", "not a seed")
    end
    -- each button a toggle (Ikar 2026-12-07), its commands to switch off as long as its own, its icon once on the
    -- library's; which is on, one that is a toggle
    for _, side in ipairs({ "left", "right" }) do
        local key, off, icon = side .. "Toggle", side .. "Off", side .. "Icon"
        if m[key] ~= nil and m[key] ~= true then
            drop(m, key, where .. "." .. key, "not true")
        end
        if m[off] ~= nil and not (type(m[off]) == "string" and m[off] ~= "" and #m[off] <= DB.MACRO_BYTES) then
            drop(m, off, where .. "." .. off, "not a text or too long")
        end
        if m[icon] ~= nil and not DB.FOLDER_CHOICES.icon[m[icon]] then
            drop(m, icon, where .. "." .. icon, "not an icon of this version")
        end
        -- none on a note, nor on a left button running one of the game's macros (Macros' toggles; the review of
        -- 2026-12-07: armed, its icon switched and its commands never ran); what's a toggle's, with it alone
        if m[key] and (m.note or side == "left" and m.macro ~= nil) then
            drop(m, key, where .. "." .. key, m.note and "on a note" or "on a game's macro")
        end
        for _, k in ipairs({ off, icon }) do
            if m[k] ~= nil and not m[key] then
                drop(m, k, where .. "." .. k, "not a toggle's")
            end
        end
    end
    if m.on ~= nil and not ((m.on == "left" or m.on == "right") and m[m.on .. "Toggle"]) then
        drop(m, "on", where .. ".on", "not a toggle's button")
    end
end

-- An action (UI/Hub/Actions.lua): its name (the game's, as it was made), its look, and one thing of the game's, a
-- spell, an item or a toy by its id, or one of the game's macros by name, in that order (DB.ACTION_KINDS).
-- One with no name, or none of them, goes; with more than one, the first stays.
DB.ACTION_KINDS = { "spell", "item", "toy", "macro" }
function DB.IsGameThing(kind, v)
    if kind == "macro" then
        return type(v) == "string" and v ~= "" and #v <= DB.NAME_BYTES
    end
    return type(v) == "number" and v > 0 and v < 2 ^ 31 and v % 1 == 0
end

local function badAction(id, a)
    if not isId("actions", id) or type(a) ~= "table" or type(a.name) ~= "string" or a.name == ""
        or #a.name > DB.NAME_BYTES then
        return true
    end
    for _, kind in ipairs(DB.ACTION_KINDS) do
        if DB.IsGameThing(kind, a[kind]) then
            return false
        end
    end
    return true
end

local function repairAction(a, where, drop)
    DB.RepairLook(a, where, drop, true)
    -- its icon the game's (Ikar 2026-12-09: "no change icon or rename on them"); an item's count hidden or not
    if a.icon ~= nil then
        drop(a, "icon", where .. ".icon", "an action wears the game's")
    end
    if a.hideValue ~= nil and a.hideValue ~= true then
        drop(a, "hideValue", where .. ".hideValue", "not true")
    end
    local kept
    for _, kind in ipairs(DB.ACTION_KINDS) do
        if a[kind] ~= nil then
            if kept then
                drop(a, kind, where .. "." .. kind, "with a " .. kept)
            elseif not DB.IsGameThing(kind, a[kind]) then
                drop(a, kind, where .. "." .. kind, "not the game's")
            else
                kept = kind
            end
        end
    end
end

-- The file as it is kept: the account's settings where the settings in use are read. While a character plays on
-- its own, those stand there and the account's wait aside (`account`); this puts each back where it is kept, the
-- character's under its name. Before the game writes the file; and as it opens, for one written without this (the
-- game gone before its last event).
local function leave(db)
    local key, account = db.live, db.account
    if type(key) == "string" and type(account) == "table" then
        if type(db.chars) ~= "table" then
            db.chars = {}
        end
        local c = type(db.chars[key]) == "table" and db.chars[key] or {}
        db.chars[key] = c
        c.own, c.settings = true, {}
        for _, field in ipairs(DB.SET_FIELDS) do
            c.settings[field] = db[field]
            db[field] = account[field]
        end
        if type(c.settings.options) == "table" then
            setmetatable(c.settings.options, nil)
        end
        if type(db.options) == "table" then
            setmetatable(db.options, OPTIONS)
        end
    end
    db.live, db.account = nil, nil
end
DB.Leave = leave

-- ---------- Upgrades ----------

-- Step n turns version n - 1 into version n, on the copy Open works on: the file's settings and the ones it keeps
-- (each character's own, the sets kept under a name) alike. A released step never changes and reads no table that may
-- change later (DEFAULTS, CHOICES): what it needs is written in it. What it takes out that no other place keeps goes
-- aside as a repair's does, by `aside(at, why, v)` (the rule above; the review of 2026-12-07). A new format: a step, a
-- fixture in KaLiHUD_Tests/Test_DB.lua (never edited afterwards) and a line in docs/saved-data.md.
DB.STEPS = {
    -- 2026-12-07. Version 1, every build up to 0.9.6, was rewritten each time a load read it; once now, here.
    [2] = function(db, aside)
        -- the status bars' settings both shared until each had its own (2026-11-15): to each bar not set yet
        local shared = { "Text", "Texture", "Ticks", "Numbers", "FontSize", "Width" }
        -- cartouches no longer made, each to its nearest still made, the same piece so its lift still fits (the
        -- Ornates, 2026-11-16; the Steampunk 2, 2026-11-20); rings no longer made, to the one in their place (2026-11-20)
        local arts = { complex1 = "complex1darkgold", complex2 = "complex2silver", steampunk2 = "steampunk" }
        local rings = { steampunk1 = "steampunk", steampunk2 = "steampunk" }
        -- what was tried and dropped (2026-11-16); the clock's own two settings, the game's read since 2026-11-17; the
        -- info bar's sizes but its text's; a cartouche's size as its ring's, which says nothing of its width since
        -- 2026-11-20
        local gone = { "borderProfile", "borderPolish", "borderNotches", "light", "innerShade", "innerShadeAlpha",
            "innerLine", "slotWells", "emptySlotAlpha", "slotRecess", "clock24", "clockServer", "infoHeight",
            "infoFontSize", "infoIconSize", "foldArtSize" }
        local function options(o, where)
            if type(o) ~= "table" then
                return
            end
            for _, suffix in ipairs(shared) do
                local v = o["status" .. suffix]
                if v ~= nil then
                    local taken = false
                    for _, bar in ipairs({ "statusLeft", "statusRight" }) do
                        if o[bar .. suffix] == nil then
                            o[bar .. suffix], taken = v, true
                        end
                    end
                    if not taken then
                        aside(where .. "status" .. suffix, "each bar has its own", v)
                    end
                    o["status" .. suffix] = nil
                end
            end
            o.foldArt = arts[o.foldArt] or o.foldArt
            o.minimapRing = rings[o.minimapRing] or o.minimapRing
            -- the fold's animation a list until 2026-11-18 ("none", "blind", "shade"): none off, either blind on
            if type(o.foldAnim) == "string" then
                o.foldAnim = o.foldAnim ~= "none"
            end
            if o.infoSize == nil and o.infoFontSize ~= nil then
                o.infoSize = o.infoFontSize
            end
            for _, key in ipairs(gone) do
                if o[key] ~= nil then
                    aside(where .. key, "no longer an option", o[key])
                    o[key] = nil
                end
            end
        end
        options(db.options, "options.")
        for name, list in pairs({ chars = db.chars, presets = db.presets }) do
            if type(list) == "table" then
                for key, kept in pairs(list) do
                    if type(kept) == "table" and type(kept.settings) == "table" then
                        options(kept.settings.options, name .. "." .. tostring(key) .. ".settings.options.")
                    end
                end
            end
        end
    end,
}

-- ---------- Set aside ----------

-- The file's list of what was set aside, read: { t, at, why, v } each, in order; what else it holds goes into it as
-- it is.
local function asideList(kept, now)
    local list = {}
    if kept == nil then
        return list
    elseif type(kept) ~= "table" then
        list[1] = { t = now, at = "setAside", why = "not a list", v = kept }
        return list
    end
    local keys = {}
    for k in pairs(kept) do
        if finite(k) then
            keys[#keys + 1] = k
        end
    end
    table.sort(keys)
    for _, k in ipairs(keys) do
        local e = kept[k]
        list[#list + 1] = type(e) == "table" and type(e.at) == "string" and e
            or { t = now, at = "setAside", why = "not an entry", v = e }
    end
    for k, e in pairs(kept) do
        if not finite(k) then
            list[#list + 1] = { t = now, at = "setAside", why = "not an entry", v = e }
        end
    end
    return list
end

-- The list kept to its most, the oldest going first, counted.
local function cap(db)
    local list = db.setAside
    local over = #list - DB.SET_ASIDE_MAX
    if over > 0 then
        local kept = {}
        for i = over + 1, #list do
            kept[#kept + 1] = list[i]
        end
        db.setAside = kept
        db.setAsideDropped = (finite(db.setAsideDropped) and db.setAsideDropped or 0) + over
    end
end

-- An option's value set aside, back in its place once this version can use it (a version gone back to, then left),
-- the latest first: only into an option still unset, so one chosen since, other than its default, stays. From the
-- file's list, under `prefix`: "options.", or a character's own settings' "chars.<key>.settings.options.".
local function restore(db, prefix, o)
    local list, back = db.setAside, {}
    for i = #list, 1, -1 do
        local e = list[i]
        local key = e.at:sub(1, #prefix) == prefix and e.at:sub(#prefix + 1)
        if key and DB.DEFAULTS[key] ~= nil and rawget(o, key) == nil and not optionWrong(key, e.v) then
            o[key] = e.v
            back[i] = true
        end
    end
    if next(back) then
        local n, len = 0, #list
        for i = 1, len do
            if not back[i] then
                n = n + 1
                list[n] = list[i]
            end
        end
        for i = len, n + 1, -1 do
            list[i] = nil
        end
    end
end

-- ---------- Opening ----------

-- The repairs, on the copy Open works on: every table there and of its kind, every value one this version can use,
-- what isn't set aside. Returns how many were put right.
local function repair(saved, now, stepped)
    local list = asideList(saved.setAside, now)
    -- what the steps took out, after what was aside before (not counted: no repair)
    for _, e in ipairs(stepped) do
        list[#list + 1] = e
    end
    local fixed = 0
    local function aside(where, why, v)
        list[#list + 1] = { t = now, at = where, why = why, v = v }
        fixed = fixed + 1
    end
    local function drop(t, key, where, why)
        aside(where, why, t[key])
        t[key] = nil
    end
    for key in pairs(blank()) do
        if key ~= "version" and key ~= "setAside" and type(saved[key]) ~= "table" then
            if saved[key] ~= nil then
                aside(key, "not a table", saved[key])
            elseif not ADDED[key] then
                fixed = fixed + 1
            end
            saved[key] = {}
        end
    end
    saved.setAside = list
    if saved.setAsideDropped ~= nil and not finite(saved.setAsideDropped) then
        saved.setAsideDropped = nil
    end
    local o = saved.options
    for key, v in pairs(o) do
        local why = optionWrong(key, v)
        if why then
            drop(o, key, "options." .. key, why)
        end
    end
    -- once what can't be used is aside: an older value that can comes back in its place at this load, not the next
    -- (the review of 2026-12-07)
    restore(saved, "options.", o)
    for id, f in pairs(saved.folders) do
        local where = "folders." .. tostring(id)
        if badFolder(id, f) then
            drop(saved.folders, id, where, "not a folder")
        else
            repairFolder(f, where, drop)
        end
    end
    -- one folder at the most takes what doesn't fit on the bar (UI/Hub/Folders.lua's SetOverflow): « Suite » when it
    -- is one of several, else the first by its id. Two were flagged where « Suite » was made while the player's own
    -- stood hidden, and the hidden one kept being asked (the review of 2026-12-21)
    local taking = {}
    for id, f in pairs(saved.folders) do
        if f.overflow then
            taking[#taking + 1] = id
        end
    end
    if #taking > 1 then
        table.sort(taking, function(a, b)
            local suiteA, suiteB = saved.folders[a].role == "overflow", saved.folders[b].role == "overflow"
            if suiteA ~= suiteB then
                return suiteA
            end
            return a < b
        end)
        for i = 2, #taking do
            drop(saved.folders[taking[i]], "overflow", "folders." .. taking[i] .. ".overflow", "another folder's")
        end
    end
    for id, m in pairs(saved.macros) do
        local where = "macros." .. tostring(id)
        if badMacro(id, m) then
            drop(saved.macros, id, where, "not a macro")
        else
            repairMacro(m, where, drop)
        end
    end
    for id, a in pairs(saved.actions) do
        local where = "actions." .. tostring(id)
        if badAction(id, a) then
            drop(saved.actions, id, where, "not an action")
        else
            repairAction(a, where, drop)
        end
    end
    -- a copy: the item it shows, by its name
    for id, c in pairs(saved.copies) do
        if not isId("copies", id) or type(c) ~= "table" or type(c.of) ~= "string" or c.of == ""
            or #c.of > DB.NAME_BYTES then
            drop(saved.copies, id, "copies." .. tostring(id), "not a copy")
        end
    end
    for key, done in pairs(saved.seeds) do
        if done ~= true then
            drop(saved.seeds, key, "seeds." .. tostring(key), "not true")
        end
    end
    for name, was in pairs(saved.cvars) do
        if not DB.KEPT_CVARS[name] or type(was) ~= "string" then
            drop(saved.cvars, name, "cvars." .. tostring(name), "not a game setting kept")
        end
    end
    -- an element's key is its name, a text: any other (a file edited by hand, or damaged) reached the code that reads
    -- names and stopped the first setup (the review of 2026-11-17)
    for name, item in pairs(saved.items) do
        local where = "items." .. tostring(name)
        if type(name) ~= "string" or type(item) ~= "table"
            or item.side ~= nil and not DB.SIDES[item.side]
            or item.last ~= nil and not DB.SIDES[item.last]
            or (item.side == "folder" or item.last == "folder") and not saved.folders[item.folder]
            or item.order ~= nil and not finite(item.order)
            or item.angle ~= nil and not (finite(item.angle) and item.angle >= 0 and item.angle < 360)
            or item.pos ~= nil and not (finite(item.pos) and item.pos >= 0 and item.pos <= 1)
            or item.show ~= nil and not DB.SHOW_MODES[item.show] then
            drop(saved.items, name, where, "not an element's place")
        elseif item.slot ~= nil and not (finite(item.slot) and item.slot == math.floor(item.slot) and item.slot >= 1
            and item.slot <= 64) then
            -- a pocket's place that can't be: the first free one
            drop(item, "slot", where .. ".slot", "not a pocket")
        end
        -- how it shows (UI/Hub/Hub.lua's Shows, Rename, SetIcon): its name and its icon of the player's, its name, its
        -- icon and its value shown or not, the look of before read once; one that can't be goes aside, the element as
        -- it comes
        if saved.items[name] == item and type(item) == "table" then
            if item.look ~= nil and not DB.ITEM_LOOKS[item.look] then
                drop(item, "look", where .. ".look", "not a look")
            end
            if item.label ~= nil and not (type(item.label) == "string" and item.label ~= ""
                and #item.label <= DB.NAME_BYTES) then
                drop(item, "label", where .. ".label", "not a name")
            end
            if item.icon ~= nil and not DB.FOLDER_CHOICES.icon[item.icon] then
                drop(item, "icon", where .. ".icon", "not an icon of this version")
            end
            for _, key in ipairs({ "showName", "showIcon", "showValue" }) do
                if item[key] ~= nil and type(item[key]) ~= "boolean" then
                    drop(item, key, where .. "." .. key, "not true or false")
                end
            end
        end
    end
    -- a folder in a folder (UI/Hub/Folders.lua), never in itself: one in a ring of them goes back where it goes by
    -- default, the first by its id, the ring broken there
    local folderIds = {}
    for id in pairs(saved.folders) do
        folderIds[#folderIds + 1] = id
    end
    table.sort(folderIds)
    for _, id in ipairs(folderIds) do
        local at, steps = id, 0
        while steps <= #folderIds do
            local item = saved.items[at]
            if not (type(item) == "table" and item.side == "folder") then
                break
            end
            at, steps = item.folder, steps + 1
            if at == id then
                drop(saved.items, id, "items." .. id, "in a ring of folders")
                break
            end
        end
    end
    -- a separator stands in a folder (UI/Hub/Separators.lua): true, or its title and whether it starts a line of the
    -- list ({ name, line }); one that's anything else, or in no folder, goes aside; a field that can't be too, the rest
    -- stays
    for id, on in pairs(saved.separators) do
        local item = saved.items[id]
        local where = "separators." .. tostring(id)
        if not (on == true or type(on) == "table") or not isId("separators", id)
            or not (type(item) == "table" and item.side == "folder") then
            drop(saved.separators, id, where, "not a separator in a folder")
        elseif type(on) == "table" then
            for key, v in pairs(on) do
                local good = key == "name" and type(v) == "string" and v ~= "" and #v <= DB.NAME_BYTES
                    or key == "line" and v == true
                if not good then
                    drop(on, key, where .. "." .. tostring(key), "not a separator's")
                end
            end
            if next(on) == nil then
                saved.separators[id] = true
            end
        end
    end
    for name, left in pairs(saved.buttonsLeft) do
        if type(name) ~= "string" or left ~= true then
            drop(saved.buttonsLeft, name, "buttonsLeft." .. tostring(name), "not true")
        end
    end
    for side, place in pairs(saved.statusPlaces) do
        if not DB.PLACES[side] or type(place) ~= "table"
            or not (finite(place.x) and finite(place.y) and finite(place.w)) then
            drop(saved.statusPlaces, side, "statusPlaces." .. tostring(side), "not a place")
        end
    end
    for key, entry in pairs(saved.gold) do
        if type(entry) ~= "table" or not finite(entry.money) then
            drop(saved.gold, key, "gold." .. tostring(key), "not a sum")
        end
    end
    -- each character's trigger words (Ikar 2026-12-01: "trigger words per character"), a text of its own
    for key, words in pairs(saved.chatWords) do
        if type(key) ~= "string" or type(words) ~= "string" or #words > DB.WORDS_BYTES then
            drop(saved.chatWords, key, "chatWords." .. tostring(key), "not a text or too long")
        end
    end
    for key, p in pairs(saved.plates) do
        local where = "plates." .. tostring(key)
        if type(key) ~= "string" or not plateWhole(p) then
            drop(saved.plates, key, where, "not a plate")
        else
            repairPlate(p, where, drop)
        end
    end
    -- each character's own settings and the sets kept under a name: one that isn't what it should be goes aside; what
    -- each holds is repaired when it is taken (DB.Repaired), as this file's is here
    for key, c in pairs(saved.chars) do
        if type(key) ~= "string" or type(c) ~= "table" or (c.settings ~= nil and type(c.settings) ~= "table") then
            drop(saved.chars, key, "chars." .. tostring(key), "not a character's")
        end
    end
    local sets = {}
    for i, p in pairs(saved.presets) do
        local where = "presets." .. tostring(i)
        if type(p) == "table" and type(p.name) == "string" and p.name ~= "" and type(p.settings) == "table" then
            -- when it was kept and by whom, whether it is the settings as they were, whether it came from a text: one
            -- that can't be goes aside, the set stays (a date that was a text stopped its window from opening: the
            -- review of 2026-11-19)
            if p.at ~= nil and not finite(p.at) then
                drop(p, "at", where .. ".at", "not a date")
            end
            if p.by ~= nil and type(p.by) ~= "string" then
                drop(p, "by", where .. ".by", "not a character's")
            end
            for _, mark in ipairs({ "backup", "imported" }) do
                if p[mark] ~= nil and p[mark] ~= true then
                    drop(p, mark, where .. "." .. mark, "not true")
                end
            end
            sets[#sets + 1] = p
        else
            aside(where, "not a set", p)
        end
    end
    table.sort(sets, function(a, b)
        return (tonumber(a.at) or 0) < (tonumber(b.at) or 0)
    end)
    saved.presets = sets
    cap(saved)
    return fixed
end

-- The saved table, made usable: data and info ({ firstRun, fixed: how many values were put right, each set aside }),
-- or nil and why it's refused. The data is a copy, which the caller keeps: the saved table is never changed.
function DB.Open(saved, now)
    if saved == nil then
        local data = blank()
        setmetatable(data.options, OPTIONS)
        return data, { firstRun = true, fixed = 0 }
    end
    if type(saved) ~= "table" then
        return nil, "not a table"
    end
    local version = saved.version
    if not finite(version) then
        return nil, "no version"
    elseif version < 1 or version % 1 ~= 0 then
        return nil, "bad version " .. tostring(version)
    elseif version > DB.VERSION then
        return nil, "version " .. tostring(version)
    end
    now = now or time()
    local data = deepCopy(saved)
    local ok, err = pcall(leave, data)
    if not ok then
        return nil, "own settings: " .. tostring(err)
    end
    -- the steps and repairs read what is saved, not the defaults leave gives the options to read through
    if type(data.options) == "table" then
        setmetatable(data.options, nil)
    end
    -- what a step takes out, set aside by the repairs (rule 3)
    local stepped = {}
    local function aside(at, why, v)
        stepped[#stepped + 1] = { t = now, at = at, why = why, v = v }
    end
    for v = version + 1, DB.VERSION do
        ok, err = pcall(DB.STEPS[v], data, aside)
        if not ok then
            return nil, "step " .. v .. ": " .. tostring(err)
        end
        data.version = v
    end
    local fixed
    ok, fixed = pcall(repair, data, now, stepped)
    if not ok then
        return nil, "repair: " .. tostring(fixed)
    end
    setmetatable(data.options, OPTIONS)
    return data, { firstRun = false, fixed = fixed }
end

-- Settings from elsewhere (a character's own, a set kept, a text imported) made fit to be used, as the file's own are
-- when it opens: the steps from `version` (this version's by default, as what the file keeps is brought up to it), then
-- the repairs. The settings are left as they are. Returns a copy, and what was set aside ({ t, at, why, v }, `at` in
-- the settings); nil for what can't be settings.
function DB.Repaired(settings, version)
    if type(settings) ~= "table" then
        return nil
    end
    local file = { version = version or DB.VERSION }
    for _, field in ipairs(DB.SET_FIELDS) do
        file[field] = settings[field]
    end
    local opened = DB.Open(file)
    if not opened then
        return nil
    end
    local out = {}
    for _, field in ipairs(DB.SET_FIELDS) do
        out[field] = opened[field]
    end
    setmetatable(out.options, nil)
    return out, opened.setAside
end

-- As a character logs in: its own settings in the settings' place where it has some, the account's set aside until
-- the file is written (leave). What its own held that can't be used goes into the file's list, under its name; what
-- that list holds of its options that can be used now comes back. False when it plays on the account's.
function DB.Enter(db, key)
    local c = db.chars[key]
    if not (type(c) == "table" and c.own == true and type(c.settings) == "table") then
        return false
    end
    local where = "chars." .. key .. ".settings"
    local own, aside = DB.Repaired(c.settings)
    if type(db.setAside) ~= "table" then
        db.setAside = {}
    end
    if not own then
        aside = { { t = time(), at = where, why = "not settings", v = c.settings } }
        c.own, c.settings = false, nil
    else
        restore(db, where .. ".options.", own.options)
    end
    for _, e in ipairs(aside) do
        if own then
            e.at = where .. "." .. e.at
        end
        db.setAside[#db.setAside + 1] = e
    end
    cap(db)
    if not own then
        return false
    end
    db.account = {}
    for _, field in ipairs(DB.SET_FIELDS) do
        db.account[field] = db[field]
        db[field] = own[field]
    end
    setmetatable(db.options, OPTIONS)
    c.settings = nil
    db.live = key
    return true
end

-- What the file keeps under a character's key (Core/Init.lua's CharKey): its gold, its plate, its trigger words, its
-- own settings.
DB.BY_CHARACTER = { "gold", "plates", "chatWords", "chars" }

local function ownSettings(c)
    return type(c) == "table" and c.own == true and type(c.settings) == "table"
end

-- This character's under another key. The key holds the realm's name, and the game changed the one it gives (« CAMWOW
-- EU4 Realm 2 PvP », then none, in December 2026): what was a character's stayed under the old key, its gold counted
-- twice, its plate, its words and its own settings no longer found (the review of 2026-12-21). Since then its gold's
-- entry carries its GUID, which no realm's name changes: an entry under another key with this character's GUID is its
-- own, and what the file keeps under that key comes under today's, before its own settings are entered. Where today's
-- key has its own already, that stays, and what was the player's under the other (its words, settings of its own) is
-- set aside, never dropped (rule 3). An entry without a GUID is nobody's to take: the player forgets it (Core/Sets.lua).
-- Returns the keys taken in, the one seen last first.
function DB.Adopt(db, key, guid, now)
    local olds = {}
    if type(key) ~= "string" or type(guid) ~= "string" or guid == "" then
        return olds
    end
    for old, entry in pairs(db.gold) do
        if old ~= key and type(old) == "string" and type(entry) == "table" and entry.guid == guid then
            olds[#olds + 1] = old
        end
    end
    local function seen(old)
        local t = db.gold[old].t
        return finite(t) and t or 0
    end
    table.sort(olds, function(a, b)
        local ta, tb = seen(a), seen(b)
        if ta ~= tb then
            return ta > tb
        end
        return a < b
    end)
    for _, old in ipairs(olds) do
        for _, field in ipairs(DB.BY_CHARACTER) do
            local was, mine = db[field][old], db[field][key]
            db[field][old] = nil
            if was ~= nil then
                if mine == nil or field == "chars" and not ownSettings(mine) and ownSettings(was) then
                    db[field][key] = was
                elseif field == "chatWords" or field == "chars" and ownSettings(was) then
                    db.setAside[#db.setAside + 1] = { t = now or time(), at = field .. "." .. old,
                        why = "the character's, under another key", v = was }
                end
            end
        end
        -- what was set aside of its own settings follows it, to come back under today's key (rule 4)
        local from, to = "chars." .. old .. ".", "chars." .. key .. "."
        for _, e in ipairs(db.setAside) do
            if type(e) == "table" and type(e.at) == "string" and e.at:sub(1, #from) == from then
                e.at = to .. e.at:sub(#from + 1)
            end
        end
    end
    if #olds > 0 then
        cap(db)
    end
    return olds
end

-- Before the game writes the file: options back at their default go, and no number it can't write back stays.
function DB.BeforeSave(db)
    local o = db.options
    for key, v in pairs(o) do
        if DB.DEFAULTS[key] == v then
            o[key] = nil
        end
    end
    ns.DropNonFinite(db)
    leave(db)
end
