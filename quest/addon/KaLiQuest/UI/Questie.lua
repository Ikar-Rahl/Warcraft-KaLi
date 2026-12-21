-- Questie beside the addon, Ikar's rulings of 2026-12-01.
--
-- Its own per-quest menu, under KaLi's: "could we just copy whole per quest questie menu item ? And show them in a
-- separate menu section when rigth clicking on a quest ? As to be as robust as possible agaist future changes." At
-- each right click Questie is asked for the menu its own tracker shows (TrackerMenu:GetMenuForQuest), and its entries
-- follow KaLi's under a divider and a « Questie » title, but those KaLi's menu has and those that act on Questie's
-- tracker alone ("1. b 2. a"), known by Questie's own names for them. An entry Questie adds one day shows by itself.
-- Nothing of Questie's code is copied (GPL-3.0); it's called while the game runs, as its wiki allows other addons
-- (github.com/Questie/Questie/wiki/Module-system), with no promise that it stays.
--
-- Checked in play: "a test in prod, that check that questie api is as expected, and disable the feature when hit an
-- error, with a message in the chat". Once Questie says it's ready (Questie.API, its public part), what the section
-- needs is looked for and a menu built for a quest of the log; at each right click and each click, any error or
-- answer of another form turns the section off for the session, says why in chat, and leaves the option's box
-- unticked and greyed with that reason ("session only, checkbox unticked, grayed, with the error message"). The saved
-- choice isn't touched: the next login checks again.
--
-- Two trackers: "a popup that detect a conflict and propose to either disable questie, kali quest or keep both".
-- Questie's tracker off goes through Questie's own function ("1. a call questie function"), which reloads; KaLi
-- Quest's is its option's box ("2. a"); keeping both is never asked again, on any character ("3. Never again. Global
-- state").
local _, ns = ...
local L = ns.L

local Q = {}
ns.Questie = Q

-- Questie's entries left out, by the names it gives them (Questie's l10n keys): what KaLi's menu has, and what acts on
-- Questie's tracker alone. Its title and its « Annuler » row go too.
Q.LEFT_OUT = { "Share Quest", "Show in Quest Log", "Untrack Quest", "Abandon Quest", "Maximize Quest", "Minimize Quest",
    "Lock Tracker", "Unlock Tracker" }

-- Questie's modules the section and the popup use.
local MODULES = { menu = "TrackerMenu", data = "TrackerData", l10n = "l10n" }

local broken -- why the section is off for this session, or nil
local modules -- Questie's modules, once found
local leftOut -- the left-out entries' texts in Questie's language

local function log(fmt, ...)
    ns.Debug.Log("questie", fmt, ...)
end

-- Questie's globals, read raw: they're its own, and absent without it.
local function questieTable()
    local q = rawget(_G, "Questie")
    return type(q) == "table" and q or nil
end

function Q.Loaded()
    return C_AddOns.IsAddOnLoaded("Questie") and questieTable() ~= nil
end

-- Questie's public "ready", once its database and quests are in.
local function ready()
    local q = questieTable()
    local api = q and rawget(q, "API")
    return type(api) == "table" and api.isReady == true
end

-- The section is turned off for the session: once, said in chat, and the options page shows why.
local function fail(reason)
    if broken then
        return
    end
    broken = tostring(reason)
    log("off for this session: %s", broken)
    ns.Say(string.format(L.QUESTIE_BROKEN_CHAT, broken))
    if ns.Options and ns.Options.Changed then
        ns.Options.Changed()
    end
end

-- Each call into Questie goes through ns.SafeCall: an error is kept with its stack as the addon's own are (/kq errors,
-- and the report the chat line points to), so a report tells Questie's errors from KaLi's.

-- One of Questie's modules, through the loader its wiki names for other addons.
local function import(name)
    local loader = rawget(_G, "QuestieLoader")
    if type(loader) ~= "table" or type(loader.ImportModule) ~= "function" then
        return nil, "QuestieLoader.ImportModule missing"
    end
    local ok, module = ns.SafeCall(loader.ImportModule, loader, name)
    if not ok or type(module) ~= "table" then
        return nil, string.format("module %s: %s", name, tostring(ok and type(module) or module))
    end
    return module
end

-- A text in Questie's language, through its l10n (a table it calls). A miss isn't an error to keep: the check below
-- says it once, and a left-out name it can't give only shows that entry again.
local function translate(l10n, key)
    local ok, text = pcall(l10n, key)
    return ok and type(text) == "string" and text or nil
