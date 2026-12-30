-- A simulated server of Forever for the scenario `model`: what a character's sheet reads with such gear, auras, talents
-- and spells, worked out from the raw rows of the game's tables alone (hud/tools/model.py: `raw`). Its own code, none of
-- the addon's: the original game's sums as its rebuilt servers have them (CMaNGOS's StatSystem and SpellAuras,
-- TrinityCore's the same), with what Forever does otherwise as the probe measured it (hud/docs/design.md): each value's
-- points and share of its base, then of its total; what a spell asks of who has it; what its points are.
-- Server.Run(c) takes a character and gives
--   rows    by line (the addon's key of it), by the thing (« aura:123 », « item:5 », « enchant:6 », « talent:7 »,
--           « spell:8 », a set's or a passive's): { points, share, keep, unsure }, what it changes of the line
--   state   the character as the addon keeps one (Stats.ReadState), the game's answers to the sheet's calls in it, to be
--           given to the fake game (F.Replay)
--   class   the class's own part of a chance, which no call says
-- A character: { level, class = { name, FILE, id }, race, created = the five attributes, health, mana (the class's at
-- its level), form, pet, place, difficulty, indoors, trades = { [line] = rank }, skill (its weapons' and defence's),
-- shield (its block), gear = { [slot] = { item, enchant, stats = { [name] = amount } } }, oils = { [slot] = enchantment },
-- quiver = item, auras = { { spell, stacks } }, talents = { { spell, rank } }, passives = { spell },
-- stealths = { spell } (those it can take) }.
local raw = ...
local floor, max, min = math.floor, math.max, math.min

local Server = {}

-- One row of the raw tables (text till it is asked for).
local read = {}
function Server.Row(name, id)
    local rows = read[name] or {}
    read[name] = rows
    if rows[id] == nil then
        local text = raw[name][id]
        rows[id] = text and loadstring("return " .. text)() or false
    end
    return rows[id]
end
local function spellOf(id)
    return Server.Row("spells", id)
end

local function has(mask, k)
    return floor(mask / 2 ^ k) % 2 == 1
end
-- (a bit of a spell's Attributes_5)
local MORE_THAN_ITS_BLOWS = 16

-- ---------- The lines, as the game's numbers name them ----------
local ATTRIBUTES = { "STRENGTH", "AGILITY", "STAMINA", "INTELLECT", "SPIRIT" }
local SCHOOLS = { "HOLY", "FIRE", "NATURE", "FROST", "SHADOW", "ARCANE" }
local CREATURES = { "BEAST", "DRAGONKIN", "DEMON", "ELEMENTAL", "GIANT", "UNDEAD", "HUMANOID", false, "MECHANICAL" }
local MAIN, OFF, RANGED = 16, 17, 18
-- The combat ratings by their number: the line, the kind of attack.
local RATINGS = { [2] = "DEFENSE", [3] = "DODGE", [4] = "PARRY", [5] = "BLOCK", [6] = "MELEE_HIT", [7] = "RANGED_HIT",
    [8] = "SPELL_HIT", [9] = "MELEE_CRIT", [10] = "RANGED_CRIT", [11] = "SPELL_CRIT", [18] = "MELEE_HASTE",
    [19] = "RANGED_HASTE", [20] = "SPELL_HASTE", [24] = "EXPERTISE" }
-- A point of rating, in percent (the fake game's GetCombatRatingBonusForCombatRatingValue).
local PER_RATING = 1 / 14
local DEFENSE_SKILL = 95

-- ---------- The sum ----------
local Sum = {}
Sum.__index = Sum

-- One of a value's four modifiers: its base's points and share, its total's points and share (none past -100 %: the
-- original's AddPct on what is left); what `self.source` gives of it kept beside.
function Sum:mod(line, way, v)
    local m = self.mods[line]
    if not m then
        m = { base = 0, basePct = 1, flat = 0, pct = 1 }
        self.mods[line] = m
    end
    if v < 0 and way == "flat" and line:find("_HASTE", 1, true) then
        -- (the time longer by so much: Transi's -25, a time of 125 for 100, the game's -20 %; the probe, 2026-12-29)
        v = (100 / (100 - v) - 1) * 100
    end
    if way == "base" or way == "flat" then
        m[way] = m[way] + v
        self.products[line] = (self.products[line] or 1) * (1 + v / 100)
        self:row(line, "points", v)
    else
        m[way] = m[way] * max(0, 1 + v / 100)
        self:row(line, "share", v)
    end
end
function Sum:row(line, what, v)
    local rows = self.rows[line] or {}
    self.rows[line] = rows
    local r = rows[self.source] or {}
    rows[self.source] = r
    r[what] = (r[what] or 0) + v
    r.unsure = r.unsure or self.hidden or nil
end
function Sum:get(line)
    return self.mods[line] or { base = 0, basePct = 1, flat = 0, pct = 1 }
end
-- A rating's points, on its line as what they come to.
function Sum:rating(cr, v)
    self.ratings[cr] = (self.ratings[cr] or 0) + v
    self:row(RATINGS[cr], "points", v * (cr == 2 and 1 or PER_RATING))
end
-- A share of an attribute, worked out once the attributes are.
function Sum:ofStat(line, stat, v)
    self.later[#self.later + 1] = { line = line, stat = stat, v = v, source = self.source, hidden = self.hidden }
end
function Sum:skill(line, v)
    if line == DEFENSE_SKILL then
        self:mod("DEFENSE", "flat", v)
    else
        self.skills[line] = (self.skills[line] or 0) + v
        self:row("SKILL" .. line, "points", v)
    end
end

local function eachSchool(mask, first, fn)
    for k = first, 6 do
        if has(mask, k) then
            fn(k)
        end
    end
end

-- What each kind of aura does, by the game's number: (the sum, its misc, its second misc, its points, whether the weapon
-- of a slot is one its spell asks, its spell).
local function attribute(way)
    return function(s, misc, _, v)
        for i, line in ipairs(ATTRIBUTES) do
            if misc == -1 or misc == i - 1 then
                s:mod(line, way, v)
            end
        end
    end
end
local function to(line, way)
    return function(s, _, _, v)
        s:mod(line, way or "flat", v)
    end
end
local function all(...)
    local lines = { ... }
    return function(s, _, _, v)
        for _, line in ipairs(lines) do
            s:mod(line, "flat", v)
        end
    end
end
-- (a weapon's own: the attacks made with a weapon its spell asks; the spells where it asks none, or any melee one:
-- Conviction's « all spells and attacks », where Hack and Slash's « with Daggers and Fist Weapons » is theirs alone)
local ANY_MELEE = 173555
local function byWeapon(melee, ranged, spells)
    return function(s, _, _, v, fits, spell)
        if fits(MAIN) then
            s:mod(melee, "flat", v)
        end
        if fits(RANGED) then
            s:mod(ranged, "flat", v)
        end
        if spells and (fits == Server.ANY or not spell.weapon or spell.weapon[2] == ANY_MELEE) then
            s:mod(spells, "flat", v)
        end
    end
end
local function ifMana(fn)
    return function(s, misc, second, v)
        if misc == 0 and s.c.mana then
            fn(s, misc, second, v)
        end
    end
end
-- (of the power shown: the mana, 0, the rage, 1, the energy, 3)
local function ifShown(way)
    return function(s, misc, _, v)
        if misc == s.c.power then
            s:mod("POWER", way, v)
        end
    end
end
local function ifPhysical(line)
    return function(s, misc, _, v)
        if has(misc, 0) then
            s:mod(line, "flat", v)
        end
    end
end
local function ifNone(line)
    return function(s, misc, _, v)
        if misc == 0 then
            s:mod(line, "flat", v)
        end
    end
end
local function against(prefix)
    return function(s, misc, _, v)
        for i, kind in ipairs(CREATURES) do
            if kind and has(misc, i - 1) then
                s:mod(prefix .. kind, "flat", v)
            end
        end
    end
end
local function speed(kind)
    return function(s, _, _, v)
        s.speeds[#s.speeds + 1] = { kind = kind, v = v, source = s.source, hidden = s.hidden }
    end
end
local KINDS = {
    [29] = attribute("flat"), [80] = attribute("basePct"),
    [137] = function(s, _, mask, v)
        for i, line in ipairs(ATTRIBUTES) do
            if mask == 0 or has(mask, i - 1) then
                s:mod(line, "pct", v)
            end
        end
    end,
    [99] = to("ATTACK_AP"), [124] = to("RANGED_ATTACK_AP"), [166] = to("ATTACK_AP", "pct"),
    [167] = to("RANGED_ATTACK_AP", "pct"),
    -- (of the strength or the agility: what the game's own call of them says, GetAttackPowerForStat)
    [598] = function(s, misc, _, v)
        if misc > 1 then
            s:ofStat("ATTACK_AP", misc + 1, v)
        else
            s.perStat[misc + 1] = s.perStat[misc + 1] + v / 100
        end
    end,
    [580] = function(s, misc, _, v)
        if misc > 1 then
            s:ofStat("RANGED_ATTACK_AP", misc + 1, v)
        else
            s.perStat[misc + 3] = s.perStat[misc + 3] + v / 100
        end
    end,
    -- the damage done: each school's spells, the weapons' blows (the physical)
    [13] = function(s, misc, _, v)
        eachSchool(misc, 1, function(k)
            s:mod("SPELLPOWER_" .. SCHOOLS[k], "flat", v)
        end)
        if has(misc, 0) then
            s:mod("PHYSICAL_POINTS", "flat", v)
        end
    end,
    [79] = function(s, misc, _, v, fits, spell)
        eachSchool(misc, 1, function(k)
            -- (where its spell asks a weapon, that weapon's blows alone, but for one the game marks as more than them:
            -- Two-Handed Weapon Specialization, « the Physical and Holy damage you deal »)
            if fits == Server.ANY or not spell.weapon or has(spell.flags[4], MORE_THAN_ITS_BLOWS) then
                s:mod("SHARE_" .. SCHOOLS[k], "flat", v)
            end
        end)
        if has(misc, 0) and (fits(MAIN) or fits(OFF)) then
            s:mod("PHYSICAL_SHARE", "flat", v)
        end
        if has(misc, 0) and fits(RANGED) then
            s:mod("SHOTS_SHARE", "flat", v)
        end
    end,
    [135] = to("SPELLHEALING"), [136] = to("HEALDONE"),
    [174] = function(s, misc, second, v)
        eachSchool(misc, 1, function(k)
            s:ofStat("SPELLPOWER_" .. SCHOOLS[k], second + 1, v)
        end)
    end,
    [175] = function(s, misc, _, v)
        s:ofStat("SPELLHEALING", misc + 1, v)
    end,
    [317] = function(s, _, _, v)
        for _, school in ipairs(SCHOOLS) do
            s:mod("SPELLPOWER_" .. school, "pct", v)
        end
        s:mod("SPELLHEALING", "pct", v)
    end,
    [34] = to("HEALTH"), [230] = to("HEALTH"), [250] = to("HEALTH"), [133] = to("HEALTH", "pct"),
    [35] = ifShown("flat"), [418] = ifShown("flat"), [178] = ifShown("pct"),
    -- (the melee's the better hand's, as the sheet shows it: the off hand's apart till the sheet)
    [54] = function(s, misc, _, v, fits, spell)
        byWeapon("MELEE_HIT", "RANGED_HIT")(s, misc, nil, v, fits, spell)
        if fits(OFF) then
            s:mod("OFFHAND_HIT", "flat", v)
        end
    end,
    [52] = byWeapon("MELEE_CRIT", "RANGED_CRIT"),
    [55] = to("SPELL_HIT"), [57] = to("SPELL_CRIT"), [290] = byWeapon("MELEE_CRIT", "RANGED_CRIT", "SPELL_CRIT"),
    [49] = to("DODGE"), [47] = to("PARRY"), [51] = to("BLOCK"),
    [319] = to("MELEE_HASTE"), [9] = to("MELEE_HASTE"), [140] = to("RANGED_HASTE"), [557] = to("RANGED_HASTE"),
    [192] = all("MELEE_HASTE", "RANGED_HASTE"), [342] = all("MELEE_HASTE", "RANGED_HASTE"),
    [65] = to("SPELL_HASTE"), [216] = to("SPELL_HASTE"), [193] = all("MELEE_HASTE", "RANGED_HASTE", "SPELL_HASTE"),
    [189] = function(s, misc, _, v)
        for cr in pairs(RATINGS) do
            if has(misc, cr - 1) then
                s:rating(cr, v)
            end
        end
    end,
    [85] = ifMana(to("REGEN")), [110] = ifMana(to("REGEN", "pct")),
    [134] = ifMana(function(s, _, _, v)
        s.keep = s.keep + v / 100
        s:row("REGEN", "keep", v)
    end),
    [161] = to("HEALTH_REGEN"), [88] = to("HEALTH_REGEN", "pct"),
    [116] = function(s, _, _, v)
        s.healthKeep = s.healthKeep + v / 100
        s:row("HEALTH_REGEN", "keep", v)
    end,
    [274] = to("BLOCKVALUE"), [272] = to("BLOCKVALUE", "pct"),
    -- the resistances, the armour the first of them
    [22] = function(s, misc, _, v)
        eachSchool(misc, 0, function(k)
            s:mod(SCHOOLS[k] or "ARMOR", "flat", v)
        end)
    end,
    [83] = function(s, misc, _, v)
        eachSchool(misc, 0, function(k)
            s:mod(SCHOOLS[k] or "ARMOR", "base", v)
        end)
    end,
    [101] = function(s, misc, _, v)
        eachSchool(misc, 0, function(k)
            s:mod(SCHOOLS[k] or "ARMOR", "pct", v)
        end)
    end,
    [142] = function(s, misc, _, v)
        eachSchool(misc, 0, function(k)
            s:mod(SCHOOLS[k] or "ARMOR", "basePct", v)
        end)
    end,
    -- (the items' armour by a share too: beside a 142 of the same spell, the same share said twice)
    [466] = function(s, _, _, v, _, spell)
        for _, e in ipairs(spell.effects) do
            if e[1] == 142 then
                return
            end
        end
        s:mod("ARMOR", "basePct", v)
    end,
    [674] = function(s, misc, _, v)
        if misc == 1 then
            s:mod("ARMOR", "flat", v)
        end
    end,
    [268] = function(s, misc, _, v)
        s:ofStat("ARMOR", misc + 1, v)
    end,
    [30] = function(s, misc, _, v)
        s:skill(misc, v)
    end,
    [123] = function(s, misc, _, v)
        if has(misc, 0) then
            s:mod("ARMORPEN", "flat", -v)
        end
        if floor(misc / 2) % 64 ~= 0 then
            s:mod("SPELLPENETRATION", "flat", -v)
        end
    end,
    [280] = to("ARMORPEN", "pct"), [240] = to("EXPERTISE"),
    -- (the strongest raise and the strongest reduction alone: Sheet)
    [118] = function(s, _, _, v)
        s.healing[#s.healing + 1] = { v = v, source = s.source, hidden = s.hidden }
    end,
    -- (what is being eaten, in the health's regeneration while one sits)
    [84] = function(s, _, _, v)
        s.eaten = s.eaten + v
    end,
    [115] = to("HEALTAKEN_FLAT"), [87] = ifPhysical("DAMAGETAKEN"),
    [14] = ifPhysical("DAMAGETAKEN_POINTS"), [10] = ifPhysical("THREAT"), [15] = to("THORNS"),
    [154] = ifNone("STEALTH"), [17] = ifNone("STEALTH_DETECT"),
    -- (the stealth itself, of a class that has one, and what a poison takes off anyone's: one sum, `hid` while
    -- something of it is on)
    [16] = function(s, misc, _, v)
        if misc == 0 and (v < 0 or s.c.stealths and s.c.stealths[1]) then
            s:mod("STEALTH", "flat", v)
            s.hid = s.hid or v >= 0
        end
    end,
    [102] = against("VS_AP_"), [131] = against("VS_RANGED_"), [180] = against("VS_SPELLS_"),
}
KINDS[98] = KINDS[30]
for _, kind in ipairs({ 31, 129, 171, 32, 130, 172, 58, 33 }) do
    KINDS[kind] = speed(kind)
end
Server.KINDS = KINDS

-- What an item's or an enchantment's stat does, by the game's name of it (ITEM_MOD_<name>_SHORT); those of no line of
-- the sheet, by why.
local function rating(...)
    local kinds = { ... }
    return function(s, v)
        for _, cr in ipairs(kinds) do
            s:rating(cr, v)
        end
    end
end
local function plain(way, ...)
    local lines = { ... }
    return function(s, v, worn)
        for _, line in ipairs(lines) do
            s:mod(line, worn and way or "flat", v)
        end
    end
end
local SPELLS = {}
for i, school in ipairs(SCHOOLS) do
    SPELLS[i] = "SPELLPOWER_" .. school
end
local STATS = {
    MANA = function(s, v, worn)
        if s.c.power == 0 then
            s:mod("POWER", worn and "base" or "flat", v)
        end
    end,
    HEALTH = plain("base", "HEALTH"),
    DEFENSE_SKILL_RATING = function(s, v) s:skill(DEFENSE_SKILL, v) end, DODGE_RATING = rating(3), PARRY_RATING = rating(4),
    BLOCK_RATING = rating(5), HIT_RATING = rating(6, 7, 8), CRIT_RATING = rating(9, 10, 11),
    HASTE_RATING = rating(18, 19, 20), EXPERTISE_RATING = rating(24),
    ATTACK_POWER = plain("flat", "ATTACK_AP", "RANGED_ATTACK_AP"), RANGED_ATTACK_POWER = plain("flat", "RANGED_ATTACK_AP"),
    SPELL_HEALING_DONE = plain("flat", "SPELLHEALING"), SPELL_DAMAGE_DONE = plain("flat", unpack(SPELLS)),
    SPELL_POWER = plain("flat", "SPELLHEALING", unpack(SPELLS)), SPELL_PENETRATION = plain("flat", "SPELLPENETRATION"),
    MANA_REGENERATION = function(s, v)
        if s.c.mana then
            s:mod("REGEN", "flat", v)
        end
    end,
    HEALTH_REGEN = plain("flat", "HEALTH_REGEN"), BLOCK_VALUE = plain("flat", "BLOCKVALUE"),
    EXTRA_ARMOR = plain("flat", "ARMOR"),
    SPELL_RESISTANCE_ALL_SCHOOLS = plain("base", unpack(SCHOOLS)), PHYSICAL_DAMAGE_DONE = plain("flat", "PHYSICAL_POINTS"),
}
for i, line in ipairs(ATTRIBUTES) do
    STATS[line] = plain("base", line)
    STATS["RESISTANCE" .. i + 1] = plain("base", SCHOOLS[i + 1])
end
STATS.RESISTANCE0, STATS.RESISTANCE1 = plain("base", "ARMOR"), plain("base", "HOLY")
for _, school in ipairs(SCHOOLS) do
    STATS[school .. "_DAMAGE_DONE"] = plain("flat", "SPELLPOWER_" .. school)
    STATS[school .. "_PENETRATION"] = plain("flat", "SPELLPENETRATION")
end
for _, kind in pairs(CREATURES) do
    if kind then
        STATS["ATTACK_POWER_VS_" .. kind] = plain("flat", "VS_AP_" .. kind)
        STATS["SPELL_DAMAGE_VS_" .. kind] = plain("flat", "VS_SPELLS_" .. kind)
    end
end
-- (the weapons' and the trades' skills by their line, « Armes de pugilat » and not « Mains nues » for the fists' as
-- the items word it: no stat the game names to an addon, a line of the item's tooltip says it)
local SKILLS = { SWORDS = 43, AXES = 44, BOWS = 45, GUNS = 46, MACES = 54, TWOHANDED_SWORDS = 55, STAVES = 136,
    TWOHANDED_MACES = 160, FIST_WEAPONS = 473, TWOHANDED_AXES = 172, DAGGERS = 173, THROWN = 176, CROSSBOWS = 226,
    WANDS = 228, POLEARMS = 229, HERBALISM = 182, MINING = 186, SKINNING = 393, COOKING = 185, FISHING = 356 }
local SKILL_WORDS = { TWOHANDED_SWORDS = "TWO-HANDED_SWORDS", TWOHANDED_MACES = "TWO-HANDED_MACES",
    TWOHANDED_AXES = "TWO-HANDED_AXES", THROWN = "THROWN_WEAPONS" }
for name, line in pairs(SKILLS) do
    STATS[name] = function(s, v)
        s:skill(line, v)
    end
end
Server.STATS = STATS
function Sum:stat(name, v, worn)
    local fn = STATS[name]
    if not fn then
        error("the server knows no stat named " .. tostring(name), 0)
    end
    fn(self, v, worn)
end

-- ---------- What a thing asks of who has it ----------
local PASSIVE, HIDDEN, OUTDOORS = 6, 7, 15
local FORM_OR_NONE, NOT_IN_BATTLE = 19, 28
-- The forms that are no shapeshift (the warrior's stances, the stealth, the shadow's): one acts as out of any in them.
local NO_SHIFT = { [17] = true, [18] = true, [19] = true, [28] = true, [30] = true }

-- (a cast asks its caster's weapon, as it is cast: the aura it leaves counts whatever is in hand)
function Server.ANY()
    return true
end
-- Whether the weapon or the shield in a slot is one a spell asks (SpellEquippedItems); any will do where it asks none.
local function fitting(c, weapon)
    return function(slot)
        if not weapon or weapon[1] > 100 then
            return true
        elseif weapon[1] == 4 then
            -- (a shield: every blow of who wears one)
            slot = OFF
        end
        local worn = c.gear[slot]
        local item = worn and Server.Row("items", worn.item)
        if not item then
            return false
        end
        return item[1] == weapon[1] and (weapon[2] == 0 or has(weapon[2], item[2]))
            and (weapon[3] == 0 or has(weapon[3], item[3] == 21 and 21 or item[3] == 22 and 22 or slot == OFF and 22 or 21))
    end
end
-- Whether a spell the character has for good (worn, learnt, a talent's) counts now.
function Server.Counts(c, id, talent)
    local spell = spellOf(id)
    local flags = spell.flags
    if talent and not has(flags[1], PASSIVE) and not has(flags[1], HIDDEN) or spell.area or spell.states then
        return false
    end
    local fits = fitting(c, spell.weapon)
    if not (fits(MAIN) or fits(OFF) or fits(RANGED)) then
        return false
    end
    if has(flags[1], OUTDOORS) and c.indoors or has(flags[3], NOT_IN_BATTLE) and c.place == "pvp" then
        return false
    end
    local form, forms = c.form or 0, spell.forms or { 0, 0, 0, 0 }
    local function within(first, second)
        return form > 0 and (form <= 32 and has(first, form - 1) or form > 32 and has(second, form - 33))
    end
    if within(forms[3], forms[4]) then
        return false
    elseif within(forms[1], forms[2]) then
        return true
    end
    local asks = forms[1] ~= 0 or forms[2] ~= 0
    if form > 0 and not NO_SHIFT[form] then
        return not asks
    end
    return not asks or has(flags[2], FORM_OR_NONE)
end

-- ---------- What its points are ----------
-- The effects a spell has where the character is, and how many: a raid of forty's own in place of the usual ones.
local function effectsOf(c, spell)
    local raid = c.difficulty == 186 and spell.raid
    return raid and raid[1] or spell.effects, raid and raid[2] or spell.count
end
-- An effect's points at the character's level, as the original server counts them; and whether an addon can know them.
local function pointsOf(c, spell, e)
    local v, level = e[4], c.level
    if e[8] ~= 0 then
        local of, lowest, most = spell.levels[1], spell.levels[2], spell.levels[3]
        if most > 0 and level > most then
            level = most
        elseif level < lowest then
            level = lowest
        end
        local more = (level - of) * e[8]
        v = v + (more >= 0 and floor(more) or -floor(-more))
    end
    return v, not e[9]
end
-- (Enum.TraitPointsOperationType: 0 the curve's value in place of the spell's, 1 the spell's by it)
local function talentPoints(c, spell, e, talent)
    local own, known = pointsOf(c, spell, e)
    local by = talent.points[e[5]]
    local v = by and (by[2][talent.rank] or by[2][#by[2]])
    if not v then
        return own, known
    end
    return by[1] == 1 and own * v or v, by[1] ~= 1 or known
end

-- ---------- The character ----------
-- (an effect on another than who has the spell: the pet, an enemy, the group)
local OWN_TARGETS = { [0] = true, [1] = true }

function Server.Run(c)
    local s = setmetatable({ c = c, mods = {}, rows = {}, products = {}, ratings = {}, skills = {}, later = {}, speeds = {}, keep = 0,
        healthKeep = 0, perStat = { 0, 0, 0, 0 }, healing = {}, eaten = 0 }, Sum)
    local shown, met = {}, {}
    -- one of the game's auras, whatever its spell asks: it is there, all its effects count
    local function aura(id, stacks)
        local spell, n = spellOf(id), max(1, stacks or 1)
        met[id] = true
        s.source = "aura:" .. id
        local points, sent = {}, has(spell.flags[3], 12)
        local effects, count = effectsOf(c, spell)
        for i = 1, count do
            points[i] = 0
        end
        local once = {}
        for _, e in ipairs(effects) do
            local v, known = pointsOf(c, spell, e)
            -- (the same for its caster and for its target: once on each of them)
            local same = e[1] .. ":" .. e[2] .. ":" .. e[3] .. ":" .. v
            local twin = once[same] and (once[same] == 1) ~= (e[6] == 1)
            once[same] = once[same] or e[6]
            -- (the points the game alone knows: some)
            v = known and v or (e[4] ~= 0 and e[4] or 7)
            if not e[10] and spell.stacks > 1 then
                v = v * n
            end
            points[e[5] + 1] = v
            if KINDS[e[1]] and not twin then
                s.hidden = not known and not (sent and v ~= 0)
                KINDS[e[1]](s, e[2], e[3], v, Server.ANY, spell)
                s.hidden = nil
            end
        end
        local harmful = false
        for _, e in ipairs(effects) do
            harmful = harmful or e[4] < 0
        end
        shown[#shown + 1] = { harmful = harmful, spellId = id, name = "Aura " .. id, icon = 136000,
            applications = spell.stacks > 1 and n or 0, points = sent and points or nil }
    end
    for _, a in ipairs(c.auras or {}) do
        aura(a[1], a[2])
    end
    -- a spell one has for good: its own effects on who has it, where it counts. One the game shows as an aura (an item's
    -- that isn't passive) is that aura
    local function forGood(id, source, talent)
        local spell = spellOf(id)
        if not spell or met[id] then
            return
        elseif not talent and not has(spell.flags[1], PASSIVE) and not has(spell.flags[1], HIDDEN) then
            aura(id)
            return
        elseif not Server.Counts(c, id, talent) then
            return
        end
        s.source = source
        for _, e in ipairs((effectsOf(c, spell))) do
            if KINDS[e[1]] and OWN_TARGETS[e[6]] then
                local v, known
                if talent then
                    v, known = talentPoints(c, spell, e, talent)
                else
                    v, known = pointsOf(c, spell, e)
                end
                s.hidden = not known
                KINDS[e[1]](s, e[2], e[3], v, fitting(c, spell.weapon), spell)
                s.hidden = nil
            end
        end
    end
    local function enchanted(id, source)
        for _, line in ipairs(Server.Row("enchants", id) or {}) do
            s.source = source
            if line[1] == 3 then
                forGood(line[2], source)
            elseif line[1] == 4 then
                s:mod(line[2] == 0 and "ARMOR" or SCHOOLS[line[2]], "flat", line[3])
            else
                s:stat(line[2], line[3], false)
            end
        end
    end
    local sets, order = {}, {}
    for slot = 1, 19 do
        local g = c.gear[slot]
        if g then
            local item = Server.Row("items", g.item)
            s.source = "item:" .. g.item
            for name, v in pairs(g.stats or {}) do
                s:stat(name:match("^ITEM_MOD_(.+)_SHORT$") or name:match("^(RESISTANCE%d)_NAME$"), v, true)
            end
            for _, id in ipairs(item[5]) do
                forGood(id, "item:" .. g.item)
            end
            if g.enchant then
                enchanted(g.enchant, "enchant:" .. g.enchant)
            end
            if item[4] ~= 0 then
                if not sets[item[4]] then
                    order[#order + 1] = item[4]
                end
                sets[item[4]] = (sets[item[4]] or 0) + 1
            end
        end
    end
    if c.quiver then
        for _, id in ipairs(Server.Row("items", c.quiver)[5]) do
            forGood(id, "quiver")
        end
    end
    for _, slot in ipairs({ MAIN, OFF, RANGED }) do
        local oil = c.oils and c.oils[slot]
        if oil and c.gear[slot] then
            enchanted(oil, "enchant:" .. oil)
        end
    end
    for _, set in ipairs(order) do
        local of = Server.Row("sets", set)
        local trade = of and of.trade
        if of and (trade[1] == 0 or (c.trades and c.trades[trade[1]] or 0) >= trade[2]) then
            for _, bonus in ipairs(of.spells) do
                if sets[set] >= bonus[1] then
                    forGood(bonus[2], "spell:" .. bonus[2])
                end
            end
        end
    end
    for _, t in ipairs(c.talents or {}) do
        forGood(t.spell, "talent:" .. t.spell, t)
    end
    for _, id in ipairs(c.passives or {}) do
        forGood(id, "spell:" .. id)
    end
    -- (hidden by nothing yet: what its best rank would give)
    local best, by
    for _, id in ipairs(not s.hid and c.stealths or {}) do
        local spell = spellOf(id)
        for _, e in ipairs((effectsOf(c, spell))) do
            local v = e[1] == 16 and pointsOf(c, spell, e)
            if v and (not best or v > best) then
                best, by = v, id
            end
        end
    end
    if best then
        s.source = "spell:" .. by
        s:mod("STEALTH", "flat", best)
    end
    return Server.Sheet(s, shown)
end

-- An item as an addon has it, « item:id:enchantment », its stats by the game's names of them, its kind and its set;
-- and the lines of its tooltip that say what those don't, its skills'.
function Server.Item(g)
    local item, stats, lines = Server.Row("items", g.item), {}, {}
    for key, v in pairs(g.stats or {}) do
        local name = key:match("^ITEM_MOD_(.+)_SHORT$")
        if SKILLS[name] then
            local says = _G["TOOLTIP_ITEM_STAT_SKILL_" .. (SKILL_WORDS[name] or name) .. "_INCREASE"]
            lines[#lines + 1] = (says:gsub("%%1%$d", v))
        else
            stats[key] = v
        end
    end
    return { item = "item:" .. g.item .. ":" .. (g.enchant or 0), name = "Objet " .. g.item, quality = 2, stats = stats,
        class = item[1], subclass = item[2], set = item[4] ~= 0 and item[4] or nil }, lines
end

-- ---------- The sheet ----------
-- What the level and the class give the attack power, and a point of strength and of agility (the original server's
-- UpdateAttackPowerAndDamage; in Forever none of a ranged one for a class that shoots nothing): the melee's, the
-- ranged's.
local POWER = {
    WARRIOR = { 3, -20, 2, 0, 1, -10, 0, 1 }, PALADIN = { 3, -20, 2, 0, 0, 0, 0, 0 }, HUNTER = { 2, -20, 1, 1, 2, -10, 0, 2 },
    ROGUE = { 2, -20, 1, 1, 1, -10, 0, 1 }, SHAMAN = { 2, -20, 2, 0, 0, 0, 0, 0 }, DRUID = { 0, -20, 2, 0, 0, 0, 0, 0 },
    MAGE = { 0, -10, 1, 0, 0, 0, 0, 0 }, PRIEST = { 0, -10, 1, 0, 0, 0, 0, 0 }, WARLOCK = { 0, -10, 1, 0, 0, 0, 0, 0 },
}
local BLOCKS = { WARRIOR = true, PALADIN = true, SHAMAN = true }
-- (the forms' base a point of mana and health stands on: none; what a point of spirit gives the health past 50)
local HEALTH_PAST = { WARRIOR = 1 / 2, PALADIN = 1 / 8, HUNTER = 1 / 8, ROGUE = 1 / 3, PRIEST = 1 / 24, SHAMAN = 1 / 14,
    MAGE = 1 / 24, WARLOCK = 1 / 22, DRUID = 1 / 16 }
local function capped(v, first, past)
    return min(v, 50) * first + max(0, v - 50) * past
end
-- (the weapons' skill lines by their kind, the game's item subclasses)
local WEAPON_LINES = { [0] = 44, 172, 45, 46, 54, 160, 229, 43, 55, [10] = 136, [13] = 162, [15] = 173, [16] = 176,
    [18] = 226, [19] = 228, [20] = 356 }

-- A point of agility's critical strike, of intellect's on the spells: any will do, the game saying its own.
local CRIT_PER_AGILITY, CRIT_PER_INTELLECT = 0.0005, 0.0004

local function tenThousandth(v)
    return floor(v * 10000 + 0.5) / 10000
end

function Server.Sheet(s, shown)
    local c, rows = s.c, s.rows
    local class = c.class[2]
    local calls, ratings = {}, {}
    local state = { level = c.level, race = c.race, class = c.class, form = c.form, calls = calls, ratings = ratings,
        power = { c.power, ({ [0] = "MANA", "RAGE", [3] = "ENERGY" })[c.power] }, stats = {}, auras = { HELPFUL = {}, HARMFUL = {} }, items = {},
        enchants = {}, talents = {}, known = c.passives or {}, skills = {}, place = c.place or "none",
        difficulty = c.difficulty, indoors = c.indoors, shield = c.shield, move = {}, moving = { mounted = c.mounted } }
    if c.stealths and c.stealths[1] then
        state.known = { unpack(state.known) }
        for _, id in ipairs(c.stealths) do
            state.known[#state.known + 1] = id
        end
    end
    for _, a in ipairs(shown) do
        local list = state.auras[a.harmful and "HARMFUL" or "HELPFUL"]
        a.harmful = nil
        list[#list + 1] = a
    end
    -- the attributes: the created one and the items', by the shares of them, then the rest, the whole by its shares
    local stats = {}
    for i, line in ipairs(ATTRIBUTES) do
        local m, created = s:get(line), c.created[i]
        local v = max(0, floor(((created + m.base) * m.basePct + m.flat) * m.pct + 1e-6))
        stats[i] = v
        local change = v - created
        state.stats[i] = { v, v, max(change, 0), min(change, 0) }
    end
    for _, l in ipairs(s.later) do
        s.source, s.hidden = l.source, l.hidden
        s:mod(l.line, "flat", stats[l.stat] * l.v / 100)
    end
    s.hidden = nil
    local strength, agility, stamina, intellect, spirit = unpack(stats)
    local function whole(line, created, own)
        local m = s:get(line)
        return max(0, floor(((created + m.base) * m.basePct + m.flat + (own or 0)) * m.pct + 1e-6))
    end
    calls["UnitHPPerStamina player"] = { 15 }
    calls["UnitHealthMax player"] = { whole("HEALTH", c.health, min(stamina, 20) + max(0, stamina - 20) * 15) }
    local mana = c.mana and c.power == 0 and whole("POWER", c.mana, min(intellect, 20) + max(0, intellect - 20) * 15)
    calls["UnitPowerMax player"], state.mana = { mana or whole("POWER", 100) }, mana or c.mana or 0
    local armor = whole("ARMOR", 0, agility * 2)
    calls["UnitArmor player"] = { armor, armor, armor, 0 }
    for k = 2, 6 do
        local v = whole(SCHOOLS[k], 0)
        calls["UnitResistance player " .. k] = { 0, v, v, v }
    end
    -- the attack powers: the level's, the class's, the attributes' and the shares of another in the game's base
    local P = POWER[class]
    for i, p in ipairs({ { "ATTACK_AP", "UnitAttackPower player", 0, "GetAttackPowerForStat", 0 },
        { "RANGED_ATTACK_AP", "UnitRangedAttackPower player", 4, "GetRangedAttackPowerForStat", 2 } }) do
        local perStrength, perAgility = P[p[3] + 3] + s.perStat[p[5] + 1], P[p[3] + 4] + s.perStat[p[5] + 2]
        local ofStats = 0
        for _, l in ipairs(s.later) do
            ofStats = ofStats + (l.line == p[1] and stats[l.stat] * l.v / 100 or 0)
        end
        local base = P[p[3] + 1] * c.level + P[p[3] + 2] + strength * perStrength + agility * perAgility + ofStats
        local m = s:get(p[1])
        local v = max(0, floor((base + m.flat - ofStats) * m.pct + 1e-6))
        base = floor(base + 1e-6)
        calls[p[2]] = { base, max(v - base, 0), min(v - base, 0) }
        calls[p[4] .. " 1 " .. strength] = { strength * perStrength }
        s.powers = s.powers or {}
        s.powers[i] = v
    end
    calls.GetOverrideAPBySpellPower = { 0 }
    -- (what another figure of an attribute would give, as the game's own calls say it)
    local function perPoint(stat, p, kept)
        return P[p + stat] + s.perStat[kept + stat]
    end
    local ofFigure = {
        GetAttackPowerForStat = function(i, v) return v * perPoint(i, 2, 0) end,
        GetRangedAttackPowerForStat = function(i, v) return v * perPoint(i, 6, 2) end,
        GetCritChanceFromStat = function(_, v) return v * CRIT_PER_AGILITY end,
        GetSpellCritChanceFromStat = function(_, v) return v * CRIT_PER_INTELLECT end,
    }
    setmetatable(calls, { __index = function(_, call)
        local name, i, v = call:match("^(%S+) (%d+) (%-?%d+)$")
        return ofFigure[name] and { ofFigure[name](tonumber(i), tonumber(v)) } or nil
    end })
    -- the skills: the defence's, the hands'
    local skill = c.skill or c.level * 5
    local defense = max(0, skill + s:get("DEFENSE").flat + (s.ratings[2] or 0))
    calls["UnitDefenseSkill player"] = { skill, defense - skill }
    local function lineOf(slot)
        local g = c.gear[slot]
        local item = g and Server.Row("items", g.item)
        if class == "DRUID" and c.form then
            return 3014
        elseif not g then
            return slot == MAIN and 162 or nil
        end
        return item[1] == 2 and WEAPON_LINES[item[2]] or nil
    end
    local function pastMost(slot)
        local line = lineOf(slot)
        if not line then
            -- (nothing to shoot with: the fists' skill against the level's most, as the ranged critical strike of a
            -- paladin and a shaman answers; the probe, to 2026-12-29. Fists hardly used, a weapon in hand)
            if slot ~= RANGED then
                return 0
            end
            local fists = lineOf(MAIN) == 162 and skill or c.level * 2 + 1
            state.skills[162] = { rank = fists, modifier = s.skills[162] or 0, name = "Mains nues" }
            return (fists + (s.skills[162] or 0) - c.level * 5) * 0.04
        end
        state.skills[line] = { rank = skill, modifier = s.skills[line] or 0, name = "Arme " .. line }
        return (skill + (s.skills[line] or 0) - c.level * 5) * 0.04
    end
    for line, rank in pairs(c.trades or {}) do
        state.skills[line] = { rank = rank, modifier = s.skills[line] or 0, name = "Métier " .. line }
    end
    -- the chances
    for cr, v in pairs(s.ratings) do
        ratings[cr] = { v, v * PER_RATING }
    end
    local function rated(cr)
        return (s.ratings[cr] or 0) * PER_RATING
    end
    local own = c.own or 2.35
    local agilityCrit, agilityDodge = agility * CRIT_PER_AGILITY, agility * 0.0007
    local intellectCrit = intellect * CRIT_PER_INTELLECT
    calls["GetCritChanceFromStat 2 " .. agility] = { agilityCrit }
    calls["GetSpellCritChanceFromStat 4 " .. intellect] = { intellectCrit }
    calls.GetDodgeChanceFromAttribute = { agilityDodge }
    local function chance(line, cr, more)
        return tenThousandth(max(0, own + s:get(line).flat + rated(cr) + more))
    end
    local guard = (defense - c.level * 5) * 0.04
    calls.GetCritChance = { chance("MELEE_CRIT", 9, agilityCrit * 100 + pastMost(MAIN)) }
    calls.GetRangedCritChance = { chance("RANGED_CRIT", 10, agilityCrit * 100 + pastMost(RANGED)) }
    calls.GetSpellCritChance = { chance("SPELL_CRIT", 11, intellectCrit * 100) }
    calls.GetDodgeChance = { chance("DODGE", 3, agilityDodge * 100 + guard) }
    calls.GetParryChance = { chance("PARRY", 4, guard) }
    calls.GetBlockChance = { chance("BLOCK", 5, guard) }
    calls.GetHitModifier, calls.GetRangedHitModifier = { s:get("MELEE_HIT").flat }, { s:get("RANGED_HIT").flat }
    calls.GetOffhandHitModifier, calls.GetSpellHitModifier = { s:get("OFFHAND_HIT").flat }, { s:get("SPELL_HIT").flat }
    if s:get("OFFHAND_HIT").flat > s:get("MELEE_HIT").flat then
        local ratings_ = rows.MELEE_HIT
        rows.MELEE_HIT = rows.OFFHAND_HIT
        for thing, r in pairs(ratings_ or {}) do
            rows.MELEE_HIT[thing] = rows.MELEE_HIT[thing] or r
        end
    end
    calls.GetExpertise = { tenThousandth(s:get("EXPERTISE").flat + rated(24)), 0 }
    local function haste(line, cr)
        -- (each raise of what the others left, the ratings' one sum)
        local v = (1 + rated(cr) / 100) * (s.products[line] or 1)
        return { tenThousandth((v - 1) * 100), 0 }
    end
    calls.GetMeleeHaste, calls.GetRangedHaste = haste("MELEE_HASTE", 18), haste("RANGED_HASTE", 19)
    calls["UnitSpellHaste player"], calls["UnitAttackSpeed player"] = haste("SPELL_HASTE", 20), { 2 }
    -- the spells
    for k, school in ipairs(SCHOOLS) do
        local v = whole("SPELLPOWER_" .. school, 0)
        calls["GetSpellBonusDamage " .. k + 1] = { v }
    end
    calls.GetSpellBonusHealing = { whole("SPELLHEALING", 0) }
    calls.GetSpellPenetration, calls.GetArmorPenetration = { s:get("SPELLPENETRATION").flat }, { s:get("ARMORPEN").flat }
    -- the regenerations a second: the spirit's, by its shares, and the rest; casting or in a fight, what is kept of it
    local ofSpirit, ofHealth = capped(spirit, 1 / 4, 1 / 8), capped(spirit, 0.1, HEALTH_PAST[class])
    calls.GetManaRegenFromSpirit, calls.GetHealthRegenFromSpirit = { ofSpirit }, { ofHealth }
    local m, h = s:get("REGEN"), s:get("HEALTH_REGEN")
    calls.GetManaRegen = { ofSpirit * m.pct + m.flat / 5, ofSpirit * m.pct * min(1, s.keep) + m.flat / 5 }
    -- (standing, or seated with what is being eaten; in a fight a share kept of it as one stands, not raised)
    calls.GetHealthRegen = { ofHealth * (s.eaten > 0 and 1 or 0.75) * h.pct + (h.flat + s.eaten) / 5,
        ofHealth * 0.75 * s.healthKeep + h.flat / 5 }
    -- the healing taken: the strongest raise and the strongest reduction
    local raised, lowered
    for _, r in ipairs(s.healing) do
        if r.v > 0 and r.v > (raised and raised.v or 0) then
            raised = r
        elseif r.v < 0 and r.v < (lowered and lowered.v or 0) then
            lowered = r
        end
    end
    for _, r in pairs({ raised or false, lowered or false }) do
        if r then
            s.source, s.hidden = r.source, r.hidden
            s:row("HEALTAKEN", "points", r.v)
        end
    end
    s.hidden = nil
    -- the block's value: the shield's and the strength's less the point of the game's own, for a class that blocks,
    -- never below 1 (a paladin's 1 at a strength of 24 to 33 with no shield; the probe, 2026-12-20)
    local b = s:get("BLOCKVALUE")
    if BLOCKS[class] then
        local block = (c.shield or 0) + floor(strength / 20)
        if c.shield then
            s.source = "item:" .. c.gear[OFF].item
            s:row("BLOCKVALUE", "points", c.shield)
        end
        calls.GetShieldBlock = { floor(max(1, block + b.flat - 1) * b.pct + 1e-6) }
    else
        calls.GetShieldBlock = { floor((1 + b.flat) * b.pct + 1e-6) }
    end
    calls["UnitExists pet"] = { c.pet == true }
    -- the speed: of each kind of raise the strongest, those that stack one by the other, the strongest slow
    local ROLES = { [31] = "main", [129] = "stack", [171] = "other" }
    if c.mounted then
        ROLES = { [32] = "main", [130] = "stack", [172] = "other" }
    end
    local best, stack = {}, 1
    s.idle, s.same = {}, {}
    for _, r in ipairs(s.speeds) do
        s.idle[r.source] = true
        local role = r.kind == 33 and "slow" or ROLES[r.kind]
        if role == "stack" then
            stack = stack * (1 + r.v / 100)
            s.source, s.hidden = r.source, r.hidden
            s:row("MOVESPEED", "points", r.v)
        elseif role and (role == "slow") == (r.v < 0) and (not best[role] or math.abs(r.v) > math.abs(best[role].v)) then
            best[role] = r
        end
    end
    -- (two as strong: either)
    for _, r in ipairs(s.speeds) do
        local one = best[r.kind == 33 and "slow" or ROLES[r.kind]]
        s.same[r.source] = one and one.v == r.v and one.source or s.same[r.source]
    end
    for _, r in pairs(best) do
        s.source, s.hidden = r.source, r.hidden
        s:row("MOVESPEED", "points", r.v)
    end
    s.hidden = nil
    local function raise(role)
        return 1 + (best[role] and best[role].v or 0) / 100
    end
    local run = 7 * max(stack, raise("other")) * raise("main") * raise("slow")
    state.move = { 0, run, run, 4.722222 }
    -- the things, as the game says them
    state.lines = {}
    for slot, g in pairs(c.gear) do
        state.items[slot], state.lines[slot] = Server.Item(g)
    end
    for slot, id in pairs(c.oils or {}) do
        if c.gear[slot] then
            state.enchants[slot - 16] = { { hasEnchant = true, enchantType = 2, enchantID = id } }
        end
    end
    state.quiver = c.quiver and ("item:" .. c.quiver) or nil
    for i, t in ipairs(c.talents or {}) do
        state.talents[i] = { spell = t.spell, rank = t.rank, ranks = t.ranks, name = "Talent " .. t.spell }
    end
    return { rows = rows, state = state, own = own, skills = s.skills, idle = s.idle, same = s.same }
end

return Server
