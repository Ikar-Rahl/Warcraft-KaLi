-- The characters the simulated server's scenarios play (`model`, `corrected`): hud/tools/lua/server.lua's, dealt from the
-- raw rows of the game's tables, each thing in its turn; the same with one thing changed. Run after a login, as
-- `characters()`, which gives: Server, raw (its rows), decks and dealt (each thing by its kind, and how many of each were
-- dealt), take(kind), CLASSES, PLACES (the slots that have something), character(n), worn(item, enchantment),
-- with(c, key, value) (a copy with a value more), sure(item), shieldOf(c, n) and CHANGES, each (c, n) giving the same
-- with one thing changed, what the addon is asked to try for it, and an item it asks in the bags.
local Server, raw = server()
local floor = math.floor
for name, text in pairs(gameWords()) do
    if name:find("^TOOLTIP_ITEM_STAT_SKILL_") then
        _G[name] = text
    end
end

-- ---------- What is dealt ----------
-- Every thing once, in the order of its number; a deck starts again once it is through.
local function numbers(rows, keep)
    local list = {}
    for id in pairs(rows) do
        if not keep or keep(id) then
            list[#list + 1] = id
        end
    end
    table.sort(list)
    return list
end
local SLOTS = { [1] = { 1 }, [2] = { 2 }, [3] = { 3 }, [4] = { 4 }, [5] = { 5 }, [20] = { 5 }, [6] = { 6 }, [7] = { 7 },
    [8] = { 8 }, [9] = { 9 }, [10] = { 10 }, [11] = { 11, 12 }, [12] = { 13, 14 }, [16] = { 15 }, [13] = { 16, 17 },
    [17] = { 16 }, [21] = { 16 }, [14] = { 17 }, [22] = { 17 }, [23] = { 17 }, [15] = { 18 }, [25] = { 18 },
    [26] = { 18 }, [28] = { 18 }, [19] = { 19 } }
local bySlot, bySet, decks, met = {}, {}, { quiver = {} }, {}
for slot = 1, 19 do
    bySlot[slot] = {}
    decks[slot] = bySlot[slot]
end
for _, id in ipairs(numbers(raw.items)) do
    local item = Server.Row("items", id)
    local slots = SLOTS[item[3]]
    if item[1] == 11 then
        table.insert(decks.quiver, id)
    elseif slots then
        -- (two that give the same stats and spells test the same, wherever they are worn: one of them, each kind of weapon
        -- and the shields apart)
        local slot = slots[1 + id % #slots]
        local same = table.concat(item[6], ",") .. "|" .. table.concat(item[5], ",") .. "|"
            .. (item[1] == 2 and item[2] or item[2] == 6 and "shield" or "")
        if not met[same] then
            met[same] = true
            table.insert(bySlot[slot], id)
        end
        if item[4] ~= 0 then
            bySet[item[4]] = bySet[item[4]] or {}
            table.insert(bySet[item[4]], id)
        end
    end
end
-- (a spell the game shows as an aura: neither passive nor hidden, 0x40 and 0x80 of its flags; a scripted buff's hidden
-- effects the scenario `columns` has)
decks.aura = numbers(raw.spells, function(id)
    return floor(Server.Row("spells", id).flags[1] / 64) % 4 == 0 and not ns.SCRIPTED[id]
end)
decks.enchant, decks.passive = numbers(raw.enchants), raw.passives
decks.set = numbers(raw.sets, function(id)
    return #Server.Row("sets", id).spells > 0 and bySet[id] ~= nil
end)
local dealt = {}
local function take(name)
    dealt[name] = (dealt[name] or 0) + 1
    return decks[name][(dealt[name] - 1) % #decks[name] + 1]
end

-- ---------- The characters ----------
local CLASSES = { { "Guerrier", "WARRIOR", 1, forms = { 17, 18, 19 } }, { "Paladin", "PALADIN", 2 },
    { "Chasseur", "HUNTER", 3 }, { "Voleur", "ROGUE", 4, forms = { 0, 30 } }, { "Prêtre", "PRIEST", 5, forms = { 0, 28 } },
    { "Chaman", "SHAMAN", 7, forms = { 0, 16 } }, { "Mage", "MAGE", 8 }, { "Démoniste", "WARLOCK", 9 },
    { "Druide", "DRUID", 11, forms = { 0, 1, 5, 8, 31, 3, 4 } } }
local LEVELS = { 60, 30, 45, 12, 52, 24 }
local function figureAt(text, level)
    local n = 0
    for v in (text or ""):gmatch("%d+") do
        n = n + 1
        if n == level then
            return tonumber(v)
        end
    end
end
local function worn(id, enchant)
    local item, stats = Server.Row("items", id), {}
    for i, name in ipairs(item[6]) do
        stats[name] = 2 + (id + 7 * i) % 23
    end
    if item[1] == 4 then
        stats.RESISTANCE0_NAME = 30 + id % 170
    end
    return { item = id, stats = stats, enchant = enchant }
end
local function shieldOf(c, n)
    local off = c.gear[17] and Server.Row("items", c.gear[17].item)
    return off and off[1] == 4 and off[2] == 6 and 20 + n % 30 or nil
end
local function character(n)
    local class, level = CLASSES[1 + n % #CLASSES], LEVELS[1 + n % #LEVELS]
    local place = ({ "none", "raid", "none", "pvp", "party" })[1 + n % 5]
    local c = { name = n, level = level, race = { "Nain", "Dwarf", 3 }, class = { class[1], class[2], class[3] },
        created = { 60 + n % 7, 61 + n % 11, 62 + n % 13, 63 + n % 17, 64 + n % 19 }, gear = {}, auras = {}, talents = {},
        passives = {}, trades = {}, place = place, difficulty = place == "raid" and (n % 2 == 0 and 186 or 9) or nil,
        indoors = n % 3 == 0 or nil, pet = n % 2 == 0, own = 1.25 + n % 5 * 0.75, skill = level * 5 - n % 4,
        mounted = n % 6 == 5 or nil, health = figureAt(ns.BASE_STATS.health[class[2]], level),
        mana = figureAt(ns.BASE_MANA[class[2]], level), quiver = take("quiver") }
    local form = class.forms and class.forms[1 + floor(n / #CLASSES) % #class.forms] or 0
    c.form = form ~= 0 and form or nil
    -- (the power shown: a bear's rage, a cat's energy)
    c.power = (class[2] == "WARRIOR" or form == 5 or form == 8) and 1 or (class[2] == "ROGUE" or form == 1) and 3 or 0
    for _, line in ipairs({ 197, 165, 164, 333 }) do
        c.trades[line] = n % 4 == 1 and 150 or 300
    end
    -- (each set once, all its pieces, then one short of them, a character in three; the other places the items that are
    -- of none)
    local first = (dealt.set or 0) < #decks.set
    local set = (first or n % 3 == 0) and take("set") or nil
    local bonuses = set and Server.Row("sets", set).spells
    local most, pieces = set and bonuses[#bonuses][1] - (first and 0 or 1), 0
    for _, id in ipairs(set and bySet[set] or {}) do
        for _, slot in ipairs(SLOTS[Server.Row("items", id)[3]]) do
            if pieces < most and not c.gear[slot] then
                c.gear[slot], pieces = worn(id, take("enchant")), pieces + 1
                break
            end
        end
    end
    for slot = 1, 19 do
        -- (no shirt and no tabard that give something)
        if not c.gear[slot] and decks[slot][1] then
            c.gear[slot] = worn(take(slot), take("enchant"))
        end
    end
    c.oils = { [16] = take("enchant") }
    c.shield = shieldOf(c, n)
    -- (none that the gear gives by itself: the two would be one aura, which goes with the item)
    local own = {}
    for _, g in pairs(c.gear) do
        for _, spell in ipairs(Server.Row("items", g.item)[5]) do
            own[spell] = true
        end
        for spell in (ns.ENCHANTS[g.enchant] or ""):gmatch("s:(%d+)") do
            own[tonumber(spell)] = true
        end
    end
    for i = 1, 22 do
        local id
        repeat
            id = take("aura")
        until not own[id]
        c.auras[i] = { id, 1 + (n + i) % 5 }
    end
    for i, t in ipairs(Server.Row("talents", 2 ^ (class[3] - 1))) do
        c.talents[i] = { spell = t[1], name = "Talent " .. t[1], ranks = t[2], rank = 1 + (n + i) % t[2], points = t[3] }
    end
    -- (those its form asks, as the game gives them all at once)
    local has = {}
    local function learn(id)
        if not has[id] then
            has[id] = true
            table.insert(c.passives, id)
        end
    end
    for _, id in ipairs(raw.passives) do
        local forms = form > 0 and Server.Row("spells", id).forms
        if forms and floor(forms[1] / 2 ^ (form - 1)) % 2 == 1 then
            learn(id)
        end
    end
    for _ = 1, 6 do
        learn(take("passive"))
    end
    -- (the stealths of its class it has the level of, the last rank not learnt yet by one in two)
    c.stealths = {}
    for _, of in ipairs(raw.stealths) do
        local mine = floor(of[2] / 2 ^ (class[3] - 1)) % 2 == 1
        if mine and Server.Row("spells", of[1]).levels[2] <= level then
            table.insert(c.stealths, of[1])
        end
    end
    if n % 2 == 0 and #c.stealths > 1 then
        table.remove(c.stealths)
    end
    return c
end

-- The same with one thing changed, and what the addon is asked to try for it (Tried.With's). Its oils aside: the one on
-- the weapon held stays with it.
local function linkOf(g)
    return ("|cffffffff|Hitem:%d:%d|h[Objet %d]|h|r"):format(g.item, g.enchant or 0, g.item)
end
local function with(c, key, value)
    local out = {}
    for k, v in pairs(c) do
        out[k] = v
    end
    out[key] = {}
    for k, v in pairs(c[key]) do
        out[key][k] = v
    end
    return out, value and table.insert(out[key], value)
end
-- (the slots that have something, the weapons' and the shield's aside: their blows and blocks are other tests')
local PLACES = {}
for slot = 1, 15 do
    PLACES[#PLACES + 1] = decks[slot][1] and slot or nil
end
-- (an item's bonus in some places alone, at night, says nothing of itself till it is there, an aura: none of those;
-- an enchantment's the same)
local function somewhere(spell)
    return (ns.EFFECT_NEEDS[spell] or ""):find("^a") ~= nil
end
local function sure(id)
    for _, spell in ipairs(Server.Row("items", id)[5]) do
        if somewhere(spell) then
            return false
        end
    end
    return true
end
local function sureEnchant(id)
    for spell in (ns.ENCHANTS[id] or ""):gmatch("s:(%d+)") do
        if somewhere(tonumber(spell)) then
            return false
        end
    end
    return true
end
local CHANGES = {
    function(c, n)
        local slot = PLACES[1 + n % #PLACES]
        local out, id = with(c, "gear"), nil
        repeat
            id = take(slot)
        until sure(id)
        out.gear[slot] = worn(id, c.gear[slot].enchant)
        return out, { links = { [slot] = linkOf(out.gear[slot]) } }, out.gear[slot]
    end,
    function(c, n)
        local slot = PLACES[1 + n % #PLACES]
        c.gear[slot] = worn(c.gear[slot].item)
        local out = with(c, "gear")
        out.gear[slot] = nil
        return out, { links = { [slot] = false } }
    end,
    function(c, n)
        local slot = PLACES[1 + n % #PLACES]
        local out, id = with(c, "gear"), nil
        repeat
            id = take("enchant")
        until sureEnchant(id)
        out.gear[slot] = worn(c.gear[slot].item, id)
        return out, { links = { [slot] = linkOf(out.gear[slot]) } }, out.gear[slot]
    end,
    function(c)
        local id = take("aura")
        return with(c, "auras", { id, 1 }), { uses = { id }, name = "Aura " .. id, icon = 136000 }
    end,
    function(c, n)
        local out, i = with(c, "talents"), 1 + n % #c.talents
        local t = c.talents[i]
        out.talents[i] = { spell = t.spell, name = t.name, ranks = t.ranks, points = t.points,
            rank = t.rank < t.ranks and t.rank + 1 or t.rank - 1 }
        if out.talents[i].rank == 0 then
            table.remove(out.talents, i)
        end
        return out, { talents = out.talents }
    end,
    function(c)
        local out = with(c, "gear")
        out.quiver = take("quiver")
        return out, { quiver = "|cffffffff|Hitem:" .. out.quiver .. "|h[Carquois]|h|r" }, { item = out.quiver }
    end,
}

return { Server = Server, raw = raw, decks = decks, dealt = dealt, take = take, CLASSES = CLASSES, PLACES = PLACES,
    character = character, worn = worn, with = with, sure = sure, shieldOf = shieldOf, CHANGES = CHANGES }
