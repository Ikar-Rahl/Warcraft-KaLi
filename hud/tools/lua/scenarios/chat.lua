-- Typing unfolds the folded chat, in the box of any window docked with it: with the game's chat style « messagerie
-- instantanée » each window types in its own box, and only the first was heard (the review of 2026-11-18; to see in
-- game). A window that stands apart from the chat isn't the chat's.
local F = FakeWoW
CreateFrame("EditBox", "ChatFrame2EditBox", UIParent)
CreateFrame("Frame", "ChatFrame3", UIParent)
CreateFrame("EditBox", "ChatFrame3EditBox", UIParent)
login()
ns.db.options.chatFolded, ns.db.options.foldAnim, ns.db.options.foldSound = true, false, "none"
ns.ApplyAll()
F.RunTimers()
expect(ns.Windows.Progress("ChatFrame1") == 1, "setup: the chat folded")

F.RunScript(ChatFrame2EditBox, "OnEditFocusGained")
F.RunTimers()
expect(ns.Windows.Progress("ChatFrame1") == 0,
    "typing in the box of a window docked with the chat, the folded chat stays folded")
F.RunScript(ChatFrame2EditBox, "OnEditFocusLost")
F.RunTimers()
expect(ns.Windows.Progress("ChatFrame1") == 1, "the typing over in a docked window's box, the chat isn't folded again")

F.RunScript(ChatFrame3EditBox, "OnEditFocusGained")
F.RunTimers()
expect(ns.Windows.Progress("ChatFrame1") == 1, "typing in a window that stands apart from the chat unfolds the chat")
F.RunScript(ChatFrame3EditBox, "OnEditFocusLost")

F.RunScript(ChatFrame1EditBox, "OnEditFocusGained")
F.RunTimers()
expect(ns.Windows.Progress("ChatFrame1") == 0 and errors() == 0, "typing in the chat's own box, the folded chat stays folded: "
    .. select(2, errors()))
F.RunScript(ChatFrame1EditBox, "OnEditFocusLost")
F.RunTimers()
expect(ns.Windows.Progress("ChatFrame1") == 1, "setup: the typing over, the chat folded again")

-- ---------- A message shows the folded chat ----------
-- Ikar 2026-12-01: "can we make the chat panel auto expand on whispers ? Yells ? Something else ? Separating npc from
-- player yells ?", then: "let's have option, first, by type, then, for each type "including NCP", and "Only when your
-- are trigger words" one list of trigger words, by default your first and last name, list always case insensitive,
-- user may add." The fake's timers wait for their time here (F.holdTickers), which F.PassTime lets pass.
local o, cart = ns.db.options, ns.Windows.Cartouche("ChatFrame1")
local function shown()
    F.RunTimers()
    return ns.Windows.Progress("ChatFrame1") == 0
