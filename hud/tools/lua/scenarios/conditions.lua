-- What a bonus's own words ask, beside the data's amounts (Ikar 2026-12-15, of the wand's +13 % counted for every
-- school's spells: "any other mistake like that ? How did we missed it ?"): a talent one casts, a bonus of some zones,
-- of the off hand, of a ranged weapon's shots, of no pet, of a stance, counted there alone.
local F = FakeWoW
login()
local Tried = ns.StatsShared.Tried
local P = ns.Format.Percent
local function plain(text)
    return (tostring(text):gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", ""):gsub("|T.-|t%s*", ""):gsub("|A.-|a", "?"))
end
local STAT = {}
for _, s in ipairs(ns.Stats.LIST) do
    STAT[s.key] = s
end
local function value(key)
    return plain(STAT[key].value())
end
-- (the sources a line counts, by their names, one after the other)
local function sources(key)
    local s, names = STAT[key], {}
    for _, holder in ipairs(s.dual and { s.dual.share, s.dual.points } or { s }) do
        for _, e in ipairs((ns.Stats.SourcesOf(holder)) or {}) do
            names[#names + 1] = plain(e.name)
        end
    end
    return table.concat(names, ", ")
end
local function refresh(...)
    for _, event in ipairs({ ... }) do
        F.Fire(event, "player")
    end
    F.Fire("UNIT_AURA", "player")
    F.RunTimers()
end
local function learn(spell, rank, ranks, name)
    F.talents = spell and { { spell = spell, rank = rank or 1, ranks = ranks or 1 } } or {}
    if spell then
        F.spellNames[spell] = name
    end
    refresh("PLAYER_TALENT_UPDATE")
end
local function wear(slot, item, class, subclass)
    F.itemIDs[slot], F.items[item or 0] = item, item and { class = class, subclass = subclass } or nil
    F.Fire("PLAYER_EQUIPMENT_CHANGED", slot, item == nil)
    refresh()
end

-- A talent one casts: learnt, it is no bonus; cast, the game's aura is (Death Wish's +5 % of damage taken, Power
-- Infusion's +20 % of healing, Shadowform's +10 % of shadow damage). Mortal Strike's -50 % of healing is its victim's,
-- Bestial Wrath's +50 % of damage the pet's.
local KEYS = { "HEALTAKEN", "HEALDONE", "DAMAGETAKEN", "SPELLPOWER_SHADOW", "SPELLPOWER_FIRE" }
local none = {}
for _, key in ipairs(KEYS) do
    none[key] = value(key)
end
for spell, name in pairs({ [12294] = "Frappe mortelle", [12328] = "Souhait mortel", [10060] = "Infusion de puissance",
    [15473] = "Forme d'Ombre", [19574] = "Courroux bestial" }) do
    learn(spell, 1, 1, name)
    for _, key in ipairs(KEYS) do
        expect(value(key) == none[key] and not sources(key):find(name, 1, true),
            name .. ", learnt and not cast, counts in " .. key .. ": " .. value(key) .. " / " .. sources(key))
    end
end
learn(15473, 1, 1, "Forme d'Ombre")
F.auras.HELPFUL[1] = { name = "Forme d'Ombre", spellId = 15473 }
refresh()
expect(value("SPELLPOWER_SHADOW"):find("+" .. P(0.1), 1, true) and value("SPELLPOWER_FIRE") == none.SPELLPOWER_FIRE,
    "Shadowform taken, its +10 % isn't the shadow's alone: " .. value("SPELLPOWER_SHADOW"))
F.auras.HELPFUL[1] = nil
learn()

-- An item's bonus in some zones alone (« in the Battle Ring and The Maul », -5 % of damage taken): not for being worn,
-- once the game has it on the character
ns.ITEM_SPELLS[990101] = "1317285"
wear(13, 990101, 4, 0)
expect(value("DAMAGETAKEN") == "0", "an item's bonus of some zones counts in all of them: " .. value("DAMAGETAKEN"))
F.auras.HELPFUL[1] = { name = "Maître de l’arène", spellId = 1317285 }
refresh()
expect(value("DAMAGETAKEN") == P(-0.05), "an item's bonus isn't counted in its zone: " .. value("DAMAGETAKEN"))
F.auras.HELPFUL[1] = nil
wear(13, nil)

-- A scope's chance to hit « with ranged weapons », a bow worn: the ranged line's, not the melee's nor the spells'
local main, mainItem = F.itemIDs[16], F.items[F.itemIDs[16] or 0]
ns.ITEM_SPELLS[990102] = "1301127"
wear(16, 990103, 2, 7)
wear(18, 990102, 2, 2)
local bow = "990102"
local function rows(key)
    local n = 0
    for _, e in ipairs((ns.Stats.SourcesOf(STAT[key])) or {}) do
        n = n + (e.slot == 18 and 1 or 0)
    end
    return n
end
expect(rows("RANGED_HIT") == 1 and rows("MELEE_HIT") == 0 and rows("SPELL_HIT") == 0,
    "a bow's hit with ranged weapons (" .. bow .. ") isn't the ranged line's alone: " .. rows("RANGED_HIT") .. ", "
    .. rows("MELEE_HIT") .. ", " .. rows("SPELL_HIT"))
-- « melee attacks » (the warrior's Cruelty): not the bow's; « all spells and attacks » (the paladin's Conviction), any
-- melee weapon in hand: the spells' too
learn(12320, 1, 5, "Cruauté")
expect(sources("MELEE_CRIT"):find("Cruauté", 1, true) and not sources("RANGED_CRIT"):find("Cruauté", 1, true),
    "Cruelty isn't the melee's alone: " .. sources("MELEE_CRIT") .. " / " .. sources("RANGED_CRIT"))
learn(20117, 1, 3, "Conviction")
expect(sources("MELEE_CRIT"):find("Conviction", 1, true) and sources("SPELL_CRIT"):find("Conviction", 1, true),
    "Conviction isn't the spells' and the melee's: " .. sources("MELEE_CRIT") .. " / " .. sources("SPELL_CRIT"))
-- the hunter's Ranged Weapon Specialization: none of the melee's damage, and one more rank tried raises the shots alone
learn(19507, 1, 5, "Spécialisation Armes à distance")
expect(not sources("PHYSICAL"):find("distance", 1, true),
    "a ranged weapon's talent is named among the melee's damage: " .. sources("PHYSICAL"))
local more = { talents = { { spell = 19507, rank = 2, ranks = 5, name = "Spécialisation Armes à distance" } } }
local blows, shots = Tried.Physical(more), Tried.Physical(more, true)
expect(blows == 1 and math.abs(shots - 1.02 / 1.01) < 1e-9,
    "one more rank of it tried changes the blows, or not the shots: " .. blows .. " / " .. shots)
wear(18, nil)

-- a mage's wand (12 - 22 arcane at 1,50) and Wand Specialization's +13 % (Ikar 2026-12-15: "why I don't see it in my
-- wand damage ?"): in its damage whether the game's figure holds it or not, once, kept in a fight, named on its card;
-- its next rank tried the share's change alone; another school's wand raised the same, not asked
do
    local ranged, lines18, arcane, frost = UnitRangedDamage, F.itemLines[18], DAMAGE_SCHOOL7, DAMAGE_SCHOOL5
    local WAND, name = "Dégâts (%s) : %s", "Spécialisation Baguette"
    DAMAGE_SCHOOL7, DAMAGE_SCHOOL5 = "Arcanes", "Givre"
    local function game(hits, pct)
        UnitRangedDamage = function()
            return 1.5, 11.9 * hits, 22.1 * hits, 0, 0, pct
        end
        refresh("UNIT_RANGEDDAMAGE")
    end
    local function card(key)
        local object = "KaLiHUD_Attr_" .. key
        ns.Hub.Object(object).OnEnter(ns.HubButtons.Get(object) or UIParent)
        local text = plain(table.concat((ns.StatCard.Lines()), "\n"))
        ns.Hub.Object(object).OnLeave()
        return text
    end
    F.itemLines[18] = { { WAND:format("Arcanes", "12 - 22"), "Vitesse 1,50" } }
    game(1, 1)
    wear(18, 990105, 2, 19)
    local bare, bareDps = value("WAND_DAMAGE"), value("WAND_DPS")
    learn(6057, 1, 2, name)
    local seen = {}
    for _, how in ipairs({ { 1, 1 }, { 1.13, 1.13 }, { 1.13, 1 }, { 1, 1.13 } }) do
        game(how[1], how[2])
        local said = card("WAND_DAMAGE")
        seen[#seen + 1] = value("WAND_DAMAGE") .. " / " .. value("WAND_DPS") .. " / "
            .. tostring(said:find(name, 1, true) ~= nil and said:find("+" .. ns.Format.PercentOf(13, 1), 1, true) ~= nil
                and said:find("12 - 22", 1, true) ~= nil)
    end
    expect(bare:find("11 - 23", 1, true) and bareDps:find(ns.Format.Decimal(17 / 1.5, 1), 1, true),
        "a wand with nothing that raises it isn't the game's figure: " .. bare .. " / " .. bareDps)
    for i, text in ipairs(seen) do
        expect(text:find("13 - 25", 1, true) and text:find(ns.Format.Decimal(17 * 1.13 / 1.5, 1), 1, true)
            and text:find("/ true", 1, true),
            "a wand's talent isn't in its damage once, by its name (the game's way " .. i .. "): " .. text)
    end
    expect(card("WAND_DPS"):find(name, 1, true), "a wand's talent isn't named on its damage a second's card: "
        .. card("WAND_DPS"))
    game(1, 1)
    local lockdown = InCombatLockdown
    InCombatLockdown = function()
        return true
    end
    local auras, talents = F.auras.HELPFUL, F.talents
    F.auras.HELPFUL, F.talents = {}, {}
    local fought = { Tried.Shots() }
    InCombatLockdown, F.auras.HELPFUL, F.talents = lockdown, auras, talents
    expect(math.abs(fought[2] - 11.9 * 1.13) < 1e-6 and math.abs(fought[6] - 1.13) < 1e-9,
        "a wand's talent leaves its damage in a fight: " .. tostring(fought[2]) .. " x " .. tostring(fought[6]))
    refresh()
    local function tried(what)
        Tried.would = what
        local low, _, _, _, _, pct, asked = Tried.Hand(18)
        Tried.would = nil
        return low, pct, asked
    end
    local low, pct, asked = tried({ talents = { { spell = 6057, rank = 2, ranks = 2, name = name } } })
    expect(math.abs(low - 11.9 * 1.25) < 1e-6 and math.abs(pct - 1.25) < 1e-9 and not asked,
        "a wand's talent's next rank tried isn't its +25 %: " .. tostring(low) .. " x " .. tostring(pct))
    F.items[990106] = { class = 2, subclass = 19, equip = "INVTYPE_RANGEDRIGHT" }
    local other = "|cff1eff00|Hitem:990106::::::::10:::::::|h[Baguette]|h|r"
    F.linkLines[other] = { { WAND:format("Givre", "30 - 50"), "Vitesse 1,80" } }
    low, pct, asked = tried({ links = { [18] = other } })
    expect(type(low) == "number" and math.abs(low - 29.9 * 1.13) < 0.2 and not asked,
        "another school's wand tried isn't raised by the talent, or asked: " .. tostring(low) .. " x "
        .. tostring(pct) .. ", " .. tostring(asked))
    learn()
    wear(18, nil)
    F.items[990106], F.linkLines[other] = nil, nil
    UnitRangedDamage, F.itemLines[18], DAMAGE_SCHOOL7, DAMAGE_SCHOOL5 = ranged, lines18, arcane, frost
    refresh("UNIT_RANGEDDAMAGE")
end

-- « off-hand attacks » (the warrior's Furious Precision): with a weapon in the off hand, not for the main hand's
learn(1323963, 1, 3, "Précision furieuse")
expect(not sources("MELEE_HIT"):find("furieuse", 1, true),
    "an off hand's talent counts with none: " .. sources("MELEE_HIT"))
local off, offItem = F.itemIDs[17], F.items[F.itemIDs[17] or 0]
wear(17, 990104, 2, 7)
expect(sources("MELEE_HIT"):find("furieuse", 1, true),
    "an off hand's talent isn't counted with one: " .. sources("MELEE_HIT"))
F.itemIDs[17], F.items[990104] = off, nil
F.items[off or 0] = offItem
F.itemIDs[16], F.items[990103] = main, nil
F.items[main or 0] = mainItem
F.Fire("PLAYER_EQUIPMENT_CHANGED", 16, false)

-- « while you do not have an active pet » (the hunter's Lone Wolf, +15 % of all damage): gone as the pet comes
learn(415370, 1, 1, "Loup solitaire")
expect(value("SPELLPOWER_FIRE"):find("+" .. P(0.15), 1, true),
    "Lone Wolf without a pet isn't +15 %: " .. value("SPELLPOWER_FIRE"))
F.pet = true
refresh("UNIT_PET")
expect(value("SPELLPOWER_FIRE") == none.SPELLPOWER_FIRE, "Lone Wolf counts with a pet: " .. value("SPELLPOWER_FIRE"))
F.pet = nil
refresh("UNIT_PET")

-- « while Rockbiter Weapon is not active » (the shaman's Spirit Weapons, -30 % of threat), as much more while it is
learn(16268, 1, 1, "Armes spirituelles")
expect(value("THREAT") == P(-0.3), "Spirit Weapons without Rockbiter isn't -30 % of threat: " .. value("THREAT"))
local rockbiter
for enchant, gives in pairs(ns.ENCHANTS) do
    rockbiter = gives == "s:16313" and enchant or rockbiter
end
F.weaponEnchants[0] = { { hasEnchant = true, enchantType = Enum.ItemEnchantType.Imbue, enchantID = rockbiter } }
refresh("WEAPON_ENCHANT_CHANGED")
expect(value("THREAT") == "+" .. P(0.3), "Spirit Weapons with Rockbiter isn't +30 % of threat: " .. value("THREAT"))
F.weaponEnchants[0] = nil
refresh("WEAPON_ENCHANT_CHANGED")
learn()

-- A stance's passive, known all the time: in its stance alone (Berserker's +10 % of damage taken)
F.known[7381] = true
F.Fire("SPELLS_CHANGED")
refresh()
expect(value("DAMAGETAKEN") == "0",
    "Berserker Stance's +10 % of damage taken counts out of it: " .. value("DAMAGETAKEN"))
F.form = 19
refresh("UPDATE_SHAPESHIFT_FORM")
expect(value("DAMAGETAKEN") == "+" .. P(0.1),
    "Berserker Stance's +10 % isn't counted in it: " .. value("DAMAGETAKEN"))
F.form, F.known[7381] = nil, nil
refresh("UPDATE_SHAPESHIFT_FORM", "SPELLS_CHANGED")

-- A consumable thrown at an enemy changes nothing of who throws it, tried on a card kept open; a scroll does
expect(ns.ITEM_USES[4388] == nil and ns.ITEM_USES[3012] ~= nil,
    "what is thrown at an enemy is tried on its user, or a scroll isn't: " .. tostring(ns.ITEM_USES[4388]) .. ", "
    .. tostring(ns.ITEM_USES[3012]))
