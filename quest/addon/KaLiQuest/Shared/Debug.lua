-- Copied from shared/addon/Debug.lua by tools/sync_shared.py: edit the source, not this copy.
-- Debug mode, shared by the KaLi addons: a log kept in saved data, error capture, event tracing and a window to copy
-- text from. Account-wide in <Addon>DevDB, so one file holds it for every character.
local _, ns = ...

local Debug = {}
ns.Debug = Debug

local LOG_MAX = 3000
local TRIM = 300
local ERRORS_MAX = 100
local OTHER_ERRORS = "(more distinct errors than are kept)"
local reportedThisSession = false

-- Set while the in-game tests run, so their model actions stay out of the log.
Debug.muted = false

local function dev()
    return ns.DevDB()
end

function Debug.Init()
    if type(dev()) ~= "table" then
        _G[ns.ADDON .. "DevDB"] = {}
    end
    local d = dev()
    d.debug = d.debug == true
    d.events = d.events == true
    d.chat = d.chat == true
    if type(d.log) ~= "table" then
        d.log = {}
    end
    if type(d.errors) ~= "table" then
        d.errors = {}
    end
end

function Debug.Enabled()
    local d = dev()
    return d and d.debug and not Debug.muted
end

local function stamp()
    return string.format("%s %8.3f", date("%H:%M:%S"), GetTime())
end

