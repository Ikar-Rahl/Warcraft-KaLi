-- KaLi HUD's attributes: the block's line, the item level, the spells' crit's and the threat's cards. Its head takes
-- what it uses of the files before it, in the TOC's order (Base.lua's Shared).
local _, ns = ...
local Shared = ns.StatsShared
local Infos, L, floor, max, G, percent = Shared.Infos, Shared.L, Shared.floor, Shared.max, Shared.G, Shared.percent
local number, read, Tried, itemName, UNKNOWN = Shared.number, Shared.read, Shared.Tried, Shared.itemName, Shared.UNKNOWN
local WOULD_HEX, STAT_BY_KEY, plainText = Shared.WOULD_HEX, Shared.STAT_BY_KEY, Shared.plainText
local cardSources, SCHOOL_ORDER = Shared.cardSources, Shared.SCHOOL_ORDER

-- The block's line, its chance and its value (Ikar 2026-11-30: "merge the chance to block and block value, show it only
-- when you have a shield, and show it as 2 numbers, 5% and a value. with explanation etc."): what it would say with
-- what is tried, both its figures; its card the block value's sources after the chance's, as a group (its « Force »
-- and « Base -1 » rows: Ikar 2026-11-28, "I specifically asked for 2 rows"), and what a block does. The block value's
-- line retired: out of the folder, a copy on the bar kept.
do
    local block, value = STAT_BY_KEY.BLOCK, STAT_BY_KEY.BLOCKVALUE
    function Tried.BlockChanges()
        return Tried.Change("BLOCK"), Tried.Change("BLOCKVALUE")
    end
    block.would = function(tried)
        local v, worth = ns.Plain(GetBlockChance()), ns.Plain(GetShieldBlock())
        if type(v) ~= "number" or type(worth) ~= "number" then
            return nil
        end
        local was = Tried.would
        Tried.would = tried
        local ok, chance, more = pcall(Tried.BlockChanges)
        Tried.would = was
        if not ok then
            error(chance, 0)
        elseif math.abs(chance) < 0.05 and math.abs(more) < 0.5 then
            return nil
        end
        local text = percent(v + chance) .. " · " .. number(max(0, worth + more))
        return Tried.WithArrow(Infos.Color(text, WOULD_HEX), math.abs(chance) >= 0.05 and chance or more)
    end
    block.afterSources = function(data, what, again)
        local worth = ns.Plain(GetShieldBlock())
        if type(worth) ~= "number" then
            return
        end
        local group = { sources = {}, about = {}, effects = {}, tiles = {}, hints = {} }
        cardSources(group, value, what, again)
        data.sources[#data.sources + 1] = { rule = true }
        data.sources[#data.sources + 1] = { left = value.name(), right = number(worth), group = true }
        for _, row in ipairs(group.sources) do
            if not row.group and not row.rule then
                row.indent = true
            end
            data.sources[#data.sources + 1] = row
        end
        data.wide = data.wide or group.wide
    end
    block.knows = function()
        local worth = ns.Plain(GetShieldBlock())
        return { string.format(L.STAT_BLOCK_WHAT, type(worth) == "number" and number(worth) or "?") }
    end
    value.retired = true
end

-- The item level (Général), « iLvl » in every language (Ikar 2026-11-26: "always iLvl, in all languages"): the game's
-- average of the equipment worn (GetAverageItemLevel, its sheet's), its card the items worn and their levels; what it
-- would be with what is tried, the game's average changed by the levels the items tried would bring, over as many
-- slots as the game's own average counts (the sixteen of the weapons and the armour, the ranged's too where the game's
-- figure says so: Tried.LevelSlots), asked where neither gives the game's figure.
function Tried.ItemLevel(link)
    if not link then
        return 0
    end
    local level = C_Item.GetDetailedItemLevelInfo and ns.Plain(ns.Call(C_Item.GetDetailedItemLevelInfo, link))
    if type(level) ~= "number" then
        level = select(5, pcall(C_Item.GetItemInfo, link))
    end
    return type(level) == "number" and level or 0
end
Tried.LEVEL_SLOTS = { 1, 2, 3, 15, 5, 9, 10, 6, 7, 8, 11, 12, 13, 14, 16, 17 }
-- The levels the slots `slots` hold (`links`: those tried in their place), a two-handed weapon counting for both hands.
function Tried.LevelSum(slots, links)
    local sum = 0
    for _, slot in ipairs(slots) do
        local link = GetInventoryItemLink("player", slot)
        if links and links[slot] ~= nil then
            link = links[slot] or nil
        end
        if slot == 17 and not link then
            local main = links and links[16] ~= nil and (links[16] or nil) or GetInventoryItemLink("player", 16)
            local ok, _, _, _, equip = pcall(C_Item.GetItemInfoInstant, main or "")
            if ok and equip == "INVTYPE_2HWEAPON" then
                link = main
            end
        end
        sum = sum + Tried.ItemLevel(link)
    end
    return sum
end
-- The slots whose average is the game's figure: the sixteen, else with the ranged; nil where neither gives it.
function Tried.LevelSlots()
    local _, equipped = ns.Plain(GetAverageItemLevel())
    if type(equipped) ~= "number" then
        return nil
    end
    local sixteen = Tried.LEVEL_SLOTS
    local seventeen = { unpack(sixteen) }
    seventeen[#seventeen + 1] = 18
    for _, slots in ipairs({ sixteen, seventeen }) do
        if math.abs(Tried.LevelSum(slots) / #slots - equipped) < 0.5 then
            return slots
        end
    end
end
Tried.AddLine({ key = "ILVL", name = function() return "iLvl" end, tip = function() return L.STAT_ILVL_TIP end,
    value = function()
        local _, equipped = ns.Plain(GetAverageItemLevel())
        return type(equipped) == "number" and number(floor(equipped)) or nil
    end,
    would = function(tried)
        local _, equipped = ns.Plain(GetAverageItemLevel())
        if type(equipped) ~= "number" or not (tried.links and next(tried.links)) then
            return nil
        end
        local slots = Tried.LevelSlots()
        if not slots then
            return UNKNOWN
        end
        local v = equipped + (Tried.LevelSum(slots, tried.links) - Tried.LevelSum(slots)) / #slots
        local text = number(floor(v))
        if text == plainText((read(STAT_BY_KEY.ILVL))) then
            return nil
        end
        return Tried.WithArrow(Infos.Color(text, WOULD_HEX), v - equipped)
    end,
    -- its card's sources: each item worn, by slot, its level on the right; an empty slot greyed
    rows = function()
        local rows = { { left = L.STAT_GEAR, right = "", group = true } }
        for _, slot in ipairs(Tried.LevelSlots() or Tried.LEVEL_SLOTS) do
            local link = GetInventoryItemLink("player", slot)
            if link then
                rows[#rows + 1] = { left = itemName(link, slot), right = number(Tried.ItemLevel(link)), indent = true,
                    tip = { slot = slot } }
            elseif not (slot == 17 and Tried.WornWeapon(16) == "INVTYPE_2HWEAPON") then
                rows[#rows + 1] = { left = G("NONE", "None"), right = "0", indent = true, color = Infos.GREY }
            end
        end
        return rows
    end,
    more = function(tooltip)
        local best, equipped = ns.Plain(GetAverageItemLevel())
        tooltip:AddLine(L.STAT_ILVL_RULE)
        if type(best) == "number" and type(equipped) == "number" and floor(best) > floor(equipped) then
            tooltip:AddLine(string.format(L.STAT_ILVL_BAGS, number(floor(best))))
        end
    end })

-- The spells' critical strike's card: each school's, where a talent sets one apart (Ikar 2026-11-26: "you can add in
-- spell critical on hover, where a specialisation exist")
STAT_BY_KEY.SPELL_CRIT.more = function(tooltip)
    local list, same = Tried.SchoolCrits()
    if list and not same then
        tooltip:AddLine(string.format(L.STAT_CRIT_SCHOOLS, list))
    end
end
-- The threat's card: each school whose share differs from the physical's, the line's (each threat effect names its
-- schools: Righteous Fury the holy's, Frost Channeling the frost's; Ikar 2026-11-26, "agreed"), the crit's way. None in
-- a fight, the auras hidden then.
Tried.THREAT_SCHOOLS = {}
for _, r in ipairs(SCHOOL_ORDER) do
    Tried.THREAT_SCHOOLS[#Tried.THREAT_SCHOOLS + 1] = { school = r[1], word = r[2],
        holder = Tried.Holder("THREAT_" .. r[1], { gear = {}, flat = { [10] = true }, percent = true, noBase = true,
            multiplies = true, misc = Tried.InSchool(r[1] - 1) }) }
end
STAT_BY_KEY.THREAT.more = function(tooltip)
    if ns.InCombat() then
        return
    end
    local physical, each = STAT_BY_KEY.THREAT.figure(), {}
    for _, r in ipairs(Tried.THREAT_SCHOOLS) do
        local v = (Tried.Tally(r.holder))
        if math.abs(v - physical) >= 0.05 then
            each[#each + 1] = G("DAMAGE_SCHOOL" .. r.school, r.word) .. " " .. Tried.ShareWhite(v)
        end
    end
    if #each > 0 then
        tooltip:AddLine(string.format(L.STAT_THREAT_SCHOOLS, table.concat(each, ", ")))
    end
end
