-- Reads the game's quest log into plain records. The only file that walks C_QuestLog's rows.
local _, ns = ...

local QuestLog = {}
ns.QuestLog = QuestLog

-- What doesn't change while a quest is in the log is read from the game once, as Blizzard's own tracker does (its
-- QuestCache, Blizzard_ObjectAPI's Quest.lua, reads C_QuestLog.GetInfo once a quest and keeps it all but the index and
-- what the map and the log's headers change): GetInfo makes a table of 27 fields at each call, and a log of 25 quests
-- read at each of its events made 42 KB of them (the profile of 2026-11-27). Each quest's record is kept from one read
-- to the next and filled again in place, the rest from calls that make nothing: the quest's ID at its index, a
-- header's title, its sort key read once. A quest the game gave no title yet is read again, and one whose data the game
-- says it loaded (QuestLog.Forget).
local records = {} -- questID -> its record, while the quest is in the log
local skipped = {} -- questID -> true: hidden, a task or a bounty, no log quest
local headerKeys = {} -- a header's title -> its headerSortKey, false for none
local skippedNow = {} -- the read's own: the skipped quests it met

-- A record's fields that only GetInfo gives, from its answer, and its tag's ID, read with them (the game makes a table at
-- each call of GetQuestTagInfo too, and a quest's tag stays as long as the quest).
local function fill(q, info)
    q.title = info.title
    q.level = info.level
    q.difficultyLevel = info.difficultyLevel
    q.suggestedGroup = info.suggestedGroup
    q.frequency = info.frequency
    q.isAutoComplete = info.isAutoComplete
    q.isStory = info.isStory
    local tag = C_QuestLog.GetQuestTagInfo and C_QuestLog.GetQuestTagInfo(q.id)
    q.tagID = type(tag) == "table" and tag.tagID or nil
end

-- A quest read again from the game at the next read: one whose data the game says it loaded (QUEST_DATA_LOAD_RESULT).
-- With no ID, every quest and header: for the offline smoke test, whose log changes what the game never changes of a
-- quest or a header while it's in the log.
function QuestLog.Forget(id)
    if id then
        records[id], skipped[id] = nil, nil
        return
    end
    wipe(records)
    wipe(skipped)
    wipe(headerKeys)
end

-- Returns quests by ID and their IDs in log order, in the tables given (emptied first) or new ones; each quest's record
-- is the same table from one read to the next while it stays in the log. classify(header, key) gives the category, as
-- Categories does. Hidden, task and bounty entries aren't log quests and are skipped.
function QuestLog.Read(classify, quests, order)
    quests, order = quests and wipe(quests) or {}, order and wipe(order) or {}
    wipe(skippedNow)
    local header, headerKey
    local category, headerKind = classify(nil, nil)
    for index = 1, C_QuestLog.GetNumQuestLogEntries() do
        local id = C_QuestLog.GetQuestIDForLogIndex(index)
        if not id or id == 0 then
            -- A header, known by its title once its key was read; or an entry that's neither, read each time.
            local title = C_QuestLog.GetTitleForLogIndex(index)
            local key = title and headerKeys[title]
            if key == nil then
                local info = C_QuestLog.GetInfo(index)
                if info and info.isHeader then
                    header, headerKey = info.title, info.headerSortKey
                    if info.title then
                        headerKeys[info.title] = info.headerSortKey or false
                    end
                    category, headerKind = classify(header, headerKey)
                end
            else
                header, headerKey = title, key or nil
                category, headerKind = classify(header, headerKey)
            end
        elseif skipped[id] then
            skippedNow[id] = true
        else
            local q = records[id]
            if not q or not q.title or q.title == "" then
                local info = C_QuestLog.GetInfo(index)
                if info and (info.isHidden or info.isTask or info.isBounty) then
                    skipped[id], skippedNow[id] = true, true
                elseif info then
                    q = q or { id = id }
                    fill(q, info)
                    records[id] = q
                end
            end
            if q and not skipped[id] then
                q.logIndex = index
                q.header = header
                -- The header's ID, the same in every language. See Categories.
                q.headerKey = headerKey
                q.category = category
                q.headerKind = headerKind
                q.complete = C_QuestLog.IsComplete(id)
                q.failed = C_QuestLog.IsFailed(id)
                -- Any frequency but Default repeats: daily, weekly, or reset by the scheduler.
                q.repeatable = (q.frequency ~= nil and q.frequency ~= ns.Filter.FREQUENCY.Default)
                    or C_QuestLog.IsRepeatableQuest(id) == true
                quests[id] = q
                order[#order + 1] = id
            end
        end
    end
    -- What left the log is let go: read again, from the game, if it comes back.
    for id in pairs(records) do
        if not quests[id] then
            records[id] = nil
        end
    end
    for id in pairs(skipped) do
        if not skippedNow[id] then
            skipped[id] = nil
        end
    end
    return quests, order
end
