-- KaLi HUD's attributes: what a value gives on its card's right, and what a point of an attribute gives. Its head takes
-- what it uses of the files before it, in the TOC's order (Base.lua's Shared).
local _, ns = ...
local Shared = ns.StatsShared
local Format, Infos, L, floor, max, min = Shared.Format, Shared.Infos, Shared.L, Shared.floor, Shared.max, Shared.min
local Stats, G, percent, number = Shared.Stats, Shared.G, Shared.percent, Shared.number
local ATTRIBUTE_KEYS, manaShown, hasMana, LIST = Shared.ATTRIBUTE_KEYS, Shared.manaShown, Shared.hasMana, Shared.LIST
local Tried, attribute, ARMOR_PER_AGILITY = Shared.Tried, Shared.attribute, Shared.ARMOR_PER_AGILITY
local PERCENT_PER_DEFENSE, POWER_PER_DAMAGE = Shared.PERCENT_PER_DEFENSE, Shared.POWER_PER_DAMAGE
local STRENGTH_PER_BLOCK, weaponSkill, ask = Shared.STRENGTH_PER_BLOCK, Shared.weaponSkill, Shared.ask
local classFile, level, say = Shared.classFile, Shared.level, Shared.say

-- ---------- The card (Ikar 2026-11-19: "Go with card 1") ----------
-- What the attributes' card shows on hover (StatCard.lua draws it), in place of a tooltip: under the name
-- and the value, where the value comes from, what there is to know of it, what it gives.
local CHANNEL_WORDS = { m = { "MELEE", "Melee" }, r = { "RANGED", "Ranged" }, s = { "SPELLS", "Spells" } }

