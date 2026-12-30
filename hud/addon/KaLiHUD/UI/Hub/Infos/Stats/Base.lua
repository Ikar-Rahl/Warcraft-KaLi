-- The character's attributes (Ikar 2026-11-16: "stats, main and secondary, all of them, folder too"; "regen"): those
-- the character sheet shows on Forever (Blizzard_UIPanels_Game's Camelot PaperDollFrameConstants), in its order and
-- by its own names, read with the same calls; power regeneration with them. Each an item of the attributes' folder,
-- its categories split by separators. Read again on the sheet's events (Ikar 2026-11-16: "Do all stats react to buffs
-- and debuffs?"), its tooltip's base and changes on hover, then where those come from (Ikar 2026-11-16: "there is no
-- list of modificators on each, from where the +10 or -2 come from"; 2026-11-17: "I don't see the effect of my
-- elixirs and buffs", then "Can we extend to include all sources?"): what the value stands on, the attributes' share
-- of it and the items' own armour, then its changes, the items, their enchantments, the sets, the buffs and debuffs,
-- the talents, the race's and the class's passive spells. Its hover is a card (StatCard.lua; Ikar
-- 2026-11-19: "Go with card 1"): those on its left, on its right what the value gives ("not only the source for
-- each, but what each provide"), between them what the sheet says of it. The game hides attributes from addons
-- during a fight (secret values): each keeps what it showed before the fight, read again once it's over.
local _, ns = ...

local Infos, Hub, L, Format = ns.Infos, ns.Hub, ns.L, ns.Format
local floor, ceil, max, min = math.floor, math.ceil, math.max, math.min

local Stats = {}
ns.Stats = Stats
-- The attributes' files (UI/Hub/Infos/Stats/, one file of 9,300 lines till 2026-11-30, its main chunk at
-- Lua's 200 locals) share their locals through one table: each file's head takes what it uses of those
-- before it, its foot gives what those after it use.
local Shared = {}
ns.StatsShared = Shared

local PREFIX = "KaLiHUD_Attr_"
-- The spell schools a spell's power or critical strike is read for, the sheet's lowest of them (holy to arcane).
local SCHOOLS = { 2, 3, 4, 5, 6, 7 }
-- The same in the folder's order, the spell power's (arcane to holy): the game's index, its word's key's fallback.
local SCHOOL_ORDER = { { 7, "Arcane" }, { 3, "Fire" }, { 5, "Frost" }, { 4, "Nature" }, { 6, "Shadow" }, { 2, "Holy" } }

local function G(name, fallback)
    return ns.G(name, fallback)
end

-- A chance as the sheet gives it, one decimal ("%.1f%%"), in the player's way of writing numbers.
local function percent(v)
    return Format.PercentOf(v, 1)
end

local function number(v)
    return Format.Number(v)
end

-- Its value in the sheet's colours (PaperDollFrame_SetStat, PaperDollFormatStat): lowered red but under the PvP gear
-- rules, else raised green.
local function buffed(v, pos, neg)
    if (neg or 0) < 0 and not GetPVPGearStatRules() then
        return Infos.Color(number(v), Infos.BAD)
    elseif (pos or 0) > 0 then
        return Infos.Color(number(v), Infos.GOOD)
    end
    return number(v)
end

-- Raised green only, as the sheet's armour and resistances (PaperDollFrame_FormatBonusValue).
local function raised(v, bonus)
    return (bonus or 0) > 0 and Infos.Color(number(v), Infos.GOOD) or number(v)
end

-- What the sheet's tooltip adds to a value buffs, gear or a debuff change (PaperDollFormatStat,
-- PaperDollFrame_SetStatTooltip): " (base+raised -lowered)", the raise green, the fall red; nothing when unchanged.
-- The game gives each way's sum; where it comes from, the tooltip's sources below (sourcesOf).
local function changes(base, pos, neg)
    pos, neg = pos or 0, neg or 0
    if pos <= 0 and neg >= 0 or Stats.textOnly then
        return nil
    end
    return " (" .. number(base) .. (pos > 0 and Infos.Color("+" .. number(pos), Infos.GOOD) or "")
        .. (neg < 0 and Infos.Color(" " .. number(neg), Infos.BAD) or "") .. ")"
end

-- One change either way (armour's, a resistance's): its base what the value is without it.
local function changedBy(effective, bonus)
    bonus = bonus or 0
    return changes(effective - bonus, max(bonus, 0), min(bonus, 0))
end

-- An attack power as the sheet's (PaperDollFrame_SetAttackPower): its effective value, never below 0, or the spell
-- power it's taken from for a class whose attack power comes from it (GetOverrideAPBySpellPower); its changes after.
local function attackPower(base, pos, neg)
    if base == nil then
        return nil
    end
    local override = ns.Plain(GetOverrideAPBySpellPower())
    if override == nil then
        return nil
    elseif override > 0 then
        local low = ns.Plain(GetSpellBonusHealing())
        for _, school in ipairs(SCHOOLS) do
            local v = ns.Plain(GetSpellBonusDamage(school))
            if v == nil or low == nil then
                return nil
            end
            low = min(low, v)
        end
        return number(max(0, low * override))
    end
    return buffed(max(0, base + (pos or 0) + (neg or 0)), pos, neg), changes(base, pos, neg)
end

-- The same, as numbers for its sources; none for a class whose attack power comes from its spell power, which no
-- source names.
local function attackNumbers(base, pos, neg)
    if base == nil or ns.Plain(GetOverrideAPBySpellPower()) ~= 0 then
        return nil
    end
    pos, neg = pos or 0, neg or 0
    return base, max(0, base + pos + neg), pos, neg
end

-- Where each value's changes come from (sourcesOf): the gear's stats, by the game's names for them
-- (C_Item.GetItemStats), a rating as the share of a percent the sheet makes of it (`rating`, the sheet's CR_ kind);
-- the auras whose spells change it (Data/Effects.lua, the game's numbers for their kinds): by points (`flat`, of a
-- percent for a chance, a haste or a speed: `percent`; their opposite for the spell penetration, the targets'
-- resistances lowered: `negate`), by a share of the whole (`share`) or of the base (`baseShare`), or by a share the
-- game's numbers don't let work out (`shareOnly`: the armour's and resistances', their base not split from the
-- gear's; the health's); `misc` what such an aura's misc must be, `schools` the spells' schools named after one that
-- doesn't change them all, `when` whether the value has sources now (mana's, for a character that has some). A melee
-- attack power on gear raises the ranged one too, as the game's sheet adds it.
local ATTRIBUTE_KEYS = { "STRENGTH", "AGILITY", "STAMINA", "INTELLECT", "SPIRIT" }
local function schools(class)
    local bit = 2 ^ class
    return function(misc)
        return floor(misc / bit) % 2 == 1
    end
end
local function manaShown()
    local _, token = UnitPowerType("player")
    return token == "MANA"
end
local function hasMana()
    return (ns.Plain(UnitPowerMax("player", Enum.PowerType.Mana)) or 0) > 0
end
-- The power shown's own (aura 35's misc the power's kind: a rogue's Vigor, 10 energy; the full review of 2026-11-20,
-- energy and rage had no sources), the items' mana for mana alone.
local function shownPower(misc)
    return misc == (UnitPowerType("player"))
