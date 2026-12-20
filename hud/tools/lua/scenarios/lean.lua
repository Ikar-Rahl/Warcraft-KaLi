-- What the attributes' hot paths allocate, held under a budget (Ikar 2026-11-26: "The goals is to be lean and remove
-- both unnecessary allocation and calculation when hovering"; the profile of that day, hud/tools/profile.py: a hover
-- of every line had made 8 MB of garbage, 147 ms in the fake game; 2026-11-27: "Ideally, every allocation should be
-- marked, known", each of the sheet's events 160 KB then, a hover 1.2 MB). The collector stopped while each runs: what
-- the addon's lines allocate (F.Trace, the profile's: what the game's calls make for them with it, the fake frames'
-- setters, the game's C, without), the same each run; a budget a quarter above what it takes now (2 KB at least), so
-- that a change that makes it churn again fails here.
local F = FakeWoW
login()
-- a character as worn in game: some twenty-five buffs and twenty talents (the game's data's own spells, every
-- twentieth known), and gear of which four pieces have an « Équipé : » of their own (the attack power's, nothing of the
-- other values'), where the fake's has hardly any
do
    ns.EFFECTS[999020] = "1,1;99:0:0:0:10"
    for slot = 1, 4 do
        ns.ITEM_SPELLS[1000 + slot] = "999020"
    end
    local spells = {}
    for spell in pairs(ns.EFFECTS) do
        spells[#spells + 1] = spell
    end
    table.sort(spells)
    for i = 1, 25 do
        F.auras.HELPFUL[#F.auras.HELPFUL + 1] = { name = "Buff " .. i, spellId = spells[i * 20], icon = 1,
            applications = 0, auraInstanceID = 7000 + i }
    end
    for i = 1, 20 do
        F.talents[#F.talents + 1] = { spell = spells[i * 20 + 7], rank = 1, ranks = 1 }
    end
    F.Fire("UNIT_AURA", "player")
    F.Fire("CHARACTER_POINTS_CHANGED")
    F.RunTimers()
end
F.items[3001] = { class = 4, subclass = 4, equip = "INVTYPE_CHEST" }
F.itemStats[61] = { ITEM_MOD_STRENGTH_SHORT = 10, ITEM_MOD_AGILITY_SHORT = 10, ITEM_MOD_STAMINA_SHORT = 10,
    ITEM_MOD_INTELLECT_SHORT = 10, ITEM_MOD_SPIRIT_SHORT = 10, ITEM_MOD_ATTACK_POWER_SHORT = 20,
    ITEM_MOD_HIT_RATING_SHORT = 10, ITEM_MOD_CRIT_RATING_SHORT = 10, ITEM_MOD_DEFENSE_SKILL_RATING_SHORT = 10,
    ITEM_MOD_SPELL_POWER_SHORT = 10, RESISTANCE0_NAME = 100, RESISTANCE2_NAME = 10 }
local chest = "|cffffffff|Hitem:3001:::::::::60:::::|h[Objet 61]|h|r"
local function hover()
    F.Hover("Item", { id = 3001, hyperlink = chest })
    F.RunTimers()
end
local function gone()
    F.RunScript(GameTooltip, "OnHide")
    F.RunTimers()
end
ns.StatCard.Unpin()
ns.Folders.SetOpen(ns.Folders.ByRole("stats"), true)
F.RunTimers()
-- what `fn`'s lines of the addon allocate, once warmed
local function allocated(fn)
    fn()
    return select(4, F.Trace(fn))
end
local read = allocated(function()
    ns.Stats.Refresh()
end)
-- one of the sheet's events that changes nothing (the profile of 2026-11-27: each read the character whole again and
-- drew every line, 160 KB; then 20 KB with the health's regeneration as the game gives it, its gains read again from
-- every buff, the lines' tooltip parts made to be thrown away, their figures' pieces made anew): every line read, none
-- drawn, nothing made
local quiet = allocated(function()
    F.Fire("UNIT_ATTACK_POWER", "player")
    F.RunTimers()
end)
-- an aura's event that changes nothing the sources read (a buff's time, 230 KB then): the auras read again and
-- compared, what is kept kept
local auras = allocated(function()
    F.Fire("UNIT_AURA", "player")
    F.RunTimers()
end)
-- one that says a buff was renewed (its updateInfo, as the game sends most): that buff alone read again
local renewed = allocated(function()
    F.Fire("UNIT_AURA", "player", { isFullUpdate = false, updatedAuraInstanceIDs = { 7001 } })
    F.RunTimers()
end)
-- a value that changes, its folder open: the strength a point more each time, its line drawn again and the folder
-- laid out again (354 KB then)
local unitStat, more = UnitStat, 0
UnitStat = function(unit, i)
    local base, stat, pos, neg = unitStat(unit, i)
    if i == 1 and type(stat) == "number" then
        return base, stat + more, pos, neg
    end
    return base, stat, pos, neg
end
local strengthened = allocated(function()
    more = more + 1
    F.Fire("UNIT_STATS", "player")
    F.RunTimers()
end)
UnitStat = unitStat
F.Fire("UNIT_STATS", "player")
F.RunTimers()
-- the game's figures held against what the cards name, a second after a value last moved, out of a fight
-- (UI/Hub/Infos/Stats/Measure.lua): each line's tally read once, two readings kept turn about
ns.Measure.Check()
local judged = allocated(function()
    ns.Measure.Check()
end)
-- the attributes' folder shut and opened again, laid out with the bar (each folder 500 KB then, two tables a member
-- and one an item of the bar at each layout): the layouts' records kept
local relaid = allocated(function()
    ns.Folders.SetOpen(ns.Folders.ByRole("stats"), false)
    F.RunTimers()
    ns.Folders.SetOpen(ns.Folders.ByRole("stats"), true)
    F.RunTimers()
end)
-- the bar's menu opened (its boxes' functions one pair for all since 2026-11-27, four a box then)
local menu = allocated(function()
    F.RunScript(ns.InfoBar.frame, "OnMouseUp", "RightButton")
    F.RunTimers()
end)
-- a big guild's roster and a long reputation pane (fifty members online, thirty factions more), their events (the
-- roster's every few seconds in game, the reputations' at each gain) and the experience's: nothing made for each
-- member or faction but the game's own tables, a bar's reading its own record (each a table made, 2026-11-27)
for i = 1, 50 do
    F.guild.members[#F.guild.members + 1] = { name = "Membre" .. i .. "-Forever", level = 60, zone = "Orgrimmar",
        online = true, class = "WARRIOR" }
