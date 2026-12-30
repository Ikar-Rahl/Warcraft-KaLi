-- The rare cases the simulated server met once in hundreds of characters (the scenario `model`, which deals two
-- hundred, or thousands with --deal), each made by hand (2026-12-16): a debuff's stacks that leave nothing of a value; a
-- set's next bonus of speed, and one of mana kept while casting; a haste lowered past 0 by what is tried; a chance one
-- doesn't have, raised by nothing; a share of the spirit's mana, on the spirit tried too.
local F = FakeWoW
login()
local Stats, Measure, Shared = ns.Stats, ns.Measure, ns.StatsShared
local Tried = Shared.Tried
-- a line's row of that name, and the line's rest (« Autres », the addon's mistake), as its card has them
local function rowOf(key, name)
    local found, rest
    for _, e in ipairs(Stats.SourcesOf(stat(key), true) or {}) do
        if tostring(e.name):find(name, 1, true) then
            found = e
        elseif e.mistake or e.other and not e.origin then
            rest = e
        end
    end
    return found, rest
end
-- what a line would be with a buff had, its effect `does`, Data/Effects.lua's way (a spell of its own each time: what one
-- does is read once)
local tries = 999110
local function would(key, does)
    tries = tries + 1
    ns.EFFECTS[tries] = does
    readAnew()
    Tried.NewPass()
    local what = { uses = { tries }, name = "Essai", icon = 136000 }
    local w = Shared.wouldBe(stat(key), what, Tried.With(what))
    return w and not w.unsure and w.value
end