end
local function powerGear()
    return manaShown() and { "ITEM_MOD_MANA_SHORT" } or {}
end
-- How the character moves now, for the speed's sources (the original server's rule): swimming,
-- mounted or running; each kind of aura's part in it, the strongest raise of a kind alone counting ("main",
-- "nonstack"), those of "stack" multiplied, the strongest slow alone.
local SPEED_ROLES = {
    run = { [31] = "main", [129] = "stack", [171] = "nonstack" },
    mounted = { [32] = "main", [130] = "stack", [172] = "nonstack" },
    swim = { [58] = "main" },
}
local function speedRole(kind, mode)
    return kind == 33 and "slow" or SPEED_ROLES[mode][kind]
end

-- The hit chance, the critical strike and the haste are three each, the melee attacks', the ranged ones' and the
-- spells' ("m", "r", "s"), the sheet showing the best; what raises one doesn't raise the others, and a buff of melee
-- haste and ranged haste has two effects, not twice the haste (Ikar 2026-11-19: "the haste value seems doubled": its
-- sources added both). So each kind has its own line, its sources its own (Ikar 2026-11-30: "if they are separate,
-- separate them").
-- Each as the sheet reads it (PaperDollFrame_SetHitChance, _SetCritChance, _SetHaste): melee, ranged, spells; the
-- hit's melee the better hand's, each hand's after.
local function hitBy()
    local melee = ns.Plain(GetCombatRatingBonus(CR_HIT_MELEE))
    local ranged = ns.Plain(GetCombatRatingBonus(CR_HIT_RANGED))
    local spell = ns.Plain(GetCombatRatingBonus(CR_HIT_SPELL))
    if not (melee and ranged and spell) then
        return nil
    end
    local main, off = melee + (ns.Plain(GetHitModifier()) or 0), melee + (ns.Plain(GetOffhandHitModifier()) or 0)
    return max(main, off), ranged + (ns.Plain(GetRangedHitModifier()) or 0),
        spell + (ns.Plain(GetSpellHitModifier()) or 0), main, off
end
local function critBy()
    return ns.Plain(GetCritChance()), ns.Plain(GetRangedCritChance()), ns.Plain(GetSpellCritChance())
end
local function hasteBy()
    local ranged, ammo = ns.Plain(GetRangedHaste())
    return ns.Plain(GetMeleeHaste()), ranged and (ranged + (ammo or 0)), ns.Plain(UnitSpellHaste("player"))
end
-- A rating by the kind of attack, the game's CR_ numbers (three in a row: melee, ranged, spells).
local function ratingBy(melee, channel)
    return melee + (channel == "s" and 2 or channel == "r" and 1 or 0)
end
-- An aura that gives a combat rating (189), its misc a mask of the ratings: the bit of the CR_ number less one.
local RATING_AURA = 189

-- What the level and the class give the attack power before the attributes, by class: melee a level's and its own,
-- ranged the same; the original server's, as Forever's (Ikar's shaman
-- at 24, 2026-11-21: 2 x 24 - 20, 28, the game's base to the point once Mental Dexterity was the game's). The
-- attributes' parts are the game's own (GetAttackPowerForStat); a druid's forms give theirs by their auras. A class
-- that shoots no ranged weapon has no ranged attack power at all, Forever's unlike the original server: Ikar's shaman
-- at 24 has 0, its agility giving none (GetRangedAttackPowerForStat) and Mental Dexterity none, its aura the melee's
-- alone (598; 580 the ranged one's: the probe of 2026-11-21, 0 with 37 agility and 40 intellect, « Erreur de l'addon »
-- of -35 on the card the same day, Ikar: "Why error on distance power ?").
local LEVEL_AP = {
    WARRIOR = { 3, -20, 1, -10 }, PALADIN = { 3, -20, 0, 0 }, ROGUE = { 2, -20, 1, -10 }, HUNTER = { 2, -20, 2, -10 },
    SHAMAN = { 2, -20, 0, 0 }, DRUID = { 0, -20, 0, 0 }, MAGE = { 0, -10, 0, 0 }, PRIEST = { 0, -10, 0, 0 },
    WARLOCK = { 0, -10, 0, 0 },
}
-- What the level and the class give, their sum, then each as a row of its own (Ikar 2026-11-21, of « Base 5 »: "where
-- do this come from ?"; then "lvl can be a source on it own, like intel"; 2026-11-24: "why it is not just base = -20
-- for everyone, isn't the chaman getting attack power that a druit do not ?"): « Base » first, the -20 or -10 every
-- class of its kind has, then the level's for a class it raises, « Niveau 26 (x2) » (the same day: "base shoudl come
-- before level, and level shoudl note level x 2, not 26 x 2. clearer", then "for level, even better: Level 26 (x2)").
local function levelAP(ranged)
    local _, class = UnitClass("player")
    local f, level = LEVEL_AP[class], ns.Plain(UnitLevel("player"))
    if not (f and type(level) == "number") then
        return nil
    end
    local per, own = f[ranged and 3 or 1], f[ranged and 4 or 2]
    local rows = {}
    if own ~= 0 then
        rows[#rows + 1] = { name = L.STAT_BASE, points = own }
    end
    if per ~= 0 then
        rows[#rows + 1] = { name = string.format(G("UNIT_LEVEL_TEMPLATE", "Level %d"), level) .. " (x" .. per .. ")",
            points = per * level }
    end
    return per * level + own, rows
end
-- Where a value's base comes from, its row named after it as the game's unit tooltip names a character (Ikar
-- 2026-11-21: "each base need to be explained"): the class's own (a chance: « Chaman »), the class's at its level
-- (health, mana: « Chaman niveau 24 »), the race's and the class's at its level (an attribute: « Orc Chaman niveau
-- 24 »), the defence's skill as trained (« Niveau de compétence »); the attack power's the level's, levelAP. A value
-- whose rest is none of these (armour, resistances, regeneration: their sources all named) has « Autres » (noBase).
local function baseName(spec)
    local of = spec.baseOf
    if type(of) == "function" then
        of = of()
    end
    local class, level, race = UnitClass("player"), ns.Plain(UnitLevel("player")), UnitRace("player")
    if of == "skill" then
        return G("SKILL_LEVEL", "Skill Level")
    elseif of == "class" and class then
        return class
    elseif (of == "classLevel" or of == "all") and class and type(level) == "number" then
        local who = of == "all" and race and race .. " " .. class or class
        return string.format(G("UNIT_TYPE_LEVEL_TEMPLATE", "Level %d %s"), level, who)
    end
    return L.STAT_BASE
end
-- A value's base as a row, named after where it comes from: drawn as an attribute's part is, a source of it, though
-- the game's figure less what's named (`other`).
local function baseRow(spec, points, percent, name)
    return { name = name or baseName(spec), points = points, percent = percent == true, base = true, other = true,
        origin = true }
end
local baseRows
do
    -- A class's base mana at a level, Forever's own (Data/Effects.lua's BASE_MANA): nil for one with none.
    local manaByLevel = {}
    local function baseMana(class, level)
        local list = manaByLevel[class]
        if not list then
            list = {}
            for v in ((ns.BASE_MANA or {})[class] or ""):gmatch("%d+") do
                list[#list + 1] = tonumber(v)
            end
            manaByLevel[class] = list
        end
        return list[level]
    end
    -- A class's base health at a level, the original game's table, the mage's, the priest's and the paladin's first
    -- level as Forever says them (Data/BaseStats.lua's health): Forever's data has none, and a level 26 dwarf shaman's
    -- is the table's to the point (Ikar's card of 2026-11-23: 767, 510 of it the stamina's, 257 the table's)
    local healthByLevel = {}
    local function baseHealth(class, level)
        local list = healthByLevel[class]
        if not list then
            list = {}
            for v in ((ns.BASE_STATS and ns.BASE_STATS.health or {})[class] or ""):gmatch("%d+") do
                list[#list + 1] = tonumber(v)
            end
            healthByLevel[class] = list
        end
        return list[level]
    end
    -- A value's base as rows (baseRow): an attribute's split by the original table, below; the health's and the
    -- mana's by their tables, the class's at level 1 and what the levels since have given, no race's (theirs is a
    -- class's alone: a race gives its stamina and its intellect, whose own cards split them; Ikar 2026-11-24: "why mana
    -- and health are not broken by race, class and profession like the rest"), what the game's figure leaves of them
    -- returned second (« Autres », a source not named). No split worked backwards (Ikar 2026-11-23, of « Niveau 26
    -- (49 - 23 - 1) »: "Were does 49-23-1 come from ? and if you just backwardly calculate, then this is a useless
    -- information", "same for every single stat", "Nobody give a shit about the remainder, what, each, level, give.
    -- Period."): the game gives the whole alone. A base that is what the game's figure leaves (`left`: the
    -- health's, a chance's) wears the asterisk, its panel saying what the game gives and what the card works out.
    function baseRows(spec, points, percent, left)
        local className, classFile = UnitClass("player")
        local level = ns.Plain(UnitLevel("player"))
        -- an attribute's split by the original table (Stats.BaseSplit): the race's, the class's at level 1, the levels'
        -- since; what the game's base isn't the table's, « Forever », Forever's own curve (Ikar 2026-11-23: "why now
        -- that you have the table can't you split to race, class and level ?")
        local split = spec.stat and Stats.BaseSplit and Stats.BaseSplit(spec.stat)
        local raceName = UnitRace("player")
        if split and className and raceName then
            local rows = { baseRow(spec, split.race, false, raceName) }
            rows[1].tip = { lines = { string.format(split.read and L.STAT_RACE_READ_TIP or L.STAT_RACE_TIP, raceName) } }
            if split.class ~= 0 then
                rows[#rows + 1] = baseRow(spec, split.class, false, className)
                rows[#rows].tip = { lines = { L.STAT_CLASS_TIP } }
            end
            if split.levels ~= 0 then
                rows[#rows + 1] = baseRow(spec, split.levels, false,
                    string.format(G("UNIT_LEVEL_TEMPLATE", "Level %d"), split.level))
                rows[#rows].tip = { lines = { string.format(L.STAT_LEVELS_TIP, split.level) } }
            end
            if points ~= split.total then
                -- (a measure, the game's base against the table's: not what the card can't account for, so never
                -- « Erreur de l'add-on » below 0; Ikar's report of 2026-11-23, agility's and intellect's -1 so named).
                -- No tooltip: the one saying what the original table gives at that level went (Ikar 2026-11-23: "the
                -- level 26 +1 original table is bullshit information, remove that")
                rows[#rows + 1] = baseRow(spec, points - split.total, false, L.STAT_FOREVER)
                rows[#rows].measured = true
            end
            return rows, 0
        end
        local byLevel = type(level) == "number"
            and (spec.mana and spec.mana() and baseMana or spec.healthTable and baseHealth) or nil
        local now, first = byLevel and byLevel(classFile, level), byLevel and byLevel(classFile, 1)
        if now and first and className then
            local health = byLevel == baseHealth
            local rows = { baseRow(spec, first, false, className) }
            rows[1].tip = { lines = { health and L.STAT_HEALTH_CLASS_TIP or L.STAT_MANA_CLASS_TIP } }
            if now ~= first then
                rows[2] = baseRow(spec, now - first, false, string.format(G("UNIT_LEVEL_TEMPLATE", "Level %d"), level))
                rows[2].tip = { lines = { string.format(health and L.STAT_LEVELS_TIP or L.STAT_MANA_LEVELS_TIP, level) } }
            end
            return rows, points - now
        end
        local row = baseRow(spec, points, percent)
        if left then
            local why = string.format(L.STAT_WHY_LEFT, row.name)
            row.asks, row.tip = why, { lines = { why } }
        end
        return { row }, 0
    end
end

local SOURCES = {
    -- (133 a share of the whole, the original server's TOTAL_PCT: the tauren's Endurance, a battle standard; the review
    -- of 2026-11-21, it had been a share not worked out, and every tauren's health had lost its base)
    HEALTH = { gear = { "ITEM_MOD_HEALTH_SHORT" }, flat = { [34] = true, [230] = true, [250] = true },
        share = { [133] = true } },
    -- (178 a share of its most, its misc the power's kind too: the gnome's Expansive Mind; the review of 2026-11-21;
    -- 418 its most by points as 35, this game's newer spells': the Flask of Distilled Wisdom's 2 000 mana, which no
    -- line had read till 2026-12-15)
    POWER = { gear = powerGear, flat = { [35] = true, [418] = true }, share = { [178] = true }, misc = shownPower },
    -- 174 and 175 a share of an attribute (its misc), the priest's Spiritual Guidance; 317 a share of the whole, the
    -- orc's Blood Fury (the full review of 2026-11-20: both had been left to « Autres »)
    SPELLPOWER = { gear = { "ITEM_MOD_SPELL_POWER_SHORT", "ITEM_MOD_SPELL_DAMAGE_DONE_SHORT" }, flat = { [13] = true },
        ofStat = { [174] = true }, share = { [317] = true }, schools = true },
    SPELLHEALING = { gear = { "ITEM_MOD_SPELL_POWER_SHORT", "ITEM_MOD_SPELL_HEALING_DONE_SHORT" },
        flat = { [135] = true }, ofStat = { [175] = true }, share = { [317] = true } },
    -- (123 on a magic school: on the armour, the armour penetration's; `pierces` an enchantment's of one school,
    -- Baleflame)
    SPELLPENETRATION = { gear = { "ITEM_MOD_SPELL_PENETRATION_SHORT" }, flat = { [123] = true }, negate = true,
        schools = true, pierces = true, misc = function(misc) return floor(misc / 2) % 64 ~= 0 end },
    -- an aura's kind names the attacks it changes: 54 and 52 the weapons', 55 and 57 the spells', 290 both; the
    -- haste's 319 melee, 140 ranged, 192 and 342 both, 65 and 216 the spells', 193 all three; 9 melee (Juju Flurry),
    -- 557 ranged (the quivers' « Hâte »), the review of 2026-11-21
    -- (`schoolKinds`: the spells' kinds whose misc names their schools: one on some alone named with them, and nothing
    -- said left beside it, the game's figure being one school's; the review of 2026-11-23, a few holy ones had counted
    -- as all six)
    HITCHANCE = { gear = { "ITEM_MOD_HIT_RATING_SHORT" },
        rating = function(channel) return ratingBy(CR_HIT_MELEE, channel) end,
        flat = { [54] = "mr", [55] = "s" }, percent = true, channel = true,
        schoolKinds = { [55] = true } },
    CRITCHANCE = { gear = { "ITEM_MOD_CRIT_RATING_SHORT" },
        rating = function(channel) return ratingBy(CR_CRIT_MELEE, channel) end,
        flat = { [52] = "mr", [57] = "s", [290] = "mrs" }, percent = true,
        channel = true, schoolKinds = { [57] = true } },
    HASTE = { gear = { "ITEM_MOD_HASTE_RATING_SHORT" },
        rating = function(channel) return ratingBy(CR_HASTE_MELEE or 18, channel) end,
        flat = { [319] = "m", [140] = "r", [192] = "mr", [342] = "mr", [65] = "s", [216] = "s", [193] = "mrs",
            [9] = "m", [557] = "r" },
        percent = true, channel = true },
    DODGE = { gear = { "ITEM_MOD_DODGE_RATING_SHORT" }, rating = function() return CR_DODGE end, flat = { [49] = true },
        percent = true },
    PARRY = { gear = { "ITEM_MOD_PARRY_RATING_SHORT" }, rating = function() return CR_PARRY end, flat = { [47] = true },
        percent = true },
    BLOCK = { gear = { "ITEM_MOD_BLOCK_RATING_SHORT" }, rating = function() return CR_BLOCK end, flat = { [51] = true },
        percent = true },
    -- 110 a share of the regeneration, named, the game's numbers not telling what it comes to; 134 the share of it kept
    -- while casting (`keep`), of the figure in casting alone, its table's other column (Stats.RegenTable; the review of
    -- 2026-11-23: Méditation's had read as a raise of the regeneration out of casting, which it doesn't change, and no
    -- « Autres » had been worked out beside it; Innervate's two had read « +500 % »)
    REGEN = { gear = { "ITEM_MOD_MANA_REGENERATION_SHORT" }, flat = { [85] = true },
        shareOnly = { [110] = true }, keep = { [134] = true }, when = hasMana },
    -- the health's (Ikar 2026-11-21: "health regen ?"): 161 the health in five seconds, in a fight or not, 88 a share
    -- of what the spirit gives out of one (make_effects.py's review), 116 the share kept in a fight (the troll's
    -- Regeneration), its table's fight column; nothing of the race's, the class's or the level's left in it, the
    -- spirit's part the game's for them
    HEALTH_REGEN = { gear = { "ITEM_MOD_HEALTH_REGEN_SHORT" }, flat = { [161] = true }, shareOnly = { [88] = true },
        keep = { [116] = true }, noBase = true },
    -- the block value's (a card of its own, the review of 2026-11-23): the items' « Augmente de x la valeur de blocage
    -- de votre bouclier », 274 by points, 272 by a share of the whole; the shield's own block and the strength's part
    -- what it stands on (PARTS)
    BLOCKVALUE = { gear = { "ITEM_MOD_BLOCK_VALUE_SHORT" }, flat = { [274] = true }, share = { [272] = true },
        noBase = true },
    -- each kind for how the character moves (speedRole); mounted and swimming the review of 2026-11-20's
    MOVESPEED = { gear = {}, flat = { [31] = true, [129] = true, [171] = true, [32] = true, [130] = true, [172] = true,
        [58] = true, [33] = true }, percent = true, speed = true },
    -- by a share of an attribute (its misc), an aura a kind: 598 the melee's, the shaman's Mental Dexterity of the
    -- intellect (Ikar 2026-11-21: "dexteriter mental seem not to be shown in attack power"), 580 the ranged one's (the
    -- hunter's Careful Aim has both; 598 had been taken for both, kept from the classes that shoot nothing); not of the
    -- strength or agility, which the game's own figure for them may hold (GetAttackPowerForStat, the attributes' part:
    -- Cat Form's agility)
    ATTACK_AP = { gear = { "ITEM_MOD_ATTACK_POWER_SHORT" }, flat = { [99] = true }, share = { [166] = true },
        ofStat = { [598] = true }, misc = function(misc, kind) return kind ~= 598 or misc > 1 end,
        levelPart = function() return levelAP(false) end },
    RANGED_ATTACK_AP = { gear = { "ITEM_MOD_ATTACK_POWER_SHORT", "ITEM_MOD_RANGED_ATTACK_POWER_SHORT" },
        flat = { [124] = true }, share = { [167] = true }, ofStat = { [580] = true },
        misc = function(misc, kind) return kind ~= 580 or misc > 1 end,
        levelPart = function() return levelAP(true) end },
    -- a skill's auras on defence's skill line alone (Data/Effects.lua keeps every skill's, for the skills' own)
    DEFENSE = { gear = { "ITEM_MOD_DEFENSE_SKILL_RATING_SHORT" }, flat = { [30] = true, [98] = true },
        misc = function(misc) return misc == 95 end },
    -- (83 the items' own armour by points, Thick Hide's in a druid's forms, raised by the shares of it with them:
    -- `basePoints`; 466 a share of the items' armour, its misc none: two debuffs, the data keeping it only where a
    -- spell has no 142 the same, the review of 2026-11-21; 268 by a share of an attribute, its misc, as the attack
    -- power's)
    -- The original server's sum: the items' own armour by the shares of it (142, 466:
    -- the bear's and moonkin's forms, Toughness), then the agility's and the flat changes, the whole by 101's shares
    -- (`ofItems`; the review of 2026-11-21: all three had been shares not worked out, a bear's armour left unexplained)
    ARMOR = { gear = { "ITEM_MOD_EXTRA_ARMOR_SHORT" }, flat = { [674] = true, [22] = true },
        basePoints = { [83] = true }, ofStat = { [268] = true }, share = { [101] = true },
        baseShare = { [142] = true, [466] = true }, ofItems = true,
        misc = function(misc, kind) return kind == 466 or kind == 268 or schools(0)(misc) end },
    -- what gives them in this build (Ikar 2026-11-19: "expertise is 0"; the review of 2026-11-20): the expertise, 240
    -- by points of a percent (a rogue's Weapon Expertise, a flask), its rating (CR_EXPERTISE, the tier 1 sets' four
    -- pieces of a tank) and the items' (eight); the armour ignored, 123 on the armour (Bonereaver's Edge), the
    -- penetration the armour lowered
    EXPERTISE = { gear = { "ITEM_MOD_EXPERTISE_RATING_SHORT" }, rating = function() return CR_EXPERTISE or 24 end,
        flat = { [240] = true }, percent = true, noBase = true },
    -- (280 the armour ignored by a share, Serrated Blades', Weapon Mastery's: named, whether the game's figure holds it
    -- not known, the design's open question; Ikar 2026-11-26, "fix the gaps")
    ARMORPEN = { gear = {}, flat = { [123] = true }, shareOnly = { [280] = true }, negate = true, noBase = true,
        misc = (function()
            local armour = schools(0)
            return function(misc, kind) return kind == 280 or armour(misc) end
        end)() },
}
-- Values with no base of their own, nothing but their sources: what those leave of them is « Autres », not a base
-- (sourcesOf).
for _, key in ipairs({ "HITCHANCE", "HASTE", "SPELLPOWER", "SPELLHEALING", "SPELLPENETRATION" }) do
    SOURCES[key].noBase = true
end
-- Where the others' base comes from (baseName; the attributes' with them, below): mana the class's at its level,
-- energy and rage the class's alone. The armour's and the regeneration's have none, their sources all named: what's
-- left of them is « Autres » (the resistances' too, below).
for key, of in pairs({ HEALTH = "classLevel", CRITCHANCE = "class", DODGE = "class", PARRY = "class", BLOCK = "class",
    DEFENSE = "skill" }) do
    SOURCES[key].baseOf = of
end
-- A chance everyone has, the dodge's and a critical strike's: at 0 the game holds it there (a weapon's skill far under
-- the level's, nothing to shoot with), from how far below nobody says; a parry or a block at 0 is one that isn't had
-- (changeOf's question of what would raise one).
SOURCES.CRITCHANCE.held, SOURCES.DODGE.held = true, true
SOURCES.POWER.baseOf = function()
    return manaShown() and "classLevel" or "class"
end
SOURCES.POWER.mana = manaShown
SOURCES.HEALTH.healthTable = true
SOURCES.ARMOR.noBase, SOURCES.REGEN.noBase = true, true
-- What an enemy of the character's level gets against it (Ikar 2026-11-23, of the defence's column: "add the 4"),
-- worked out of the game's own figures: its parts are its sum (PARTS), nothing else changes it.
for _, key in ipairs({ "ARMORCUT", "MISSED", "AVOIDANCE", "CRITTAKEN" }) do
    SOURCES[key] = { gear = {}, flat = {}, noBase = true, percent = true }
end
-- (all the blows, whatever its parts come to: Rolls.Taken)
SOURCES.AVOIDANCE.most = 100
-- (the melee's as the sheet shows it, the main hand's, GetCritChance: what asks a weapon asks it there, the off hand's
-- alone no use to it; the simulated server, 2026-12-16. The hit's is the better hand's, hitBy: either will do)
SOURCES.CRITCHANCE.mainHand = true
-- Values whose changes multiply each other, not add up: what their sources leave isn't a figure of anything, and
-- none is said (a curse's -50 % of haste beside a buff's +10 % had left « Autres +55 % »)
SOURCES.HASTE.multiplies, SOURCES.MOVESPEED.multiplies = true, true
-- What slows attacks or casts says how much longer they take: the haste left of it (OtherSources.lua), as the game
-- answers (the probe 2026-12-29, Transi's « temps entre les attaques augmenté de 25 % »: -20 % at a haste of 0, -8 %
-- beside 15 %, three times each way; the card had said -25)
SOURCES.HASTE.slows = true
-- The healing taken (Ikar 2026-11-24: "add the healing taken"), the effects on the character: 118 by a share of each
-- heal, of which the strongest raise and the strongest reduction alone count, one multiplying the other (`strongest`:
-- two servers' rebuilding of the original game, CMaNGOS's and TrinityCore's SpellHealingBonusTaken; two -50 % had been
-- said -75 % till 2026-12-15; not measured in Forever), and 115 by points on each heal. The game gives no
-- figure of either: the value is their own (Shares.lua's Tried.Tally), nothing left beside them.
SOURCES.HEALTAKEN = { gear = {}, flat = { [118] = true }, percent = true, noBase = true, multiplies = true,
    strongest = true }
-- the healing done by a share, 136: the effects on the character (Power Infusion) and the healing talents that take in
-- all their class's main heals, which hud/tools/make_effects.py writes so (Ikar 2026-11-24: "heal power should count
-- only when it affect all spels. Or the main spells at least")
SOURCES.HEALDONE = { gear = {}, flat = { [136] = true }, percent = true, noBase = true, multiplies = true }
SOURCES.HEALTAKEN_FLAT = { gear = {}, flat = { [115] = true }, noBase = true }

-- How fast the character goes, as the sheet's (MovementSpeed_OnUpdate): running, or swimming or flying while it does,
-- a fall out of the water still swimming; a share of the base speed (BASE_MOVEMENT_SPEED, 7 yards a second).
local BASE_SPEED = 7
local wasSwimming = false
local function movement()
    local _, run, flight, swim = ns.Plain(GetUnitSpeed("player"))
    if run == nil then
        return nil
    end
    local swimming = IsSwimming("player") == true
    local speed = run
    if swimming then
        speed = swim
    elseif IsFlying("player") then
        speed = flight
    end
    if IsFalling("player") then
        if wasSwimming then
            speed, swimming = swim, true
        end
    else
        wasSwimming = swimming
    end
    -- (fifth, how it moves, for the speed's sources: speedRole)
    local mode = swimming and "swim" or (ns.Call(IsMounted) == true and "mounted") or "run"
    return (speed or 0) / BASE_SPEED, run / BASE_SPEED, (flight or 0) / BASE_SPEED, (swim or 0) / BASE_SPEED, mode
end

local function lowestSpell(read)
    local low
    for _, school in ipairs(SCHOOLS) do
        local v = read(school)
        if type(v) == "number" then
            low = low and min(low, v) or v
        end
    end
    return low
end

-- A weapon's damage as the sheet writes it (PaperDollFrame_GetDamage): "41 - 64", "120-180" from 100 up, green or red
-- when buffs change it (its bonuses `pos` and `neg`, its multiplier `pct`); its changes as the sheet's tooltip, after
-- the base damage: " (37 - 58 +4 -1 x110 %)".
local function damage(low, high, pos, neg, pct)
    if type(low) ~= "number" or type(high) ~= "number" or high <= 0 then
        return nil
    end
    local lo, hi = max(floor(low), 1), max(ceil(high), 1)
    local text = Format.Number(lo) .. ((lo < 100 and hi < 100) and " - " or "-") .. Format.Number(hi)
    pos, neg, pct = pos or 0, neg or 0, pct or 1
    if pct ~= 0 then
        local baseLow, baseHigh = low / pct - pos - neg, high / pct - pos - neg
        local base = (baseLow + baseHigh) * 0.5
        local bonus = (base + pos + neg) * pct - base
        if (bonus >= 0.1 or bonus <= -0.1) and Stats.textOnly then
            return Infos.Color(text, bonus > 0 and Infos.GOOD or Infos.BAD)
        elseif bonus >= 0.1 or bonus <= -0.1 then
            local parts = " (" .. Format.Number(max(floor(baseLow), 1)) .. " - " .. Format.Number(max(ceil(baseHigh), 1))
                .. (pos > 0 and Infos.Color(" +" .. number(pos), Infos.GOOD) or "")
                .. (neg < 0 and Infos.Color(" " .. number(neg), Infos.BAD) or "")
            if pct ~= 1 then
                parts = parts .. Infos.Color(" x" .. Format.Percent(pct), pct > 1 and Infos.GOOD or Infos.BAD)
            end
            return Infos.Color(text, bonus > 0 and Infos.GOOD or Infos.BAD), parts .. ")"
        end
    end
    return text
end

-- (for the files after this one)
Shared.ATTRIBUTE_KEYS, Shared.Format, Shared.G, Shared.Infos, Shared.L = ATTRIBUTE_KEYS, Format, G, Infos, L
Shared.PREFIX, Shared.SOURCES, Shared.Stats, Shared.attackNumbers = PREFIX, SOURCES, Stats, attackNumbers
Shared.attackPower, Shared.buffed, Shared.changedBy, Shared.changes = attackPower, buffed, changedBy, changes
Shared.critBy, Shared.damage, Shared.floor, Shared.hasMana, Shared.hasteBy = critBy, damage, floor, hasMana, hasteBy
Shared.hitBy, Shared.max, Shared.min, Shared.movement, Shared.number = hitBy, max, min, movement, number
Shared.percent, Shared.raised, Shared.schools, Shared.ceil = percent, raised, schools, ceil
Shared.SCHOOL_ORDER = SCHOOL_ORDER
Shared.RATING_AURA, Shared.speedRole, Shared.BASE_SPEED = RATING_AURA, speedRole, BASE_SPEED
Shared.manaShown, Shared.baseRow, Shared.baseRows, Shared.SCHOOLS = manaShown, baseRow, baseRows, SCHOOLS
Shared.lowestSpell, Shared.baseName, Shared.Hub = lowestSpell, baseName, Hub
