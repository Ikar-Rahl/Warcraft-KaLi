-- The folders KaLi HUD makes for the player: those its items stand in by default, each with its role
-- (Folders.ByRole), and the macros worth having there.
-- - « Emote » (Ikar 2026-11-16: "a folder, with emote (bulle icon) and vocal emote (lien de discussion)"; then "I
--   asked for a list of all the emotes, not just 2, they just need to be split into 2 categories, with different
--   icons"): every emote of the chat menu, the speech bubble on them, then every voice emote, the chat link on them,
--   each named and run by its slash command in the player's language, as the chat menu has them.
-- - The folders of what the bar shows (Ikar 2026-11-16, his list): weapon skills, professions, attributes, reagents,
--   statistics, guild, group and raid, session, and the others in « Infos »; each icon alone on its button, its list
--   of icons with their text running down, a separator a rule between its groups. Added at the inner end of the bar's
--   left side, where there's room (the map stands near the screen's right edge, its side of the bar short), so nothing
--   already on the bar moves.
-- These are locked folders (Ikar 2026-11-23: "Maybe we could avoid that nightmare by making them read only ? No edit,
-- no reset, user can delete them whole (and bring back) and if they drag and drop, it create a copy"; "let's call them
-- "locked" folder. In the future, extensions may create their own. The type shoudl be also "locked folder""). What
-- each holds is the code's, made again at each login (Seeds.Sync): a later build's contents reach a game saved before
-- with no step of their own, where each change had needed one (eleven of them by then, each a migration with its
-- tests). None is renamed, given another icon or settings, filled or emptied, nor reset; taken off the HUD whole from
-- its menu, it comes back from the bar's menu; what is dragged out of one lands as a copy (Seeds.Copy), the folder
-- keeping its own. How it opens alone is the player's (Ikar 2026-11-25: "users shoudl be able to set opening
-- behaviour, even on locked folders"): its spec's way till another is chosen (UI/Hub/Folders.lua's defaultOf), kept
-- through each login's making it again. A spec saying `locked` makes one; « Add-ons » and « Suite », made here too, are
-- none: they hold what lands in them, other addons' buttons among it, which can't be copied.
local _, ns = ...

local Seeds = {}
ns.Seeds = Seeds

local Hub, L = ns.Hub, ns.L

-- In a folder's contents: a separator.
Seeds.SEP = "|"
-- A separator with a title, starting a line of the list or not (UI/Hub/Separators.lua): `name` gives its title, in
-- the game's words where it has them, taken as the folder is made, as a folder's name is.
-- `when`: whether its section shows (the attributes' « Distance » with a ranged weapon alone, Ikar 2026-11-26): the
-- separator kept, left out of its folder's list while not (UI/Hub/Separators.lua's SetWhen, Folders.Layout).
function Seeds.Title(name, line, when)
    return { sep = true, name = name, line = line or nil, when = when }
end
-- Whether an entry of the contents is a separator, plain or with a title; the fields it's made with.
local function isSep(entry)
    return entry == Seeds.SEP or type(entry) == "table" and entry.sep == true
end
Seeds.IsSep = isSep
local function sepSpec(entry)
    if type(entry) ~= "table" then
        return nil
    end
    return { name = entry.name, line = entry.line }
end
-- What each folder made here holds, in its order, filled by the files that make the items (UI/Hub/Infos/*.lua): an
-- item's name, Seeds.SEP or a Seeds.Title, or a macro's fields { name, icon, text, seed }, its seed its key among its
-- folder's macros.
Seeds.Contents = {}

-- How many to a column, separators not counted (Ikar 2026-11-16: "let's add column even for text"; "max number should
-- handle them"): 9 the group's eight world markers with their clearing; 11 each kind of emote (22 each) in two. The
-- attributes' their own (STATS_PER_LINE, below), their columns started by their titles.
local PER_LINE, EMOTES_PER_LINE, REPUTATIONS_PER_LINE = 9, 11, 12

local SPEAK, CHAT = "common-icon-speak", "common-icon-chatlink"
-- The voice emote of the player's faction: the macros are the account's, its characters of both factions.
local FACTION_TOKENS = { FORTHEALLIANCE = true, FORTHEHORDE = true }

-- The folders, each added at the inner end of the bar's left side, in this order: role, name, icon (the library's);
-- each its icon alone on its button, its list of icons with their text running down, opening up and right from the
-- bar's left.
local FOLDERS = {
    { role = "weapons", name = function() return L.FOLDER_WEAPONS end, icon = "combat_swords-icon" },
    { role = "professions", name = function() return ns.G("TRADE_SKILLS", "Professions") end,
        icon = "UI-HUD-MicroMenu-Professions-Up" },
    { role = "stats", name = function() return ns.G("STAT_CATEGORY_ATTRIBUTES", "Attributes") end,
        icon = "Mobile-MechanicIcon-Powerful" },
    { role = "reagents", name = function() return L.FOLDER_REAGENTS end, icon = "bags-icon-reagents" },
    { role = "statistics", name = function() return ns.G("STATISTICS", "Statistics") end,
        icon = "UI-HUD-MicroMenu-Achievements-Up" },
    { role = "guild", name = function() return ns.G("GUILD", "Guild") end, icon = "UI-HUD-MicroMenu-GuildCommunities-Up" },
    { role = "group", name = function() return L.FOLDER_GROUP end, icon = "friends-icon-tab-raid" },
    { role = "session", name = function() return L.FOLDER_SESSION end, icon = "UI-HUD-MicroMenu-GameMenu-Up" },
    { role = "infos", name = function() return L.FOLDER_INFOS end, icon = "glueannouncementpopup-icon-info" },
    -- the reputations (Ikar 2026-11-17: "We can add a reputation folder"; UI/Hub/Infos/Reputation.lua)
    { role = "reputations", name = function() return ns.G("REPUTATION", "Reputation") end, icon = "delves-scenario-flag" },
}
-- Those whose items are a name and a value: the values aligned on the list's right; those that say nothing in grey
-- but a reagent's 0, red for a warning (Ikar 2026-11-20: "fais un tour sur tous nos menus et vois comment les
-- améliorer avec ce système"). The attributes' a column for each of the sheet's three parts, under its titles: what
-- the character is, how it attacks, how it stands (UI/Hub/Infos/Stats/), fourteen in the second.
local VALUES = { stats = "dim", statistics = "dim", reputations = "align", weapons = "align", professions = "align",
    reagents = "align" }
Seeds.STATS_PER_LINE = 16
for i, spec in ipairs(FOLDERS) do
    spec.index, spec.style, spec.flow, spec.iconOnly, spec.perLine = i, "text", "vertical", true, PER_LINE
    spec.locked = true
    spec.align, spec.dim = VALUES[spec.role] and true or nil, VALUES[spec.role] == "dim" or nil
    if spec.role == "stats" then
        -- open beside what is tried on its lines, a click elsewhere leaving it (Ikar 2026-11-25: "make it default for
        -- stats")
        spec.perLine, spec.open = Seeds.STATS_PER_LINE, "persist"
    end
end
-- a character knows some forty factions: the most to a column
FOLDERS[#FOLDERS].perLine = REPUTATIONS_PER_LINE
-- « Emote », second from the bar's right end; « Add-ons », where other addons' buttons land (UI/Hub/Folders.lua's
-- Setup), at that end, holding what lands in it (`keeps`), nothing of its own.
-- « Suite », where what doesn't fit on the bar goes (UI/Hub/InfoBar.lua's fit), at the bar's right end by the padlock:
-- its chevron alone on its button, its list of icons with their text running down, opening up and left; it holds what
-- the layout puts in it and what the player does (`keeps`), nothing of its own. Made, it is the folder that takes
-- what doesn't fit (`overflow`: the box of its menu ticked).
local SPECS = {
    emotes = { role = "emotes", name = function() return ns.G("EMOTE", "Emote") end, icon = SPEAK, style = "text",
        flow = "vertical", perLine = EMOTES_PER_LINE, side = "right", at = 2, locked = true },
    addons = { role = "addons", name = function() return L.FOLDER_ADDONS end, side = "right", at = 1, keeps = true },
    overflow = { role = "overflow", name = function() return L.FOLDER_OVERFLOW end, icon = "uitools-icon-chevron-right",
        style = "text", flow = "vertical", perLine = PER_LINE, iconOnly = true, side = "right", at = 1,
        keeps = true, overflow = true },
}
for _, spec in ipairs(FOLDERS) do
    SPECS[spec.role] = spec
end
-- The locked ones, in the order a first install makes them: « Emote », then the bar's left side's.
local LOCKED = { SPECS.emotes }
for _, spec in ipairs(FOLDERS) do
    LOCKED[#LOCKED + 1] = spec
end

-- A locked folder of another addon's (Ikar 2026-11-23: "In the future, extensions may create their own"; 2026-12-07:
-- "The test addon can add element to the info bar ? It own folder, toggle macros ?", then "I am fine it bein a locked
-- folder"): `spec` { role, name (a function), icon } as ours, its list's look and how it opens ours' unless it says;
-- `contents` its list, as Seeds.Contents' (a macro's fields, its seed its key, a toggle's too; `isOn`, a function that
-- says which of a toggle's buttons is on as the game has it, read at each login in place of what was saved: what the
-- game forgets when it closes). Given as that addon
-- loads, before the login, when the locked folders are made (Seeds.Run): at the inner end of the bar's left side, after
-- ours, and made at each login as ours are. A login without that addon leaves it as it was, the player's. Given again,
-- it replaces the first. KaLi HUD's tests' « Tests » (KaLiHUD_Tests/Folder.lua).
function Seeds.Register(spec, contents)
    local old = SPECS[spec.role]
    if old and not old.extension then
        error("Seeds.Register: " .. tostring(spec.role) .. " is one of KaLi HUD's own")
    end
    spec.style, spec.flow, spec.perLine = spec.style or "text", spec.flow or "vertical", spec.perLine or PER_LINE
    if spec.iconOnly == nil then
        spec.iconOnly = true
    end
    spec.locked, spec.extension = true, true
    local at = #LOCKED + 1
    for i, other in ipairs(LOCKED) do
        if other == old then
            at = i
        end
    end
    spec.index = 100 + at
    LOCKED[at] = spec
    SPECS[spec.role] = spec
    Seeds.Contents[spec.role] = contents
end

-- Each emote's slash command by its token, as the chat menu names them (Blizzard_ChatFrameBase's EMOTEn_TOKEN and
-- EMOTEn_CMD1, n up to MAXEMOTEINDEX, not all of them there).
local function emoteCommands()
    local commands = {}
    local last = type(MAXEMOTEINDEX) == "number" and MAXEMOTEINDEX or 700
    for i = 1, last do
        local token, command = _G["EMOTE" .. i .. "_TOKEN"], _G["EMOTE" .. i .. "_CMD1"]
        if type(token) == "string" and type(command) == "string" and command ~= "" then
            commands[token] = commands[token] or command
        end
    end
    return commands
end

-- The chat menu's list `tokens` as macros wearing `icon`, put in `into`, each's seed its kind and token.
local function emotes(tokens, commands, icon, kind, into)
    for _, token in ipairs(type(tokens) == "table" and tokens or {}) do
        local command = commands[token]
        if command and not FACTION_TOKENS[token] then
            into[#into + 1] = { name = command, icon = icon, text = command, seed = "emotes:" .. kind .. "-" .. token }
        end
    end
end

-- What folder `role` holds as made, in order: an item's name, Seeds.SEP, or a macro's fields { name, icon, text,
-- seed }, its seed "<role>:<key>". A new list.
function Seeds.ContentsOf(role)
    local list = {}
    if role == "emotes" then
        -- each kind under its title, the game's words; the voices from a column of their own (Ikar 2026-11-20:
        -- "fais un tour sur tous nos menus et vois comment les améliorer avec ce système")
        local commands = emoteCommands()
        list[#list + 1] = { sep = true, name = ns.G("EMOTE", "Emote") }
        emotes(_G.EmoteList, commands, SPEAK, "emote", list)
        list[#list + 1] = { sep = true, name = ns.G("VOICEMACRO_LABEL", "Voice Emote"), line = true }
        emotes(_G.TextEmoteSpeechList, commands, CHAT, "voice", list)
        return list
    end
    for _, entry in ipairs(Seeds.Contents[role] or {}) do
        if type(entry) == "table" and entry.sep then
            local name = entry.name
            if type(name) == "function" then
                name = name()
            end
            list[#list + 1] = { sep = true, name = type(name) == "string" and name ~= "" and name or nil,
                line = entry.line, when = entry.when }
        elseif type(entry) == "table" then
            local m = { name = entry.name, icon = entry.icon, text = entry.text, right = entry.right,
                leftDesc = entry.leftDesc, rightDesc = entry.rightDesc,
                seed = role .. ":" .. tostring(entry.seed or entry.text) }
            -- a toggle's (UI/Hub/Macros.lua)
            for _, key in ipairs(ns.Macros.TOGGLE_KEYS) do
                m[key] = entry[key]
            end
            m.isOn = type(entry.isOn) == "function" and entry.isOn or nil
            list[#list + 1] = m
        else
            list[#list + 1] = entry
        end
    end
    return list
end

-- The settings a spec gives a folder; how it opens not among them, the player's (its spec's way the folder's
-- default: UI/Hub/Folders.lua's defaultOf).
local SETTINGS = { "icon", "style", "flow", "perLine", "iconOnly", "nameOnly", "align", "dim" }

-- Folder f as `spec` makes it: its name, icon and settings, what the spec doesn't say the folders' default.
local function settle(f, spec)
    for _, key in ipairs(SETTINGS) do
        f[key] = nil
    end
    f.name = spec.name()
    f.icon, f.style, f.flow, f.perLine, f.iconOnly = spec.icon, spec.style, spec.flow, spec.perLine, spec.iconOnly
    f.align, f.dim = spec.align, spec.dim
end

-- The bar's left side, its elements' names in their order, as the seeding last read or wrote it (Seeds.Sync's,
-- `leftSide`): each still where it wrote it (its saved side the left); else read again (Hub.Side, the hub's list
-- built anew). A first login places each folder it makes there, the list built again before each, ten times (Ikar
-- 2026-11-27, "Seems suspicious no ?").
local leftSide, NONE = nil, {}
local function leftOf(id)
    for _, name in ipairs(leftSide or NONE) do
        local s = Hub.Saved(name)
        if not s or s.side ~= "left" then
            leftSide = nil
            break
        end
    end
    if not leftSide then
        leftSide = {}
        for _, e in ipairs(Hub.Side("left", id)) do
            leftSide[#leftSide + 1] = e.name
        end
    end
    return leftSide
end
-- Where folder id made as `spec` stands: at its place on the bar's right, or at the inner end of its left side,
-- before those made after it there (Hub.Insert's, the left side renumbered: the seeding's own list of it, leftOf).
local function place(id, spec)
    if spec.side then
        Hub.Insert(id, spec.side, spec.at)
        return
    end
    local left, at = leftOf(id), nil
    for i, name in ipairs(left) do
        local f = ns.Folders.Get(name)
        local other = f and f.role and SPECS[f.role]
        if other and other.index and other.index > spec.index then
            at = i
            break
        end
    end
    table.insert(left, at or #left + 1, id)
    for i, name in ipairs(left) do
        Hub.Write(name, { side = "left", order = i * 10 })
    end
    Hub.Changed()
end

local function makeFolder(spec)
    local id = ns.Folders.Create(spec.name(), false, spec.role)
    settle(ns.Folders.Get(id), spec)
    place(id, spec)
    return id
end

-- At login (Hub.Start), after « Add-ons » (UI/Hub/Folders.lua's Setup): the locked folders as the code has them
-- (Seeds.Sync), at each login, with no mark, which would keep a later build's out. A reload in a fight waits for its
-- end.
function Seeds.Run()
    if InCombatLockdown() then
        local function later()
            ns.Off("PLAYER_REGEN_ENABLED", later)
            ns.SafeCall(Seeds.Run)
        end
        ns.On("PLAYER_REGEN_ENABLED", later)
        return
    end
    Seeds.Sync()
end

-- The folder for what doesn't fit on the bar (Ikar 2026-11-17: "Maybe a special folder ?"), made the first time
-- something doesn't, by the layout that finds it so (never in a fight, when nothing is laid out); once
-- (`db.seeds.overflow`): deleted, it isn't made again, and what doesn't fit waits for room. At the bar's right end, by
-- the padlock, before every other item there, so none of them moves in the saved order. Its id, nil when not made.
-- Made whole or not at all (History.Attempt); one that failed isn't tried again before the next login: the layout
-- asks at each of its passes.
local function makeOverflow()
    local spec = SPECS.overflow
    local id = ns.Folders.Create(spec.name(), false, spec.role)
    local f = ns.Folders.Get(id)
    settle(f, spec)
    -- the one folder that takes what doesn't fit from now on: another told to (the player's own, hidden or off the bar
    -- as the bar first overflows) gives it up. Both stayed flagged, and the first made, never shown, kept being asked
    -- (the review of 2026-12-21)
    if spec.overflow then
        ns.Folders.SetOverflow(id, true)
    end
    Hub.PlaceAt(id, "right", 0)
    Hub.Changed()
    return id
end

local overflowFailed = false
function Seeds.Overflow()
    local seeds = ns.db.seeds
    if seeds.overflow or overflowFailed or InCombatLockdown() then
        return nil
    end
    local ok, id = ns.History.Attempt(makeOverflow)
    if not ok then
        overflowFailed = true
        return nil
    end
    seeds.overflow = true
    return id
end

-- ---------- The locked folders ----------

-- A folder's spec, its role's; nil for one of the player's.
function Seeds.FolderSpec(id)
    local f = ns.Folders.Get(id)
    return f and f.role and SPECS[f.role] or nil
end

-- Whether folder `id` is a locked one: made for a role whose spec says so.
function Seeds.IsLockedFolder(id)
    local spec = Seeds.FolderSpec(id)
    return spec ~= nil and spec.locked == true
end

-- Whether `name` stands in a locked folder (by its own place, or by its home): it moves nowhere, nothing of it
-- changes, and a drag takes a copy of it out.
function Seeds.InLockedFolder(name)
    local e = Hub.Entry(name)
    return e ~= nil and e.side == "folder" and Seeds.IsLockedFolder(e.folder)
end

-- Whether one of ours is made for a locked folder (its obj.home): never listed on its own in the bar's menu, its
-- folder's box standing for it there.
function Seeds.HomeLocked(obj)
    local spec = type(obj) == "table" and obj.home and SPECS[obj.home]
    return spec ~= nil and spec.locked == true
end

-- Whether `name` is one of what KaLi HUD brings: ours, a folder made here, a macro made for a locked folder.
function Seeds.IsBundled(name)
    local m = ns.Macros.Get(name)
    return Hub.IsOurs(name) or Seeds.FolderSpec(name) ~= nil or (m ~= nil and m.seed ~= nil)
end

-- A macro's fields as saved against those it's made with.
local MACRO_FIELDS = { "name", "icon", "text", "macro", "note", "right", "tip", "leftDesc", "rightDesc", "iconOnly",
    "nameOnly", "seed" }
for _, key in ipairs(ns.Macros.TOGGLE_KEYS) do
    MACRO_FIELDS[#MACRO_FIELDS + 1] = key
end
local function differs(m, spec)
    for _, key in ipairs(MACRO_FIELDS) do
        if m[key] ~= spec[key] then
            return true
        end
    end
    return false
end

-- Folder id, locked, as the code makes it for `role`: its name, icon and settings; its contents in their order, each
-- macro made for it as made (one missing made anew), its separators titled as made; then those of ours made for it
-- that its list doesn't name, by their home. What the code no longer puts in it goes: its separators and KaLi HUD's
-- macros deleted, anything else where it goes with no place saved. One just made (`made`) holds none of its macros nor
-- its separators yet, nor anything ours that its home doesn't put in it: its members not asked of the hub, which built
-- its whole list again for each folder made (seventeen times at a first login; Ikar 2026-11-27, "Seems suspicious
-- no ?"); ours by their home asked without it (Hub.Homed).
local function sync(id, role, made)
    settle(ns.Folders.Get(id), SPECS[role])
    local members, bySeed, seps = made and NONE or Hub.InFolder(id), {}, {}
    for _, e in ipairs(members) do
        local m = e.isMacro and ns.Macros.Get(e.name)
        if m and m.seed then
            bySeed[m.seed] = bySeed[m.seed] or e.name
        elseif e.isSeparator then
            seps[#seps + 1] = e.name
        end
    end
    local order, keep, s = {}, {}, 0
    local function add(name)
        if name and not keep[name] then
            keep[name] = true
            order[#order + 1] = name
        end
    end
    for _, entry in ipairs(Seeds.ContentsOf(role)) do
        if isSep(entry) then
            s = s + 1
            local name = seps[s]
            if name then
                ns.Separators.Dress(name, sepSpec(entry))
            else
                name = ns.Separators.Make(sepSpec(entry))
            end
            ns.Separators.SetWhen(name, type(entry) == "table" and entry.when or nil)
            add(name)
        elseif type(entry) == "table" then
            local name = bySeed[entry.seed]
            if not name then
                name = ns.Macros.Create(entry)
            elseif differs(ns.Macros.Get(name), entry) then
                ns.Macros.Restore(name, entry)
            end
            -- which is on as the game has it, a saved one no longer so (the « Tests » folder's restrictions, which the
            -- game forgets when it closes: its icon lit, they were off; the review of 2026-12-07); one that errs, as saved
            local m = entry.isOn and ns.Macros.Get(name)
            if m then
                local ok, on = pcall(entry.isOn)
                if ok then
                    on = (on == "left" or on == "right") and m[on .. "Toggle"] and on or nil
                    if m.on ~= on then
                        m.on = on
                        ns.Macros.Refresh(name)
                    end
                end
            end
            add(name)
        else
            add(entry)
        end
    end
    -- by their home: after the list where it has one, else in their own order, no place saved (a skill learnt later
    -- takes its place among them)
    local listed = #order > 0
    for _, name in ipairs(Hub.Homed(role)) do
        if not keep[name] then
            if listed then
                add(name)
            else
                keep[name] = true
                Hub.Unplace(name)
            end
        end
    end
    for _, e in ipairs(members) do
        if not keep[e.name] then
            if e.isSeparator then
                ns.Separators.Drop(e.name)
            elseif e.isMacro and ns.Macros.Get(e.name).seed then
                ns.Macros.Delete(e.name)
            else
                Hub.Unplace(e.name)
            end
        end
    end
    -- ours that this character doesn't have now, which the hub doesn't list among the members: an attribute's retired
    -- line came back beside the one in its place once a cloak gave what it shows (Ikar 2026-12-28)
    for name, s in Hub.EachSaved() do
        if s.side == "folder" and s.folder == id and not keep[name] and Hub.IsOurs(name) then
            Hub.Unplace(name)
        end
    end
    for i, name in ipairs(order) do
        Hub.PlaceAt(name, "folder", i * 10, id)
    end
    ns.Folders.Refresh(id)
end

-- One locked folder as the code makes it: made at its place if it isn't there (a first install's, or one a later
-- build adds), then, shown or taken off the HUD, holding what the code says.
local function lockOne(spec)
    local id = ns.Folders.ByRole(spec.role)
    sync(id or makeFolder(spec), spec.role, not id)
end

-- Every locked folder as the code makes it, each whole or not at all on its own (History.Attempt): one that raises an
-- error leaves nothing of itself and is tried again at the next login, those after it made all the same (all made in
-- one go, one failing had left none that session: the review of 2026-11-18, R5). « Add-ons » and « Suite » named in
-- the game's language too (renamed, a folder has no role: the player's name stays). At each login (Seeds.Run), and
-- after a set is applied (Core/Sets.lua). Not during a fight, when the bar holds still.
function Seeds.Sync()
    if InCombatLockdown() then
        return false
    end
    -- (the left side read again once at least, at each: leftOf)
    leftSide = nil
    local changed = false
    for _, spec in ipairs(LOCKED) do
        local _, _, did = ns.History.Attempt(lockOne, spec)
        changed = changed or did
    end
    for _, id in ipairs(ns.Folders.List()) do
        local spec = Seeds.FolderSpec(id)
        if spec and not spec.locked then
            local f, name = ns.Folders.Get(id), spec.name()
            changed = changed or f.name ~= name
            f.name = name
            ns.Folders.Refresh(id)
        end
    end
    -- (the hub drawn again where something changed alone: at most logins nothing does, and its list was built once
    -- more for nothing, at each; Ikar 2026-11-27)
    if changed then
        Hub.Changed()
    end
    return true
end

-- What a drag out of a locked folder puts down: a copy of `name`, its id, the folder keeping its own (an item's copy
-- shows the item, UI/Hub/Hub.lua's; a macro's and a separator's are the player's own); nil for what stands in none.
-- Not drawn.
function Seeds.Copy(name)
    if not Seeds.InLockedFolder(name) then
        return nil
    end
    local m = ns.Macros.Get(name)
    if m then
        local spec = { name = m.name, icon = m.icon, text = m.text, macro = m.macro, note = m.note,
            right = m.right, tip = m.tip, leftDesc = m.leftDesc, rightDesc = m.rightDesc }
        -- a toggle's too, off (UI/Hub/Macros.lua)
        for _, key in ipairs(ns.Macros.TOGGLE_KEYS) do
            spec[key] = m[key]
        end
        return ns.Macros.Create(spec)
    elseif ns.Separators.IsId(name) then
        return ns.Separators.Make({ name = ns.Separators.Name(name), line = ns.Separators.StartsLine(name) })
    end
    return Hub.NewCopy(name)
end

-- One of ours back as it comes: its own options (its obj.options) at their defaults, where it goes by default. Not
-- one in a locked folder, which has nothing to reset; false during a fight.
function Seeds.ResetItem(name)
    local obj = Hub.IsOurs(name) and Hub.Object(name)
    if type(obj) ~= "table" or InCombatLockdown() or Seeds.InLockedFolder(name) then
        return false
    end
    for _, key in ipairs(type(obj.options) == "table" and obj.options or {}) do
        ns.db.options[key] = nil
    end
    -- (its name and its icon of the player's too, how it shows: the reset is asked first)
    Hub.Forget(name)
    Hub.Changed()
    return true
end

-- « Add-ons » or « Suite » deleted (Ikar 2026-11-20: "and I still don't see how to bring back my emote folder"): its
-- role, for the bar's menu to list under « Dossiers », unticked. A locked folder is never deleted, only taken off the
-- HUD: its box there is ticked or not.
function Seeds.Missing()
    local list = {}
    for _, role in ipairs({ "addons", "overflow" }) do
        -- (« Suite » only once made: it waits for the first time something doesn't fit, Seeds.Overflow)
        if not ns.Folders.ByRole(role) and (role ~= "overflow" or ns.db.seeds.overflow) then
            list[#list + 1] = { role = role, name = SPECS[role].name() }
        end
    end
    return list
end

-- One of them made again as made: its place, its settings; « Add-ons » where new addons land again while no other
-- folder was told to take them, « Suite » the folder that takes what doesn't fit. Its id, nil during a fight or while
-- it's there.
function Seeds.Restore(role)
    local spec = SPECS[role]
    if not spec or spec.locked or ns.Folders.ByRole(role) or InCombatLockdown() then
        return nil
    end
    local id = ns.Folders.Create(spec.name(), role == "addons" and not ns.Folders.Default(), role)
    settle(ns.Folders.Get(id), spec)
    place(id, spec)
    if spec.overflow then
        ns.Folders.SetOverflow(id, true)
    end
    ns.Folders.Refresh(id)
    Hub.Changed()
    return id
end
