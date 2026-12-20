-- What the game's data says of an effect beside its points, which the cards hadn't (the research of 2026-12-16, every
-- column of its tables listed: hud/tools/effects_read.py's COLUMNS): how many times an aura adds up, an amount nobody but
-- the game knows, a raid's own figures, the trade a set asks, what counts outdoors alone or not in a battleground; and the
-- shares of a value's base, which multiply each other.
local F = FakeWoW
login()
local Tried, Stats = ns.StatsShared.Tried, ns.Stats
-- (a source's, or what a set's next bonus would give, apart from them)
local function rowOf(key, name)
    local list = Stats.SourcesOf(stat(key), true) or {}
    for _, rows in ipairs({ list, list.nexts }) do
        for _, e in ipairs(rows) do
            if tostring(e.name):find(name, 1, true) then
                return e
            end
        end
    end
end
local function points(key, name)
    local e = rowOf(key, name)
    return e and tostring(e.points) .. (e.unsure and " ?" or "") or "no row"
end
local function put(aura)
    F.auras.HARMFUL[1] = aura
    F.Fire("UNIT_AURA", "player")
end
local instance = 7000
local function sunder(applications, more)
    instance = instance + 1
    local aura = { name = "Fracasser armure", spellId = 11597, applications = applications, auraInstanceID = instance,
        isHarmful = true, isFromPlayerOrPlayerPet = false }
    for k, v in pairs(more or {}) do
        aura[k] = v
    end
    put(aura)
end

-- Sunder Armor, -450 a stack in the data, the game giving none of its figures: five stacks lower the armour by five times
do
    expect(ns.STACKS[11597] and ns.EFFECTS[11597] == "2,1;674:1:0:0:-450", "Sunder Armor isn't the build's any more")
    sunder(5)
    expect(points("ARMOR", "Fracasser") == "-2250", "five Sunder Armors count as one: " .. points("ARMOR", "Fracasser"))
    sunder(1)
    expect(points("ARMOR", "Fracasser") == "-450", "one Sunder Armor: " .. points("ARMOR", "Fracasser"))
    sunder(0)
    expect(points("ARMOR", "Fracasser") == "-450", "an aura that says no stack counts for none: "
        .. points("ARMOR", "Fracasser"))
    sunder(nil)
    expect(points("ARMOR", "Fracasser") == "-450", "an aura without its stacks: " .. points("ARMOR", "Fracasser"))
    -- the game's own figure is the whole of them already
    sunder(5, { points = { -2000, 0 } })
    expect(points("ARMOR", "Fracasser") == "-2000", "the game's figure is multiplied by the stacks: "
        .. points("ARMOR", "Fracasser"))
    -- charges are no stacks (Inner Fire's twenty)
    expect(not ns.STACKS[588], "Inner Fire's charges are stacks")
    put({ name = "Feu intérieur", spellId = 588, applications = 20 })
    expect(points("ARMOR", "Feu intérieur") == "315", "a buff's charges multiply it: " .. points("ARMOR", "Feu intérieur"))
    -- one that grows with a level not the character's: its words', whether they state one stack or all of them; another
    -- figure, unknown, one stack's or all of them
    ns.EFFECTS[999141], ns.STACKS[999141] = "1,1;674:1:0:0:-10@-1,20,0,0", true
    local level = 10 + (UnitLevel("player") - 20)
    for _, case in ipairs({ { level, tostring(-3 * level) }, { 3 * level, tostring(-3 * level) }, { 77, "nil ?" } }) do
        sunder(3, { name = "Entaille", spellId = 999141, says = "Armure réduite de " .. case[1] .. "." })
        expect(points("ARMOR", "Entaille") == case[2], "three stacks of " .. level .. ", its words saying " .. case[1]
            .. ": " .. points("ARMOR", "Entaille"))
    end
    ns.EFFECTS[999141], ns.STACKS[999141] = nil, nil
    put(nil)
end

-- An amount at random (a troll's beer, 30 health more or less), or by the combo points spent (Expose Armor): the mark, and
-- what is known of the same spell beside
do
    put({ name = "Bière trogg", spellId = 5021 })
    expect(points("HEALTH", "Bière") == "nil ?" and points("SPIRIT", "Bière") == "-4",
        "a random amount is said as known: " .. points("HEALTH", "Bière") .. " / " .. points("SPIRIT", "Bière"))
    put({ name = "Exposer l'armure", spellId = 8647 })
    expect(points("ARMOR", "Exposer") == "nil ?", "combo points' amount is said as known: " .. points("ARMOR", "Exposer"))
    put(nil)
end

-- Gehennas' Curse: -75 % of the healing taken, -100 % in a raid of forty, both ways as the raid is entered and left; a
-- dungeon of another difficulty, the usual
do
    local function enter(place)
        F.instance = place
        F.Fire("PLAYER_ENTERING_WORLD")
        return points("HEALTAKEN", "Gehennas")
    end
    put({ name = "Malédiction de Gehennas", spellId = 19716 })
    local out, raid, dungeon = enter(nil), enter({ "Cœur du Magma", "raid", 409, 186 }), enter({ "Scholomance", "party", 289 })
    expect(out == "-75" and raid == "-100" and dungeon == "-75",
        "a raid's own figure: outside " .. out .. ", in a raid " .. raid .. ", in a dungeon " .. dungeon)
    -- its place kept with a card read there, and read back
    enter({ "Cœur du Magma", "raid", 409, 186 })
    local state = Stats.ReadState()
    enter(nil)
    local ok, there = inState(state, function()
        F.Fire("PLAYER_ENTERING_WORLD")
        return points("HEALTAKEN", "Gehennas")
    end)
    F.Fire("PLAYER_ENTERING_WORLD")
    expect(ok and state.place == "raid" and state.difficulty == 186 and there == "-100",
        "a card read in a raid isn't read back as one: " .. tostring(there))
    put(nil)
end

-- The Bloodvine's three pieces, +2 % of critical strike with spells, for a tailor of 300 alone; its next bonus said to no
-- other, and the trade kept with a card
do
    local function pieces(n)
        for slot, at in ipairs({ 5, 7, 8 }) do
            F.itemIDs[at] = slot <= n and 990200 + slot or 990299
            F.items[990200 + slot] = { class = 4, subclass = 1, set = 421 }
        end
        F.Fire("PLAYER_EQUIPMENT_CHANGED", 5, false)
    end
    local function tailor(rank)
        F.skills[#F.skills + 1] = rank and { skillID = 197, name = "Couture", rank = rank, maxRank = 300, cat = 11 } or nil
        F.Fire("PLAYER_EQUIPMENT_CHANGED", 5, false)
        local full = points("SPELL_CRIT", "(3)")
        pieces(2)
        local nextOne = points("SPELL_CRIT", "(2/3)")
        pieces(3)
        local state = Stats.ReadState()
        F.skills[#F.skills] = not rank and F.skills[#F.skills] or nil
        return full .. ", " .. nextOne, state.skills[197] and state.skills[197].rank
    end
    pieces(3)
    local none, low, right = tailor(nil), tailor(299), { tailor(300) }
    expect(none == "no row, no row" and low == "no row, no row",
        "a tailors' set counts for who isn't one: " .. none .. " / " .. low)
    expect(right[1] == "2, 2" and right[2] == 300, "a tailors' set doesn't count for a tailor: " .. right[1]
        .. ", the trade kept " .. tostring(right[2]))
    pieces(0)
end

-- A druid's set: +15 % of speed as a cat, outdoors alone; read again as a house is entered, with no other event
do
    local form = F.form
    F.form = 1
    for slot, at in ipairs({ 5, 7, 8, 10 }) do
        F.itemIDs[at] = 990210 + slot
        F.items[990210 + slot] = { class = 4, subclass = 2, set = 381 }
    end
    F.Fire("PLAYER_EQUIPMENT_CHANGED", 5, false)
    local function speed()
        local e = rowOf("MOVESPEED", "(4)")
        return e and tostring(e.points) or "no row"
    end
    local out = speed()
    local seen = Tried.generation
    F.outdoors = false
    F.Fire("ZONE_CHANGED_INDOORS")
    local within, read = speed(), Tried.generation > seen
    local state = Stats.ReadState()
    F.Fire("ZONE_CHANGED")
    local again = Tried.generation
    F.Fire("ZONE_CHANGED")
    expect(Tried.generation == again, "each change of place reads all of it again")
    F.outdoors = true
    F.Fire("ZONE_CHANGED")
    expect(out == "15" and within == "no row" and read and speed() == "15",
        "a speed of outdoors: " .. out .. ", within " .. within .. ", out again " .. speed())
    local ok, kept = inState(state, speed)
    expect(state.indoors == true and ok and kept == "no row", "a card read within isn't read back so: " .. tostring(kept))
    for _, at in ipairs({ 5, 7, 8, 10 }) do
        F.itemIDs[at] = 990299
    end
    F.form = form
    F.Fire("PLAYER_EQUIPMENT_CHANGED", 5, false)
end

-- « En selle », +10 % of the mount's speed, « not active in battlegrounds »
do
    F.talents, F.mounted = { { spell = 1225498, rank = 5, ranks = 5 } }, true
    F.spellNames[1225498] = "En selle"
    F.Fire("PLAYER_TALENT_UPDATE")
    local out = points("MOVESPEED", "En selle")
    F.instance = { "Goulet des Chanteguerres", "pvp", 489 }
    F.Fire("PLAYER_ENTERING_WORLD")
    local within = points("MOVESPEED", "En selle")
    F.instance, F.talents, F.mounted = nil, {}, false
    F.Fire("PLAYER_ENTERING_WORLD")
    F.Fire("PLAYER_TALENT_UPDATE")
    expect(out == "10" and within == "no row", "a talent off in battlegrounds: " .. out .. ", in one " .. within)
end

-- Two shares of the strength's base, 10 % and 20 % of 100: 32 together, the second of what the first left; nothing left
-- over, and each said what it comes to
do
    local unitStat = UnitStat
    UnitStat = function(unit, i)
        if i == 1 then
            return 132, 132, 32, 0
        end
        return unitStat(unit, i)
    end
    ns.EFFECTS[999131], ns.EFFECTS[999132] = "1,1;80:0:0:0:10", "1,1;80:0:0:0:20"
    F.auras.HELPFUL = { { name = "Dixième", spellId = 999131 }, { name = "Cinquième", spellId = 999132 } }
    for _, at in ipairs({ 1, 2, 3, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14, 15, 16, 17, 18 }) do
        F.itemIDs[at] = 990299
    end
    F.Fire("PLAYER_EQUIPMENT_CHANGED", 5, false)
    F.Fire("UNIT_AURA", "player")
    local list, _, t = Stats.SourcesOf(stat("STRENGTH"))
    local first, second, rest = rowOf("STRENGTH", "Dixième"), rowOf("STRENGTH", "Cinquième"), false
    for _, e in ipairs(list or {}) do
        rest = rest or e.other and not e.base
    end
    expect(t and math.abs(t.ofBase - 0.32) < 1e-9 and first and math.abs(first.worth - 10) < 1e-9 and second
        and math.abs(second.worth - 22) < 1e-9 and not rest,
        "two shares of a base: " .. tostring(t and t.ofBase) .. ", " .. tostring(first and first.worth) .. ", "
        .. tostring(second and second.worth) .. (rest and ", something left over" or ""))
    UnitStat, ns.EFFECTS[999131], ns.EFFECTS[999132], F.auras.HELPFUL = unitStat, nil, nil, {}
end
local n, said = errors()
expect(n == 0, "errors: " .. said)
