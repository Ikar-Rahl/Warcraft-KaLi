-- KaLi HUD's page in the game's options (Options > AddOns), reached from the addon compartment, /kh and /kh options.
-- As in KaLi Quest, all visual, margin and minimap settings live in Edit Mode's own dialog (UI/EditPanel.lua), with a
-- button here that opens Edit Mode directly on KaLi HUD; what the HUD does and sounds like is on a page under this
-- one, and which of its parts are on is in both places. It's a page of the addon's own (Shared/Page.lua), in the look
-- of Blizzard's: nothing of it goes into the game's own lists of settings, where the game blames an addon for what its
-- own pages then do (KaLi Quest, 2026-11-12).
local _, ns = ...
local L = ns.L

local Options = {}
ns.Options = Options

local page

-- An option changed here: the info bar's items and the HUD drawn again, and the Edit Mode dialog's row of it while that
-- shows (the four parts' switches are in both: Ikar 2026-11-19, "keep 4, but duplicate in the settings too").
local function changed()
    ns.SafeCall(ns.Items.Update)
    ns.SafeCall(ns.ApplyAll)
    ns.SafeCall(ns.EditPanel.Changed)
    -- (the attributes' lines and cards kept open read again: the mana's regeneration a second's or not)
    if ns.Stats and ns.Stats.Refresh then
        ns.SafeCall(ns.Stats.Refresh)
    end
end

-- An option's row, by its key: a check box, a slider between its range's ends, a choice among values. Each sets its
-- option when it differs, and back to its default with the page's reset.
local function check(key, name, tip)
    return { kind = "check", key = key, name = name, tip = tip,
        get = function()
            return ns.db.options[key] == true
        end,
        set = function(value)
            if (ns.db.options[key] == true) ~= value then
                ns.db.options[key] = value
                changed()
            end
        end }
end
-- (after: what follows a change, the HUD drawn again unless given)
local function slider(key, name, step, format, tip, after)
    local range = ns.DB.RANGES[key]
    return { kind = "slider", key = key, name = name, tip = tip, min = range[1], max = range[2], step = step,
        format = format,
        get = function()
            return ns.db.options[key]
        end,
        set = function(value)
            if ns.db.options[key] ~= value then
                ns.db.options[key] = value
                if after then
                    after()
                else
                    changed()
                end
            end
        end }
end
-- A sound among its kind's, or none: one picked plays as it would; one put back by the reset doesn't. A button by it
-- plays the one picked again (Ikar 2026-11-20: "the two sounds shoudl have a play button next"), greyed on « Aucun »,
-- its tooltip the game's words for it (the Cooldown Viewer's).
local function sound(key, name, sounds, order, prefix, tip)
    local values = { { "none", L.SOUND_none } }
    for _, id in ipairs(order) do
        values[#values + 1] = { id, L[prefix .. id] }
    end
    return { kind = "choice", key = key, name = name, tip = tip, values = values,
        playTip = ns.G("COOLDOWN_VIEWER_SETTINGS_ALERT_MENU_PLAY_SAMPLE", L.SOUND_PLAY),
        play = function()
            ns.PlaySoundOf(sounds, ns.db.options[key], true)
        end,
        canPlay = function()
            return sounds[ns.db.options[key]] ~= nil
        end,
        get = function()
            return ns.db.options[key]
        end,
        set = function(value, quiet)
            if ns.db.options[key] ~= value then
                ns.db.options[key] = value
                if not quiet then
                    ns.PlaySoundOf(sounds, value, true)
                end
                changed()
            end
        end }
end
-- A page's reset: each of its options' rows back to its default, asked first (ns.Ask), the page named.
local function reset(list, page)
    return { kind = "button", name = L.OPTIONS_DEFAULTS, text = ns.G("RESET", "Réinitialiser"), tip = L.OPTIONS_DEFAULTS_TIP,
        click = function()
            ns.Ask(string.format(L.OPTIONS_DEFAULTS_ASK, page), function()
                for _, row in ipairs(list) do
                    if row.key then
                        row.set(ns.DB.DEFAULTS[row.key], true)
                    end
                    -- (a line of several boxes: each its own option)
                    for _, box in ipairs(row.boxes or {}) do
                        if box and box.key then
                            box.set(ns.DB.DEFAULTS[box.key])
                        end
                    end
                end
                -- (the page's controls as they now stand: an option that draws nothing set nothing else going)
                Options.Changed()
            end)
        end }
end

local function seconds(value)
    return value == 0 and L.OFF or string.format(L.SECONDS, value)
end

-- The page's rows, in its order, asked for when it first shows: the way to Edit Mode, where the look is set; which of
-- the HUD's parts are on, as in Edit Mode's dialog; then a bug's report, which carries the addon's state (its row of
-- its own gone, Ikar 2026-11-20: "Diagnose can be removed, it is i nthe report bug"). Each page as tall as
-- the game's options show without scrolling, which a page of an addon's own doesn't: hence the pages under it.
local function rows()
    return {
        { kind = "header", text = L.OPTIONS_LOOK },
        { kind = "button", name = L.OPTION_EDIT_MODE, text = ns.G("HUD_EDIT_MODE_MENU", "Mode Édition"),
            tip = L.OPTION_EDIT_MODE_TIP, click = ns.EditFrame.OpenEditMode },
        { kind = "header", text = L.OPTIONS_PARTS },
        check("plate", L.OPT_PLATE, L.OPT_PLATE_TIP),
        check("minimap", L.OPT_MINIMAP, L.OPT_MINIMAP_TIP),
        -- (each by the same name as in Edit Mode's dialog: the review of 2026-11-20, one thing one name)
        check("windowFold", L.OPT_WIN_FOLD, L.OPT_WIN_FOLD_TIP),
        check("infoBar", L.OPT_INFO_BAR, L.OPT_INFO_BAR_TIP),
        { kind = "header", text = L.DIAG_TITLE },
        { kind = "button", name = L.REPORT_TITLE, text = L.REPORT_OPEN, tip = L.REPORT_OPEN_TIP, click = ns.Report.Open },
    }
end

-- The page under it, « Préréglages » (Core/Sets.lua, UI/SetWindow.lua; Ikar 2026-11-19: "this should go into the
-- setting windows, not the edit mode"): whether this character plays on settings of its own, as the game's own
-- « Raccourcis clavier propres au personnage »; the sets kept in a dropdown, what can be done to the one picked under
-- it, each button greyed while it can't (Ikar, the same day: "vos prereglage can't be a drop down with button in it
-- own section ? Grayed when innactive"), and a shared text taken as one more. The settings as they are first, in one
-- section (Ikar 2026-11-20: "the first checkbox and the two (save and share) should be combined into one"): this
-- character's own or not, kept as one more set, shared.
local function setRows()
    local W = ns.SetWindow
    -- a button under the dropdown: what it does to the one picked, greyed while that can't be done
    local function pick(text, what, tip)
        return { text = text, tip = tip, enabled = function()
            return W.Can(what)
        end, click = function()
            W.Do(what)
        end }
    end
    return {
        { kind = "header", text = L.SET_CURRENT },
        { kind = "check", name = L.SET_OWN, tip = L.SET_OWN_TIP,
            get = function()
                return ns.Sets.Own()
            end,
            -- back on the account's, all it has set is replaced: asked first, as the game asks for its key bindings,
            -- the box staying ticked until the answer
            set = function(value)
                if value then
                    ns.Sets.SetOwn(true)
                    return
                end
                local name = UnitName("player") or "?"
                ns.Ask(string.format(L.SET_OWN_ASK, name, string.format(L.SET_OWN_KEPT, name)), function()
                    ns.Sets.SetOwn(false)
                    Options.Changed()
                end)
            end },
        { kind = "button", name = L.SET_SAVE_NAME, text = L.SET_SAVE, tip = L.SET_SAVE_TIP, click = W.AskSave },
        -- (Ikar 2026-11-19, of the export: "it is quite convoluted": the settings as they are, in one click, without
        -- keeping them as a set first)
        { kind = "button", name = L.SET_SHARE_NAME, text = L.SET_SHARE_GO, tip = L.SET_SHARE_TIP,
            click = W.ShareCurrent },
        { kind = "header", text = L.SET_YOURS },
        { kind = "choice", name = L.SET_PICK_NAME, tip = L.SET_CHOOSE_TIP, empty = L.SET_CHOOSE,
            values = W.Choices, get = W.PickedValue, set = W.Pick },
        { kind = "buttons", buttons = {
            pick(L.SET_APPLY_GO, "apply", L.SET_APPLY_TIP), pick(L.SET_UPDATE, "update", L.SET_UPDATE_TIP),
            pick(L.SET_RENAME, "rename"), pick(L.SET_SHARE_GO, "share"), pick(L.SET_DELETE, "delete"),
        } },
        { kind = "button", name = L.SET_FROM_TEXT, text = L.SET_IMPORT, tip = L.SET_IMPORT_TIP, click = W.AskImport },
    }
end

-- The page under it, « Comportement et sons »: what the HUD does by itself and what it sounds like, which Edit Mode's
-- dialog held (Ikar 2026-11-19: "see options in the edit mode, should some go to the settings instead ?"; what is set
-- while looking at it stays there). Not what one element of the bar has of its own: the bags' free slots and the
-- gold's copper are in their right-click, the padlock opens and shuts on itself and in the bar's menu (Ikar
-- 2026-11-20: "some settings shoudl be a component option in it right click instead of a addon option").
local function behaviourRows()
    local list = {
        { kind = "header", text = L.OPTIONS_BEHAVIOUR_HEAD },
        slider("minimapAutoZoom", L.OPT_MM_AUTOZOOM, 1, seconds, L.OPT_MM_AUTOZOOM_TIP),
        check("meterUnfoldCombat", L.OPT_METER_COMBAT, L.OPT_METER_COMBAT_TIP),
        check("folderCombatClose", L.OPT_FOLDER_COMBAT, L.OPT_FOLDER_COMBAT_TIP),
        check("hideExternalXP", L.OPT_HIDE_EXT_XP, L.OPT_HIDE_EXT_XP_TIP),
        check("manaPerSecond", L.OPT_MANA_PER_SECOND, L.OPT_MANA_PER_SECOND_TIP),
        { kind = "header", text = L.OPTIONS_SOUNDS },
        check("foldAnim", L.OPT_FOLD_ANIM, L.OPT_FOLD_ANIM_TIP),
        sound("foldSound", L.OPT_FOLD_SOUND, ns.FOLD_SOUNDS, ns.FOLD_SOUND_ORDER, "FOLD_SOUND_", L.OPT_FOLD_SOUND_TIP),
        sound("folderSound", L.OPT_FOLDER_SOUND, ns.FOLDER_SOUNDS, ns.FOLDER_SOUND_ORDER, "FOLDER_SOUND_",
            L.OPT_FOLDER_SOUND_TIP),
    }
    list[#list + 1] = reset(list, L.OPTIONS_BEHAVIOUR)
    return list
end

-- « Discussion »: which messages show the folded chat by themselves (UI/Windows.lua). Ikar 2026-12-01: "let's have
-- option, first, by type, then, for each type "including NCP", and "Only when your are trigger words" one list of
-- trigger words, by default your first and last name"; of its sketch: "option A, checkbox, not creature, NPC, clearer,
-- also, trigger words before chanels", "What cannaux mean ?", "repli apres shoudl also have an infinit value". So:
-- the trigger words first, typed in a box; then a kind of message a line, in the game's own words for them (the
-- channels' with two of them named), three boxes each: shown for it, for the NPCs' too where the game has such
-- messages, only with a trigger word (those two greyed while the first is unticked); then how long it stays, the
-- slider's top « Jamais ». The page's reset leaves the words, which are the player's own. Nothing of the messages'
-- rows is drawn by the HUD: a change draws nothing again (each did, the reset thirty-one times in a row: the review of
-- 2026-12-01). First on the page, the chat shown while typing, which the plate draws. The words are the character's own; the emote's third box asks for one aimed at you.
local CHAT_KIND_NAMES = { Whisper = "Chuchoter", Party = "Groupe", Raid = "Raid", Instance = "Instance",
    Guild = "Guilde", Officer = "Officier", Say = "Dire", Yell = "Crier", Emote = "Emote" }
local function chatTime(value)
    return value >= ns.DB.CHAT_SHOW_FOREVER and ns.G("NEVER", "Jamais") or string.format(L.SECONDS, value)
end
local function chatRows()
    local function box(key, tip, enabled)
        return { key = key, tip = tip, enabled = enabled,
            get = function()
                return ns.db.options[key] == true
            end,
            set = function(value)
                ns.db.options[key] = value == true
            end }
    end
    local list = {
        -- (the folded chat shown while a line is typed: with what else shows it, here since 2026-12-02, Ikar: "in the
        -- discussion tab"; it stood on « Comportement et sons »)
        check("chatPeekOnType", L.OPT_CHAT_PEEK, L.OPT_CHAT_PEEK_TIP),
        { kind = "header", text = L.OPT_CHAT_SHOW_HEAD },
        { kind = "text", name = L.OPT_CHAT_WORDS, tip = L.OPT_CHAT_WORDS_TIP, hint = L.OPT_CHAT_WORDS_HINT,
            get = function()
                return table.concat(ns.Windows.Words(), ", ")
            end,
            set = function(text)
                ns.Windows.SetWords(text)
            end },
        { kind = "captions", texts = { L.OPT_CHAT_SHOW, L.OPT_CHAT_SHOW_NPC, L.OPT_CHAT_SHOW_WORD } },
    }
    for _, kind in ipairs(ns.DB.CHAT_KINDS) do
        local function on()
            return ns.db.options[kind.show] == true
        end
        list[#list + 1] = { kind = "checks", tight = true, tip = L.OPT_CHAT_SHOW_TIP,
            name = kind.key == "Channel" and L.OPT_CHAT_CHANNELS or ns.G(kind.label, CHAT_KIND_NAMES[kind.key]),
            boxes = {
                box(kind.show, L.OPT_CHAT_SHOW_TIP),
                kind.showNpc and box(kind.showNpc, L.OPT_CHAT_SHOW_NPC_TIP, on) or false,
                box(kind.showWord, kind.target and L.OPT_CHAT_SHOW_TARGET_TIP or L.OPT_CHAT_SHOW_WORD_TIP, on),
            } }
    end
    list[#list + 1] = slider("chatShowTime", L.OPT_CHAT_SHOW_TIME, 1, chatTime, L.OPT_CHAT_SHOW_TIME_TIP, function() end)
    list[#list + 1] = reset(list, L.WIN_CHAT)
    return list
end

function Options.Register()
    if page then
        return
    end
    page = ns.Page.New({ name = ns.TITLE, rows = rows, pages = {
        { name = L.SET_TITLE, rows = setRows },
        { name = L.OPTIONS_BEHAVIOUR, rows = behaviourRows },
        { name = L.WIN_CHAT, rows = chatRows },
    } })
    Options.page = page
end

-- The game's options can't open in a fight: the page says so, with the game's own line (Shared/Page.lua).
function Options.Open()
    return page ~= nil and page:Open()
end

-- An option of the page changed elsewhere (the info bar's padlock), while the page shows.
function Options.Changed()
    if page then
        page:Refresh()
        for _, under in ipairs(page.pages) do
            under:Refresh()
        end
    end
end

function KaLiHUD_OnAddonCompartmentClick()
    if not ns.db then
        ns.Say(string.format(L.DB_REFUSED, tostring(ns.disabled)))
        return
    end
    if ns.Frames.IsEditing() then
        ns.SafeCall(ns.EditFrame.Select)
    else
        ns.SafeCall(Options.Open)
    end
end

function KaLiHUD_OnAddonCompartmentEnter(_, button)
    ns.SafeCall(function()
        GameTooltip:SetOwner(button, "ANCHOR_LEFT")
        GameTooltip:SetText(ns.TITLE)
        GameTooltip:AddLine(L.COMPARTMENT_CLICK, 1, 1, 1)
        GameTooltip:Show()
    end)
end

function KaLiHUD_OnAddonCompartmentLeave(_, button)
    if GameTooltip:GetOwner() == button then
        GameTooltip:Hide()
    end
end