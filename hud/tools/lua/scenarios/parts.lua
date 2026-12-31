-- The talents a script works out, each of their parts with a need and a meaning of its own (hud/tools/effects_read.py's
-- SCRIPTS: the simulated server of the scenario `model` leaves them out, their amounts being in their words alone): a
-- druid's armour by the level and by the defence in a form, attack power by the level, stamina in one form and strength in
-- another; a weapon's kind in the main hand; a pet there. And what a kept state says of the hands' skills and the quiver.
local F = FakeWoW
login()
local Shared, Stats = ns.StatsShared, ns.Stats
local Tried = Shared.Tried
local CAT, MOONKIN = 1, 31
local unitLevel, unitClass = UnitLevel, UnitClass
local function learn(spell, rank, ranks, name)
    F.talents = spell and { { spell = spell, rank = rank, ranks = ranks } } or {}
    if spell then
        F.spellNames[spell] = name
    end
    F.Fire("PLAYER_TALENT_UPDATE")
    F.Fire("UNIT_AURA", "player")
end
-- What a line's row of this name gives, in points or by a share (« 5 % »), « none » without one.
local function given(key, name)
    local s = stat(key)
    for _, holder in ipairs({ s, s.dual and s.dual.share }) do
        for _, e in ipairs(Stats.SourcesOf(holder, true) or {}) do
            if tostring(e.name):find(name, 1, true) then
                local share = holder ~= s and e.points or e.share and e.share ~= 0 and e.share * 100
                return string.format("%.4g", share or e.points or 0) .. (share and " %" or "")
            end
        end
    end
    return "none"
end
local function take(form)
    F.form = form
    F.Fire("UPDATE_SHAPESHIFT_FORM")
end

-- In a druid's forms, at level 40 with 203 of defence
UnitLevel = function(unit)
    return unit == "target" and F.target or 40
end
local defence = UnitDefenseSkill
UnitDefenseSkill = function()
    return 200, 3
