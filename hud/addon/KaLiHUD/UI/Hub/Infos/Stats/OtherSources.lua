-- KaLi HUD's attributes: the sources that aren't auras: enchantments, sets, talents, passive spells. Its head takes
-- what it uses of the files before it, in the TOC's order (Base.lua's Shared).
local _, ns = ...
local Shared = ns.StatsShared
local Infos, L, floor, max, min, Stats = Shared.Infos, Shared.L, Shared.floor, Shared.max, Shared.min, Shared.Stats
local G, speedRole, RATING_AURA, Tried = Shared.G, Shared.speedRole, Shared.RATING_AURA, Shared.Tried
local attribute, wornLink, iconed, spellIcon = Shared.attribute, Shared.wornLink, Shared.iconed, Shared.spellIcon
local levelPoints, fixedPoints, pointOf = Shared.levelPoints, Shared.fixedPoints, Shared.pointOf
local schoolsOf, wayOf, Words = Shared.schoolsOf, Shared.wayOf, Shared.Words

-- ---------- The sources that aren't auras (Ikar 2026-11-17: "Can we extend to include all sources?") ----------
-- Each from the game's own calls, what each gives from its data (Data/Effects.lua, hud/tools/make_effects.py): the
-- enchantments on the items, the sets' bonuses, the talents, the race's and the class's passive spells; and what the
-- value stands on before its changes, what the attributes give it, as the sheet's own tooltips work it out.

-- A spell's name as the game gives it.
local function spellName(spell)
    local name = C_Spell and ns.Call(C_Spell.GetSpellName, spell)
    return type(name) == "string" and name or ("#" .. tostring(spell))
end

-- An item's class, subclass and set, by its link (C_Item.GetItemInfo's 12th, 13th and 16th); nothing while the game
-- has it not.
local function itemKind(link)
    local get = C_Item and C_Item.GetItemInfo
    if type(get) ~= "function" then
        return nil
    end
    -- (kept for the pass, Tried.Kept)
    local kind = Tried.Kept("kinds", link, Tried.KindOf)
    if kind then
        return kind[1], kind[2], kind[3]
    end
end

-- Whether bit k of one of the game's masks is set.
local function hasBit(mask, k)
    return floor(mask / 2 ^ k) % 2 == 1
end

Tried.ItemKind = itemKind
function Tried.KindOf(link)
    local info = { pcall(C_Item.GetItemInfo, link) }
    return info[1] and { info[13], info[14], info[17] } or nil
end

-- The weapons' slots, Enum.WeaponSlot's (main hand, off hand, ranged) by the inventory's (INVSLOT_MAINHAND...).
local WEAPONS = { { 0, 16 }, { 1, 17 }, { 2, 18 } }
local MAIN_HAND = 16

