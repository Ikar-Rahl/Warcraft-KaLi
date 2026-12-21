-- The game's frames: those the plate may take, read in UIParent's units (only read: Edit Mode, the game or the player
-- moves them, and the plate follows); and those the HUD does change (the minimap's widgets and dressing), kept as they
-- were to be given back.
local _, ns = ...

local Frames = {}
ns.Frames = Frames

-- What the plate takes, by global name, with its kind and margin group: the bars, the chat and the damage meter,
-- and the minimap, which gets the dome. One this client hasn't is skipped. MainActionBar is the main bar's name since
-- 11.0, MainMenuBar's before; its page switch stays outside the measured rect so stacked bars remain aligned.
-- Blizzard's own; a bar addon's are found by their buttons (Frames.FindBars).
Frames.ACCEPTED = {
    { "MainActionBar", "bar", "bars" }, { "MainMenuBar", "bar", "bars" },
    { "MultiBarBottomLeft", "bar", "bars" }, { "MultiBarBottomRight", "bar", "bars" },
    { "MultiBarRight", "bar", "bars" }, { "MultiBarLeft", "bar", "bars" },
    { "MultiBar5", "bar", "bars" }, { "MultiBar6", "bar", "bars" }, { "MultiBar7", "bar", "bars" },
    { "StanceBar", "bar", "bars" }, { "PetActionBar", "bar", "bars" }, { "MultiCastActionBarFrame", "bar", "bars" },
    { "MicroMenuContainer", "bar", "bags" }, { "BagsBar", "bar", "bags" },
    { "ChatFrame1", "window", "chat" }, { "DamageMeter", "window", "meter" },
    { "MinimapCluster", "minimap", "dome" },
}
-- Each accepted name's kind.
Frames.KIND_OF = {}
for _, entry in ipairs(Frames.ACCEPTED) do
    Frames.KIND_OF[entry[1]] = entry[2]
end

-- A frame Edit Mode moves: registered as one of its systems.
function Frames.IsSystem(f)
    return type(f) == "table" and f.system ~= nil and type(f.OnSystemPositionChange) == "function"
end

function Frames.Get(name)
    local f = type(name) == "string" and _G[name]
    if Frames.IsSystem(f) then
        return f
    end
    return nil
end

-- How many UIParent units one unit of the frame is.
local function scaleOf(f)
    return f:GetEffectiveScale() / UIParent:GetEffectiveScale()
end

-- A region's rectangle in UIParent's units: left, bottom, width, height; nil while it has none (hidden).
function Frames.Rect(f)
    if type(f) ~= "table" or not f.GetRect then
        return nil
    end
    local left, bottom, width, height = f:GetRect()
    if not left then
        return nil
    end
    local k = scaleOf(f)
    return left * k, bottom * k, width * k, height * k
end

-- How far a part may be from its frame and still belong to it: FlareUI parks Blizzard's tab dock at -10000.
local NEAR = 64

local function nearSpan(x, y, w, h, px, py, pw, ph)
    return px < x + w + NEAR and px + pw > x - NEAR and py < y + h + NEAR and py + ph > y - NEAR
end

local function unionPart(x0, y0, x1, y1, bx, by, bw, bh, part)
    if type(part) == "table" and part.IsShown and part:IsShown() then
        local px, py, pw, ph = Frames.Rect(part)
        if px and nearSpan(bx, by, bw, bh, px, py, pw, ph) then
            return math.min(x0, px), math.min(y0, py), math.max(x1, px + pw), math.max(y1, py + ph)
        end
    end
    return x0, y0, x1, y1
end

-- A part that shows, joined to the span x0, y0, x1, y1 wherever it stands.
local function unionShown(x0, y0, x1, y1, part)
    if type(part) == "table" and part.IsShown and part:IsShown() then
        local px, py, pw, ph = Frames.Rect(part)
        if px then
            return math.min(x0, px), math.min(y0, py), math.max(x1, px + pw), math.max(y1, py + ph)
        end
    end
    return x0, y0, x1, y1
end

-- What the bag bar displays (Ikar 2026-12-03, issue #6: the plate follows what is displayed in Edit Mode): the backpack,
-- the arrow that folds the bags (ours, FlareUI's or Blizzard's), every bag and the keyring that show, and the bar's
-- silver frame where it shows (« Clean bar art » off), which runs along every slot. Not BagsBar's own rect, which
-- always holds every slot, hidden ones too.
local function bagsSpan(f)
    local backpack = _G.MainMenuBarBackpackButton
    if not (type(backpack) == "table" and backpack.IsShown and backpack:IsShown()) then
        return Frames.Rect(f)
    end
    local bx, by, bw, bh = Frames.Rect(backpack)
    if not bx then
        return Frames.Rect(f)
    end
    local x0, y0, x1, y1 = bx, by, bx + bw, by + bh
    -- the backpack and the arrow that folds the bags (ours, FlareUI's or Blizzard's)
    x0, y0, x1, y1 = unionPart(x0, y0, x1, y1, bx, by, bw, bh, _G.KaLiHUD_BagBarToggle)
    x0, y0, x1, y1 = unionPart(x0, y0, x1, y1, bx, by, bw, bh, _G.FlareUI_BagBarToggle)
    x0, y0, x1, y1 = unionPart(x0, y0, x1, y1, bx, by, bw, bh, _G.BagBarExpandToggle)
    local m = _G.MainMenuBarBagManager
    if type(m) == "table" and type(m.EnumerateBagButtons) == "function" then
        for _, button in m:EnumerateBagButtons() do
            x0, y0, x1, y1 = unionShown(x0, y0, x1, y1, button)
        end
    end
    local art = f.BorderArt
    if type(art) == "table" and art.GetAlpha and art:GetAlpha() > 0 then
        x0, y0, x1, y1 = unionShown(x0, y0, x1, y1, art)
    end
    return x0, y0, x1 - x0, y1 - y0
end

-- Allocation-free span (x, y, w, h) in UIParent's units, for live drag checks and box queries.
-- The chat as it shows: ChatFrame1, or the window docked with it whose tab is picked (the dock hides the others).
local function shownChat(f)
    local dock = _G.GENERAL_CHAT_DOCK
    local picked = not f:IsShown() and type(dock) == "table" and dock.primary == f and dock.selected
    return type(picked) == "table" and picked or f
end

local SPAN = {
    ChatFrame1 = function(f)
        f = shownChat(f)
        local bx, by, bw, bh = Frames.Rect(f)
        if not bx then
            return nil
        end
        local x0, y0, x1, y1 = bx, by, bx + bw, by + bh
        x0, y0, x1, y1 = unionPart(x0, y0, x1, y1, bx, by, bw, bh, f.FlareUI_Skin)
        x0, y0, x1, y1 = unionPart(x0, y0, x1, y1, bx, by, bw, bh, f.buttonFrame)
        x0, y0, x1, y1 = unionPart(x0, y0, x1, y1, bx, by, bw, bh, _G.GeneralDockManager)
        return x0, y0, x1 - x0, y1 - y0
    end,
    DamageMeter = function(f)
        local bx, by, bw, bh = Frames.Rect(f)
        if not bx then
            return nil
        end
        local window = _G.DamageMeterSessionWindow1
        local x0, y0, x1, y1 = unionPart(bx, by, bx + bw, by + bh, bx, by, bw, bh, window and window.FlareUI_DMSkin)
        return x0, y0, x1 - x0, y1 - y0
    end,
    BagsBar = bagsSpan,
    MinimapCluster = function()
        return Frames.Rect(_G.Minimap)
    end,
}

-- ---------- The bars as their buttons show them ----------
-- Whichever addon made a bar, it is found by its buttons, never by the addon's names (Ikar 2026-12-08: "can't we have
-- a generic solution ? Like detection that this is a bar ?"; "no more specific code to bartender or others ?"). Every
-- frame the game has is walked (Frames.FindBars: some 15 ms for Ikar's 30,000 frames, so only as the plate is frozen
-- and as Edit Mode opens), and a bar's buttons kept:
--   an action button, by the type the game reads on its click: "action" (Blizzard's, and those made on Blizzard's
--     template: DaylightUI's), LibActionButton's "empty" and "pet" too (FlareUI's, Bartender4's). What else a click
--     casts is no bar's: FlareUI's buff reminders cast as "spell", "item" or "macro", and come and go;
--   a pet, stance or micro menu button, which has no type, its click its template's own code: Blizzard's templates
--     copy their methods into each button they make, one named for the template alone, read raw (Blizzard's own
--     buttons, moved into FlareUI's or DaylightUI's bars, and Bartender4's own, made from the same templates);
--   a bag button: the game's own list of them (MainMenuBarBagManager), and the backpack.
-- Grouped by their parent, each group is a bar; Blizzard's own bars hold each button in a container of its own, seen
-- through (the measure of 2026-12-08 on Ikar's game: 96 groups of one). A group at or under one of Blizzard's frames
-- the plate takes is that frame, read as Blizzard's (Frames.Span); one of those that holds none of its buttons that
-- show any more isn't taken (Frames.Holds: DaylightUI leaves Blizzard's pet bar in place at alpha 0, its buttons moved
-- into its own). Any other group is taken by the outline of its buttons that show (Frames.Extra...), under its frame's
-- name (nameOf), else its first button's. In Edit Mode, a bar that shows with its buttons hidden (a pet bar with no pet
-- out) is taken by where they stand (placed). Left out, what comes and goes (Ikar: "no vehicle bar, it is not
-- persistent"): the vehicle bar, the pet battle's (Blizzard moves the micro menu into each,
-- MicroMenuMixin:OverrideMicroMenuPosition), the extra action button. Moved in a bar addon's own unlock mode, a bar is
-- taken where it stands at the next freeze: the plate is live in Edit Mode alone (Ikar: "redraw only in edit mode, this
-- is a fine limitation").
local KINDS = { action = true, empty = true, pet = true }
local PET, STANCE, MICRO = "PetActionButtonMixin_OnLoad", "StanceButtonMixin_OnLoad", "MainMenuBarMicroButton_OnLoad"
-- Blizzard's bars that stand in for all while they show: the vehicle's, the pet battle's.
local STAND_IN = { "OverrideActionBar", "PetBattleFrame" }
-- What comes and goes, a button under it no bar's: those, and the extra action button.
local SKIP = { "ExtraActionBarFrame", unpack(STAND_IN) }
-- How far above a button its bar, and Blizzard's frame holding it, are looked for; above the map, Blizzard's cluster
-- (Frames.MapAway).
local DEPTH = 10
-- Frame's own method, which any frame answers, asked of each frame in one guarded call (a forbidden frame errs,
-- caught): a third of the walk's cost saved against looking it up on each and asking first whether it's forbidden.
local getAttribute = UIParent.GetAttribute
-- What the last walk found: each bar's button (its margin group), Blizzard's frames' groups by name, the other
-- groups in order and their names.
local found = { walked = false, buttons = {}, owned = {}, extras = {}, keys = {} }
-- The name of a bar neither whose frame nor whose first button has one: its place in the walk, which says nothing of
-- which bar it is from one session to the next.
local PLACED = "^bar %d+$"

-- A frame's name: its own, else the path the game gives it under its parent's (FlareUI_StanceBar.grid); nil when
-- that path holds a frame's address (FlareUI_BuffReminders.221ee221f10, for one with no key there), which changes
-- each session: a name kept in the freeze must be the same at the next login.
local function nameOf(f)
    local name = ns.Call(f.GetName, f)
    if type(name) == "string" then
        return name
    end
    name = ns.Call(f.GetDebugName, f)
    if type(name) ~= "string" then
        return nil
    end
    for part in name:gmatch("[^.]+") do
        if #part >= 8 and not part:find("%X") then
            return nil
        end
    end
    return name
end

-- Blizzard's frames the plate takes that hold buttons (the bars, the micro menu, the bag bar): frame -> name, the
-- first it's listed under (the one the plate reads it by: Plate.lua's readSpan reads a frame once).
local function blizzardFrames()
    local by = {}
    for _, entry in ipairs(Frames.ACCEPTED) do
        if entry[2] == "bar" then
            local f = Frames.Get(entry[1])
            if f and not by[f] then
                by[f] = entry[1]
            end
        end
    end
    return by
end

-- Every bar's button the game has, and each one's margin group: "bars", "bags" for the micro menu's and the bags'. A
-- template's mark is read whatever the click's type: a stance button an addon casts through as a "spell" is one still.
local function walk()
    local buttons, groupOf = {}, {}
    local f = EnumerateFrames()
    while f do
        local ok, kind = pcall(getAttribute, f, "type")
        if ok then
            -- (an attribute the game would hide isn't compared, with nil either: plain first)
            kind = ns.Plain(kind)
            if kind ~= nil and KINDS[kind] or rawget(f, PET) ~= nil or rawget(f, STANCE) ~= nil then
                buttons[#buttons + 1], groupOf[f] = f, "bars"
            elseif rawget(f, MICRO) ~= nil then
                buttons[#buttons + 1], groupOf[f] = f, "bags"
            end
        end
        f = EnumerateFrames(f)
    end
    local bags = { _G.MainMenuBarBackpackButton }
    local m = _G.MainMenuBarBagManager
    if type(m) == "table" and type(m.EnumerateBagButtons) == "function" then
        pcall(function()
            for _, b in m:EnumerateBagButtons() do
                bags[#bags + 1] = b
            end
        end)
    end
    for _, b in ipairs(bags) do
        if type(b) == "table" and b.GetParent and not groupOf[b] then
            buttons[#buttons + 1], groupOf[b] = b, "bags"
        end
    end
    return buttons, groupOf
end

-- Each button's bar: its parent; but where the parent holds it alone (a container of Blizzard's), the first frame
-- above that holds more, as long as each button that one holds comes through a container of its own; else the parent
-- still (a bar of one button, beside others); one standing on UIParent itself is a bar alone. A button under what
-- comes and goes is left out.
local function barsOf(buttons)
    local skip = {}
    for _, name in ipairs(SKIP) do
        local f = _G[name]
        if type(f) == "table" then
            skip[f] = true
        end
    end
    local holds, chains, kept = {}, {}, {}
    for _, b in ipairs(buttons) do
        local chain, p, left = {}, ns.Call(b.GetParent, b), false
        while p and #chain < DEPTH do
            if skip[p] then
                left = true
                break
            end
            chain[#chain + 1] = p
            p = ns.Call(p.GetParent, p)
        end
        if not left and chain[1] then
            kept[#kept + 1] = b
            chains[b] = chain
            for _, a in ipairs(chain) do
                holds[a] = (holds[a] or 0) + 1
            end
        end
    end
    local up, through = {}, {}
    for _, b in ipairs(kept) do
        local chain = chains[b]
        if holds[chain[1]] == 1 then
            for k = 2, #chain do
                if holds[chain[k]] > 1 then
                    up[b] = chain[k]
                    through[chain[k]] = (through[chain[k]] or 0) + 1
                    break
                end
            end
        end
    end
    local bar = {}
    for _, b in ipairs(kept) do
        local a = up[b]
        bar[b] = (a and through[a] == holds[a]) and a or chains[b][1]
        if bar[b] == UIParent then
            bar[b] = b
        end
    end
    return kept, bar
end

-- Walks the game's frames for the bars' buttons (above). Asked again as the plate is frozen, and as Edit Mode opens:
-- what a bar addon made or moved since is found then.
function Frames.FindBars()
    local buttons, groupOf = walk()
    local kept, bar = barsOf(buttons)
    local blizzard = blizzardFrames()
    local byHolder, owned, extras = {}, {}, {}
    for _, b in ipairs(kept) do
        local holder = bar[b]
        local g = byHolder[holder]
        if not g then
            g = { holder = holder, group = groupOf[b] }
            byHolder[holder] = g
            local owner, p = nil, holder
            for _ = 1, DEPTH do
                owner = p and blizzard[p]
                if owner or not p then
                    break
                end
                p = ns.Call(p.GetParent, p)
            end
            if owner then
                owned[owner] = owned[owner] or {}
                table.insert(owned[owner], g)
            else
                extras[#extras + 1] = g
            end
        end
        g[#g + 1] = b
    end
    -- each other bar under its parent's name, else its first button's, else its place
    local keys = {}
    for i, g in ipairs(extras) do
        local first = nameOf(g[1])
        g.key = nameOf(g.holder) or (first and first .. "'s bar") or ("bar " .. i)
        keys[g.key] = true
    end
    found = { walked = true, buttons = groupOf, owned = owned, extras = extras, keys = keys }
end

local function walked()
    if not found.walked then
        Frames.FindBars()
    end
    return found
end

-- Whether the last walk found a bar under `key` (Frames.Extra's); one named by its place alone (PLACED) always.
function Frames.Found(key)
    return walked().keys[key] == true or type(key) == "string" and key:find(PLACED) ~= nil
end

-- ---------- The map: Blizzard's, or another addon's ----------
-- The shape the HUD gives the map while it dresses it (UI/Minimap.lua). GetMinimapShape is no function of the game's:
-- an addon that shapes the map defines it, for the libraries that place buttons round the map to read.
function Frames.RoundShape()
    return "ROUND"
end

-- Whether another addon has the map, whichever (Ikar 2026-12-09, after the bars found by their buttons: "could we have
-- a similar treatments for them ?"): one that gives it a shape of its own (what its GetMinimapShape answers: FlareUI's
-- square map), or one that took it out of Blizzard's cluster (SexyMap, a farming HUD while it's on). One that answers
-- round, or nothing, has left it as it is: FlareUI 7.3.10 defines GetMinimapShape even with its own map off (Ikar
-- 2026-12-15: "we have just lost the map from kali hud"). The plate leaves the map to it then, and the HUD doesn't
-- dress it. Nothing allocated: asked every frame in Edit Mode.
function Frames.MapAway()
    local shape, map = ns.Call(_G.GetMinimapShape), _G.Minimap
    if shape ~= nil and shape ~= "ROUND" then
        return true
    end
    if type(map) ~= "table" then
        return false
    end
    local cluster, p = _G.MinimapCluster, ns.Call(map.GetParent, map)
    for _ = 1, DEPTH do
        if p == cluster then
            return false
        elseif not p then
            break
        end
        p = ns.Call(p.GetParent, p)
    end
    return true
end

-- A bar's button on a bar that shows, itself hidden or not: in Edit Mode, its place. A pet bar's with no pet out (Ikar
-- 2026-12-09: "posture bar is detected, but not the familliar bar, I see it in edit mode"): Edit Mode shows
-- Blizzard's by its box, FlareUI's by empty slots under its hidden buttons. Outside Edit Mode, nothing shows there.
local function placed(b)
    local p = b:GetParent()
    return p ~= nil and p:IsVisible()
end

-- Whether one of Blizzard's frames the plate takes is taken: one that holds buttons (Frames.ACCEPTED's "bar" kind)
-- while one of them, there, shows, or in Edit Mode stands in its place (placed); the minimap while it's no other
-- addon's (Frames.MapAway); the chat and the meter always.
function Frames.Holds(name)
    local entry = Frames.KIND_OF[name]
    if entry == "minimap" then
        return not Frames.MapAway()
    elseif entry ~= "bar" then
        return true
    end
    local groups = walked().owned[name]
    local editing = Frames.IsEditing()
    for i = 1, groups and #groups or 0 do
        local g = groups[i]
        for j = 1, #g do
            local b = g[j]
            if b:IsVisible() or editing and placed(b) then
                return true
            end
        end
    end
    return false
end

-- The outline of a group's buttons on the screen, in UIParent's units: those that show, or with `hidden` those on a
-- bar that shows (placed).
local function outline(g, hidden, W, H)
    local x0, y0, x1, y1
    for j = 1, #g do
        local b = g[j]
        if hidden and placed(b) or not hidden and b:IsVisible() then
            local x, y, w, h = Frames.Rect(b)
            if x and x < W and x + w > 0 and y < H and y + h > 0 then
                if x0 then
                    x0, y0 = math.min(x0, x), math.min(y0, y)
                    x1, y1 = math.max(x1, x + w), math.max(y1, y + h)
                else
                    x0, y0, x1, y1 = x, y, x + w, y + h
                end
            end
        end
    end
    return x0, y0, x1, y1
end

-- The other bars found: how many; each one's name and margin group; its outline in UIParent's units, of its buttons
-- that show on the screen (one parked off it, rather than hidden, which a fight refuses, would stretch the outline to
-- it), in Edit Mode of those in their place when none shows (placed), nil when none does. Nothing allocated: read
-- every frame in Edit Mode.
function Frames.ExtraCount()
    return #walked().extras
end
function Frames.Extra(i)
    local g = found.extras[i]
    return g.key, g.group
end
function Frames.ExtraSpan(i)
    local g = found.extras[i]
    local W, H = UIParent:GetWidth(), UIParent:GetHeight()
    local x0, y0, x1, y1 = outline(g, false, W, H)
    if not x0 and Frames.IsEditing() then
        x0, y0, x1, y1 = outline(g, true, W, H)
    end
    if x0 then
        return x0, y0, x1 - x0, y1 - y0
    end
    return nil
end

-- What holds Blizzard's main bar: false for UIParent, else that frame's name ("" for one with none). A bar addon that
-- puts its own bars in place of Blizzard's parks Blizzard's under a hidden frame of its own, and gives them back.
function Frames.MainBarUnder()
    local main = Frames.Get("MainActionBar") or Frames.Get("MainMenuBar")
    local p = main and main:GetParent()
    if p == nil or p == UIParent then
        return false
    end
    return nameOf(p) or ""
end

-- Whether the game itself hides the bars: one of Blizzard's standing in for all (STAND_IN), or the whole UI out of
-- sight (a cinematic, the interface hidden).
local function barsAway()
    if not UIParent:IsVisible() then
        return true
    end
    for _, name in ipairs(STAND_IN) do
        local f = _G[name]
        if type(f) == "table" and f.IsVisible and f:IsVisible() then
            return true
        end
    end
    return false
end

-- Whether a bar's buttons show: one of Blizzard's the plate takes, or another found (the last walk's).
local function someBarShows()
    for _, entry in ipairs(Frames.ACCEPTED) do
        local f = entry[3] == "bars" and Frames.Get(entry[1])
        if f and f:IsVisible() and Frames.Holds(entry[1]) then
            return true
        end
    end
    for i = 1, Frames.ExtraCount() do
        local _, group = Frames.Extra(i)
        if group == "bars" and Frames.ExtraSpan(i) then
            return true
        end
    end
    return false
end

-- Blizzard's own buttons by their names, one of each kind the walk knows by its click's type or its template's mark,
-- and what the plate leaves out when it no longer knows that one (a new build marking it otherwise).
local MARKED = {
    { "ActionButton1", "Blizzard's action bars" }, { "PetActionButton1", "the pet bar" },
    { "StanceButton1", "the stance bar" }, { "CharacterMicroButton", "the micro menu" },
}

-- For the self-check, on the player's own game. Blizzard's own buttons (MARKED), wherever a bar addon put them or the
-- player hid them: each found by the walk, as it was. Blizzard's main bar under another frame than UIParent, a bar
-- addon's own bars in its place: some bar's buttons show, else the plate takes no bars (the addon's made of buttons
-- the walk doesn't see as a bar's); not asked while the game hides the bars.
function Frames.BarProblems()
    local wrong, looked, note = {}, 0, nil
    Frames.FindBars()
    for _, m in ipairs(MARKED) do
        local b = _G[m[1]]
        if type(b) == "table" then
            looked = looked + 1
            if not found.buttons[b] then
                wrong[#wrong + 1] = "Blizzard's " .. m[1] .. " isn't seen as a bar's button: the plate leaves out "
                    .. m[2]
            end
        end
    end
    local under = Frames.MainBarUnder()
    if under and barsAway() then
        note = "the game hides the bars"
    elseif under then
        looked = looked + 1
        if not someBarShows() then
            wrong[#wrong + 1] = "Blizzard's main bar is under " .. (under ~= "" and under or "a frame with no name")
                .. ", and no bar's buttons show: the plate takes no bars"
        end
    end
    return looked, wrong, note
end

-- fn() told, under the handlers' guard, each time Blizzard's main bar changes parent: a bar addon parking Blizzard's
-- bars, or giving them back, whenever it does (FlareUI waits for the game's settings, then for a fight's end: at times
-- seconds after the world shows). Hooked once, on the first asking with the main bar there.
local barsWatchers, barsHooked = {}, false
local function barsMoved()
    for i = 1, #barsWatchers do
        barsWatchers[i]()
    end
end
function Frames.WatchBars(fn)
    barsWatchers[#barsWatchers + 1] = ns.Guarded(fn)
    local main = Frames.Get("MainActionBar")
    if main and not barsHooked then
        barsHooked = true
        hooksecurefunc(main, "SetParent", ns.Guarded(barsMoved))
    end
end

function Frames.Span(name)
    local f = Frames.Get(name)
    if not f then
        return nil
    end
    local fn = SPAN[name]
    if fn then
        return fn(f)
    end
    return Frames.Rect(f)
end

-- What shows of a frame the plate takes: for the chat, the window docked with it whose tab is picked.
function Frames.Shown(name)
    local f = Frames.Get(name)
    if f and name == "ChatFrame1" then
        return shownChat(f)
    end
    return f
end

function Frames.IsEditing()
    local m = _G.EditModeManagerFrame
    return type(m) == "table" and m.IsEditModeActive and m:IsEditModeActive() == true
end

-- ---------- The game's frames the HUD changes ----------

-- How `frame` (a frame or a texture) was the first time it's kept under `key` in `store`: its alpha and mouse; with
-- place, also its parent, scale, layer, size and anchors, kept the first time place is asked for.
function Frames.Keep(store, key, frame, place)
    local was = store[key]
    if not was then
        was = { frame = frame, alpha = frame:GetAlpha(), mouse = frame.IsMouseEnabled and frame:IsMouseEnabled() }
        store[key] = was
    end
    if place and not was.points then
        local points = {}
        for i = 1, frame:GetNumPoints() do
            points[i] = { frame:GetPoint(i) }
        end
        was.points, was.parent, was.scale = points, frame:GetParent(), frame:GetScale()
        was.strata, was.level = frame:GetFrameStrata(), frame:GetFrameLevel()
        was.width, was.height = frame:GetWidth(), frame:GetHeight()
    end
    return was
end

-- Out of sight (no alpha, deaf to the mouse), or seen again as it was kept.
function Frames.SetHidden(store, key, frame, hide)
    if type(frame) ~= "table" then
        return
    end
    local was = Frames.Keep(store, key, frame)
    if hide then
        frame:SetAlpha(0)
        if frame.EnableMouse then
            frame:EnableMouse(false)
        end
    else
        frame:SetAlpha(was.alpha)
        if was.mouse ~= nil then
            frame:EnableMouse(was.mouse)
        end
    end
end

-- What was kept under `key` put back, then forgotten: kept again, the frame is taken as it is then.
function Frames.GiveBack(store, key)
    local was = store[key]
    if not was then
        return
    end
    store[key] = nil
    local f = was.frame
    if was.points then
        if f:GetParent() ~= was.parent then
            f:SetParent(was.parent)
        end
        f:SetScale(was.scale)
        f:SetFrameStrata(was.strata)
        f:SetFrameLevel(was.level)
        f:SetSize(was.width, was.height)
        f:ClearAllPoints()
        for _, point in ipairs(was.points) do
            f:SetPoint(unpack(point))
        end
    end
    f:SetAlpha(was.alpha)
    if was.mouse ~= nil then
        f:EnableMouse(was.mouse)
    end
end
