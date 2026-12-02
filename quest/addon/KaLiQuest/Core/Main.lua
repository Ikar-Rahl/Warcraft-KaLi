-- Startup and logout. Saved data is first touched in this addon's own ADDON_LOADED, the earliest documented point, so
-- nothing written while files load is lost when the client restores the saved values; and last touched in
-- PLAYER_LOGOUT, the last event before the client writes the files.
local ADDON, ns = ...

local function onAddonLoaded(_, name)
    if name ~= ADDON then
        return
    end
    ns.Off("ADDON_LOADED", onAddonLoaded)
    ns.Debug.Init()
    -- Account-wide, what holds for every character: a choice once made for all (UI/Questie.lua's « Garder les
    -- deux »). Something else than a table found there is left as it is, and nothing is remembered.
    if KaLiQuestDB == nil then
        KaLiQuestDB = {}
    end
    ns.account = type(KaLiQuestDB) == "table" and KaLiQuestDB or nil
    ns.firstRun = KaLiQuestCharDB == nil
    local data, fixedOrReason = ns.DB.Load(KaLiQuestCharDB)
    if not data then
        ns.disabled = fixedOrReason
        ns.Say(string.format(ns.L.DB_REFUSED, fixedOrReason))
        ns.Debug.Log("init", "saved data refused: %s", fixedOrReason)
        return
    end
    KaLiQuestCharDB = data
    ns.db = data
    ns.Debug.Log("init", "%s %s loaded, data v%d, first run %s, repaired %d", ns.TITLE, ns.VERSION, data.version, tostring(ns.firstRun), fixedOrReason)
end
ns.On("ADDON_LOADED", onAddonLoaded)

-- No number the file can't hold is written: refused data, never touched, stays as it is.
ns.On("PLAYER_LOGOUT", function()
    if ns.db then
        local n = ns.DB.BeforeSave(ns.db)
        if n > 0 then
            ns.Debug.Log("init", "%d numbers the file can't hold taken out before saving", n)
        end
    end
end)

ns.On("PLAYER_LOGIN", function()
    if not ns.db then
        return
    end
    local _, classFile = UnitClass("player")
    ns.categories = ns.Categories.New({
        locale = ns.LOCALE,
        classFile = classFile,
        ownClassName = LOCALIZED_CLASS_NAMES_MALE and LOCALIZED_CLASS_NAMES_MALE[classFile],
        areaName = function(areaID)
            return C_Map.GetAreaInfo(areaID)
        end,
    })
    ns.Tracking.Start()
    ns.Tracker.Start()
end)

-- Questie, once it's ready: its entries' check and the question of two trackers (UI/Questie.lua).
ns.On("PLAYER_LOGIN", function()
    if ns.db then
        ns.Questie.Start()
    end
end)

-- Its own handler, so the options page and the compartment's entry exist even if the tracker fails to start.
ns.On("PLAYER_LOGIN", function()
    if ns.db then
        ns.Options.Register()
    end
end)
