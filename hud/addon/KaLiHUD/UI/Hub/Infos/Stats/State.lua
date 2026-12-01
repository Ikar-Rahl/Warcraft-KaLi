-- KaLi HUD's attributes: what a card read of the game, for the check of its cards. Its head takes what it uses of the
-- files before it, in the TOC's order (Base.lua's Shared).
local _, ns = ...
local Shared = ns.StatsShared
local Format, Infos, floor, Stats, LIST = Shared.Format, Shared.Infos, Shared.floor, Shared.Stats, Shared.LIST
local FIRST_SLOT, LAST_SLOT, FILTERS, Tried = Shared.FIRST_SLOT, Shared.LAST_SLOT, Shared.FILTERS, Shared.Tried
local itemKind, WEAPONS, talentSays, talents = Shared.itemKind, Shared.WEAPONS, Shared.talentSays, Shared.talents
local knownPassives, nameOf, sourcesOf = Shared.knownPassives, Shared.nameOf, Shared.sourcesOf
local tallyWith = Shared.tallyWith

-- ---------- What a card read of the game, for KaLi HUD's check of its cards ----------
-- (StatCheck.lua keeps it beside the card's rows, to be read again offline from it alone:
-- hud/tools/lua/scenarios/cards.lua, the fake's F.Replay.) The state a value's sources are read from: the character's
-- level, race, class, form and power, its attributes, its auras (with their tooltip's text where it names hidden ones:
-- Stats.HiddenParts), its gear (each item's own stats, kind and set), the weapons' enchantments for a while, its
-- talents (with the figures their words state: talentSays) and the passive spells it knows, its ratings, how it moves.
-- Nothing that changes from one moment to the next and none of the sources read (the review of 2026-11-23: the speed
-- it went at, an oil's time left, an aura's instance, and no state read twice was the same, each card kept with a
-- whole one of its own): the speed now 0, an aura's instance where its text is kept alone (Stats.HiddenParts asks
-- it), a weapon's enchantment by its kind and id. No name of the character's nor the realm's. Out of a fight, as the
-- sources.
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
        for i = 1, 255 do
            local aura = ns.Plain(C_UnitAuras.GetAuraDataByIndex("player", i, filter))
            if type(aura) ~= "table" then
                break
            end
            local points, instance = ns.Plain(aura.points), ns.Plain(aura.auraInstanceID)
            local kept = { spellId = ns.Plain(aura.spellId), name = ns.Plain(aura.name), icon = ns.Plain(aura.icon),
                applications = ns.Plain(aura.applications), points = type(points) == "table" and copy(points) or nil }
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
            list[#list + 1] = kept
        end
    end
    for slot = FIRST_SLOT, LAST_SLOT do
        local link = GetInventoryItemLink("player", slot)
        if link then
            local class, subclass, set = itemKind(link)
            state.items[slot] = { item = link:match("|H(item:[^|]+)|h") or link, name = link:match("%[(.-)%]"),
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
    for _, t in ipairs(talents()) do
        local says, figures = talentSays(t), nil
        if says then
            figures = {}
            for v in pairs(says) do
                figures[#figures + 1] = v
            end
            table.sort(figures)
        end
        state.talents[#state.talents + 1] = { spell = t.spell, rank = t.rank, ranks = t.ranks, name = t.name,
            says = figures }
    end
    for _, spell in ipairs(knownPassives()) do
        state.known[#state.known + 1] = spell
    end
    -- (the sheet's CR_ kinds, those the character has any of)
    for kind = 1, 32 do
        local rating, bonus = ns.Plain(ns.Call(GetCombatRating, kind)), ns.Plain(ns.Call(GetCombatRatingBonus, kind))
        if (type(rating) == "number" and rating ~= 0) or (type(bonus) == "number" and bonus ~= 0) then
            state.ratings[kind] = { rating or 0, bonus or 0 }
        end
    end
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

-- The healing done or taken by a share of each heal, in percent, its sources' shares multiplied, or taken by points
-- on each heal (HEALTAKEN_FLAT, their sum); 0 with none; nil in a fight, as every source.
function Stats.HealShare(key)
    if ns.InCombat() then
        return nil
    end
    local share = key ~= "HEALTAKEN_FLAT"
    for _, s in ipairs(LIST) do
        if s.key == key then
            local v = share and 1 or 0
            -- (its tally, kept while the character stands: the same sources, the sets' next pieces beside, no source)
            for _, e in ipairs((tallyWith(s, nil))) do
                if type(e.points) == "number" and not e.next and not e.idle then
                    v = share and v * (1 + e.points / 100) or v + e.points
                end
            end
            -- (to a tenth: 0.5 x 1.1 is 0.55 less a hair)
            return share and floor((v - 1) * 1000 + 0.5) / 10 or v
        end
    end
end
-- A share in percent as the bar writes it: raised green with its sign, lowered red, whole without decimals.
function Stats.ShareText(v)
    if not v then
        return nil
    end
    local text = v == floor(v) and Format.Percent(v / 100) or Format.PercentOf(v, 1)
    return v > 0 and Infos.Color("+" .. text, Infos.GOOD) or v < 0 and Infos.Color(text, Infos.BAD) or text
end