end
for i = 1, 30 do
    F.factions[#F.factions + 1] = { factionID = 5000 + i, name = "Faction " .. i, description = "", reaction = 5,
        currentReactionThreshold = 3000, nextReactionThreshold = 9000, currentStanding = 4000 + i, isHeader = false,
        isWatched = false }
end
local roster = allocated(function()
    F.Fire("GUILD_ROSTER_UPDATE")
    F.RunTimers()
end)
local factions = allocated(function()
    F.Fire("UPDATE_FACTION")
    F.RunTimers()
end)
local bars = ns.StatusBars.bars
local readings = { bars[-1] and bars[-1].info, bars[1] and bars[1].info }
local xp = allocated(function()
    F.Fire("PLAYER_XP_UPDATE", "player")
    F.RunTimers()
end)
expect((readings[1] or readings[2]) and bars[-1].info == readings[1] and bars[1].info == readings[2],
    "a status bar's reading is made anew at each of its events")
-- bags full of what isn't junk, after a loot (BAG_UPDATE_DELAYED): the junk's worth read from the grey items alone,
-- each other slot by its item's id and quality, no table (a table of the game's for each, 2026-11-27)
for bag, size in pairs({ [0] = 16, [1] = 12 }) do
    for slot = 1, size do
        local taken = false
        for _, j in ipairs(F.junk) do
            taken = taken or j.bag == bag and j.slot == slot
        end
        if not taken then
            F.bagItems[#F.bagItems + 1] = { bag = bag, slot = slot, itemID = 6000 + bag * 100 + slot, count = 1,
                quality = 1 }
        end
    end
