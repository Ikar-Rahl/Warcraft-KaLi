-- The options' page « Discussion »: which messages show the folded chat by themselves. Ikar 2026-12-01, of its
-- sketch: "option A, checkbox, not creature, NPC, clearer, also, trigger words before chanels", "What cannaux mean ?",
-- "repli apres shoudl also have an infinit value". The trigger words first, in a box; a kind of message a line, three
-- boxes each under their words; how long the chat stays shown, the slider's top « Jamais »; the page's reset, which
-- leaves the words.
local F = FakeWoW
login()
F.RunTimers()
local L, o, DB = ns.L, ns.db.options, ns.DB
local page = ns.Options.page
local chat = page and page.pages[3]
expect(chat and chat.category and chat.category.parent == page.category and chat.category.name == L.WIN_CHAT,
    "the third page under KaLi HUD's isn't the chat's")
F.PickSettingsPage(chat.category)
F.RunTimers()
local rows = chat.category.frame.rows
local function row(name)
    return F.PageRow(chat.category, name)
end
-- (a kind's line by the game's word for it, the French one here)
local WORDS = { Whisper = "Chuchoter", Raid = "Raid", Guild = "Guilde", Emote = "Emote" }
local function named(kind)
    return row(kind.key == "Channel" and L.OPT_CHAT_CHANNELS or WORDS[kind.key])
end
local KINDS = {}
for _, kind in ipairs(DB.CHAT_KINDS) do
    KINDS[kind.key] = kind
end

