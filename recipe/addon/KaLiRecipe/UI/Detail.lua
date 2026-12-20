-- The selected recipe, below the notebook's list (Ikar, 2026-11-09: the separate recipe window folded into the
-- notebook, as the classic professions window and quest log laid theirs out). It takes only the room its content
-- needs, up to half the notebook, then scrolls, its bar shown only then: each section on one line beside its label,
-- reagents wrapping as many to a line as fit, « Connue de » only when a character knows it.
local _, ns = ...
local L = ns.L
local W = ns.Widgets

local Detail = {}
ns.Detail = Detail

local PAD, GAP, LINE, CHIP_GAP = 6, 12, 18, 14

local function makeChip(parent)
    local b = W.Frame("Button", parent)
    b:SetHeight(LINE)
    b.icon = b:CreateTexture(nil, "ARTWORK")
    b.icon:SetSize(16, 16)
    b.icon:SetPoint("LEFT", 0, 0)
    b.text = b:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    b.text:SetPoint("LEFT", b.icon, "RIGHT", 4, 0)
    b.text:SetJustifyH("LEFT")
    b.pin = W.Frame("Button", b)
    b.pin:SetSize(14, 14)
    b.pin.tex = b.pin:CreateTexture(nil, "ARTWORK")
    b.pin.tex:SetAllPoints()
    W.SetAtlas(b.pin.tex, W.ATLAS.pin)
    b:SetScript("OnLeave", W.HideTooltip)
    b.pin:SetScript("OnLeave", W.HideTooltip)
    return b
end

local function makeLabel(parent)
    local fs = parent:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    fs:SetJustifyH("LEFT")
    return fs
end

function Detail.New(parent)
    local d = W.Frame("Frame", parent)
    d.rule = d:CreateTexture(nil, "ARTWORK")
    d.rule:SetHeight(1)
    d.rule:SetPoint("TOPLEFT", 0, 0)
    d.rule:SetPoint("TOPRIGHT", 0, 0)
    d.rule:SetColorTexture(0.42, 0.33, 0.15, 0.9)
    d.icon = W.Frame("Button", d)
    d.icon:SetSize(32, 32)
    d.icon:SetPoint("TOPLEFT", 4, -PAD)
    d.icon.tex = d.icon:CreateTexture(nil, "ARTWORK")
    d.icon.tex:SetAllPoints()
    d.icon:SetScript("OnLeave", W.HideTooltip)
    d.name = d:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    d.name:SetPoint("TOPLEFT", d.icon, "TOPRIGHT", 8, -1)
    d.name:SetPoint("RIGHT", d, "RIGHT", -30, 0)
    d.name:SetJustifyH("LEFT")
    d.badge = W.Badge(d, 24, 15)
    d.badge:SetPoint("TOPLEFT", d.name, "BOTTOMLEFT", 0, -2)
    d.sub = d:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
    d.sub:SetPoint("LEFT", d.badge, "RIGHT", 6, 0)
    d.sub:SetPoint("RIGHT", d, "RIGHT", -30, 0)
    d.sub:SetJustifyH("LEFT")
    d.close = W.Frame("Button", d, "UIPanelCloseButton")
    d.close:SetSize(22, 22)
    d.close:SetPoint("TOPRIGHT", 0, -2)
    d.close:SetScript("OnClick", function()
        ns.SafeCall(ns.Notebook.Select, nil)
    end)
    d.close:SetScript("OnEnter", function(self)
        W.TextTooltip(self, L.CLOSE_DETAIL)
    end)
    d.close:SetScript("OnLeave", W.HideTooltip)

    d.scroll = W.Frame("ScrollFrame", d)
    d.scroll:SetPoint("TOPLEFT", 0, -(PAD + 38))
    d.scroll:SetPoint("BOTTOMRIGHT", -14, 0)
    d.scroll:EnableMouseWheel(true)
    d.body = W.Frame("Frame", d.scroll)
    d.body:SetSize(10, 10)
    d.scroll:SetScrollChild(d.body)
    d.bar = W.Frame("EventFrame", d, "MinimalScrollBar")
    d.bar:SetPoint("TOPLEFT", d.scroll, "TOPRIGHT", 4, 0)
    d.bar:SetPoint("BOTTOMLEFT", d.scroll, "BOTTOMRIGHT", 4, 0)
    if ScrollUtil and ScrollUtil.InitScrollFrameWithScrollBar then
        ScrollUtil.InitScrollFrameWithScrollBar(d.scroll, d.bar)
    end
    -- No bar when it all fits (Ikar, 2026-11-10: a tiny bar showed with nothing to scroll).
    if d.bar.SetHideIfUnscrollable then
        d.bar:SetHideIfUnscrollable(true)
    end
    d.chips = W.Pool(function()
        return makeChip(d.body)
    end)
    d.labels = W.Pool(function()
        return makeLabel(d.body)
    end)
    d:Hide()
    return d
