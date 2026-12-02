-- KaLi HUD's attributes: the card shown, kept open, and what the lines would say. Its head takes what it uses of the
-- files before it, in the TOC's order (Base.lua's Shared).
local _, ns = ...
local Shared = ns.StatsShared
local Format, Infos, L, floor, Stats, G = Shared.Format, Shared.Infos, Shared.L, Shared.floor, Shared.Stats, Shared.G
local percent, number, LIST, read = Shared.percent, Shared.number, Shared.LIST, Shared.read
local FIRST_SLOT, LAST_SLOT, Tried, spellName = Shared.FIRST_SLOT, Shared.LAST_SLOT, Shared.Tried, Shared.spellName
local talents, sourcesOf, UNKNOWN, ask = Shared.talents, Shared.sourcesOf, Shared.UNKNOWN, Shared.ask
local brokenSources, brokenTexts, CHANNEL_WORDS = Shared.brokenSources, Shared.brokenTexts, Shared.CHANNEL_WORDS
local sourceRows, cardTexts, WAS_HEX, WOULD_HEX = Shared.sourceRows, Shared.cardTexts, Shared.WAS_HEX, Shared.WOULD_HEX
local STAT_BY_KEY, wouldBe, plainText, ARROW = Shared.STAT_BY_KEY, Shared.wouldBe, Shared.plainText, Shared.ARROW
local became, mergeRows = Shared.became, Shared.mergeRows