-- Its rows, in order: the chat shown while typing (Ikar 2026-12-02: "discussion replier a la saisie shoudl be deplier
-- instead, and in the discussion tab"; it stood on « Comportement et sons », « Discussion repliée à la saisie »), then
-- the messages' heading, the trigger words before the kinds, the three columns' words, a line a kind in the game's
-- words (the channels' saying what they are), the time, the reset
expect(rows[1].row.kind == "check" and rows[1].row.key == "chatPeekOnType" and rows[1].row.name == L.OPT_CHAT_PEEK
    and L.OPT_CHAT_PEEK == "Discussion dépliée à la saisie",
    "the chat's page doesn't open on the chat shown while typing, « Discussion dépliée à la saisie »: "
    .. tostring(rows[1].row.name))
do
    local peek, was = rows[1], ns.db.options.chatPeekOnType
    peek.Check:SetChecked(not was)
    F.RunScript(peek.Check, "OnClick")
    F.RunTimers()
    expect(ns.db.options.chatPeekOnType == not was, "its box on the chat's page doesn't set it")
    ns.db.options.chatPeekOnType = was
    ns.Options.Changed()
end
expect(#rows == 6 + #DB.CHAT_KINDS and rows[2].Title and rows[2].Title:GetText() == L.OPT_CHAT_SHOW_HEAD
    and rows[3].row.name == L.OPT_CHAT_WORDS
    and rows[3].row.kind == "text" and rows[4].row.kind == "captions" and rows[5].row.kind == "checks"
    and rows[#rows - 1].row.name == L.OPT_CHAT_SHOW_TIME and rows[#rows].row.name == L.OPTIONS_DEFAULTS,
    "the chat's page isn't its heading, the trigger words, the columns' words, a line a kind, the time and the reset: "
    .. #rows)
do
    local caps = rows[4].Texts
    expect(caps and #caps == 3 and caps[1]:GetText() == L.OPT_CHAT_SHOW and caps[2]:GetText() == L.OPT_CHAT_SHOW_NPC
        and caps[3]:GetText() == L.OPT_CHAT_SHOW_WORD and L.OPT_CHAT_SHOW_NPC == "PNJ aussi",
        "the columns of the kinds' boxes aren't named « Déplier », « PNJ aussi », « Seulement avec un mot déclencheur »")
    local names = {}
    for i = 5, #rows - 2 do
        names[#names + 1] = rows[i].row.name
    end
    expect(table.concat(names, "|") == "Chuchoter|Groupe|Raid|Instance|Guilde|Officier|Dire|Crier|Emote|"
        .. L.OPT_CHAT_CHANNELS and L.OPT_CHAT_CHANNELS:find("Général", 1, true) ~= nil,
        "the kinds aren't in the game's words, the channels' saying what they are: " .. table.concat(names, "|"))
end

-- Where they stand: a kind's three boxes in three columns, each column's word over its boxes; a kind's line closer
-- to the next than the page's other rows
do
    local function x(f)
        return (select(4, f:GetPoint()))
    end
    local whisper, caps = row("Chuchoter"), rows[4].Texts
    local b1, b2, b3 = x(whisper.Checks[1]), x(whisper.Checks[2]), x(whisper.Checks[3])
    expect(b2 - b1 == b3 - b2 and b2 - b1 >= 100, "a kind's three boxes don't stand in three columns: "
        .. tostring(b1) .. " " .. tostring(b2) .. " " .. tostring(b3))
    expect(x(caps[1]) >= b1 and x(caps[1]) - b1 < 15 and x(caps[2]) - b2 == x(caps[1]) - b1
        and x(caps[3]) - b3 == x(caps[1]) - b1, "the columns' words don't each stand over their column's boxes")
    expect(whisper:GetHeight() < row(L.OPT_CHAT_WORDS):GetHeight(),
        "a kind's line is as far from the next as the page's other rows")
end

-- A kind's line: its boxes as its options stand; no box for the NPCs where the game has no such messages; the two
-- others greyed while the first is unticked; each sets its own option, a click on the name the first
do
    local whisper, raid, guild = named(KINDS.Whisper), named(KINDS.Raid), named(KINDS.Guild)
    expect(whisper and raid and guild and whisper.Checks[1]:GetChecked() == true and whisper.Checks[2]:GetChecked() == true
        and whisper.Checks[3]:GetChecked() == false and guild.Checks[3]:GetChecked() == true,
        "a kind's boxes aren't ticked as its options stand")
    expect(raid.Checks[2] == nil and raid.Checks[3] ~= nil and guild.Checks[2] == nil and whisper.Checks[2] ~= nil,
        "a kind with no NPCs' messages has a box for them, or one with some has none")
    whisper.Checks[1]:SetChecked(false)
    F.RunScript(whisper.Checks[1], "OnClick")
    F.RunTimers()
    expect(o.chatShowWhisper == false and whisper.Checks[2]:IsEnabled() == false and whisper.Checks[3]:IsEnabled() == false
        and whisper.Checks[1]:IsEnabled() ~= false,
        "a kind's first box doesn't set its option, or its two others aren't greyed while it is unticked")
    F.RunScript(whisper.Hover, "OnMouseUp", "LeftButton")
    F.RunTimers()
    expect(o.chatShowWhisper == true and whisper.Checks[1]:GetChecked() == true and whisper.Checks[2]:IsEnabled() ~= false,
        "a click on a kind's name doesn't tick its first box, or its others stay greyed")
    whisper.Checks[2]:SetChecked(false)
    F.RunScript(whisper.Checks[2], "OnClick")
    whisper.Checks[3]:SetChecked(true)
    F.RunScript(whisper.Checks[3], "OnClick")
    F.RunTimers()
    expect(o.chatShowWhisperNpc == false and o.chatShowWhisperWord == true and o.chatShowWhisper == true,
        "a kind's boxes for the NPCs and for a trigger word don't each set their own option")
    -- greyed, its name doesn't tick it either (Ikar 2026-12-01: "gryed unclickable abviously")
    local first = whisper.row.boxes[1]
    first.enabled = function()
        return false
    end
    chat:Refresh()
    F.RunScript(whisper.Hover, "OnMouseUp", "LeftButton")
    F.RunTimers()
    expect(o.chatShowWhisper == true, "a click on a line's name ticks its first box while it is greyed")
    first.enabled = nil
    chat:Refresh()
    -- the emote's third box: an emote aimed at you, not a trigger word ("for emote, the trigegr worlds rule shoudl be
    -- replaced by the "emote targeting you"")
    expect(named(KINDS.Emote).row.boxes[3].tip == L.OPT_CHAT_SHOW_TARGET_TIP
        and guild.row.boxes[3].tip == L.OPT_CHAT_SHOW_WORD_TIP,
        "the emote's third box doesn't say it asks for an emote aimed at you, or another kind's does")
end

-- The trigger words: the list as it stands; typed and the box left, kept (its own words alone saved); Escape puts
-- back what stood
do
    local words = row(L.OPT_CHAT_WORDS)
    local box = words and words.Box
    expect(box and box.autoFocus == false, "the trigger words' box takes the keyboard as soon as the page shows")
    expect(box and box:GetText() == "Ikar, Rahl" and words.Hint and words.Hint:GetText() == L.OPT_CHAT_WORDS_HINT,
        "the trigger words' box doesn't start with the character's first name and surname, or lacks its hint: "
        .. tostring(box and box:GetText()))
    expect(box.maxLetters == nil, "the trigger words' box holds fewer letters than a list kept")
    box:SetText("Ikar, Rahl,clé ; IKAR")
    box:HighlightText()
    F.RunScript(box, "OnEditFocusLost")
    F.RunTimers()
    local mine = ns.db.chatWords[ns.CharKey()]
    expect(mine == "Ikar, Rahl, clé" and box:GetText() == "Ikar, Rahl, clé",
        "the words typed aren't kept as the character's once the box is left, or the box doesn't show the list as "
        .. "kept: " .. tostring(mine) .. " / " .. tostring(box:GetText()))
    expect(not box.highlighted, "the box left, its text stays selected")
    box:SetText("tout autre chose")
    F.RunScript(box, "OnEscapePressed")
    F.RunTimers()
    expect(ns.db.chatWords[ns.CharKey()] == "Ikar, Rahl, clé" and box:GetText() == "Ikar, Rahl, clé",
        "Escape doesn't put the trigger words back")
end

-- The time: seconds, its top « Jamais »
do
    local time = row(L.OPT_CHAT_SHOW_TIME)
    expect(time and time.row.min == 3 and time.row.step == 1 and time.row.max == DB.CHAT_SHOW_FOREVER
        and time.row.format(3) == "3 s" and time.row.format(15) == "15 s"
        and time.row.format(DB.CHAT_SHOW_FOREVER) == ns.G("NEVER", "Jamais"),
        "the time of the chat shown isn't in seconds up to « Jamais »")
    time.Slider:SetValue(30)
    F.RunTimers()
    expect(o.chatShowTime == 30, "the time's slider doesn't set its option: " .. tostring(o.chatShowTime))
end

-- The reset, asked first: every box and the time back as they start; the words, the player's own, left
do
    local reset = row(L.OPTIONS_DEFAULTS)
    -- (nothing on this page is drawn by the HUD: a change draws nothing again, the reset neither)
    local applied, apply = 0, ns.ApplyAll
    ns.ApplyAll = function(...)
        applied = applied + 1
        return apply(...)
    end
    local guildWord = named(KINDS.Guild).Checks[3]
    guildWord:SetChecked(false)
    F.RunScript(guildWord, "OnClick")
    F.RunTimers()
    expect(o.chatShowGuildWord == false and applied == 0, "a box of the chat's page draws the HUD again: " .. applied)
    o.chatShowGuildWord, o.chatShowEmote, o.chatShowEmoteWord = false, false, false
    F.popup = nil
    F.RunScript(reset.Button, "OnClick")
    F.RunTimers()
    expect(F.popup ~= nil and o.chatShowGuildWord == false, "the chat's page is reset without asking first")
    if F.popup then
        F.AcceptPopup()
    end
    F.RunTimers()
    local whisper = named(KINDS.Whisper)
    expect(o.chatShowWhisperNpc == true and o.chatShowWhisperWord == false and o.chatShowGuildWord == true
        and o.chatShowEmote == true and o.chatShowEmoteWord == true and o.chatShowTime == DB.DEFAULTS.chatShowTime and whisper.Checks[2]:GetChecked() == true,
        "the page's reset doesn't put the kinds' boxes and the time back as they start")
    expect(ns.db.chatWords[ns.CharKey()] == "Ikar, Rahl, clé", "the page's reset takes the character's trigger words away")
    expect(applied == 0, "the chat's page's reset draws the HUD again: " .. applied)
    ns.ApplyAll = apply
end
expect(errors() == 0, "the chat's page raises an error: " .. select(2, errors()))