-- Whether each of the needs a text of Data/Effects.lua's says is met now: an item of its kind in a weapon's slot or the
-- off hand (a weapon's specialisation, a shield's talent; one hand's alone by its inventory types, HAND_OF: the off
-- hand's Furious Precision, the main hand's Master of Arms), its form or none of those it leaves out (a druid's bear, a
-- warrior's stance), a form by its number less one in the masks (GetShapeshiftFormID); no pet (Lone Wolf) or one there
-- (Focused Fire); not in a raid instance (the world buffs), not in a battleground (« En selle »), outdoors (a set's
-- speed in a druid's forms); a skill at a rank (SET_NEEDS': the Bloodvine's three pieces, a tailor's of 300). One that
-- has « a » never is: its spell is on the character when the game has it among its auras, read as one (a talent one
-- casts, Mortal Strike, Death Wish, Shadowform; an item's bonus in some zones alone; Ikar 2026-12-15, "any other
-- mistake like that ?").
local HAND_OF = { [2097152] = 16, [4194304] = 17 }
-- (`hand`: the one slot a weapon counts in, for a value of that hand's blows alone)
function Tried.Met(needs, hand)
    for need in (needs or ""):gmatch("[^;]+") do
        local kind, a, b, c, d = need:match("^(%a):(%d+):(%d+):?(%d*):?(%d*)$")
        a, b, c, d = tonumber(a), tonumber(b), tonumber(c) or 0, tonumber(d) or 0
        if kind == "a" or kind == "p" and UnitExists("pet") or kind == "h" and not UnitExists("pet")
            or kind == "r" and select(2, ns.Plain(GetInstanceInfo())) == "raid"
            or kind == "b" and select(2, ns.Plain(GetInstanceInfo())) == "pvp" then
            return false
        elseif kind == "o" then
            -- (kept as it was asked: Tried.UnderTheSky, State.lua)
            Tried.outdoors = ns.Call(IsOutdoors)
            if Tried.outdoors == false then
                return false
            end
        elseif kind == "s" then
            local line = C_SkillInfo and ns.Plain(ns.Call(C_SkillInfo.GetSkillLineInfoByID, a))
            local rank = type(line) == "table" and ns.Plain(line.rank)
            if type(rank) ~= "number" or rank < b then
                return false
            end
        elseif kind == "i" then
            local found = false
            for _, w in ipairs(WEAPONS) do
                local link = wornLink(w[2])
                local class, subclass = itemKind(link or "")
                if link and class == a and (c == 0 or w[2] == HAND_OF[c]) and (not hand or a ~= 2 or w[2] == hand)
                    and (b == 0 or (type(subclass) == "number" and hasBit(b, subclass))) then
                    found = true
                end
            end
            if not found then
                return false
            end
        elseif kind == "f" then
            local form = ns.Call(GetShapeshiftFormID) or 0
            local function within(low, high)
                return form > 0 and (form <= 32 and hasBit(low, form - 1) or form > 32 and hasBit(high, form - 33))
            end
            if (a ~= 0 or b ~= 0) and not within(a, b) or within(c, d) then
                return false
            end
        end
    end
    return true
end
-- Whether a spell that isn't an aura the game applies counts now (EFFECT_NEEDS), and one of its effects alone by its
-- own needs (PART_NEEDS: a talent's that gives another thing with each weapon, in each form).
local function needsMet(spell)
    return Tried.Met(ns.EFFECT_NEEDS and ns.EFFECT_NEEDS[spell])
end
-- Whether what a consumable would put on counts here: it would be an aura, whatever its spell asks to count without
-- one; but a raid leaves nothing of a world buff's hidden spells (those of « Parchemin d'apprenti de puissance
-- accablante »), as of one had.
function Tried.UseMet(spell)
    local needs = ns.EFFECT_NEEDS and ns.EFFECT_NEEDS[spell]
    return not (needs and needs:find("^r")) or Tried.Met(needs)
end
-- Whether a set's bonuses count for who wears it, its pieces aside (SET_NEEDS: four ask a trade's skill of 300).
function Tried.SetMet(set)
    return Tried.Met(ns.SET_NEEDS and ns.SET_NEEDS[set])
end
function Tried.PartNeeds(spell, index)
    local parts = ns.PART_NEEDS and ns.PART_NEEDS[spell]
    return parts and parts[index]
end

-- The attacks a spell counts for (its effect `index`'s, for one with needs of its own) by the weapon it needs: "r" a
-- ranged weapon's shots (bows 2, guns 3, thrown 16, crossbows 18, wands 19), worn all the time and no spell cast with
-- it; "m" a melee weapon's blows, "ms" where any of them will do (the paladin's Conviction, « all spells and attacks
-- »); false for any. The mage's and the priest's Wand Specialization, the hunter's Ranged Weapon Specialization: on
-- every school in the data, their texts « with Wands », « with ranged weapons » (Ikar 2026-12-15: "I see +13% damage
-- to all school spells, why ?"); a scope's chance to hit, the same on the melee's. The game says each weapon's own
-- (GetHitModifier, GetRangedHitModifier). Known once for each text of needs.
local RANGED_KINDS, ANY_MELEE = { 2, 3, 16, 18, 19 }, 173555
local attacksOf = {}
function Tried.AttacksOf(spell, index)
    local needs = index and Tried.PartNeeds(spell, index) or ns.EFFECT_NEEDS and ns.EFFECT_NEEDS[spell] or ""
    local v = attacksOf[needs]
    if v == nil then
        v = false
        local all = tonumber(needs:match("^i:2:(%d+)")) or 0
        local melee = all
        for _, kind in ipairs(RANGED_KINDS) do
            melee = hasBit(all, kind) and melee - 2 ^ kind or melee
        end
        if all > 0 and melee == 0 then
            v = "r"
        elseif all > 0 and melee == all then
            v = all == ANY_MELEE and "ms" or "m"
        end
        attacksOf[needs] = v
    end
    return v
end
-- Whether a spell (or one of its effects) counts for a kind of attack ("m", "r", "s").
function Tried.CountsFor(spell, channel, index)
    local v = Tried.AttacksOf(spell, index)
    return not v or v:find(channel, 1, true) ~= nil
end

-- A talent's figure for one of its spell's effects at its rank (Data/Effects.lua's TALENT_POINTS, the trait's own
-- curve: set, or the spell's points multiplied), and how it is meant (Tried.Meant); the spell's own points for a
-- talent of one rank without one; nil else.
local function talentPoint(spell, rank, ranks, index, fixed)
    local points = ns.TALENT_POINTS and ns.TALENT_POINTS[spell]
    for part in (points or ""):gmatch("[^;]+") do
        local i, operation, values = part:match("^(%d+):(%d+):(.+)$")
        if tonumber(i) == index then
            local list = {}
            for v in values:gmatch("[^,]+") do
                list[#list + 1] = tonumber(v)
            end
            local v = list[min(max(rank, 1), #list)]
            if operation == "1" then
                local own = fixedPoints(fixed)
                return own and v and own * v
            end
            return v, operation
        end
    end
    if ranks <= 1 then
        return fixedPoints(fixed)
    end
end

-- What a scripted talent's figure comes to now, by what its words say of it (TALENT_POINTS' ways past the game's own,
-- make_effects.py's HOW): "2" a percent of the level, cut to a whole as the server's (Predatory Strikes' attack power),
-- "3" so much a level, "4" a hundredth of it a point of defence past five a level (Thick Hide's armour); as it is else.
function Tried.Meant(v, how)
    local level = UnitLevel("player") or 0
    if v == nil then
        return nil
    elseif how == "2" then
        return floor(v * level / 100)
    elseif how == "3" then
        return v * level
    elseif how == "4" then
        local defense = Tried.Defense()
        return defense and v / 100 * max(0, defense - level * 5)
    end
    return v
end

-- A learned talent's value at its rank: the data's figure (talentPoint) held against the game's own words for it
-- (Words.lua), then what it comes to (Tried.Meant). Where they state another: theirs, for a talent of one effect whose
-- words state one figure; else unknown, the mark in its place rather than a figure the game doesn't give.
local function talentValue(talent, index, fixed)
    local v, how = talentPoint(talent.spell, talent.rank, talent.ranks, index, fixed)
    -- (the words write the hundredths as they are meant: « 1.00 base Armor for each point »)
    local written = how == "4" and 100 or 1
    local p = Tried.EffectsOf(talent.spell)
    v = v and Words.Held(v / written, Words.OfTalent(talent), p and #p == 1)
    return Tried.Meant(v and v * written, how)
end

-- The spell's own points as the game's data has them, for a source the game gives none of (a set's, an enchantment's,
-- an item's, a passive spell's, what would be drunk), held against its description the same way; not one whose words
-- never stated it, or otherwise than it is written (Data/Effects.lua's UNSTATED). And why one is unknown.
local function ownPoints(_, _, _, _, fixed, _, spell)
    local v = fixedPoints(fixed)
    if not v or v == 0 or not spell or ns.UNSTATED and ns.UNSTATED[spell] then
        return v
    end
    local held = Words.Held(v, Words.OfSpell(spell), Tried.EffectsOf(spell).alone, fixed:find("@", 1, true))
    Words.Note(spell, v, held)
    return held, L.STAT_WHY_WORDS
end

-- The talents that raise an enchantment's spell's points by a share (Data/Effects.lua's SPELL_SHARES: Elemental Weapons
-- on Rockbiter), or add to a stealth's (STEALTH_ADDS: Feral Instinct on Prowl), read with those whose own spell changes
-- a value: their part is named where the enchantment's or the stealth's is (Tried.AddShares, Tried.AddStealth).
Tried.RAISERS = {}
for _, spells in ipairs({ ns.SPELL_SHARES or Tried.NONE, ns.STEALTH_ADDS or Tried.NONE }) do
    for _, text in pairs(spells) do
        for raiser in text:gmatch("(%d+):[^;]+") do
            Tried.RAISERS[tonumber(raiser)] = true
        end
    end
end

-- The character's talents whose spell changes one of the sheet's values, { spell, rank, ranks, name }: Forever's
-- talents are trait nodes (Blizzard_PlayerSpells' Camelot ClassTalents), read as its talent frame reads them, the
-- active configuration's trees, each node's active rank and entry, its definition's spell. Read once, again when they
-- change; with them all those taken (`takenList`), the data knowing nothing of some (Measure.lua's: what the game does
-- as one comes).
local talentList, takenList
local function talents()
    if Tried.would and Tried.would.talents then
        return Tried.would.talents
    end
    if talentList then
        return talentList
    end
    local config = C_ClassTalents and ns.Call(C_ClassTalents.GetActiveConfigID)
    if not config and C_SpecializationInfo then
        local group = ns.Call(C_SpecializationInfo.GetActiveSpecGroup)
        config = group and ns.Call(C_SpecializationInfo.GetCombatConfigIDForSpecGroup, group)
    end
    local info = config and C_Traits and ns.Call(C_Traits.GetConfigInfo, config)
    if type(info) ~= "table" then
        -- (none to read yet: the same empty list each time, nothing made)
        return Tried.NONE
    end
    local list, taken = {}, {}
    for _, tree in ipairs(type(info.treeIDs) == "table" and info.treeIDs or {}) do
        local nodes = ns.Call(C_Traits.GetTreeNodes, tree)
        for _, node in ipairs(type(nodes) == "table" and nodes or {}) do
            local n = ns.Call(C_Traits.GetNodeInfo, config, node)
            local rank = type(n) == "table" and tonumber(n.activeRank) or 0
            local entryID = rank > 0 and type(n.activeEntry) == "table" and n.activeEntry.entryID
            local entry = entryID and ns.Call(C_Traits.GetEntryInfo, config, entryID)
            local definition = type(entry) == "table" and entry.definitionID
                and ns.Call(C_Traits.GetDefinitionInfo, entry.definitionID)
            local spell = type(definition) == "table" and definition.spellID
            if spell then
                local talent = { spell = spell, rank = rank, ranks = tonumber(n.maxRanks) or rank, entryID = entryID,
                    name = type(definition.overrideName) == "string" and definition.overrideName ~= ""
                        and definition.overrideName or spellName(spell) }
                taken[#taken + 1] = talent
                if ns.EFFECTS[spell] or Tried.RAISERS[spell] then
                    list[#list + 1] = talent
                end
            end
        end
    end
    talentList, takenList = list, taken
    return list
end
function Tried.Taken()
    talents()
    return takenList or Tried.NONE
end

-- The race's and the class's passive spells the character knows (Data/Effects.lua's PASSIVES), read once, again when
-- its spells change.
local knownList
local function knownPassives()
    if knownList then
        return knownList
    end
    local isKnown = C_SpellBook and C_SpellBook.IsSpellKnown
    if type(isKnown) ~= "function" then
        return {}
    end
    local list = {}
    for _, spell in ipairs(ns.PASSIVES or {}) do
        if ns.Call(isKnown, spell) == true then
            list[#list + 1] = spell
        end
    end
    knownList = list
    return list
end
for _, event in ipairs({ "TRAIT_CONFIG_UPDATED", "TRAIT_NODE_CHANGED", "PLAYER_TALENT_UPDATE",
    "ACTIVE_TALENT_GROUP_CHANGED", "CHARACTER_POINTS_CHANGED" }) do
    ns.On(event, function()
        talentList, takenList, knownList = nil, nil, nil
    end)
end
-- The stealth the character can take (Data/Effects.lua's STEALTHS: a rogue's, a druid's; no night elf's, Ikar
-- 2026-12-30: "no need for night elves."), of the ranks it knows the one that gives the most: what its whole stealth
-- stands on while none is on (the same day: "why can't we just show total camo level ?"); false for none. Read again
-- when its spells change.
local stealth
function Tried.Stealth()
    if stealth ~= nil then
        return stealth
    end
    local isKnown = C_SpellBook and C_SpellBook.IsSpellKnown
    if type(isKnown) ~= "function" then
        return false
    end
    local best, most = false, nil
    for _, spell in ipairs(ns.STEALTHS or Tried.NONE) do
        for _, e in ipairs(ns.Call(isKnown, spell) == true and Tried.EffectsOf(spell) or Tried.NONE) do
            local v = e[1] == Tried.STEALTH and fixedPoints(e[5])
            if v and (not most or v > most) then
                best, most = spell, v
            end
        end
    end
    stealth = best
    return best
end
-- The spells changed (one learnt or unlearnt; the game's event for others too, a form's, an icon's): the passives read
-- again and compared, the tallies let go only where they are others. (Each of its events had let them go, every
-- line's sources read again.) The talents have their own events, above.
function Tried.SamePassives(list)
    local isKnown = C_SpellBook and C_SpellBook.IsSpellKnown
    if type(isKnown) ~= "function" then
        return #list == 0
    end
    local n = 0
    for _, spell in ipairs(ns.PASSIVES or Tried.NONE) do
        if ns.Call(isKnown, spell) == true then
            n = n + 1
            if list[n] ~= spell then
                return false
            end
        end
    end
    return n == #list
end
ns.On("SPELLS_CHANGED", function()
    local had = stealth
    stealth = nil
    local same = had == nil or Tried.Stealth() == had
    if knownList and Tried.SamePassives(knownList) and same then
        return
    end
    knownList = nil
    Tried.Changed()
    -- (the stealth's line comes with the first one learnt, its figure with each: no event of the sheet's says it)
    if not same then
        Tried.Watch()
        Shared.reread()
    end
end)

-- One spell's share of the value, as a source named `name`: each of its effects that changes it (Data/Effects.lua),
-- valued by valueOf(count, auras, index, place, fixed) (an aura's points, a talent's rank, the data's own), into the
-- tally t (sourcesOf's). Nothing when none of its effects changes the value. Into the row `into` when there's one (an
-- item's own spell, on the item's row); a new source is of the kind and the slot the tally is at (the gear's, a
-- set's: sourceRows groups them).
-- A name as plain text: no colour, no icon, for a sentence that names it.
local function nameOf(text)
    return (tostring(text):gsub("|T.-|t%s*", ""):gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", ""))
end

-- A spell's effects as Data/Effects.lua writes them, read once (the profile of 2026-11-26: each reading of a value's
-- sources parsed every spell met again, aura, talent, passive and item alike): its effects' count, its auras' count,
-- each effect { aura, misc, effect index, place among its auras, its points as written }, whether they are all it has
-- and of one figure (`alone`: the one its words say is theirs); false for none. Those it has in an instance of this
-- difficulty, where they are others (IN_DIFFICULTY: the healing taken of Gehennas' Curse, -100 % for a raid of forty
-- where it is -75; Tried.NewWorld).
function Tried.EffectsOf(spell)
    local p = Tried.parsed[spell]
    if p == nil then
        p = false
        local here = ns.IN_DIFFICULTY and ns.IN_DIFFICULTY[(Tried.difficulty or 0) .. ":" .. spell]
        local count, auras, effects = (here or ns.EFFECTS and ns.EFFECTS[spell] or ""):match("^(%d+),(%d+);(.+)$")
        if effects then
            p = { count = tonumber(count), auras = tonumber(auras), alone = true }
            for kind, misc, index, place, fixed in effects:gmatch("(%d+):(%-?%d+):(%d+):(%d+):([^;]*)") do
                p[#p + 1] = { tonumber(kind), tonumber(misc), tonumber(index), tonumber(place), fixed }
                p.alone = p.alone and fixed == p[1][5]
            end
            p.alone = p.alone and #p == p.count
        end
        Tried.parsed[spell] = p
    end
    return p
end

-- The hidden spell a script of the server's gives a visible buff's effects by (Data/Effects.lua's SCRIPTED: the world
-- buffs, Tiger's Fury, whose own effects say a figure and nothing of what it changes), read once: { spell, count and
-- auras the visible one's, [the hidden one's effect index] = { the visible one's index, its place among its auras } };
-- false for none. (Rallying Cry of the Dragonslayer, the probe of 2026-11-28: 10 % of critical strike, 140 attack power
-- and 80 spell power on the sheet, and no line of the cards had named it.)
Tried.scripts = {}
function Tried.ScriptOf(spell)
    local s = Tried.scripts[spell]
    if s == nil then
        s = false
        local hidden, count, auras, parts = (ns.SCRIPTED and ns.SCRIPTED[spell] or ""):match(
            "^(%d+);(%d+),(%d+);(.+)$")
        if hidden then
            s = { spell = tonumber(hidden), count = tonumber(count), auras = tonumber(auras) }
            for index, of, place in parts:gmatch("(%d+):(%d+):(%d+)") do
                s[tonumber(index)] = { tonumber(of), tonumber(place) }
            end
        end
        Tried.scripts[spell] = s
    end
    return s
end

-- Whether one of a spell's effects can change the value read (`t`, sourcesOf's: its spec and its kind of attack),
-- known once for each: most spells met change none of it, and nothing of them is made then (their row's name, its
-- tooltip, the function of their points). Kept on the spec, by kind of attack, in instances of one difficulty.
function Tried.Touches(t, spell)
    local spec = t.spec
    local byChannel = spec.touchedIn == Tried.difficulty and spec.touched
    if not byChannel then
        byChannel = {}
        spec.touched, spec.touchedIn = byChannel, Tried.difficulty
    end
    local channel = t.channel or ""
    local known = byChannel[channel]
    if not known then
        known = {}
        byChannel[channel] = known
    end
    local v = known[spell]
    if v == nil then
        v = false
        local p = Tried.EffectsOf(spell)
        for i = 1, p and #p or 0 do
            local kind = p[i][1]
            if kind == RATING_AURA and spec.rating or wayOf(spec, kind, t.channel) then
                v = true
                break
            end
        end
        known[spell] = v
    end
    return v
end

-- `why`: what a figure missing asks, with the source's name in it (L.STAT_WHY_CASTER unless given). `name` the row's,
-- or what makes it, asked once one of the spell's effects changes the value (most change none of it: their names, an
-- icon and a game's call each, made for nothing): name(t, spell); valueOf(count, auras, index, place, fixed, t, spell),
-- and why where it is unknown, if it isn't `why`. What
-- the tally is at (t.aura, t.part, t.talent: the aura, a camp's part of it, the talent) read there, no function made
-- for each source met (the profile of 2026-11-27: two for each aura and talent that touched the value, a hover's
-- hundred readings).
function Tried.AuraName(t)
    return iconed(ns.Plain(t.aura.icon), ns.Plain(t.aura.name) or "?")
end
function Tried.AuraValue(count, auras, index, place, fixed, t)
    return pointOf(t.aura, count, auras, index, place, fixed)
end
function Tried.PartValue(count, auras, index, place, fixed, t)
    return t.part.points[index] or ownPoints(count, auras, index, place, fixed)
end
-- (a scripted buff's: its hidden spell's effects, their points the visible one's own)
function Tried.ScriptValue(_, _, index, _, fixed, t)
    local script = t.script
    return pointOf(t.aura, script.count, script.auras, script[index][1], script[index][2], fixed)
end
function Tried.TalentName(t)
    local talent = t.talent
    return iconed(spellIcon(talent.spell), talent.name) .. " ("
        .. string.format(G("TOOLTIP_TALENT_RANK", "Rank %d/%d"), talent.rank, talent.ranks) .. ")"
end
-- (the shaman's Spirit Weapons, 16268: its threat lowered « while Rockbiter Weapon is not active », raised as much
-- while it is, which the data says in no field: Rockbiter's spells those Elemental Weapons raises, SPELL_SHARES)
local SPIRIT_WEAPONS = 16268
function Tried.Rockbiter()
    for _, w in ipairs(WEAPONS) do
        local enchants = C_Item and ns.Call(C_Item.GetWeaponEnchantInfo, w[1])
        for _, e in pairs(type(enchants) == "table" and enchants or Tried.NONE) do
            local gives = type(e) == "table" and e.hasEnchant and e.enchantID and ns.ENCHANTS
                and ns.ENCHANTS[e.enchantID]
            for spell in (gives or ""):gmatch("s:(%d+)") do
                if ns.SPELL_SHARES and ns.SPELL_SHARES[tonumber(spell)] then
                    return true
                end
            end
        end
    end
    return false
end
function Tried.TalentValue(_, _, index, _, fixed, t)
    local v = talentValue(t.talent, index, fixed)
    return v and t.talent.spell == SPIRIT_WEAPONS and Tried.Rockbiter() and -v or v
end
-- (the ability's own: said to be one, with its rank once the game has loaded it, its name being the line's too,
-- « Camouflage 100 »; Ikar 2026-12-30: "camouflage give 100 is a bit misleading, what is this camoufflage ?". Its
-- points as the data has them, its words saying nothing of them)
function Tried.AbilityName(_, spell)
    local name, rank = spellName(spell), C_Spell and ns.Plain(ns.Call(C_Spell.GetSpellSubtext, spell))
    if type(rank) == "string" and rank ~= "" then
        name = name .. " (" .. rank .. ")"
    end
    return iconed(spellIcon(spell), string.format(L.STAT_ABILITY, name))
end
function Tried.DataPoints(_, _, _, _, fixed)
    return fixedPoints(fixed)
end
-- (a hidden half's, the name and the icon the spellbook shows, Data/Effects.lua's PASSIVE_OF: « Rapidité (passif)
-- (Passif) » with Shadowmeld's icon till 2026-12-30; the class's, for one the game names for itself alone, in no
-- language: « Rogue Passive (DND) »)
function Tried.ShownSpell(spell)
    return ns.PASSIVE_OF and ns.PASSIVE_OF[spell] or spell
end
function Tried.PassiveName(_, spell)
    local shown, passive = Tried.ShownSpell(spell), " " .. G("PASSIVE_PARENS", "(Passive)")
    local name = spellName(shown)
    if name:find("(DND)", 1, true) then
        return (UnitClass("player") or name) .. passive
    end
    return iconed(spellIcon(shown), name) .. passive
end
-- A row's tooltip, made with its row: the buff's own with its time left (a camp's items' the camp's buff's, which
-- names them all), the talent's at its rank as the talents' frame shows it, the item in the slot read, else the
-- spell's own.
function Tried.TipFor(t, spell)
    if t.aura then
        return { aura = ns.Plain(t.aura.auraInstanceID), spell = ns.Plain(t.aura.spellId) }
    elseif t.talent then
        return { trait = t.talent.entryID, rank = t.talent.rank, spell = t.talent.spell }
    elseif t.slot then
        return { slot = t.slot, spell = spell }
    end
    return { spell = spell }
end
-- The spells of the auras as kept (Tried.Auras), met already by a tally that reads them all: one set while they
-- stand, each tally's `seen` falling back on it, what it meets beside its own (the profile of 2026-11-27: each wrote
-- every aura's spell anew, 127 KB a hover).
function Tried.SeenOf(auras)
    local kept = Tried.seenOf
    if not kept or kept.list ~= auras then
        local set = {}
        for _, aura in ipairs(auras) do
            local spell = ns.Plain(aura.spellId)
            if spell then
                set[spell] = true
            end
        end
        kept = { list = auras, meta = { __index = set } }
        Tried.seenOf = kept
    end
    return kept.meta
end
local function addSpell(t, spell, name, valueOf, into, why)
    local spec = t.spec
    local p = Tried.EffectsOf(spell)
    if not p then
        return
    end
    local entry = into
    for i = 1, #p do
        local e = p[i]
        local kind, misc, index, place, fixed = e[1], e[2], e[3], e[4], e[5]
        local way, scale = wayOf(spec, kind, t.channel), 1
        if kind == RATING_AURA then
            -- a rating: the value's own among those its mask names, worth what an item's is
            local rating = spec.rating and spec.rating(t.channel)
            way, scale = rating and hasBit(misc, rating - 1) and "flat" or nil, t.perPoint
        elseif way and spec.misc and not spec.misc(misc, kind, spell) then
            way = nil
        end
        -- (a ranged weapon's or a melee one's own, on the other's attacks or the spells': none of them)
        if way and spec.channel and not Tried.CountsFor(spell, t.channel, index) then
            way = nil
        end
        -- (of the main hand's blows alone, the weapon it asks in the off hand)
        if way and spec.mainHand and t.channel == "m" and not (t.aura or t.use)
            and not Tried.Met(ns.EFFECT_NEEDS and ns.EFFECT_NEEDS[spell], MAIN_HAND) then
            way = nil
        end
        -- (the stealth itself, of who has it by class alone: an elf's or an item's leaves the line its changes)
        if way and spec.stands == kind and not Tried.Stealth() then
            way = nil
        end
        -- (an effect with needs of its own, in this form or with this weapon alone; an aura's the game's to say)
        local needs = way and not (t.aura or t.use) and Tried.PartNeeds(spell, index)
        if needs and not Tried.Met(needs) then
            way = nil
        end
        -- a speed's kind of how the character moves now alone (speedRole: running, mounted, swimming)
        if way and spec.speed and not speedRole(kind, t.mode) then
            way = nil
        end
        local v, asks
        if way then
            v, asks = valueOf(p.count, p.auras, index, place, fixed, t, spell)
        end
        if v and scale == nil then
            -- a rating the game says nothing of now (ratingShare): what it gives unknown
            v, asks = nil, L.STAT_WHY_RATING
        elseif v then
            -- (of points alone: a share of the armour ignored is said as it is, Serrated Blades' 9 %, red and « -9 % »
            -- till 2026-12-16)
            v = v * scale * (spec.negate and way == "flat" and -1 or 1)
            if spec.slows and v < 0 and kind ~= RATING_AURA then
                -- (a time so much longer, as the haste left of it: SOURCES.HASTE)
                v = 100 / (1 - v / 100) - 100
            end
        end
        -- a share of an attribute, as points: what it gives now (Spiritual Guidance, a share of the spirit)
        local ofStat = way == "ofStat"
        if ofStat then
            local a = attribute(misc + 1)
            v, way = v and a and a * v / 100, "flat"
        end
        -- an effect worth 0 changes nothing, and is no source (the data's 0 a placeholder, Berserker Stance's attack
        -- power: it had been read as a figure missing, a question mark and nothing left said; the audit of
        -- 2026-11-19, Ikar: "other suspicious sources of unknown ?")
        if way and v ~= 0 then
            -- (what its row shows on hover on a card kept open, StatCard.lua's: the aura's or the talent's the caller
            -- is at, else the item in the slot read, else the spell's own: Tried.TipFor)
            entry = entry or { name = type(name) == "function" and name(t, spell) or name, kind = t.kind,
                slot = t.slot, tip = Tried.TipFor(t, spell), key = t.key }
            -- (the schools of a flat change alone: a share's misc is none, Blood Fury's)
            if (spec.schools or spec.schoolKinds and spec.schoolKinds[kind]) and not entry.schools and way == "flat"
                and not ofStat then
                entry.schools = schoolsOf(misc)
                entry.name = entry.schools and (entry.name .. " (" .. entry.schools .. ")") or entry.name
            end
            if v == nil then
                -- one of its effects without an amount: what the others come to isn't the whole of it, and the row
                -- says why (Ikar 2026-11-19: "the description should give an answer")
                t.open, entry.unsure = true, true
                entry.why = entry.why or string.format(asks or why or L.STAT_WHY_CASTER, nameOf(entry.name))
            elseif way == "flat" or way == "base" then
                entry.points = (entry.points or 0) + v
                t.flat = t.flat + v
                if spec.stands == kind and not t.talent then
                    -- (what the whole stands on, no change of it: the stealth itself; Tried.AddStealth)
                    entry.base, entry.stands, t.hidden = true, true, { entry = entry, spell = spell }
                end
                if t.rated and kind == RATING_AURA then
                    t.rated = t.rated + v
                elseif t.product then
                    t.product = t.product * (1 + v / 100)
                end
                if way == "base" then
                    -- (raised with the items' own by the shares of them: sourcesOf)
                    t.basePoints = t.basePoints + v
                end
                if ofStat then
                    -- (what such shares come to, which the game may count in its base: sourcesOf)
                    entry.ofStat, t.ofStat = true, (t.ofStat or 0) + v
                end
                if spec.speed then
                    -- (each kind's, for the strongest of it: speedOf)
                    entry.speeds = entry.speeds or {}
                    entry.speeds[kind] = (entry.speeds[kind] or 0) + v
                end
            elseif way == "keep" then
                -- a share of the regeneration kept while casting, or in a fight: of the figure in that state alone,
                -- not of the one tallied here (Stats.RegenTable)
                entry.keep = (entry.keep or 0) + v / 100
            else
                entry.share = (entry.share or 0) + v / 100
                -- (no share takes more than all of it: a debuff's stacks past -100 %)
                local left = max(0, 1 + v / 100)
                if way == "share" then
                    t.whole = t.whole * left
                    t.shares[#t.shares + 1] = entry
                elseif way == "baseShare" then
                    -- (multiplied, as the original's servers do; what it comes to once the base is known:
                    -- Tried.BaseWorths)
                    t.ofBase = (1 + t.ofBase) * left - 1
                    entry.baseShare = (1 + (entry.baseShare or 0)) * left - 1
                else
                    t.open = true
                end
            end
        end
    end
    if entry and not into then
        t.list[#t.list + 1] = entry
    end
end

-- The hidden auras an aura's own tooltip names (Data/Effects.lua's HIDDEN_PARTS): the camp's benefits, which the game
-- gives no addon (GetPlayerAuraBySpellID gives nothing of them, Ikar's fish bowl's included) but writes a line of in
-- « Avantages du camp »'s tooltip for each the character has (Ikar 2026-11-22: "we see it in avantages de feux de
-- camps"; its tooltip read « Bocal à poisson : augmentation de toutes les caractéristiques de 8 %. »). A line that
-- starts with one's words in the client's language names it: { spell, name (the item's, before the colon), points
-- (by effect index: the line's figures, the aura's own, which can be less than the data's, Ikar's incense candle at
-- level 26, 2026-11-22), every (the seconds between two gains of mana it gives by itself: the mana well's) }. nil for
-- an aura without any, and where its tooltip's text is secret (a fight): what they give is « Autres » then, as in a
-- language the data hasn't. `from` another such table than HIDDEN_PARTS (XP_PARTS, the XP bar's); a line's words
-- anywhere in it (a meal's experience follows its attribute's sentence).
function Stats.HiddenParts(aura, from)
    from = from or ns.HIDDEN_PARTS
    local parts = from and from[ns.Plain(aura.spellId)]
    local instance = parts and ns.Plain(aura.auraInstanceID)
    local data = instance and C_TooltipInfo
        and ns.Plain(ns.Call(C_TooltipInfo.GetUnitBuffByAuraInstanceID, "player", instance))
    local lines = type(data) == "table" and ns.Plain(data.lines)
    if type(lines) ~= "table" then
        return nil
    end
    local language, found = ns.LOCALE == "enGB" and "enUS" or ns.LOCALE, {}
    for _, line in ipairs(lines) do
        line = ns.Plain(line)
        local text = type(line) == "table" and ns.Plain(line.leftText)
        -- (the aura's text is one line of its tooltip, its own lines in it, "\r\n" between them in the game's data)
        for said in (type(text) == "string" and text or ""):gmatch("[^\r\n]+") do
            for _, part in ipairs(parts) do
                local start = part[language]
                local at = start and said:find(start, 1, true)
                if at then
                    local figures, points = {}, {}
                    for figure in said:sub(at + #start):gmatch("%d+[.,]?%d*") do
                        figures[#figures + 1] = tonumber((figure:gsub(",", ".")))
                    end
                    for i, n in ipairs(part.w or {}) do
                        points[i - 1] = figures[n]
                    end
                    found[#found + 1] = { spell = part[1], points = points, every = part.every,
                        name = (start:gsub("\194\160", " ")):match("^(.-)%s*:") or start }
                end
            end
        end
    end
    return found
end

-- What a talent adds to an enchantment's spell by raising its points by a share (Data/Effects.lua's SPELL_SHARES:
-- Elemental Weapons on Rockbiter, 7, 13 and 20 %; Ikar 2026-11-28: "Check talents. Some raise rockbitter values."):
-- a row of its own, the talent's at its rank, after the enchantment's. The share is of the points before they are cut
-- to a whole, as the server counts them (the probe in play: Rockbiter's 161.4 at level 28, by 1.2 193.68, the game's
-- 193; at 29 169.5, 203.4, 203), the row the rest. The talent's own effects change nothing, and it is no row else.
function Tried.AddShares(t, spell)
    local text = ns.SPELL_SHARES and ns.SPELL_SHARES[spell]
    if not text then
        return
    end
    for raiser, raised, own in text:gmatch("(%d+):([^:;]+):(%d+)") do
        raiser, own = tonumber(raiser), tonumber(own)
        for _, talent in ipairs(talents()) do
            local share = talent.spell == raiser and not t.seen[raiser]
                and talentPoint(raiser, talent.rank, talent.ranks, own)
            if type(share) == "number" and share ~= 0 then
                local kind = t.kind
                t.talent, t.kind = talent, nil
                addSpell(t, spell, Tried.TalentName, function(_, _, index, _, fixed)
                    if raised ~= "*" and tonumber(raised) ~= index then
                        return 0
                    end
                    local base, add = levelPoints(fixed)
                    return base and floor((base + add) * (100 + share) / 100 + 1e-6) - fixedPoints(fixed)
                end, nil, L.STAT_WHY_TALENT)
                t.talent, t.kind = nil, kind
                t.seen[raiser] = true
            end
        end
    end
end

-- The stealth itself on its line (Tried.Stealth): the one the character can take where none is on, whose aura gives its
-- own points; then a row for each talent that adds to it (STEALTH_ADDS: Feral Instinct on Prowl, 5 a rank, which the
-- review of 2026-12-30 found left out). An aura's points hold those of the rank taken: out of its row, once each.
function Tried.AddStealth(t)
    local on = t.hidden
    local stealthy = on and on.spell or Tried.Stealth()
    if not on then
        addSpell(t, stealthy, Tried.AbilityName, Tried.DataPoints)
    end
    for _, spell in ipairs(on and ns.STEALTHS or Tried.NONE) do
        if spell == stealthy then
            on.entry.name = Tried.AbilityName(t, spell)
        end
    end
    for raiser, raised, own in (ns.STEALTH_ADDS and ns.STEALTH_ADDS[stealthy] or ""):gmatch("(%d+):([^:;]+):(%d+)") do
        raiser, own = tonumber(raiser), tonumber(own)
        for _, talent in ipairs(talents()) do
            if talent.spell == raiser then
                t.talent = talent
                addSpell(t, stealthy, Tried.TalentName, function(_, _, index)
                    return (raised == "*" or tonumber(raised) == index)
                        and talentPoint(raiser, talent.rank, talent.ranks, own) or 0
                end, nil, L.STAT_WHY_TALENT)
                t.talent = nil
            end
        end
        -- (the rank taken, not the one tried)
        for _, talent in ipairs(on and talentList or Tried.NONE) do
            local v = talent.spell == raiser and talentPoint(raiser, talent.rank, talent.ranks, own)
            if v then
                on.entry.points, t.flat = on.entry.points - v, t.flat - v
            end
        end
    end
end

-- What an enchantment gives of the value (Data/Effects.lua's ENCHANTS), as a source named `name`: its stats as the
-- gear's are (and a skill's points, `enchanted`, which an item's own are read of its line: SkillBonus.lua), its spells'
-- as theirs; one whose amount follows the item's level, named without it. A resistance pierced of one school alone
-- (Baleflame's, the fire's) named with it, as an aura's of some schools: the game's figure is of them all.
local PIERCED = { HOLY = 2, FIRE = 4, NATURE = 8, FROST = 16, SHADOW = 32, ARCANE = 64 }
local function addEnchant(t, enchant, name)
    local gives = ns.ENCHANTS and ns.ENCHANTS[enchant]
    if not gives then
        return
    end
    local v, unknown, ofSchools = 0, nil, nil
    for part in gives:gmatch("[^;]+") do
        local key, amount = part:match("^([^:]+):(.*)$")
        if key == "s" then
            local spell = tonumber(amount)
            if spell and not t.seen[spell] and needsMet(spell) then
                addSpell(t, spell, name, ownPoints)
                Tried.AddShares(t, spell)
            end
        elseif key then
            local stat = key:find("^RESISTANCE") and (key .. "_NAME") or ("ITEM_MOD_" .. key .. "_SHORT")
            local school = t.spec.pierces and PIERCED[key:match("^(%u+)_PENETRATION$")]
            ofSchools = school and schoolsOf(school) or ofSchools
            if t.gear[stat] or t.spec.enchanted == stat or school then
                local n = tonumber(amount)
                if n and t.perPoint then
                    v = v + n * t.perPoint
                elseif n then
                    -- (a rating the game says nothing of: ratingShare)
                    unknown = L.STAT_WHY_RATING
                else
                    unknown = L.STAT_WHY_ITEM_LEVEL
                end
            end
        end
    end
    if v ~= 0 or unknown then
        t.list[#t.list + 1] = { name = ofSchools and name .. " (" .. ofSchools .. ")" or name, schools = ofSchools,
            points = v ~= 0 and v or nil, unsure = unknown and true or nil, kind = t.kind, slot = t.slot,
            why = unknown and string.format(unknown, nameOf(name)) or nil, key = t.key }
        t.flat = t.flat + v
        if t.rated then
            t.rated = t.rated + v
        end
        t.open = t.open or unknown ~= nil
    end
end

-- An item's enchantment, permanent or for a while, by the slot it's on, not the item's name nor its tooltip's line
-- (Ikar 2026-11-19: "I would prefere Enchantement (bracelet) + 4, no full name of the item, just it slot suffice"):
-- « Enchantement (Poignets) », the slot in the game's words (GlobalStrings' <slot>SLOT, by inventory slot), in the
-- game's green for enchantments.
local PERMANENT = Enum.ItemEnchantType and Enum.ItemEnchantType.Permanent or 1
local SLOT_WORDS = {
    { "HEADSLOT", "Head" }, { "NECKSLOT", "Neck" }, { "SHOULDERSLOT", "Shoulders" }, { "SHIRTSLOT", "Shirt" },
    { "CHESTSLOT", "Chest" }, { "WAISTSLOT", "Waist" }, { "LEGSSLOT", "Legs" }, { "FEETSLOT", "Feet" },
    { "WRISTSLOT", "Wrist" }, { "HANDSSLOT", "Hands" }, { "FINGER0SLOT", "Finger" }, { "FINGER1SLOT", "Finger" },
    { "TRINKET0SLOT", "Trinket" }, { "TRINKET1SLOT", "Trinket" }, { "BACKSLOT", "Back" },
    { "MAINHANDSLOT", "Main Hand" }, { "SECONDARYHANDSLOT", "Off Hand" }, { "RANGEDSLOT", "Ranged" },
    { "TABARDSLOT", "Tabard" },
}
local function enchanted(slot)
    local word = SLOT_WORDS[slot]
    return Infos.Color(string.format(L.STAT_ENCHANT, word and G(word[1], word[2]) or tostring(slot)), Infos.GOOD)
end
Stats.Enchanted = enchanted

-- (for the files after this one)
Shared.addSpell, Shared.itemKind, Shared.needsMet, Shared.ownPoints = addSpell, itemKind, needsMet, ownPoints
Shared.PERMANENT, Shared.WEAPONS, Shared.addEnchant, Shared.enchanted = PERMANENT, WEAPONS, addEnchant, enchanted
Shared.knownPassives, Shared.nameOf, Shared.talents, Shared.spellName = knownPassives, nameOf, talents, spellName
Shared.hasBit = hasBit