end
local looted = allocated(function()
    F.Fire("BAG_UPDATE_DELAYED")
    F.RunTimers()
end)
-- and the game's calls it makes, a table or strings each: a slot read whole for each grey item alone; neither the
-- items' info (their sell prices kept), nor the worth's money text (unchanged), nor the ammunition's link
do
    local slotInfo, itemInfo, moneyString, linkOf = C_Container.GetContainerItemInfo, C_Item.GetItemInfo,
        GetMoneyString, GetInventoryItemLink
    local calls = { slots = 0, items = 0, money = 0, links = 0 }
    local function counted(key, fn)
        return function(...)
            calls[key] = calls[key] + 1
            return fn(...)
        end
    end
    C_Container.GetContainerItemInfo, C_Item.GetItemInfo = counted("slots", slotInfo), counted("items", itemInfo)
    GetMoneyString, GetInventoryItemLink = counted("money", moneyString), counted("links", linkOf)
    F.Fire("BAG_UPDATE_DELAYED")
    F.RunTimers()
    C_Container.GetContainerItemInfo, C_Item.GetItemInfo, GetMoneyString, GetInventoryItemLink = slotInfo, itemInfo,
        moneyString, linkOf
    expect(calls.slots == #F.junk and calls.items == 0 and calls.money == 0 and calls.links == 0, string.format(
        "a loot, the bags full, reads %d slots whole (%d grey items), %d items' info, %d money texts, %d links",
        calls.slots, #F.junk, calls.items, calls.money, calls.links))
end
-- a fight begun and ended, nothing changed in it (230 KB then): what is kept kept through it
local fought = allocated(function()
    F.EnterCombat()
    F.RunTimers()
    F.LeaveCombat()
    F.RunTimers()
end)
local tried = allocated(function()
    hover()
    gone()
end)
-- (its lines worked out a few a frame, then drawn together: the folder laid out once as it comes and once as it goes)
do
    local layout, laid = ns.Folders.Layout, 0
    ns.Folders.Layout = function(...)
        laid = laid + 1
        return layout(...)
    end
    hover()
    local came = laid
    gone()
    ns.Folders.Layout = layout
    expect(came == 1 and laid == 2, "an item under the pointer lays the folder out " .. came .. " times, then "
        .. laid - came)
end
hover()
local again = allocated(hover)
gone()
local strength = ns.Hub.Object("KaLiHUD_Attr_STRENGTH")
strength.OnClick(ns.HubButtons.Get("KaLiHUD_Attr_STRENGTH") or UIParent, "LeftButton")
F.RunTimers()
local kept = allocated(function()
    hover()
    gone()
end)
ns.StatCard.Unpin()
F.RunTimers()
-- the plate drawn again (each time the world is entered, a window folded, a frame dragged in Edit Mode: 187 KB then,
-- a list made at each stage of its outline, a table for each edge of each stretch, each segment of its edge's line
-- and band), and a frame of a fold on its way, the chat moved down onto the plate (357 KB then, every frame of the
-- fold's half second)
local redrawn = allocated(function()
    ns.Plate.Redraw()
end)
do
    local chat = ChatFrame1
    F.EnterEditMode()
    local dx, dy = 40 - chat.left, 40 - (chat.top - chat.height)
    for _, part in ipairs({ chat, unpack(chat.attached or {}) }) do
        part.left, part.top = part.left + dx, part.top + dy
    end
    F.RunScript(ns.Plate.frame, "OnUpdate")
    F.ExitEditMode()
    F.RunTimers()
    ns.db.options.foldAnim = true
    ns.Windows.Toggle("ChatFrame1")
    ns.Windows.Step(nil, 0.1)
end
expect(ns.Windows.Animating(), "the chat's fold doesn't go its way")
local folding = allocated(function()
    ns.Windows.Step(nil, 0.001)
end)
ns.Windows.Step(nil, 1)
local function within(kb, budget, what)
    expect(kb <= budget, string.format("%s allocates %.0f KB, its budget %d KB", what, kb, budget))
end
-- (the health's regeneration with its figures since 2026-11-27, as the game gives them, where the fake had given none:
-- its line's gains read once, its card's rows on a hover, some 8 KB and 13 KB more)
within(read, 258, "every line read again, all of the character anew")
-- (nothing made but the next frame's timer, 16 bytes in the fake: the game's)
expect(quiet * 1024 <= 32, string.format("an event that changes nothing makes %.0f bytes, the next frame's timer alone",
    quiet * 1024))
within(auras, 16, "an aura's event that changes nothing")
within(renewed, 2, "an aura's event that says a buff was renewed")
within(strengthened, 91, "a value that changes, its folder open,")
within(judged, 128, "the game's figures held against the cards")
within(fought, 2, "a fight begun and ended")
within(menu, 13, "the bar's menu opened")
within(roster, 2, "a big guild's roster event")
within(factions, 34, "a long reputation pane's event")
within(xp, 2, "an experience event")
within(looted, 2, "a loot, the bags full")
within(relaid, 6, "the attributes' folder shut and opened again")
within(tried, 392, "an item under the pointer, every line shown worked out,")
within(again, 3, "the same item under the pointer again")
within(kept, 483, "a card kept open, an item under the pointer,")
within(redrawn, 53, "the plate drawn again")
within(folding, 95, "a frame of a fold on its way")
expect(errors() == 0, "the lean paths err: " .. select(2, errors()))
