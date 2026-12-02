-- The chat's trigger words, each character's own (Ikar 2026-12-01: "one list of trigger words, by default your first
-- and last name, list always case insensitive, user may add"; then "Make the settings common across character, but
-- trigger words per character"): a character with no list has its first name and surname; its list typed is its
-- own, its names words as any other. Kept apart from the settings: in no set, not in the bug report. A saved list
-- that can't be one goes at load.
local F = FakeWoW
KaLiHUDDB = { version = 1, options = {}, gold = {}, folders = {}, items = {},
    chatWords = { ["Forever-Vieux"] = string.rep("mot, ", 100), ["Forever-Autre"] = 12, [3] = "trois" } }
login()
F.RunTimers()
local W = ns.Windows
expect(ns.db.chatWords["Forever-Vieux"] == nil and ns.db.chatWords["Forever-Autre"] == nil
    and ns.db.chatWords[3] == nil and ns.dbInfo.fixed == 3,
    "a saved list of words that can't be one isn't dropped at load: " .. tostring(ns.dbInfo.fixed))
local function list()
    return table.concat(W.Words(), "|")
end
local function saved()
    return ns.db.chatWords[ns.CharKey()]
end
expect(list() == "Ikar|Rahl" and saved() == nil,
    "a character with no list hasn't its first name and surname for trigger words: " .. list())

-- Typed: commas, semicolons or lines between them, each once whatever its capitals; the names kept as typed
W.SetWords("Ikar, Rahl, clé ;  donjon\nIKAR, Clé")
expect(list() == "Ikar|Rahl|clé|donjon" and saved() == "Ikar, Rahl, clé, donjon",
    "the list typed isn't kept as its own words, each once: " .. list() .. " / " .. tostring(saved()))
-- A name taken out: gone for this character alone
W.SetWords("Ikar, clé")
expect(list() == "Ikar|clé", "a surname taken out of the list is still a trigger word: " .. list())
F.playerName, F.surname = "Mira", "Voss"
expect(list() == "Mira|Voss", "another character's list isn't its own, or doesn't start with its own names: " .. list())
W.SetWords("Mira, Voss, quête")
F.playerName, F.surname = nil, "Rahl"
expect(list() == "Ikar|clé", "a character's list changed another's: " .. list())
-- An empty list: no word at all, not the names back
W.SetWords("")
expect(list() == "" and saved() == "", "a list emptied gives the names back as trigger words: " .. list())
-- A character with no surname: its first name alone
F.surname = nil
ns.db.chatWords[ns.CharKey()] = nil
expect(list() == "Ikar", "a character with no surname has another word than its first name: " .. list())
-- Both in the name, where names are unique by region: cut at the game's separator
Constants.CharacterNameSeparatorConsts = { CHARACTERNAME_SURNAME_SEPARATOR = " " }
F.playerName = "Ikar Rahl"
expect(list() == "Ikar|Rahl", "a name holding the surname isn't cut at the game's separator: " .. list())
Constants.CharacterNameSeparatorConsts = nil
F.playerName, F.surname = nil, "Rahl"

-- More than a saved list holds: whole words left out from the end
do
    local many = {}
    for i = 1, 100 do
        many[i] = "motnumero" .. i
    end
    W.SetWords(table.concat(many, ", "))
    local s = saved()
    expect(#s <= ns.DB.WORDS_BYTES and #s > ns.DB.WORDS_BYTES - 20 and s:find("^motnumero1, motnumero2, ")
        and s:find("motnumero%d+$"), "a list over the bytes a saved list holds isn't cut at a whole word: " .. #s)
end

-- In no set, applied or kept; not in the bug report: they are often names (a friend's, a guild's)
W.SetWords("Ikar, Rahl, Bérénice")
do
    local set = ns.Sets.Capture()
    for field in pairs(set) do
        expect(field ~= "chatWords", "the trigger words are kept in a set")
    end
    expect(ns.Sets.Apply({ options = { chatShowTime = 30 }, chatWords = { [ns.CharKey()] = "autre" } }, { "behaviour" })
        == true and saved() == "Ikar, Rahl, Bérénice" and ns.db.options.chatShowTime == 30,
        "a set's words take the place of the character's own, or its time for the chat shown isn't taken")
    expect(not ns.Report.Text():find("Bérénice", 1, true), "the bug report carries the trigger words")
end
expect(errors() == 0, "the trigger words raise an error: " .. select(2, errors()))