end

-- Ink on Book's parchment, the game's light text on Clean; and a loss's red on each.
local function colours(book)
    if book then
        return W.INK, { 0, 0, 0 }, { 0.3, 0.22, 0.12 }, { 0.55, 0.05, 0.05 }
    end
    return W.WHITE, W.GOLD, W.GRAY, { 1, 0.125, 0.125 }
end

-- ---------- Auctionator's « Coût » and « Gains » ----------

-- What the professions window shows under a recipe with Auctionator (Ikar 2026-12-02: "the summ of componant that we
-- see in the craft journal"), worked out as Auctionator does on Forever (its Source_Mainline/CraftingInfo/Main.lua): a
-- reagent at its vendor price, else its auction price, the auction one when lower; the product at its auction price,
-- times what one craft makes at least, less the house's cut (5 %), less that cost. Its words and options too: nothing
-- without it, or with its crafting lines off.
local CALLER, AFTER_CUT = "KaLiRecipe", 0.95

-- All the page reads of Auctionator: checked in game at login (Detail.CheckAuctionator, below) and against the
-- installed Auctionator's files, with the rules copied from it (recipe/tools/run_tests.py --only static --at
-- auctionator). Its API: Source/API/v1/README.md documents the first function alone, the others are in the same API,
-- undocumented. Its options and words are its own, not an API: they may change without notice.
Detail.AUCTIONATOR = {
    api = { "GetAuctionPriceByItemID", "GetVendorPriceByItemID", "GetAuctionAgeByItemID", "RegisterForDBUpdate" },
    options = { "CRAFTING_INFO_SHOW", "CRAFTING_INFO_SHOW_COST", "CRAFTING_INFO_SHOW_PROFIT" },
    words = { "TO_CRAFT_COLON", "PROFIT_COLON", "PROFIT_WARNING_MISSING", "PROFIT_WARNING_AGE" },
}

local function auctionator()
    local a = type(Auctionator) == "table" and Auctionator
    local api = a and type(a.API) == "table" and type(a.API.v1) == "table" and a.API.v1
    if api and type(api.GetAuctionPriceByItemID) == "function" and type(api.GetVendorPriceByItemID) == "function" then
        return api, type(a.Config) == "table" and a.Config or nil
    end
end

-- One of Auctionator's crafting options: on unless it says off.
local function shown(config, key)
    local option = config and type(config.Options) == "table" and config.Options[key]
    if not (option and type(config.Get) == "function") then
        return true
    end
    return ns.Call(config.Get, option) ~= false
end

-- A price in copper (an age in days), or nil when Auctionator has none. A call that fails, or answers anything but a
-- number or nil, gives true second: the page then shows nothing rather than a sum short of a price.
local function price(api, fn, item)
    local f = api[fn]
    if type(f) ~= "function" then
        return nil
    end
    local ok, v = pcall(f, CALLER, item)
    if ok and (v == nil or type(v) == "number") then
        return v
    end
    return nil, true
end

-- Auctionator's words, in the player's language (its AUCTIONATOR_L_ strings).
local function word(key)
    local w = _G["AUCTIONATOR_L_" .. key]
    return type(w) == "string" and w ~= "" and w or nil
end

