-- What the game does as one thing comes or goes, held against what the cards say of it (UI/Hub/Infos/Stats/
-- Measure.lua; Ikar 2026-12-15: "rework then the stats with the better approaches"). A warrior of 23, the fake's. A
-- buff the data knows nothing of: its figures on the cards, by its name, the asterisk the first time, none once seen
-- again the same; one whose figure the data has wrong, corrected; right, nothing kept; two things at once, a fight, a
-- level gained, nothing said. The data mended since: what was measured against the old figure heard no more. A debuff's
-- stacks, an item in an empty slot, an item in place of another, an enchantment, a talent the data doesn't know, a
-- form. An aura whose amount the game says nowhere, then measured. The health's regeneration, sitting down no buff's
-- gift. The report's lines, /kh clear.
local F = FakeWoW
login()
local L, Stats, Measure = ns.L, ns.Stats, ns.Measure
-- the sheet's figures of this session, each what the case gives it
local figures = { health = 1013, crit = 6.25, strength = { 110, 110, 5, 0 }, armor = 1340, haste = 0 }
UnitHealthMax = function() return figures.health end
GetCritChance = function() return figures.crit end
GetMeleeHaste = function() return figures.haste end
UnitArmor = function() return 1200, figures.armor, figures.armor, 140 end
do
    local unitStat = UnitStat
    UnitStat = function(unit, i)
        if i == 1 then
            return unpack(figures.strength)
        end
        return unitStat(unit, i)
    end
    -- (two of it a point of strength, as the fake's game gives them)
    UnitAttackPower = function()
        return 49 + 2 * figures.strength[2], 20, 0
    end
end
local function kept()
    return (KaLiHUDDevDB.measures or {}).things or {}
end
-- the values and what is worn as they are now, read and held against the last reading
local function settle()
    readAnew()
    Measure.Check()
end
-- a line's row of that name, and the line's rest (« Autres », the addon's mistake), as its card has them
local function rowOf(key, name)
    local found, rest
    for _, e in ipairs(Stats.SourcesOf(stat(key)) or {}) do
        if tostring(e.name):find(name, 1, true) then
            found = e
        elseif e.mistake or e.other and not e.origin then
            rest = e
        end
    end
    return found, rest
end
local function aura(name, spell, more)
    local a = { name = name, spellId = spell, icon = 1, applications = 0, auraInstanceID = spell }
    for k, v in pairs(more or {}) do
        a[k] = v
    end
    return a
end
KaLiHUDDevDB.measures = nil
Measure.Clear()
settle()

-- a buff the data knows nothing of: 50 health and 2 % of critical strike
expect(not ns.EFFECTS[999001], "the case's unknown buff is one the data knows")
F.auras.HELPFUL[1] = aura("Faveur inconnue", 999001)
figures.health, figures.crit = 1063, 8.25
settle()
do
    local health, left = rowOf("HEALTH", "Faveur inconnue")
    local crit = rowOf("MELEE_CRIT", "Faveur inconnue")
    expect(health and health.points == 50 and not left, "an unknown buff's health isn't on its card by its name")
    expect(crit and math.abs(crit.points - 2) < 1e-6 and crit.percent, "nor its critical strike")
    expect(health and health.unsure and health.why == L.STAT_WHY_MEASURED:format("Faveur inconnue"),
        "seen once, it doesn't wear its asterisk: " .. tostring(health and health.why))
    expect(kept()["aura 999001"] and kept()["aura 999001"].name == "Sort 999001"
        and kept()["aura 999001"].lines.HEALTH.gave == 50, "what was measured isn't kept")
end
-- gone, the same seen again: confirmed; back, its figures sure
F.auras.HELPFUL[1] = nil
figures.health, figures.crit = 1013, 6.25
settle()
F.auras.HELPFUL[1] = aura("Faveur inconnue", 999001)
figures.health, figures.crit = 1063, 8.25
settle()
do
    local health, left = rowOf("HEALTH", "Faveur inconnue")
    expect(health and health.points == 50 and not health.unsure and not left, "seen again the same, it isn't sure")
end
-- another figure the next time (its caster's level): the last one, its asterisk back
F.auras.HELPFUL[1] = nil
figures.health, figures.crit = 1013, 6.25
settle()
F.auras.HELPFUL[1] = aura("Faveur inconnue", 999001)
figures.health, figures.crit = 1073, 8.25
settle()
do
    local health = rowOf("HEALTH", "Faveur inconnue")
    local crit = rowOf("MELEE_CRIT", "Faveur inconnue")
    expect(health and health.points == 60 and health.unsure and crit and not crit.unsure,
        "another figure isn't taken, or is taken as sure")
end
F.auras.HELPFUL[1] = nil
figures.health, figures.crit = 1013, 6.25
settle()

-- one the data has wrong: Strength of Earth's, 8076, given 2 by its points where the game gives 5; corrected, its own
-- figure no longer the data's
figures.strength = { 115, 115, 10, 0 }
F.auras.HELPFUL[1] = aura("Force de la Terre", 8076, { points = { 2 } })
settle()
do
    local row, left = rowOf("STRENGTH", "Force de la Terre")
    local m = (kept()["aura 8076"] or { lines = {} }).lines.STRENGTH
    expect(row and row.points == 5 and row.unsure and m and m.own == 2 and m.gave == 5,
        "a figure the data has wrong isn't corrected: " .. tostring(row and row.points))
    expect(left and left.points == 5, "the strength the fake's item gives is no longer left: " .. tostring(left
        and left.points))
end
-- the data mended since: its figure is the game's, what was measured against the old one isn't added to it
F.auras.HELPFUL[1].points = { 5 }
settle()
do
    local row = rowOf("STRENGTH", "Force de la Terre")
    expect(row and row.points == 5 and not row.unsure, "what was measured against another figure still counts: "
        .. tostring(row and row.points))
end
-- gone with the right figure: what was measured of it goes too
F.auras.HELPFUL[1] = nil
figures.strength = { 110, 110, 5, 0 }
settle()
expect(not kept()["aura 8076"], "a figure the data has right since is still kept")
-- right from the start: nothing kept, one more that agrees
do
    local agreed = KaLiHUDDevDB.measures.agreed
    figures.strength = { 112, 112, 7, 0 }
    F.auras.HELPFUL[1] = aura("Force de la Terre", 8076, { points = { 2 } })
    settle()
    expect(not kept()["aura 8076"] and KaLiHUDDevDB.measures.agreed == agreed + 1,
        "a buff whose figure is right is kept, or not counted")
    F.auras.HELPFUL[1] = nil
    figures.strength = { 110, 110, 5, 0 }
    settle()
end

-- one the data says gives 8 and the game nothing: no row of it, and what was measured of it kept as it goes, sure once
-- seen again, its card right from the moment it is back; one whose 8 the game sends after the judge has read: its gift
-- as it goes
do
    local function given()
        return (kept()["aura 8076"] or { lines = {} }).lines.STRENGTH
    end
    F.auras.HELPFUL[1] = aura("Force de la Terre", 8076, { points = { 8 } })
    settle()
    local row, left = rowOf("STRENGTH", "Force de la Terre")
    expect(not row and left and left.points == 5 and given() and given().own == 8 and given().gave == 0,
        "a buff that gives nothing is still on the card: " .. tostring(row and row.points))
    F.auras.HELPFUL[1] = nil
    settle()
    expect(given() and given().gave == 0 and given().n == 2, "a buff that gives nothing, gone, is forgotten: the data's "
        .. "figure would be on its card again")
    F.auras.HELPFUL[1] = aura("Force de la Terre", 8076, { points = { 8 } })
    readAnew()
    row, left = rowOf("STRENGTH", "Force de la Terre")
    expect(not row and left and left.points == 5, "back, it is on the card till the judge has read it")
    settle()
    figures.strength = { 118, 118, 13, 0 }
    settle()
    F.auras.HELPFUL[1], figures.strength = nil, { 110, 110, 5, 0 }
    settle()
    expect(not kept()["aura 8076"], "a figure the game sent late isn't the buff's as it goes: "
        .. tostring(given() and given().own) .. " said, " .. tostring(given() and given().gave) .. " given")
end

-- the game hiding the auras, out of a fight too (a battleground's match): one it hides reads as one gone, its strength
-- still there, then come for nothing; nothing said of it, nor held against the cards
do
    figures.strength = { 115, 115, 10, 0 }
    F.auras.HELPFUL[1] = aura("Force de la Terre", 8076, { points = { 5 } })
    settle()
    local agreed = KaLiHUDDevDB.measures.agreed
    F.aurasHidden = true
    settle()
    F.aurasHidden = nil
    settle()
    expect(not kept()["aura 8076"] and KaLiHUDDevDB.measures.agreed == agreed,
        "a buff the game hides is judged as one gone: " .. Measure.Text())
    F.auras.HELPFUL[1], figures.strength = nil, { 110, 110, 5, 0 }
    settle()
    expect(KaLiHUDDevDB.measures.agreed == agreed + 1, "the auras shown again, nothing is judged any more")
end

-- two things at once, a level gained with it, another place: nothing said of any; nor of one come in a fight
do
    local function nothing(what, label)
        expect(not kept()[label], what .. ": something is said of it")
        F.auras.HELPFUL = {}
        F.instance, figures.health = nil, 1013
        settle()
    end
    F.auras.HELPFUL = { aura("Deux à la fois", 999002), aura("Deux aussi", 999003) }
    figures.health = 1100
    settle()
    nothing("two buffs at once", "aura 999002")
    local level = UnitLevel
    UnitLevel = function() return 24 end
    F.auras.HELPFUL = { aura("Avec le niveau", 999004) }
    figures.health = 1100
    F.Fire("PLAYER_LEVEL_UP", 24)
    settle()
    UnitLevel = level
    F.Fire("PLAYER_LEVEL_UP", 23)
    nothing("a buff come with a level", "aura 999004")
    F.instance = { "Cœur du Magma", "raid", 409 }
    F.auras.HELPFUL = { aura("En entrant", 999005) }
    figures.health = 1100
    settle()
    nothing("a buff come with another place", "aura 999005")
    F.EnterCombat()
    F.auras.HELPFUL = { aura("Pendant le combat", 999014) }
    figures.health = 1100
    F.LeaveCombat()
    settle()
    nothing("a buff come in a fight, none of it read there", "aura 999014")
    F.EnterCombat()
    F.auras.HELPFUL = { aura("En combat", 999006) }
    figures.health = 1100
    Measure.Check()
    F.LeaveCombat()
    settle()
    nothing("a buff come in a fight", "aura 999006")
end

-- a debuff's stacks are another thing than the same without: Sunder Armor (11971), each its own figure; two stacks in
-- place of one, off by so much, the report's alone
do
    local spell = 11971
    F.auras.HARMFUL[1] = aura("Fracasser armure", spell, { applications = 3, isHarmful = true, points = { -300 } })
    figures.armor = 1340 - 360
    settle()
    local row = rowOf("ARMOR", "Fracasser armure")
    expect(row and row.points == -360 and kept()["aura 11971 x3"], "a debuff's stacks aren't measured as theirs: "
        .. tostring(row and row.points))
    F.auras.HARMFUL[1] = aura("Fracasser armure", spell, { applications = 4, isHarmful = true, points = { -400 } })
    figures.armor = 1340 - 500
    settle()
    local swap = KaLiHUDDevDB.measures.swaps[1]
    expect(not kept()["aura 11971 x4"] and swap and swap.from == "aura 11971 x3" and swap.to == "aura 11971 x4"
        and swap.lines.ARMOR == -100, "a stack more isn't the report's alone")
    F.auras.HARMFUL = {}
    figures.armor = 1340
    settle()
    expect(kept()["aura 11971 x4"] and kept()["aura 11971 x4"].lines.ARMOR.gave == -500, "its last stack, gone, isn't "
        .. "measured as that many")
    KaLiHUDDevDB.measures.swaps = {}
end

-- an aura whose amount the game says nowhere (one that grows with its caster's level, another's, without words: 3149):
-- the whole of it measured, its question answered
do
    expect((ns.EFFECTS[3149] or ""):find("^1,1;29:0:0:0:[%d.]+@"), "the data's 3149 isn't a strength growing with a level")
    F.auras.HELPFUL[1] = aura("Montant tu", 3149, { isFromPlayerOrPlayerPet = false })
    figures.strength = { 119, 119, 14, 0 }
    settle()
    local row, left = rowOf("STRENGTH", "Montant tu")
    expect(row and row.points == 9 and row.why == L.STAT_WHY_MEASURED:format("Montant tu") and left
        and left.points == 5, "an amount the game says nowhere isn't measured: " .. tostring(row and row.points))
    F.auras.HELPFUL[1] = nil
    figures.strength = { 110, 110, 5, 0 }
    settle()
end

-- the haste, whose changes multiply: 15 % beside another's 10, the game's whole 26.5
do
    F.auras.HELPFUL = { aura("Première hâte", 999007) }
    figures.haste = 10
    settle()
    F.auras.HELPFUL[2] = aura("Seconde hâte", 999008)
    figures.haste = 26.5
    settle()
    local first, second = rowOf("MELEE_HASTE", "Première"), rowOf("MELEE_HASTE", "Seconde")
    expect(first and math.abs(first.points - 10) < 1e-6 and second and math.abs(second.points - 15) < 1e-6,
        "a haste beside another isn't measured by its share: " .. tostring(second and second.points))
    -- (the first enchantment of two percent swapped for one that gives none of it: as the cards say, nothing learned)
    do
        local link, enchant = GetInventoryItemLink, 999201
        GetInventoryItemLink = function(unit, slot)
            return slot == 13 and "|cffffffff|Hitem:700400:" .. enchant .. ":::::::23::::|h[Hâtif]|h|r" or link(unit, slot)
        end
        ns.EFFECTS[999034], ns.ENCHANTS[999201], ns.ENCHANTS[999202] = "1,1;193:0:0:0:2", "s:999034", "A:1"
        figures.haste = (1.265 * 1.02 - 1) * 100
        settle()
        Measure.Forget()
        settle()
        local n, agreed = #KaLiHUDDevDB.measures.swaps, KaLiHUDDevDB.measures.agreed
        enchant, figures.haste = 999202, 26.5
        settle()
        expect(#KaLiHUDDevDB.measures.swaps == n and KaLiHUDDevDB.measures.agreed == agreed + 1,
            "a haste's enchantment swapped for another is said to be wrong: " .. Measure.Text())
        GetInventoryItemLink, ns.EFFECTS[999034], ns.ENCHANTS[999201], ns.ENCHANTS[999202] = link, nil, nil, nil
        settle()
    end
    -- (the two multiplied, which what is tried is added to)
    local _, t = ns.StatsShared.tallyWith(stat("MELEE_HASTE"), nil)
    expect(t and math.abs(t.product - 1.265) < 1e-6, "what is measured of a haste isn't in what its raises come to: "
        .. tostring(t and t.product))
    F.auras.HELPFUL = {}
    figures.haste = 0
    settle()
end

-- the health's regeneration as one stands, whatever the character did as the game worked it out (Tried.
-- HealthStanding): sitting down isn't the gift of a buff come with it; 10 in 5 s the data doesn't know are; a share the
-- card names without what it comes to (Pure Water's 50 % of it, 8384) isn't said in points
do
    local healthRegen, healthSpirit, out, within = GetHealthRegen, GetHealthRegenFromSpirit, 3, 0
    GetHealthRegen = function() return out, within end
    GetHealthRegenFromSpirit = function() return 4, 0 end
    settle()
    local agreed = KaLiHUDDevDB.measures.agreed
    F.auras.HELPFUL, out = { aura("Assis avec", 999012) }, 4
    settle()
    expect(not kept()["aura 999012"] and KaLiHUDDevDB.measures.agreed == agreed + 1,
        "sitting down is said to be the gift of the buff come with it")
    F.auras.HELPFUL, out = {}, 3
    settle()
    F.auras.HELPFUL, out, within = { aura("Régénérant", 999013) }, 5, 2
    settle()
    local row, left = rowOf("HEALTH_REGEN", "Régénérant")
    expect(row and row.points == 10 and not left and kept()["aura 999013"]
        and kept()["aura 999013"].lines.HEALTH_REGEN.gave == 10, "an unknown buff's health isn't measured")
    F.auras.HELPFUL, out, within = {}, 3, 0
    settle()
    F.auras.HELPFUL, out = { aura("Eau pure", 8384, { points = { 50, 5 } }) }, 4.5
    settle()
    local water = rowOf("HEALTH_REGEN", "Eau pure")
    expect(water and water.share == 0.5 and not water.points and not kept()["aura 8384"],
        "a share the card names without its worth is measured in points: " .. tostring(water and water.points))
    F.auras.HELPFUL = {}
    GetHealthRegen, GetHealthRegenFromSpirit = healthRegen, healthSpirit
    settle()
end

-- an item in an empty slot (a trinket, its effect unread), its name on the card; another in its place, the report's
-- alone; an enchantment on it; a chance the character hasn't at all without it (a weapon to parry with), not its gift
do
    local trinket, worn, enchant = 13, nil, 0
    local link = GetInventoryItemLink
    GetInventoryItemLink = function(unit, slot)
        if slot == trinket then
            return worn and ("|cffffffff|Hitem:%d:%d::::::::23::::|h[Bibelot]|h|r"):format(worn, enchant) or nil
        end
        return link(unit, slot)
    end
    local parry, had = GetParryChance, 0
    GetParryChance = function() return had end
    settle()
    worn, figures.health, had = 700100, 1053, 5
    settle()
    local row = rowOf("HEALTH", "Bibelot")
    expect(row and row.points == 40 and row.item and kept()["item 700100"], "an item's unread effect isn't on its row")
    expect(not (kept()["item 700100"] or { lines = {} }).lines.PARRY, "a chance had at last is the item's gift")
    enchant, figures.health = 4444, 1063
    settle()
    expect(rowOf("HEALTH", "Enchantement") and kept()["enchant 4444"] and kept()["enchant 4444"].lines.HEALTH.gave == 10,
        "an enchantment's unread effect isn't measured")
    enchant, figures.health = 0, 1053
    settle()
    worn, figures.health = 700200, 1093
    settle()
    local swap = KaLiHUDDevDB.measures.swaps[1]
    expect(not kept()["item 700200"] and swap and swap.to == "item 700200" and swap.lines.HEALTH == 80,
        "an item in place of another isn't the report's alone")
    expect(Measure.Text():find("item 700100 > item 700200", 1, true), "nor in the report: " .. Measure.Text())
    worn, figures.health, had = nil, 1013, 0
    settle()
    GetInventoryItemLink, GetParryChance = link, parry
    settle()
end

-- the same trinket worn twice, its effect unread: each its own gift on its own row, the second seen as the first was,
-- nothing left over once one is off
do
    local worn, link = {}, GetInventoryItemLink
    GetInventoryItemLink = function(unit, slot)
        if slot == 13 or slot == 14 then
            return worn[slot] and "|cffffffff|Hitem:700300::::::::23::::|h[Jumeau]|h|r" or nil
        end
        return link(unit, slot)
    end
    local function rows()
        local out, rest = {}, nil
        for _, e in ipairs(Stats.SourcesOf(stat("HEALTH")) or {}) do
            if tostring(e.name):find("Jumeau", 1, true) then
                out[#out + 1] = e.points
            elseif e.mistake or e.other and not e.origin then
                rest = e.points
            end
        end
        return table.concat(out, " ") .. (rest and ", left " .. rest or "")
    end
    settle()
    for _, case in ipairs({ { true, nil, 1053, "40" }, { true, true, 1093, "40 40" }, { true, nil, 1053, "40" } }) do
        worn[13], worn[14], figures.health = case[1], case[2], case[3]
        settle()
        local m = (kept()["item 700300"] or { lines = {} }).lines.HEALTH
        expect(rows() == case[4] and m and m.gave == 40, "the same trinket worn twice isn't measured one by one: "
            .. rows() .. " for " .. case[4] .. ", kept " .. tostring(m and m.gave))
    end
    worn[13], figures.health = nil, 1013
    settle()
    GetInventoryItemLink = link
    settle()
end

-- an attack power: the game gives its own base of it and its bonus apart, a thing's gift read in the one that moved. A
-- share of an attribute the data doesn't know, in the base, beside another unknown one there: its own points, the
-- other's still left; one the data has in the base, the game in the bonus; one the data has in the base, that gives
-- nothing; what takes more than all of it, and what raises one held at 0: nothing told; one beside a share that leaves
-- a quarter of it all, to the point; a part of a point, cut
do
    local unitStat, attackPower, base, bonus, whole = UnitStat, UnitAttackPower, 30, 20, 1
    UnitStat = function(unit, i)
        if i == 4 then
            return 100, 100, 0, 0
        end
        return unitStat(unit, i)
    end
    UnitAttackPower = function()
        local own = 49 + 2 * figures.strength[2] + math.floor(base)
        local changes = math.max(math.floor((own + bonus) * whole), 0) - own
        return own, math.max(changes, 0), math.min(changes, 0)
    end
    -- what the buffs say and what is left, each in the base or in the bonus
    local function card()
        local out = {}
        for _, e in ipairs(Stats.SourcesOf(stat("ATTACK_AP")) or {}) do
            local said = tostring(e.name):find("Essai", 1, true)
            if e.points and (said or e.mistake or e.other and not e.origin and not e.base) then
                out[#out + 1] = ("%s %s %.4g"):format(said and "said" or "left", e.base and "base" or "bonus", e.points)
            end
        end
        return table.concat(out, ", ")
    end
    local function step(what, spells, inBase, inBonus, want)
        F.auras.HELPFUL = {}
        for i, spell in ipairs(spells) do
            F.auras.HELPFUL[i] = aura("Essai " .. spell, spell)
        end
        base, bonus = inBase, inBonus
        settle()
        expect(card() == want, "an attack power's card, " .. what .. ": " .. card() .. ", not " .. want)
    end
    local function measured(label)
        local m = (kept()[label] or { lines = {} }).lines.ATTACK_AP
        return m and ("%s %s %s %s"):format(m.own, m.gave, tostring(m.base), m.n) or "none"
    end
    local HALF = "1,1;598:3:0:0:50"
    ns.EFFECTS[999022], ns.EFFECTS[999023], ns.EFFECTS[999025] = HALF, HALF, "1,1;99:0:0:0:-400"
    ns.EFFECTS[999027], ns.EFFECTS[999029] = "1,1;598:3:0:0:0.6", "1,1;99:0:0:0:-220"
    ns.EFFECTS[999031] = "1,1;166:0:0:0:-75"
    KaLiHUDDevDB.measures = nil
    Measure.Clear()
    local AS_IT_WAS = "left base 30, left bonus 20"
    step("nothing had", {}, 30, 20, AS_IT_WAS)
    for _ = 1, 2 do
        step("an unknown share of an attribute", { 999021 }, 47, 20, "said base 17, " .. AS_IT_WAS)
        step("that share gone", {}, 30, 20, AS_IT_WAS)
        step("one the game has in the bonus", { 999022 }, 30, 70, "said bonus 50, " .. AS_IT_WAS)
        step("it gone", {}, 30, 20, AS_IT_WAS)
        step("one that gives nothing", { 999023 }, 30, 20, AS_IT_WAS)
        step("that one gone", {}, 30, 20, AS_IT_WAS)
        step("more than all of it taken", { 999024 }, 30, -900, "left base 30, left bonus -299")
        step("that given back", {}, 30, 20, AS_IT_WAS)
        step("held at 0", { 999025 }, 30, -380, "said bonus -400, left base 30")
        step("raised above 0", { 999025, 999026 }, 30, -180, "said bonus -400, left base 30, left bonus 220")
        step("held at 0 again", { 999025 }, 30, -380, "said bonus -400, left base 30")
        step("what held it gone", {}, 30, 20, AS_IT_WAS)
        -- (as a mage's of the first levels, their base below 0: nothing named, and the figure 0)
        Measure.Forget()
        step("held at 0 by its base", { 999029 }, -60, -220, "said bonus -220, left base -60")
        step("raised above 0 from there", { 999029, 999030 }, -60, -190, "said bonus -220, left base -60, left bonus 30")
        Measure.Forget()
        whole = 0.25
        -- (79 of 79.75, 316 before the share: three points lost in the cut)
        step("a quarter of it", { 999031 }, 30, 20, "left base 30, left bonus 17")
        step("an unknown share of an attribute, a quarter of it all", { 999031, 999032 }, 47, 20, "said base 17, " .. AS_IT_WAS)
        Measure.Forget()
        whole = 1
        step("nothing had again", {}, 30, 20, AS_IT_WAS)
    end
    expect(measured("aura 999021") == "0 17 true 4" and measured("aura 999022") == "50 50 false 4"
        and measured("aura 999023") == "50 0 false 4", "an attack power's gifts aren't measured where the game has them: "
        .. measured("aura 999021") .. "; " .. measured("aura 999022") .. "; " .. measured("aura 999023"))
    expect(measured("aura 999024") == "none" and measured("aura 999026") == "none" and measured("aura 999030") == "none",
        "what a figure held at 0 hides is measured: " .. measured("aura 999024") .. "; " .. measured("aura 999026") .. "; "
        .. measured("aura 999030"))
    expect(measured("aura 999032") == "0 17 true 2", "a gift in the base, a quarter left of it all, isn't measured there: "
        .. measured("aura 999032"))
    -- (ten points and a half, measured as eleven beside six tenths of one: alone, no mistake of one point)
    Measure.Forget()
    step("a part of a point", { 999027 }, 0.6, 20, "said base 0.6, left bonus 19")
    step("another beside it", { 999027, 999028 }, 11.1, 20, "said base 0.6, said base 11, left bonus 19")
    step("that one alone", { 999028 }, 10.5, 20, "said base 11, left bonus 19")
    F.auras.HELPFUL, UnitStat, UnitAttackPower = {}, unitStat, attackPower
    KaLiHUDDevDB.measures = nil
    Measure.Clear()
    settle()
end

-- a talent the data doesn't know, at its rank; a form
do
    local n = #F.talents
    F.talents[n + 1] = { spell = 999010, rank = 2, ranks = 3 }
    F.spellNames[999010] = "Talent inconnu"
    figures.crit = 10.25
    F.Fire("PLAYER_TALENT_UPDATE")
    settle()
    local row = rowOf("MELEE_CRIT", "Talent inconnu")
    expect(row and math.abs(row.points - 4) < 1e-6 and kept()["talent 999010 x2"], "an unknown talent isn't measured")
    F.talents[n + 1], figures.crit = nil, 6.25
    F.Fire("PLAYER_TALENT_UPDATE")
    settle()
    F.form, F.formSpell, F.spellNames[999011] = 27, 999011, "Forme inconnue"
    figures.health = 1200
    F.Fire("UPDATE_SHAPESHIFT_FORM")
    settle()
    local form = rowOf("HEALTH", "Forme inconnue")
    expect(form and form.points == 187 and kept()["form 27"], "a form's own effect isn't measured")
    F.form, F.formSpell, figures.health = nil, nil, 1013
    F.Fire("UPDATE_SHAPESHIFT_FORM")
    settle()
end

-- in play: a second after the values last moved, never before, by itself
do
    Measure.Clear()
    readAnew()
    F.RunTimers()
    F.Advance(1)
    Measure.Tick()
    F.auras.HELPFUL[1], figures.health = aura("Faveur inconnue", 999001), 1063
    F.Fire("UNIT_AURA", "player")
    F.Fire("UNIT_MAXHEALTH", "player")
    F.RunTimers()
    Measure.Tick()
    expect(not kept()["aura 999001"], "a change is judged before the values settle")
    F.Advance(1)
    Measure.Tick()
    expect(kept()["aura 999001"], "a change isn't judged a second after it")
end

-- the report's part, its line; /kh clear empties it, the cards as the data has them again
do
    local text = Measure.Text()
    expect(text:find("aura 999001 (Sort 999001), level 23 WARRIOR", 1, true) and text:find("HEALTH 0 -> 50 x1", 1, true),
        "the report doesn't say what was measured: " .. text)
    expect(ns.Report.Text():find("HEALTH 0 -> 50 x1", 1, true), "it isn't in the bug report")
    SlashCmdList.KALIHUD("clear")
    F.RunTimers()
    expect(not next(kept()) and not rowOf("HEALTH", "Faveur inconnue"), "/kh clear leaves what was measured")
end

-- what was measured against cards that changed since (the store's epoch behind): those lines emptied, once, the others
-- kept; nothing of a store that is at today's
do
    Measure.Clear()
    KaLiHUDDevDB.measures = { agreed = 3,
        swaps = { { from = "item 6176", to = "item 2900", lines = { BLOCKVALUE = -1 } },
            { from = "item 6256", to = "item 3223", lines = { ARMOR = 5, MELEE_CRIT = 0.92 } } },
        things = { ["item 2900"] = { name = "Targe en pierre", lines = { BLOCKVALUE = { own = 0, gave = -1, n = 1 } } },
            ["aura 22888"] = { name = "Cri de ralliement", lines = { MELEE_CRIT = { own = 10, gave = 9.28, n = 1 },
                RANGED_CRIT = { own = 10, gave = 9, n = 1 }, SPELL_CRIT = { own = 10, gave = 10.5, n = 2 } } } } }
    Stats.SourcesOf(stat("MELEE_CRIT"))
    local store = KaLiHUDDevDB.measures
    local cry = store.things["aura 22888"]
    expect(store.epoch == Measure.EPOCH and store.agreed == 3 and not store.things["item 2900"] and cry
        and not cry.lines.MELEE_CRIT and not cry.lines.RANGED_CRIT and cry.lines.SPELL_CRIT.gave == 10.5,
        "what was measured against the cards of before isn't emptied of the lines that changed, or more is")
    expect(#store.swaps == 1 and store.swaps[1].lines.ARMOR == 5 and not store.swaps[1].lines.MELEE_CRIT,
        "a swap kept against the cards of before isn't emptied of the lines that changed")
    cry.lines.MELEE_CRIT = { own = 10, gave = 9.5, n = 1 }
    Measure.Text()
    expect(cry.lines.MELEE_CRIT and cry.lines.MELEE_CRIT.gave == 9.5,
        "what is measured against today's cards is emptied too")
    KaLiHUDDevDB.measures = nil
    Measure.Clear()
    Stats.SourcesOf(stat("MELEE_CRIT"))
    expect((KaLiHUDDevDB.measures or { epoch = Measure.EPOCH }).epoch == Measure.EPOCH,
        "a new store isn't at today's cards")
end
expect(errors() == 0, "errors: " .. select(2, errors()))
