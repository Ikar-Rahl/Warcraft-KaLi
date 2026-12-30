-- KaLi HUD's attributes: the panel of 2026-11-26: the « A % + B » lines and the others. Its head takes what it uses of
-- the files before it, in the TOC's order (Base.lua's Shared).
local _, ns = ...
local Shared = ns.StatsShared
local Format, Infos, L, floor, Stats, G = Shared.Format, Shared.Infos, Shared.L, Shared.floor, Shared.Stats, Shared.G
local number, hasMana, LIST, read, Tried = Shared.number, Shared.hasMana, Shared.LIST, Shared.read, Shared.Tried
local hasBit, percentText, UNKNOWN, ask = Shared.hasBit, Shared.percentText, Shared.UNKNOWN, Shared.ask
local RATIOS, sourceRows, WOULD_HEX = Shared.RATIOS, Shared.sourceRows, Shared.WOULD_HEX
local STAT_BY_KEY, tallyWith, plainText = Shared.STAT_BY_KEY, Shared.tallyWith, Shared.plainText
local mergeRows = Shared.mergeRows

-- ---------- The panel of 2026-11-26 ----------
-- (Ikar 2026-11-26, over ten sketches: the damage and the healing as « A % + B », "note the 7 magic, healing done,
-- healing received and physical damage as A% + B simply"; the physical damage a line of its own; "add the threat and
-- damage reduction", "add camo", "add epine, in damage column", "attack againt a type", "use ilvl simply, in general,
-- the card will have the notes, inputs all the equipement. no output"; the damage a second, melee and ranged; Main
-- gauche with two weapons alone, Distance with a ranged weapon alone; "stick to existing patern, don't reinvent".)

-- A value its sources alone make (`holder`: a value with sources), with what is tried in place or not (`what`): the
-- share of a whole its rows make in percent (a product: they multiply each other), their points (a sum), and how many
-- rows have no figure. None in a fight, when the game hides the auras' figures.
function Tried.Tally(holder, what)
    local share, points, unknown, stands = 1, 0, 0, nil
    for _, e in ipairs((tallyWith(holder, what))) do
        if type(e.points) == "number" and not e.idle then
            share, points = share * (1 + e.points / 100), points + e.points
            stands = e.stands and (stands or 0) + e.points or stands
        elseif not e.idle and not e.other then
            unknown = unknown + 1
        end
    end
    return (share - 1) * 100, points, unknown, stands
end

