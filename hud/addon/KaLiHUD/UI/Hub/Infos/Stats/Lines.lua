-- KaLi HUD's attributes: the folder's lines and their order. Its head takes what it uses of the files before it, in the
-- TOC's order (Base.lua's Shared).
local _, ns = ...
local Shared = ns.StatsShared
local Format, Infos, L, floor, max, min = Shared.Format, Shared.Infos, Shared.L, Shared.floor, Shared.max, Shared.min
local Stats, PREFIX, G, percent, number = Shared.Stats, Shared.PREFIX, Shared.G, Shared.percent, Shared.number
local buffed, raised, changes, changedBy = Shared.buffed, Shared.raised, Shared.changes, Shared.changedBy
local attackPower, attackNumbers, ATTRIBUTE_KEYS = Shared.attackPower, Shared.attackNumbers, Shared.ATTRIBUTE_KEYS
local schools, hasMana, hitBy, critBy = Shared.schools, Shared.hasMana, Shared.hitBy, Shared.critBy
local hasteBy, SOURCES, movement, damage = Shared.hasteBy, Shared.SOURCES, Shared.movement, Shared.damage

-- Each: key, its name, its value as text (nil: hidden from addons now, or none), and lines for its tooltip.
local LIST = {
    { key = "HEALTH", name = function() return G("HEALTH", "Health") end, value = function()
        local v = ns.Plain(UnitHealthMax("player"))
        return v and number(v)
    end },
    { key = "POWER", name = function()
        local _, token = UnitPowerType("player")
        return type(token) == "string" and _G[token] or G("MANA", "Mana")
    end, value = function()
        local v = ns.Plain(UnitPowerMax("player"))
        return v and number(v)
    end },
    { key = "STRENGTH", stat = 1 }, { key = "AGILITY", stat = 2 }, { key = "STAMINA", stat = 3 },
    { key = "INTELLECT", stat = 4 }, { key = "SPIRIT", stat = 5 },
    { key = "MAINHAND_DAMAGE", name = function() return G("INVTYPE_WEAPONMAINHAND", "Main Hand") end, value = function()
        local low, high, _, _, pos, neg, pct = ns.Plain(UnitDamage("player"))
        return damage(low, high, pos, neg, pct)
    end },
    { key = "OFFHAND_DAMAGE", name = function() return G("INVTYPE_WEAPONOFFHAND", "Off Hand") end, value = function()
        local main, _, low, high, pos, neg, pct = ns.Plain(UnitDamage("player"))
        if main == nil then
            return nil
        end
        local text, parts = damage(low, high, pos, neg, pct)
        return text or ns.G("NONE", "None"), parts
    end },
    { key = "RANGED_DAMAGE", name = function() return G("INVTYPE_RANGED", "Ranged") end, value = function()
        -- as the sheet: its multiplier only (its GetRangedDamage leaves the bonuses out); a wand's, what raises it
        local speed, low, high, _, _, pct = Shared.Tried.Shots()
        if speed == nil then
            return nil
        elseif speed <= 0 then
            return ns.G("NONE", "None")
        end
        local text, parts = damage(low, high, 0, 0, pct)
        return text or ns.G("NONE", "None"), parts
    end },
    { key = "ATTACK_AP", name = function() return G("STAT_ATTACK_POWER", "Attack Power") end, value = function()
        return attackPower(ns.Plain(UnitAttackPower("player")))
    end, numbers = function()
        return attackNumbers(ns.Plain(UnitAttackPower("player")))
    end },
    { key = "RANGED_ATTACK_AP", name = function() return G("RANGED_ATTACK_POWER", "Ranged Attack Power") end, value = function()
        return attackPower(ns.Plain(UnitRangedAttackPower("player")))
    end, numbers = function()
        return attackNumbers(ns.Plain(UnitRangedAttackPower("player")))
    end },
    -- each kind of attack's own under its section, where the sheet shows the best of three
    -- (PaperDollFrame_SetHitChance, _SetCritChance, _SetHaste; Ikar 2026-11-30, of the crit: "if they are separate,
    -- separate them"): the melee's (its hit the better hand's), the ranged weapon's (its haste with its ammunition's),
    -- the spells'. `channel` the kind whose sources a line reads, `of` the value whose sources, texts and thresholds
    -- it shares; the melee's cards say « Mêlée », the others' names their kind. The old keys, HITCHANCE, CRITCHANCE
    -- and HASTE, the sheet's best of the three, the bar's copies of them kept (Update.lua's Tried.ALIASES).
    { key = "MELEE_HIT", of = "HITCHANCE", channel = "m", name = function() return G("STAT_HIT_CHANCE", "Hit") end, value = function()
        local v = hitBy()
        return v and percent(v)
    end, title = function() return G("STAT_HIT_CHANCE", "Hit") .. " · " .. G("MELEE", "Melee") end },
    { key = "MELEE_CRIT", of = "CRITCHANCE", channel = "m", name = function() return G("STAT_CRITICAL_STRIKE", "Critical Strike") end,
        value = function()
            local v = critBy()
            return v and percent(v)
        end,
        title = function() return G("STAT_CRITICAL_STRIKE", "Critical Strike") .. " · " .. G("MELEE", "Melee") end },
    { key = "MELEE_HASTE", of = "HASTE", channel = "m", name = function() return G("STAT_HASTE", "Haste") end, value = function()
        local v = hasteBy()
        return v and percent(v)
    end, title = function() return G("STAT_HASTE", "Haste") .. " · " .. G("MELEE", "Melee") end },
    { key = "RANGED_HIT", of = "HITCHANCE", channel = "r", name = function() return L.STAT_RANGED_HIT end,
        value = function()
            local _, v = hitBy()
            return v and percent(v)
        end, available = function() return Stats.HasRanged() end },
    { key = "RANGED_CRIT", of = "CRITCHANCE", channel = "r", name = function() return L.STAT_RANGED_CRIT end,
        value = function()
            local _, v = critBy()
            return v and percent(v)
        end, available = function() return Stats.HasRanged() end },
    { key = "RANGED_HASTE", of = "HASTE", channel = "r", name = function() return L.STAT_RANGED_HASTE end,
        value = function()
            local _, v = hasteBy()
            return v and percent(v)
        end, available = function() return Stats.HasRanged() end },
    { key = "SPELL_HIT", of = "HITCHANCE", channel = "s", name = function() return L.ROLL_SPELL_HIT end,
        value = function()
            local _, _, v = hitBy()
            return v and percent(v)
        end, available = function() return Stats.Casts() end },
    { key = "SPELL_CRIT", of = "CRITCHANCE", channel = "s", name = function() return L.ROLL_SPELL_CRIT end,
        value = function()
            local _, _, v = critBy()
            return v and percent(v)
        end, available = function() return Stats.Casts() end },
    { key = "SPELL_HASTE", of = "HASTE", channel = "s", name = function() return L.STAT_SPELL_HASTE end,
        value = function()
            local _, _, v = hasteBy()
            return v and percent(v)
        end, available = function() return Stats.Casts() end },
    -- the main hand's, the off hand's after it when there's one (PaperDollFrame_SetExpertise)
    { key = "EXPERTISE", name = function() return G("STAT_EXPERTISE", "Expertise") end, value = function()
        local main, off = ns.Plain(GetExpertise())
        if type(main) ~= "number" then
            return nil
        end
        local _, offSpeed = ns.Plain(UnitAttackSpeed("player"))
        return percent(main) .. ((offSpeed and type(off) == "number") and (" / " .. percent(off)) or "")
    end },
    -- the main hand's white hits' glancing blows against an enemy of the character's level, how often and what each
    -- takes off, as the block's chance and value (Ikar 2026-11-30: "give glancing blow same format independant as
    -- blocked, chance and reduction"): the game's own calls at its weapon's skill (AttackTables.lua's
    -- Tried.GlancingLine: Tried, made after this file, read when the line is); its card level by level (CAPS.GLANCING)
    { key = "GLANCING", name = function() return L.STAT_TIER_GLANCING end,
        value = function() return Shared.Tried.GlancingLine() end, tip = function() return L.STAT_GLANCING_TIP end },
    { key = "ARMORPEN", name = function() return G("STAT_ARMOR_PENETRATION", "Armor Penetration") end, value = function()
        local v = ns.Plain(GetArmorPenetration())
        return v and string.format("%d", v)
    end },
    { key = "SPELLHEALING", name = function() return G("STAT_SPELLHEALING", "Bonus Healing") end, value = function()
        local v = ns.Plain(GetSpellBonusHealing())
        return v and number(v)
    end },
    { key = "SPELLPENETRATION", name = function() return G("STAT_SPELL_PENETRATION", "Spell Penetration") end, value = function()
        local v = ns.Plain(GetSpellPenetration())
        return v and number(v)
    end },
    -- regeneration: mana in five seconds, as the sheet's, while casting then not, with what the game's figures don't
    -- count (Ikar 2026-11-23: "A, a table, and everything per 5s"; a second's with the option, "Add an option to show
    -- mana as per second in the settigns menu": Stats.RegenLine); energy, rage or focus a second, the sheet's names for
    -- energy and focus
    { key = "REGEN", name = function()
        if (ns.Plain(UnitPowerMax("player", Enum.PowerType.Mana)) or 0) > 0 then
            return G("MANA_REGEN", "Mana Regen")
        end
        local _, token = UnitPowerType("player")
        if token == "ENERGY" then
            return G("STAT_ENERGY_REGEN", "Energy Regen")
        elseif token == "FOCUS" then
            return G("STAT_FOCUS_REGEN", "Focus Regen")
        end
        return L.POWER_REGEN
    end, value = function()
        if (ns.Plain(UnitPowerMax("player", Enum.PowerType.Mana)) or 0) > 0 then
            return Stats.RegenLine("REGEN")
        end
        local regen = ns.Plain(GetPowerRegen())
        return regen and Format.Decimal(regen, 1)
    end, tip = function()
        if not hasMana() then
            return L.POWER_REGEN_TIP
        end
        return Stats.PerSecond() and L.REGEN_TIP_SECOND or L.REGEN_TIP
    end },
    -- the health regained in five seconds in a fight, and standing out of one in brackets, as the mana's
    -- (GetHealthRegen, a second's: the sheet's spirit tooltip has it « x 5 »), what the game's figures don't count with
    -- it (Stats.RegenLine)
    { key = "HEALTH_REGEN", name = function() return G("ITEM_MOD_HEALTH_REGENERATION_SHORT", "Health Regeneration") end,
        value = function()
            return Stats.RegenLine("HEALTH_REGEN")
        end, tip = function() return L.HEALTH_REGEN_TIP end },
    -- the sheet's: its value out of the level's most, five a level (PaperDollFrame_SetDefense)
    { key = "DEFENSE", name = function() return G("DEFENSE", "Defense") end, value = function()
        local base, mod = ns.Plain(UnitDefenseSkill("player"))
        if base == nil then
            return nil
        end
        mod = mod or 0
        return buffed(max(0, base + mod), mod, mod) .. " / " .. number((UnitLevel("player") or 0) * 5),
            changes(base, max(mod, 0), min(mod, 0))
    end, numbers = function()
        local base, mod = ns.Plain(UnitDefenseSkill("player"))
        if base == nil then
            return nil
        end
        mod = mod or 0
        return base, max(0, base + mod), max(mod, 0), min(mod, 0)
    end },
    { key = "DODGE", name = function() return G("STAT_DODGE", "Dodge") end, value = function()
        local v = ns.Plain(GetDodgeChance())
        return v and percent(v)
    end },
    -- to a tenth, as the dodge's and the parry's beside it, the sheet's tooltip's « %.1F » (whole till Ikar's
    -- screenshot of 2026-11-27: « Blocage 5 % » had stood under « Esquive 6,4 % »); then what a block takes off a blow,
    -- the block value, its line's no more (Ikar 2026-11-30: "merge the chance to block and block value, show it only
    -- when you have a shield, and show it as 2 numbers, 5% and a value"): « 5 % · 45 »
    { key = "BLOCK", name = function() return G("STAT_BLOCK", "Block") end, value = function()
        local v, worth = ns.Plain(GetBlockChance()), ns.Plain(GetShieldBlock())
        return v and (percent(v) .. " · " .. (type(worth) == "number" and number(worth) or "?"))
    end },
    -- what a block takes off a blow, the sheet's block tooltip's (GetShieldBlock), a value of its own (Ikar 2026-11-23:
    -- "the block value")
    { key = "BLOCKVALUE", name = function() return G("ITEM_MOD_BLOCK_VALUE_SHORT", "Block Value") end, value = function()
        local v = ns.Plain(GetShieldBlock())
        return v and number(v)
    end },
    { key = "PARRY", name = function() return G("STAT_PARRY", "Parry") end, value = function()
        local v = ns.Plain(GetParryChance())
        return v and percent(v)
    end },
    -- green when raised, never red, as the sheet's (PaperDollFrame_SetArmor). Its sources from its whole (`total`),
    -- not from the game's split: Forever's « bonus » is the items' and the agility's armour, its base the buffs' (the
    -- probe: 10 and 798; Ikar's screenshot of 2026-11-19: 202 and 821, the items named twice, « Base -619 » and
    -- « Autres +619 »)
    { key = "ARMOR", name = function() return G("STAT_ARMOR", "Armor") end, value = function()
        local _, effective, _, bonus = ns.Plain(UnitArmor("player"))
        if effective == nil then
            return nil
        end
        return raised(effective, bonus), changedBy(effective, bonus)
    end },
    -- against an enemy of the character's level: what the armour takes off its blows (the sheet's armour tooltip's,
    -- C_PaperDollInfo.GetArmorEffectiveness), its chance to miss, all it doesn't land (missed, dodged, parried,
    -- blocked) and its chance of a critical strike (Stats.Taken)
    { key = "ARMORCUT", name = function() return L.STAT_ARMORCUT end, value = function()
        local v = Stats.ArmorCut()
        return v and percent(v)
    end, total = function() return (Stats.ArmorCut()) end },
    { key = "MISSED", name = function() return L.STAT_MISSED end, value = function()
        local t = Stats.Taken()
        return t and percent(t.miss)
    end, total = function()
        local t = Stats.Taken()
        return t and t.miss
    end },
    { key = "AVOIDANCE", name = function() return L.STAT_AVOIDANCE end, value = function()
        local t = Stats.Taken()
        return t and percent(t.evaded)
    end, total = function()
        local t = Stats.Taken()
        return t and t.evaded
    end },
    -- (the crit's 5 % the game's, hardly any seen in Forever: what was seen, its asterisk, as on the blows taken's bars,
    -- Ikar 2026-11-30: "fix the 6", then, of the research, "update everything"; no gear changes it: `seen`)
    { key = "CRITTAKEN", seen = true, name = function() return L.STAT_CRITTAKEN end, value = function()
        local t = Stats.Taken()
        -- (Tried, made after this file, read when the line is)
        return t and (percent(t.critChance) .. " " .. Shared.Tried.AskRoll("ENEMY_CRIT"))
    end, total = function()
        local t = Stats.Taken()
        return t and t.critChance
    end },
    -- the healing done and taken by a share of each heal (« A % + B » lines, their reading made in Shares.lua), and
    -- taken by points on each, its sources' sum, hidden in a fight: raised green, lowered red
    { key = "HEALDONE", name = function() return L.STAT_HEALDONE end },
    { key = "HEALTAKEN", name = function() return L.STAT_HEALTAKEN end },
    { key = "HEALTAKEN_FLAT", name = function() return L.STAT_HEALTAKEN_FLAT end, value = function()
        if ns.InCombat() then
            return nil
        end
        -- (Tried.Tally, made after this file, read when the line is)
        local v = select(2, Shared.Tried.Tally(Shared.STAT_BY_KEY.HEALTAKEN_FLAT))
        return v > 0 and Infos.Color("+" .. number(v), Infos.GOOD) or v < 0 and Infos.Color(number(v), Infos.BAD)
            or number(v)
    end },
}
for _, s in ipairs(LIST) do
    s.sources = SOURCES[s.of or s.key]
