-- KaLi HUD's attributes: what a value is and what it gives, in the sheet's own words. Its head takes what it uses of
-- the files before it, in the TOC's order (Base.lua's Shared).
local _, ns = ...
local Shared = ns.StatsShared
local Format, L, floor, max, min, Stats = Shared.Format, Shared.L, Shared.floor, Shared.max, Shared.min, Shared.Stats
local SCHOOLS, G, percent, number = Shared.SCHOOLS, Shared.G, Shared.percent, Shared.number
local ATTRIBUTE_KEYS, hasMana, hitBy, critBy = Shared.ATTRIBUTE_KEYS, Shared.hasMana, Shared.hitBy, Shared.critBy
local hasteBy, lowestSpell, LIST, Tried = Shared.hasteBy, Shared.lowestSpell, Shared.LIST, Shared.Tried
local attribute, ARMOR_PER_AGILITY = Shared.attribute, Shared.ARMOR_PER_AGILITY
local PERCENT_PER_DEFENSE, POWER_PER_DAMAGE = Shared.PERCENT_PER_DEFENSE, Shared.POWER_PER_DAMAGE
local STRENGTH_PER_BLOCK = Shared.STRENGTH_PER_BLOCK

-- ---------- What a value is and what it gives: the sheet's own words ----------
-- (Ikar 2026-11-19: "can you show, separatly, not only the source for each, but what each provide ?") The game's
-- sheet has a text for each value, in the player's language and the class's own where there's one, with its figures
-- in: what it gives (« Augmente la puissance d'attaque de 220 »), what it is, and notes in grey. Each is built here
-- as the sheet builds it (Camelot's PaperDollFrame.lua and PaperDollFrameStats.lua, their figures worked out the
-- same way), then cut in three (cut) for the tooltip's panels.
-- (POWER_PER_DAMAGE, PERCENT_PER_DEFENSE, STRENGTH_PER_BLOCK: with ARMOR_PER_AGILITY, above)

local function classFile()
    local _, file = UnitClass("player")
    return type(file) == "string" and file or ""
end
local function level()
    return UnitLevel("player") or 0
end

-- A game's text's figures as its language writes them: each « %.2f » the language's decimals, a percent sign after one
-- with the language's own space (the game writes « 6.42% » in every language: « Augmente les chances d'esquiver de
-- 6.42% » beside its card's « 6,4 % », Ikar's screenshot of 2026-11-27; his ruling of 2026-11-21, each language with
-- its own rules). By the text, worked out once: the pattern, each figure's places and whether a percent follows it
-- (false: as it is); a text with numbered figures (« %2$s ») as it is.
Tried.SAID = {}
function Tried.Said(text)
    local said = Tried.SAID[text]
    if said then
        return said
    end
    local out, kinds, from, skip, converts = {}, {}, 1, nil, false
    for start, spec, conv, after in text:gmatch("()%%([^%a%%]*)([%a%%])()") do
        out[#out + 1] = text:sub(from, start - 1)
        from = after
        if start == skip then
            skip = nil
        elseif conv == "%" then
            out[#out + 1] = "%%"
        elseif spec:find("$", 1, true) then
            said = { pattern = text, kinds = {} }
            break
        elseif conv == "f" or conv == "F" then
            local percent = text:sub(after, after + 1) == "%%"
            kinds[#kinds + 1] = { places = tonumber(spec:match("%.(%d+)")) or 6, percent = percent }
            skip, converts = percent and after or nil, true
            out[#out + 1] = "%s"
        else
            kinds[#kinds + 1] = false
            out[#out + 1] = "%" .. spec .. conv
        end
    end
    if not said then
        out[#out + 1] = text:sub(from)
        said = { pattern = table.concat(out), kinds = kinds, converts = converts }
    end
    Tried.SAID[text] = said
    return said
end
Tried.sayArgs = {}
-- One of the game's texts with its figures in (Tried.Said); nil when the game has it not, or a figure is hidden or
-- missing.
local function say(text, ...)
    if type(text) ~= "string" then
        return nil
    end
    local said = Tried.Said(text)
    if not said.converts then
        local ok, out = pcall(string.format, text, ...)
        return ok and out or nil
    end
    local n, args = select("#", ...), Tried.sayArgs
    for i = 1, n do
        local v, kind = (select(i, ...)), said.kinds[i]
        if kind and type(v) == "number" then
            v = kind.percent and Format.PercentOf(v, kind.places) or Format.Decimal(v, kind.places)
        end
        args[i] = v
    end
    local ok, out = pcall(string.format, said.pattern, unpack(args, 1, n))
    for i = 1, n do
        args[i] = nil
    end
    return ok and out or nil
end

-- An attribute's, the class's own text else the default one (PaperDollFrame_SetStatTooltip2).
local function attributeText(i)
    local key, file = ATTRIBUTE_KEYS[i], classFile()
    local text = G(file .. "_" .. key .. "_TOOLTIP") or G("DEFAULT_" .. key .. "_TOOLTIP")
    local v = attribute(i)
    if not (text and v) then
        return nil
    end
    local plain = file == "WARRIOR" or file == "ROGUE"
    if i == 1 then
        return say(text, ns.Plain(GetAttackPowerForStat(1, v)), floor(v / STRENGTH_PER_BLOCK))
    elseif i == 3 then
        local first, per = STAMINA_BREAK or 20, ns.Plain(UnitHPPerStamina("player"))
        return per and say(text, tostring(min(first, v) + (max(first, v) - first) * per))
    elseif i == 4 then
        local crit = ns.Plain(GetSpellCritChanceFromStat(4, v))
        if not crit then
            return nil
        elseif plain then
            return say(text, crit * 100)
        end
        local first = INTELLECT_BREAK or 20
        return say(text, min(first, v) + (max(first, v) - first) * (MANA_PER_INTELLECT or 15), crit * 100)
    elseif i == 5 then
        -- standing, as the sheet takes it: three quarters of the spirit's health, and all of it as one stands
        -- (Tried.HealthStanding: the game's own figure may be a seated one's)
        local health, manaOf = ns.Plain(GetHealthRegenFromSpirit()), ns.Plain(GetManaRegenFromSpirit())
        local all, manaAll = Tried.HealthStanding(), ns.Plain(GetManaRegen())
        if not (health and manaOf and all and manaAll) then
            return nil
        end
        health = health * 0.75
        local out = plain and say(text, health * 5, all) or say(text, health * 5, manaOf * 5, all, manaAll * 5)
        local warning = G("SPIRIT_STANDING_WARNING")
        return out and warning and (out .. "\n\n" .. warning) or out
    end
    local dodge, crit = ns.Plain(GetDodgeChanceFromAttribute()), ns.Plain(GetCritChanceFromStat(2, v))
    local power, ranged = ns.Plain(GetAttackPowerForStat(2, v)), ns.Plain(GetRangedAttackPowerForStat(2, v))
    if not (dodge and crit) then
        return nil
    end
    dodge, crit = dodge * 100, crit * 100
    local armor = v * ARMOR_PER_AGILITY
    if file == "ROGUE" or file == "HUNTER" then
        return say(text, crit, power, ranged, armor, dodge)
    elseif file == "DRUID" then
        return say(text, crit, v, armor, dodge)
    elseif file == "WARRIOR" then
        return say(text, crit, ranged, armor, dodge)
    end
    return say(text, crit, armor, dodge)
end

-- An attack power's: the damage a second it adds to its weapons, two decimals as the sheet's.
local function powerText(text, base, pos, neg)
    if not base or ns.Plain(GetOverrideAPBySpellPower()) ~= 0 then
        return nil
    end
    return say(text, Format.Decimal(max(0, base + (pos or 0) + (neg or 0)) / POWER_PER_DAMAGE, 2))
end

-- Each kind of attack's hit, crit and haste in the game's words, its line's alone (Ikar 2026-11-30: "if they are
-- separate, separate them"; CharacterHitFrame_OnEnter's, CharacterCritChanceFrame_OnEnter's): what raises it by how
-- much, said at 0 too, the line's description; the melee's and the spells' hit, what it takes never to miss; the crit,
-- what raises it and what it deals; the weapons' haste, what it speeds (Ikar 2026-11-19: "haste has no description").
Tried.KIND_TEXTS = {
    HITCHANCE = function(channel)
        local melee, ranged, spell, main, off = hitBy()
        local list = {}
        if not melee then
            return list
        end
        if channel == "r" then
            list[#list + 1] = say(G("CR_HIT_RANGED_TOOLTIP"), ranged)
            return list
        elseif channel == "s" then
            list[#list + 1] = say(G("CR_HIT_SPELL_TOOLTIP"), spell)
        else
            list[#list + 1] = say(G("CR_HIT_MELEE_TOOLTIP"), main)
            list[#list + 1] = off ~= main and ns.Call(IsDualWielding) and say(G("CR_HIT_OFFHAND_TOOLTIP"), off) or nil
        end
        list[#list + 1] = say(G("CR_" .. classFile() .. "_HIT_CAP_TOOLTIP") or G("CR_DEFAULT_HIT_CAP_TOOLTIP"), level())
        return list
    end,
    CRITCHANCE = function(channel)
        local melee, ranged, spell = critBy()
        local list = {}
        if not (melee and ranged and spell) then
            return list
        end
        local v, text = melee, "STAT_CRIT_MELEE"
        if channel == "r" then
            v, text = ranged, "STAT_CRIT_RANGED"
        elseif channel == "s" then
            v, text = spell, "STAT_CRIT_SPELL"
        end
        list[#list + 1] = say(G(text), v)
        list[#list + 1] = say(G("STAT_" .. classFile() .. "_CRIT_BONUS") or G("STAT_CRIT_BONUS"))
        return list
    end,
    HASTE = function(channel)
        local melee, ranged, spell = hasteBy()
        local list = {}
        if channel ~= "s" then
            list[#list + 1] = G("STAT_HASTE_MELEE_TOOLTIP")
        end
        local v = channel == "s" and spell or channel == "r" and ranged or melee
        local text = channel == "s" and "CR_HASTE_SPELL_TOOLTIP" or channel == "r" and "CR_HASTE_RANGED_TOOLTIP"
            or "CR_HASTE_MELEE_TOOLTIP"
        list[#list + 1] = type(v) == "number" and say(G(text), v) or nil
        return list
    end,
}
-- Each value's texts as the sheet's tooltip lists them, in its order; `true` after for those that only say what the
-- value is (no figure of an effect in them).
local TEXTS = {
    HEALTH = function()
        return { G("STAT_HEALTH_TOOLTIP") }, true
    end,
    POWER = function()
        local _, token = UnitPowerType("player")
        return { type(token) == "string" and G("STAT_" .. token .. "_TOOLTIP") or nil }, true
    end,
    ATTACK_AP = function()
        return { powerText(G(classFile() .. "_MELEE_ATTACK_POWER_TOOLTIP") or G("MELEE_ATTACK_POWER_TOOLTIP"),
            ns.Plain(UnitAttackPower("player"))) }
    end,
    RANGED_ATTACK_AP = function()
        return { powerText(G("RANGED_ATTACK_POWER_TOOLTIP"), ns.Plain(UnitRangedAttackPower("player"))) }
    end,
    -- the sheet's own text there: the ranged one's, whatever the weapon (its PaperDollFrame_ExpertiseOnEnter asks a
    -- `category` nothing sets)
    EXPERTISE = function()
        local main, off = ns.Plain(GetExpertise())
        if type(main) ~= "number" then
            return {}
        end
        local shown = percent(main) .. ((ns.Call(IsDualWielding) and type(off) == "number") and (" / " .. percent(off)) or "")
        return { say(G("CR_RANGED_EXPERTISE_TOOLTIP"), shown) }
    end,
    -- its first sentence, what it gives; its second, what there is to know (below 0, more damage), under
    -- RATIOS.ARMORPEN: a digit in it (« sous 0 ») would have put it with the first
    ARMORPEN = function()
        local text = say(G("ARMOR_PENETRATION_TOOLTIP"), ns.Plain(GetArmorPenetration()))
        return { text and (text:match("^(.-%.)%s") or text) }
    end,
    SPELLHEALING = function()
        return { say(G("STAT_SPELLHEALING_TOOLTIP"), ns.Plain(GetSpellBonusHealing())) }
    end,
    -- at 0 too; its « per point », a point's share of an average resistance in percent (the sheet's own puts the
    -- penetration's whole there as a fraction, 0.0 % at most values: PaperDollFrame_SetSpellPenetration)
    SPELLPENETRATION = function()
        local v, lvl = ns.Plain(GetSpellPenetration()), level()
        if not v or lvl <= 0 then
            return {}
        end
        local average = 75 / (lvl * 5)
        return { say(G("SPELL_PENETRATION_TOOLTIP"), v, average, average / 2) }
    end,
    REGEN = function()
        if hasMana() then
            -- (its « toutes les 5 secondes » not beside a second's figures: the option's, the card's tip saying it)
            local base = ns.Plain(GetManaRegen())
            return { base and not Stats.PerSecond() and say(G("MANA_REGEN_TOOLTIP"), number(floor(base * 5))) or nil },
                true
        end
        local _, token = UnitPowerType("player")
        return { (token == "ENERGY" or token == "FOCUS") and G("STAT_" .. token .. "_REGEN_TOOLTIP") or nil }, true
    end,
    -- what it has past the level's most, a share of a percent a point (PaperDollFrame_SetDefense)
    DEFENSE = function()
        local base, mod = ns.Plain(UnitDefenseSkill("player"))
        if not base then
            return {}
        end
        local share = max(max(0, base + (mod or 0)) - level() * 5, 0) * PERCENT_PER_DEFENSE
        return { say(G("DEFAULT_STATDEFENSE_TOOLTIP"), share, share) }
    end,
    DODGE = function()
        return { say(G("CR_DODGE_BASE_STAT_TOOLTIP"), ns.Plain(GetDodgeChance())) }
    end,
    PARRY = function()
        return { say(G("CR_PARRY_BASE_STAT_TOOLTIP"), ns.Plain(GetParryChance())) }
    end,
    BLOCK = function()
        return { say(G("STAT_BLOCK_VALUE_FLAT_TOOLTIP"), ns.Plain(GetBlockChance()), ns.Plain(GetShieldBlock())) }
    end,
    -- the block value's own part of the block's text, from the paragraph of its figure on (the chance's before it): the
    -- paragraph found with a figure no value has, the text then made with the real ones
    BLOCKVALUE = function()
        local text, value = G("STAT_BLOCK_VALUE_FLAT_TOOLTIP"), ns.Plain(GetShieldBlock())
        local chance = ns.Plain(GetBlockChance()) or 0
        local probe, real = say(text, chance, 987654), value and say(text, chance, value)
        if not (probe and real) then
            return {}
        end
        local function paragraphs(s)
            local list = {}
            for para in (s .. "\n\n"):gmatch("(.-)\n\n") do
                list[#list + 1] = para
            end
            return list
        end
        local at, out = nil, {}
        for i, para in ipairs(paragraphs(probe)) do
            at = at or (para:find("987654", 1, true) and i or nil)
        end
        for i, para in ipairs(paragraphs(real)) do
            if i >= (at or 1) then
                out[#out + 1] = para
            end
        end
        return { table.concat(out, "\n\n") }
    end,
    -- against one of the character's level, then against its target, then the most it can be (PaperDollFrame_SetArmor)
    ARMOR = function()
        local _, effective = ns.Plain(UnitArmor("player"))
        local list = {}
        if not effective or not C_PaperDollInfo then
            return list
        end
        local share = ns.Plain(ns.Call(C_PaperDollInfo.GetArmorEffectiveness, effective, UnitEffectiveLevel("player")))
        list[#list + 1] = share and say(G("STAT_ARMOR_TOOLTIP"), share * 100) or nil
        local target = ns.Plain(ns.Call(C_PaperDollInfo.GetArmorEffectivenessAgainstTarget, effective))
        list[#list + 1] = target and say(G("STAT_ARMOR_TARGET_TOOLTIP"), target * 100) or nil
        list[#list + 1] = say(G("ARMOR_MAX_EFFECTIVENESS_TOOLTIP"))
        return list
    end,
}
-- The original game's table of each race's and class's base attributes by level (Ikar 2026-11-23: "what each level
-- give ?", "crawl the internet, download all stat for each class, for each race, level by level", "go";
-- Data/BaseStats.lua; a pair it hasn't, a dwarf shaman, its class's row of the first race that has one, less that
-- race's offset, plus its own), which splits an attribute's base (baseRows). No line of what a level gave or what the
-- next will (Ikar 2026-11-23: "you still kept the Level 26 in the main state note (+1) etc, unecessary. Remove
-- thoses"), nor anything kept at a level-up for them.
do
    local rows = {}
    local function parse(text, shift)
        local levels = {}
        for part in text:gmatch("[^;]+") do
            local v = {}
            for n in part:gmatch("%-?%d+") do
                v[#v + 1] = tonumber(n) + (shift and shift[#v + 1] or 0)
            end
            levels[#levels + 1] = v
        end
        return levels
    end
    -- the character's table, by level, each its five attributes: its class's row plus its race's offset, by the race's
    -- ID (the two Skyborne share one token); nil for a race or class the table hasn't
    local function tableOf()
        local _, _, raceID = UnitRace("player")
        local _, file = UnitClass("player")
        local data = ns.BASE_STATS
        if not raceID or not file or not data then
            return nil
        end
        local key = raceID .. " " .. file
        if rows[key] == nil then
            local own, text = data.offsets[raceID], data.classes[file]
            rows[key] = own and text and parse(text, own) or false
        end
        return rows[key] or nil
    end
    -- An attribute's base at the character's level split by what makes it, from the table: the race's (20, a human's,
    -- and its offset), what the class adds at level 1, what levels 2 to this one have given, and their sum; `read`, a
    -- race offset read from Forever's sheets (the Skyborne's), not the original game's; nil without a table (Ikar
    -- 2026-11-23: "why now that you have the table can't you split to race, class and level ?").
    function Stats.BaseSplit(i)
        local t, level = tableOf(), ns.Plain(UnitLevel("player"))
        local _, _, raceID = UnitRace("player")
        local own = t and ns.BASE_STATS.offsets[raceID]
        if not (own and type(level) == "number" and t[level]) then
            return nil
        end
        local race = 20 + own[i]
        return { race = race, class = t[1][i] - race, levels = t[level][i] - t[1][i], total = t[level][i], level = level,
            read = ns.BASE_STATS.read[raceID] }
    end
end
for i, key in ipairs(ATTRIBUTE_KEYS) do
    TEXTS[key] = function()
        return { attributeText(i) }
    end
end
-- the defence's column's four: what each is, against an enemy of the character's level; the healing taken's two
for _, key in ipairs({ "ARMORCUT", "MISSED", "AVOIDANCE", "CRITTAKEN", "HEALDONE", "HEALTAKEN", "HEALTAKEN_FLAT" }) do
    TEXTS[key] = function()
        return { L["STAT_" .. key .. "_TIP"] }
    end
end
for _, s in ipairs(LIST) do
    s.texts = TEXTS[s.key]
    if s.channel then
        s.texts = function()
            return Tried.KIND_TEXTS[s.of or s.key](s.channel)
        end
    end
    -- a resistance's: what it resists, and the average against one of the character's level
    -- (PaperDollFrame_SetResistanceTooltips, ExpectedSpellResistance)
    if s.school then
        s.texts = function()
            local _, _, effective = ns.Plain(UnitResistance("player", s.school))
            local lvl = level()
            if not effective or lvl <= 0 then
                return {}
            end
            return { say(G("RESISTANCE_TOOLTIP_SUBTEXT"), G("RESISTANCE_TYPE" .. s.school, ""), lvl,
                floor(0.75 * effective / (lvl * 5) * 100)) }
        end
    end
    -- a school's spell power: the sheet's text with its figure, and a warlock's pet's share of it on the school the
    -- sheet takes it from (CharacterSpellBonusDamage_OnEnter, WARLOCK_PET_BONUS: the shadow's or the fire's, the
    -- higher, or the least's when neither is above it, on both; the review of 2026-11-21: the card had none), its grey
    -- making it a note
    if s.spellSchool then
        s.texts = function()
            local by = {}
            for _, school in ipairs(SCHOOLS) do
                by[school] = ns.Plain(GetSpellBonusDamage(school))
                if type(by[school]) ~= "number" then
                    return {}
                end
            end
            local list = { say(G("STAT_SPELLPOWER_TOOLTIP"), by[s.spellSchool]) }
            if classFile() == "WARLOCK" and (s.spellSchool == 3 or s.spellSchool == 6) then
                local low = lowestSpell(function(school) return by[school] end)
                local key, damage, from = "PET_BONUS_TOOLTIP_WARLOCK_SPELLDMG", low, s.spellSchool
                if not (by[6] == low and by[3] == low) then
                    from = by[6] > by[3] and 6 or 3
                    key = key .. (from == 6 and "_SHADOW" or "_FIRE")
                    damage = by[from]
                end
                local share = type(WARLOCK_PET_BONUS) == "table" and WARLOCK_PET_BONUS or {}
                local ap = floor(damage * (share.PET_BONUS_SPELLDMG_TO_AP or 0.17))
                local spells = floor(damage * (share.PET_BONUS_SPELLDMG_TO_SPELLDMG or 0.1))
                local text = from == s.spellSchool and (ap > 0 or spells > 0) and say(G(key), ap, spells)
                list[#list + 1] = text and text:gsub("^(|c%x%x%x%x%x%x%x%x)\n", "%1") or nil
            end
            return list
        end
    end
end

-- One of the sheet's texts cut in three: what the value gives (its paragraphs with a figure), what it is (the others),
-- and its notes, from the first paragraph holding the notes' grey on, kept whole (a grey run may span several). The
-- grey anywhere in it, not at its start alone: in English, German and Spanish a raid boss's figures open on its name
-- in red (« Raid Boss chance to: »), and went under what the value gives (the review of 2026-11-19).
local NOTE = "|[cC][fF][fF][bB][cC][bB][cC][bB][cC]"
local function cut(text, into)
    -- (Forever's French sheet ends some paragraphs on the next one's first letter, « d'un maximum de %d\n\n.Augmenté
    -- par… », the spell power's and the healing's: each such full stop put back at the end of the line before it, past
    -- the colour code opening the next; an ellipsis left as it is. Ikar 2026-11-23: "some lines start with a '.'")
    local rest = text:gsub("\n(\n?)(|c%x%x%x%x%x%x%x%x)%.([^%.])", ".\n%1%2%3"):gsub("\n(\n?)%.([^%.])", ".\n%1%2")
    while rest and rest ~= "" do
        local para, after = rest:match("^(.-)\n\n(.*)$")
        if (para or rest):find(NOTE) then
            into.notes[#into.notes + 1] = (rest:gsub("^%s+", ""))
            return
        end
        para = (para or rest):gsub("^%s+", "")
        if para ~= "" then
            -- a figure, the colours' and the grammar's codes aside (|cff20ff20, French's |2), line by line: a line
            -- without one inside a paragraph with some is something to know, and was lost with it where figures
            -- stand for the sentences (a caster's intellect and the weapon skill's rate; Ikar 2026-11-19: "go")
            local lines = { gives = {}, is = {} }
            for line in para:gmatch("[^\n]+") do
                local bare = line:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|%d", "")
                local kind = bare:find("%d") and "gives" or "is"
                lines[kind][#lines[kind] + 1] = line
            end
            for _, kind in ipairs({ "gives", "is" }) do
                if #lines[kind] > 0 then
                    into[kind][#into[kind] + 1] = table.concat(lines[kind], "\n")
                end
            end
        end
        rest = after
    end
end

-- (for the files after this one)
Shared.classFile, Shared.level, Shared.say, Shared.cut = classFile, level, say, cut