end
F.Fire("PLAYER_LEVEL_UP", 40)
do
    -- Thick Hide 3/3: 3 of base armour a level and 3.00 a point of defence past five a level, in a form alone, the whole
    -- of the base the form's own share raises (Moonkin Form's, +360 %)
    learn(16929, 3, 3, "Peau épaisse")
    local out = given("ARMOR", "Peau")
    take(MOONKIN)
    local moonkin = given("ARMOR", "Peau")
    F.known[24905], F.spellNames[ns.PASSIVE_OF[24905]] = true, "Forme de sélénien"
    readAnew()
    local share = given("ARMOR", "sélénien")
    Tried.NewPass()
    local base = select(2, Shared.tallyWith(stat("ARMOR"))).basePoints
    F.known[24905] = nil
    take(nil)
    readAnew()
    expect(out == "none" and moonkin == "129", "Thick Hide at level 40 with 203 of defence isn't 120 + 9 in a form "
        .. "alone: " .. out .. " out of one, " .. moonkin .. " in one")
    expect(share == "360 %" and base == 129, "Thick Hide's armour isn't of the base its form raises: " .. tostring(base)
        .. ", raised by " .. share)
    -- the points of the defence alone, at its first rank: its words write the hundredths as they are meant (1.00), and say
    -- the same; with other words for it, the figure isn't known
    local seen = {}
    for _, words in ipairs({ "1 point d’armure par niveau et 1,00 par point de défense au-delà de cinq fois votre niveau",
        "2 points d’armure par niveau et 1,50 par point de défense au-delà de cinq fois votre niveau" }) do
        learn(16929, 1, 3, "Peau épaisse")
        F.talents[1].says = words
        take(MOONKIN)
        F.Fire("PLAYER_TALENT_UPDATE")
        seen[#seen + 1] = given("ARMOR", "Peau")
        for _, e in ipairs(Stats.SourcesOf(stat("ARMOR"), true)) do
            seen[#seen] = seen[#seen] .. (tostring(e.name):find("Peau", 1, true) and e.unsure and " ?" or "")
        end
    end
    take(nil)
    expect(table.concat(seen, ", ") == "43, 0 ?", "Thick Hide's first rank isn't 40 + 3, its words saying the same, or is "
        .. "said though they say another: " .. table.concat(seen, ", "))
end
do
    -- Predatory Strikes 2/3: the level's whole attack power, in a form alone, cut to a whole (3/3 at level 33: 49)
    learn(16972, 2, 3, "Frappes de prédateur")
    local out = given("ATTACK_AP", "Frappes")
    take(CAT)
    local cat = given("ATTACK_AP", "Frappes")
    learn(16972, 3, 3, "Frappes de prédateur")
    UnitLevel = function(unit)
        return unit == "target" and F.target or 33
    end
    F.Fire("PLAYER_LEVEL_UP", 33)
    local odd = given("ATTACK_AP", "Frappes")
    take(nil)
    expect(out == "none" and cat == "40" and odd == "49",
        "Predatory Strikes isn't a percent of the level in a form alone: " .. out .. ", " .. cat .. ", " .. odd)
end
do
    -- Heart of the Wild 5/5: the intellect all the time, the stamina in a bear's form, the strength in the cat's
    learn(17003, 5, 5, "Cœur de fauve")
    local seen = {}
    for _, form in ipairs({ 0, CAT, 5, 8, MOONKIN }) do
        take(form > 0 and form or nil)
        seen[#seen + 1] = given("INTELLECT", "fauve") .. " " .. given("STAMINA", "fauve") .. " "
            .. given("STRENGTH", "fauve")
    end
    take(nil)
    expect(table.concat(seen, ", ") == "10 % none none, 10 % none 10 %, 10 % 20 % none, 10 % 20 % none, 10 % none none",
        "Heart of the Wild isn't by the form (out of any, cat, bear, dire bear, moonkin): " .. table.concat(seen, ", "))
end
UnitLevel, UnitDefenseSkill = unitLevel, defence
F.Fire("PLAYER_LEVEL_UP", 20)

-- Hack and Slash 5/5: critical strike with a dagger or a fist weapon in the main hand, armour ignored with a mace; with a
-- sword, neither
do
    local main, kind = F.itemIDs[16], F.items[990301]
    learn(13960, 5, 5, "Taillader et trancher")
    local seen = {}
    for _, subclass in ipairs({ 15, 13, 4, 7 }) do
        F.itemIDs[16], F.items[990301] = 990301, { class = 2, subclass = subclass }
        readAnew()
        seen[#seen + 1] = given("MELEE_CRIT", "Taillader") .. " " .. given("ARMORPEN", "Taillader")
    end
    F.itemIDs[16], F.items[990301] = main, kind
    readAnew()
    expect(table.concat(seen, ", ") == "5 none, 5 none, none 15 %, none none",
        "Hack and Slash isn't by the main hand's weapon (dagger, fist, mace, sword): " .. table.concat(seen, ", "))
end

-- A pet there: Demonic Knowledge 3/3, the spells' damage the level's whole; Focused Fire 2/2, +2 % of all damage
do
    local seen = {}
    for _, pet in ipairs({ false, true }) do
        F.pet = pet or nil
        learn(412732, 3, 3, "Connaissance démoniaque")
        F.Fire("UNIT_PET", "player")
        seen[#seen + 1] = given("SPELLPOWER_FIRE", "démoniaque")
        learn(1223755, 2, 2, "Feu focalisé")
        F.Fire("UNIT_PET", "player")
        seen[#seen + 1] = given("SPELLPOWER_FIRE", "focalisé")
    end
    F.pet = nil
    F.Fire("UNIT_PET", "player")
    learn()
    expect(table.concat(seen, ", ") == "none, none, " .. UnitLevel("player") .. ", 2 %",
        "a talent of one's pet isn't counted with one alone: " .. table.concat(seen, ", "))
end

-- A world buff's hidden spell, known of the character while its buff is there: out of a raid alone
do
    local hidden = 1304452
    expect(ns.EFFECT_NEEDS[hidden] == "r:0:0", "the Rallying Cry's hidden spell asks something else: "
        .. tostring(ns.EFFECT_NEEDS[hidden]))
    local out = Tried.Met(ns.EFFECT_NEEDS[hidden])
    F.instance = { "Cœur du Magma", "raid", 409, 186 }
    local raid = Tried.Met(ns.EFFECT_NEEDS[hidden])
    F.instance = { "Scholomance", "party", 289 }
    local dungeon = Tried.Met(ns.EFFECT_NEEDS[hidden])
    F.instance = nil
    expect(out and not raid and dungeon, "a world buff's bonus isn't left outside raids alone: " .. tostring(out) .. ", "
        .. tostring(raid) .. ", " .. tostring(dungeon))
end

-- What a kept state says of the weapons' skills and of the quiver, read back: the skill named on a card is the one it was
do
    F.items[2102] = { class = 11, subclass = 2, equip = "INVTYPE_BAG" }
    F.itemIDs[31] = 2102
    readAnew()
    local state = Stats.ReadState()
    F.itemIDs[31], F.items[2102] = nil, nil
    readAnew()
    local swords = state.skills[43]
    expect(swords and swords.rank == 120 and swords.modifier == 5 and swords.name == "Épées",
        "the main hand's skill isn't kept with a state: " .. tostring(swords and swords.rank))
    expect(tostring(state.quiver):find("item:2102", 1, true), "the quiver isn't kept with a state: "
        .. tostring(state.quiver))
end
UnitClass = unitClass