-- What a value gives, as figures, where each is a figure of something the game has a name for: an attribute's share
-- of the values it feeds (the sheet's own sums, as PARTS'), an attack power's damage a second, the armour's share of
-- the blows. The others keep the sheet's sentences.
local function tile(list, figure, caption)
    if figure and caption then
        list[#list + 1] = { figure = figure, caption = caption }
    end
end
local function whole(v)
    return type(v) == "number" and floor(v + 0.5) ~= 0 and ("+" .. number(v)) or nil
end
local function chance(v)
    return type(v) == "number" and v >= 0.05 and ("+" .. percent(v)) or nil
end
local function perSecond(kind, base, pos, neg)
    local list = {}
    if base and ns.Plain(GetOverrideAPBySpellPower()) == 0 then
        local v = max(0, base + (pos or 0) + (neg or 0)) / POWER_PER_DAMAGE
        tile(list, v >= 0.05 and ("+" .. Format.Decimal(v, 1)) or nil,
            G("DAMAGE_PER_SECOND", "Damage per second") .. " (" .. G(kind[1], kind[2]) .. ")")
    end
    return list
end
local GIVES = {
    STRENGTH = function()
        local list, v = {}, attribute(1)
        if v then
            tile(list, whole(ns.Plain(GetAttackPowerForStat(1, v))), G("STAT_ATTACK_POWER", "Attack Power"))
            -- block value too for the classes the sheet has a text of their own for
            if G(classFile() .. "_STRENGTH_TOOLTIP") then
                tile(list, whole(floor(v / STRENGTH_PER_BLOCK)), G("ITEM_MOD_BLOCK_VALUE_SHORT", "Block Value"))
            end
        end
        return list
    end,
    AGILITY = function()
        local list, v = {}, attribute(2)
        if v then
            local crit, dodge = ns.Plain(GetCritChanceFromStat(2, v)), Tried.DodgeFromAgility()
            tile(list, chance(crit and crit * 100), G("STAT_CRITICAL_STRIKE", "Critical Strike"))
            tile(list, chance(dodge and dodge * 100), G("STAT_DODGE", "Dodge"))
            tile(list, whole(v * ARMOR_PER_AGILITY), G("STAT_ARMOR", "Armor"))
            tile(list, whole(ns.Plain(GetAttackPowerForStat(2, v))), G("STAT_ATTACK_POWER", "Attack Power"))
            tile(list, whole(ns.Plain(GetRangedAttackPowerForStat(2, v))), G("RANGED_ATTACK_POWER", "Ranged Attack Power"))
        end
        return list
    end,
    STAMINA = function()
        local list, v, per = {}, attribute(3), ns.Plain(UnitHPPerStamina("player"))
        if v and per then
            local first = STAMINA_BREAK or 20
            tile(list, whole(min(first, v) + max(0, v - first) * per), G("HEALTH", "Health"))
        end
        return list
    end,
    INTELLECT = function()
        local list, v = {}, attribute(4)
        if v then
            if hasMana() then
                local first = INTELLECT_BREAK or 20
                tile(list, whole(min(first, v) + max(0, v - first) * (MANA_PER_INTELLECT or 15)), G("MANA", "Mana"))
            end
            local crit = ns.Plain(GetSpellCritChanceFromStat(4, v))
            tile(list, chance(crit and crit * 100),
                G("STAT_CRITICAL_STRIKE", "Critical Strike") .. " (" .. G("SPELLS", "Spells") .. ")")
        end
        return list
    end,
    -- standing, as the sheet takes it: three quarters of the spirit's health; what the spirit tried would give of it an
    -- estimate, the game's question after it (Tried.HealthFromSpirit; alone for a class the original server hasn't),
    -- the mana's followed (Tried.ManaFromSpirit)
    SPIRIT = function()
        local list = {}
        -- both figures stand on the spirit, the mana's or not: a change of it that can't be said is their question
        -- (the review of 2026-11-26: a class without mana had its health said as it is under such a buff)
        if Tried.leaned then
            Tried.leaned[5] = true
        end
        local health = Tried.HealthFromSpirit()
        local caption = G("ITEM_MOD_HEALTH_REGEN_SHORT", "Health per 5 sec.")
        -- (cut to a whole as the sheet's « %d » writes them, the regenerations' cards the same)
        local figure, guess = whole(health and floor(health * 0.75 * 5 + 1e-6)), Tried.SpiritGuess(Tried.would)
        if guess == "unknown" or (guess and not figure) then
            figure = ask(L.STAT_WHY_SPIRIT)
        elseif guess then
            figure = figure .. " " .. ask(L.STAT_WHY_SPIRIT)
        end
        tile(list, figure, caption)
        if hasMana() then
            local manaOf = Tried.ManaFromSpirit()
            tile(list, whole(manaOf and floor(manaOf * 5 + 1e-6)), G("MANA_REGEN", "Mana Regen"))
        end
        return list
    end,
    -- (what is tried's change of the value with it while what would be is read: Tried.Change, the card kept open's
    -- effects, Tried.Effects; the same in all of these)
    ATTACK_AP = function()
        local base, pos, neg = ns.Plain(UnitAttackPower("player"))
        return perSecond(CHANNEL_WORDS.m, base and base + Tried.Change("ATTACK_AP"), pos, neg)
    end,
    RANGED_ATTACK_AP = function()
        -- (none to a wand's damage, magic, its own: Tried.Wand)
        if Tried.Wand(18) then
            return {}
        end
        local base, pos, neg = ns.Plain(UnitRangedAttackPower("player"))
        return perSecond(CHANNEL_WORDS.r, base and base + Tried.Change("RANGED_ATTACK_AP"), pos, neg)
    end,
    ARMOR = function()
        local list = {}
        local _, effective = ns.Plain(UnitArmor("player"))
        effective = effective and max(0, effective + Tried.Change("ARMOR"))
        if effective and C_PaperDollInfo then
            local taken = ns.Plain(ns.Call(C_PaperDollInfo.GetArmorEffectiveness, effective, UnitEffectiveLevel("player")))
            tile(list, taken and Format.PercentOf(taken * 100, 2), L.STAT_GIVES_PHYSICAL)
            local target = ns.Plain(ns.Call(C_PaperDollInfo.GetArmorEffectivenessAgainstTarget, effective))
            tile(list, target and Format.PercentOf(target * 100, 2), L.STAT_GIVES_TARGET)
        end
        return list
    end,
}
-- what a block takes off a blow: on the block's card, and the block value's own
GIVES.BLOCKVALUE = function()
    local list, v = {}, ns.Plain(GetShieldBlock())
    v = type(v) == "number" and v + Tried.Change("BLOCKVALUE") or v
    -- (unsigned, its caption « less » already: « -2 de dégâts en moins » had said it twice, Ikar's screenshot of
    -- 2026-11-27; as the armour's « 19,90 % de dégâts physiques subis en moins »)
    tile(list, type(v) == "number" and v > 0 and number(v) or nil, L.STAT_GIVES_BLOCKED)
    return list
end
GIVES.BLOCK = function()
    local list, v = {}, ns.Plain(GetShieldBlock())
    v = type(v) == "number" and v + Tried.Change("BLOCKVALUE") or v
    tile(list, type(v) == "number" and v > 0 and number(v) or nil, G("ITEM_MOD_BLOCK_VALUE_SHORT", "Block Value"))
    return list
end
-- what it has past the level's most, or lacks of it, against an enemy of the character's level (its weapon skill
-- five a level): as much more, or less, to dodge, parry and block, as much less, or more, to be hit, 0.04 % a point
-- either way: this build's own sums (PaperDollFrameStats.lua's GetEnemyChanceToMiss and GetEnemyCritChance, which its
-- sheet doesn't call) and the original server's, which adds it to the dodge, parry and block it shows (their
-- cards name it, defensePart). Always as figures: the sheet's sum stops at 0
-- below the most, and its sentence then said « 0.00% » (Ikar's screenshot of 2026-11-20, at 113 / 115: 0.08 % less,
-- 0.08 % more to be hit)
GIVES.DEFENSE = function()
    local list = {}
    local have = Tried.Defense()
    if have then
        local share = (have - level() * 5) * PERCENT_PER_DEFENSE
        local function signedPercent(v)
            return (v > 0.004 and "+" or v < -0.004 and "-" or "") .. Format.PercentOf(math.abs(v), 2)
        end
        tile(list, signedPercent(share),
            G("STAT_DODGE", "Dodge") .. ", " .. G("STAT_PARRY", "Parry") .. ", " .. G("STAT_BLOCK", "Block"))
        tile(list, signedPercent(-share), L.STAT_GIVES_HIT)
    end
    return list
end
-- ---------- What a point gives (Ikar 2026-11-19: "would be nice to augmenter par to show the ratio") ----------
-- Under the sheet's « Augmenté par » words, what a point of each attribute it names gives of the value, at the value
-- now, as the game's own calls work it out: the same call a hundred points further (the first points of stamina and
-- intellect give less; a chance's share of agility changes with the level); defence's past the level's most. A share
-- below 1 a point said as the points that take 1. A weapon's speed and its damage a second with it (the sheet's
-- damage tooltip, CharacterDamageFrame_OnEnter): every value has something to know (Ikar: "some characteristic don't
-- have info part").
local RATIOS = {}
do
    local STEP = 100
    local function white(text)
        return Infos.Color(text, "ffffffff")
    end
    local function short(v)
        if v >= 100 or math.abs(v - floor(v + 0.5)) < 0.05 then
            return number(v)
        end
        return Format.Decimal(v, v < 1 and 2 or 1)
    end
    -- One line: `name`'s point gives `per` of `what` (a percent's points with opts.percent), its points for 1 below
    -- 1 a point unless opts.point; after its first opts.after points, or either side of opts.around.
    local function ratio(lines, name, per, what, opts)
        opts = opts or {}
        if type(per) ~= "number" or per <= 0.0001 then
            return
        end
        local line
        if per < 1 and not opts.point then
            line = string.format(L.STAT_RATIO_POINTS, name,
                white(opts.percent and Format.Percent(0.01) or "1") .. " " .. what, white(short(1 / per)))
        else
            line = string.format(L.STAT_RATIO_POINT, name,
                white(opts.percent and Format.PercentOf(per, per < 1 and 2 or 1) or short(per)) .. " " .. what)
        end
        if opts.after then
            line = string.format(L.STAT_RATIO_AFTER, line, opts.after)
        elseif opts.around then
            line = string.format(L.STAT_RATIO_AROUND, line, number(opts.around))
        end
        lines[#lines + 1] = line
    end
    local function slope(read, v)
        if type(v) ~= "number" then
            return nil
        end
        local a, b = read(v), read(v + STEP)
        if type(a) == "number" and type(b) == "number" then
            return (b - a) / STEP
        end
    end
    local function statName(i)
        return G("SPELL_STAT" .. i .. "_NAME", ATTRIBUTE_KEYS[i])
    end
    local function power(i, lines, ranged)
        local function read(x)
            if ranged then
                return ns.Plain(GetRangedAttackPowerForStat(i, x))
            end
            return ns.Plain(GetAttackPowerForStat(i, x))
        end
        ratio(lines, statName(i), slope(read, attribute(i)),
            ranged and G("RANGED_ATTACK_POWER", "Ranged Attack Power") or G("STAT_ATTACK_POWER", "Attack Power"))
    end
    local function crit(i, lines)
        local function read(x)
            if i == 4 then
                return ns.Plain(GetSpellCritChanceFromStat(i, x))
            end
            return ns.Plain(GetCritChanceFromStat(i, x))
        end
        local per = slope(read, attribute(i))
        ratio(lines, statName(i), per and per * 100, G("STAT_CRITICAL_STRIKE", "Critical Strike")
            .. (i == 4 and (" (" .. G("SPELLS", "Spells") .. ")") or ""), { percent = true })
    end
    local function dodge(lines)
        local v, share = attribute(2), ns.Plain(GetDodgeChanceFromAttribute())
        if v and v > 0 and type(share) == "number" then
            ratio(lines, statName(2), share * 100 / v, G("STAT_DODGE", "Dodge"), { percent = true })
        end
    end
    local function armor(lines)
        ratio(lines, statName(2), ARMOR_PER_AGILITY, G("STAT_ARMOR", "Armor"))
    end
    local function health(lines)
        ratio(lines, statName(3), ns.Plain(UnitHPPerStamina("player")), G("HEALTH", "Health"),
            { after = STAMINA_BREAK or 20 })
    end
    local function mana(lines)
        if hasMana() then
            ratio(lines, statName(4), MANA_PER_INTELLECT or 15, G("MANA", "Mana"), { after = INTELLECT_BREAK or 20 })
        end
    end
    -- the classes the sheet has a strength text of their own for, as GIVES
    local function blockValue(lines)
        if G(classFile() .. "_STRENGTH_TOOLTIP") then
            ratio(lines, statName(1), 1 / STRENGTH_PER_BLOCK, G("ITEM_MOD_BLOCK_VALUE_SHORT", "Block Value"))
        end
    end
    local function defense(lines, what)
        ratio(lines, G("DEFENSE", "Defense"), PERCENT_PER_DEFENSE, what,
            { percent = true, point = true, around = level() * 5 })
    end
    -- (the hand `slot`'s with what is tried on the card kept open, Tried.what: its speed and its damage a second as
    -- they would be, the figure as it is greyed, the arrow, the blue; Tried.Hand; Ikar 2026-11-26: "Everything should
    -- follow, every, single, line". On that card alone, Tried.cardKept: a line's hover, drawn while an item's window
    -- stays open, said them too, its head and its sources the value as it is; the review of 2026-11-28)
    local function weapon(lines, speed, low, high, slot)
        if type(speed) ~= "number" or speed <= 0 then
            return
        end
        local wouldLow, wouldHigh, wouldSpeed, doubt
        if slot and Tried.cardKept and Tried.what and not ns.InCombat() then
            local was, full = Tried.would, Tried.Full()
            Tried.would = full
            local ok, stands, a, b, c = pcall(Tried.Leaning, Tried.Hand, slot)
            Tried.would = was
            if not ok then
                error(stands, 0)
            end
            -- (a change it stands on that can't be said: its question, as the line's, Tried.Would)
            doubt = Tried.DoubtOf(full, stands)
            if type(a) == "number" and not doubt then
                wouldLow, wouldHigh, wouldSpeed = a, b, c
            end
        end
        local function said(now, tried)
            if doubt then
                return Infos.Color(now, Stats.WAS_HEX) .. " " .. Stats.ARROW .. " " .. ask(doubt)
            end
            return tried and tried ~= now and Stats.Became(now, tried) or white(now)
        end
        local label = G("STAT_FORMAT", "%s:")
        lines[#lines + 1] = string.format(label, G("ATTACK_SPEED_SECONDS", "Attack Speed (seconds)")) .. " "
            .. said(Format.Decimal(speed, 2), wouldSpeed and Format.Decimal(wouldSpeed, 2))
        if type(low) == "number" and type(high) == "number" then
            lines[#lines + 1] = string.format(label, G("DAMAGE_PER_SECOND", "Damage per second")) .. " "
                .. said(Format.Decimal((low + high) / 2 / speed, 1),
                    wouldLow and Format.Decimal((wouldLow + wouldHigh) / 2 / wouldSpeed, 1))
        end
    end
    RATIOS.STRENGTH = function(lines)
        power(1, lines)
        blockValue(lines)
    end
    RATIOS.AGILITY = function(lines)
        crit(2, lines)
        power(2, lines)
        power(2, lines, true)
        armor(lines)
        dodge(lines)
    end
    RATIOS.STAMINA, RATIOS.HEALTH, RATIOS.ARMOR = health, health, armor
    RATIOS.INTELLECT = function(lines)
        mana(lines)
        crit(4, lines)
    end
    RATIOS.POWER = function(lines)
        if manaShown() then
            mana(lines)
        end
    end
    RATIOS.ATTACK_AP = function(lines)
        power(1, lines)
        power(2, lines)
    end
    RATIOS.RANGED_ATTACK_AP = function(lines)
        power(1, lines, true)
        power(2, lines, true)
    end
    RATIOS.MELEE_CRIT = function(lines)
        crit(2, lines)
    end
    RATIOS.RANGED_CRIT = RATIOS.MELEE_CRIT
    RATIOS.SPELL_CRIT = function(lines)
        crit(4, lines)
    end
    RATIOS.DODGE = function(lines)
        dodge(lines)
        defense(lines, G("STAT_DODGE", "Dodge"))
    end
    RATIOS.PARRY = function(lines)
        defense(lines, G("STAT_PARRY", "Parry"))
    end
    RATIOS.BLOCK = function(lines)
        defense(lines, G("STAT_BLOCK", "Block"))
        blockValue(lines)
    end
    RATIOS.BLOCKVALUE = blockValue
    -- seated or lying down, the spirit's health a third more: the game's own sheet counts three quarters of it standing
    -- (Camelot's PaperDollFrameStats.lua, spiritStandingPenalty 0.75), as the original game's texts say (Allakhazam's
    -- and the Warcraft Wiki's « increased by 33% while sitting »); the original server's half more alone differs (Ikar
    -- 2026-11-27, of its question mark: "can't we settle down the sitted ... ? Do some research")
    RATIOS.HEALTH_REGEN = function(lines)
        lines[#lines + 1] = L.STAT_SEATED
    end
    -- the weapon's skill after them, as the sheet's damage tooltip adds it (PaperDollFrame_AddWeaponSkillLine): its
    -- rank, its bonus in brackets, the most it can be trained to (the review of 2026-11-21: the card had none)
    local function skill(lines, slot)
        local _, _, name, info = weaponSkill(slot)
        local rank, mod, most = type(info) == "table" and ns.Plain(info.rank), nil, nil
        if type(rank) ~= "number" then
            return
        end
        mod, most = ns.Plain(info.modifier) or 0, ns.Plain(info.maxRank)
        lines[#lines + 1] = string.format(G("WEAPON_SKILL_PAPERDOLLFRAME_FORMAT", "%s:"), name) .. " "
            .. white(number(rank) .. (mod ~= 0 and (" (" .. number(mod) .. ")") or "")
                .. (type(most) == "number" and ("/" .. number(most)) or ""))
    end
    RATIOS.MAINHAND_DAMAGE = function(lines)
        local low, high = ns.Plain(UnitDamage("player"))
        weapon(lines, (ns.Plain(UnitAttackSpeed("player"))), low, high, 16)
        skill(lines, 16)
        Tried.SkillLines(lines, 16)
    end
    RATIOS.OFFHAND_DAMAGE = function(lines)
        local _, _, low, high = ns.Plain(UnitDamage("player"))
        local _, speed = ns.Plain(UnitAttackSpeed("player"))
        weapon(lines, speed, low, high, 17)
        if type(speed) == "number" and speed > 0 then
            skill(lines, 17)
            Tried.SkillLines(lines, 17)
        end
    end
    RATIOS.RANGED_DAMAGE = function(lines)
        local speed, low, high = ns.Plain(UnitRangedDamage("player"))
        weapon(lines, speed, low, high, 18)
        skill(lines, 18)
        Tried.SkillLines(lines, 18)
    end
    -- a wand's: the same, and what its damage is, magic, of its school (Ikar 2026-11-28, "Let's go B")
    RATIOS.WAND_DAMAGE = function(lines)
        local speed, low, high = ns.Plain(UnitRangedDamage("player"))
        weapon(lines, speed, low, high, 18)
        skill(lines, 18)
        local _, school = Tried.WandSchool(18)
        lines[#lines + 1] = school and string.format(L.STAT_WAND_MAGIC, school) or L.STAT_WAND_MAGIC_ANY
        Tried.SkillLines(lines, 18)
    end
    -- a resistance's: its points for 1 % of average resistance, against one of the character's level
    -- the « / 115 » after the defence: the skill's most at the level, 5 a level, as the sheet's maxDefense; the
    -- skill rises as the character is attacked, up to it, its bonuses on top; what the skill lacks of it (Ikar
    -- 2026-11-19: "defense I have 113 / 115, where the 115 come from ?")
    RATIOS.DEFENSE = function(lines)
        local base = ns.Plain(UnitDefenseSkill("player"))
        local lvl = level()
        if type(base) ~= "number" or lvl <= 0 then
            return
        end
        lines[#lines + 1] = string.format(L.STAT_DEFENSE_MAX, white(number(lvl * 5)), lvl)
        if base < lvl * 5 then
            lines[#lines + 1] = string.format(L.STAT_DEFENSE_SKILL, white(number(base)), white(number(lvl * 5 - base)))
        end
    end
    RATIOS.ARMORPEN = function(lines)
        local text = say(G("ARMOR_PENETRATION_TOOLTIP"), ns.Plain(GetArmorPenetration()))
        lines[#lines + 1] = text and text:match("^.-%.%s+(.+)$") or nil
    end
    RATIOS.RESISTANCE = function(lines, s)
        local lvl = level()
        if lvl > 0 then
            ratio(lines, s.name(), 75 / (lvl * 5), string.format(L.STAT_GIVES_RESIST, lvl), { percent = true })
        end
    end
end

for _, s in ipairs(LIST) do
    s.ratios = RATIOS[s.school and "RESISTANCE" or s.key]
    s.gives = GIVES[s.key]
    -- a resistance: what it resists on average, against one of the character's level (what is tried's change with
    -- it while what would be is read), the figure its card's first level says, to the same tenth (Rolls.Resisted:
    -- « 16 % » had stood over the row's « 16,3 % »)
    if s.school then
        s.gives = function()
            local list = {}
            local _, _, effective = ns.Plain(UnitResistance("player", s.school))
            effective = effective and effective + Tried.Change(s.key)
            local lvl = level()
            if effective and effective > 0 and lvl > 0 then
                tile(list, Shared.percentText(Tried.Tenth(ns.Rolls.Resisted(lvl, effective, { level = lvl }))),
                    string.format(L.STAT_GIVES_RESIST, lvl))
            end
            return list
        end
    end
end

-- (for the files after this one)
Shared.CHANNEL_WORDS, Shared.RATIOS = CHANNEL_WORDS, RATIOS