end

-- The sheet's movement speed, after the power (its general kind: HEALTH, POWER, MOVESPEED); its tooltip running and
-- swimming as the sheet's (flying it shows not on Forever: PaperDollFrame_ShowFlightSpeed).
local MOVE = { key = "MOVESPEED", name = function() return G("STAT_MOVEMENT_SPEED", "Movement Speed") end,
    sources = SOURCES.MOVESPEED,
    value = function()
        local speed = movement()
        return speed and Format.Percent(speed)
    end,
    -- (100 %, the base speed on foot, its total's nothing: « Aucune » on its card where nothing raises it)
    neutral = 100,
    more = function(tooltip)
        local _, run, _, swim = movement()
        if run then
            Infos.Text(tooltip, string.format(G("STAT_MOVEMENT_GROUND_TOOLTIP", "Run Speed: %d%%"), floor(run * 100 + 0.5)))
            Infos.Text(tooltip, string.format(G("STAT_MOVEMENT_SWIM_TOOLTIP", "Swim Speed: %d%%"), floor(swim * 100 + 0.5)))
        end
    end }
table.insert(LIST, 3, MOVE)

-- The sheet's resistances, last (CharacterFrame's RESISTANCE_STAT_ENTRIES: its kind « Résistances », in its order),
-- green when raised; each with its school's icon as its spell power has it, the one set with holy in it (Ikar
-- 2026-11-23: "why spell damage and resistance have different icons ?": the sheet's own atlases had been theirs).
for _, r in ipairs({
    { "ARCANE", "Arcane", 7, 6 }, { "FIRE", "Fire", 3, 2 }, { "FROST", "Frost", 5, 4 }, { "NATURE", "Nature", 4, 3 },
    { "SHADOW", "Shadow", 6, 5 },
}) do
    local class = Enum.Damageclass and Enum.Damageclass[r[2]] or r[4]
    LIST[#LIST + 1] = { key = r[1], school = class, icon = "Interface\\PaperDollInfoFrame\\SpellSchoolIcon" .. r[3],
        name = function() return G("DAMAGE_SCHOOL" .. r[3], r[2]) end,
        value = function()
            local _, _, effective, bonus = ns.Plain(UnitResistance("player", class))
            if effective == nil then
                return nil
            end
            return raised(effective, bonus), changedBy(effective, bonus)
        end,
        -- its sources from its whole, as the armour's; an item's resistance to every school too (Forever's stat 124)
        total = function()
            local _, _, effective = ns.Plain(UnitResistance("player", class))
            return effective
        end,
        sources = { gear = { "RESISTANCE" .. class .. "_NAME", "ITEM_MOD_SPELL_RESISTANCE_ALL_SCHOOLS_SHORT" },
            flat = { [22] = true }, basePoints = { [83] = true }, baseShare = { [142] = true }, ofItems = "stats",
            share = { [101] = true }, misc = schools(class), noBase = true } }
end

-- Each school's spell power, as the resistances (Ikar 2026-11-23: "spell power, let's have it per school, like
-- resistances"), in place of the sheet's one value, the least of them: in the resistances' order, holy, which has
-- none, last (Ikar, the same day: "and order"), each with its icon in the sheet's tooltip of it
-- (CharacterSpellBonusDamage_OnEnter's SpellSchoolIcon), its card titled with the sheet's word; its
-- sources those of its school (13's misc a mask of them), an item's spell power or spell damage and a share of an
-- attribute or of the whole all six's, so that what they leave is « Autres » (a school's alone had named its sources
-- with their schools and left nothing said); an item's damage of that school alone too, Forever's « Dégâts de feu »
-- (its items' stats 84 to 89: the Inferno Robe's, the Icicle Rod's; Ikar 2026-11-26, "fix the gaps").
for _, r in ipairs({ { "ARCANE", 7, "Arcane" }, { "FIRE", 3, "Fire" }, { "FROST", 5, "Frost" },
    { "NATURE", 4, "Nature" }, { "SHADOW", 6, "Shadow" }, { "HOLY", 2, "Holy" } }) do
    local school, inSchool = r[2], schools(r[2] - 1)
    local function name()
        return G("DAMAGE_SCHOOL" .. school, r[3])
    end
    LIST[#LIST + 1] = { key = "SPELLPOWER_" .. r[1], spellSchool = school,
        icon = "Interface\\PaperDollInfoFrame\\SpellSchoolIcon" .. school, name = name,
        title = function() return G("STAT_SPELLPOWER", "Spell Power") .. " (" .. name() .. ")" end,
        value = function()
            local v = ns.Plain(GetSpellBonusDamage(school))
            return v and number(v)
        end,
        total = function() return ns.Plain(GetSpellBonusDamage(school)) end,
        sources = { gear = { "ITEM_MOD_SPELL_POWER_SHORT", "ITEM_MOD_SPELL_DAMAGE_DONE_SHORT",
            "ITEM_MOD_" .. r[3]:upper() .. "_DAMAGE_DONE_SHORT" }, flat = { [13] = true }, ofStat = { [174] = true },
            share = { [317] = true }, noBase = true,
            misc = function(misc, kind) return kind ~= 13 or inSchool(misc) end } }
end

-- The base attributes: the game's own names (SPELL_STAT1_NAME...), green or red when buffed; the sheet's base, its
-- value less its changes (PaperDollFrame_SetStatTooltip).
for _, s in ipairs(LIST) do
    if s.stat then
        s.name = function()
            return G("SPELL_STAT" .. s.stat .. "_NAME", s.key)
        end
        s.numbers = function()
            local current, effective, pos, neg = ns.Plain(UnitStat("player", s.stat))
            if effective == nil then
                return nil
            end
            return current - pos - neg, effective, pos, neg
        end
        s.value = function()
            local base, effective, pos, neg = s.numbers()
            if base == nil then
                return nil
            end
            return buffed(effective, pos, neg), changes(base, pos, neg)
        end
        s.sources = { gear = { "ITEM_MOD_" .. ATTRIBUTE_KEYS[s.stat] .. "_SHORT" }, flat = { [29] = true },
            share = { [137] = true }, baseShare = { [80] = true }, baseOf = "all", stat = s.stat,
            misc = function(misc, kind)
                -- 137's a mask of the attributes (make_effects.py: Heart of the Wild's intellect had gone to strength)
                if kind == 137 then
                    return floor(misc / 2 ^ (s.stat - 1)) % 2 == 1
                end
                return misc == -1 or misc == s.stat - 1
            end }
    end
end

-- A value as a number, for one the game gives no base of (no `numbers`): what its named sources leave of it is its
-- base and what nothing names (sourcesOf), and nothing gives it at 0 (cardSources). The hit's, the crit's and the
-- haste's set far below, each its line's kind of attack's.
local TOTALS = {
    HEALTH = function() return ns.Plain(UnitHealthMax("player")) end,
    POWER = function() return ns.Plain(UnitPowerMax("player")) end,
    MOVESPEED = function()
        local speed = movement()
        return speed and speed * 100
    end,
    EXPERTISE = function() return (ns.Plain(GetExpertise())) end,
    ARMORPEN = function() return ns.Plain(GetArmorPenetration()) end,
    SPELLHEALING = function() return ns.Plain(GetSpellBonusHealing()) end,
    SPELLPENETRATION = function() return ns.Plain(GetSpellPenetration()) end,
    -- the regenerations out of a fight (standing, out of casting), cut to a whole as the sheet writes them (its
    -- « %d », the spirit's tooltip's): its spirit's part cut the same (PARTS), the two agree to the point, nothing of
    -- the cut left as « Autres » (the review of 2026-11-23: the spirit's card had said 12 of the health and the
    -- regeneration's 13, one cut and the other rounded)
    -- (the health's as one stands, whatever the character did as the game last worked it out: Tried.HealthStanding;
    -- `t` the tally it is for)
    HEALTH_REGEN = function(t)
        local out = Shared.Tried.HealthStanding(t)
        return out and floor(out + 1e-6)
    end,
    REGEN = function()
        local out = hasMana() and ns.Plain(GetManaRegen())
        return out and floor(out * 5 + 1e-6) or nil
    end,
    BLOCKVALUE = function() return ns.Plain(GetShieldBlock()) end,
    DODGE = function() return ns.Plain(GetDodgeChance()) end,
    PARRY = function() return ns.Plain(GetParryChance()) end,
    BLOCK = function() return ns.Plain(GetBlockChance()) end,
    ARMOR = function()
        local _, effective = ns.Plain(UnitArmor("player"))
        return effective
    end,
}
for _, s in ipairs(LIST) do
    s.total = s.total or TOTALS[s.key]
    -- (the hit's, the crit's and the haste's, its kind of attack's: its sources then account for that kind's figure,
    -- what they leave under « Autres » that kind's)
    local by = ({ HITCHANCE = hitBy, CRITCHANCE = critBy, HASTE = hasteBy })[s.of]
    if by then
        s.total = function()
            local m, r, spells = by()
            return s.channel == "m" and m or s.channel == "r" and r or spells
        end
    end
end

-- The folder's order: the sheet's categories, each under its title, the sheet's own (Ikar 2026-11-20, the sketch of
-- the attributes: "C'est très bien"); a column each for what the character is, how it attacks, how it stands
-- (UI/Hub/Separators.lua's titles and lines, which the player can make as these are).
local function title(key, fallback, line, when)
    return ns.Seeds.Title(type(key) == "function" and key or function()
        return G(key, fallback)
    end, line, when)
end
-- Five columns (Ikar 2026-11-30: "General. Physical offense, Physical defense, magical offense, magical defense"; of
-- the threat and the health's regeneration, "general"): what the character is, its life and what keeps it, its
-- resource, its threat, its attributes; the weapons' damage, under each kind of attack its own hit, crit and haste
-- ("if they are separate, separate them"), the ranged weapon's with one alone, the attack power against a creature
-- type the character has a bonus against; the defence, what doesn't land then what lands less; the spells' damage,
-- their hit, crit, haste and penetration, their table, the healing done, a wand, their damage against a creature
-- type; the resistances. A section's title shown with its lines alone (Seeds.Title's `when`).
local ORDER = {
    title("STAT_CATEGORY_GENERAL", "General"), "ILVL", "HEALTH", "HEALTH_REGEN", "HEALTAKEN", "POWER", "REGEN",
    "MOVESPEED", "STEALTH", "STEALTH_DETECT", "THREAT",
    title("STAT_CATEGORY_PRIMARY_ATTRIBUTES", "Primary Attributes"),
    "STRENGTH", "AGILITY", "STAMINA", "INTELLECT", "SPIRIT",
    title("SPELL_SCHOOL0_CAP", "Physical", true), "PHYSICAL", "ARMORPEN", "THORNS",
    title("STAT_CATEGORY_MELEE", "Melee"), "MAINHAND_DAMAGE", "OFFHAND_DAMAGE", "MELEE_DPS", "ATTACK_AP",
    "MELEE_HIT", "MELEE_CRIT", "MELEE_HASTE", "EXPERTISE", "GLANCING",
    -- the attack tables under their kind of attack (Ikar 2026-11-29: "per type table, opened separatly"): the blows
    -- and the techniques under Mêlée, the shots under Distance and under Baguette, the blows taken under Défense, the
    -- spells under Sorts
    "MELEE_ROLL", "OFFHAND_ROLL", "SPECIAL_ROLL",
    title("STAT_CATEGORY_RANGED", "Ranged", nil, function() return Stats.HasRanged() end),
    "RANGED_DAMAGE", "RANGED_DPS", "RANGED_ATTACK_AP", "RANGED_HIT", "RANGED_CRIT", "RANGED_HASTE", "RANGED_ROLL",
    title(function() return L.STAT_VS_TITLE end, nil, nil, function() return Stats.HasCreatureBonus() end),
    "VS_AP_BEAST", "VS_AP_DRAGONKIN", "VS_AP_DEMON", "VS_AP_ELEMENTAL", "VS_AP_GIANT", "VS_AP_UNDEAD", "VS_AP_HUMANOID",
    "VS_AP_MECHANICAL",
    -- the defence: what doesn't land, the defence first and what it drives, then what lands less, the armour first
    -- (Ikar 2026-11-26, of the two sections: "feels better")
    title("STAT_CATEGORY_DEFENSE", "Defense", true), "DEFENSE", "MISSED", "DODGE", "PARRY", "AVOIDANCE", "CRITTAKEN",
    "TAKEN_ROLL",
    title(function() return L.STAT_MITIGATION end), "ARMOR", "ARMORCUT", "DAMAGETAKEN", "BLOCK",
    -- each school's spell power under the sheet's word for it (the review of 2026-11-23), its share with it; then the
    -- spells' own hit, crit, haste and penetration, and their table, every school at once (Ikar 2026-11-30: "Isn't it
    -- just damage bonus and résistance ?"); the enemies' spells on each resistance's card, level by level
    title("STAT_SPELLPOWER", "Spell Power", true), "SPELLPOWER_ARCANE", "SPELLPOWER_FIRE", "SPELLPOWER_FROST",
    "SPELLPOWER_NATURE", "SPELLPOWER_SHADOW", "SPELLPOWER_HOLY",
    title("SPELLS", "Spells"), "SPELL_HIT", "SPELL_CRIT", "SPELL_HASTE", "SPELLPENETRATION", "SPELL_ROLL",
    -- the healing done, the spells' (the healing taken under Général)
    title("DAMAGE_METER_CATEGORY_HEALING", "Healing"), "HEALDONE",
    -- a wand among the spells, magic as they are (Ikar 2026-11-28, of its sketch: "Let's go B"): its damage under its
    -- school's name and icon, its damage a second; « Distance » for a weapon that shoots as weapons do
    title(function() return L.STAT_WAND end, nil, nil, function() return Stats.HasWand() end), "WAND_DAMAGE", "WAND_DPS",
    "WAND_ROLL",
    title(function() return L.STAT_VS_TITLE end, nil, nil, function() return Stats.HasCreatureBonus(true) end),
    "VS_SPELLS_BEAST", "VS_SPELLS_DRAGONKIN", "VS_SPELLS_DEMON", "VS_SPELLS_ELEMENTAL", "VS_SPELLS_GIANT",
    "VS_SPELLS_UNDEAD", "VS_SPELLS_HUMANOID", "VS_SPELLS_MECHANICAL",
    -- the resistances, the magic's defence, a column of their own
    title("STAT_CATEGORY_RESISTANCE", "Resistance", true), "ARCANE", "FIRE", "FROST", "NATURE", "SHADOW",
}
local function named(keys)
    local list = {}
    for _, key in ipairs(keys) do
        list[#list + 1] = type(key) == "table" and key or PREFIX .. key
    end
    return list
end
-- (the folder is locked, UI/Hub/Seeds.lua: made from this list at each login)
ns.Seeds.Contents.stats = named(ORDER)

-- What failed once isn't read again this session: an error each update would come back with every change.
local broken = {}

-- Its text, and what its tooltip adds after it (its changes) where asked, `withParts`: the card's alone; the lines
-- read their text (Stats.textOnly while they do: the parts made at each of the sheet's events for every line had been
-- thrown away, the profile of 2026-11-27).
local function read(s, withParts)
    if broken[s.key] then
        return nil
    end
    local was = Stats.textOnly
    Stats.textOnly = not withParts
    local ok, text, parts = pcall(s.value)
    Stats.textOnly = was
    if not ok then
        broken[s.key] = true
        ns.SafeCall(error, text)
        return nil
    end
    -- (lowered red, where the game splits nothing: Stats.Lowered, far below)
    return Stats.Lowered and Stats.Lowered(s, text) or text, parts
end

-- (for the files after this one)
Shared.LIST, Shared.TOTALS, Shared.read, Shared.MOVE = LIST, TOTALS, read, MOVE