-- The left of the card: where the value comes from, the kind of attack after the column's title for a value of one
-- kind of attack's (« Sources (Mêlée) »). With `what`, the card kept open's (what is tried, Tried.what): what it
-- would change beside it, worked out anew at each drawing (an aura come or gone may change it, no value with it), kept
-- for its effects (`data.tried`, Tried.Effects). `again`: the card drawn again, no new look at it.
local function cardSources(data, s, what, again)
    -- (a « A % + B » line's: its table of the share and the points, Tried.DualCard; what its sources and its points'
    -- line can't account for kept for the bug report as any card's, a spell power's « Autres »: the review of
    -- 2026-11-26)
    if s.dual then
        local points = s.dual.pointsKey and STAT_BY_KEY[s.dual.pointsKey]
        for _, holder in ipairs({ s, points ~= s and points or nil }) do
            local list, channel = sourcesOf(holder, true)
            if list and ns.StatCheck then
                ns.SafeCall(ns.StatCheck.Note, holder, list, channel, nil, nil, again)
            end
        end
        Tried.DualCard(data, s, what and Tried.With(what))
        return
    end
    local tried = what and Tried.With(what)
    data.tried = tried
    local would = tried and wouldBe(s, what, tried)
    local list, channel = sourcesOf(s, true, would ~= nil)
    -- (what it can't account for kept for the bug report, apart: a failure there leaves the card whole)
    if list and ns.StatCheck then
        ns.SafeCall(ns.StatCheck.Note, s, list, channel, nil, nil, again)
    end
    -- the regenerations: a table, a figure a state (Stats.RegenCard)
    if Stats.IsRegen(s) and Stats.RegenCard(data, s, list, tried, would) then
        return
    end
    if would then
        list = list or {}
    end
    if not list then
        -- nothing gives it, at 0: said, its column not left out (Ikar 2026-11-19: "expertise is 0")
        local v
        if s.total then
            v = s.total()
        elseif s.numbers then
            v = select(2, s.numbers())
        elseif s.figure then
            -- (a sum of its sources alone, Tried.SumLine: the thorns', the threat's, its share a change in percent;
            -- Ikar 2026-11-27, of a card with its « À savoir » on the left: "some stats don't follow the design")
            v = s.figure()
        end
        -- (a value's nothing: 0, the movement's 100 %)
        if v == (s.neutral or 0) and not ns.InCombat() then
            data.sourcesTitle = L.STAT_SOURCES
            data.sources = { { left = G("NONE", "None"), right = "", color = Infos.GREY } }
        end
        return
    end
    local word = channel and CHANNEL_WORDS[channel]
    data.sourcesTitle = L.STAT_SOURCES .. (word and (" (" .. G(word[1], word[2]) .. ")") or "")
    data.sources = sourceRows(s, list, Tried.WayOf(s.key))
    if would then
        data.sources, data.would, data.wide = mergeRows(data.sources, sourceRows(s, would.list, Tried.WayOf(s.key))),
            would, true
    end
end

-- What is under the pointer, for the card kept open (nil: nothing to try). An item that could be worn: in its slot
-- (a ring's, a trinket's, a one-handed weapon's first), a two-handed one emptying the off hand, a shield, an off-hand
-- weapon or a held item taking a two-handed weapon worn off with it (as the game's comparison shows both; Ikar
-- 2026-11-26: "when hovering a shield, does it also take into account the new main weapon ? in case you had a 2h
-- weapon ?"); none for one worn already. A consumable, a meal: the spells it puts on whoever uses it, where the data
-- has some for the sheet (Data/Effects.lua's ITEM_USES, a meal's buff followed from its eating); one without changes
-- nothing. A talent: at its next rank, a rank of one for one not bought.
local EQUIP_SLOTS = {
    INVTYPE_HEAD = 1, INVTYPE_NECK = 2, INVTYPE_SHOULDER = 3, INVTYPE_BODY = 4, INVTYPE_CHEST = 5, INVTYPE_ROBE = 5,
    INVTYPE_WAIST = 6, INVTYPE_LEGS = 7, INVTYPE_FEET = 8, INVTYPE_WRIST = 9, INVTYPE_HAND = 10, INVTYPE_FINGER = 11,
    INVTYPE_TRINKET = 13, INVTYPE_CLOAK = 15, INVTYPE_WEAPON = 16, INVTYPE_2HWEAPON = 16, INVTYPE_WEAPONMAINHAND = 16,
    INVTYPE_SHIELD = 17, INVTYPE_WEAPONOFFHAND = 17, INVTYPE_HOLDABLE = 17, INVTYPE_RANGED = 18,
    INVTYPE_RANGEDRIGHT = 18, INVTYPE_THROWN = 18, INVTYPE_RELIC = 18, INVTYPE_TABARD = 19,
}
-- What the game's comparison pairs with the item under the pointer (`data`, its tooltip's: C_TooltipComparison's
-- GetItemComparisonInfo, the shopping tooltips' « (Avec Targe arctique dans votre main gauche) »): a two-handed weapon
-- worn, a one-handed one hovered with an off-hand item from the bags, a shield, an off-hand weapon or a held item with
-- a weapon from them (Ikar 2026-11-26, in game: "hovering a 1h weapon while having a 2h do not update as if there is
-- the shield. And same with the shield"). The pairing the comparison shows (Tried.PairIndex), the first else. Its slot
-- and its link; nil for none.
function Tried.Paired(data)
    local methods = Enum.TooltipComparisonMethod
    if type(data) ~= "table" or not (methods and C_TooltipComparison and C_TooltipComparison.GetItemComparisonInfo) then
        return nil
    end
    local guid, hyperlink = ns.Plain(data.guid), ns.Plain(data.hyperlink)
    local item = type(guid) == "string" and guid ~= "" and { guid = guid }
        or type(hyperlink) == "string" and hyperlink ~= "" and { hyperlink = hyperlink } or nil
    local info = item and ns.Call(C_TooltipComparison.GetItemComparisonInfo, item)
    if type(info) ~= "table" or type(info.additionalItems) ~= "table" then
        return nil
    end
    local slot = info.method == methods.WithBagOffHandItem and 17 or info.method == methods.WithBagMainHandItem and 16
        or nil
    local paired = slot and (info.additionalItems[Tried.PairIndex(item)] or info.additionalItems[1])
    if type(paired) ~= "table" then
        return nil
    end
    local link = ns.Plain(paired.hyperlink)
    if (type(link) ~= "string" or link == "") and paired.guid and C_Item.GetItemLinkByGUID then
        link = ns.Plain(ns.Call(C_Item.GetItemLinkByGUID, paired.guid))
    end
    if type(link) == "string" and link ~= "" then
        return slot, link
    end
end
-- (which of them the comparison shows, Shift cycling them: its own index while it compares that item; read again as the
-- game refreshes the item's tooltip)
function Tried.PairIndex(item)
    local m = TooltipComparisonManager
    local shown = type(m) == "table" and m.comparisonItem
    local index = type(m) == "table" and ns.Plain(m.comparisonIndex)
    if type(shown) == "table" and type(index) == "number" then
        local guid, hyperlink = ns.Plain(shown.guid), ns.Plain(shown.hyperlink)
        if item.guid and guid == item.guid or item.hyperlink and hyperlink == item.hyperlink then
            return index
        end
    end
    return 1
end

local function itemTried(link, data)
    if type(link) ~= "string" or not (C_Item and C_Item.GetItemInfo) then
        return nil
    end
    local info = { pcall(C_Item.GetItemInfo, link) }
    if not info[1] or info[2] == nil then
        return nil
    end
    local slot = EQUIP_SLOTS[info[10] or ""]
    -- (a quiver or an ammunition pouch, in a bag's slot: in the worn one's place, Tried.Quiver)
    if info[13] == (Enum.ItemClass and Enum.ItemClass.Quiver or 11) then
        return link ~= Tried.WornQuiver() and { quiver = link } or nil
    end
    if slot then
        for worn = FIRST_SLOT, LAST_SLOT do
            if GetInventoryItemLink("player", worn) == link then
                return nil
            end
        end
        local links = { [slot] = link }
        if info[10] == "INVTYPE_2HWEAPON" then
            links[17] = false
        elseif slot == 17 then
            local worn = GetInventoryItemLink("player", 16)
            local ok, _, _, _, equip = pcall(C_Item.GetItemInfoInstant, worn or "")
            if worn and ok and equip == "INVTYPE_2HWEAPON" then
                links[16] = false
            end
        end
        -- (what the game's comparison pairs with it from the bags, in the other hand: Tried.Paired)
        local pairedSlot, paired = Tried.Paired(data)
        if pairedSlot and pairedSlot ~= slot and paired ~= link then
            links[pairedSlot] = paired
        end
        return { links = links }
    end
    local id, name = tonumber(link:match("item:(%d+)")), link:match("%[(.-)%]") or tostring(info[2])
    local uses = id and ns.ITEM_USES and ns.ITEM_USES[id]
    if uses then
        local spells = {}
        for spell in uses:gmatch("%d+") do
            spells[#spells + 1] = tonumber(spell)
        end
        local icon = C_Item.GetItemInfoInstant and select(6, pcall(C_Item.GetItemInfoInstant, link))
        return { uses = spells, name = name, icon = icon }
    end
end

-- A talent not bought, by its spell: its ranks and its name, read as the talents bought are (talents, above).
local function talentUnbought(spell)
    local config = C_ClassTalents and ns.Call(C_ClassTalents.GetActiveConfigID)
    local info = config and C_Traits and ns.Call(C_Traits.GetConfigInfo, config)
    for _, tree in ipairs(type(info) == "table" and type(info.treeIDs) == "table" and info.treeIDs or {}) do
        local nodes = ns.Call(C_Traits.GetTreeNodes, tree)
        for _, node in ipairs(type(nodes) == "table" and nodes or {}) do
            local n = ns.Call(C_Traits.GetNodeInfo, config, node)
            local entryID = type(n) == "table" and (tonumber(n.activeRank) or 0) == 0 and type(n.entryIDs) == "table"
                and n.entryIDs[1]
            local entry = entryID and ns.Call(C_Traits.GetEntryInfo, config, entryID)
            local definition = type(entry) == "table" and entry.definitionID
                and ns.Call(C_Traits.GetDefinitionInfo, entry.definitionID)
            if type(definition) == "table" and definition.spellID == spell then
                return { spell = spell, rank = 1, ranks = tonumber(n.maxRanks) or 1,
                    name = type(definition.overrideName) == "string" and definition.overrideName ~= ""
                        and definition.overrideName or spellName(spell) }
            end
        end
    end
end
local function talentTried(spell)
    if type(spell) ~= "number" or not (ns.EFFECTS and ns.EFFECTS[spell] or Tried.RAISERS[spell]) then
        return nil
    end
    local list, found = {}, false
    for _, talent in ipairs(talents()) do
        if talent.spell == spell then
            if talent.rank >= talent.ranks then
                return nil
            end
            found = true
            list[#list + 1] = { spell = spell, rank = talent.rank + 1, ranks = talent.ranks, name = talent.name }
        else
            list[#list + 1] = talent
        end
    end
    if not found then
        local unbought = talentUnbought(spell)
        if not unbought then
            return nil
        end
        list[#list + 1] = unbought
    end
    return { talents = list }
end

-- The card kept open's effects as what is tried would make them (Ikar 2026-11-25: "when hovering an item, it doesn't
-- seems to update everything, the output for example"): its figures read again with it in place (Tried.would), each the
-- same by what it is a figure of, as the sources' rows (mergeRows): one that would change, what is greyed, the arrow
-- and what would be in the blue; one that would come, in the blue; one that would go, down to 0; the game's question
-- mark where its change can't be said (an attribute's or a value's it stands on: Tried.DoubtOf; the health the
-- spirit would give, GIVES.SPIRIT). What is tried worked out anew, as its sources' (cardSources' `data.tried`).
function Tried.Effects(data, s)
    local tried = data.tried or Tried.With(Tried.what)
    local was, leaned = Tried.would, Tried.leaned
    Tried.would, Tried.leaned = tried, {}
    local ok, list = pcall(s.gives)
    local stands = Tried.leaned
    Tried.would, Tried.leaned = was, leaned
    if not ok then
        error(list, 0)
    end
    local doubt = Tried.DoubtOf(tried, stands)
    local by, out, seen = {}, {}, {}
    for _, t in ipairs(list or {}) do
        by[plainText(t.caption)] = t
    end
    for _, t in ipairs(data.tiles) do
        local key, old = plainText(t.caption), plainText(t.figure)
        local new = by[key]
        seen[key] = true
        local figure = t.figure
        if doubt or (new and new.figure == UNKNOWN) then
            figure = Infos.Color(old, WAS_HEX) .. " " .. ARROW .. " " .. ask(doubt)
        elseif not new then
            figure = became(old, "0")
        elseif plainText(new.figure) ~= old then
            figure = became(old, plainText(new.figure))
        end
        out[#out + 1] = { figure = figure, caption = t.caption }
    end
    for _, t in ipairs(list or {}) do
        if not seen[plainText(t.caption)] then
            out[#out + 1] = { figure = doubt and ask(doubt) or Infos.Color(plainText(t.figure), WOULD_HEX),
                caption = t.caption }
        end
    end
    data.tiles = out
end

-- The card of the value `s` over `owner`. What failed once isn't read again this session, as read's. With `keep`, the
-- card a click keeps open: its foot without what a click does nor the hub's hints, the pointer not being on it.
-- `again`: the card kept open drawn again, or kept open by the click on what its hover showed, no new look at it.
local function showCard(owner, s, keep, again)
    -- (a card drawn anew read anew: a pass of its own, Tried.Kept; one drawn again keeps the pass it is drawn in)
    if not again then
        Tried.NewPass()
    end
    Tried.questions = { linked = true, more = {} }
    local text, parts = read(s, true)
    local data = { title = (s.title or s.name)(), value = text or "—", detail = text and parts or nil,
        sources = {}, about = {}, effects = {}, tiles = {}, hints = {},
        sourcesTitle = L.STAT_SOURCES, aboutTitle = L.STAT_ABOUT, effectsTitle = L.STAT_EFFECTS }
    if not text then
        data.about[1] = { text = L.HIDDEN_IN_FIGHT, color = Infos.WHITE }
    end
    -- (its notes say what is tried on the card kept open alone, as its head and its sources: Tried.cardKept)
    Tried.cardKept = keep
    if text and not brokenTexts[s.key] and not ns.SafeCall(cardTexts, data, s) then
        brokenTexts[s.key] = true
        data.about, data.effects, data.tiles = {}, {}, {}
    end
    Tried.cardKept = nil
    if text and s.sources and not brokenSources[s.key]
        and not ns.SafeCall(cardSources, data, s, keep and Tried.what or nil, again) then
        brokenSources[s.key] = true
        data.sources, data.would = {}, nil
    end
    -- (another value's sources after its own, as a group: the block value's under the block's chance)
    local after = s.afterSources and (s.key .. " after")
    if text and after and not brokenSources[s.key] and not brokenSources[after] then
        brokenSources[after] = not ns.SafeCall(s.afterSources, data, keep and Tried.what or nil, again) or nil
    end
    -- (a line's own rows, no sources' tally: the item level's, its items)
    if text and s.rows and not brokenSources[s.key] then
        -- (what is tried followed on the card kept open alone, as its head: the hover's drawn while an item's window
        -- stays open is the value as it is; its rows with what would be beside, the column wider, as mergeRows')
        local ok, rows = ns.SafeCall(s.rows, keep)
        brokenSources[s.key] = not ok or nil
        -- (none for a line whose rows are another's: the mana's regeneration's are its table's, Stats.RegenCard)
        if ok and rows then
            data.sourcesTitle, data.sources = L.STAT_SOURCES, rows
            data.wide = data.wide or rows.wide
        end
    end
    -- what it gives with what is tried, on the card kept open (Tried.Effects): what failed once left as it is
    if keep and Tried.what and #data.tiles > 0 and s.gives and not Tried.brokenEffects[s.key] and not ns.InCombat() then
        Tried.brokenEffects[s.key] = not ns.SafeCall(Tried.Effects, data, s) or nil
    end
    -- its head with what would be: the value as it is, greyed, by how much it would change, then what it would be;
    -- the asterisk where that can't be said; the change alone where the game gives no number of the value.
    -- A regeneration's, each state's (Stats.RegenCard).
    if data.regenWould then
        data.value, data.detail = data.regenWould.value, data.regenWould.detail
    elseif data.would then
        local w, percents = data.would, s.sources.percent
        local function figure(v)
            return percents and Format.PercentOf(v, 2) or number(floor(v + 0.5))
        end
        local change = (w.delta > 0 and "+" or "") .. figure(w.delta)
        if w.unsure then
            data.value, data.detail = ask(w.unsure), Infos.Color(plainText(text), WAS_HEX) .. " " .. ARROW
        elseif w.value then
            data.value = Tried.WithArrow(Infos.Color(figure(w.value), WOULD_HEX), w.delta, Tried.WayOf(s.key))
            data.detail = Infos.Color(plainText(text), WAS_HEX) .. " " .. Infos.Color(change, WOULD_HEX) .. " "
                .. ARROW
        else
            data.detail = Tried.WithArrow(Infos.Color(change, WOULD_HEX), w.delta, Tried.WayOf(s.key))
        end
    elseif keep and text and s.would and Tried.what and not ns.InCombat() then
        -- (a hand's: what its line would say, the game's question after an estimate, said at the foot; a change it
        -- stands on that can't be said, that one's question)
        local figure, doubt = Tried.Would(s, Tried.Full())
        if figure then
            if figure:find(UNKNOWN, 1, true) then
                ask(doubt or s.whyAsked or L.STAT_WHY_HAND)
            end
            data.value, data.detail = figure, Infos.Color(plainText(text), WAS_HEX) .. " " .. ARROW
        end
    end
    if s.tip then
        data.about[#data.about + 1] = { text = s.tip(), color = Infos.GREY }
    end
    -- its foot: what a click does, then the hub's own hints and the element's kind, as under a tooltip
    local hints = { AddLine = function(_, text)
        data.hints[#data.hints + 1] = text
    end }
    -- (its questions, each its asterisk's: the panel says it, no line of the foot since 2026-11-30, Ikar of the
    -- sketch's foot: "Remove the line on the bottom, unclear anyway.")
    local asked = Tried.questions
    Tried.questions = nil
    data.questions = {}
    for n, why in ipairs(asked) do
        data.questions[n] = { why = why, more = asked.more[n] }
    end
    if not keep then
        -- (what the clicks do, on one line; where it has asterisks, that the card kept open says them)
        data.clicks = {}
        local clicks = { AddLine = function(_, text)
            data.clicks[#data.clicks + 1] = text
        end }
        clicks:AddLine(#asked > 0 and L.HINT_PIN_ASK or L.HINT_PIN)
        ns.HubMenus.AddHints(clicks, s.item)
    else
        hints:AddLine(L.STAT_WOULD_HINT)
    end
    data.pinned, data.key = keep == true, s.key
    ns.StatCard.Show(owner, data)
end

-- ---------- The cards kept open ----------
-- (Ikar 2026-11-19: "do 10, 1, 2 […]", a card that stays open and follows; of how it shuts, "just keep the cross, and
-- escape should close it too".) A left click on an attribute keeps its card open, and shuts it when it is (Ikar
-- 2026-11-23: "when clicking againt on a stat, it shoudl close the popup"), several at once, a click on another
-- opening its own beside the first ("add a possibility to add multiple"); each drawn again each time the values are
-- read again and when the target changes; once its cross, Escape or the click has shut it (StatCard.lua's doing),
-- nothing draws it. By the value's key.
local pinnedStat = {}
local function pin(owner, s)
    ns.StatCard.Hide()
    if pinnedStat[s.key] and ns.StatCard.Pinned(s.key) then
        ns.StatCard.Unpin(s.key)
        return
    end
    pinnedStat[s.key] = s
    showCard(owner, s, true, true)
end
ns.StatCard.OnUnpin = function(key)
    pinnedStat[key] = nil
end
local function redraw()
    for _, s in ipairs(LIST) do
        if pinnedStat[s.key] then
            showCard(nil, s, true, true)
        end
    end
end
ns.On("PLAYER_TARGET_CHANGED", function()
    ns.Later("stat card", redraw)
end)

-- ---------- What would be, on the lines ----------
-- (Ikar 2026-11-25, of the light blue on the cards kept open alone: "when hovering, it seems you turn blue only the
-- individual cards, not the whole stat lists", then "go for an implementation".) What is under the pointer is tried on
-- the lines that show too, a card kept open or not: the attributes' folder open, a copy of one of them on the bar or
-- in a list. Each says what its value would be, its figure alone in the blue, written as the line writes it,
-- where its card's head says it (the same sum, wouldBe's); the asterisk where that can't be said; as it is
-- where nothing of it would change. Its name and its numeral stay, the thresholds read at the value as it is, as the
-- card's « À savoir »: the line keeps its place (Ikar 2026-11-15: no shape changed by the game's doing). Worked out
-- once for what is tried, not again each time the game refreshes its tooltip (five times a second: GameTooltip's
-- OnUpdate asks its owner's UpdateTooltip), a few lines a frame.

-- The lines' part of what is tried (Tried). How a line writes its figure where it isn't a whole or a chance to a
-- tenth (LIST's values, `FIGURES`): a share whole, the defence's most beside it, the off hand's expertise beside the
-- main's (every source of it the two hands': SOURCES.EXPERTISE). What each line would say of what is tried now, by its
-- value's key (`lines`, false for nothing), worked out when first asked; what is tried with the attributes' changes
-- (`full`, Tried.With's, the other values' as they are asked: Tried.Change), once for them all: both let go when what
-- is tried changes and as the values are read again (a card kept open works its own out anew). A line whose working
-- out raised an error isn't worked out again this session (`broken`), nor a card's effects (`brokenEffects`). The
-- lines waiting to be worked out, in the list's order, a few each frame (`queue`: a whole folder's, some fifty
-- readings of the sources, took a few frames' time of the game's in one).
Tried.lines, Tried.broken, Tried.queue, Tried.queued, Tried.WAIT, Tried.PER_FRAME = {}, {}, {}, {}, {}, 8
Tried.brokenEffects = {}
function Tried.Full()
    Tried.full = Tried.full or Tried.With(Tried.what)
    return Tried.full
end
Tried.FIGURES = {
    BLOCK = function(v)
        return percent(v)
    end,
    MOVESPEED = function(v)
        return Format.Percent(v / 100)
    end,
    DEFENSE = function(v)
        return number(floor(v + 0.5)) .. " / " .. number((UnitLevel("player") or 0) * 5)
    end,
    EXPERTISE = function(v, delta)
        local _, off = ns.Plain(GetExpertise())
        local _, offSpeed = ns.Plain(UnitAttackSpeed("player"))
        return percent(v) .. ((offSpeed and type(off) == "number") and (" / " .. percent(off + delta)) or "")
    end,
    -- (the line's « %d »: no thousands' mark, cut to a whole, not rounded)
    ARMORPEN = function(v)
        return string.format("%d", v)
    end,
}

-- Which way what is tried would take a line, after its figure in the blue (Ikar 2026-11-26: "Show up or down icon, and
-- a third for when the stat is not strictly superior or inferior (like the combined ones)", "Maybe green red arrow ?",
-- then "Give the arrows"): up or down the game's own arrows (the action bars' pages'), green where the line gets
-- better, red where worse (lower better: the critical strikes and the damage taken); a yellow ± where it goes both ways
-- (a share up and points down); none where it can't be said or doesn't change. `change`: a number, or "mixed".
Tried.ARROWS = { up = "UI-HUD-ActionBar-PageUpArrow-Up", down = "UI-HUD-ActionBar-PageDownArrow-Up" }
Tried.LOWER_BETTER = { CRITTAKEN = true, DAMAGETAKEN = true }
-- Neither better nor worse up or down: the threat, a tank's to raise, the others' to lower (its figure in white, its
-- rows and its arrows in no green nor red, never red as lowered: Ikar 2026-12-02, "good = green, bad = red").
Tried.NEUTRAL = { THREAT = true }
-- Which way a line is better: true lower (LOWER_BETTER), "neutral" neither, nil higher.
function Tried.WayOf(key)
    return Tried.LOWER_BETTER[key] or Tried.NEUTRAL[key] and "neutral" or nil
end
function Tried.Arrow(change, lowerBetter)
    if change == "mixed" then
        return Infos.Color("±", "ffffd100")
    elseif type(change) ~= "number" or (change < 0.005 and change > -0.005) then
        return ""
    end
    local up = change > 0
    if lowerBetter == "neutral" then
        -- (which way, in the « ± »'s yellow: neither better nor worse)
        return ("|A:%s:12:10:0:0:255:209:0|a"):format(up and Tried.ARROWS.up or Tried.ARROWS.down)
    end
    local good = up ~= (lowerBetter == true)
    return ("|A:%s:12:10:0:0:%d:%d:%d|a"):format(up and Tried.ARROWS.up or Tried.ARROWS.down, good and 32 or 255,
        good and 255 or 32, 32)
end
function Tried.WithArrow(figure, change, lowerBetter)
    local arrow = Tried.Arrow(change, lowerBetter)
    return arrow ~= "" and (figure .. " " .. arrow) or figure
end
-- (two parts' changes as one: either way alone, or both ways, mixed)
function Tried.Both(a, b)
    local function sign(v)
        return (v >= 0.005 and 1) or (v <= -0.005 and -1) or 0
    end
    local x, y = sign(a or 0), sign(b or 0)
    if x * y < 0 then
        return "mixed"
    end
    return x ~= 0 and x or y
end
Stats.Arrow = function(...)
    return Tried.Arrow(...)
end

-- `fn` called, what its readings stand on gathered (Tried.leaned: an attribute's index, a value's key), an outer
-- reading's getting them too: that table, then the first three of what `fn` returns (sourcesOf's three, a line's
-- figure; no table nor function made for them, the profile of 2026-11-27).
function Tried.Leaning(fn, ...)
    local was = Tried.leaned
    Tried.leaned = {}
    local ok, a, b, c = pcall(fn, ...)
    local stands = Tried.leaned
    Tried.leaned = was
    if not ok then
        error(a, 0)
    end
    if was then
        for id in pairs(stands) do
            was[id] = true
        end
    end
    return stands, a, b, c
end
-- What the line of `s` that works out its own figure (`s.would`: the hands', the « A % + B », the sums') would say with
-- `tried`, and why it asks: the question of a change it stands on that can't be said (an attribute's, a value's:
-- Tried.DoubtOf), as wouldBe's for the others (the review of 2026-11-26: an elixir of no known strength asked on the
-- attack power, its figure said on the main hand).
function Tried.Would(s, tried)
    local stands, figure = Tried.Leaning(s.would, tried)
    local doubt = Tried.DoubtOf(tried, stands)
    if doubt then
        return UNKNOWN, doubt
    end
    return figure
end

-- What the line of `s` would say of its value with what is tried in place (`tried`, Tried.With's): its figure in the
-- blue, the asterisk where it can't be said, nil where it wouldn't change, or where the line's
-- figure wouldn't (a change smaller than its tenth or its whole: the card kept open says it).
function Tried.LineOf(s, tried)
    if s.would then
        return (Tried.Would(s, tried))
    end
    local w = wouldBe(s, Tried.what, tried)
    if Stats.IsRegen(s) then
        return Stats.RegenLineWould(s, tried, w)
    elseif not w then
        return nil
    elseif w.unsure then
        return UNKNOWN
    elseif w.delta < 0.005 and w.delta > -0.005 then
        return nil
    end
    local figure
    if w.value then
        local write = Tried.FIGURES[s.key]
        figure = write and write(w.value, w.delta) or s.sources.percent and percent(w.value)
            or number(floor(w.value + 0.5))
    else
        -- (a value its sources alone make, the healing's shares: read again with what is tried in place)
        Tried.would = tried
        local ok, text = pcall(s.value)
        Tried.would = nil
        if not ok then
            error(text, 0)
        end
        figure = text
    end
    if not figure then
        return UNKNOWN
    elseif plainText(figure) == plainText((read(s))) then
        return nil
    end
    return Tried.WithArrow(Infos.Color(plainText(figure), WOULD_HEX), w.delta, Tried.WayOf(s.key))
end

-- (for the files after this one)
Shared.cardSources, Shared.itemTried, Shared.pinnedStat, Shared.redraw = cardSources, itemTried, pinnedStat, redraw
Shared.talentTried, Shared.pin, Shared.showCard = talentTried, pin, showCard