end
-- A message as the game sends it: its text, its sender, its language, its channel as written, a second name (an
-- emote's target), its flags, its zone channel, its channel's number and name, its language's id, its line, its
-- sender's GUID, its Battle.net sender, whether from a phone, a subtitle, kept for a scene's black bars.
local function message(event, text, guid, channel, zone, target, letterbox, sender)
    F.Fire(event, text, sender or "Mira", "", channel and "2. " .. channel or "", target or "", "", zone or 0,
        channel and 2 or 0, channel or "", 0, 1, guid or "Player-1-000000AA", 0, false, false, letterbox or false)
end
F.holdTickers = true
F.tickers = {}

-- A whisper: shown, still the player's folded chat, for the 15 seconds of its option, counted from the last message
message("CHAT_MSG_WHISPER", "tu viens ?")
expect(shown() and o.chatFolded == true, "a whisper come, the folded chat isn't shown, or is no longer folded for the player")
expect(#F.tickers == 1 and F.tickers[1].delay == 15,
    "the chat shown for a message isn't to fold back after its option's 15 seconds: "
    .. tostring(F.tickers[1] and F.tickers[1].delay))
F.PassTime(14)
expect(shown(), "the chat shown for a message folds back before its time")
message("CHAT_MSG_WHISPER", "alors ?")
expect(#F.tickers == 2 and F.tickers[1].ticker.cancelled,
    "another message come, the time of the chat shown isn't counted from it")
F.PassTime(14)
expect(shown(), "the chat shown for a message folds back 15 seconds after the first message, not the last")
F.PassTime(1)
expect(not shown() and o.chatFolded == true, "its time over, the chat shown for a message isn't folded back")

-- The pointer on it when its time is over: kept, asked again each second, folded back once the pointer is gone
ChatFrame1.mouseOver = true
message("CHAT_MSG_WHISPER", "lis ça")
F.PassTime(15)
expect(shown() and F.tickers[#F.tickers].delay == 1,
    "its time over with the pointer on it, the chat shown for a message folds back, or isn't asked again a second on")
F.PassTime(1)
expect(shown(), "the pointer still on it, the chat shown for a message folds back")
ChatFrame1.mouseOver = nil
F.PassTime(1)
expect(not shown(), "the pointer gone, the chat shown for a message isn't folded back")

-- Its arrow folds it back at once: still the player's folded chat, its timer let go
message("CHAT_MSG_WHISPER", "encore")
expect(shown(), "setup: shown for a whisper")
do
    local asked = #F.tickers
    F.RunScript(cart, "OnClick", "LeftButton")
    expect(not shown() and o.chatFolded == true and F.tickers[asked].ticker.cancelled,
        "the arrow of the chat shown for a message doesn't fold it back, or unfolds it for good, or leaves its timer")
end

-- The count: a message that doesn't show the chat is counted; the chat once shown, for a message or while a line is
-- typed, none is left to count
message("CHAT_MSG_SAY", "Salut !")
message("CHAT_MSG_GUILD", "bonsoir")
F.RunTimers()
expect(cart.title == ns.L.WIN_CHAT .. " (2)",
    "two messages that don't show the folded chat aren't counted: " .. tostring(cart.title))
message("CHAT_MSG_WHISPER", "psst")
expect(shown(), "setup: shown for a whisper")
F.PassTime(15)
expect(not shown() and cart.title == ns.L.WIN_CHAT,
    "the chat shown for a message and folded back, the messages before it are still counted: " .. tostring(cart.title))
message("CHAT_MSG_SAY", "Salut !")
F.RunScript(ChatFrame1EditBox, "OnEditFocusGained")
F.RunTimers()
F.RunScript(ChatFrame1EditBox, "OnEditFocusLost")
F.RunTimers()
expect(cart.title == ns.L.WIN_CHAT, "the chat shown while a line was typed, the messages before are still counted: "
    .. tostring(cart.title))

-- A kind off; a creature's message where its kind takes them, a player's told from it
o.chatShowWhisper = false
message("CHAT_MSG_WHISPER", "psst")
expect(not shown(), "a whisper shows the folded chat with whispers off")
o.chatShowWhisper = nil
message("CHAT_MSG_MONSTER_WHISPER", "Approche…", "Creature-0-1")
expect(shown(), "a creature's whisper doesn't show the folded chat, creatures' whispers on as they start")
F.PassTime(15)
o.chatShowWhisperNpc = false
message("CHAT_MSG_MONSTER_WHISPER", "Approche…", "Creature-0-1")
expect(not shown(), "a creature's whisper shows the folded chat with creatures' whispers off")
o.chatShowWhisperNpc = nil
o.chatShowYellWord = false
message("CHAT_MSG_MONSTER_YELL", "Vous n'êtes pas prêts !", "Creature-0-2")
expect(not shown(), "a creature's yell shows the folded chat, creatures' yells off as they start")
message("CHAT_MSG_YELL", "VENDS minerai de cuivre !")
expect(shown(), "a player's yell doesn't show the folded chat, yells on and asking for no word")
F.PassTime(15)
o.chatShowYellNpc = true
message("CHAT_MSG_MONSTER_YELL", "Vous n'êtes pas prêts !", "Creature-0-2")
expect(shown(), "a creature's yell doesn't show the folded chat with creatures' yells on")
F.PassTime(15)
o.chatShowYellNpc, o.chatShowYellWord = nil, nil

-- Not a line of the player's own; not a kind none of the chat's windows shows, one docked with it counting
message("CHAT_MSG_PARTY", "j'arrive", UnitGUID("player"))
expect(not shown(), "a line of the player's own shows the folded chat")
-- nor is it counted as one to read (the review of 2026-12-21: the count rose as the player wrote)
expect(cart.title == ns.L.WIN_CHAT, "a line of the player's own is counted as unread: " .. tostring(cart.title))
message("CHAT_MSG_PARTY", "attendez le mana")
expect(shown(), "a party member's line doesn't show the folded chat")
F.PassTime(15)
ChatFrame1:UnregisterEvent("CHAT_MSG_PARTY")
message("CHAT_MSG_PARTY", "attendez le mana")
expect(not shown(), "a message of a kind none of the chat's windows shows shows the folded chat")
expect(cart.title == ns.L.WIN_CHAT,
    "a message of a kind none of the chat's windows shows is counted as unread: " .. tostring(cart.title))
-- (another's, of a kind the chat shows but that doesn't show the folded chat: counted, as ever)
o.chatShowParty = false
ChatFrame1:RegisterEvent("CHAT_MSG_PARTY")
message("CHAT_MSG_PARTY", "attendez le mana")
expect(not shown() and cart.title == ns.L.WIN_CHAT .. " (1)",
    "another's line that doesn't show the folded chat isn't counted as unread: " .. tostring(cart.title))
o.chatShowParty = nil
ChatFrame1:UnregisterEvent("CHAT_MSG_PARTY")
ChatFrame2:RegisterEvent("CHAT_MSG_PARTY")
message("CHAT_MSG_PARTY", "attendez le mana")
expect(shown(), "a message shown by a window docked with the chat doesn't show the folded chat")
F.PassTime(15)
ChatFrame2:UnregisterEvent("CHAT_MSG_PARTY")
ChatFrame1:RegisterEvent("CHAT_MSG_PARTY")

-- A channel: one of the window's, by its zone or by its name; none for a channel the chat doesn't show
message("CHAT_MSG_CHANNEL", "Ikar, tu vends encore ?", nil, "Commerce", 2)
expect(shown(), "a message of one of the chat's channels, holding a trigger word, doesn't show the folded chat")
F.PassTime(15)
message("CHAT_MSG_CHANNEL", "Ikar ?", nil, "DéfenseLocale", 22)
expect(not shown(), "a message of a channel that is none of the chat's windows' shows the folded chat")
ChatFrame1.channelList[3] = "amis"
message("CHAT_MSG_CHANNEL", "Ikar ?", nil, "Amis", 0)
expect(shown(), "a message of a channel of the players' own, among the chat's by its name, doesn't show the folded chat")
F.PassTime(15)

-- The trigger words, where a kind asks for one: whole words, whatever the capitals, the accents and the signs round
-- them; the character's first name and surname as the list starts
local function guild(text, sender)
    message("CHAT_MSG_GUILD", text, sender)
    local was = shown()
    F.PassTime(15)
    F.RunTimers()
    return was
end
local nbsp = string.char(194, 160)
expect(not guild("bonsoir tout le monde"), "a guild message holding no trigger word shows the folded chat")
expect(guild("Ikar, tu as la clé ?"), "a guild message holding the character's first name doesn't show the folded chat")
expect(guild("IKAR !!"), "a trigger word in capitals doesn't show the folded chat")
expect(guild("c'est pour rahl"), "the character's surname doesn't show the folded chat")
expect(not guild("ikarus arrive"), "a word that only starts as a trigger word shows the folded chat")
expect(guild("celui d'Ikar."), "a trigger word after an apostrophe and before a full stop doesn't show the folded chat")
expect(guild("«" .. nbsp .. "Ikar" .. nbsp .. "» ?"),
    "a trigger word between French quotes and their no-break spaces doesn't show the folded chat")
expect(guild("|cffff0000Ikar|r !"), "a trigger word in a colour doesn't show the folded chat")
ns.Windows.SetWords("Ikar, Rahl, clé, mot de passe")
expect(guild("qui a la CLE ?"), "a trigger word written without its accent, in capitals, doesn't show the folded chat")
expect(guild("le Mot-de-passe svp"), "a trigger of several words, hyphens between them, doesn't show the folded chat")
expect(not guild("un mot ou une passe"), "a trigger of several words shows the folded chat for its words apart")
expect(guild("|cff0070dd|Hitem:9999::::|h[Clé d'Ombrecroc]|h|r à vendre"),
    "a trigger word in a link's name doesn't show the folded chat")
ns.Windows.SetWords("Ikar, Rahl, 9999")
expect(not guild("|cff0070dd|Hitem:9999::::|h[Épée courte]|h|r à vendre"),
    "a trigger word in what a link hides shows the folded chat")
-- (another alphabet's capitals, which the addon's own folding doesn't know: the game's comparison)
ns.Windows.SetWords("Ikar, Rahl, Привет")
expect(guild("ПРИВЕТ всем"), "a trigger word in another alphabet, in capitals, doesn't show the folded chat")
ns.Windows.SetWords("Ikar, Rahl")
-- (a text the game hides from addons: nothing of it can be told, so none for a kind asking for a word)
expect(not guild(F.SECRET, F.SECRET) and errors() == 0,
    "a guild message whose text the game hides shows the folded chat, or raises an error: " .. select(2, errors()))
message("CHAT_MSG_WHISPER", F.SECRET, F.SECRET)
expect(shown() and errors() == 0, "a whisper whose text the game hides doesn't show the folded chat, or raises an error: "
    .. select(2, errors()))
F.PassTime(15)

-- Its time at the slider's top, « Jamais » (Ikar 2026-12-01: "repli apres shoudl also have an infinit value"): shown
-- until its arrow folds it back, no timer asked for
o.chatShowTime = ns.DB.CHAT_SHOW_FOREVER
do
    local asked = #F.tickers
    message("CHAT_MSG_WHISPER", "psst")
    expect(shown() and #F.tickers == asked, "its time at « Jamais », a timer is asked for the chat shown for a message")
    F.PassTime(600)
    expect(shown(), "its time at « Jamais », the chat shown for a message folds back by itself")
    F.RunScript(cart, "OnClick", "LeftButton")
    expect(not shown() and o.chatFolded == true,
        "its time at « Jamais », the arrow doesn't fold back the chat shown for a message")
end
o.chatShowTime = nil

-- The chat unfolded, by whatever, then folded again while it was shown for a message: folded; unfolded, a message
-- asks for nothing
message("CHAT_MSG_WHISPER", "psst")
expect(shown(), "setup: shown for a whisper")
o.chatFolded = false
ns.ApplyAll()
F.RunTimers()
do
    local asked = #F.tickers
    message("CHAT_MSG_WHISPER", "psst")
    expect(#F.tickers == asked, "a message come while the chat is unfolded asks for a timer")
end
o.chatFolded = true
ns.ApplyAll()
expect(not shown(), "the chat unfolded then folded again while it was shown for a message stays shown")

-- Which kinds show it, and for how long, go with a set's behaviour
expect(ns.Sets.PartOf("chatShowWhisper") == "behaviour" and ns.Sets.PartOf("chatShowYellNpc") == "behaviour"
    and ns.Sets.PartOf("chatShowGuildWord") == "behaviour" and ns.Sets.PartOf("chatShowTime") == "behaviour",
    "the kinds of message that show the folded chat aren't part of a set's behaviour")
-- ---------- The review of 2026-12-01 and Ikar's answers ----------
-- An emote, where its kind asks for one aimed at the character in place of a trigger word ("for emote, the trigegr
-- worlds rule shoudl be replaced by the "emote targeting you". Trigger world make no sense here"): its second name the
-- character's, its realm aside; a free emote (/e), aimed at no one, never, whatever it says
o.chatShowEmote, o.chatShowEmoteWord, o.chatShowEmoteNpc = true, true, true
message("CHAT_MSG_TEXT_EMOTE", "Mira vous salue.", nil, nil, nil, "Ikar")
expect(shown(), "an emote aimed at the character doesn't show the folded chat")
F.PassTime(15)
message("CHAT_MSG_TEXT_EMOTE", "Mira salue Bob.", nil, nil, nil, "Bob")
expect(not shown(), "an emote aimed at another shows the folded chat")
message("CHAT_MSG_EMOTE", "serre Ikar dans ses bras.", nil, nil, nil, "Mira")
expect(not shown(), "a free emote naming the character shows the folded chat: the trigger words count for an emote")
-- (a boss's emote names its target: the character's, with a realm or a surname after it)
message("CHAT_MSG_RAID_BOSS_EMOTE", "%s fixe sa proie !", "Creature-0-3", nil, nil, "ikar-Forever")
expect(shown(), "a boss's emote aimed at the character, its realm given, doesn't show the folded chat")
F.PassTime(15)
message("CHAT_MSG_RAID_BOSS_EMOTE", "%s fixe sa proie !", "Creature-0-3", nil, nil, "Ikar Rahl")
expect(shown(), "a boss's emote aimed at the character, its surname given, doesn't show the folded chat")
F.PassTime(15)
message("CHAT_MSG_RAID_BOSS_EMOTE", "%s fixe sa proie !", "Creature-0-3", nil, nil, "Ikarus")
expect(not shown(), "a boss's emote aimed at a name that only starts as the character's shows the folded chat")
-- A text emote's second name comes empty (Ikar 2026-12-01, in game: « Lilium Rahl vous fait signe. », from « Lilium
-- Rahl », its target « »): its sentence, one of the game's for an emote aimed at you (Data/Emotes.lua, French here)
message("CHAT_MSG_TEXT_EMOTE", "Lilium Rahl vous fait signe.", nil, nil, nil, "", nil, "Lilium Rahl")
expect(shown(), "a text emote whose sentence is one aimed at you doesn't show the folded chat")
F.PassTime(15)
message("CHAT_MSG_TEXT_EMOTE", "Lilium Rahl vous fait signe.", nil, nil, nil, "", nil, "Lilium Rahl-Royaume")
expect(shown(), "a text emote aimed at you, its sender from another realm, doesn't show the folded chat")
F.PassTime(15)
message("CHAT_MSG_TEXT_EMOTE", "Lilium Rahl fait signe à Bob.", nil, nil, nil, "", nil, "Lilium Rahl")
expect(not shown(), "a text emote aimed at someone else shows the folded chat")
message("CHAT_MSG_TEXT_EMOTE", "Lilium Rahl vous fait signe de suivre.", nil, nil, nil, "", nil, "Lilium Rahl")
expect(not shown(), "a text emote whose sentence is the same said to everyone shows the folded chat")
message("CHAT_MSG_EMOTE", "vous fait signe.", nil, nil, nil, "", nil, "Lilium Rahl")
expect(not shown(), "a free emote (/e) shows the folded chat")
message("CHAT_MSG_TEXT_EMOTE", F.SECRET, nil, nil, nil, "", nil, F.SECRET)
expect(not shown() and errors() == 0, "a text emote the game hides shows the folded chat, or raises an error: "
    .. select(2, errors()))
message("CHAT_MSG_RAID_BOSS_EMOTE", "%s vous fixe !", "Creature-0-3", nil, nil, "Ikar")
expect(shown(), "a boss's emote aimed at the character doesn't show the folded chat")
F.PassTime(15)
message("CHAT_MSG_TEXT_EMOTE", "Mira salue Bob.", nil, nil, nil, F.SECRET)
expect(not shown() and errors() == 0, "an emote whose target the game hides shows the folded chat, or raises an error: "
    .. select(2, errors()))
o.chatShowEmote, o.chatShowEmoteWord, o.chatShowEmoteNpc = nil, nil, nil

-- A line the game keeps out of the chat, for a scene's black bars: nothing
o.chatShowSayNpc, o.chatShowSayWord = true, false
message("CHAT_MSG_MONSTER_SAY", "Approchez.", "Creature-0-4", nil, nil, "", true)
expect(not shown(), "a line the game keeps for a scene's black bars shows the folded chat")
message("CHAT_MSG_MONSTER_SAY", "Approchez.", "Creature-0-4")
expect(shown(), "a creature's line doesn't show the folded chat, its kind on with no word asked")
F.PassTime(15)
o.chatShowSayNpc, o.chatShowSayWord = nil, nil

-- The sender hidden by the game: a line come just after the player sent one is taken for the player's own; later,
-- another's
F.RunScript(ChatFrame1EditBox, "OnEditFocusGained")
F.RunTimers()
F.RunScript(ChatFrame1EditBox, "OnEditFocusLost")
F.RunTimers()
message("CHAT_MSG_PARTY", "j'arrive", F.SECRET)
expect(not shown(), "a line come just after the player sent one, its sender hidden, shows the folded chat")
F.Advance(3)
message("CHAT_MSG_PARTY", "attendez", F.SECRET)
expect(shown(), "a line whose sender the game hides, long after the player sent one, doesn't show the folded chat")
F.PassTime(15)
-- (a sender that never came isn't one the game hid: its line, just after the player's, is another's; and a line
-- with every value hidden, its kind asking no word, is shown without an error)
do
    F.RunScript(ChatFrame1EditBox, "OnEditFocusGained")
    F.RunTimers()
    F.RunScript(ChatFrame1EditBox, "OnEditFocusLost")
    F.RunTimers()
    F.Fire("CHAT_MSG_PARTY", "j'arrive", "Mira", "", "", "", "", 0, 0, "", 0, 1, nil, 0, false, false, false)
    expect(shown(),
        "a line with no sender's GUID at all, just after the player sent one, is taken for the player's own")
    F.PassTime(15)
    F.Advance(3)
    local S = F.SECRET
    F.Fire("CHAT_MSG_PARTY", S, S, S, S, S, S, S, S, S, S, S, S, S, S, S, S)
    expect(shown() and errors() == 0, "a line with every value hidden isn't shown, or raises an error: "
        .. select(2, errors()))
    F.PassTime(15)
    o.chatShowChannel, o.chatShowChannelWord = true, false
    F.Fire("CHAT_MSG_CHANNEL", S, S, S, S, S, S, S, S, S, S, S, S, S, S, S, S)
    expect(not shown() and errors() == 0,
        "a channel's line with every value hidden, its channel unknown, is shown, or raises an error: "
        .. select(2, errors()))
    o.chatShowChannel, o.chatShowChannelWord = nil, nil
end

-- A line typed: not folded back under it, the chat shown while typing or not ("Discussion repliée à la saisie" off)
o.chatPeekOnType = false
message("CHAT_MSG_WHISPER", "tu es là ?")
expect(shown(), "setup: shown for a whisper")
F.RunScript(ChatFrame1EditBox, "OnEditFocusGained")
F.PassTime(15)
expect(shown(), "its time over while a line is typed, the chat shown for a message folds back")
F.RunScript(ChatFrame1EditBox, "OnEditFocusLost")
F.PassTime(1)
expect(not shown(), "the line sent, the chat shown for a message isn't folded back")
o.chatPeekOnType = nil

-- The debug log (which the bug report carries) has a chat message's kind, not what was said nor by whom
do
    local dev = ns.DevDB()
    dev.debug, dev.events, dev.log = true, true, {}
    message("CHAT_MSG_SAY", "un mot discret")
    local log = ns.Debug.LogText()
    expect(log:find("CHAT_MSG_SAY", 1, true) and not log:find("un mot discret", 1, true)
        and not log:find("Mira", 1, true), "the debug log keeps what a chat message says, or who said it: " .. log)
    dev.debug, dev.events, dev.log = false, false, {}
end

expect(errors() == 0, "a message showing the folded chat raises an error: " .. select(2, errors()))
