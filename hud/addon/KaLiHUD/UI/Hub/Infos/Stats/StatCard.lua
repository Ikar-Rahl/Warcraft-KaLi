-- The attributes' card (Ikar 2026-11-19: "make a custom 3 panel, left the input, center the value, description, tips,
-- and right effects", then of three sketches "One card, but enhance it", and of the cards "Go with card 1"): on
-- hover, in place of the game's tooltip, one plate in the HUD's own border and floor, as a folder's list. Its head the
-- name and the value, large; under it up to three columns, where the value comes from, what there is to know of it,
-- what it gives, a column with nothing to say left out; its foot the hints. It draws what it's handed
-- (UI/Hub/Infos/Stats/ works it out) and takes no click: it stands over nothing the pointer is on.
-- A left click on an attribute keeps its card open (Ikar 2026-11-19: "do 10, 1, 2 […]", a card that stays open and
-- follows; of how it shuts, "just keep the cross, and escape should close it too"): drawn the same, over the game's
-- windows and the folders' lists and under its tooltips, until its cross, Escape or a click on the attribute again,
-- as one of the game's own windows; a drag moves it. Several at once, one a value (Ikar 2026-11-23: "when clicking
-- againt on a stat, it shoudl close the popup, and when clickinkg, it should show it on top of the stat menu. Also add
-- a possibility to add multiple (stacking bottom uo, left to right, then right to left"): each opens at the first free
-- place over the list it was clicked in (place). On one kept open, a source's row shows the game's own tooltip of what
-- it names, or how the card works its figure out (Ikar 2026-11-23: "On hover, we shoudl show the item/spell/talent
-- tooltip").
local _, ns = ...

local Infos = ns.Infos
local max = math.max

local Card = {}
ns.StatCard = Card

local GOLD, GREY, WHITE = Infos.GOLD, Infos.GREY, Infos.WHITE
-- What would be, the game's darker blue (Would.lua's WOULD_HEX).
local WOULD = { 0, 0x91 / 255, 0xf2 / 255 }
-- The target's row's mark (AttackTables.lua's bars): the game's crosshair (Ikar 2026-12-02, "use the crosshair"; the ◎
-- of the sketch isn't in the game's font, an empty box in his screenshot). Its art fills a quarter of its square, the
-- top left (texels 4 to 70 of 128): drawn in a line of text, it came out half its size and up to the left ("too small
-- and off center"), so a texture of its own, its drawn part alone (Buttons' ART), the row's height less two, on the
-- numerals' left edge, the row's middle. Its own yellow, the numerals' gold (a gold tint over it had made it orange);
-- in the blue where what is under the pointer would change the row, as theirs, greyed then tinted (a tint alone over
-- its yellow would come out green).
local TARGET_ATLAS, TARGET_SIZE = "TargetCrosshairs", 14
-- The columns' titles and a group's name: the plate's bronze, lighter.
local LABEL = { 0.79, 0.64, 0.35 }
Card.LABEL = LABEL
-- From the plate's metal to what it holds, between columns, between a row and the next, a group's rows in from it;
-- each column's width, between a row's name and its figure; in the head, from the name to what follows it.
local PAD, GAP, ROW, INDENT, FIGURE_GAP, HEAD_GAP = 10, 18, 2, 10, 12, 16
local WIDTHS = { sources = 250, about = 220, effects = 220 }
-- The sources' column as it is, and what it takes more when a row holds two figures (what would be beside what is:
-- CardShow.lua's data.wide).
local SOURCES, WIDER = WIDTHS.sources, 80
local ABOUT, EFFECTS = WIDTHS.about, WIDTHS.effects
-- A table's column a state (the regenerations': Regen.lua's RegenTable, data.columns), and what it takes more beside
-- what would be.
local CELL, CELL_WIDER = 74, 40
local ORDER = { "sources", "about", "effects" }
-- Where the value comes from and what it gives, each a soft light along the card's border beside its column, fading
-- in: green the first, blue the second (Ikar 2026-11-20: "a border color glow for input and output ? like green for
-- inputs, purple for outputs ? A hint, not too strong", then "switch purple to blue"). Its width, and each one's
-- colour at the border.
local GLOW_WIDTH = 36
local GLOWS = { sources = { 0.30, 0.85, 0.40, 0.22 }, effects = { 0.30, 0.55, 1.00, 0.22 } }
-- Between two of the foot's hints on its one line.
local BETWEEN = "   ·   "
-- The attack tables' cards (AttackTables.lua's): « À savoir » wider for its bars, « Effets » narrower for its figures.
local ROLL_WIDTHS = { about = 400, effects = 170 }

-- The attack tables' outcomes, each its colour on every card (Ikar 2026-11-29: "cold color for negative output, warmer
-- for positive, not too bright, the saturation was good"; 2026-11-30, of the sketch: "good, but keep hit neutral white
-- / pearl / soft yellow"): what the enemy takes off the blow cold, iron for what never lands (missed, dodged, parried),
-- verdigris for what lands less (glancing); what lands pearl, its crits gold, the crushing blows the enemies' red. A
-- blocked blow a light green by the hit's pearl (Ikar 2026-12-02: "bloquer color are a bit too clsoe to erafler, can
-- you go for a light green ? close to the white of toucher"; it had been the glancing's verdigris, darker): the
-- lightest that stays apart from the pearl after it and from the parry's light blue before it (the blows taken have
-- no glancing between them). Each told from its neighbours by eye and by the colour-blind (the dataviz validator: 16 at least between
-- neighbours, 13 for the colour-blind), none the hue of an item's quality (Ikar the same day, of an orange: "le
-- erafler couleur legendaire parrait bizzard"). Each with the ink that reads best on it.
local function hex(h, ink)
    return { tonumber(h:sub(1, 2), 16) / 255, tonumber(h:sub(3, 4), 16) / 255, tonumber(h:sub(5, 6), 16) / 255,
        ink = ink and { 1, 1, 1 } or { 0, 0, 0 } }
end
local ROLL_COLORS = {
    miss = hex("424850", true), dodge = hex("647d97"), parry = hex("8eafcc"), glance = hex("319287"),
    block = hex("a2c96f"), hit = hex("ebe4cc"), crit = hex("e4b816"), crush = hex("be2323", true),
}
-- A bar's row: its numeral, whom it is against, between them and the bar, the bar's height, the row's asterisk after
-- it, between two outcomes (the floor showing through, the dataviz skill's two points), between rows; a legend's swatch
-- and what follows each word; the row's rating after the bar (« 104,5 % », what a blow comes to on average).
local BAR = { numeral = 18, label = 92, gap = 6, height = 16, ask = 12, between = 2, row = 5, swatch = 10,
    word = 12, rating = 46 }

-- The card being drawn: the hover's, or one of those kept open, by their value's key (`spare` those shut, a frame
-- never going, the first made taken first; `latest` the one opened last).
local frame
local hover
local pins, spare, made, latest = {}, {}, 0, nil
local PINNED = "KaLiHUDStatCardPinned"
-- Between two cards kept open, and from what they stack over.
local STACK_GAP = 4

local function build(name)
    local f = CreateFrame("Frame", name, UIParent)
    f:Hide()
    f:SetFrameStrata("TOOLTIP")
    f:SetClampedToScreen(true)
    ns.Border.Attach(f, { level = 1 })
    -- its floor the info bar's carved channel's, as a folder's list's (UI/Hub/Folders.lua)
    local c = ns.Plate.CHANNEL
    f.Floor = f:CreateTexture(nil, "BACKGROUND", nil, -6)
    f.Floor:SetColorTexture(c[1], c[2], c[3], c[4])
    f.Floor:SetAllPoints(f.KaLiBorder.Bg)
    f.texts, f.rules, f.used, f.usedRules = {}, {}, 0, 0
    f.tips, f.usedTips = {}, 0
    -- (the bars' blocks of colour and their rows' hovers)
    f.blocks, f.usedBlocks, f.barTips, f.usedBarTips = {}, 0, {}, 0
    f.Glows = {}
    for key, c in pairs(GLOWS) do
        local g = f:CreateTexture(nil, "BACKGROUND", nil, -5)
        g:SetColorTexture(1, 1, 1, 1)
        g:SetBlendMode("ADD")
        local lit, clear = CreateColor(c[1], c[2], c[3], c[4]), CreateColor(c[1], c[2], c[3], 0)
        if key == "sources" then
            g:SetGradient("HORIZONTAL", lit, clear)
        else
            g:SetGradient("HORIZONTAL", clear, lit)
        end
        g:Hide()
        f.Glows[key] = g
    end
    return f
end

-- (what an asterisk says, its panel and whether it is kept: far below)
local askOf, showAsk, hideAsk
local panel, panelKept = nil, false

-- Beside a card, for what shows next to it (a row's tooltip, a bar's, a question's panel): on its right where there is
-- more room there, else on its left; the other side than its question's panel kept open beside it, which a tooltip
-- would cover.
local function besideRight(f)
    if panel and panelKept and panel.card == f and panel:IsShown() then
        return not panel.onRight
    end
    local left, right = ns.Plain(f:GetLeft()) or 0, ns.Plain(f:GetRight()) or 0
    return UIParent:GetWidth() - right >= left
end

-- A card kept open: the game's own cross on its corner, shut by it or by Escape (the game hides the windows of
-- UISpecialFrames), which tells whoever keeps it (OnUnpin, with its value's key); moved by a drag. One strata over the
-- folders' lists (HIGH, UI/Hub/Folders.lua), the one it was opened from among them, and under the tooltips. Each of
-- its asterisks a link to its question (askOf): its hover shows the question's panel, a click keeps it.
local function buildPinned()
    made = made + 1
    local f = build(made == 1 and PINNED or (PINNED .. made))
    f.index = made
    f:SetFrameStrata("DIALOG")
    f:EnableMouse(true)
    f:SetMovable(true)
    f:RegisterForDrag("LeftButton")
    f:SetScript("OnDragStart", ns.Guarded(function(self)
        self:StartMoving()
    end))
    f:SetScript("OnDragStop", ns.Guarded(function(self)
        self:StopMovingOrSizing()
        -- (where it stands now, for the next one's place)
        local left, bottom = ns.Plain(self:GetLeft()), ns.Plain(self:GetBottom())
        if left and bottom then
            self.at = { left, bottom }
        end
    end))
    f.Close = CreateFrame("Button", nil, f, "UIPanelCloseButton")
    f.Close:SetSize(22, 22)
    f.Close:SetPoint("CENTER", f, "TOPRIGHT", -3, -3)
    f.Close:SetScript("OnClick", ns.Guarded(function()
        f:Hide()
    end))
    f:SetHyperlinksEnabled(true)
    f:SetScript("OnHyperlinkEnter", ns.Guarded(function(self, link)
        local q = askOf(self, link)
        if q then
            showAsk(self, q, false)
        end
    end))
    f:SetScript("OnHyperlinkLeave", ns.Guarded(function(self)
        hideAsk(self, false)
    end))
    f:SetScript("OnHyperlinkClick", ns.Guarded(function(self, link)
        local q = askOf(self, link)
        if q then
            showAsk(self, q, true)
        end
    end))
    -- (hidden itself: the game also tells a frame it hides when the whole interface does, Alt+Z, and the card is
    -- there again after it)
    f:SetScript("OnHide", ns.Guarded(function()
        hideAsk(f, true)
        if f:IsShown() then
            return
        end
        local key = f.key
        if key ~= nil and pins[key] == f then
            pins[key] = nil
            spare[#spare + 1] = f
        end
        f.key = nil
        if Card.OnUnpin and key ~= nil then
            Card.OnUnpin(key)
        end
    end))
    tinsert(UISpecialFrames, f:GetName())
    return f
end

-- A frame's edges in UIParent's units, left, bottom, right, top; nil while it has none.
local function edges(r)
    local own, theirs = ns.Plain(r:GetEffectiveScale()), ns.Plain(UIParent:GetEffectiveScale())
    local l, b, w, h = ns.Plain(r:GetLeft()), ns.Plain(r:GetBottom()), ns.Plain(r:GetWidth()), ns.Plain(r:GetHeight())
    if not (l and b and w and h and own and theirs and theirs > 0) then
        return nil
    end
    local s = own / theirs
    return { l * s, b * s, (l + w) * s, (b + h) * s }
end

-- Where a card kept open opens: over the folder's list it was clicked in, else over its element; the first place up
-- from there that neither that list nor another card kept open covers, then the column right of those, then left of
-- them, as far as the screen goes; over the list, as the first, where none is left. Held there, not following the
-- owner (a folder's list shuts, its buttons are laid out again); one shut leaves its place, the others staying put.
-- Each card's place is the one it was given or dragged to (`at`, its bottom left in UIParent's units).
local function boxOf(card)
    if card.at then
        return { card.at[1], card.at[2], card.at[1] + card:GetWidth(), card.at[2] + card:GetHeight() }
    end
    return edges(card)
end
local function place(f, owner)
    local under = owner and owner ~= UIParent and (ns.Folders.ListOf and ns.Folders.ListOf(owner) or owner) or nil
    local w, h = f:GetWidth(), f:GetHeight()
    local sw, sh = UIParent:GetWidth(), UIParent:GetHeight()
    -- (no element to stand over: from the middle of the screen, a third of the way up)
    local from = under and edges(under) or { (sw - w) / 2, sh / 3, (sw - w) / 2, sh / 3 }
    f:ClearAllPoints()
    local taken = { from }
    for _, other in pairs(pins) do
        local box = other ~= f and other:IsShown() and boxOf(other)
        if box then
            taken[#taken + 1] = box
        end
    end
    local x0 = math.max(0, math.min(from[1], sw - w))
    local xs, rights, lefts, ys = { x0 }, {}, {}, { from[4] + STACK_GAP }
    for _, box in ipairs(taken) do
        if box[3] + STACK_GAP > x0 then
            rights[#rights + 1] = box[3] + STACK_GAP
        end
        if box[1] - STACK_GAP - w < x0 then
            lefts[#lefts + 1] = box[1] - STACK_GAP - w
        end
        ys[#ys + 1] = box[2]
        ys[#ys + 1] = box[4] + STACK_GAP
    end
    table.sort(rights)
    table.sort(lefts, function(a, b) return a > b end)
    table.sort(ys)
    for _, x in ipairs(rights) do
        xs[#xs + 1] = x
    end
    for _, x in ipairs(lefts) do
        xs[#xs + 1] = x
    end
    local function free(x, y)
        if x < 0 or y < 0 or x + w > sw or y + h > sh then
            return false
        end
        for _, box in ipairs(taken) do
            if x < box[3] and x + w > box[1] and y < box[4] and y + h > box[2] then
                return false
            end
        end
        return true
    end
    for _, x in ipairs(xs) do
        for _, y in ipairs(ys) do
            if free(x, y) then
                f.at = { x, y }
                f:SetPoint("BOTTOMLEFT", UIParent, "BOTTOMLEFT", x, y)
                return
            end
        end
    end
    f.at = { x0, math.max(0, math.min(from[4] + STACK_GAP, sh - h)) }
    f:SetPoint("BOTTOMLEFT", UIParent, "BOTTOMLEFT", f.at[1], f.at[2])
end
-- (for the tests: where the card of `key` kept open stands, left, bottom, right, top)
function Card.BoxOf(key)
    local f = pins[key]
    local box = f and f:IsShown() and boxOf(f)
    if box then
        return unpack(box)
    end
end

-- The next text of the card's, in one of the game's fonts: kept from one hover to the next, a frame's texts never
-- going.
local function text(font, value, color, width)
    local f = frame
    f.used = f.used + 1
    local t = f.texts[f.used]
    if not t then
        t = f:CreateFontString(nil, "OVERLAY", font)
        f.texts[f.used] = t
    end
    t:SetFontObject(font)
    t:ClearAllPoints()
    t:SetJustifyH("LEFT")
    t:SetWordWrap(width ~= nil)
    t:SetMaxLines(0)
    t:SetWidth(width or 0)
    t:SetText(value or "")
    color = color or WHITE
    t:SetTextColor(color[1], color[2], color[3])
    t:Show()
    return t
end

-- A source's name on two lines at most, rather than cut short with « … » on one (Ikar 2026-11-24: "when there is an
-- elipssis, there shoudl be a tooltip with the full data, better, write it in 2 lines then, if possible"); what two
-- lines can't hold gets its tooltip (sources).
local function twoLines(t)
    t:SetWordWrap(true)
    t:SetMaxLines(2)
end

-- A thin line across: under the head, over the foot, between a value's base and its changes, between columns.
local function rule(x, y, width, height)
    local f = frame
    f.usedRules = f.usedRules + 1
    local r = f.rules[f.usedRules]
    if not r then
        r = f:CreateTexture(nil, "ARTWORK")
        f.rules[f.usedRules] = r
    end
    r:SetColorTexture(LABEL[1], LABEL[2], LABEL[3], 0.35)
    r:ClearAllPoints()
    r:SetPoint("TOPLEFT", f, "TOPLEFT", x, y)
    r:SetSize(width, height)
    r:Show()
end

local function heightOf(t)
    return max(t:GetStringHeight() or 0, 10)
end

-- A column's title, then its lines from y down; the y under its last.
local function title(label, x, y)
    local t = text("GameFontNormalSmall", label, LABEL)
    t:SetPoint("TOPLEFT", frame, "TOPLEFT", x, y)
    return y - heightOf(t) - 6
end

-- What a source's row names, on a card kept open, which the pointer can reach: the row lit under it, and beside the
-- card, on the side with more room, the game's own tooltip of it (an item worn, a buff, a talent, a spell, the first
-- the game can show of those the row holds) or its name, then how the card works its figure out (`lines`). A tooltip
-- shown from here is no item or talent to try on the card (Hover.lua's try: kaliCardTip).
local function rowTip(self)
    local t, f = self.tip, self:GetParent()
    self.Light:Show()
    GameTooltip:SetOwner(self, "ANCHOR_NONE")
    GameTooltip:ClearAllPoints()
    local top = ns.Plain(f:GetTop()) or 0
    local dy = (ns.Plain(self:GetTop()) or top) - top
    if besideRight(f) then
        GameTooltip:SetPoint("TOPLEFT", f, "TOPRIGHT", 2, dy)
    else
        GameTooltip:SetPoint("TOPRIGHT", f, "TOPLEFT", -2, dy)
    end
    local shown = false
    local function try(method, ...)
        if not shown and type(GameTooltip[method]) == "function" then
            local ok = pcall(GameTooltip[method], GameTooltip, ...)
            shown = ok and (GameTooltip:NumLines() or 0) > 0
        end
    end
    if t.slot then
        try("SetInventoryItem", "player", t.slot)
    end
    if t.aura then
        try("SetUnitAuraByAuraInstanceID", "player", t.aura)
    end
    if t.trait then
        try("SetTraitEntry", t.trait, t.rank)
    end
    if t.spell then
        try("SetSpellByID", ns.PASSIVE_OF and ns.PASSIVE_OF[t.spell] or t.spell)
    end
    if not shown then
        GameTooltip:SetText(self.name or "", GOLD[1], GOLD[2], GOLD[3])
    end
    for _, line in ipairs(t.lines or {}) do
        GameTooltip:AddLine(" ")
        GameTooltip:AddLine(line, GOLD[1], GOLD[2], GOLD[3], true)
    end
    GameTooltip:Show()
end
local function tipFor(row, x, y, width, height)
    local f = frame
    f.usedTips = f.usedTips + 1
    local r = f.tips[f.usedTips]
    if not r then
        r = CreateFrame("Frame", nil, f)
        r:EnableMouse(true)
        r.kaliCardTip = true
        r.Light = r:CreateTexture(nil, "BACKGROUND")
        r.Light:SetAllPoints()
        r.Light:SetColorTexture(1, 1, 1, 0.08)
        r.Light:Hide()
        r:SetScript("OnEnter", ns.Guarded(rowTip))
        r:SetScript("OnLeave", ns.Guarded(function(self)
            self.Light:Hide()
            if GameTooltip:IsOwned(self) then
                GameTooltip:Hide()
            end
        end))
        -- (the card drawn again or shut under the pointer: its tooltip goes with it)
        r:SetScript("OnHide", ns.Guarded(function(self)
            self.Light:Hide()
            if GameTooltip:IsOwned(self) then
                GameTooltip:Hide()
            end
        end))
        f.tips[f.usedTips] = r
    end
    r.tip, r.name = row.tip, row.left
    r:ClearAllPoints()
    r:SetPoint("TOPLEFT", f, "TOPLEFT", x - 2, y + 1)
    r:SetSize(width + 4, height + ROW)
    r:Show()
end

-- Where the value comes from: each row a name and its figure on the right; a group's name in the titles' bronze, its
-- rows in from it; a line between what the value stands on and what changes it. On a card kept open, a row that names
-- something shows it on hover (tipFor). A table's (`columns`, the states' captions: the regenerations', Ikar
-- 2026-11-23: "A, a table"): each caption over its column, small, in the titles' bronze, each row a figure a state
-- (`cells`), a row in twice (`indent` 2, small: a gain's rhythm under its name).
local function sources(rows, label, x, y, width, columns, cell)
    y = title(label, x, y)
    local n = columns and #columns or 0
    if n > 0 then
        local tall = 0
        for i, caption in ipairs(columns) do
            local t = text("GameFontNormalSmall", caption, LABEL, cell - 4)
            t:SetJustifyH("RIGHT")
            t:SetPoint("TOPRIGHT", frame, "TOPLEFT", x + width - (n - i) * cell, y)
            tall = max(tall, heightOf(t))
        end
        y = y - tall - ROW
    end
    for _, row in ipairs(rows) do
        if row.rule then
            rule(x, y - 3, width, 1)
            y = y - 8
        else
            local inX = x + (row.indent == 2 and 2 * INDENT or row.indent and INDENT or 0)
            local left = text(row.small and "GameFontHighlightSmall" or "GameFontHighlight", row.left,
                row.group and LABEL or row.color)
            left:SetPoint("TOPLEFT", frame, "TOPLEFT", inX, y)
            local height
            -- (a figure holding an asterisk out of its row's hover, which would cover its link)
            local cut = 0
            if row.cells then
                local tall = 0
                for i = 1, n do
                    local c = text("GameFontHighlight", row.cells[i] or "", row.rightColor)
                    c:SetJustifyH("RIGHT")
                    c:SetPoint("TOPRIGHT", frame, "TOPLEFT", x + width - (n - i) * cell, y)
                    tall = max(tall, heightOf(c))
                end
                left:SetWidth(width - (inX - x) - n * cell - 6)
                twoLines(left)
                height = max(heightOf(left), tall)
            else
                local right = text("GameFontHighlight", row.right, row.rightColor)
                right:SetJustifyH("RIGHT")
                right:SetPoint("TOPRIGHT", frame, "TOPLEFT", x + width, y)
                -- the name cut where its own figure starts, a figure wider than a reserve having run over it (a share,
                -- what it comes to and the mark: « +10 % (+123) * », the review of 2026-11-19), and a reserve
                -- for every row having cut a name a short figure left room for (« Dextérité mentale (Rang 3/ » over
                -- « 3) » beside « 53 », Ikar's screenshot of 2026-11-27)
                left:SetWidth(width - (inX - x) - math.ceil(right:GetStringWidth() or 0) - FIGURE_GAP)
                twoLines(left)
                height = max(heightOf(left), heightOf(right))
                if type(row.right) == "string" and row.right:find("|Hkalihud:ask:", 1, true) then
                    cut = math.ceil(right:GetStringWidth() or 0) + 4
                end
            end
            -- (a name two lines can't hold, whole in a tooltip, on the card kept open, the hover's taking no mouse)
            local tip = row.tip or (left:IsTruncated() and { lines = {} }) or nil
            if tip and frame ~= hover then
                tipFor({ tip = tip, left = row.left }, x, y, width - cut, height)
            end
            y = y - height - ROW
        end
    end
    return y
end

-- A paragraph whose text is in the game's tooltip on its hover (how a value's figures are had, why they're worth
-- reaching: Ikar 2026-11-22, "hover to see details"): bronze on the card kept open, which the pointer can reach,
-- brighter under it; grey on the hover's, which it can't (it stands over nothing the pointer is on).
local function details(t, lines)
    local f = frame
    if f == hover then
        t:SetTextColor(GREY[1], GREY[2], GREY[3])
        return
    end
    t:SetTextColor(LABEL[1], LABEL[2], LABEL[3])
    local d = f.Details
    if not d then
        d = CreateFrame("Frame", nil, f)
        d:EnableMouse(true)
        d:SetScript("OnEnter", ns.Guarded(function(self)
            self.text:SetTextColor(GOLD[1], GOLD[2], GOLD[3])
            GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
            GameTooltip:SetText(f.title or "")
            for _, line in ipairs(self.lines) do
                GameTooltip:AddLine(" ")
                GameTooltip:AddLine(line, GOLD[1], GOLD[2], GOLD[3], true)
            end
            GameTooltip:Show()
        end))
        d:SetScript("OnLeave", ns.Guarded(function(self)
            self.text:SetTextColor(LABEL[1], LABEL[2], LABEL[3])
            GameTooltip:Hide()
        end))
        -- (the card drawn again or shut under the pointer: its tooltip goes with it)
        d:SetScript("OnHide", ns.Guarded(function(self)
            if GameTooltip:IsOwned(self) then
                GameTooltip:Hide()
            end
        end))
        f.Details = d
    end
    d.text, d.lines = t, lines
    d:ClearAllPoints()
    d:SetPoint("TOPLEFT", t, "TOPLEFT", 0, 0)
    d:SetSize(max(math.ceil(t:GetStringWidth() or 0), 20), heightOf(t))
    d:Show()
end

-- The next block of colour of the card's: a bar's outcome, or a line of the target's frame.
local function colorBlock(x, y, width, height, c, alpha)
    local f = frame
    f.usedBlocks = f.usedBlocks + 1
    local b = f.blocks[f.usedBlocks]
    if not b then
        b = f:CreateTexture(nil, "ARTWORK")
        f.blocks[f.usedBlocks] = b
    end
    b:SetColorTexture(c[1], c[2], c[3], alpha or 1)
    b:ClearAllPoints()
    b:SetPoint("TOPLEFT", f, "TOPLEFT", x, y)
    b:SetSize(max(1, width), max(1, height))
    b:Show()
    return b
end

-- A bar's hover, on the card kept open (`tip`, AttackTables.lua's): whom it is against, what the hundred are, each of
-- its outcomes with what it does and its share (the small ones the bar can't write among them), what takes a share
-- off all that lands, the result in gold, then its sum and what more the row says.
local function barTip(self)
    local t = self.tip
    GameTooltip:SetOwner(self, "ANCHOR_NONE")
    GameTooltip:ClearAllPoints()
    local f = self:GetParent()
    local dy = (ns.Plain(self:GetTop()) or 0) - (ns.Plain(f:GetTop()) or 0)
    if besideRight(f) then
        GameTooltip:SetPoint("TOPLEFT", f, "TOPRIGHT", 2, dy)
    else
        GameTooltip:SetPoint("TOPRIGHT", f, "TOPLEFT", -2, dy)
    end
    GameTooltip:SetText(t.title or "", GOLD[1], GOLD[2], GOLD[3])
    if t.head then
        GameTooltip:AddLine(t.head, GREY[1], GREY[2], GREY[3])
    end
    for _, line in ipairs(t.lines or {}) do
        local c = line.key and ROLL_COLORS[line.key] or WHITE
        GameTooltip:AddDoubleLine(line.left, line.right, c[1], c[2], c[3], 1, 1, 1)
    end
    if t.sum then
        GameTooltip:AddLine(t.sum, GOLD[1], GOLD[2], GOLD[3], true)
    end
    for _, note in ipairs(t.notes or {}) do
        GameTooltip:AddLine(note, GREY[1], GREY[2], GREY[3], true)
    end
    GameTooltip:Show()
end
local function barTipFor(tip, x, y, width, height)
    local f = frame
    f.usedBarTips = f.usedBarTips + 1
    local r = f.barTips[f.usedBarTips]
    if not r then
        r = CreateFrame("Frame", nil, f)
        r:EnableMouse(true)
        r.kaliCardTip = true
        r:SetScript("OnEnter", ns.Guarded(barTip))
        r:SetScript("OnLeave", ns.Guarded(function(self)
            if GameTooltip:IsOwned(self) then
                GameTooltip:Hide()
            end
        end))
        r:SetScript("OnHide", ns.Guarded(function(self)
            if GameTooltip:IsOwned(self) then
                GameTooltip:Hide()
            end
        end))
        f.barTips[f.usedBarTips] = r
    end
    r.tip = tip
    r:ClearAllPoints()
    r:SetPoint("TOPLEFT", f, "TOPLEFT", x, y)
    r:SetSize(width, height)
    r:Show()
end

-- The attack tables' bars (AttackTables.lua's Tried.Bars, `b`): a row a level, its numeral in gold (in the blue where
-- what is under the pointer would change it) and whom it stands against, then the bar, each outcome its share of it in
-- its colour (ROLL_COLORS), its figure on it where it fits, the floor between two; the target's row in a gold frame;
-- the row's asterisk after the bar. On a card kept open, a bar's hover lists all its figures (barTip). Under the rows
-- the legend, a swatch and a word each (what holds for every row, the kind of attack's question, an enemy's shield, is
-- the column's title's asterisk: CardTexts.lua's cardTexts), then the notes of every row (`notes`: the spells' crit).
local function bars(b, x, y, width)
    local f = frame
    local left = x + BAR.numeral + BAR.label + BAR.gap
    -- (the bar's end; after it the row's rating, right-aligned in its room, then its asterisk)
    local right = x + width - BAR.ask - BAR.rating
    for _, r in ipairs(b.rows) do
        -- (a row that would change with what is under the pointer: its numeral in the blue, Would.lua's what would be)
        local numeral = text("GameFontNormal", r.numeral, r.changed and WOULD or GOLD)
        numeral:SetPoint("LEFT", f, "TOPLEFT", x, y - BAR.height / 2)
        if r.target then
            local m = f.TargetMark
            if not m then
                m = f:CreateTexture(nil, "ARTWORK")
                f.TargetMark = m
            end
            if ns.HubButtons.FitAtlas(m, TARGET_ATLAS, TARGET_SIZE) then
                m:SetDesaturated(r.changed and true or false)
                local c = r.changed and WOULD or WHITE
                m:SetVertexColor(c[1], c[2], c[3])
                m:ClearAllPoints()
                m:SetPoint("LEFT", f, "TOPLEFT", x, y - BAR.height / 2)
                m:Show()
            end
        end
        local who = text("GameFontHighlightSmall", r.label, WHITE)
        who:SetWidth(BAR.label - 2)
        who:SetPoint("LEFT", f, "TOPLEFT", x + BAR.numeral, y - BAR.height / 2)
        local shown = {}
        for _, s in ipairs(r.segs) do
            if s.v >= 0.05 then
                shown[#shown + 1] = s
            end
        end
        local span = right - left - BAR.between * max(0, #shown - 1)
        local at = left
        for i, s in ipairs(shown) do
            local w = i == #shown and (right - at) or max(1, math.floor(span * s.v / 100 + 0.5))
            local c = ROLL_COLORS[s.key] or GREY
            colorBlock(at, y, w, BAR.height, c)
            local figure = text("GameFontHighlightSmall", s.text or "", c.ink or WHITE)
            figure:SetPoint("LEFT", f, "TOPLEFT", at + 3, y - BAR.height / 2)
            -- (written where it fits whole, its two points of floor beside it)
            if (figure:GetStringWidth() or 0) + 5 > w then
                figure:SetText("")
            end
            at = at + w + BAR.between
        end
        if r.rating then
            local rating = text("GameFontHighlightSmall", r.rating, WHITE)
            rating:SetPoint("RIGHT", f, "TOPLEFT", right + BAR.rating, y - BAR.height / 2)
        end
        if r.target then
            local gold = { GOLD[1], GOLD[2], GOLD[3] }
            local x1, y1, x2, y2 = x - 3, y + 3, right + BAR.rating + 2, y - BAR.height - 3
            colorBlock(x1, y1, x2 - x1, 1, gold, 0.7)
            colorBlock(x1, y2, x2 - x1, 1, gold, 0.7)
            colorBlock(x1, y1, 1, y1 - y2, gold, 0.7)
            colorBlock(x2, y1, 1, y1 - y2, gold, 0.7)
        end
        if r.ask then
            local mark = text("GameFontHighlight", r.ask)
            mark:SetPoint("LEFT", f, "TOPLEFT", right + BAR.rating + 4, y - BAR.height / 2)
        end
        if r.tip and f ~= hover then
            barTipFor(r.tip, left, y, right - left + BAR.rating, BAR.height)
        end
        y = y - BAR.height - BAR.row - (r.target and 2 or 0)
    end
    -- the legend: as many on a line as the column holds
    y = y - 2
    local lineX, tall = x, 0
    for _, item in ipairs(b.legend or {}) do
        local word = text("GameFontHighlightSmall", item.name, GREY)
        local need = BAR.swatch + 4 + math.ceil(word:GetStringWidth() or 0)
        if lineX > x and lineX + need > x + width then
            lineX, y = x, y - tall - 4
        end
        local c = ROLL_COLORS[item.key] or GREY
        colorBlock(lineX, y - 2, BAR.swatch, BAR.swatch, c)
        word:SetPoint("TOPLEFT", f, "TOPLEFT", lineX + BAR.swatch + 4, y)
        tall = max(tall, heightOf(word))
        lineX = lineX + need + BAR.word
    end
    y = y - tall
    -- under the legend, what holds for every row (the spells' crit, school by school: AttackTables.lua's chart notes)
    for _, note in ipairs(b.notes or {}) do
        local said = text("GameFontHighlightSmall", note, GREY, width)
        said:SetPoint("TOPLEFT", f, "TOPLEFT", x, y - 6)
        y = y - 6 - heightOf(said)
    end
    return y
end

-- Paragraphs down a column, each wrapped at its width: what there is to know, or what the value gives in the game's
-- own sentences; an attack table's bars where a paragraph holds them (`bars`).
local function paragraphs(list, label, x, y, width)
    y = title(label, x, y)
    for _, p in ipairs(list) do
        if p.bars then
            y = bars(p.bars, x, y, width) - 10
        else
            local t = text("GameFontHighlight", p.text, p.color or GOLD, width)
            t:SetPoint("TOPLEFT", frame, "TOPLEFT", x, y)
            if p.details then
                details(t, p.details)
            end
            y = y - heightOf(t) - 8
        end
    end
    return y
end

-- ---------- What an asterisk says ----------
-- (Ikar 2026-11-30: "a change in the info we are unsure off. The question mark is a bit too oblivious. Let's have a
-- asterisk. Then, when the asterisk is cliked (hoverable), a separate panel with all the details, extensive
-- alternative cases and rational in it.") Every figure the game doesn't give, or that nothing has checked, wears the
-- asterisk (Stats.UNKNOWN); on a card kept open, which the pointer reaches, each is a link to its question
-- (Sources.lua's ask: `data.questions`, its title and what more it says). Its hover shows the panel beside the card:
-- the question, then each paragraph of what it says, its first words up to the colon in the titles' bronze (what is
-- known, the cases, why the card shows what it shows); a click keeps it, with its cross, until it is clicked again, its
-- cross, Escape, or the card shuts. The hover's card takes no mouse: its foot says to keep it open. (`panel`,
-- `panelKept`: with besideRight, far above.)
local PANEL_WIDTH = 380
-- (the titles' bronze as a colour code, for a paragraph's first words)
local LABEL_CODE = string.format("|cff%02x%02x%02x", math.floor(LABEL[1] * 255 + 0.5),
    math.floor(LABEL[2] * 255 + 0.5), math.floor(LABEL[3] * 255 + 0.5))
-- (the question a link of `card`'s names: « kalihud:ask:3 », its third)
function askOf(card, link)
    local n = type(link) == "string" and tonumber(link:match("^kalihud:ask:(%d+)$"))
    return n and card.questions and card.questions[n] or nil
end
local function buildPanel()
    local p = build("KaLiHUDStatAsk")
    p:SetFrameStrata("TOOLTIP")
    p.Close = CreateFrame("Button", nil, p, "UIPanelCloseButton")
    p.Close:SetSize(22, 22)
    p.Close:SetPoint("CENTER", p, "TOPRIGHT", -3, -3)
    p.Close:SetScript("OnClick", ns.Guarded(function()
        p:Hide()
    end))
    p:SetScript("OnHide", ns.Guarded(function()
        panelKept = false
        p.card, p.question = nil, nil
    end))
    tinsert(UISpecialFrames, p:GetName())
    return p
end
function showAsk(card, q, keep)
    -- (kept: a hover shows no other; a click on the one kept shuts it)
    if panel and panel:IsShown() and panelKept and not keep then
        return
    end
    -- (the same question by its title: the card drawn again since, on an event, holds new tables of the same)
    if keep and panel and panel:IsShown() and panelKept and panel.card == card and panel.question
        and panel.question.why == q.why then
        panel:Hide()
        return
    end
    panel = panel or buildPanel()
    local was = frame
    frame = panel
    for i = 1, panel.used do
        panel.texts[i]:Hide()
    end
    panel.used = 0
    local edge = ns.Folders.Inset() + PAD
    local y = -edge
    local t = text("GameFontNormal", q.why, GOLD, PANEL_WIDTH)
    t:SetPoint("TOPLEFT", panel, "TOPLEFT", edge, y)
    y = y - heightOf(t) - 8
    for line in (q.more or ""):gmatch("[^\n]+") do
        local lead, rest = line:match("^(.-:)%s+(.+)$")
        if line:find("^|c") then
            -- (one of several questions behind one asterisk, its title in its own colour: apart from the one before)
            y = y - 6
        elseif lead and #lead <= 48 then
            line = LABEL_CODE .. lead .. "|r " .. rest
        end
        local p = text("GameFontHighlight", line, WHITE, PANEL_WIDTH)
        p:SetPoint("TOPLEFT", panel, "TOPLEFT", edge, y)
        y = y - heightOf(p) - 6
    end
    frame = was
    panel:SetSize(PANEL_WIDTH + 2 * edge, -y + edge - 6)
    panel:ClearAllPoints()
    local left, right = ns.Plain(card:GetLeft()) or 0, ns.Plain(card:GetRight()) or 0
    panel.onRight = UIParent:GetWidth() - right >= left
    if panel.onRight then
        panel:SetPoint("TOPLEFT", card, "TOPRIGHT", 2, 0)
    else
        panel:SetPoint("TOPRIGHT", card, "TOPLEFT", -2, 0)
    end
    panel.card, panel.question = card, q
    panel.Close:SetShown(keep)
    panel:EnableMouse(keep)
    panel:Show()
    panelKept = keep
end
-- (the pointer off an asterisk: the panel it showed goes, one kept stays; `all`: the card shut, its panel with it)
function hideAsk(card, all)
    if panel and panel:IsShown() and panel.card == card and (all or not panelKept) then
        panel:Hide()
    end
end
-- (for the tests: the panel's texts while it shows, and whether it is kept)
function Card.AskLines()
    local lines = {}
    if panel and panel:IsShown() then
        for i = 1, panel.used do
            lines[#lines + 1] = panel.texts[i]:GetText() or ""
        end
    end
    return lines, panelKept
end

-- What the value gives as figures: each large, what it is a figure of under it.
local function tiles(list, label, x, y, width)
    y = title(label, x, y)
    for _, tile in ipairs(list) do
        local figure = text("GameFontHighlightLarge", tile.figure)
        figure:SetPoint("TOPLEFT", frame, "TOPLEFT", x, y)
        y = y - heightOf(figure) - 1
        local caption = text("GameFontHighlight", tile.caption, GOLD, width)
        caption:SetPoint("TOPLEFT", frame, "TOPLEFT", x, y)
        y = y - heightOf(caption) - 10
    end
    return y
end

-- The card over `owner` with what `data` holds: title, value, detail (its base and changes), sources (rows) under
-- sourcesTitle, about (paragraphs, an attack table's bars) under aboutTitle, tiles or effects (paragraphs) under
-- effectsTitle, hints (a line each) and clicks (one line for all); its questions, which its asterisks' links name
-- (questions), and an attack table's wider « À savoir » (aboutWide). With data.pinned, the card kept open of the value
-- data.key: placed when it opens, left where it is while it shows.
function Card.Show(owner, data)
    if data.pinned then
        local key = data.key or ""
        local f = pins[key]
        if not f then
            local at
            for i, s in ipairs(spare) do
                if not at or s.index < spare[at].index then
                    at = i
                end
            end
            f = at and table.remove(spare, at) or buildPinned()
            f.key, pins[key], latest = key, f, f
        end
        frame = f
    else
        hover = hover or build("KaLiHUDStatCard")
        frame = hover
    end
    local f = frame
    -- (a table's sources a column wider a state past the first)
    local states, cell = data.columns and #data.columns or 0, CELL + (data.wide and CELL_WIDER or 0)
    WIDTHS.sources = SOURCES + (states > 0 and (states - 1) * cell + (data.wide and CELL_WIDER or 0)
        or (data.wide and WIDER or 0))
    for i = 1, f.used do
        f.texts[i]:Hide()
    end
    for i = 1, f.usedRules do
        f.rules[i]:Hide()
    end
    for i = 1, f.usedTips do
        f.tips[i]:Hide()
    end
    for i = 1, f.usedBlocks do
        f.blocks[i]:Hide()
    end
    for i = 1, f.usedBarTips do
        f.barTips[i]:Hide()
    end
    if f.TargetMark then
        f.TargetMark:Hide()
    end
    f.used, f.usedRules, f.usedTips, f.usedBlocks, f.usedBarTips = 0, 0, 0, 0, 0
    -- (its questions, which its asterisks' links name; an attack table's columns, wider bars)
    f.questions = data.questions
    WIDTHS.about = data.aboutWide and ROLL_WIDTHS.about or ABOUT
    WIDTHS.effects = data.aboutWide and ROLL_WIDTHS.effects or EFFECTS
    for _, g in pairs(f.Glows) do
        g:Hide()
    end
    if f.Details then
        f.Details:Hide()
    end
    f.title = data.title
    local edge = ns.Folders.Inset() + PAD
    local columns = {}
    for _, key in ipairs(ORDER) do
        local has = data[key] and #data[key] > 0 or (key == "effects" and data.tiles and #data.tiles > 0)
        if has then
            columns[#columns + 1] = key
        end
    end
    local width = 0
    for i, key in ipairs(columns) do
        width = width + WIDTHS[key] + (i > 1 and GAP or 0)
    end
    width = max(width, WIDTHS.sources)
    -- the head: the name, and on the right the value, what it's made of before it; the card as wide as the three need
    -- (a weapon's damage with its changes is longer than a column, and ran into its name: the review of 2026-11-19)
    local y = -edge
    local name = text("GameFontNormalLarge", data.title, GOLD)
    name:SetPoint("TOPLEFT", f, "TOPLEFT", edge, y)
    local value = text("GameFontHighlightHuge", data.value)
    value:SetJustifyH("RIGHT")
    local need = (name:GetStringWidth() or 0) + HEAD_GAP + (value:GetStringWidth() or 0)
    if data.detail and data.detail ~= "" then
        local detail = text("GameFontHighlightSmall", data.detail)
        detail:SetJustifyH("RIGHT")
        detail:SetPoint("BOTTOMRIGHT", value, "BOTTOMLEFT", -8, 2)
        need = need + (detail:GetStringWidth() or 0) + 8
    end
    width = max(width, math.ceil(need))
    value:SetPoint("TOPRIGHT", f, "TOPLEFT", edge + width, y)
    local head = max(heightOf(name), heightOf(value))
    y = y - head - 6
    local foot = y
    if #columns > 0 then
        rule(edge, y, width, 1)
        y = y - 8
        local x, top = edge, y
        for i, key in ipairs(columns) do
            if i > 1 then
                x = x + GAP
            end
            local under
            if key == "sources" then
                under = sources(data.sources, data.sourcesTitle, x, top, WIDTHS[key], data.columns, cell)
            elseif key == "about" then
                under = paragraphs(data.about, data.aboutTitle, x, top, WIDTHS[key])
            elseif data.tiles and #data.tiles > 0 then
                under = tiles(data.tiles, data.effectsTitle, x, top, WIDTHS[key])
            else
                under = paragraphs(data.effects, data.effectsTitle, x, top, WIDTHS[key])
            end
            foot = math.min(foot, under)
            x = x + WIDTHS[key]
        end
        -- a line between columns, as tall as the tallest
        x = edge
        for i = 1, #columns - 1 do
            x = x + WIDTHS[columns[i]] + GAP
            rule(x - GAP / 2, top, 1, top - foot)
        end
        -- the input's glow on the left, the output's on the right, from the head's line to the foot's, past the
        -- border's metal; none for a column the card hasn't
        local metal = max(0, ns.Folders.Inset() - 2)
        local function glow(key, side, x)
            local g = f.Glows[key]
            g:ClearAllPoints()
            g:SetPoint("TOP" .. side, f, "TOP" .. side, x, top + 8)
            g:SetPoint("BOTTOM" .. side, f, "TOP" .. side, x, foot)
            g:SetWidth(GLOW_WIDTH)
            g:Show()
        end
        if columns[1] == "sources" then
            glow("sources", "LEFT", metal)
        end
        if columns[#columns] == "effects" then
            glow("effects", "RIGHT", -metal)
        end
        y = foot
    end
    -- the foot, greyed: the hints, a line each, then what the clicks do, on one line (Ikar 2026-11-20: "the bottom
    -- hints could be displayed in one line")
    f.body, f.clicksAt, f.clicks = f.used, nil, nil
    local hints, clicks = data.hints or {}, data.clicks or {}
    if #hints > 0 or #clicks > 0 then
        rule(edge, y, width, 1)
        y = y - 6
        for _, hint in ipairs(hints) do
            local t = text("GameFontDisableSmall", hint, GREY, width)
            t:SetPoint("TOPLEFT", f, "TOPLEFT", edge, y)
            y = y - heightOf(t) - 2
        end
        if #clicks > 0 then
            local t = text("GameFontDisableSmall", table.concat(clicks, BETWEEN), GREY, width)
            t:SetPoint("TOPLEFT", f, "TOPLEFT", edge, y)
            y = y - heightOf(t) - 2
            f.clicksAt, f.clicks = f.used, clicks
        end
    end
    f:SetSize(width + 2 * edge, -y + edge)
    if f == hover then
        f:ClearAllPoints()
        f:SetPoint("BOTTOM", owner, "TOP", 0, 4)
    elseif not f:IsShown() then
        place(f, owner)
    end
    -- (its columns, and whether its sources were drawn wider for what would be: for the tests)
    f.owner, f.columns, f.wide = owner, columns, data.wide == true
    f:Show()
end

-- The hover's card away; the one kept open stays.
function Card.Hide()
    if hover then
        hover.owner = nil
        hover:Hide()
    end
end

-- What the hover's card stands over while it shows.
function Card.Owner()
    return hover and hover:IsShown() and hover.owner or nil
end

-- Whether the card of the value `key` is kept open, any one without it; and shut, as its cross does, all without it.
function Card.Pinned(key)
    if key ~= nil then
        return pins[key] ~= nil and pins[key]:IsShown()
    end
    for _, f in pairs(pins) do
        if f:IsShown() then
            return true
        end
    end
    return false
end
function Card.Unpin(key)
    local shut = {}
    for k, f in pairs(pins) do
        if key == nil or k == key then
            shut[#shut + 1] = f
        end
    end
    for _, f in ipairs(shut) do
        f:Hide()
    end
end
-- The cards kept open, by their value's key (for the tests).
function Card.PinnedFrame(key)
    return pins[key]
end

-- Every text a card shows now, in the order drawn, as it reads (an asterisk without its link), its foot's hints with
-- them when asked (its clicks' line one hint each) and, after them, each of its asterisks' questions as the foot had
-- said them before the panel (Stats.UNKNOWN and its title); and the columns it has (for the tests): the hover's, the
-- kept one's.
local function seen(text)
    return (text:gsub("|Hkalihud:ask:%d+|h(.-)|h", "%1"))
end
local function linesOf(f, hints)
    local lines = {}
    if f and f:IsShown() then
        for i = 1, hints and f.used or f.body do
            if i == f.clicksAt then
                for _, click in ipairs(f.clicks) do
                    lines[#lines + 1] = click
                end
            else
                lines[#lines + 1] = seen(f.texts[i]:GetText() or "")
            end
        end
        if hints then
            for _, q in ipairs(f.questions or {}) do
                lines[#lines + 1] = ns.Stats.UNKNOWN .. " " .. q.why
            end
        end
    end
    return lines, f and f.columns or {}
end
function Card.Lines(hints)
    return linesOf(hover, hints)
end
-- (the card kept open of `key`, else the one opened last)
function Card.PinnedLines(hints, key)
    return linesOf(key ~= nil and pins[key] or latest, hints)
end

-- A click takes it away, as it takes a tooltip (Ikar 2026-11-18: "when opening anything, the tooltip should
-- disappear"): what the click opens would stand under it. The pointer coming back brings it again. The hover's
-- alone: the one kept open stays.
ns.On("GLOBAL_MOUSE_DOWN", function()
    ns.SafeCall(Card.Hide)
end)
