-- What the tracker draws, top to bottom: the tree cut down to what's open, with each header's count. Pure, so the
-- tests can check what shows without any frames.
local _, ns = ...

local Layout = {}
ns.Layout = Layout

-- Counts written again at each layout, made once each and kept (a text equal to one kept costs nothing; the counts
-- are the log's, bounded).
local counts, numbers = {}, {}
local function countOf(done, total)
    local byTotal = counts[total]
    if not byTotal then
        byTotal = {}
        counts[total] = byTotal
    end
    local text = byTotal[done]
    if not text then
        text = done .. "/" .. total
        byTotal[done] = text
    end
    return text
end
local function numberOf(n)
    local text = numbers[n]
    if not text then
        text = tostring(n)
        numbers[n] = text
    end
    return text
end

-- Done out of total, as a closed header keeps showing it.
function Layout.CountText(quests)
    local done = 0
    for _, q in ipairs(quests) do
        if q.complete then
            done = done + 1
        end
    end
    return countOf(done, #quests)
end
local countText = Layout.CountText

-- A player's group is remembered by its ID. A header of the log by its key, as Blizzard's quest map does, or by its
-- text when it has none. Text saved before 2026-11-09 still opens it until it's opened or closed again.
function Layout.GroupOpen(open, g)
    if g.group then
        return open.groups[g.group.id] == true
    end
    if g.headerKey and open.headers[g.headerKey] then
        return true
    end
    return open.headers[g.name] == true
end

-- One layout's state: its lines, and with into (the tracker's own, kept from one layout to the next) each line's table
-- kept by what it shows, a bar by its ID, a group by its key, a quest's line by the quest, a recipe's or an
-- achievement's by its key, its fields all written again: a layout that changes nothing makes nothing (the profile of
-- 2026-11-27: a table for each line, five functions and the lists of each category, at each layout). A menu opened on
-- a line keeps it, as it did: what it shows is still that group's, that bar's. Without into, tables of its own.
local function stateOf(into)
    if not into then
        return { lines = {}, gen = 1 }
    end
    if not into.lines then
        into.lines, into.gen, into.nodes, into.prepared, into.sections, into.sectionPool = {}, 0, {}, {}, {}, {}
        for _, kind in ipairs({ "bar", "group", "quest", "moved", "entry" }) do
            into.nodes[kind] = {}
        end
    end
    into.gen = into.gen + 1
    wipe(into.lines)
    return into
end