-- five stacks of a debuff, -30 % of the armour each: nothing left of it. What the debuff takes is all the rest, a figure
-- (not one divided by nothing), nothing is missing; and the judge learns nothing of it, though the fake's armour has a
-- part nothing names
do
    local unitArmor, armor = UnitArmor, 1340
    UnitArmor = function() return 1200, armor, armor, 140 end
    ns.EFFECTS[999101], ns.STACKS[999101] = "1,1;101:1:0:0:-30", true
    KaLiHUDDevDB.measures = nil
    Measure.Clear()
    readAnew()
    Measure.Check()
    local _, unnamed = rowOf("ARMOR", "Rouille")
    F.auras.HARMFUL[1] = { name = "Rouille", spellId = 999101, icon = 1, applications = 5, isHarmful = true,
        auraInstanceID = 77 }
    armor = 0
    readAnew()
    local row, left = rowOf("ARMOR", "Rouille")
    expect(unnamed and row and math.abs(row.share + 1.5) < 1e-6 and not left,
        "a debuff's stacks that leave no armour: a rest is said beside them")
    expect(row and type(row.worth) == "number" and row.worth == row.worth and row.worth < -100 and row.worth > -1e6,
        "what a debuff that leaves nothing takes isn't all there was: " .. tostring(row and row.worth))
    -- (nothing left of it, never less than nothing: what a piece tried adds would be taken off)
    local _, tally = Shared.tallyWith(stat("ARMOR"), nil)
    expect(tally and tally.whole == 0, "stacks past all of the armour leave less than nothing of it: "
        .. tostring(tally and tally.whole))
    -- (held against one line less than three stacks are, which leave a tenth: of the armour nothing can be told)
    local held = {}
    Measure.heard = function(_, _, n) held[#held + 1] = n or 0 end
    Measure.Check()
    for _, at in ipairs({ { nil, 1340 }, { 3, 134 } }) do
        F.auras.HARMFUL[1] = at[1] and { name = "Rouille", spellId = 999101, icon = 1, applications = at[1],
            isHarmful = true, auraInstanceID = 77 } or nil
        armor = at[2]
        readAnew()
        Measure.Check()
    end
    expect(#held == 3 and held[1] > 0 and held[3] == held[1] + 1 and not next(KaLiHUDDevDB.measures.things),
        "shares that leave nothing are judged: " .. table.concat(held, " ") .. ", " .. Measure.Text())
    -- (the data's share leaves nothing where the game leaves half: not told either, nor said to be right)
    ns.EFFECTS[999102] = "1,1;101:1:0:0:-100"
    for _, at in ipairs({ { nil, 1340 }, { 999102, 670 } }) do
        F.auras.HARMFUL[1] = at[1] and { name = "Acide", spellId = at[1], icon = 1, applications = 0, isHarmful = true,
            auraInstanceID = 78 } or nil
        armor = at[2]
        readAnew()
        Measure.Check()
    end
    Measure.heard = nil
    expect(held[5] == held[1] and not next(KaLiHUDDevDB.measures.things),
        "a share said to leave nothing, which leaves half, is judged: " .. table.concat(held, " ") .. ", " .. Measure.Text())
    F.auras.HARMFUL[1], UnitArmor, ns.EFFECTS[999102] = nil, unitArmor, nil
    ns.EFFECTS[999101], ns.STACKS[999101] = nil, nil
    readAnew()
end

-- a druid's set of which the fourth piece gives +15 % of speed, three worn: what would come, in none of the speed's sum
do
    F.form = 1
    for slot, at in ipairs({ 5, 7, 8 }) do
        F.itemIDs[at] = 990210 + slot
        F.items[990210 + slot] = { class = 4, subclass = 2, set = 381 }
    end
    F.Fire("PLAYER_EQUIPMENT_CHANGED", 5, false)
    local had, left = rowOf("MOVESPEED", "(3/4)")
    local row = ((Stats.SourcesOf(stat("MOVESPEED"), true) or {}).nexts or {})[1]
    expect(row and tostring(row.name):find("(3/4)", 1, true) and row.points == 15 and not had and not left,
        "a set's next bonus of speed is counted as had: " .. tostring(row and row.points) .. ", left "
        .. tostring(left and left.points))
    for slot, at in ipairs({ 5, 7, 8 }) do
        F.itemIDs[at], F.items[990210 + slot] = 990299, nil
    end
    F.form = nil
    F.Fire("PLAYER_EQUIPMENT_CHANGED", 5, false)
end

-- two pieces of a set of four, a third tried: no figure changes, the row of its next bonus does (2/4, then 3/4), beside
-- what the game's armour leaves over
do
    local unitArmor = UnitArmor
    UnitArmor = function() return 1200, 1340, 1340, 140 end
    ns.ITEM_SETS[999] = "2:14803;4:14803"
    for slot, at in ipairs({ 5, 7, 10 }) do
        F.itemIDs[at] = slot < 3 and 990230 + slot or F.itemIDs[at]
        F.items[990230 + slot] = { class = 4, subclass = 4, set = 999 }
    end
    F.Fire("PLAYER_EQUIPMENT_CHANGED", 5, false)
    readAnew()
    Tried.NewPass()
    local what = { links = { [10] = "|cffffffff|Hitem:990233|h[Gants]|h|r" } }
    local w = Shared.wouldBe(stat("ARMOR"), what, Tried.With(what))
    local function nextOf(list)
        return tostring(list and list.nexts and list.nexts[1] and list.nexts[1].name):match("%(%d/%d%)") or "none"
    end
    local over = 0
    for _, e in ipairs(w and w.list or {}) do
        over = over + (e.other and 1 or 0)
    end
    expect(w and nextOf(w.now) == "(2/4)" and nextOf(w.list) == "(3/4)" and over == 1,
        "a set's piece tried, its next bonus: " .. nextOf(w and w.now) .. ", then " .. nextOf(w and w.list) .. ", " .. over
        .. " left over")
    for slot, at in ipairs({ 5, 7 }) do
        F.itemIDs[at], F.items[990230 + slot] = 990299, nil
    end
    ns.ITEM_SETS[999], F.items[990233], UnitArmor = nil, nil, unitArmor
    F.Fire("PLAYER_EQUIPMENT_CHANGED", 5, false)
    readAnew()
end

-- a heal of a share of the most health (3 % every 4 s), stamina tried: no source of the regeneration changes, its line
-- does, by the most health alone
do
    F.auras.HELPFUL[1] = { name = "Endurance corrompue", spellId = 18790, icon = 1, applications = 0,
        auraInstanceID = 79 }
    tries = tries + 1
    ns.EFFECTS[tries] = "1,1;29:2:0:0:100"
    readAnew()
    Tried.NewPass()
    local what, s = { uses = { tries }, name = "Essai", icon = 136000 }, stat("HEALTH_REGEN")
    local tried = Tried.With(what)
    local line = Stats.RegenLineWould(s, tried, Shared.wouldBe(s, what, tried))
    F.auras.HELPFUL[1] = nil
    readAnew()
    expect(line, "a heal of the most health, stamina tried: the regeneration's line said the same")
end

-- a haste of nothing, the time between two attacks a tenth longer: 100 for 110, -9.09 %, and with a quarter longer
-- -20 % (Transi, the probe 2026-12-29: -20 at a haste of 0, -8 beside 15 %, where the card said -25); a parry one has
-- no weapon for stays 0 whatever is tried
do
    local haste, parry = GetMeleeHaste, GetParryChance
    GetMeleeHaste, GetParryChance = function() return 0 end, function() return 0 end
    local slowed, raised = would("MELEE_HASTE", "1,1;193:0:0:0:-10"), would("PARRY", "1,1;47:0:0:0:5")
    expect(slowed and math.abs(slowed + 100 / 11) < 1e-6, "a haste tried is held at 0, or its slower attacks counted as"
        .. " points: " .. tostring(slowed))
    local quarter = would("MELEE_HASTE", "1,1;319:0:0:0:-25")
    GetMeleeHaste = function() return 15 end
    readAnew()
    local beside = would("MELEE_HASTE", "1,1;319:0:0:0:-25")
    expect(quarter and math.abs(quarter + 20) < 1e-6 and beside and math.abs(beside + 8) < 1e-6,
        "attacks a quarter slower aren't -20 % of haste, -8 beside 15: " .. tostring(quarter) .. ", "
        .. tostring(beside))
    expect((raised or 0) == 0, "a chance one doesn't have is raised by what is tried: " .. tostring(raised))
    GetMeleeHaste, GetParryChance = haste, parry
    readAnew()
end

-- a chance everyone has, the game's 0 (a weapon's skill far under the level's, nothing to shoot with): from how far
-- below it is held nobody says, so what would raise it is asked, by its own question; what would lower it leaves it
-- at 0 and asks nothing; nor does a parry at 0, one that isn't had (the deal of 3,000 characters, 2026-12-21: a ranged
-- critical strike said to stay at 0 with a bow tried, where it came to 0.55 %)
do
    local crit, dodge, parry = GetCritChance, GetDodgeChance, GetParryChance
    GetCritChance, GetDodgeChance, GetParryChance = function() return 0 end, function() return 0 end,
        function() return 0 end
    local function asked(key, does)
        tries = tries + 1
        ns.EFFECTS[tries] = does
        readAnew()
        Tried.NewPass()
        local what = { uses = { tries }, name = "Essai", icon = 136000 }
        local w = Shared.wouldBe(stat(key), what, Tried.With(what))
        return w and w.unsure or nil, w and w.value
    end
    local held = ns.L.STAT_WHY_HELD
    local up, upTo = asked("MELEE_CRIT", "1,1;290:0:0:0:2")
    expect(up == held and upTo == 0, "a critical strike held at 0, two points tried: " .. tostring(up) .. ", "
        .. tostring(upTo))
    expect(asked("MELEE_CRIT", "1,1;290:0:0:0:-2") == nil, "a critical strike held at 0, what lowers it is asked")
    expect(asked("DODGE", "1,1;49:0:0:0:2") == held, "a dodge held at 0, two points tried, isn't asked")
    expect(asked("PARRY", "1,1;47:0:0:0:5") == nil, "a parry one doesn't have asks what would raise it")
    expect(ns.StatsShared.Tried.MORE[held] == ns.L.STAT_WHY_HELD_MORE, "the question of a chance held at 0 says no more")
    GetCritChance, GetDodgeChance, GetParryChance = crit, dodge, parry
    readAnew()
end

-- a spell power a curse holds at 0, beside a buff whose amount the game doesn't say: what would bring it back isn't
-- known, and is asked; the buff gone, it is (100 of the 89 taken: 11)
do
    local bonus = GetSpellBonusDamage
    GetSpellBonusDamage = function() return 0 end
    ns.EFFECTS[999106], ns.EFFECTS[999107] = "1,1;13:126:0:0:-89", "1,1;13:126:0:0:"
    F.auras.HARMFUL[1] = { name = "Malédiction", spellId = 999106, icon = 1, applications = 0, isHarmful = true,
        auraInstanceID = 79 }
    F.auras.HELPFUL[1] = { name = "Éclat", spellId = 999107, icon = 1, applications = 0, auraInstanceID = 80 }
    local asked = would("SPELLPOWER_FIRE", "1,1;13:126:0:0:100")
    F.auras.HELPFUL[1] = nil
    local told = would("SPELLPOWER_FIRE", "1,1;13:126:0:0:100")
    F.auras.HARMFUL[1], ns.EFFECTS[999106], ns.EFFECTS[999107], GetSpellBonusDamage = nil, nil, nil, bonus
    readAnew()
    expect(asked == false and told == 11, "what would bring a value held at 0 back, beside a source of no figure: "
        .. tostring(asked) .. ", without it " .. tostring(told))
end

-- what a consumable would put on is an aura: it counts though its spell never does of itself (« Froid cinglant », 1 %
-- of critical strike, 1308511), but for a world buff's hidden spell in a raid, as of the buff had there
do
    local instance, does = GetInstanceInfo, "1,1;290:0:0:0:1"
    local function asking(needs, key)
        ns.EFFECT_NEEDS[tries + 1] = needs
        return would(key, does)
    end
    local now, aura, outside = GetCritChance(), asking("a:0:0", "MELEE_CRIT"), asking("r:0:0", "SPELL_CRIT")
    GetInstanceInfo = function() return "Cœur du Magma", "raid", 186 end
    local inRaid = asking("r:0:0", "SPELL_CRIT")
    GetInstanceInfo = instance
    readAnew()
    expect(aura and math.abs(aura - now - 1) < 0.01, "a consumable's buff that its spell gives as an aura alone isn't "
        .. "counted: " .. tostring(aura) .. " of " .. tostring(now))
    expect(outside and not inRaid, "a world buff tried counts in a raid, or nowhere: " .. tostring(outside) .. " / "
        .. tostring(inRaid))
end

-- the spirit's mana doubled by a buff, 10 a second of 40 points of it: ten points more are worth twice theirs
do
    local power, unitStat, regen, spirit = UnitPowerMax, UnitStat, GetManaRegen, GetManaRegenFromSpirit
    UnitPowerMax = function(_, kind) return kind == Enum.PowerType.Mana and 500 or 100 end
    UnitStat = function(unit, i)
        if i == 5 then
            return 40, 40, 0, 0
        end
        return unitStat(unit, i)
    end
    GetManaRegenFromSpirit, GetManaRegen = function() return 10 end, function() return 20, 0 end
    ns.EFFECTS[999105] = "1,1;110:0:0:0:100"
    F.auras.HELPFUL[1] = { name = "Illumination", spellId = 999105, icon = 1, applications = 0, auraInstanceID = 78 }
    local mana = would("REGEN", "1,1;29:4:0:0:10")
    expect(mana and math.abs(mana - 125) < 1e-6, "ten points of spirit tried aren't raised as those had, 100 to 125: "
        .. tostring(mana))
    F.auras.HELPFUL[1], ns.EFFECTS[999105] = nil, nil
    -- (two pieces of a set whose third keeps 15 % of it while casting: none kept yet, what it would keep in its row; the
    -- second's own 3 in five seconds, whatever one does)
    GetManaRegen = function() return 10.6, 0.6 end
    for slot, at in ipairs({ 5, 7 }) do
        F.itemIDs[at] = 990220 + slot
        F.items[990220 + slot] = { class = 4, subclass = 1, set = 490 }
    end
    F.Fire("PLAYER_EQUIPMENT_CHANGED", 5, false)
    local s = stat("REGEN")
    local r = Stats.RegenTable(s, Stats.SourcesOf(s, true) or {}, nil)
    local coming
    for _, row in ipairs(r and r.rows or {}) do
        coming = coming or tostring(row.left):find("(2/3)", 1, true) and table.concat(row.cells, " / ")
    end
    expect(r and r.keptSum == 0 and r.game.cast == 3 and not r.within, "a set's next bonus keeps mana while casting: "
        .. tostring(r and r.keptSum) .. " kept, left " .. tostring(r and r.within) .. " of " .. tostring(r and r.game.cast))
    expect(coming and coming:find("15", 1, true) and coming:find("+7", 1, true),
        "what a set's next bonus would keep isn't said: " .. tostring(coming))
    for slot, at in ipairs({ 5, 7 }) do
        F.itemIDs[at], F.items[990220 + slot] = 990299, nil
    end
    F.Fire("PLAYER_EQUIPMENT_CHANGED", 5, false)
    UnitPowerMax, UnitStat, GetManaRegen, GetManaRegenFromSpirit = power, unitStat, regen, spirit
end

-- a class that blocks, something tried on its block value: the point the game counts less, and its least, by what is
-- tried's own sum (Parts.lua's settle; the deal of 3,000 characters, 2026-12-21: 236 said of a shield tried where it
-- was 235). A strength of 25, the game's 1 with nothing taken off: five more of a buff tried make 5 of the 6 named.
-- A strength of 15, the game's least: the same five make 4, the least gone
do
    local shieldBlock, strength = GetShieldBlock, F.attributes[1]
    GetShieldBlock = function()
        return 1
    end
    for _, at in ipairs({ { 25, 5 }, { 15, 4 } }) do
        F.attributes[1] = at[1]
        local value = would("BLOCKVALUE", "1,1;274:0:0:0:5")
        expect(value == at[2], ("a blocker of %d strength, five of block value tried: it would be %s, not %d"):format(
            at[1], tostring(value), at[2]))
    end
    GetShieldBlock, F.attributes[1] = shieldBlock, strength
    readAnew()
end
expect(errors() == 0, "errors: " .. select(2, errors()))
