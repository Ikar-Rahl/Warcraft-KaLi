-- The game's frames: those the plate may take, read in UIParent's units (only read: Edit Mode, the game or the player
-- moves them, and the plate follows); and those the HUD does change (the minimap's widgets and dressing), kept as they
-- were to be given back.
local _, ns = ...

local Frames = {}
ns.Frames = Frames

-- What the plate takes, by global name, with its kind and margin group: the bars, the chat and the damage meter,
-- and the minimap, which gets the dome. One this client hasn't is skipped. MainActionBar is the main bar's name since
-- 11.0, MainMenuBar's before; its page switch stays outside the measured rect so stacked bars remain aligned. A bar
-- a bar addon stands in for is read from the addon's (Frames.Shown, Frames.Span); Bartender4's bars that no bar of
-- Blizzard's matches are taken under their own names (BAR_ADDONS).
Frames.ACCEPTED = {
    { "MainActionBar", "bar", "bars" }, { "MainMenuBar", "bar", "bars" },
    { "MultiBarBottomLeft", "bar", "bars" }, { "MultiBarBottomRight", "bar", "bars" },
    { "MultiBarRight", "bar", "bars" }, { "MultiBarLeft", "bar", "bars" },
    { "MultiBar5", "bar", "bars" }, { "MultiBar6", "bar", "bars" }, { "MultiBar7", "bar", "bars" },
    { "BT4Bar2", "bar", "bars" }, { "BT4Bar7", "bar", "bars" }, { "BT4Bar8", "bar", "bars" },
    { "BT4Bar9", "bar", "bars" }, { "BT4Bar10", "bar", "bars" },
    { "StanceBar", "bar", "bars" }, { "PetActionBar", "bar", "bars" }, { "MultiCastActionBarFrame", "bar", "bars" },
    { "MicroMenuContainer", "bar", "bags" }, { "BagsBar", "bar", "bags" },
    { "ChatFrame1", "window", "chat" }, { "DamageMeter", "window", "meter" },
    { "MinimapCluster", "minimap", "dome" },
}

-- A frame Edit Mode moves: registered as one of its systems.
function Frames.IsSystem(f)
    return type(f) == "table" and f.system ~= nil and type(f.OnSystemPositionChange) == "function"
end

-- The accepted names that are a bar addon's own frame, no system of Edit Mode's: name -> the addon (BAR_ADDONS).
local OWN = {}

function Frames.Get(name)
    local f = type(name) == "string" and _G[name]
    if Frames.IsSystem(f) or OWN[name] and type(f) == "table" and f.GetRect then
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

-- ---------- Bar addons ----------
-- The addons whose own action bars stand in for Blizzard's: each parks Blizzard's out of sight under a hidden frame
-- of its own (`parks`), or leaves one where it is, unseen (DaylightUI's pet bar, at alpha 0), its own frame showing
-- in their place. The plate takes theirs under Blizzard's names (`bars`, by the action page each holds); Bartender4's
-- that no bar of Blizzard's matches under their own (`own`, Frames.ACCEPTED). Moved in Edit Mode, or in the addon's
-- own unlock mode (Frames.Unlocked), where the plate is as live as in Edit Mode.
-- FlareUI's Action Bars module, since its 7.3 (Ikar 2026-12-08: "can we just be compatible and adapt to flare ui bars
-- ?"); Bartender4 (4.19) and DaylightUI (2.8): "we already has a request for daylight, bartender need also to work".
-- Each addon's entry:
--   label         its name, in the report and the self-check; its folder's too (C_AddOns)
--   bars          Blizzard's bar name -> how its own in that place is found: a global name, or a key for `find`
--   parks(p)      whether p is a hidden frame it parks Blizzard's bars under (never for nil)
--   find(key)     its own bar by its key, where not by a global name (DaylightUI's API)
--   own           its bars no bar of Blizzard's matches, taken under their own names
--   span(f)       one of its bars' span, where not Frames.Rect's
--   everyBar      it makes each of its bars before parking Blizzard's in its place: one parked with none of its own
--                 there was renamed (Bartender4 parks them all, its bars switched off too, and isn't one)
--   unlocked()    whether its own unlock mode is on; watch(fn): fn told as it turns on or off, true once hooked
--   check(wrong, first)  what else of it KaLi HUD reads, tried by the self-check (first: one of its bars there, or
--                 nil): how many things it looked at

-- A Bartender4 bar is a 1 x 1 frame at a corner of its buttons, or at their top's or bottom's middle; its overlay,
-- shown while unlocked, their size, hung from the bar by that same point (Bartender4's Bar.lua, AnchorOverlay).
-- Dragged with snapping, the bar takes the overlay's size, the same point held.
local function bartenderSpan(bar)
    local x, y, w, h = Frames.Rect(bar)
    local o = bar.overlay
    local anchor = x and type(o) == "table" and o.GetPoint and o:GetPoint(1)
    if type(anchor) ~= "string" then
        return x, y, w, h
    end
    local k = scaleOf(o)
    local ow, oh = o:GetWidth() * k, o:GetHeight() * k
    local left = x + (w - ow) / 2
    if anchor:find("LEFT", 1, true) then
        left = x
    elseif anchor:find("RIGHT", 1, true) then
        left = x + w - ow
    end
    local bottom = anchor:find("TOP", 1, true) and y + h - oh or y
    return left, bottom, ow, oh
end

-- DaylightUI's public API (DaylightUI.API, which it keeps from one version to the next), or nil.
local function daylightAPI()
    local d = _G.DaylightUI
    local api = type(d) == "table" and d.API
    return type(api) == "table" and api or nil
end

local BAR_ADDONS = {
    {
        -- placed in Edit Mode as Blizzard's were (LibEditMode); its totem bar parked apart. Each of its bars made
        -- before Blizzard's is parked (ActionBarsOwn.lua OB.Build, ActionBarsSmall.lua SB.TakeButtons).
        label = "FlareUI",
        bars = {
            MainActionBar = "FlareUI_ActionBar1", MultiBarBottomLeft = "FlareUI_ActionBar2",
            MultiBarBottomRight = "FlareUI_ActionBar3", MultiBarRight = "FlareUI_ActionBar4",
            MultiBarLeft = "FlareUI_ActionBar5", MultiBar5 = "FlareUI_ActionBar6", MultiBar6 = "FlareUI_ActionBar7",
            MultiBar7 = "FlareUI_ActionBar8", StanceBar = "FlareUI_StanceBar", PetActionBar = "FlareUI_PetBar",
            MultiCastActionBarFrame = "FlareUI_TotemBar",
        },
        everyBar = true,
        parks = function(p)
            return p ~= nil and (p == _G.FlareUI_HiddenBarParent or p == _G.FlareUI_TotemBarParked)
        end,
    },
    {
        -- its bars by their pages: 1 the main bar's, 3 to 6 the side and bottom bars', 13 to 15 bars 6 to 8's; 2 and 7
        -- to 10 (the forms' pages) Blizzard has no bar for. Its micro menu and bag bar too. It parks Blizzard's bars at
        -- load, and makes none of its own that are switched off (HideBlizzard.lua, ActionBars.lua). Unlocked by its
        -- own command, and while Edit Mode is open; locked again at each fight's start, locked or not (Bartender4.lua).
        label = "Bartender4",
        bars = {
            MainActionBar = "BT4Bar1", MultiBarRight = "BT4Bar3", MultiBarLeft = "BT4Bar4",
            MultiBarBottomRight = "BT4Bar5", MultiBarBottomLeft = "BT4Bar6", MultiBar5 = "BT4Bar13",
            MultiBar6 = "BT4Bar14", MultiBar7 = "BT4Bar15", StanceBar = "BT4BarStanceBar", PetActionBar = "BT4BarPetBar",
            MultiCastActionBarFrame = "BT4BarTotemBar", MicroMenuContainer = "BT4BarMicroMenu", BagsBar = "BT4BarBagBar",
        },
        own = { "BT4Bar2", "BT4Bar7", "BT4Bar8", "BT4Bar9", "BT4Bar10" },
        span = bartenderSpan,
        parks = function(p)
            local b = _G.Bartender4
            return p ~= nil and type(b) == "table" and p == b.UIHider
        end,
        unlocked = function()
            local b = _G.Bartender4
            return type(b) == "table" and b.Locked == false
        end,
        watch = function(fn)
            local b = _G.Bartender4
            if type(b) ~= "table" or type(b.Lock) ~= "function" or type(b.Unlock) ~= "function" then
                return false
            end
            hooksecurefunc(b, "Lock", fn)
            hooksecurefunc(b, "Unlock", fn)
            return true
        end,
        check = function(wrong, first)
            local b = _G.Bartender4
            if type(b.Locked) ~= "boolean" or type(b.Lock) ~= "function" or type(b.Unlock) ~= "function" then
                wrong[#wrong + 1] = "Bartender4's lock (Locked, Lock, Unlock) isn't as KaLi HUD knows it: the plate "
                    .. "won't follow its bars while unlocked"
            end
            local o = first and first.overlay
            if first and not (type(o) == "table" and o.GetPoint and type((o:GetPoint(1))) == "string") then
                wrong[#wrong + 1] = "Bartender4's " .. tostring(first:GetName()) .. " has no overlay hung by a point: "
                    .. "the plate reads its bars as 1 x 1"
            end
            return 2
        end,
    },
    {
        -- through its API (1.5 and later): its bars by their numbers 1 to 8 and keys, its unlock mode (/dui unlock)
        -- and the "UnlockChanged" it tells. Its pet bar left in place at alpha 0, so its buttons still colour out of
        -- range. Each of its bars made at load, before Blizzard's are parked (DaylightUI_ActionBars' Bars.lua).
        label = "DaylightUI",
        bars = {
            MainActionBar = 1, MultiBarBottomLeft = 2, MultiBarBottomRight = 3, MultiBarRight = 4, MultiBarLeft = 5,
            MultiBar5 = 6, MultiBar6 = 7, MultiBar7 = 8, StanceBar = "stance", PetActionBar = "pet",
            MultiCastActionBarFrame = "totem",
        },
        find = function(key)
            local api = daylightAPI()
            return api and type(api.GetActionBar) == "function" and api.GetActionBar(key) or nil
        end,
        everyBar = true,
        parks = function(p)
            return p ~= nil and p == _G.DaylightUIParkedBars
        end,
        unlocked = function()
            local api = daylightAPI()
            return api ~= nil and type(api.IsUnlocked) == "function" and api.IsUnlocked() == true
        end,
        watch = function(fn)
            local api = daylightAPI()
            if not api or type(api.On) ~= "function" then
                return false
            end
            return api.On("UnlockChanged", fn, "KaLi HUD") ~= nil
        end,
        check = function(wrong)
            local api = daylightAPI()
            if not (api and type(api.On) == "function" and type(api.IsUnlocked) == "function"
                and type(api.GetActionBar) == "function") then
                wrong[#wrong + 1] = "DaylightUI's API (DaylightUI.API: On, IsUnlocked, GetActionBar) isn't as KaLi HUD "
                    .. "knows it: the plate won't take its bars, or follow them while unlocked"
            end
            return 1
        end,
    },
}
for _, addon in ipairs(BAR_ADDONS) do
    for _, name in ipairs(addon.own or {}) do
        OWN[name] = addon
    end
end

-- The bar addon that parks Blizzard's bars under p, or nil.
local function parker(p)
    if p == nil then
        return nil
    end
    for _, addon in ipairs(BAR_ADDONS) do
        if addon.parks(p) then
            return addon
        end
    end
    return nil
end

-- The addon's own bar in the place of Blizzard's `name`, or nil.
local function ownBar(addon, name)
    local key = addon.bars[name]
    if key == nil then
        return nil
    end
    local f
    if addon.find then
        f = addon.find(key)
    else
        f = _G[key]
    end
    if type(f) == "table" and f.GetRect then
        return f
    end
    return nil
end

-- The frame of a bar addon's standing in for Blizzard's bar `f`, and the addon; nil when none does: `f` parked under
-- the addon's hidden frame, or unseen while the addon has Blizzard's main bar parked.
local function standIn(name, f)
    local addon = parker(f:GetParent())
    if not addon and f:GetAlpha() == 0 then
        local main = Frames.Get("MainActionBar")
        addon = main and parker(main:GetParent())
    end
    local own = addon and ownBar(addon, name)
    if own then
        return own, addon
    end
    return nil
end

-- The bar addon whose own bars stand in for Blizzard's, by its name; nil for Blizzard's own. Known by where it parked
-- Blizzard's main bar, not by its own bar 1, which may be switched off (Bartender4 makes none then).
function Frames.BarAddon()
    local main = Frames.Get("MainActionBar")
    local addon = main and parker(main:GetParent())
    return addon and addon.label or nil
end

-- The bar addon whose own unlock mode is on, by its name, or nil: its bars, and whatever else it moves, move then
-- outside Edit Mode.
function Frames.Unlocked()
    for _, addon in ipairs(BAR_ADDONS) do
        if addon.unlocked and addon.unlocked() then
            return addon.label
        end
    end
    return nil
end

-- Whether the bar addons are as KaLi HUD reads them, tried on the player's own game for the self-check
-- (Core/SelfCheck.lua; Ikar 2026-12-08: "in the user test report, if they have one of thoses addon, check that the
-- name is good"). Blizzard's main bar parked by a known addon: none of its own bars there (renamed in a new version),
-- or, for an addon that makes every bar before parking Blizzard's, a parked one with none of its own in its place;
-- and what else the addon is read by (`check`). Parked elsewhere than under UIParent by an addon KaLi HUD doesn't
-- know, or under a hidden frame a known one renamed: said, with the known ones loaded. How many things it looked at,
-- and what didn't hold.
function Frames.BarAddonProblems()
    local main = Frames.Get("MainActionBar")
    local wrong = {}
    if not main then
        return 0, wrong
    end
    local parent = main:GetParent()
    local addon = parker(parent)
    if addon then
        local looked, first, missing = 0, nil, {}
        for _, entry in ipairs(Frames.ACCEPTED) do
            local name = entry[1]
            local f = addon.bars[name] ~= nil and Frames.Get(name)
            if f then
                looked = looked + 1
                local own = ownBar(addon, name)
                first = first or own
                if not own and addon.everyBar and parker(f:GetParent()) == addon then
                    missing[#missing + 1] = name
                end
            end
        end
        for _, name in ipairs(addon.own or {}) do
            first = first or Frames.Get(name)
        end
        if not first then
            wrong[#wrong + 1] = addon.label .. " parked Blizzard's bars, but none of its own are there: the plate "
                .. "takes none of them"
        else
            for _, name in ipairs(missing) do
                wrong[#wrong + 1] = addon.label .. " parked Blizzard's " .. name .. ", but its own isn't there in its "
                    .. "place: the plate leaves it out"
            end
        end
        return looked + (addon.check and addon.check(wrong, first) or 0), wrong
    end
    if parent ~= nil and parent ~= UIParent then
        local loaded = {}
        for _, a in ipairs(BAR_ADDONS) do
            if ns.Call(C_AddOns and C_AddOns.IsAddOnLoaded, a.label) then
                loaded[#loaded + 1] = a.label
            end
        end
        wrong[#wrong + 1] = "Blizzard's main bar is under " .. (parent:GetName() or "a frame with no name")
            .. ", which KaLi HUD doesn't know"
            .. (#loaded > 0 and " (" .. table.concat(loaded, ", ") .. " loaded: renamed in a new version?)" or "")
            .. ": the plate takes none of the bars there"
    end
    return 1, wrong
end

-- fn() told each time a bar addon's unlock mode turns on or off: each addon hooked once, once loaded (asked again,
-- one loaded since is hooked then). Bartender4 tells it at each fight's start too, its lock unchanged.
local watching = {}
function Frames.WatchUnlock(fn)
    for _, addon in ipairs(BAR_ADDONS) do
        if addon.watch and not watching[addon] and addon.watch(fn) then
            watching[addon] = true
        end
    end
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
    local own, addon = standIn(name, f)
    if own then
        return (addon.span or Frames.Rect)(own)
    end
    if OWN[name] then
        return (OWN[name].span or Frames.Rect)(f)
    end
    local fn = SPAN[name]
    if fn then
        return fn(f)
    end
    return Frames.Rect(f)
end

-- What shows of a frame the plate takes: for the chat, the window docked with it whose tab is picked; for a bar a
-- bar addon parked, its own standing in.
function Frames.Shown(name)
    local f = Frames.Get(name)
    if f and name == "ChatFrame1" then
        return shownChat(f)
    end
    return f and standIn(name, f) or f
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