-- A share and points as the line writes them (« +10 % + 7 »): a part at 0 left out, « 0 » for none; the share green
-- raised and red lowered (`lower`: the other way, the damage taken's), the points so too, but where they're a total the
-- sheet writes white (`plain`: a spell power's, the healing's).
-- (no list nor function made at each line's reading: the profile of 2026-11-27)
function Tried.Hue(v, lower)
    return (v > 0) ~= (lower == true) and Infos.GOOD or Infos.BAD
end
function Tried.DualText(share, points, lower, plain)
    local first
    local v = floor(share * 10 + 0.5) / 10
    if v ~= 0 then
        first = Infos.Color((v > 0 and "+" or "") .. percentText(v), Tried.Hue(v, lower))
    end
    local p = floor(points + 0.5)
    if p ~= 0 then
        local text
        if first then
            text = (p > 0 and "+ " or "- ") .. number(math.abs(p))
        else
            text = (p > 0 and not plain and "+" or "") .. number(p)
        end
        text = plain and text or Infos.Color(text, Tried.Hue(p, lower))
        return first and (first .. " " .. text) or text
    end
    return first or "0"
end

-- A « A % + B » line's share and points now (`s.dual`: the share's holder or the game's figure of it, `gameShare`; the
-- points' holder, the game's figure of them, `gamePoints`); nil in a fight where a part is its sources' alone.
-- In a fight, where the game hides the effects on the character (its documentation's SecretWhenUnitAuraRestricted), a
-- share its sources alone make as it was before the fight, the points the game's own live, and true for it (`kept`:
-- the spells' and the healing done's; Ikar 2026-11-26: "every single stat change during combat, if it is possible and
-- permitted by blizard", then "agreed"); nil where the points are counted too.
Tried.keptShare = {}
function Tried.DualNow(s)
    local d = s.dual
    local share = d.gameShare and d.gameShare()
    local points = d.gamePoints and d.gamePoints()
    if (share == nil and d.share or points == nil and d.points) and ns.InCombat() then
        local kept = Tried.keptShare[s.key]
        if share == nil and d.share and kept and points ~= nil then
            return kept, points, true
        end
        return nil
    end
    if share == nil and d.share then
        share = (Tried.Tally(d.share))
        Tried.keptShare[s.key] = share
    end
    if points == nil and d.points then
        points = select(2, Tried.Tally(d.points))
    end
    return share or 0, points or 0
end
-- A « A % + B » line's own reading and what it would be (its value and its would, bound to it).
function Tried.Dual(s)
    s.value = function()
        return Tried.DualValue(s)
    end
    s.would = function(tried)
        return Tried.DualLine(s, tried)
    end
    return s
end
-- Its value as the line writes it; in a fight, its share kept, the game's question after it (Tried.DualNow).
function Tried.DualValue(s)
    local share, points, kept = Tried.DualNow(s)
    if share == nil then
        return nil
    end
    local text = Tried.DualText(share, points, s.dual.lower, s.dual.plain)
    return kept and (text .. " " .. ask(L.STAT_WHY_FIGHT_SHARE)) or text
end
-- What its line would say with what is tried in place (`tried`, Tried.With's): the share by what the sources tried make
-- of it beside what they make now (their products' ratio, the game's figure raised by it), the points by their change
-- (the value `pointsKey`'s own sum, Tried.Change, or the holder's); the question where a source tried has no figure;
-- nil where it wouldn't change.
function Tried.DualWould(s, tried)
    local d = s.dual
    local share, points = Tried.DualNow(s)
    if share == nil then
        return nil
    end
    local asked = false
    if d.share then
        local nowShare, _, nowUnknown = Tried.Tally(d.share, nil)
        local wouldShare, _, wouldUnknown = Tried.Tally(d.share, tried)
        share = (100 + share) * (100 + wouldShare) / (100 + nowShare) - 100
        asked = wouldUnknown > nowUnknown
    end
    if d.pointsKey then
        local was = Tried.would
        Tried.would = tried
        local ok, delta = pcall(Tried.Change, d.pointsKey)
        Tried.would = was
        if not ok then
            error(delta, 0)
        end
        points = points + delta
        asked = asked or (tried.changeDoubts and tried.changeDoubts[d.pointsKey]) ~= nil
    elseif d.points then
        local _, nowPoints, nowUnknown = Tried.Tally(d.points, nil)
        local _, wouldPoints, wouldUnknown = Tried.Tally(d.points, tried)
        points = points + wouldPoints - nowPoints
        asked = asked or wouldUnknown > nowUnknown
    end
    return share, points, asked
end
function Tried.DualLine(s, tried)
    local share, points, asked = Tried.DualWould(s, tried)
    if share == nil then
        return nil
    elseif asked then
        return UNKNOWN
    end
    local figure = Tried.DualText(share, points, s.dual.lower, s.dual.plain)
    if plainText(figure) == plainText((read(s))) then
        return nil
    end
    -- (which way: the share's and the points' changes, both ways mixed)
    local nowShare, nowPoints = Tried.DualNow(s)
    return Tried.WithArrow(Infos.Color(plainText(figure), WOULD_HEX),
        Tried.Both(share - (nowShare or 0), points - (nowPoints or 0)), s.dual.lower)
end

-- Its card's sources as a table, the regenerations' (Stats.RegenTable): « Part » and « Points » over two columns, each
-- source's row its figure in its column (one in both, both), grouped as the other cards' (sourceRows), a dash where it
-- gives nothing; the total under them. With what is tried, the table as it would be beside it (mergeRows), the head
-- the line's (showCard). A line of two kinds of points, its own columns and totals (`columns`, `totals`: the creature
-- types').
function Tried.DualCard(data, s, tried)
    local d = s.dual
    local DASH = Infos.Color("-", "ff808080")
    local function rowsOf(what)
        local groups, order, rows = {}, {}, {}
        local function put(holder, column)
            local current = ""
            -- (with what is tried, what the game's sums leave over as it is, the same in both, as wouldBe's: the review
            -- of 2026-11-26, a spell power's « Autres » gone under the pointer)
            local list = tallyWith(holder, what)
            if what then
                for _, e in ipairs((tallyWith(holder, nil))) do
                    if e.other then
                        list = Tried.Copied(list)
                        list[#list + 1] = e
                    end
                end
            end
            for _, row in ipairs(sourceRows(holder, list, d.lower)) do
                if row.group then
                    current = row.left
                end
                local g = groups[current]
                if not g then
                    g = { rows = {}, byName = {} }
                    groups[current], order[#order + 1] = g, current
                end
                if row.group then
                    g.head = g.head or row
                elseif not row.rule then
                    local same = g.byName[row.left]
                    if not same then
                        same = { left = row.left, cells = { DASH, DASH }, indent = row.indent, tip = row.tip,
                            color = row.color, match = row.match }
                        g.byName[row.left], g.rows[#g.rows + 1] = same, same
                    end
                    same.cells[column] = row.right
                end
            end
        end
        if d.share then
            put(d.share, 1)
        end
        local points = d.pointsKey and STAT_BY_KEY[d.pointsKey] or d.points
        if points then
            put(points, 2)
        end
        for _, name in ipairs(order) do
            local g = groups[name]
            if g.head then
                rows[#rows + 1] = { left = g.head.left, cells = {}, group = true }
            end
            for _, r in ipairs(g.rows) do
                rows[#rows + 1] = r
            end
        end
        local share, points, asked, kept
        if d.totals then
            share, points, asked = d.totals(what)
        elseif what then
            share, points, asked = Tried.DualWould(s, what)
        else
            share, points, kept = Tried.DualNow(s)
        end
        if share then
            -- (the first column a share, but where both are points; in a fight one kept from before it, asked)
            local function part(v, column)
                if asked then
                    return UNKNOWN
                elseif column == 1 and kept then
                    return Tried.DualText(v, 0, d.lower, d.plain) .. " " .. ask(L.STAT_WHY_FIGHT_SHARE)
                elseif floor(v * 10 + 0.5) == 0 then
                    return DASH
                end
                return column == 1 and not d.totals and Tried.DualText(v, 0, d.lower, d.plain)
                    or Tried.DualText(0, v, d.lower, d.plain)
            end
            rows[#rows + 1] = { rule = true }
            rows[#rows + 1] = { left = L.STAT_TOTAL, cells = { part(share, 1), part(points, 2) }, total = true }
        end
        return rows
    end
    data.sourcesTitle = L.STAT_SOURCES
    data.columns = d.columns and d.columns() or { L.STAT_COL_SHARE, L.STAT_COL_POINTS }
    data.sources = rowsOf(nil)
    if tried then
        data.sources, data.wide = mergeRows(data.sources, rowsOf(tried)), true
        return
    end
    -- nothing gives it, its total nothing in both columns: « Aucune », no table, as every value at its nothing (Ikar's
    -- screenshot of 2026-11-27: the physical damage's « Total - - » alone); never in a fight (Tried.NoRows)
    for _, row in ipairs(data.sources) do
        if not row.rule and not (row.total and row.cells[1] == DASH and row.cells[2] == DASH) then
            return
        end
    end
    data.columns, data.sources = nil, Tried.NoRows()
end

-- A holder of sources: a value no line shows, whose rows a line tallies (Tried.Tally).
function Tried.Holder(key, spec)
    return { key = key, sources = spec }
end
-- (one school's bit in a mask of them, the physical's the first)
function Tried.InSchool(school)
    return function(misc)
        return hasBit(misc, school)
    end
end

-- Each school's spell power with its share: the damage done by a share on that school (79), the spell power its
-- points (the game's own, its sources the line's own, Tried.Change); a wand's or a bow's own share none of the spells'
-- (Tried.AttacksOf), the paladin's two-handed weapon's all the Holy's, its text's
for _, r in ipairs({ { "ARCANE", 6 }, { "FIRE", 2 }, { "FROST", 4 }, { "NATURE", 3 }, { "SHADOW", 5 }, { "HOLY", 1 } }) do
    local s = STAT_BY_KEY["SPELLPOWER_" .. r[1]]
    local inSchool = Tried.InSchool(r[2])
    s.dual = { share = Tried.Holder("SHARE_" .. r[1], { gear = {}, flat = { [79] = true }, percent = true, noBase = true,
        multiplies = true,
        misc = function(misc, _, spell) return inSchool(misc) and Tried.AttacksOf(spell) ~= "r" end }),
        gamePoints = s.total, pointsKey = s.key, plain = true }
    Tried.Dual(s)
    s.tip = function() return L.STAT_DUAL_SPELLS_TIP end
end
-- The healing done, its share the talents' and the effects' (136) and its points the spell healing (the sheet's, its
-- sources the old line's, now off the folder: Soins des sorts); the healing taken, its share by a share of each heal
-- (118) and its points those added to each (115, the old line Soins reçus par soin's). The old lines retired: out of
-- the folder, a copy on the bar kept (`retired`).
do
    local done, taken = STAT_BY_KEY.HEALDONE, STAT_BY_KEY.HEALTAKEN
    done.dual = { share = done, gamePoints = function() return ns.Plain(GetSpellBonusHealing()) end,
        pointsKey = "SPELLHEALING", plain = true }
    taken.dual = { share = taken, points = STAT_BY_KEY.HEALTAKEN_FLAT }
    Tried.Dual(done)
    Tried.Dual(taken)
    STAT_BY_KEY.SPELLHEALING.retired, STAT_BY_KEY.HEALTAKEN_FLAT.retired = true, true
end

-- A new line: in the list, by its key, its card's sources from its spec.
function Tried.AddLine(s)
    LIST[#LIST + 1] = s
    STAT_BY_KEY[s.key] = s
    return s
end

-- The physical damage, « Dégâts » under « Physique »: the game's share of each hit (UnitDamage's multiplier) and its
-- points (its bonuses), their sources the physical damage's own (Tried.PHYSICAL_SHARE, Tried.PHYSICAL)
Tried.AddLine(Tried.Dual({ key = "PHYSICAL", name = function() return G("DAMAGE", "Damage") end,
    sources = Tried.PHYSICAL_SHARE.sources,
    dual = { share = Tried.PHYSICAL_SHARE, points = Tried.PHYSICAL,
        gameShare = function()
            local pct = select(7, ns.Plain(UnitDamage("player")))
            return type(pct) == "number" and (pct - 1) * 100 or nil
        end,
        gamePoints = function()
            local _, _, _, _, pos, neg = ns.Plain(UnitDamage("player"))
            return type(pos) == "number" and pos + (neg or 0) or nil
        end },
    tip = function() return L.STAT_PHYSICAL_TIP end }))

-- The damage taken (Atténuation): by a share (87) and by points (14) on each physical blow, lowered green
Tried.AddLine(Tried.Dual({ key = "DAMAGETAKEN", name = function() return L.STAT_DAMAGETAKEN end,
    sources = { gear = {}, flat = { [87] = true }, percent = true, noBase = true, multiplies = true,
        misc = Tried.IsPhysical },
    dual = { share = Tried.Holder("DAMAGETAKEN_SHARE", { gear = {}, flat = { [87] = true }, percent = true,
        noBase = true, multiplies = true, misc = Tried.IsPhysical }),
        points = Tried.Holder("DAMAGETAKEN_POINTS", { gear = {}, flat = { [14] = true }, noBase = true,
            misc = Tried.IsPhysical }), lower = true },
    tip = function() return L.STAT_DAMAGETAKEN_TIP end }))

-- A value its sources alone make, a sum or a share: its line, what it would be (a tally with what is tried), its card's
-- sources the spec's own. (`write` is given what the value stands on too, `spec.stands`, nil where it has none.)
function Tried.SumLine(key, name, spec, write, tip, available)
    local s = { key = key, name = name, sources = spec, tip = tip, available = available }
    local holder = Tried.Holder(key, spec)
    local function figure(what)
        local share, points, unknown, stands = Tried.Tally(holder, what)
        return spec.multiplies and share or points, unknown, stands
    end
    s.value = function()
        if ns.InCombat() then
            return nil
        end
        local v, _, stands = figure(nil)
        return write(v, stands)
    end
    s.would = function(tried)
        local now, nowUnknown = figure(nil)
        local would, wouldUnknown, stands = figure(tried)
        if wouldUnknown > nowUnknown then
            return UNKNOWN
        end
        local text = write(would, stands)
        if plainText(text) == plainText((read(s))) then
            return nil
        end
        return Tried.WithArrow(Infos.Color(plainText(text), WOULD_HEX), would - now)
    end
    s.figure = function()
        local v, _, stands = figure(nil)
        return v, stands
    end
    return Tried.AddLine(s)
end
-- (a signed share, white: more threat isn't better or worse; points; a level, signed)
function Tried.ShareWhite(v)
    v = floor(v * 10 + 0.5) / 10
    return v == 0 and "0 %" or ((v > 0 and "+" or "") .. percentText(v))
end
function Tried.Points(v)
    return number(floor(v + 0.5))
end
function Tried.Signed(v)
    v = floor(v + 0.5)
    return v > 0 and Infos.Color("+" .. number(v), Infos.GOOD) or v < 0 and Infos.Color(number(v), Infos.BAD) or "0"
end
-- shown only when the character has some (Ikar: "add camo"), the line kept while a fight hides it
-- (what it has measured on the gear's, the auras' and the talents' events, Tried.Measure, never at each asking: the
-- folder's section titles ask it at each of its layouts, a hover's lines turning blue laying it out again, 18 readings
-- of the sources each time; the profile of 2026-11-26)
Tried.some = {}
function Tried.WhenSome(key)
    Tried.some[#Tried.some + 1] = key
    return function()
        return STAT_BY_KEY[key].had == true
    end
end
function Tried.Measure()
    if ns.InCombat() then
        return
    end
    -- (what the event may have changed of what is kept, checked first: run before the lines are read again)
    Tried.Check()
    for _, key in ipairs(Tried.some) do
        local s = STAT_BY_KEY[key]
        local ok, v = pcall(s.figure)
        s.had = ok and type(v) == "number" and (v >= 0.5 or v <= -0.5)
    end
end

-- The threat (Général): its share on all the character does, the physical among it (10, misc its schools)
Tried.SumLine("THREAT", function() return L.STAT_THREAT end, { gear = {}, flat = { [10] = true }, percent = true,
    noBase = true, multiplies = true, misc = Tried.IsPhysical }, Tried.ShareWhite,
    function() return L.STAT_THREAT_TIP end)
-- The thorns (Physique): the damage done back to whoever strikes, each blow (15)
Tried.SumLine("THORNS", function() return L.STAT_THORNS end, { gear = {}, flat = { [15] = true }, noBase = true },
    Tried.Points, function() return L.STAT_THORNS_TIP end)
-- The stealth and its detection (Général), when some
-- (misc 0 alone: 1 is the traps', the rogues' Detect Traps a detection of 70 that isn't the stealth's; the review of
-- 2026-11-26)
function Tried.OfStealth(misc)
    return misc == 0
end
-- The whole of it for a rogue or a druid (Ikar 2026-12-30: "why can't we just show total camo level ?
-- instead of just a -50"), its ability's own points at its level whether it is on or not (Tried.Stealth), green or red
-- as something raises or lowers it, as an attribute; the changes alone, signed, for any other.
-- (in the game's points, the tooltips' levels a fifth of them: the note on its card; Ikar 2026-11-26, "add a note that
-- 1 level correspond to 5 points"; the level the whole comes to said there too)
Tried.STEALTH = 16
function Tried.StealthText(v, stands)
    if not stands then
        return Tried.Signed(v)
    end
    local text = Tried.Points(v)
    return v ~= stands and Infos.Color(text, Tried.Hue(v - stands)) or text
end
function Tried.StealthTip()
    local v, stands
    if not ns.InCombat() then
        v, stands = STAT_BY_KEY.STEALTH.figure()
    end
    if not stands then
        return L.STAT_STEALTH_TIP .. " " .. L.STAT_STEALTH_LEVEL
    end
    local level = floor(v * 2 + 0.5) / 10
    return L.STAT_STEALTH_TOTAL_TIP .. " " .. L.STAT_STEALTH_LEVEL .. " " .. string.format(L.STAT_STEALTH_AS,
        Tried.Points(v), level == floor(level) and number(level) or Format.Decimal(level, 1))
end
Tried.SumLine("STEALTH", function() return L.STAT_STEALTH end, { gear = {},
    flat = { [154] = true, [Tried.STEALTH] = true }, stands = Tried.STEALTH, noBase = true, misc = Tried.OfStealth },
    Tried.StealthText, function() return Tried.StealthTip() end, Tried.WhenSome("STEALTH"))
Tried.SumLine("STEALTH_DETECT", function() return L.STAT_STEALTH_DETECT end, { gear = {}, flat = { [17] = true },
    noBase = true, misc = Tried.OfStealth }, Tried.Signed,
    function() return L.STAT_STEALTH_DETECT_TIP .. " " .. L.STAT_STEALTH_LEVEL end, Tried.WhenSome("STEALTH_DETECT"))

-- Against a creature type, a type when the character has a bonus against it, a line each bonus (Ikar 2026-11-30:
-- "if they are separate, separate them"; one line had said « +150 PA · +85 sorts »): the attack power (102, misc a
-- mask of the types; the items' « Puissance d'attaque contre les morts-vivants », Forever's stats 125 to 132) at the
-- foot of the physical offense's column, the spells' damage (180; 133 to 140) at the magical's; each card titled with
-- its kind.
Tried.CREATURES = { { "BEAST", 1 }, { "DRAGONKIN", 2 }, { "DEMON", 3 }, { "ELEMENTAL", 4 }, { "GIANT", 5 },
    { "UNDEAD", 6 }, { "HUMANOID", 7 }, { "MECHANICAL", 9 } }
Tried.CREATURE_BONUSES = {
    { prefix = "VS_AP_", gear = "ITEM_MOD_ATTACK_POWER_VS_", aura = 102,
        kind = function() return G("STAT_ATTACK_POWER", "Attack Power") end },
    { prefix = "VS_SPELLS_", gear = "ITEM_MOD_SPELL_DAMAGE_VS_", aura = 180,
        kind = function() return G("STAT_SPELLPOWER", "Spell Power") end },
}
for _, c in ipairs(Tried.CREATURES) do
    local bit = c[2] - 1
    local function ofType(misc)
        return hasBit(misc, bit)
    end
    local function name()
        return L["CREATURE_" .. c[1]]
    end
    for _, b in ipairs(Tried.CREATURE_BONUSES) do
        local key = b.prefix .. c[1]
        local s = Tried.SumLine(key, name, { gear = { b.gear .. c[1] .. "_SHORT" }, flat = { [b.aura] = true },
            noBase = true, misc = ofType }, Tried.Signed, function() return L.STAT_VS_TIP end, Tried.WhenSome(key))
        s.title = function()
            return name() .. " · " .. b.kind()
        end
    end
end
-- whether a creature type's line shows, the attack power's or the spells' (`spells`): their sections' titles
function Stats.HasCreatureBonus(spells)
    local prefix = spells and "VS_SPELLS_" or "VS_AP_"
    for _, c in ipairs(Tried.CREATURES) do
        if STAT_BY_KEY[prefix .. c[1]].available() then
            return true
        end
    end
    return false
end

-- The hands: Main gauche with two weapons alone (a shield, a held item or none: no line), Distance with a ranged weapon
-- alone (Ikar 2026-11-26: "keep it only when you have a ranged weapon"); the main hand « Deux mains » with a two-handed
-- weapon. What the game says while a fight hides it kept.
function Tried.WornWeapon(slot)
    local link = GetInventoryItemLink("player", slot)
    local ok, _, _, _, equip, _, class = pcall(C_Item.GetItemInfoInstant, link or "")
    return link and ok and class == (Enum.ItemClass and Enum.ItemClass.Weapon or 2) and equip or nil
end
-- A ranged weapon that shoots as weapons do (« Distance »), and a wand, magic, its section among the spells (Ikar
-- 2026-11-28, of its sketch: "Let's go B")
function Stats.HasRanged()
    return Tried.WornWeapon(18) ~= nil and not Tried.Wand(18)
end
function Stats.HasWand()
    return Tried.WornWeapon(18) ~= nil and Tried.Wand(18)
end
STAT_BY_KEY.OFFHAND_DAMAGE.available = function()
    return Tried.WornWeapon(17) ~= nil
end
-- A shield: a blow is blocked with one alone, the game's own rule (the probe in play, 2026-11-28: none of 806 blows
-- on a shaman without one stopped whole, the sheet's 5.32 % beside; the partial blocks, uncounted then, apart since
-- 2026-11-29), the block's chance shown with one alone (Ikar the same day: "You can hide blocks when there is no
-- shield."), the enemy's blows counting none without one (Rolls.Taken).
function Tried.Shield(link)
    -- (by its link, or its number alone: a target's off hand, AttackTables.lua's TargetShield)
    if type(link) ~= "string" and type(link) ~= "number" then
        return false
    end
    local ok, _, _, _, _, _, class, subclass = pcall(C_Item.GetItemInfoInstant, link)
    return ok and class == (Enum.ItemClass and Enum.ItemClass.Armor or 4)
        and subclass == (Enum.ItemArmorSubclass and Enum.ItemArmorSubclass.Shield or 6)
end
function Tried.WornShield()
    return Tried.Shield(GetInventoryItemLink("player", 17))
end
Stats.HasShield = Tried.WornShield
STAT_BY_KEY.BLOCK.available = Stats.HasShield
STAT_BY_KEY.RANGED_DAMAGE.available = Stats.HasRanged
-- (their cards' sources: Tried.WeaponRows; `keep`, the card kept open)
STAT_BY_KEY.MAINHAND_DAMAGE.rows = function(keep)
    return Tried.WeaponRows(16, keep)
end
STAT_BY_KEY.OFFHAND_DAMAGE.rows = function(keep)
    return Tried.WeaponRows(17, keep)
end
STAT_BY_KEY.RANGED_DAMAGE.rows = function(keep)
    return Tried.WeaponRows(18, keep)
end
-- A power that isn't mana (rage, energy, focus): its regeneration the game's alone, which gives not its parts, its
-- sources first as every card's: « Aucune » at 0, else the class with the game's figure, asked (STAT_WHY_LEFT); the
-- mana's are its table's (Stats.RegenCard).
STAT_BY_KEY.REGEN.rows = function()
    if hasMana() then
        return nil
    end
    local v = ns.Plain(GetPowerRegen())
    if type(v) ~= "number" then
        return nil
    elseif v > -0.05 and v < 0.05 then
        return { { left = G("NONE", "None"), right = "", color = Infos.GREY } }
    end
    local className = UnitClass("player")
    return { { left = className, right = Format.Decimal(v, 1) .. " " .. ask(string.format(L.STAT_WHY_LEFT, className)) } }
end
STAT_BY_KEY.RANGED_ATTACK_AP.available = Stats.HasRanged
STAT_BY_KEY.MAINHAND_DAMAGE.name = function()
    if Tried.WornWeapon(16) == "INVTYPE_2HWEAPON" then
        return G("INVTYPE_2HWEAPON", "Two-Hand")
    end
    return G("INVTYPE_WEAPONMAINHAND", "Main Hand")
end

-- The damage a second, as the game's own sheet works it out (PaperDollFrame_CalculateDPS: the average hit by the
-- speed; no critical strike, no miss): the melee's both hands', the ranged's; what they would be with what is tried
-- (Tried.Hand, the hands' own), the game's question after an estimate
-- (its sum the guarded call's, no function made at each reading: the profile of 2026-11-27)
function Tried.DpsSum(slots)
    local sum, asked, any = 0, false, false
    for _, slot in ipairs(slots) do
        local low, high, speed, _, _, _, unsure
        if Tried.would then
            low, high, speed, _, _, _, unsure = Tried.Hand(slot)
        else
            if slot == 18 then
                speed, low, high = Tried.Shots()
            else
                local l1, h1, l2, h2 = ns.Plain(UnitDamage("player"))
                local s1, s2 = ns.Plain(UnitAttackSpeed("player"))
                if slot == 16 then
                    low, high, speed = l1, h1, s1
                else
                    low, high, speed = l2, h2, s2
                end
            end
        end
        if low == "unknown" then
            return nil, true
        elseif type(low) == "number" and type(high) == "number" and type(speed) == "number" and speed > 0 then
            sum, any, asked = sum + (low + high) / 2 / speed, true, asked or unsure == true
        end
    end
    return any and sum or nil, asked
end
function Tried.DpsOf(slots, tried)
    local was = Tried.would
    Tried.would = tried
    local ok, dps, estimate = pcall(Tried.DpsSum, slots)
    Tried.would = was
    if not ok then
        error(dps, 0)
    end
    return dps, estimate
end
-- A wand's damage (Ikar 2026-11-28, of its sketch: "Let's go B"): the ranged line's figure, named by its school with
-- the school's icon (a wand's own icon till its tooltip says it), its card « Baguette (Givre) », its sources and what
-- it would be a ranged weapon's (Tried.WeaponRows, Tried.HandLine), what its damage is said (RATIOS.WAND_DAMAGE).
Tried.WAND_ICON = "Interface\\Icons\\INV_Wand_01"
Tried.SCHOOL_ICONS = {}
for school = 2, 7 do
    Tried.SCHOOL_ICONS[school] = "Interface\\PaperDollInfoFrame\\SpellSchoolIcon" .. school
end
-- (the wand worn's school, its index and its name; nil with none worn or none said. The probe's too: KaLiHUD_Probe
-- counts a wand's shots by it)
function Tried.WornWandSchool()
    if Stats.HasWand() then
        return Tried.WandSchool(18)
    end
end
Stats.WandSchool = Tried.WornWandSchool
function Tried.WandName()
    local _, name = Tried.WornWandSchool()
    return name or L.STAT_WAND
end
function Tried.WandIcon()
    local school = Tried.WornWandSchool()
    return school and Tried.SCHOOL_ICONS[school] or Tried.WAND_ICON
end
Tried.AddLine({ key = "WAND_DAMAGE", name = Tried.WandName, icon = Tried.WAND_ICON, iconOf = Tried.WandIcon,
    title = function()
        local _, name = Tried.WornWandSchool()
        return name and (L.STAT_WAND .. " (" .. name .. ")") or L.STAT_WAND
    end,
    value = STAT_BY_KEY.RANGED_DAMAGE.value, available = Stats.HasWand,
    -- (its notes given here: the lines' were given theirs before it was added)
    ratios = RATIOS.WAND_DAMAGE,
    rows = function(keep)
        return Tried.WeaponRows(18, keep)
    end,
    would = function(tried)
        return Tried.HandLine(STAT_BY_KEY.WAND_DAMAGE, 18, tried)
    end })
for _, d in ipairs({ { "MELEE_DPS", { 16, 17 } }, { "RANGED_DPS", { 18 } }, { "WAND_DPS", { 18 } } }) do
    local s = { key = d[1], name = function() return G("STAT_DPS_SHORT", "DPS") end,
        tip = function() return L.STAT_DPS_TIP end, rows = function(keep) return Tried.DpsRows(d[2], keep) end }
    s.value = function()
        local dps = Tried.DpsOf(d[2], nil)
        return dps and Format.Decimal(dps, 1) or nil
    end
    s.would = function(tried)
        local dps, estimate = Tried.DpsOf(d[2], tried)
        if not dps then
            return estimate and UNKNOWN or nil
        end
        local text = Format.Decimal(dps, 1)
        if text == plainText((read(s))) then
            return nil
        end
        return Tried.WithArrow(Infos.Color(text, WOULD_HEX), dps - (Tried.DpsOf(d[2], nil) or 0))
            .. (estimate and " " .. UNKNOWN or "")
    end
    s.available = d[1] == "RANGED_DPS" and Stats.HasRanged or d[1] == "WAND_DPS" and Stats.HasWand or nil
    Tried.AddLine(s)
end