end

local function findModules()
    if modules then
        return modules
    end
    local found = {}
    for key, name in pairs(MODULES) do
        local module, why = import(name)
        if not module then
            return nil, why
        end
        found[key] = module
    end
    if type(found.menu.GetMenuForQuest) ~= "function" then
        return nil, "TrackerMenu.GetMenuForQuest missing"
    end
    if type(found.data.RefreshQuest) ~= "function" then
        return nil, "TrackerData.RefreshQuest missing"
    end
    if not translate(found.l10n, "Share Quest") then
        return nil, "l10n doesn't translate"
    end
    leftOut = {}
    for _, key in ipairs(Q.LEFT_OUT) do
        local text = translate(found.l10n, key)
        if text then
            leftOut[text] = true
        end
    end
    leftOut[ns.G("CANCEL", "Annuler")] = true
    modules = found
    return modules
end

-- A menu as Questie's menu builder takes it (QuestieMenuBuilder's MenuBuilderEntry): a list of entries, each with a
-- text, a click, a submenu, a title or a divider, a tick or a grey, in the kinds it gives them. Returns what's wrong.
local KINDS = { text = "string", func = "function", menuList = "table", isTitle = "boolean", isDivider = "boolean",
    keepShownOnClick = "boolean" }
local RESOLVED = { "checked", "disabled" } -- a boolean, or a function giving one
local function shapeProblem(entries, depth)
    if type(entries) ~= "table" then
        return "a menu that isn't a list: " .. type(entries)
    end
    if depth > 4 then
        return "menus nested past 4"
    end
    for i, e in ipairs(entries) do
        if type(e) ~= "table" then
            return string.format("entry %d is a %s", i, type(e))
        end
        for field, kind in pairs(KINDS) do
            if e[field] ~= nil and type(e[field]) ~= kind then
                return string.format("entry %d's %s is a %s", i, field, type(e[field]))
            end
        end
        for _, field in ipairs(RESOLVED) do
            local v = e[field]
            if v ~= nil and type(v) ~= "boolean" and type(v) ~= "function" then
                return string.format("entry %d's %s is a %s", i, field, type(v))
            end
        end
        if not (e.isDivider or type(e.text) == "string") then
            return string.format("entry %d has no text", i)
        end
        if e.menuList then
            local problem = shapeProblem(e.menuList, depth + 1)
            if problem then
                return problem
            end
        end
    end
end

-- Questie's menu for a quest of the log, or nil and why. A quest Questie doesn't know answers nil and no reason.
local function questieMenu(questID)
    local m, why = findModules()
    if not m then
        return nil, why
    end
    local ok, quest = ns.SafeCall(m.data.RefreshQuest, questID)
    if not ok then
        return nil, "TrackerData.RefreshQuest: " .. tostring(quest)
    end
    if quest == nil then
        return nil
    end
    if type(quest) ~= "table" then
        return nil, "TrackerData.RefreshQuest gave a " .. type(quest)
    end
    local built, entries = ns.SafeCall(m.menu.GetMenuForQuest, m.menu, quest)
    if not built then
        return nil, "TrackerMenu.GetMenuForQuest: " .. tostring(entries)
    end
    local problem = shapeProblem(entries, 1)
    if problem then
        return nil, "TrackerMenu.GetMenuForQuest: " .. problem
    end
    return entries
end

