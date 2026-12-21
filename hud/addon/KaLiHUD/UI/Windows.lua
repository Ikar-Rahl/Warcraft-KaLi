-- Folding for ChatFrame1 and DamageMeter: one of Ikar's cartouches with the fold arrow in its ring, or the arrow alone,
-- on top of each covered window folds it away at a click, left alone on the plate, without moving any
-- Blizzard frame or touching DamageMeter:SetMinimized
-- (which taints secret session values). In Edit Mode, folded windows show at full size so they can be placed freely.
-- A fold is animated (foldAnim, on or off): the window goes at once, then its place on the plate comes down into it as
-- a blind, darkening as it goes; unfolding, the place rises first, lighter as it comes, and the window shows as it
-- comes to rest. No fading.
-- While the plate holds them, its edge is their border: their own frame and background (FlareUI's skins too) go
-- see-through, their alpha only.
local _, ns = ...

local Windows = {}
ns.Windows = Windows

local Frames, L = ns.Frames, ns.L

-- The fold arrow at rest and hovered; in a cartouche's ring, this much of it across.
local ARROW_REST, ARROW_HOVER = { 0.72, 0.56, 0.34 }, { 1.00, 0.86, 0.58 }
local ARROW = 0.75
-- Folded, a cartouche's level in BACKGROUND: over the plate (0) and its border's frames (a level or two over it).
local FOLDED_LEVEL = 20
-- The arrow alone ("arrow"), as Data/Cartouches.lua's but in UIParent's units at the default width: its V's foot on the
-- flat line.
local ARROW_ALONE = { w = 24, h = 24, ringX = 12, ringY = 12, base = 7, rise = 0 }
-- A fold's time, in seconds: a sheet's, both ways (Windows.Ease); 0.25 and 0.35 before, too quick to see it slow down.
local FOLD_TIME, UNFOLD_TIME = 0.5, 0.5
Windows.FOLD_TIME, Windows.UNFOLD_TIME = FOLD_TIME, UNFOLD_TIME

local SPECS = {
    ChatFrame1 = { option = "chatFolded", titleKey = "WIN_CHAT" },
    DamageMeter = { option = "meterFolded", titleKey = "WIN_METER" },
}

local state = {}
local unread = 0
local typing = false
local inCombat = false
-- The folded chat shown for a message (further down), and the timer that folds it back; when the player last sent a
-- line, as far as the chat's box tells (it lost the keyboard).
local called = false
local callTimer
local sentAt = -math.huge

-- The messages the folded chat counts.
local CHAT_EVENTS = {
    "CHAT_MSG_SAY", "CHAT_MSG_YELL", "CHAT_MSG_WHISPER", "CHAT_MSG_BN_WHISPER",
    "CHAT_MSG_PARTY", "CHAT_MSG_PARTY_LEADER", "CHAT_MSG_RAID", "CHAT_MSG_RAID_LEADER",
    "CHAT_MSG_INSTANCE_CHAT", "CHAT_MSG_GUILD", "CHAT_MSG_OFFICER",
}
-- Each event to its kind among those that may show the folded chat (Core/DB.lua's CHAT_KINDS), a creature's told
-- from a player's; the counted ones.
local KIND_OF, FROM_CREATURE, COUNTED = {}, {}, {}
for _, kind in ipairs(ns.DB.CHAT_KINDS) do
    for _, event in ipairs(kind.events) do
        KIND_OF[event] = kind
    end
    for _, event in ipairs(kind.creatures or {}) do
        KIND_OF[event], FROM_CREATURE[event] = kind, true
    end
end
for _, event in ipairs(CHAT_EVENTS) do
    COUNTED[event] = true
end

local function isFolded(name)
    local o = ns.db.options
    if not o.windowFold or Frames.IsEditing() then
        return false
    end
    if name == "ChatFrame1" then
        return o.chatFolded and not (o.chatPeekOnType and typing) and not called
    elseif name == "DamageMeter" then
        return o.meterFolded and not (o.meterUnfoldCombat and inCombat)
    end
    return false
end

-- The chat no longer shown for a message: its timer let go.
local function uncall()
    if callTimer then
        callTimer:Cancel()
        callTimer = nil
    end
    called = false
end

-- How far a window is folded away as seen, 0 (open) to 1 (folded): on its way while its fold is animated.
local function progress(name)
    local st = state[name]
    if st and st.p then
        return st.p
    end
    return isFolded(name) and 1 or 0
end
Windows.Progress = progress

-- How much of its way a fold has gone after `u` of its time (Ikar 2026-11-15: "make it not linear"; 2026-11-16: "when
-- it collapses it should end the motion more slowly ... I am sure folding unfolding animation have some golden
-- value"): iOS's sheet curve, cubic-bezier(0.32, 0.72, 0, 1), as Vaul's drawer has it over 0.5 s, both ways. Its
-- place stays in sight and comes to rest, as a sheet does: it sets off at once, as the click asks, is 90 % there at a
-- third of its time and slows into place over the rest (a cubic ease-out over 0.25 s, before, ended too fast to see).
-- The ease-in of what leaves the screen isn't for it. A fold turned back on its way sets off back from where it stands.
local EASE = { 0.32, 0.72, 0, 1 }
local function bezier(t, a, b)
    local s = 1 - t
    return 3 * s * s * t * a + 3 * s * t * t * b + t * t * t
end
-- the curve's height where its run is u (0 to 1), or its run where its height is p: both rise with t
local function solve(v, from, to, fromB, toB)
    if v <= 0 then
        return 0
    elseif v >= 1 then
        return 1
    end
    local lo, hi = 0, 1
    for _ = 1, 30 do
        local m = (lo + hi) / 2
        if bezier(m, from, fromB) < v then
            lo = m
        else
            hi = m
        end
    end
    return bezier((lo + hi) / 2, to, toB)
end
local function ease(u)
    return solve(u, EASE[1], EASE[2], EASE[3], EASE[4])
end
Windows.Ease = ease
local function timeShare(p)
    return solve(p, EASE[2], EASE[1], EASE[4], EASE[3])
end

-- Unfolding, the window shows again once its place has risen this close to whole (Ikar 2026-11-16: "show the panels a
-- bit earlier, at the end of the transition"), not after the slow end of its rise.
local SHOW_AT = 0.05
Windows.SHOW_AT = SHOW_AT

-- SetAlphaFromBoolean isn't SetAlpha, so FlareUI's hook on the chat, which puts back any alpha but its own, lets it be.
local function zero(f)
    if f.SetAlphaFromBoolean then
        f:SetAlphaFromBoolean(false, 1, 0)
    else
        f:SetAlpha(0)
    end
end

-- The frames a window shows as: the chat with every window docked with it, the dock showing the one whose tab is picked.
local alone = {}
local function partsOf(name)
    local dock = name == "ChatFrame1" and _G.GENERAL_CHAT_DOCK
    if type(dock) == "table" and dock.primary == _G.ChatFrame1 and type(dock.DOCKED_CHAT_FRAMES) == "table" then
        return dock.DOCKED_CHAT_FRAMES
    end
    local parts = alone[name] or {}
    parts[1] = _G[name]
    alone[name] = parts
    return parts
end

-- What shows with the chat without being its child, so the chat's alpha doesn't reach it (Blizzard's FloatingChatFrame,
-- QuickJoinToast, TextToSpeech, FloatingChatFrameVoiceChat): the tab dock, the docked tabs its children; the buttons
-- beside it that hang from UIParent, the social one among them; and each docked window's typing box, which
-- ChatFrameEditBox.lua moves to UIParent, while no line is typed (the chat style « messagerie instantanée » keeps it
-- shown, at 0.35). The tabs, the dock's overflow button and the menu and channel buttons too: see-through with their
-- parent, they would still take the mouse. FlareUI parks the dock and hides the buttons, so none of it was seen folded
-- until Ikar played without it (2026-12-06: "in vanilla wow, the chat is broken when collapsed. Also, the social icon
-- shoudl be hidden when collapsed"). The text-to-speech one is a frame holding the button (TextToSpeech.xml): the
-- button too, or it takes the mouse (the review of 2026-12-07).
local CHAT_BUTTONS = { "QuickJoinToastButton", "TextToSpeechButtonFrame", "TextToSpeechButton",
    "ChatFrameToggleVoiceDeafenButton", "ChatFrameToggleVoiceMuteButton", "ChatFrameMenuButton", "ChatFrameChannelButton" }
-- a window's tab and typing box, by its name, looked up once
local tabOf, boxOf = setmetatable({}, { __mode = "k" }), setmetatable({}, { __mode = "k" })
local companions = {}
local function add(f)
    if type(f) == "table" and f.SetAlpha then
        companions[#companions + 1] = f
    end
end
local function companionsOf(name)
    wipe(companions)
    if name ~= "ChatFrame1" then
        return companions
    end
    local dock = _G.GENERAL_CHAT_DOCK
    if type(dock) == "table" and dock.primary == _G.ChatFrame1 then
        add(dock)
        add(dock.overflowButton)
    end
    for _, f in ipairs(partsOf(name)) do
        if tabOf[f] == nil then
            local frameName = f.GetName and f:GetName()
            tabOf[f] = frameName and _G[frameName .. "Tab"] or false
            boxOf[f] = frameName and _G[frameName .. "EditBox"] or false
        end
        add(tabOf[f])
        if not typing then
            add(boxOf[f])
        end
    end
    for _, key in ipairs(CHAT_BUTTONS) do
        add(_G[key])
    end
    return companions
end

-- A frame of a window hidden: see-through and deaf to the mouse, how it was kept in st.was; or shown as it was again.
local alphaHooked = {}
local function hideFrame(st, f, hide)
    local was = st.was[f]
    if hide then
        if not was then
            local alpha = f.GetAlpha and f:GetAlpha() or 1
            was = { alpha = alpha > 0 and alpha or 1, mouse = f.IsMouseEnabled and f:IsMouseEnabled(),
                wheel = f.IsMouseWheelEnabled and f:IsMouseWheelEnabled() }
            st.was[f] = was
            if f.EnableMouse then
                f:EnableMouse(false)
            end
            if f.EnableMouseWheel then
                f:EnableMouseWheel(false)
            end
            -- FlareUI's skin round it, as see-through as the player set it there: kept, to give back
            if f.FlareUI_Skin then
                was.skin = f.FlareUI_Skin:GetAlpha()
                f.FlareUI_Skin:SetAlpha(0)
            end
            if not alphaHooked[f] and f.SetAlpha then
                alphaHooked[f] = true
                -- the alpha asked for while it's hidden is the one to give back: the chat's typing box, set to 1 as a
                -- line is begun, 0.35 when it's sent (ChatFrameUtil.ActivateChat, the box's Deactivate)
                hooksecurefunc(f, "SetAlpha", ns.Guarded(function(target, a)
                    local kept = st.was[target]
                    if kept and a > 0 then
                        kept.alpha = a
                        zero(target)
                    end
                end))
            end
        end
        zero(f)
    elseif was then
        st.was[f] = nil
        f:SetAlpha(was.alpha)
        if was.mouse ~= nil and f.EnableMouse then
            f:EnableMouse(was.mouse)
        end
        if was.wheel ~= nil and f.EnableMouseWheel then
            f:EnableMouseWheel(was.wheel)
        end
        if f.FlareUI_Skin then
            f.FlareUI_Skin:SetAlpha(was.skin or 1)
        end
    end
end

-- The damage meter's rows are buttons, each a frame of its own, as are its menus, its grip and its scrollbar: the
-- window see-through and deaf, they still took the mouse where they stood, over the world (the review of 2026-12-21).
-- Every frame under the window is made deaf with it, what each heard kept to give back. Blizzard makes new rows as a
-- fight's list grows, each given the mouse once (its SetupEntry), so the frames are gone through again every second
-- while the window is hidden: nothing made when none is new. Nothing of Blizzard's own is written: its window's
-- « non interactive » mode is a field its own code reads, and the numbers it shows are the game's hidden ones.
local deaf, deafTicker = {}, nil
local function deafen(...)
    for i = 1, select("#", ...) do
        local f = select(i, ...)
        if type(f) == "table" and not (f.IsForbidden and f:IsForbidden()) then
            local mouse = f.IsMouseEnabled and f:IsMouseEnabled() or false
            local wheel = f.IsMouseWheelEnabled and f:IsMouseWheelEnabled() or false
            if deaf[f] == nil and (mouse or wheel) and not (InCombatLockdown() and f.IsProtected and f:IsProtected()) then
                deaf[f] = { mouse, wheel }
                if mouse then
                    f:EnableMouse(false)
                end
                if wheel then
                    f:EnableMouseWheel(false)
                end
            end
            if f.GetChildren then
                deafen(f:GetChildren())
            end
        end
    end
end
local function deafenMeter()
    local w = _G.DamageMeterSessionWindow1
    if type(w) == "table" and w.GetChildren then
        deafen(w:GetChildren())
    end
end
local function hearAgain()
    if deafTicker then
        deafTicker:Cancel()
        deafTicker = nil
    end
    for f, was in pairs(deaf) do
        if not (InCombatLockdown() and f.IsProtected and f:IsProtected()) then
            if was[1] then
                f:EnableMouse(true)
            end
            if was[2] then
                f:EnableMouseWheel(true)
            end
        end
    end
    wipe(deaf)
end
Windows.Deaf = deaf

local keep = {}
local function setHiddenVisual(name, hide)
    if type(_G[name]) ~= "table" then
        return
    end
    local st = state[name] or {}
    state[name] = st
    st.was = st.was or {}
    -- The damage meter's window too, a frame under it: the game writes it the alpha of the player's own setting
    -- (Blizzard's SetupSessionWindow, OnWindowAlphaChanged), at a login after the first fold. Kept once as it folded,
    -- it came back at full strength for the session; hidden as the frames above are, what the game asks meanwhile is
    -- what it gets back (the review of 2026-12-21).
    local w = name == "DamageMeter" and _G.DamageMeterSessionWindow1
    if type(w) ~= "table" then
        w = nil
    end
    if hide then
        wipe(keep)
        for _, part in ipairs(partsOf(name)) do
            keep[part] = true
            hideFrame(st, part, true)
        end
        for _, f in ipairs(companionsOf(name)) do
            keep[f] = true
            hideFrame(st, f, true)
        end
        if w then
            keep[w] = true
            hideFrame(st, w, true)
        end
        -- one no longer among them shown again: the typing box as a line is begun, a window undocked
        for f in pairs(st.was) do
            if not keep[f] then
                hideFrame(st, f, false)
            end
        end
    else
        for part in pairs(st.was) do
            hideFrame(st, part, false)
        end
    end
    if hide == st.hidden then
        return
    end
    st.hidden = hide
    if name ~= "DamageMeter" then
        return
    end
    if hide then
        ns.SafeCall(deafenMeter)
        if not deafTicker and C_Timer and C_Timer.NewTicker then
            deafTicker = C_Timer.NewTicker(1, ns.Guarded(deafenMeter))
        end
    else
        ns.SafeCall(hearAgain)
    end
end

-- Backdrop.lua's pieces: a skin's frame and background, without what sits on it (FlareUI's tabs and header buttons).
local BACKDROP_PIECES = { "Center", "TopEdge", "BottomEdge", "LeftEdge", "RightEdge", "TopLeftCorner", "TopRightCorner",
    "BottomLeftCorner", "BottomRightCorner" }

-- Their own frame and background, which the plate's edge replaces while it holds them.
local function ownArt(name)
    local out = {}
    local function skin(s)
        if type(s) == "table" then
            for _, key in ipairs(BACKDROP_PIECES) do
                out[#out + 1] = s[key]
            end
        end
    end
    if name == "ChatFrame1" then
        for _, f in ipairs(partsOf(name)) do
            local frameName = f.GetName and f:GetName()
            for _, key in ipairs(frameName and _G.CHAT_FRAME_TEXTURES or {}) do
                out[#out + 1] = _G[frameName .. key]
            end
            skin(f.FlareUI_Skin)
        end
    elseif name == "DamageMeter" then
        local w = _G.DamageMeterSessionWindow1
        out[#out + 1] = w and type(w.GetBackground) == "function" and w:GetBackground() or nil
        skin(w and w.FlareUI_DMSkin)
    end
    return out
end

-- Regions kept see-through, { [region] = the alpha to give back }; when Blizzard fades one in, it's noted and undone.
local veiled, veilHooked = {}, {}
local function veil(region, on)
    if type(region) ~= "table" or not region.SetAlpha then
        return
    end
    if on and veiled[region] == nil then
        veiled[region] = region:GetAlpha() or 1
        if not veilHooked[region] then
            veilHooked[region] = true
            hooksecurefunc(region, "SetAlpha", ns.Guarded(function(r, a)
                if veiled[r] ~= nil and a > 0 then
                    veiled[r] = a
                    r:SetAlpha(0)
                end
            end))
        end
        region:SetAlpha(0)
    elseif not on and veiled[region] ~= nil then
        local a = veiled[region]
        veiled[region] = nil
        region:SetAlpha(a)
    end
end

-- What folds a window: a cartouche's art with a dark well in its ring, its own colour (or neither), the arrow over
-- them; its tooltip names the window (and the chat's unread count) over what a click does.
local function makeFoldButton(toggle)
    local b = CreateFrame("Button", nil, nil)
    b:SetParent(UIParent)
    b:RegisterForClicks("LeftButtonUp")
    -- Folded, it's drawn behind the info bar (Ikar 2026-11-18: "when collapsed, can we put the cartouche behind the
    -- info bar ?"), over the plate, where the window's see-through rows over it would take its clicks: Catch, unseen,
    -- over the part of it the bar leaves, takes them for it, its scripts the cartouche's.
    local c = CreateFrame("Button", nil, nil)
    c:SetParent(UIParent)
    c:RegisterForClicks("LeftButtonUp")
    c:SetFrameStrata("HIGH")
    c:SetFrameLevel(21)
    b.Catch = c
    -- its scripts under the handlers' guard (ns.Guarded): its click redraws the plate, and takes the tooltip away (Ikar
    -- 2026-11-18: "when opening anything, the tooltip should disappear"), which said what the click was to do
    local click = ns.Guarded(function(_, ...)
        toggle(b, ...)
        if GameTooltip:GetOwner() == b then
            GameTooltip:Hide()
        end
    end)
    -- Folded, what of it lies under the bar's top fades out down to the bar's middle, under the bar's buttons, and
    -- isn't drawn under that (Ikar 2026-11-19: "the cartouche not hidden, just drawn bellow icon, but on top of the bar,
    -- feel ugly still"; 2026-11-20: "instead of hiding the bottom, make a transparency gradient, till half the info
    -- bar"): its art and its well each in two, the part over the bar whole and the part that fades (ArtFade,
    -- WellFade), on Body, within Clip.
    local clip = CreateFrame("Frame", nil, b)
    clip:SetClipsChildren(true)
    local body = CreateFrame("Frame", nil, clip)
    body:SetAllPoints(b)
    b.Clip = clip
    b.Art = body:CreateTexture(nil, "ARTWORK")
    b.ArtFade = body:CreateTexture(nil, "ARTWORK")
    b.Well = body:CreateTexture(nil, "BORDER")
    b.Well:SetTexture(ns.DISC)
    b.WellFade = body:CreateTexture(nil, "BORDER")
    b.WellFade:SetTexture(ns.DISC)
    b.Icon = body:CreateTexture(nil, "OVERLAY")
    b.Icon:SetTexture(ns.CHEVRON)
    b.Icon:SetVertexColor(ARROW_REST[1], ARROW_REST[2], ARROW_REST[3], 0.9)
    local enter = ns.Guarded(function()
        b.Icon:SetVertexColor(ARROW_HOVER[1], ARROW_HOVER[2], ARROW_HOVER[3], 1)
        GameTooltip:SetOwner(b, "ANCHOR_TOP")
        GameTooltip_SetTitle(GameTooltip, b.title or "")
        GameTooltip_AddInstructionLine(GameTooltip, b.tip or "")
        GameTooltip:Show()
    end)
    local leave = ns.Guarded(function()
        b.Icon:SetVertexColor(ARROW_REST[1], ARROW_REST[2], ARROW_REST[3], 0.9)
        if GameTooltip:GetOwner() == b then
            GameTooltip:Hide()
        end
    end)
    for _, f in ipairs({ b, c }) do
        f:SetScript("OnClick", click)
        f:SetScript("OnEnter", enter)
        f:SetScript("OnLeave", leave)
    end
    b:Hide()
    c:Hide()
    return b
end

-- One of the cartouche's textures over f, from y0 up to y1 (UIParent units; f's foot at fy), its texture's right
-- and bottom at u1, v1, in colour c: whole down to `from`, fading out from there down to `to` (fade, the other half),
-- nothing under `to`. from = to: no fade, cut there.
local function fadeDown(f, fy, tex, fade, left, width, y0, y1, u1, v1, from, to, c)
    local function v(y)
        return (y1 - y) / (y1 - y0) * v1
    end
    local cut = math.max(y0, math.min(y1, from))
    local stop = math.max(y0, math.min(y1, to))
    if y1 > cut then
        tex:ClearAllPoints()
        tex:SetPoint("BOTTOMLEFT", f, "BOTTOMLEFT", left, cut - fy)
        tex:SetSize(width, y1 - cut)
        tex:SetTexCoord(0, u1, 0, v(cut))
        tex:SetVertexColor(c[1], c[2], c[3], c[4])
        tex:Show()
    else
        tex:Hide()
    end
    if cut > stop then
        local function alpha(y)
            return c[4] * math.min(1, math.max(0, (y - to) / (from - to)))
        end
        fade:ClearAllPoints()
        fade:SetPoint("BOTTOMLEFT", f, "BOTTOMLEFT", left, stop - fy)
        fade:SetSize(width, cut - stop)
        fade:SetTexCoord(0, u1, v(cut), v(stop))
        fade:SetGradient("VERTICAL", CreateColor(c[1], c[2], c[3], alpha(stop)), CreateColor(c[1], c[2], c[3], alpha(cut)))
        fade:Show()
    else
        fade:Hide()
    end
end
local WHITE = { 1, 1, 1, 1 }

-- A cartouche (Data/Cartouches.lua) or the arrow alone over a window's span t, its ring over the window's middle: a
-- cartouche foldArtWidth of the window's width, half by default, its height and its ring as its art has them (Ikar
-- 2026-11-20, asked whether each should be half its window's width, its ring then changing from one window and one
-- art to the next: "Yes, keep the slider, but it shoudl show relative size, default to 50%"; its ring the same size on
-- every cartouche and window from 2026-11-18 until then, "Make the button the same size, allow the length to varry");
-- the arrow alone its own size at the default width, grown or shrunk as the slider is from it. Its flat line stands
-- look.rise over the middle of the plate's metal over `foot` (the window's top), so it follows the border at half its
-- width and keeps its place at any size; foldArtLift raises or sinks it. up: a click unfolds, the arrow points up. Set
-- again only when something changed.
local function placeFold(f, look, t, foot, folded, up)
    local o = ns.db.options
    local s = look.file and o.foldArtWidth / 100 * t.w / look.w or o.foldArtWidth / ns.DB.DEFAULTS.foldArtWidth
    local line = foot + ns.Border.Hug() / 2 + look.rise + o.foldArtLift
    local x, y = t.x + t.w / 2 - look.ringX * s, line - look.base * s
    f.tip = up and L.WIN_UNFOLD or L.WIN_FOLD
    local bar = ns.InfoBar.Top()
    if f:IsShown() and f._look == look and f._s == s and f._x == x and f._y == y and f._folded == folded
        and f._up == up and f._bar == bar then
        return
    end
    f._look, f._s, f._x, f._y, f._folded, f._up, f._bar = look, s, x, y, folded, up, bar
    f:SetSize(look.w * s, look.h * s)
    f:ClearAllPoints()
    f:SetPoint("BOTTOMLEFT", UIParent, "BOTTOMLEFT", x, y)
    local cx, cy = look.ringX * s, -look.ringY * s
    -- folded, whole down to the bar's top, faded out down to its middle; open, whole
    local top, mid = y + look.h * s, bar / 2
    local from, to = folded and bar or y, folded and mid or y
    for _, t in ipairs({ f.Art, f.ArtFade, f.Well, f.WellFade }) do
        t:Hide()
    end
    if look.file then
        -- drawn smaller than its texture wherever a UIParent unit is less than its texels (a small size, a low
        -- screen, a small UI scale): filtered as Blizzard's own scaled map art is, so its thin lines don't break up
        f.Art:SetTexture(look.file, nil, nil, "TRILINEAR")
        f.ArtFade:SetTexture(look.file, nil, nil, "TRILINEAR")
        fadeDown(f, y, f.Art, f.ArtFade, 0, look.w * s, y, top, look.right, look.bottom, from, to, WHITE)
        local r = look.ringR * s
        fadeDown(f, y, f.Well, f.WellFade, cx - r, 2 * r, top + cy - r, top + cy + r, 1, 1, from, to, look.well)
    end
    local across = (look.ringR and ARROW * 2 * look.ringR or look.w) * s
    f.Icon:SetSize(across, across)
    f.Icon:ClearAllPoints()
    f.Icon:SetPoint("CENTER", f, "TOPLEFT", cx, cy)
    f.Icon:SetRotation(up and math.pi or 0)
    -- folded, behind the info bar's buttons (LOW) and over the plate (BACKGROUND, its border's frames a level or two
    -- up), faded out down to the bar's middle and cut there, its clicks taken over the window's see-through rows by
    -- Catch where the bar leaves it, the bar's buttons under the rest; open, over the window, whole
    local c = f.Catch
    f:SetFrameStrata(folded and "BACKGROUND" or "MEDIUM")
    f:SetFrameLevel(folded and FOLDED_LEVEL or 40)
    f:EnableMouse(not folded)
    local bottom = folded and math.max(y, bar) or y
    f.Clip:ClearAllPoints()
    f.Clip:SetPoint("TOPLEFT", f, "TOPLEFT", 0, 0)
    f.Clip:SetSize(look.w * s, math.max(top - math.max(y, to), 0))
    if folded and top > bottom then
        c:ClearAllPoints()
        c:SetPoint("BOTTOMLEFT", UIParent, "BOTTOMLEFT", x, bottom)
        c:SetSize(look.w * s, top - bottom)
        c:Show()
    else
        c:Hide()
    end
    f:Show()
end

local function ensureUI(name)
    local st = state[name] or {}
    state[name] = st
    if not st.fold then
        st.fold = makeFoldButton(function()
            Windows.Toggle(name)
        end)
    end
    return st
end

-- A window's place on the plate as far as its fold went: none once folded (it leaves the plate); while it folds, its
-- top comes down to under the plate's foot, its place sinking into the plate.
function Windows.AdjustSpan(name, x, y, w, h, footTop)
    if not SPECS[name] then
        return x, y, w, h
    end
    local p = progress(name)
    if p >= 1 then
        return nil
    elseif p > 0 then
        local top = y + h + (footTop - ns.Border.Hug() - y - h) * p
        local bottom = math.min(y, top - 1)
        return x, bottom, w, top - bottom
    end
    return x, y, w, h
end

-- ---------- Folding animated (Ikar 2026-11-15: "no fading, I want folding") ----------

local driver
-- Each fold on: the share of its time where it stands (ease's inverse), on by `elapsed`, and where that puts it.
local function step(_, elapsed)
    local moving = false
    for _, st in pairs(state) do
        if st.p and st.target and st.p ~= st.target then
            local folding = st.p < st.target
            local gone = folding and st.p or 1 - st.p
            local u = timeShare(gone) + (elapsed or 0) / (folding and FOLD_TIME or UNFOLD_TIME)
            if u >= 1 - 1e-6 then
                st.p = st.target
            else
                gone = ease(u)
                st.p = folding and gone or 1 - gone
            end
            moving = moving or st.p ~= st.target
        end
    end
    if not moving then
        driver:SetScript("OnUpdate", nil)
    end
    -- every frame fast, the last one in full
    ns.Plate.Redraw(moving)
end
Windows.Step = step

-- An error while a fold was on its way: each fold where it was going, at once, and the plate drawn in full.
local function settle()
    for _, st in pairs(state) do
        if st.target then
            st.p = st.target
        end
    end
    ns.Plate.Request()
end

-- Before each layout: a window whose fold changed sets off, animated if it stands on the plate, else is there at once.
function Windows.Begin()
    local o = ns.db.options
    -- (the chat no longer folded, whatever unfolded it: nothing shows it for a message)
    if called and not o.chatFolded then
        uncall()
    end
    for name in pairs(SPECS) do
        local st = state[name] or {}
        state[name] = st
        local target = isFolded(name) and 1 or 0
        -- the chat shown, by a click, by typing or for a message: its lines seen, none left to count
        if name == "ChatFrame1" and target == 0 then
            unread = 0
        end
        if st.target ~= target then
            local animate = st.target ~= nil and st.onPlate and o.windowFold and o.foldAnim
                and not Frames.IsEditing()
            st.target = target
            if animate then
                driver = driver or CreateFrame("Frame")
                ns.EveryFrame(driver, step, settle)
            else
                st.p = target
            end
        end
    end
end

function Windows.Animating()
    return driver ~= nil and driver:GetScript("OnUpdate") ~= nil
end

-- For the plate: how dark a window's place is now with the darkening blind (Ikar 2026-11-15, the accordion gone; the
-- only fold animated since 2026-11-18), as far as it went, 0 to 1; else nil.
function Windows.Shading(name)
    local st = state[name]
    if st and st.p and st.p > 0 and st.p < 1 and ns.db.options.foldAnim then
        return st.p
    end
end

local function takenOf(art, name)
    for _, f in ipairs(art.taken) do
        if f.key == name then
            return f
        end
    end
end

-- The plate's top over x, as drawn.
local function plateTop(art, x)
    for _, s in ipairs(art.segs) do
        if s.x0 <= x and s.x1 >= x then
            return s.top
        end
    end
    return art.T
end

local function title(name)
    local label = L[SPECS[name].titleKey]
    if name == "ChatFrame1" and unread > 0 then
        return string.format("%s (%d)", label, unread)
    end
    return label
end

-- Syncs the cartouches or arrows once the plate knows which frames it took; while live (fast), what didn't change is
-- left: a window's own art is looked for again on a full redraw only.
function Windows.Sync(art, fast)
    local o = ns.db.options
    local look = ns.CARTOUCHES[o.foldArt] or ARROW_ALONE
    for name, spec in pairs(SPECS) do
        local st = ensureUI(name)
        -- where the plate holds it whole (art.held), and its place there as far as its fold went (art.taken)
        local held = art.held and art.held[name]
        local t = takenOf(art, name) or held
        st.onPlate = held ~= nil
        -- the window goes as its fold starts and comes back as its place is all but whole again
        local away = (st.target or progress(name)) == 1
        local hidden = held ~= nil and (away or progress(name) > SHOW_AT)
        if not (fast and hidden == st.hidden) then
            setHiddenVisual(name, hidden)
        end
        local veiled = held ~= nil and o.plate
        if not (fast and veiled == st.veiled) then
            st.veiled = veiled
            for _, region in ipairs(ownArt(name)) do
                veil(region, veiled)
            end
        end
        local f = st.fold
        f.title = title(name)
        if hidden then
            -- alone on the plate, where its metal lies under the window's middle: on its place's top while it moves
            local foot = math.max(plateTop(art, t.x + t.w / 2) - ns.Border.Hug(), art.T)
            placeFold(f, look, t, foot, true, away)
        elseif t and o.windowFold then
            -- in Edit Mode too, its click as saved
            placeFold(f, look, t, t.y + t.h, false, Frames.IsEditing() and o[spec.option])
        else
            f:Hide()
            f.Catch:Hide()
        end
    end
end

-- ---------- The folded chat shown for a message ----------
-- Ikar 2026-12-01: "can we make the chat panel auto expand on whispers ? Yells ? Something else ? Separating npc from
-- player yells ?", then: "let's have option, first, by type, then, for each type "including NCP", and "Only when your
-- are trigger words" one list of trigger words, by default your first and last name, list always case insensitive,
-- user may add." A message of a kind that is on (Core/DB.lua's CHAT_KINDS; a creature's where the kind takes them;
-- one holding a trigger word where the kind asks for one) shows the folded chat as typing does, for chatShowTime
-- seconds after the last such message, in a fight as out of one; its arrow folds it back before that. Not for a line
-- of the player's own, nor for a kind none of the chat's windows shows, nor for one the game itself keeps out of the
-- chat. The settings are the account's, the trigger words each character's own ("Make the settings common across
-- character, but trigger words per character"). An emote asks to be aimed at you instead of a trigger word.
-- A message come for a docked window whose tab isn't the one picked shows the chat on the tab picked: no tab is
-- picked for the player ("no switching tabs").

local function trim(s)
    return (s:gsub("^[ \t\r\n]+", ""):gsub("[ \t\r\n]+$", ""))
end

-- A text as its words alone, without capitals or accents (ns.Fold), a space before and after each: « Tu viens,
-- Ikar ? » is " tu viens ikar ". What a link, a colour or a picture hides goes first (a link's own words stay); the
-- signs made of several bytes (the no-break spaces, « », ’, …) count as the spaces they stand for. A letter is told
-- by its bytes: %a and %s follow the C library's locale, which knows no accent, or takes half of one for a space.
local function wordsOf(text)
    text = text:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|cn[^:|]*:", ""):gsub("|H.-|h", ""):gsub("|[TAK].-|[tak]", "")
        :gsub("|[hrn]", " "):gsub("\194[\160-\191]", " "):gsub("\226\128[\128-\191]", " ")
    text = ns.Fold(text):gsub("[^0-9a-z\128-\255]+", " ")
    return " " .. text:match("^ ?(.-) ?$") .. " "
end
local NO_WORD = wordsOf("")

-- The character's own first name and surname, as the game gives them (its NameUtil: a unit's name, then its surname;
-- both in the name where names are unique by region, cut there at the game's own separator): the name as it is
-- written by others, not as the game may show it instead.
local function ownNames()
    local name, surname = ns.Plain(UnitNameUnmodified("player"))
    if type(name) ~= "string" then
        return nil
    end
    local consts = Constants and Constants.CharacterNameSeparatorConsts
    local sep = consts and consts.CHARACTERNAME_SURNAME_SEPARATOR
    if type(sep) == "string" and sep ~= "" then
        local at = name:find(sep, 1, true)
        if at and at > 1 and at + #sep <= #name then
            return name:sub(1, at - 1), name:sub(at + #sep)
        end
    end
    return name, type(surname) == "string" and surname ~= "" and surname or nil
end

-- A list as typed: its words, each once whatever its capitals, in their order, with nothing but spaces round them.
local function parse(text)
    local list, seen = {}, {}
    for word in tostring(text or ""):gmatch("[^,;\n]+") do
        word = trim(word)
        local key = wordsOf(word)
        if key ~= NO_WORD and not seen[key] then
            seen[key] = true
            list[#list + 1] = word
        end
    end
    return list
end

-- Whose the words are (Ikar 2026-12-01: "trigger words per character"): the character's.
local function wordsKey()
    return ns.CharKey()
end

-- The character's trigger words as it has them: its own list, or, while it has none, its first name and surname ("by
-- default your first and last name").
local function savedWords()
    local saved = ns.db.chatWords[wordsKey()]
    if type(saved) == "string" then
        return saved
    end
    local first, last = ownNames()
    return first and (last and first .. ", " .. last or first) or ""
end
function Windows.Words()
    return parse(savedWords())
end

-- The list as the character's own, commas between its words, each once; what is over the bytes it holds left out by
-- whole words. Its names are words as any other: taken out, they are gone for this character alone.
function Windows.SetWords(text)
    local kept = parse(text)
    while #kept > 0 and #table.concat(kept, ", ") > ns.DB.WORDS_BYTES do
        kept[#kept] = nil
    end
    ns.db.chatWords[wordsKey()] = table.concat(kept, ", ")
end

-- The words as a message's are compared with, each as wordsOf leaves it: made again when the character's list changed.
local compiled, compiledFrom
local function triggers()
    local from = savedWords()
    if from ~= compiledFrom then
        compiled, compiledFrom = {}, from
        for _, word in ipairs(parse(from)) do
            compiled[#compiled + 1] = wordsOf(word)
        end
    end
    return compiled
end

-- A message holds one of the trigger words: whole, or its words in a row, whatever the capitals and the accents. A
-- word in letters ns.Fold knows no capital of (another alphabet's) is compared by the game's own comparison, which
-- does. Of a text the game hides from addons nothing can be told: none.
local function holdsWord(text)
    text = ns.Plain(text)
    if not text then
        return false
    end
    local words = triggers()
    if #words == 0 then
        return false
    end
    local said = wordsOf(text)
    for i = 1, #words do
        if said:find(words[i], 1, true) then
            return true
        end
    end
    if strcmputf8i then
        for i = 1, #words do
            local word = words[i]:sub(2, -2)
            if word:find("[\128-\255]") and not word:find(" ", 1, true) then
                for other in said:gmatch("[^ ]+") do
                    if #other == #word and strcmputf8i(other, word) == 0 then
                        return true
                    end
                end
            end
        end
    end
    return false
end

-- One of the chat's windows shows messages of this event: it listens to it, as the game has each window do for the
-- kinds ticked in its own settings (ChatFrameMixin's RegisterForMessages); a channel's, where the channel is among
-- the window's (every window listens to the channels' event), by its zone or its name as the game tells them.
local function listens(event, zone, channel)
    local parts = partsOf("ChatFrame1")
    for i = 1, #parts do
        local f = parts[i]
        if type(f.IsEventRegistered) == "function" and f:IsEventRegistered(event) then
            local names = event == "CHAT_MSG_CHANNEL" and f.channelList
            if type(names) ~= "table" then
                return true
            end
            local zones = type(f.zoneChannelList) == "table" and f.zoneChannelList or nil
            for index, name in pairs(names) do
                if type(zone) == "number" and zone > 0 and zones and zones[index] == zone
                    or type(channel) == "string" and type(name) == "string" and ns.Fold(name) == ns.Fold(channel) then
                    return true
                end
            end
        end
    end
    return false
end

-- An emote aimed at the character: the name the game gives as its second (the emote's target where two are in it, a
-- boss's target, the player an NPC's emote answers) starts with the character's first name, whatever follows it
-- (« Ikar », « Ikar-Royaume », « Ikar Rahl »), whatever its capitals. A free emote (/e) has none but its sender: never.
local function aimedAtYou(target)
    target = ns.Plain(target)
    if not target or target == "" then
        return false
    end
    local first = ownNames()
    if not first then
        return false
    end
    local mine = wordsOf(first)
    return wordsOf(target):sub(1, #mine) == mine
end

-- A text emote aimed at the character, told by its sentence (Ikar 2026-12-01, in game: "emote I am targeted do not
-- open the chat"; its second name came empty, « Lilium Rahl vous fait signe. » from « Lilium Rahl »): the sender's
-- name in it put back as the game's %s, one of the game's sentences of an emote aimed at you (Data/Emotes.lua, the
-- client's language). The sender's name as the game gives it, or without its realm where the sentence has none.
local function saysAtYou(text, sender)
    text, sender = ns.Plain(text), ns.Plain(sender)
    local sentences = ns.EMOTES_AT_YOU
    if not (text and sender and sentences) or sender == "" then
        return false
    end
    local at = text:find(sender, 1, true)
    if not at then
        sender = sender:match("^[^%-]+")
        at = sender and text:find(sender, 1, true)
        if not at then
            return false
        end
    end
    return sentences[text:sub(1, at - 1) .. "%s" .. text:sub(at + #sender)] == true
end

-- How long after the player sent a line a message of the player's whose sender the game hides is taken for it.
local SENT_GRACE = 2

-- A player's line that is the character's own: its sender's GUID the character's.
local function ownLine(guid, hiddenSender)
    if guid ~= nil and guid == ns.Plain(UnitGUID("player")) then
        return true
    end
    -- the sender hidden by the game (a fight's lockdown): nothing tells the player's own line from another's, so
    -- one come just after the player sent a line is taken for it; a sender that never came isn't a hidden one
    if hiddenSender and GetTime() - sentAt < SENT_GRACE then
        return true
    end
    return false
end

-- A message shows the folded chat: its kind on, a creature's where the kind takes them and no line of the player's
-- own, shown by one of the chat's windows (not one the game keeps out of the chat, for the black bars of a scene),
-- and holding a trigger word where the kind asks for one, an emote aimed at the character where it asks for that.
-- Its values are plain ones (heard), nil where the game hid one; hiddenSender, whether it hid the sender's GUID.
local function opens(event, text, sender, zone, channel, guid, target, letterbox, hiddenSender)
    local o, kind = ns.db.options, KIND_OF[event]
    if not kind or not o[kind.show] or letterbox == true then
        return false
    end
    if FROM_CREATURE[event] then
        if not o[kind.showNpc] then
            return false
        end
    elseif ownLine(guid, hiddenSender) then
        return false
    end
    if not listens(event, zone, channel) then
        return false
    end
    if not o[kind.showWord] then
        return true
    end
    if kind.target then
        return aimedAtYou(target) or event == "CHAT_MSG_TEXT_EMOTE" and saysAtYou(text, sender)
    end
    return holdsWord(text)
end

-- A line the folded chat counts as unread: another's, and one the chat shows. None of the player's own, none the
-- game keeps out of the chat, none of a kind no window of the chat shows: each was counted, the count rising as the
-- player wrote and for lines shown nowhere (the review of 2026-12-21).
local function unreadLine(event, zone, channel, guid, letterbox, hiddenSender)
    if letterbox == true or not FROM_CREATURE[event] and ownLine(guid, hiddenSender) then
        return false
    end
    return listens(event, zone, channel)
end

-- The pointer on the chat, any window docked with it: it is being read.
local function overChat()
    local parts = partsOf("ChatFrame1")
    for i = 1, #parts do
        local f = parts[i]
        if f.IsMouseOver and f:IsMouseOver() then
            return true
        end
    end
    return false
end

-- The time over: folded back, unless the pointer is on the chat or a line is being typed in it, asked again a second
-- on then.
local callOver
callOver = ns.Guarded(function()
    callTimer = nil
    if not called then
        return
    end
    if overChat() or typing then
        callTimer = C_Timer.NewTicker(1, callOver, 1)
        return
    end
    called = false
    ns.Plate.Request()
end)

-- The folded chat shown for a message, its time counted from this one: chatShowTime seconds, or until its arrow
-- folds it back (the slider's top, « Jamais »).
local function call()
    if callTimer then
        callTimer:Cancel()
        callTimer = nil
    end
    local seconds = ns.db.options.chatShowTime
    if seconds < ns.DB.CHAT_SHOW_FOREVER then
        callTimer = C_Timer.NewTicker(seconds, callOver, 1)
    end
    if not called then
        called = true
        ns.Plate.Request()
    end
end

-- A message come: the folded chat shown for it, or counted (a message's values: its text, its sender's name, two
-- others, its second name, another, its zone channel, its channel's number and name, two more, its sender's GUID,
-- three more, whether the game keeps it for a scene's black bars). They come as the game sent them (ns.OnRaw), any
-- of them hidden: whether the sender is, is asked first, then every one is made plain, nil in place of a hidden one,
-- before anything else reads it. A hidden value compared, even with nil or true, is an error in game, and the
-- offline game can't raise it (its Lua asks no value how it compares with nil): the static check `raw` holds this.
local function heard(event, text, sender, _, _, target, _, zone, _, channel, _, _, guid, _, _, _, letterbox)
    local o = ns.db and ns.db.options
    if not o or not o.chatFolded or not o.windowFold or Frames.IsEditing() then
        return
    end
    local hiddenSender = issecretvalue ~= nil and issecretvalue(guid) or false
    text, sender, target, zone = ns.Plain(text, sender, target, zone)
    channel, guid, letterbox = ns.Plain(channel, guid, letterbox)
    if opens(event, text, sender, zone, channel, guid, target, letterbox, hiddenSender) then
        call()
    elseif COUNTED[event] and isFolded("ChatFrame1")
        and unreadLine(event, zone, channel, guid, letterbox, hiddenSender) then
        unread = unread + 1
        local st = state.ChatFrame1
        if st and st.fold then
            st.fold.title = title("ChatFrame1")
        end
    end
end

function Windows.Toggle(name)
    local spec = SPECS[name]
    if spec then
        local o = ns.db.options
        if name == "ChatFrame1" and called and o.chatFolded and not (o.chatPeekOnType and typing) then
            -- shown for a message, its arrow saying « Replier la fenêtre »: folded back, still the player's folded chat
            uncall()
            ns.Plate.Redraw()
            ns.PlaySoundOf(ns.FOLD_SOUNDS, o.foldSound, false)
            return
        end
        o[spec.option] = not o[spec.option]
        if name == "ChatFrame1" then
            uncall()
            if not o.chatFolded then
                unread = 0
            end
        end
        ns.Plate.Redraw()
        ns.PlaySoundOf(ns.FOLD_SOUNDS, o.foldSound, not o[spec.option])
    end
end

function Windows.Cartouche(name)
    return state[name] and state[name].fold
end

function Windows.Start()
    -- every kind's messages, the players' then the creatures' (the counted ones are among the players'), as the game
    -- sent them: a sender it hid isn't one that never came (heard, which makes every value plain first)
    for _, kind in ipairs(ns.DB.CHAT_KINDS) do
        for _, event in ipairs(kind.events) do
            ns.OnRaw(event, heard)
        end
        for _, event in ipairs(kind.creatures or {}) do
            ns.OnRaw(event, heard)
        end
    end
    ns.On("PLAYER_REGEN_DISABLED", function()
        inCombat = true
        if ns.db and ns.db.options.meterFolded and ns.db.options.meterUnfoldCombat then
            ns.Plate.Request()
        end
    end)
    ns.On("PLAYER_REGEN_ENABLED", function()
        inCombat = false
        if ns.db and ns.db.options.meterFolded and ns.db.options.meterUnfoldCombat then
            ns.Plate.Request()
        end
    end)
    -- Typing: the chat's own box, and with the chat style « messagerie instantanée » (the game's chatStyle "im") the
    -- box of each window docked with it, where a line is typed then (the review of 2026-11-18: only the first was
    -- heard, so with another tab picked the folded chat stayed folded; to see in game). A window that stands apart
    -- from the chat isn't the chat's.
    local function typed(index, on)
        local frame, dock = _G["ChatFrame" .. index], _G.GENERAL_CHAT_DOCK
        local docked = index == 1
        for _, f in ipairs(not docked and type(dock) == "table" and type(dock.DOCKED_CHAT_FRAMES) == "table"
            and dock.DOCKED_CHAT_FRAMES or {}) do
            docked = docked or f == frame
        end
        if not docked then
            return
        end
        typing = on
        if not on then
            sentAt = GetTime()
        end
        -- folded, the typing boxes show while a line is typed, whether typing unfolds the chat or not
        if state.ChatFrame1 and state.ChatFrame1.hidden then
            setHiddenVisual("ChatFrame1", true)
        end
        if ns.db and ns.db.options.chatFolded and ns.db.options.chatPeekOnType then
            ns.Plate.Request()
        end
    end
    for index = 1, type(NUM_CHAT_WINDOWS) == "number" and NUM_CHAT_WINDOWS or 10 do
        local eb = _G["ChatFrame" .. index .. "EditBox"]
        if type(eb) == "table" and eb.HookScript then
            eb:HookScript("OnEditFocusGained", ns.Guarded(function()
                typed(index, true)
            end))
            eb:HookScript("OnEditFocusLost", ns.Guarded(function()
                typed(index, false)
            end))
        end
    end
end