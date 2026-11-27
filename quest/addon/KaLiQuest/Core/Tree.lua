-- The tracker's tree, from the log and the player's groups: Suivi's groups, then Journal's categories, each
-- with its headers. Pure, so the UI and /kq tree draw the same thing and tests can check it.
local _, ns = ...

local Tree = {}
ns.Tree = Tree

local function byName(a, b)
    return ns.TextLess(a.name, b.name)
end

-- The log's header, or Divers for a quest listed before any header.
function Tree.HeaderName(q)
    if q.header == nil or q.header == "" then
        return ns.G("MISCELLANEOUS", "Divers")
    end
    return q.header
end

-- The saved order, then any category it doesn't name, so none goes missing. s: the build's state (Tree.Build).
local function fullOrder(s, categoryOrder, byCategory)
    local order, seen, rest = wipe(s.order), wipe(s.seen), wipe(s.rest)
    for _, id in ipairs(categoryOrder or rest) do
        if not seen[id] then
            seen[id] = true
            order[#order + 1] = id
        end
    end
    for _, id in ipairs(ns.Categories.ORDER) do
        if not seen[id] then
            seen[id] = true
            order[#order + 1] = id
        end
    end
    for id, cat in pairs(byCategory) do
        if cat.gen == s.gen and not seen[id] then
            rest[#rest + 1] = id
        end
    end
    table.sort(rest)
    for _, id in ipairs(rest) do
        seen[id] = true
        order[#order + 1] = id
    end
    return order
end

-- The zone you're in first, the rest alphabetical: the game re-sorts its log for the map it shows.
local zoneNow
local function byZone(a, b)
    local az, bz = a.name == zoneNow, b.name == zoneNow
    if az ~= bz then
        return az
    end
    return ns.TextLess(a.name, b.name)
end
local function byClass(a, b)
    local ao, bo = a.kind == "ownclass", b.kind == "ownclass"
    if ao ~= bo then
        return ao
    end
    return ns.TextLess(a.name, b.name)
end

-- A build's state: with into (the tracker's own, kept from one layout to the next), every list and node of the tree
-- kept, each group's by its ID, each header's by its category and name, their lists emptied and filled, each node
-- stamped with the build it last showed in: a layout that changes nothing makes nothing (the profile of 2026-11-27: a
-- table for each quest, header and group, their lists and the sorts' functions, at each layout). Without it, a tree
-- of its own, as the tests and /kq tree read.
local function stateOf(into)
    local s = into or {}
    if not s.mine then
        s.gen, s.mine, s.groupNodes, s.byCategory, s.placed, s.tree, s.catNodes = 0, { id = "mine", groups = {} }, {}, {},
            {}, {}, {}
        s.order, s.seen, s.rest = {}, {}, {}
    end
    s.gen = s.gen + 1
    return s
end

-- quests: records by ID. order: IDs in log order. groups: the saved groups. zone: the current zone's name.
-- categoryOrder: Journal's order, or nil for the default. into: the tracker's own state (stateOf, above), or nil.
function Tree.Build(quests, order, groups, zone, categoryOrder, into)
    local s = stateOf(into)
    local gen = s.gen
    local placed = wipe(s.placed)
    local mine = s.mine
    wipe(mine.groups)
    for _, g in ipairs(groups) do
        local node = s.groupNodes[g.id]
        if not node or node.gen == gen then
            node = { key = "g" .. g.id, quests = {} }
            if not s.groupNodes[g.id] then
                s.groupNodes[g.id] = node
            end
        end
        node.gen, node.group, node.name = gen, g, g.name
        local list = wipe(node.quests)
        for _, id in ipairs(g.quests) do
            placed[id] = true
            if quests[id] then
                list[#list + 1] = quests[id]
            end
        end
        mine.groups[#mine.groups + 1] = node
    end

    -- A quest in one of the player's groups leaves an entry where it would have been.
    local byCategory = s.byCategory
    for _, id in ipairs(order) do
        local q = quests[id]
        local headers = byCategory[q.category]
        if not headers then
            headers = { list = {}, byName = {} }
            byCategory[q.category] = headers
        end
        if headers.gen ~= gen then
            headers.gen = gen
            wipe(headers.list)
        end
        local name = Tree.HeaderName(q)
        local h = headers.byName[name]
        if not h then
            h = { key = "h" .. name, name = name, quests = {}, entries = {} }
            headers.byName[name] = h
        end
        if h.gen ~= gen then
            h.gen, h.kind, h.headerKey, h.filled = gen, q.headerKind, q.headerKey, 0
            wipe(h.quests)
            headers.list[#headers.list + 1] = h
        end
        h.filled = h.filled + 1
        local e = h.entries[h.filled]
        if not e then
            e = {}
            h.entries[h.filled] = e
        end
        e.quest, e.moved = q, placed[id] == true
        if not placed[id] then
            h.quests[#h.quests + 1] = q
        end
    end
    -- Each header's entries past its own go; headers and groups shown in no build go too.
    for _, headers in pairs(byCategory) do
        for name, h in pairs(headers.byName) do
            if h.gen == gen then
                for i = h.filled + 1, #h.entries do
                    h.entries[i] = nil
                end
            else
                headers.byName[name] = nil
            end
        end
    end
    for id, node in pairs(s.groupNodes) do
        if node.gen ~= gen then
            s.groupNodes[id] = nil
        end
    end

    local tree = wipe(s.tree)
    tree[1] = mine
    zoneNow = zone
    for _, id in ipairs(fullOrder(s, categoryOrder, byCategory)) do
        local cat = byCategory[id]
        local headers = cat and cat.gen == gen and cat.list
        if headers and #headers > 0 then
            if id == "world" then
                table.sort(headers, byZone)
            elseif id == "classprof" then
                table.sort(headers, byClass)
            else
                table.sort(headers, byName)
            end
            local node = s.catNodes[id]
            if not node then
                node = { id = id }
                s.catNodes[id] = node
            end
            node.groups = headers
            tree[#tree + 1] = node
        end
    end
    zoneNow = nil
    return tree
end

-- A plain-text view, for /kq tree and for reading the tree in tests.
function Tree.Text(tree, isWatched)
    local lines = {}
    for _, cat in ipairs(tree) do
        lines[#lines + 1] = ns.CategoryName(cat.id)
        for _, g in ipairs(cat.groups) do
            lines[#lines + 1] = "    " .. g.name .. (g.kind and ("  (" .. g.kind .. ")") or "")
            for _, e in ipairs(g.entries or {}) do
                local q = e.quest
                lines[#lines + 1] = string.format("        %s[%d] %s  #%d", e.moved and "~ " or "", q.level or 0, q.title or "?", q.id)
            end
            if not g.entries then
                for _, q in ipairs(g.quests) do
                    local mark = isWatched and not isWatched(q.id) and "  (" .. ns.L.PAST_LIMIT_SHORT .. ")" or ""
                    lines[#lines + 1] = string.format("        [%d] %s  #%d%s", q.level or 0, q.title or "?", q.id, mark)
                end
            end
        end
    end
    return table.concat(lines, "\n")
end