local function push(line)
    local d = dev()
    if type(d.log) ~= "table" then
        d.log = {}
    end
    local log = d.log
    log[#log + 1] = line
    if #log > LOG_MAX + TRIM then
        local keep = {}
        for i = #log - LOG_MAX + 1, #log do
            keep[#keep + 1] = log[i]
        end
        dev().log = keep
    end
end

-- Debug.Log("model", "moved %d to %s", id, name). Free when debug mode is off.
function Debug.Log(category, fmt, ...)
    if not Debug.Enabled() then
        return
    end
    local ok, msg = pcall(string.format, tostring(fmt), ...)
    if not ok then
        msg = tostring(fmt)
    end
    push(stamp() .. " [" .. category .. "] " .. msg)
    if dev().chat then
        print("|cff7fbfff" .. ns.SHORT .. " " .. category .. "|r " .. msg)
    end
end

-- An event's value for the log. One the game hides (a chat line's text in a dungeon) can't be read, only named.
local function describe(v)
    if issecretvalue and issecretvalue(v) then
        return "(secret)"
    end
    if type(v) == "string" then
        return string.format("%q", v)
    end
    return tostring(v)
end

function Debug.TraceEvent(event, ...)
    local d = dev()
    if not (d and d.debug and d.events) or Debug.muted then
        return
    end
    -- a chat message: its kind alone, not what was said nor by whom, which the bug report would carry (the review of
    -- 2026-12-01)
    if event:find("^CHAT_MSG_") then
        push(stamp() .. " [event] " .. event)
        return
    end
    local parts = {}
    for i = 1, select("#", ...) do
        parts[#parts + 1] = describe((select(i, ...)))
    end
    push(stamp() .. " [event] " .. event .. " " .. table.concat(parts, ", "))
end

-- The game's restrictions of addons on now, starting ones too (RestrictedActionsDocumentation: a fight the player
-- affects, an encounter, a Mythic+ key, a PvP match, a map, chat), by the game's names in its order. What it hides
-- from addons follows them: an error under one may be a value it hid (a player's of 2026-12-06, in a fight).
function Debug.Restrictions()
    local types, on = Enum and Enum.AddOnRestrictionType, {}
    if type(types) ~= "table" or not C_RestrictedActions then
        return on
    end
    for name, value in pairs(types) do
        local state = ns.Call(C_RestrictedActions.GetAddOnRestrictionState, value)
        if type(state) == "number" and state > 0 then
            on[#on + 1] = name
        end
    end
    table.sort(on, function(a, b)
        return types[a] < types[b]
    end)
    return on
end

-- Every error is kept, counted by message, up to ERRORS_MAX distinct ones, with how many times it came under each of
-- the game's restrictions, or none. The player sees one chat line per session, and the game's own error handler gets
-- it too, so BugSack catches it.
function Debug.Error(err, stack)
    local msg = tostring(err)
    local d = dev()
    if d then
        -- an error before Debug.Init (a file failing as it loads) meets the records as the file held them
        if type(d.errors) ~= "table" then
            d.errors = {}
        end
        local key = msg
        -- an entry a damaged file holds as anything but a table is written over, a count that isn't a number started
        -- again: the recorder itself never fails on what it kept
        local e = type(d.errors[key]) == "table" and d.errors[key] or nil
        if not e then
            local distinct = 0
            for _ in pairs(d.errors) do
                distinct = distinct + 1
            end
            if distinct >= ERRORS_MAX then
                key = OTHER_ERRORS
                e = type(d.errors[key]) == "table" and d.errors[key] or nil
            end
        end
        if not e then
            e = { count = 0, first = date("%Y-%m-%d %H:%M:%S"), stack = stack, version = ns.VERSION }
            d.errors[key] = e
        end
        e.count = (tonumber(e.count) or 0) + 1
        e.last = date("%Y-%m-%d %H:%M:%S")
        local under = type(e.under) == "table" and e.under or {}
        e.under = under
        local on = Debug.Restrictions()
        if #on == 0 then
            under.none = (tonumber(under.none) or 0) + 1
        end
        for _, name in ipairs(on) do
            under[name] = (tonumber(under[name]) or 0) + 1
        end
        if d.debug then
            push(stamp() .. " [error] " .. msg)
        end
    end
    if not reportedThisSession then
        reportedThisSession = true
        print("|cffff5555" .. ns.TITLE .. ns.Colon() .. "|r " .. (ns.L and ns.L.ERROR_LINE or "error, " .. ns.SLASH .. " errors"))
    end
    local handler = geterrorhandler and geterrorhandler()
    if handler then
        pcall(handler, msg .. "\n" .. tostring(stack))
    end
end

-- How many times an error came under each restriction, the game's order, none last: "  under Combat 2, none 1".
local function underText(under)
    if type(under) ~= "table" then
        return ""
    end
    local types = Enum and Enum.AddOnRestrictionType or {}
    local names = {}
    for name in pairs(under) do
        names[#names + 1] = tostring(name)
    end
    local function rank(name)
        return name == "none" and math.huge or tonumber(types[name]) or 1000
    end
    table.sort(names, function(a, b)
        if rank(a) ~= rank(b) then
            return rank(a) < rank(b)
        end
        return a < b
    end)
    for i, name in ipairs(names) do
        names[i] = name .. " " .. tostring(under[name])
    end
    return #names > 0 and "  under " .. table.concat(names, ", ") or ""
end

-- The latest first, then the most frequent. Dates sort as text, being year first.
function Debug.ErrorsText()
    local d = dev()
    local list = {}
    for msg, e in pairs(d and d.errors or {}) do
        if type(e) == "table" then
            list[#list + 1] = { msg = tostring(msg), e = e, last = tostring(e.last or ""), count = tonumber(e.count) or 0 }
        end
    end
    table.sort(list, function(a, b)
        if a.last ~= b.last then
            return a.last > b.last
        elseif a.count ~= b.count then
            return a.count > b.count
        end
        return a.msg < b.msg
    end)
    local lines = {}
    for i, x in ipairs(list) do
        local e = x.e
        lines[i] = string.format("x%d  first %s  last %s  v%s%s\n%s\n%s\n", x.count, tostring(e.first),
            tostring(e.last or "?"), tostring(e.version or "?"), underText(e.under), x.msg, tostring(e.stack or ""))
    end
    return #lines > 0 and table.concat(lines, "\n") or "(none)"
end

function Debug.LogText()
    local d = dev()
    return d and #d.log > 0 and table.concat(d.log, "\n") or "(empty)"
end

function Debug.Clear()
    local d = dev()
    d.log = {}
    d.errors = {}
end

-- At logout, the last event before the game writes the files: no number it can't write back stays in this table
-- either (ns.DropNonFinite). Returns how many were taken out.
function Debug.BeforeSave()
    local d = dev()
    return type(d) == "table" and ns.DropNonFinite(d) or 0
end
ns.On("PLAYER_LOGOUT", Debug.BeforeSave)

-- One line per key, sorted, nested tables indented. For dumps.
local function serialize(value, indent, lines, seen)
    indent = indent or ""
    lines = lines or {}
    seen = seen or {}
    if type(value) ~= "table" then
        lines[#lines + 1] = indent .. tostring(value)
        return lines
    end
    if seen[value] then
        lines[#lines + 1] = indent .. "(seen)"
        return lines
    end
    seen[value] = true
    local keys = {}
    for k in pairs(value) do
        keys[#keys + 1] = k
    end
    table.sort(keys, function(a, b)
        return tostring(a) < tostring(b)
    end)
    for _, k in ipairs(keys) do
        local v = value[k]
        if type(v) == "table" then
            lines[#lines + 1] = indent .. tostring(k) .. ":"
            serialize(v, indent .. "    ", lines, seen)
        else
            lines[#lines + 1] = indent .. tostring(k) .. " = " .. (type(v) == "string" and string.format("%q", v) or tostring(v))
        end
    end
    return lines
end
ns.Serialize = serialize

-- Blizzard's red X, raised above the window's own parts, such as a template's border at level 500. Its click hides the
-- window itself: the template's own goes through HideUIPanel, which this build refuses an addon's window in a fight
-- (Ikar 2026-11-22, KaLi Recipe's notebook: "I waans't able to close kali receipe I opened during a fight").
function ns.CloseButton(window, x, y)
    local close = CreateFrame("Button", nil, nil, "UIPanelCloseButton")
    close:SetParent(window)
    close:SetScript("OnClick", function()
        window:Hide()
    end)
    local top = window:GetFrameLevel()
    for _, part in ipairs({ window:GetChildren() }) do
        if part ~= close then
            top = math.max(top, part:GetFrameLevel())
        end
    end
    close:SetFrameLevel(top + 1)
    close:SetPoint("TOPRIGHT", x, y)
    return close
end

-- A window dragged by its body, kept on the screen. The game would keep where each named window was let go in its own
-- layout file (layout-local.txt), and put it back there itself at its next making: a KaLi window's place is the
-- addon's to keep, or nobody's, so nothing of it is left there. A window that keeps its place does it in onStop.
function ns.Movable(frame, onStop)
    frame:SetMovable(true)
    frame:EnableMouse(true)
    frame:RegisterForDrag("LeftButton")
    frame:SetClampedToScreen(true)
    pcall(frame.SetDontSavePosition, frame, true)
    frame:SetScript("OnDragStart", frame.StartMoving)
    frame:SetScript("OnDragStop", function(f)
        f:StopMovingOrSizing()
        pcall(f.SetUserPlaced, f, false)
        if onStop then
            ns.SafeCall(onStop, f)
        end
    end)
end

-- A window to read and copy text: Ctrl+A, then Ctrl+C. Built on first use.
local window
local function buildWindow()
    local name = ns.ADDON .. "TextWindow"
    local f = CreateFrame("Frame", name, nil, "BackdropTemplate")
    f:SetParent(UIParent)
    f:SetFrameStrata("DIALOG")
    f:SetSize(720, 520)
    f:SetPoint("CENTER")
    f:SetBackdrop(BACKDROP_DARK_DIALOG_32_32)
    ns.Movable(f)
    tinsert(UISpecialFrames, name)

    f.Title = f:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    f.Title:SetPoint("TOPLEFT", 18, -16)

    ns.CloseButton(f, -6, -6)

    local scroll = CreateFrame("ScrollFrame", nil, nil, "UIPanelScrollFrameTemplate")
    scroll:SetParent(f)
    scroll:SetPoint("TOPLEFT", 18, -40)
    scroll:SetPoint("BOTTOMRIGHT", -36, 18)

    local edit = CreateFrame("EditBox", nil, nil)
    edit:SetParent(scroll)
    edit:SetMultiLine(true)
    edit:SetAutoFocus(false)
    edit:SetFontObject(ChatFontNormal)
    edit:SetWidth(650)
    edit:SetScript("OnEscapePressed", function()
        f:Hide()
    end)
    scroll:SetScrollChild(edit)
    f.Edit = edit
    return f
end

function Debug.ShowText(title, text)
    window = window or buildWindow()
    window.Title:SetText(ns.TITLE .. " — " .. title)
    window.Edit:SetText(text)
    window.Edit:HighlightText()
    window:Show()
    window.Edit:SetFocus()
end
