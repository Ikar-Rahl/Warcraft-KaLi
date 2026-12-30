-- KaLi HUD's attributes: what a card read of the game, for the check of its cards. Its head takes what it uses of the
-- files before it, in the TOC's order (Base.lua's Shared).
local _, ns = ...
local Shared = ns.StatsShared
local Stats, LIST, Tried, FILTERS = Shared.Stats, Shared.LIST, Shared.Tried, Shared.FILTERS
local FIRST_SLOT, LAST_SLOT = Shared.FIRST_SLOT, Shared.LAST_SLOT
local itemKind, WEAPONS, Words, talents = Shared.itemKind, Shared.WEAPONS, Shared.Words, Shared.talents
local knownPassives, nameOf, sourcesOf = Shared.knownPassives, Shared.nameOf, Shared.sourcesOf

-- ---------- What a card read of the game, for KaLi HUD's check of its cards ----------
-- (StatCheck.lua keeps it beside the card's rows, to be read again offline from it alone:
-- hud/tools/lua/scenarios/cards.lua, the fake's F.Replay.) The state a value's sources are read from: the character's
-- level, race, class, form and power, its attributes, its auras (with their tooltip's text where it names hidden ones:
-- Stats.HiddenParts), its gear (each item's own stats, kind and set), the weapons' enchantments for a while, its
-- talents (with the figures their words state: Words.lua) and the passive spells it knows, its ratings, how it moves.
-- Nothing that changes from one moment to the next and none of the sources read (the review of 2026-11-23: the speed
-- it went at, an oil's time left, an aura's instance, and no state read twice was the same, each card kept with a
-- whole one of its own): the speed now 0, an aura's instance where its text is kept alone (Stats.HiddenParts asks
-- it), a weapon's enchantment by its kind and id. No name of the character's nor the realm's, nor who made an item
-- (its link's « Player-… »). Out of a fight, as the sources.
-- With them, since 2026-12-15, the game's own answers the values and what they stand on are read from (`calls`, each
-- call written with what it is asked), the hands' skills, the shield's own block, the kind of place and the quiver: a
-- card read again has all the game said, and two states one thing apart are a measure (Measure.lua). The health's
-- regeneration with them since 2026-12-16, a figure seated and another standing (Tried.HealthStanding), the instance's
-- difficulty and the trades the sets ask.
local CALLS = { "UnitHealthMax player", "UnitPowerMax player", "UnitAttackPower player", "UnitRangedAttackPower player",
    "UnitArmor player", "UnitDefenseSkill player", "UnitAttackSpeed player", "UnitSpellHaste player", "GetMeleeHaste",
    "GetRangedHaste", "GetCritChance", "GetRangedCritChance", "GetSpellCritChance", "GetHitModifier",
    "GetOffhandHitModifier", "GetRangedHitModifier", "GetSpellHitModifier", "GetDodgeChance", "GetParryChance",
    "GetBlockChance", "GetShieldBlock", "GetExpertise", "GetArmorPenetration", "GetSpellPenetration",
    "GetSpellBonusHealing", "GetOverrideAPBySpellPower", "GetManaRegen", "GetHealthRegen", "UnitHPPerStamina player",
    "GetDodgeChanceFromAttribute", "GetManaRegenFromSpirit", "GetHealthRegenFromSpirit", "UnitExists pet" }
for school = 2, 7 do
    CALLS[#CALLS + 1] = "GetSpellBonusDamage " .. school
end
for class = 2, 6 do
    CALLS[#CALLS + 1] = "UnitResistance player " .. class
end
-- What an attribute gives, each asked with the attribute as it is.
local PER_STAT = { { "GetAttackPowerForStat", 1 }, { "GetAttackPowerForStat", 2 }, { "GetRangedAttackPowerForStat", 1 },
    { "GetRangedAttackPowerForStat", 2 }, { "GetCritChanceFromStat", 2 }, { "GetSpellCritChanceFromStat", 4 } }
-- What a call of the game's, written "<name> <asked> <asked>", answers: each of its answers, nil for a hidden one.
local function answersOf(call)
    local asked = {}
    for word in call:gmatch("%S+") do
        asked[#asked + 1] = tonumber(word) or word
    end
    local out = { pcall(_G[asked[1]], unpack(asked, 2)) }
    local kept = {}
    for i = 2, out[1] and table.maxn(out) or 0 do
        kept[i - 1] = ns.Plain(out[i])
    end
    return kept
end
-- An item's string without who made it.
local function bareItem(link)
    return (tostring(link:match("|H(item:[^|]+)|h") or link):gsub("Player%-[%x%-]+", ""))
end
function Stats.ReadState()
    local function copy(t)
        local out = {}
        for k, v in pairs(type(t) == "table" and t or {}) do
            v = ns.Plain(v)
            out[k] = type(v) == "table" and copy(v) or v
        end
        return out
    end
    local _, run, flight, swim = ns.Plain(GetUnitSpeed("player"))
    local state = { level = ns.Plain(UnitLevel("player")), locale = ns.LOCALE, race = { ns.Plain(UnitRace("player")) },
        class = { ns.Plain(UnitClass("player")) }, form = ns.Plain(ns.Call(GetShapeshiftFormID)),
        power = { ns.Plain(UnitPowerType("player")) }, mana = ns.Plain(UnitPowerMax("player", Enum.PowerType.Mana)),
        stats = {}, auras = {}, items = {}, enchants = {}, talents = {}, known = {}, ratings = {},
        move = { 0, run, flight, swim }, moving = { swimming = IsSwimming("player") == true,
            flying = IsFlying("player") == true, falling = IsFalling("player") == true,
            mounted = ns.Call(IsMounted) == true } }
    for i = 1, 5 do
        state.stats[i] = { ns.Plain(UnitStat("player", i)) }
    end
    for _, filter in ipairs(FILTERS) do
        local list = {}
        state.auras[filter] = list
        for _, aura in Tried.PlayerAuras, filter, 0 do
            local points, instance = ns.Plain(aura.points), ns.Plain(aura.auraInstanceID)
            local kept = { spellId = ns.Plain(aura.spellId), name = ns.Plain(aura.name), icon = ns.Plain(aura.icon),
                applications = ns.Plain(aura.applications), points = type(points) == "table" and copy(points) or nil,
                -- (false: a creature's, whose figure grows with a level that isn't the character's, pointOf; two
                -- creatures' Faerie Fire and a Decayed Strength had been read again as cast at the character's
                -- level, hud/tools/measures.py 2026-12-21)
                isFromPlayerOrPlayerPet = ns.Plain(aura.isFromPlayerOrPlayerPet) }
            -- (the text of one whose tooltip names hidden auras, its lines one after the other, with its instance)
            if kept.spellId and instance and ns.HIDDEN_PARTS and ns.HIDDEN_PARTS[kept.spellId] then
                local data = C_TooltipInfo
                    and ns.Plain(ns.Call(C_TooltipInfo.GetUnitBuffByAuraInstanceID, "player", instance))
                local lines, texts = type(data) == "table" and ns.Plain(data.lines), {}
                for _, line in ipairs(type(lines) == "table" and lines or {}) do
                    local text = type(line) == "table" and ns.Plain(line.leftText)
                    if type(text) == "string" then
                        texts[#texts + 1] = text
                    end
                end
                kept.says = #texts > 0 and table.concat(texts, "\r\n") or nil
                kept.auraInstanceID = kept.says and instance or nil
            end
            -- (a creature's own words, its tooltip's second line, with its instance: what its figure is held against
            -- where it grows with a level that isn't the character's, Words.OfAura; without them a state played
            -- again reads it at the character's level, or not at all)
            if kept.isFromPlayerOrPlayerPet == false and instance and not kept.says and C_TooltipInfo then
                local harmful, data = filter == "HARMFUL", nil
                if harmful then
                    data = ns.Plain(ns.Call(C_TooltipInfo.GetUnitDebuffByAuraInstanceID, "player", instance))
                else
                    data = ns.Plain(ns.Call(C_TooltipInfo.GetUnitBuffByAuraInstanceID, "player", instance))
                end
                local lines = type(data) == "table" and ns.Plain(data.lines)
                local line = type(lines) == "table" and ns.Plain(lines[2])
                local text = type(line) == "table" and ns.Plain(line.leftText)
                if type(text) == "string" then
                    kept.says, kept.auraInstanceID, kept.isHarmful = text, instance, harmful or nil
                end
            end
            list[#list + 1] = kept
        end
    end
    for slot = FIRST_SLOT, LAST_SLOT do
        local link = GetInventoryItemLink("player", slot)
        if link then
            local class, subclass, set = itemKind(link)
            state.items[slot] = { item = bareItem(link), name = link:match("%[(.-)%]"),
                quality = GetInventoryItemQuality("player", slot), stats = copy(C_Item.GetItemStats(link)),
                class = class, subclass = subclass, set = set }
        end
    end
    for _, w in ipairs(WEAPONS) do
        local enchants = C_Item and ns.Call(C_Item.GetWeaponEnchantInfo, w[1])
        if type(enchants) == "table" and next(enchants) then
            local list = {}
            for k, e in pairs(enchants) do
                e = ns.Plain(e)
                if type(e) == "table" then
                    list[k] = { hasEnchant = ns.Plain(e.hasEnchant), enchantType = ns.Plain(e.enchantType),
                        enchantID = ns.Plain(e.enchantID) }
                end
            end
            state.enchants[w[1]] = list
        end
    end
    local function figures(said)
        local list = {}
        for v in pairs(said.found) do
            list[#list + 1] = v
        end
        table.sort(list)
        return list
    end
    for _, t in ipairs(talents()) do
        local said = Words.OfTalent(t)
        state.talents[#state.talents + 1] = { spell = t.spell, rank = t.rank, ranks = t.ranks, name = t.name,
            says = said and figures(said) or nil }
    end
    -- (what the words of other spells say otherwise than the data, where one does)
    for spell in pairs(Words.others) do
        state.words = state.words or {}
        state.words[spell] = figures(Words.OfSpell(spell) or { found = {} })
    end
    for _, spell in ipairs(knownPassives()) do
        state.known[#state.known + 1] = spell
    end
    if Tried.Stealth() then
        state.known[#state.known + 1] = Tried.Stealth()
    end
    -- (the sheet's CR_ kinds, those the character has any of)
    for kind = 1, 32 do
        local rating, bonus = ns.Plain(ns.Call(GetCombatRating, kind)), ns.Plain(ns.Call(GetCombatRatingBonus, kind))
        if (type(rating) == "number" and rating ~= 0) or (type(bonus) == "number" and bonus ~= 0) then
            state.ratings[kind] = { rating or 0, bonus or 0 }
        end
    end
    state.calls, state.skills = {}, {}
    for _, call in ipairs(CALLS) do
        state.calls[call] = answersOf(call)
    end
    for _, c in ipairs(PER_STAT) do
        local amount = state.stats[c[2]][2]
        if amount then
            local call = c[1] .. " " .. c[2] .. " " .. tostring(amount)
            state.calls[call] = answersOf(call)
        end
    end
    for _, slot in ipairs({ 16, 18 }) do
        local line = Tried.SkillLineOf(slot)
        local info = line and C_SkillInfo and ns.Plain(ns.Call(C_SkillInfo.GetSkillLineInfoByID, line))
        if type(info) == "table" then
            state.skills[line] = { rank = ns.Plain(info.rank), modifier = ns.Plain(info.modifier),
                name = ns.Plain(info.name) }
        end
    end
    -- (the fists' own, whatever is held: the skill the game counts for the ranged critical strike with nothing to shoot
    -- with, Rules.lua's NO_RANGED)
    local fists = not state.skills[162] and C_SkillInfo and ns.Plain(ns.Call(C_SkillInfo.GetSkillLineInfoByID, 162))
    if type(fists) == "table" then
        state.skills[162] = { rank = ns.Plain(fists.rank), modifier = ns.Plain(fists.modifier),
            name = ns.Plain(fists.name) }
    end
    local shield, quiver = GetInventoryItemLink("player", 17), Tried.QuiverAt()
    state.shield = shield and Stats.ShieldBlock(shield) or nil
    state.quiver = quiver and bareItem(quiver) or nil
    -- (the trades the sets worn ask: Tried.SetMet)
    for _, i in pairs(state.items) do
        local line = tonumber(i.set and ns.SET_NEEDS and (ns.SET_NEEDS[i.set] or ""):match("^s:(%d+)"))
        local info = line and C_SkillInfo and ns.Plain(ns.Call(C_SkillInfo.GetSkillLineInfoByID, line))
        if type(info) == "table" then
            state.skills[line] = { rank = ns.Plain(info.rank), modifier = ns.Plain(info.modifier),
                name = ns.Plain(info.name) }
        end
    end
    local difficulty = select(3, ns.Plain(GetInstanceInfo()))
    state.place = select(2, ns.Plain(GetInstanceInfo()))
    state.difficulty = difficulty ~= 0 and difficulty or nil
    -- (where a source asked it alone: each card kept with one state, not one for each house entered)
    state.indoors = Tried.outdoors == false or nil
    return state
end

-- What a value's own calls gave: its numbers (base, effective, raised, lowered), its total, what it stands on (its
-- parts, at the kind of attack shown, their names without colour or icon), and that kind.
function Stats.ReadValue(s, channel)
    local v = { key = s.key, channel = channel }
    if s.numbers then
        v.numbers = { ns.Plain(s.numbers()) }
    end
    if s.total then
        v.total = ns.Plain(s.total())
    end
    if s.parts then
        v.parts = {}
        for i, p in ipairs(s.parts(channel) or {}) do
            v.parts[i] = { name = nameOf(p.name), points = p.points, percent = p.percent or nil, item = p.item or nil,
                slot = p.slot }
        end
    end
    return v
end
-- (the values, and what their sources come to: StatCheck.lua's /kh stats, the scenario's cards read again)
-- (read anew: a pass of its own, Tried.Kept)
Stats.LIST = LIST
function Stats.SourcesOf(...)
    Tried.NewPass()
    return sourcesOf(...)
end
-- (all of it read anew, what the character is too: /kh stats keeps each card as the game says it now)
Stats.ReadAnew = Tried.NewWorld
