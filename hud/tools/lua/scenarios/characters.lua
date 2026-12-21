-- The characters the file knows (Core/DB.lua's Adopt, Core/Sets.lua's Forget; the review of 2026-12-21). A character's
-- key holds its realm's name, and the game changed the one it gives (« CAMWOW EU4 Realm 2 PvP », then none, in December
-- 2026): what was a character's stayed under the old key, its gold counted twice, its words and its own settings no
-- longer found, with nothing to take the old entry out. Its gold carries its GUID since: under another key it is taken
-- in as the character logs in, before its own settings are entered. One noted before that has no GUID and is nobody's
-- to take: it stays until the player forgets it, from the gold's menu, asked first; so does a character deleted.
local F = FakeWoW
local L = ns.L
local guid, name = UnitGUID("player"), UnitName("player")
local old, ghost, alt = "Ancien Royaume-" .. name, "Royaume-Perdu-" .. name, "Ancien Royaume-Autre"
KaLiHUDDB = { version = 2,
    gold = {
        [old] = { money = 50000, class = "WARRIOR", name = name, realm = "Ancien Royaume", t = 100, guid = guid },
        [ghost] = { money = 100940, class = "WARRIOR", name = name, realm = "Royaume-Perdu", t = 50 },
        [alt] = { money = 20000, class = "WARRIOR", name = "Autre", realm = "Ancien Royaume", t = 90,
            guid = "Player-1-000000AA" },
    },
    chatWords = { [old] = "tank, soin", [ghost] = "perdu", [alt] = "autre" },
    chars = {
        [old] = { own = true, settings = { options = { copper = true } } },
        [alt] = { own = true, settings = { options = { reach = 55 } } },
    },
}
login()
local db, Sets = ns.db, ns.Sets
local me = ns.CharKey()
local gold = ns.HubButtons.Get("KaLiHUD_Gold")

-- Logged in under another realm's name: what was this character's is under today's key, its own settings entered
expect(me ~= old and db.gold[old] == nil and db.gold[me] and db.gold[me].guid == guid
    and db.gold[me].money == GetMoney(), "the character's gold is still kept under its old key, counted twice")
expect(db.chatWords[me] == "tank, soin" and db.chatWords[old] == nil,
    "the character's trigger words stayed under its old key: " .. tostring(db.chatWords[me]))
expect(db.chars[old] == nil and db.live == me and Sets.Own() and db.options.copper == true,
    "the character's own settings, kept under its old key, aren't the ones it plays on")
expect(db.gold[ghost] and db.gold[ghost].money == 100940 and db.chatWords[ghost] == "perdu" and db.gold[alt]
    and db.chars[alt] and db.chatWords[alt] == "autre",
    "an entry without the character's GUID, or another character's, was taken in with its own")
local n, said = errors()
expect(n == 0, "errors at the login: " .. said)

-- The names: what follows a key's last dash, a realm's name holding one
expect(ns.CharName(ghost) == name and ns.CharName("-" .. name) == name and ns.CharName(name) == name
    and ns.CharName(nil) == "?", "a character's name isn't read from its key: " .. tostring(ns.CharName(ghost)))
local others = Sets.Others()
expect(#others == 1 and others[1].key == alt and others[1].name == "Autre",
    "the other characters with settings of their own aren't named by what follows their key's last dash")

-- The gold's menu offers the others to forget, never this character; each is asked first
local function forgetEntry(text)
    F.RunScript(gold, "OnClick", "RightButton")
    local list = F.MenuItem(L.GOLD_FORGET)
    for _, item in ipairs(list and list.items or {}) do
        if item.text:find(text, 1, true) then
            return item, #list.items
        end
    end
    return nil, list and #list.items or 0
end
local entry, count = forgetEntry(name .. " - Royaume-Perdu")
expect(entry and count == 2 and entry.text:find("100940", 1, true),
    "the gold's menu doesn't offer the two other characters to forget, each with its realm and gold: " .. count)
F.popup = nil
if entry then
    entry.choose()
end
expect(F.popup and tostring(F.popup.text):find("Royaume-Perdu", 1, true) and db.gold[ghost],
    "forgetting a character isn't asked first, or it is gone before the answer")
-- no: nothing goes
F.popup = nil
expect(db.gold[ghost] and db.chatWords[ghost] == "perdu", "a character is forgotten without a yes")
-- yes: its gold and its words go, the others stay
entry = forgetEntry(name .. " - Royaume-Perdu")
if entry then
    entry.choose()
end
F.AcceptPopup()
F.RunTimers()
expect(db.gold[ghost] == nil and db.chatWords[ghost] == nil and db.gold[alt] and db.gold[me],
    "a character forgotten is still kept, or another went with it")
F.RunScript(gold, "OnEnter")
local tip = table.concat(F.tooltip.lines, "\n")
expect(tip:find(tostring(GetMoney() + 20000) .. "c", 1, true) and not tip:find("Royaume-Perdu", 1, true),
    "the gold's total still counts the character forgotten: " .. tip)
F.RunScript(gold, "OnLeave")

-- One with settings of its own: they stay among the player's sets, under its name
local sets = #Sets.List()
entry, count = forgetEntry("Autre")
expect(entry and count == 1, "the gold's menu doesn't offer the one character left to forget: " .. count)
if entry then
    entry.choose()
end
F.AcceptPopup()
F.RunTimers()
local kept
for _, set in ipairs(Sets.List()) do
    if set.name == string.format(L.SET_OWN_KEPT, "Autre") then
        kept = set
    end
end
expect(db.gold[alt] == nil and db.chars[alt] == nil and db.chatWords[alt] == nil and #Sets.List() == sets + 1
    and kept and kept.settings.options.reach == 55,
    "a character forgotten with settings of its own: they aren't kept among the player's sets")
F.RunScript(gold, "OnClick", "RightButton")
expect(F.MenuItem(L.GOLD_COPPER) and not F.MenuItem(L.GOLD_FORGET),
    "no other character left, the gold's menu still offers to forget one")
-- Never this character
expect(Sets.Forget(me) == false and db.gold[me] and db.live == me, "the character playing can be forgotten")
n, said = errors()
expect(n == 0, "errors: " .. said)