-- The cost of the reagents (copper), nil with its line off; with a product, the gains and the warning Auctionator puts
-- after them ("MISSING": no auction price; "AGE": one at least 10 days old). Nothing without Auctionator, nor when one
-- of its answers can't be read.
function Detail.CraftPrices(info)
    local api, config = auctionator()
    local reagents = ns.book:Reagents(info.spell)
    if not (api and #reagents > 0 and shown(config, "CRAFTING_INFO_SHOW")) then
        return nil
    end
    local cost = 0
    for _, r in ipairs(reagents) do
        local vendor, badVendor = price(api, "GetVendorPriceByItemID", r[1])
        local auction, badAuction = price(api, "GetAuctionPriceByItemID", r[1])
        if badVendor or badAuction then
            return nil
        end
        local unit = vendor or auction
        if vendor and auction and vendor > auction then
            unit = auction
        end
        cost = cost + r[2] * (unit or 0)
    end
    local gains, warning
    if info.product and shown(config, "CRAFTING_INFO_SHOW_PROFIT") then
        local auction, bad = price(api, "GetAuctionPriceByItemID", info.product)
        if bad then
            return nil
        end
        gains = (auction or 0) * (info.made or 1) * AFTER_CUT - cost
        -- Auctionator's: no age (no price), or one at least 10 days old. Its ages missing: a missing price alone.
        local age, badAge = price(api, "GetAuctionAgeByItemID", info.product)
        if type(api.GetAuctionAgeByItemID) == "function" and not badAge then
            warning = (age == nil and "MISSING") or (age > 10 and "AGE") or nil
        else
            warning = auction == nil and "MISSING" or nil
        end
    end
    return shown(config, "CRAFTING_INFO_SHOW_COST") and cost or nil, gains, warning
end

-- Auctionator checked in play: with it loaded, each name the page reads of it there, and each price function
-- answering as it should (for Linen Cloth). Its version in the note. Not loaded: nothing looked at.
local SAMPLE_ITEM = 2589

function Detail.CheckAuctionator()
    if type(Auctionator) ~= "table" then
        return 0, {}
    end
    local api = type(Auctionator.API) == "table" and type(Auctionator.API.v1) == "table" and Auctionator.API.v1 or {}
    local config = type(Auctionator.Config) == "table" and Auctionator.Config or {}
    local looked, wrong = 0, {}
    for _, name in ipairs(Detail.AUCTIONATOR.api) do
        looked = looked + 1
        if type(api[name]) ~= "function" then
            wrong[#wrong + 1] = "Auctionator.API.v1." .. name .. " is missing"
        elseif name ~= "RegisterForDBUpdate" and select(2, price(api, name, SAMPLE_ITEM)) then
            wrong[#wrong + 1] = "Auctionator.API.v1." .. name .. " fails, or answers something else than a number"
        end
    end
    for _, key in ipairs(Detail.AUCTIONATOR.options) do
        looked = looked + 1
        if not (type(config.Options) == "table" and config.Options[key] ~= nil and type(config.Get) == "function") then
            wrong[#wrong + 1] = "Auctionator.Config.Options." .. key .. " is missing"
        end
    end
    for _, key in ipairs(Detail.AUCTIONATOR.words) do
        looked = looked + 1
        if not word(key) then
            wrong[#wrong + 1] = "AUCTIONATOR_L_" .. key .. " is missing"
        end
    end
    local version = C_AddOns and ns.Call(C_AddOns.GetAddOnMetadata, "Auctionator", "Version")
    return looked, wrong, "Auctionator " .. tostring(version or "?")
end

-- Auctionator not as the page reads it: said in chat by a sentence of its own, naming Auctionator (Ikar 2026-12-02,
-- "Fix the 2": among the API check's assumptions, the chat had said « le jeu ne répond pas tout à fait comme l'add-on
-- le prévoit », the game's fault for another addon's change; KaLi Quest says Questie's so). Once for a version of
-- each, kept with the debug data: at every login it would nag whoever keeps an Auctionator the page can't read. The
-- bug report carries the check as it stands then (UI/Report.lua's « auctionator »).
function Detail.TellAuctionator()
    local _, wrong, note = Detail.CheckAuctionator()
    if #wrong == 0 then
        return
    end
    local d = ns.DevDB()
    local key = tostring(ns.VERSION) .. ", " .. tostring(note)
    if type(d) == "table" then
        if d.auctionatorTold == key then
            return
        end
        d.auctionatorTold = key
    end
    ns.Say(string.format(L.AUCTIONATOR_CHANGED, wrong[1]))
end

-- The check as the bug report says it.
function Detail.AuctionatorText()
    local looked, wrong, note = Detail.CheckAuctionator()
    if looked == 0 then
        return "not loaded"
    end
    return string.format("%s: %d things read of it, %s", note, looked,
        #wrong == 0 and "all as expected" or table.concat(wrong, "; "))
end

-- Prices Auctionator has updated (a scan): the recipe shown, drawn again. Asked once, at login.
local function pricesChanged()
    if ns.Notebook.IsShown() and ns.Notebook.View().selected then
        ns.Later("notebookPrices", ns.Notebook.Refresh)
    end
end

function Detail.WatchPrices()
    local api = auctionator()
    if api and type(api.RegisterForDBUpdate) == "function" then
        ns.Call(api.RegisterForDBUpdate, CALLER, function()
            ns.SafeCall(pricesChanged)
        end)
    end
end

ns.On("PLAYER_LOGIN", Detail.WatchPrices)
ns.On("PLAYER_LOGIN", Detail.TellAuctionator)

-- Fills the detail for a recipe at a width; returns the height it wants (header and all its lines).
function Detail.Fill(d, spell, width, book)
    local m = ns.book
    local info = m:Info(spell)
    d.chips:ReleaseAll()
    d.labels:ReleaseAll()
    if not info then
        d:Hide()
        return 0
    end
    local text, label, dim, loss = colours(book)
    local me = m.me
    local product = info.product
    local icon = product and ns.Call(C_Item.GetItemIconByID, product) or ns.Call(C_Spell and C_Spell.GetSpellTexture, spell)
    d.icon.tex:SetTexture(icon or ns.Game.ProfIcon(info.skill))
    d.icon:SetScript("OnEnter", function(self)
        if product then
            W.ItemTooltip(self, product)
        else
            W.RecipeTooltip(self, spell)
        end
    end)
    local productName = product and m.game:ItemName(product)
    d.name:SetText(productName or m:Name(spell))
    local quality = product and ns.Call(C_Item.GetItemQualityByID, product)
    local qc = quality and ITEM_QUALITY_COLORS and ITEM_QUALITY_COLORS[quality]
    if book then
        d.name:SetTextColor(0, 0, 0)
    elseif qc then
        d.name:SetTextColor(qc.r, qc.g, qc.b)
    else
        d.name:SetTextColor(1, 1, 1)
    end
    W.SetBadge(d.badge, spell, me)
    local sub = m:CategoryName(info.cat)
    if productName and productName ~= m:Name(spell) then
        sub = sub .. " · " .. m:Name(spell)
    end
    d.sub:SetText(sub)
    d.sub:SetTextColor(dim[1], dim[2], dim[3])

    -- The lines: a label in its column, values flowing beside it.
    local lines = {}
    local reagents = m:Reagents(spell)
    if #reagents > 0 then
        local chips = {}
        for _, r in ipairs(reagents) do
            local have = m.game:ItemCount(r[1])
            chips[#chips + 1] = { icon = ns.Call(C_Item.GetItemIconByID, r[1]), text = string.format("%d/%d %s", have, r[2],
                m.game:ItemName(r[1]) or "?"), colour = have >= r[2] and text or dim, item = r[1] }
        end
        lines[#lines + 1] = { L.D_COMPONENTS, chips }
    end
    local cost, gains, warning = Detail.CraftPrices(info)
    if cost and word("TO_CRAFT_COLON") then
        lines[#lines + 1] = { word("TO_CRAFT_COLON"), { { text = GetMoneyString(cost, true), colour = text } } }
    end
    if gains and word("PROFIT_COLON") then
        local chips = { gains >= 0 and { text = GetMoneyString(gains, true), colour = text }
            or { text = "-" .. GetMoneyString(-gains, true), colour = loss } }
        if warning and word("PROFIT_WARNING_" .. warning) then
            chips[2] = { text = word("PROFIT_WARNING_" .. warning), colour = dim }
        end
        lines[#lines + 1] = { word("PROFIT_COLON"), chips }
    end
    for i, s in ipairs(m:Sightings(spell)) do
        local where = ns.Text.Where(m, s)
        local price = ns.Text.Price(s)
        if price then
            where = where .. " · " .. price
        end
        if s.k ~= "ah" then
            where = where .. " · " .. ns.Text.Date(s.t)
        end
        lines[#lines + 1] = { i == 1 and L.D_SEEN or "", { { text = where, colour = text, pin = s.x and s or nil } } }
    end
    local o = ns.db.options
    local pos = m:Possession(spell, me)
    local holds = {}
    if pos and pos.mine and o.nbOwned then
        holds[#holds + 1] = { atlas = W.ATLAS.banker, colour = text,
            text = string.format(L.HELD_MINE, pos.mine.total, ns.Text.HeldIn(pos.mine.bags, pos.mine.bank, true)) }
    end
    if pos and o.nbAlt then
        for _, a in ipairs(pos.alts) do
            holds[#holds + 1] = { atlas = W.ATLAS.friend, colour = text,
                text = string.format(L.HELD_ALT, m:CharName(a.key), a.total, ns.Text.HeldIn(a.bags, a.bank, false)) }
        end
    end
    if #holds > 0 then
        lines[#lines + 1] = { L.D_HELD, holds }
    end
    local who = m:Knowers(spell)
    if #who > 0 then
        local names = {}
        for i, key in ipairs(who) do
            names[i] = string.format(L.NAME_RANK, key == me and L.THIS_CHAR or m:CharName(key), m:Rank(key, info.skill))
        end
        lines[#lines + 1] = { L.D_KNOWN, { { text = table.concat(names, ", "), colour = text } } }
    end
    -- No rank anywhere yet: a trainer's recipe met before the addon, whose trainer hides known ones by default.
    if not info.req then
        lines[#lines + 1] = { L.D_RANK, { { text = string.format(L.RANK_UNKNOWN, ns.G("USED", "Déjà connu")), colour = dim } } }
    end

    -- The label column is as wide as the longest label shown.
    local labelWidth = 0
    local labels = {}
    for i, line in ipairs(lines) do
        local fs = d.labels:Acquire()
        fs:SetText(line[1])
        fs:SetTextColor(label[1], label[2], label[3])
        labels[i] = fs
        labelWidth = math.max(labelWidth, fs:GetStringWidth())
    end
    local valueLeft = 4 + labelWidth + GAP
    local valueWidth = math.max(60, width - valueLeft - 18)
    local y = 0
    for i, line in ipairs(lines) do
        labels[i]:SetPoint("TOPLEFT", d.body, "TOPLEFT", 4, -y - 2)
        local x, rowY = 0, y
        for _, c in ipairs(line[2]) do
            local chip = d.chips:Acquire()
            chip.icon:SetShown(c.icon ~= nil or c.atlas ~= nil)
            if c.atlas then
                W.SetAtlas(chip.icon, c.atlas)
            else
                chip.icon:SetTexture(c.icon)
            end
            chip.text:ClearAllPoints()
            if chip.icon:IsShown() then
                chip.text:SetPoint("LEFT", chip.icon, "RIGHT", 4, 0)
            else
                chip.text:SetPoint("LEFT", chip, "LEFT", 0, 0)
            end
            chip.text:SetText(c.text)
            chip.text:SetTextColor(c.colour[1], c.colour[2], c.colour[3])
            chip.text:SetWordWrap(false)
            -- Longer than the room on a line (a long name, a narrow notebook): cut with the game's ellipsis, whole on hover.
            local room = valueWidth - (chip.icon:IsShown() and 20 or 0) - (c.pin and 19 or 0)
            local cut = chip.text:GetStringWidth() > room
            chip.text:SetWidth(cut and room or 0)
            local w = (chip.icon:IsShown() and 20 or 0) + (cut and room or chip.text:GetStringWidth())
            chip.pin:SetShown(c.pin ~= nil)
            if c.pin then
                chip.pin:ClearAllPoints()
                chip.pin:SetPoint("LEFT", chip.text, "RIGHT", 5, 0)
                local s = c.pin
                chip.pin:SetScript("OnClick", function()
                    ns.SafeCall(W.Waypoint, s)
                end)
                chip.pin:SetScript("OnEnter", function(self)
                    W.TextTooltip(self, L.PLACE_WAYPOINT, { { string.format("%s (%d, %d)", m.game:MapName(s.map) or "?",
                        math.floor(s.x * 100 + 0.5), math.floor(s.y * 100 + 0.5)) } })
                end)
                w = w + 19
            end
            if x > 0 and x + w > valueWidth then
                x, rowY = 0, rowY + LINE
            end
            chip:SetWidth(math.min(w, valueWidth))
            chip:ClearAllPoints()
            chip:SetPoint("TOPLEFT", d.body, "TOPLEFT", valueLeft + x, -rowY)
            if c.item then
                local item = c.item
                chip:SetScript("OnEnter", function(self)
                    W.ItemTooltip(self, item)
                end)
            elseif cut then
                local whole = c.text
                chip:SetScript("OnEnter", function(self)
                    W.TextTooltip(self, whole)
                end)
            else
                chip:SetScript("OnEnter", nil)
            end
            x = x + w + CHIP_GAP
        end
        y = rowY + LINE
    end
    d.body:SetSize(width - 18, math.max(1, y))
    d.wanted = PAD + 38 + y + 10
    d:Show()
    return d.wanted
end
