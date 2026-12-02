-- KaLi HUD's attributes: the card's rows and texts. Its head takes what it uses of the files before it, in the TOC's
-- order (Base.lua's Shared).
local _, ns = ...
local Shared = ns.StatsShared
local Infos, L, number, baseName, FIRST_SLOT = Shared.Infos, Shared.L, Shared.number, Shared.baseName, Shared.FIRST_SLOT
local LAST_SLOT, Tried, signed, percentText = Shared.LAST_SLOT, Shared.Tried, Shared.signed, Shared.percentText
local ask, rightOf, bare, cut, ROMAN = Shared.ask, Shared.rightOf, Shared.bare, Shared.cut, Shared.ROMAN
local TIER = Shared.TIER

-- The sources' rows: what the value stands on (the items' own under « Équipement » and their sum when there are
-- several; the base alone for a value nothing is named under), a line, then its changes under « Bonus » with their
-- sum where the game gives it.
-- A group's sum, for its name's row: where each of its rows has an amount, whole and sure; unsigned for one that
-- holds what the value stands on (the items' own armour), signed for changes alone.
local function sumOf(entries, lower)
    local sum, stands, percents = 0, false, true
    for _, e in ipairs(entries) do
        if type(e.points) ~= "number" or e.share or e.unsure then
            return ""
        end
        sum, stands, percents = sum + e.points, stands or e.base == true, percents and e.percent == true
    end
    local text = percents and percentText(sum) or number(sum)
    return stands and text or sum ~= 0 and signed(sum, text, lower) or ""
end

-- A group of rows under its name, the name with the group's sum where it holds several: one row alone kept its name
-- too, an item alone under no « Équipement » reading as a spell (Ikar 2026-11-19: "Unclear"). An item's own share
-- and what it adds (the same slot's, one after the other) on one row: « 300 +20 ».
local function groupRows(rows, name, entries, lower)
    local grouped = #entries > 0
    if grouped then
        rows[#rows + 1] = { left = name, right = #entries > 1 and sumOf(entries, lower) or "", group = true }
    end
    local last
    for _, e in ipairs(entries) do
        if last and last.entry.base and last.entry.item and e.item and not e.base and e.slot == last.entry.slot then
            last.row.right = last.row.right .. " " .. rightOf(e, lower)
        else
            -- (on a card kept open, its hover the item's tooltip, a slot's, or its spell's: StatCard.lua's tipFor)
            local row = { left = e.name, right = rightOf(e, lower), indent = grouped,
                tip = e.tip or (e.slot and { slot = e.slot }) or nil }
            rows[#rows + 1] = row
            last = { entry = e, row = row }
        end
    end
end

-- (Ikar 2026-11-19: "base should be first no ?"; then, of the gear's and the sets' bonuses, "They shoudl show as a
-- separate set bonus category, after equipement, could be in them, but near will simplify reading. Equipement et Set
-- d'equipement".) First the value's base, then what each attribute gives it; then all the gear gives, « Équipement »,
-- slot by slot: an item's own armour, what it adds (its stats, its « Équipé : » spells), its enchantment; next to it
-- the sets' bonuses, « Ensembles d'objets », the game's own name for them (its « Ensembles d'équipement » are the
-- outfits saved in the equipment manager); a line, then the rest under « Bonus »: buffs and debuffs, talents, passive
-- spells, what's left. (lower: a value lower is better, its changes coloured so: signed)
local MISTAKE = { 1, 0.125, 0.125 }
local function sourceRows(s, list, lower)
    local rows, stands, gear, sets, rest, items = {}, {}, {}, {}, {}, 0
    local nexts = {}
    for _, e in ipairs(list) do
        if e.next then
            nexts[#nexts + 1] = e
        elseif e.base and e.item then
            gear[#gear + 1] = e
            items = items + 1
        elseif e.base then
            stands[#stands + 1] = e
        elseif e.kind == "gear" then
            gear[#gear + 1] = e
        elseif e.kind == "set" then
            sets[#sets + 1] = e
        else
            rest[#rest + 1] = e
        end
    end
    -- its base first, then what's named of it
    for _, e in ipairs(stands) do
        if e.other and not e.mistake then
            rows[#rows + 1] = { left = e.name, right = rightOf(e, lower), color = not e.origin and Infos.GREY or nil,
                tip = e.tip }
        end
    end
    local base = s.numbers and s.numbers()
    -- (none at 0: a shaman's ranged attack power, the bracers' alone, had said « Base 0 »; the review of 2026-11-21)
    if #stands == 0 and items == 0 and base and base ~= 0 and #gear + #sets + #rest + #nexts > 0 then
        rows[#rows + 1] = { left = baseName(s.sources), right = number(base) }
    end
    for _, e in ipairs(stands) do
        if not e.other then
            rows[#rows + 1] = { left = e.name, right = rightOf(e, lower), tip = e.tip, match = e.match }
        end
    end
    -- what the card can't account for of the game's base, in red, the foot saying it's the addon's to be reported
    for _, e in ipairs(stands) do
        if e.mistake then
            rows[#rows + 1] = { left = e.name, right = Infos.Color((e.points > 0 and "+" or "")
                .. (e.percent and percentText(e.points) or number(e.points)), Infos.BAD) .. " "
                .. ask(L.STAT_ADDON_ERROR_TIP), color = MISTAKE }
        end
    end
    -- the gear by slot, an item's own share before what it adds, its enchantment after
    local bySlot = {}
    for slot = FIRST_SLOT, LAST_SLOT do
        for _, own in ipairs({ true, false }) do
            for _, e in ipairs(gear) do
                if e.slot == slot and (e.base == true) == own then
                    bySlot[#bySlot + 1] = e
                end
            end
        end
    end
    for _, e in ipairs(gear) do
        if not e.slot then
            bySlot[#bySlot + 1] = e
        end
    end
    groupRows(rows, L.STAT_GEAR, bySlot, lower)
    groupRows(rows, L.STAT_SETS, sets, lower)
    -- what a set's next pieces would give, after what the sets give: not had yet, so in grey, its figure too, and in
    -- no sum
    for _, e in ipairs(nexts) do
        rows[#rows + 1] = { left = e.name, right = bare(rightOf(e)), indent = #sets > 1, color = Infos.GREY,
            rightColor = Infos.GREY, tip = e.tip }
    end
    if #rest > 0 then
        if #rows > 0 then
            rows[#rows + 1] = { rule = true }
        end
        -- (no sum of changes that multiply each other: the haste's, the speed's)
        rows[#rows + 1] = { left = L.STAT_BONUS, right = s.sources.multiplies and "" or sumOf(rest, lower),
            group = true }
        for _, e in ipairs(rest) do
            rows[#rows + 1] = { left = e.name, right = rightOf(e, lower), indent = true,
                color = e.mistake and MISTAKE or (e.other or e.idle) and Infos.GREY or nil, tip = e.tip }
        end
    end
    return rows
end

-- The middle and the right of the card: the sheet's texts, cut; figures on the right where the value has some.
local function cardTexts(data, s)
    local into = { gives = {}, is = {}, notes = {} }
    local texts, onlyIs = {}, false
    if s.texts then
        texts, onlyIs = s.texts()
    end
    for _, text in ipairs(texts) do
        if onlyIs then
            into.is[#into.is + 1] = text
        else
            cut(text, into)
        end
    end
    -- an attack table's bars first (Tried.Bars: the rolls of its kind, level by level), its « À savoir » wider for
    -- them, the asterisk of what holds for every row of them on the column's title
    local rolls = s.bars and s.bars()
    if rolls then
        data.about[#data.about + 1] = { bars = rolls }
        data.aboutWide = true
        if rolls.ask then
            data.aboutTitle = data.aboutTitle .. " " .. rolls.ask
        end
    end
    -- first what's worth reaching, level by level (Ikar 2026-11-20: "dans l'info box tous les lvl, la liste,
    -- comment, pourquoi"): each level's numeral and whom it's against, its rows, reached in green or what's missing;
    -- the target's own rows under the raid boss's (Caps.lua's targetTier); what a weapon's skill short adds; how the
    -- figures are had, what the numerals are, and why they're worth reaching
    local caps = s.caps and s.caps()
    if caps then
        local function line(c)
            local said = c.label .. (c.why and (" " .. ask(c.why)) or "")
            -- (where the character stands, after a ceiling's figure: Caps.lua's stands)
            if c.tail then
                said = said .. Infos.Color(" · " .. c.tail, c.good and Infos.GOOD or "ffc9a359")
            end
            if c.fact then
                return said
            end
            return said .. " — "
                .. (c.reached and Infos.Color(L.STAT_CAP_REACHED, Infos.GOOD)
                    or Infos.Color(string.format(L.STAT_CAP_MISSING, c.missing), "ffffffff"))
        end
        -- (what the rows under each level are, said once above them)
        if caps.lead then
            data.about[#data.about + 1] = { text = caps.lead }
        end
        for n, t in ipairs(caps.tiers) do
            if #t.rows > 0 then
                local who = string.format(t.boss and L.STAT_TIER_BOSS or L.STAT_TIER_LEVEL, t.level)
                local lines = { Infos.Color(ROMAN[n], TIER) .. " " .. who }
                for _, c in ipairs(t.rows) do
                    lines[#lines + 1] = line(c)
                end
                data.about[#data.about + 1] = { text = table.concat(lines, "\n") }
            end
        end
        -- (the target's rows, under the raid boss's and before the notes: a weapon's skill's says « les chiffres
        -- ci-dessus », the target's among them; a skull's level « ?? », its question after it)
        if caps.target and #caps.target.rows > 0 then
            local who = string.format(L.STAT_CAP_TARGET, caps.target.skull and "??" or tostring(caps.target.level))
            if caps.target.skull then
                who = who .. " " .. ask(Tried.RollTitle("SKULL"))
            end
            local lines = { who }
            for _, c in ipairs(caps.target.rows) do
                lines[#lines + 1] = line(c)
            end
            data.about[#data.about + 1] = { text = table.concat(lines, "\n") }
        end
        for _, c in ipairs(caps.notes) do
            data.about[#data.about + 1] = { text = c.note }
        end
        -- (how and why on one line, their text in the game's tooltip on its hover: StatCard.lua. Ikar 2026-11-22: "crit
        -- hit defense and armor have disproportionate amount of text", then "hover to see details")
        data.about[#data.about + 1] = { text = L.STAT_DETAILS, details = {
            Infos.Color(L.STAT_TIER_HOW, TIER) .. " " .. caps.how .. " "
                .. (caps.unnumbered and L.STAT_TIERS_NONE or L.STAT_TIERS),
            Infos.Color(L.STAT_TIER_WHY, TIER) .. " " .. caps.goal } }
    end
    for _, text in ipairs(into.is) do
        data.about[#data.about + 1] = { text = text }
    end
    -- (what the card says of its own after them: what a block does)
    for _, text in ipairs(s.knows and s.knows() or Tried.NONE) do
        data.about[#data.about + 1] = { text = text }
    end
    -- what a point of each attribute that raises it gives, under the sheet's « Augmenté par »
    local lines = {}
    if s.ratios then
        s.ratios(lines, s)
    end
    if #lines > 0 then
        data.about[#data.about + 1] = { text = table.concat(lines, "\n") }
    end
    if s.more then
        -- its own lines, as it writes them under a tooltip
        s.more({ AddLine = function(_, text)
            data.about[#data.about + 1] = { text = text, color = Infos.WHITE }
        end })
    end
    for _, text in ipairs(into.notes) do
        data.about[#data.about + 1] = { text = text }
    end
    local figures = s.gives and s.gives() or {}
    if #figures > 0 then
        data.tiles = figures
    else
        for _, text in ipairs(into.gives) do
            data.effects[#data.effects + 1] = { text = text }
        end
    end
end

-- (for the files after this one)
Shared.MISTAKE, Shared.cardTexts, Shared.sourceRows = MISTAKE, cardTexts, sourceRows