-- The check once Questie says it's ready: its public "ready", what the section needs, then a menu built for the log's
-- first quest.
function Q.Check()
    if broken then
        return
    end
    if not ready() then
        fail("Questie.API.isReady not true once Questie said it's ready")
        return
    end
    local _, why = findModules()
    if why then
        fail(why)
        return
    end
    for i = 1, C_QuestLog.GetNumQuestLogEntries() do
        local id = C_QuestLog.GetQuestIDForLogIndex(i)
        if id and id ~= 0 then
            local entries, problem = questieMenu(id)
            if problem then
                fail(problem)
            else
                log("checked on quest %d: %d entries", id, entries and #entries or 0)
            end
            return
        end
    end
end

-- The option's state, for the options page: on and usable, or why not.
function Q.Usable()
    return Q.Loaded() and not broken
end

function Q.Enabled()
    return ns.db and ns.db.options.questieMenu and Q.Usable() and ready()
end

function Q.Tip()
    if not Q.Loaded() then
        return L.OPTION_QUESTIE_TIP .. "\n\n" .. L.QUESTIE_NOT_LOADED
    elseif broken then
        return L.OPTION_QUESTIE_TIP .. "\n\n" .. string.format(L.QUESTIE_BROKEN, broken)
    end
    return L.OPTION_QUESTIE_TIP
end

function Q.Broken()
    return broken
end

-- Questie's value (a boolean or a function giving one), or nil when asking it failed: the section is then off.
local function resolve(value, what)
    if type(value) ~= "function" then
        return value
    end
    local ok, result = ns.SafeCall(value)
    if not ok then
        fail(what .. ": " .. tostring(result))
        return nil
    end
    return result
end

-- What a click on an entry does: Questie's own, guarded, then the menu closes or redraws as Questie's builder does.
local function responder(e)
    return function(_, input)
        if broken then
            return MenuResponse and MenuResponse.CloseAll
        end
        local response
        if e.func then
            local ok, result = ns.SafeCall(e.func, input and input.buttonName)
            if not ok then
                fail(string.format("%s: %s", tostring(e.text), tostring(result)))
                return MenuResponse and MenuResponse.CloseAll
            end
            response = result
        end
        if type(response) == "number" then
            return response
        end
        if e.keepShownOnClick then
            return MenuResponse and MenuResponse.Refresh
        end
        return MenuResponse and MenuResponse.CloseAll
    end
end

local function label(e)
    if e.icon then
        return "|T" .. tostring(e.icon) .. ":16|t " .. e.text
    end
    return e.text
end

local function addEntries(parent, entries)
    for _, e in ipairs(entries) do
        if e.isDivider then
            parent:CreateDivider()
        elseif e.isTitle then
            parent:CreateTitle(e.text)
        else
            local d
            if e.menuList then
                d = parent:CreateButton(label(e))
                addEntries(d, e.menuList)
            elseif e.checked ~= nil then
                d = parent:CreateCheckbox(label(e), function()
                    return resolve(e.checked, "checked") and true or false
                end, responder(e))
            else
                d = parent:CreateButton(label(e), responder(e))
            end
            if e.disabled ~= nil and d and d.SetEnabled then
                d:SetEnabled(function()
                    return not resolve(e.disabled, "disabled")
                end)
            end
            -- as Questie's own builder: an entry that takes a right click too, and what Questie does to its button
            -- each time it is drawn (both were left out, the review of 2026-12-21)
            if d and d.AddInitializer then
                if e.registerForRightClick then
                    d:AddInitializer(function(button)
                        button:RegisterForClicks("LeftButtonUp", "RightButtonUp")
                    end)
                end
                if type(e.initializer) == "function" then
                    d:AddInitializer(function(button)
                        local ok, err = ns.SafeCall(e.initializer, button)
                        if not ok then
                            fail(string.format("%s: %s", tostring(e.text), tostring(err)))
                        end
                    end)
                end
            end
        end
    end
end

-- Questie's entries kept for the section: its title, « Annuler » and the left-out ones go, and the dividers that
-- would then start or end it, or stand two in a row.
local function kept(entries)
    local out = {}
    for _, e in ipairs(entries) do
        local keep = not e.isTitle and not (e.text and leftOut[e.text])
        if e.isDivider and (#out == 0 or out[#out].isDivider) then
            keep = false
        end
        if keep then
            out[#out + 1] = e
        end
    end
    while #out > 0 and out[#out].isDivider do
        out[#out] = nil
    end
    return out
end

local function addSection(description, questID)
    local entries, problem = questieMenu(questID)
    if problem then
        fail(problem)
        return
    end
    local list = entries and kept(entries)
    if not list or #list == 0 then
        return
    end
    description:CreateDivider()
    description:CreateTitle(L.QUESTIE_TITLE)
    addEntries(description, list)
end

-- The section, at the bottom of a quest's menu. Nothing when the option is off, Questie isn't ready or doesn't know
-- the quest. An error of the addon's own in building it turns it off too, as Questie's do: the menu above stays whole.
function Q.AddSection(description, questID)
    if not Q.Enabled() then
        return
    end
    local ok, err = ns.SafeCall(addSection, description, questID)
    if not ok then
        fail("KaLi Quest: " .. tostring(err))
    end
end

-- Two trackers ----------------------------------------------------------------------------------------------

-- Questie's tracker on, as its own saved setting says: read only.
local function questieTracks()
    local q = questieTable()
    local db = q and rawget(q, "db")
    local profile = type(db) == "table" and db.profile
    return type(profile) == "table" and profile.trackerEnabled == true
end

function Q.Conflict()
    return Q.Loaded() and questieTracks() and ns.db and ns.db.options.tracker == true and not (ns.account and ns.account.questieKeepBoth)
end

-- « Désactiver celui de Questie »: Questie's own switch, which empties its own lists of tracked quests and reloads.
-- Questie 12.12 saves its setting off before anything else: when the switch fails after that, the tracker is off but
-- still shows until a reload, and the chat line says so rather than send the player to an option already unticked.
local function questieOff()
    local tracker, err = import("QuestieTracker")
    local ok = false
    if tracker and type(tracker.Disable) ~= "function" then
        err = "QuestieTracker.Disable missing"
    elseif tracker then
        ok, err = ns.SafeCall(tracker.Disable, tracker)
    end
    if not ok then
        log("Questie's tracker not turned off: %s", tostring(err))
        if questieTracks() then
            ns.Say(string.format(L.QUESTIE_OFF_FAILED, tostring(err)))
        else
            ns.Say(L.QUESTIE_OFF_RELOAD)
        end
    end
end

-- « Désactiver KaLi Quest »: its tracker's box unticked, as on the options page.
local function kaliOff()
    ns.db.options.tracker = false
    ns.Tracker.SetEnabled(false)
    ns.Options.Changed()
    ns.Say(L.QUESTIE_KALI_OFF)
end

local function keepBoth()
    if ns.account then
        ns.account.questieKeepBoth = true
    end
end

function Q.AskConflict()
    if not (StaticPopupDialogs and StaticPopup_Show) then
        return
    end
    StaticPopupDialogs.KALIQUEST_QUESTIE = StaticPopupDialogs.KALIQUEST_QUESTIE or {
        text = "%s",
        button1 = L.QUESTIE_OFF_QUESTIE,
        button2 = L.QUESTIE_OFF_KALI,
        button3 = L.QUESTIE_KEEP_BOTH,
        selectCallbackByIndex = true,
        OnButton1 = function()
            ns.SafeCall(questieOff)
        end,
        OnButton2 = function()
            ns.SafeCall(kaliOff)
        end,
        OnButton3 = function()
            ns.SafeCall(keepBoth)
        end,
        timeout = 0,
        whileDead = 1,
        hideOnEscape = 1,
    }
    StaticPopup_Show("KALIQUEST_QUESTIE", L.QUESTIE_CONFLICT)
end

-- Out of a fight: Questie's switch reloads, and the popup shouldn't come up mid-pull. The fight's end is listened to
-- once, then let go.
local function askAfterFight()
    ns.Off("PLAYER_REGEN_ENABLED", askAfterFight)
    if not Q.asked and Q.Conflict() then
        Q.asked = true
        Q.AskConflict()
    end
end

local function askWhenFree()
    if not Q.Conflict() then
        return
    end
    if InCombatLockdown() then
        ns.Off("PLAYER_REGEN_ENABLED", askAfterFight)
        ns.On("PLAYER_REGEN_ENABLED", askAfterFight)
        return
    end
    Q.asked = true
    Q.AskConflict()
end

-- At login, once Questie says it's ready (its public RegisterOnReady). A Questie without it (older, or changed) can't
-- say when its menu may be asked for: the section is off for the session, said in chat, and the question of two
-- trackers, which needs only Questie's saved setting, is asked at once.
local function onReady()
    ns.Later("questie", function()
        Q.Check()
        if not Q.asked then
            askWhenFree()
        end
    end)
end

function Q.Start()
    if not Q.Loaded() then
        return
    end
    local api = rawget(questieTable(), "API")
    if type(api) ~= "table" or type(api.RegisterOnReady) ~= "function" then
        fail("Questie.API.RegisterOnReady missing")
    else
        local ok, err = ns.SafeCall(api.RegisterOnReady, onReady)
        if ok then
            return
        end
        fail("Questie.API.RegisterOnReady: " .. tostring(err))
    end
    onReady()
end

-- For the tests: what the session holds, forgotten.
function Q.Reset()
    ns.Off("PLAYER_REGEN_ENABLED", askAfterFight)
    broken, modules, leftOut, Q.asked = nil, nil, nil, nil
end