-- A line of the layout, in its kind's table kept by key, or a new one.
local function add(s, kind, key)
    local line
    local nodes = s.nodes and s.nodes[kind]
    if nodes then
        line = nodes[key]
        if not line or line.gen == s.gen then
            line = {}
            if not nodes[key] then
                nodes[key] = line
            end
        end
        line.gen = s.gen
    else
        line = {}
    end
    line.kind = kind
    s.lines[#s.lines + 1] = line
    return line
end

-- A category's lists for the layout: the state's own, kept by the category's ID and emptied, or new ones. pool holds
-- the pairs prepare makes, one by place.
local function listsFor(s, id)
    if not s.prepared then
        return {}, {}, {}
    end
    local lists = s.prepared[id]
    if not lists then
        lists = { groups = {}, all = {}, pool = {} }
        s.prepared[id] = lists
    end
    return wipe(lists.groups), wipe(lists.all), lists.pool
end

local function visible(s, list)
    local view = s.view
    if not view then
        return list
    end
    local out = {}
    for _, q in ipairs(list) do
        if view.passes(q) then
            out[#out + 1] = q
        end
    end
    return out
end

local function counted(s, list)
    return s.view and numberOf(#list) or countText(list)
end

-- Each group's visible quests, and the groups left to show: the player's own always. Their lists are the state's,
-- kept by the category.
local function prepare(s, cat)
    local groups, all, pool = listsFor(s, cat.id)
    for _, g in ipairs(cat.groups) do
        local shown = visible(s, g.quests)
        s.total = s.total + #g.quests
        s.shownTotal = s.shownTotal + #shown
        if not s.view or #shown > 0 or g.group then
            local entry = pool[#groups + 1] or {}
            pool[#groups + 1] = entry
            entry.g, entry.shown = g, shown
            groups[#groups + 1] = entry
            for _, q in ipairs(shown) do
                all[#all + 1] = q
            end
        end
    end
    return groups, all
end

local function groupLines(s, cat, list)
    local open, searching = s.open, s.searching
    for _, entry in ipairs(list) do
        local g = entry.g
        -- A search opens what holds a match; a player's group without one stays as it was left.
        local isOpen = (searching and #entry.shown > 0) or Layout.GroupOpen(open, g)
        local line = add(s, "group", g.key)
        line.key, line.group, line.name, line.headerKey, line.cat, line.open, line.quests = g.key, g.group, g.name,
            g.headerKey, cat.id, isOpen, entry.shown
        -- A header left with only moved quests' lines has nothing to count.
        line.count = (g.group or #entry.shown > 0) and counted(s, entry.shown) or ""
        if isOpen then
            if g.group or s.view then
                for n, q in ipairs(entry.shown) do
                    local l = add(s, "quest", q.id)
                    l.quest, l.group, l.last = q, g.group, n == #entry.shown
                end
            else
                for n, e in ipairs(g.entries) do
                    local l = add(s, e.moved and "moved" or "quest", e.quest.id)
                    l.quest, l.group, l.last = e.quest, nil, n == #g.entries
                end
            end
        end
    end
end

local function bar(s, id, top, isOpen, quests, count)
    local line = add(s, "bar", id)
    line.id, line.top, line.open, line.quests, line.count, line.extra = id, top, isOpen, quests, count, nil
    return line
end

-- tree: from Tree.Build, with tree.extra the other sections from Sections.Read. open: the saved open state.
-- view: while filtering or searching, { passes = fn(quest), searching = bool }, else nil. Hidden quests take their
-- empty headers and bars with them, counts become matches, moved lines go, and a search opens every level holding a
-- match without touching what's saved. Suivi and the player's groups stay, matches or not, so a quest can still be
-- dragged into them (Ikar, 2026-11-11: "it should not hide the custom category").
-- Each line is a bar, group, quest, moved or entry line. None while the tracker is collapsed. Bars and
-- groups carry the quests they show or hold. Also returns how many quests show and how many there are. into: the
-- tracker's own state, kept from one layout to the next (stateOf, above), or nil.
function Layout.Lines(tree, open, view, into)
    local s = stateOf(into)
    s.open, s.view, s.searching, s.total, s.shownTotal = open, view, view and view.searching, 0, 0
    local lines = s.lines
    if not open.tracker then
        s.open, s.view = nil, nil
        return lines, 0, 0
    end
    local searching = s.searching

    -- Suivi shows with no groups too, so its + can start the first one, and while filtering, as a quest dropped on
    -- it starts a group.
    local mine = tree[1]
    local mineGroups, mineQuests = prepare(s, mine)
    local mineOpen = (searching and #mineQuests > 0) or open.categories.mine == true
    bar(s, "mine", true, mineOpen, mineQuests, (#mineQuests > 0 or #mine.groups > 0) and counted(s, mineQuests) or "")
    if mineOpen then
        groupLines(s, mine, mineGroups)
    end

    local sections, journalQuests = s.sections and wipe(s.sections) or {}, select(2, listsFor(s, "journal"))
    local sectionPool = s.sectionPool or {}
    for i = 2, #tree do
        local list, all = prepare(s, tree[i])
        if not view or #all > 0 then
            local section = sectionPool[#sections + 1] or {}
            sectionPool[#sections + 1] = section
            section.cat, section.groups, section.all = tree[i], list, all
            sections[#sections + 1] = section
            for _, q in ipairs(all) do
                journalQuests[#journalQuests + 1] = q
            end
        end
    end
    if #sections > 0 then
        bar(s, "journal", true, searching or open.categories.journal == true, journalQuests,
            #journalQuests > 0 and counted(s, journalQuests) or "")
        if searching or open.categories.journal then
            for _, section in ipairs(sections) do
                local catOpen = searching or open.categories[section.cat.id] == true
                bar(s, section.cat.id, false, catOpen, section.all, #section.all > 0 and counted(s, section.all) or "")
                if catOpen then
                    groupLines(s, section.cat, section.groups)
                end
            end
        end
    end
    -- Tracked recipes and achievements, below Journal, open until closed. They aren't quests, so a search or a
    -- filter hides them.
    if not view then
        for _, extra in ipairs(tree.extra or {}) do
            local isOpen = open.categories[extra.id] ~= false
            local line = bar(s, extra.id, true, isOpen, nil, numberOf(#extra.entries))
            line.extra = true
            if isOpen then
                for n, e in ipairs(extra.entries) do
                    local l = add(s, "entry", e.key)
                    l.entry, l.last = e, n == #extra.entries
                end
            end
        end
    end
    -- Lines no longer drawn are let go, from the kept ones (a menu opened on one still has it).
    if s.nodes then
        for _, nodes in pairs(s.nodes) do
            for key, line in pairs(nodes) do
                if line.gen ~= s.gen then
                    nodes[key] = nil
                end
            end
        end
    end
    local shownTotal, total = s.shownTotal, s.total
    s.open, s.view = nil, nil
    return lines, shownTotal, total
end
