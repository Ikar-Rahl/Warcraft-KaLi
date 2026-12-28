-- What KaLi Recipe needs of the WoW API on top of the shared fake (tools/lua/fakewow.lua, KaLi Quest's): the
-- character's professions, vendors, trainers, the auction house, loot, quest rewards, bags and bank, the professions
-- window and book, tooltips' data post-calls, chat frames and the world map. State lives in FakeWoW, so the smoke
-- test sets up a visit and fires its events.
local F = FakeWoW

time = os.time
F.unitGUIDs = { player = "Player-1234-0ABCDEF0" }
F.unitNames = { player = "Ikar" }
-- F.identitySecret: every unit's GUID and name but the player's come as the shared fake's secret value.
function UnitGUID(unit)
    if F.identitySecret and unit ~= "player" then
        return F.SECRET
    end
    if unit == "npc" or unit == "questnpc" then
        return F.npc
    end
    return F.unitGUIDs[unit]
end
function UnitName(unit)
    if F.identitySecret and unit ~= "player" then
        return F.SECRET
    end
    if unit == "npc" or unit == "questnpc" then
        return F.npcName
    end
    return F.unitNames[unit]
end

-- Mixins, as Blizzard's MixinUtil.lua makes them.
function Mixin(object, ...)
    for i = 1, select("#", ...) do
        for k, v in pairs((select(i, ...))) do
            object[k] = v
        end
    end
    return object
end
function CreateFromMixins(...)
    return Mixin({}, ...)
end

-- ---------- Strings and enums ----------

ITEM_SPELL_KNOWN = "Déjà connu"
ITEM_MIN_SKILL = "%s (%d) requis"
PROFESSIONS_USED_IN_COOKING = "Composant d’artisanat"
MISCELLANEOUS = "Divers"
TRADE_SKILLS_LEARNED_TAB = "Appris"
CANCEL = "Annuler"
NONE = "Aucun"
YES = "Oui"
NO = "Non"
USED = "Déjà connu"
FILTER = "Filtrer"
RESET = "Réinitialiser"
TRADESKILL_FILTER_HAS_SKILL_UP = "Peut faire progresser"
CRAFT_IS_MAKEABLE = "Comp. disponibles"
VIDEO_OPTIONS_ENABLED = "Activé"
VIDEO_OPTIONS_DISABLED = "Désactivé"
MINIMAP_LABEL = "Minicarte"
PERCENTAGE_STRING = "%d%%"
BONUS_ROLL_REWARD_MONEY = "Or"
CURRENCY = "Monnaies"
UNKNOWN = "Inconnu"
-- Currencies as the game gives them: F.currencies[id] = { name, iconFileID }.
F.currencies = {}
C_CurrencyInfo = {
    GetCurrencyInfo = function(id)
        return F.currencies[id]
    end,
}
-- Blizzard_SharedXML/FormattingUtil.lua's.
function FormatPercentage(percentage, roundToNearestInteger)
    percentage = percentage * 100
    if roundToNearestInteger then
        percentage = math.floor(percentage + 0.5)
    end
    return PERCENTAGE_STRING:format(percentage)
end
ITEM_QUALITY_COLORS = { [0] = { r = 0.6, g = 0.6, b = 0.6 }, [1] = { r = 1, g = 1, b = 1 }, [2] = { r = 0.1, g = 1, b = 0 } }
-- The Enum tables the addon names (ItemClass, TooltipDataType, BagIndex...) aren't written here: the runner puts in
-- this build's own, from the API docs, before this file loads.
function ButtonFrameTemplate_HidePortrait() end
function IsMetaKeyDown()
    return false
end

-- ---------- The character ----------

-- Indexes as GetProfessions gives them on Forever: prof1, prof2, first aid, fishing, cooking.
F.profSlots = { 1, nil, nil, nil, 2 }
F.professions = {
    [1] = { "Enchantement", 136244, 18, 75, 333 },
    [2] = { "Cuisine", 133971, 56, 75, 185 },
}
function GetProfessions()
    local s = F.profSlots
    return s[1], s[2], s[3], s[4], s[5]
end
function GetProfessionInfo(index)
    local p = F.professions[index]
    if p then
        return p[1], p[2], p[3], p[4], 2, 0, p[5], 0, 0, 0, p[1]
    end
end

F.spellNames, F.knownSpells = {}, {}
C_Spell = {
    GetSpellName = function(id)
        return F.spellNames[id]
    end,
    GetSpellLink = function(id)
        return "|cff71d5ff|Hspell:" .. id .. "|h[" .. tostring(F.spellNames[id]) .. "]|h|r"
    end,
    GetSpellTexture = function()
        return 136243
    end,
}
C_SpellBook = {
    IsSpellKnown = function(id)
        return F.knownSpells[id] == true
    end,
}

-- Items: F.itemNames (the shared fake's), F.itemClass and F.itemSubclass (7 and 0 unless set), and tooltip lines
-- F.itemTooltips[id] = { "line", ... }.
F.itemClass, F.itemSubclass, F.itemTooltips = {}, {}, {}
C_Item.GetItemInfo = function(id)
    local name = F.itemNames[id]
    if name then
        return name, "|cffffffff|Hitem:" .. id .. "::::::::|h[" .. name .. "]|h|r"
    end
end
C_Item.GetItemInfoInstant = function(id)
    return id, "", "", "", 134400, F.itemClass[id] or 7, F.itemSubclass[id] or 0
end
C_Item.GetItemIconByID = function()
    return 134400
end
C_Item.GetItemQualityByID = function()
    return 1
end

-- Bags: F.bags[bag] = { item or false, ... }, counts in F.bagCounts[bag][slot].
F.bags, F.bagCounts = { [0] = {} }, {}
C_Container = {
    GetContainerNumSlots = function(bag)
        return F.bags[bag] and #F.bags[bag] or 0
    end,
    GetContainerItemID = function(bag, slot)
        local item = F.bags[bag] and F.bags[bag][slot]
        return item or nil
    end,
    -- As the game's: a new table at each call, the ContainerItemInfo structure's twelve fields, its link a string
    -- made for it.
    GetContainerItemInfo = function(bag, slot)
        local item = F.bags[bag] and F.bags[bag][slot]
        if item then
            local name = F.itemNames[item] or ("item " .. item)
            return { iconFileID = 134400, stackCount = F.bagCounts[bag] and F.bagCounts[bag][slot] or 1, isLocked = false,
                quality = 1, isReadable = false, hasLoot = false, isFiltered = false, hasNoValue = false, itemID = item,
                isBound = false, itemName = name, hyperlink = "|cffffffff|Hitem:" .. item .. "::::::::60:::::|h[" .. name
                .. "]|h|r" }
        end
    end,
}

-- As the game's: the item's name first, then its lines. An item whose data hasn't loaded yet (F.itemUnloaded[id]) has
-- no lines.
F.itemUnloaded = {}
local function tooltipData(kind, id)
    local lines = {}
    if not F.itemUnloaded[id] then
        lines[1] = { leftText = F.itemNames[id] or ("item " .. id), leftColor = { r = 1, g = 1, b = 1 } }
        for _, text in ipairs(F.itemTooltips[id] or {}) do
            lines[#lines + 1] = { leftText = text, leftColor = { r = 0.4, g = 0.73, b = 1 } }
        end
    end
    return { type = kind, id = id, lines = lines }
end

-- F.trainer[i] = { name, kind, skillName, rank, tooltipSpell, itemLink }
F.trainer = {}
C_TooltipInfo = {
    GetBagItem = function(bag, slot)
        local item = F.bags[bag] and F.bags[bag][slot]
        return item and tooltipData(0, item) or nil
    end,
    GetItemByID = function(id)
        return tooltipData(0, id)
    end,
    GetTrainerService = function(i)
        local s = F.trainer[i]
        return s and s[5] and { type = 1, id = s[5], lines = {} } or { type = 1, lines = {} }
    end,
}

-- Tooltip data post-calls, run by the tooltip's SetItemByID and SetSpellByID.
F.postCalls = {}
TooltipDataProcessor = {
    AddTooltipPostCall = function(kind, fn)
        F.postCalls[kind] = F.postCalls[kind] or {}
        table.insert(F.postCalls[kind], fn)
    end,
}
local function runPostCalls(tooltip, kind, id)
    for _, fn in ipairs(F.postCalls[kind] or {}) do
        fn(tooltip, tooltipData(kind, id))
    end
end
function GameTooltip:SetItemByID(id)
    F.tooltip.lines[#F.tooltip.lines + 1] = tostring(F.itemNames[id] or id)
    runPostCalls(self, 0, id)
end
-- The unit under the mouse, and the icon the game gives it (SetUnitCursorTexture): F.cursorIcons[unit], a file as
-- Ikar's probe read them (2026-11-21).
F.cursorIcons = {}
function SetUnitCursorTexture(texture, unit)
    local file = F.cursorIcons[unit]
    texture.GetTextureFilePath = function()
        return file
    end
    return file ~= nil
end
function GameTooltip:GetUnit()
    return F.unitNames[F.tooltipUnit], F.tooltipUnit
end
function GameTooltip:SetSpellByID(id)
    F.tooltip.lines[#F.tooltip.lines + 1] = tostring(F.spellNames[id] or id)
    runPostCalls(self, 1, id)
end
function GameTooltip:AddDoubleLine(left, right)
    F.tooltip.lines[#F.tooltip.lines + 1] = tostring(left) .. " | " .. tostring(right)
end
ItemRefTooltip = CreateFrame("GameTooltip", "ItemRefTooltip", UIParent)

-- ---------- Chat ----------

ChatTypeInfo = { SKILL = { r = 0.33, g = 0.33, b = 1 } }
NUM_CHAT_WINDOWS = 1
F.chat = {}
ChatFrame1 = CreateFrame("Frame", "ChatFrame1", UIParent)
function ChatFrame1:ContainsMessageGroup(group)
    return group == "SKILL"
end
function ChatFrame1:AddMessage(text, r, g, b)
    F.chat[#F.chat + 1] = { text = text, r = r, g = g, b = b }
end
DEFAULT_CHAT_FRAME = ChatFrame1
ChatFrameUtil.InsertLink = function(link)
    F.inserted = link
    return true
end

-- ---------- Vendors, trainers, loot, quests ----------

F.merchant = {}
MERCHANT_ITEMS_PER_PAGE = 10
MerchantFrame = CreateFrame("Frame", "MerchantFrame", UIParent)
MerchantFrame.page, MerchantFrame.selectedTab = 1, 1
for i = 1, MERCHANT_ITEMS_PER_PAGE do
    CreateFrame("Button", "MerchantItem" .. i .. "ItemButton", MerchantFrame)
end
function MerchantFrame_UpdateMerchantInfo() end
function MerchantFrame_UpdateBuybackInfo() end
function GetMerchantNumItems()
    return #F.merchant
end
function GetMerchantItemID(i)
    return F.merchant[i]
end
-- Prices: F.merchantPrices[item] in copper; F.merchantCosts[item] = { { texture, count, link } } for an extended cost.
F.merchantPrices, F.merchantCosts = {}, {}
-- Stock: F.merchantStock[item], how many are left; -1 (no limit) unless set.
F.merchantStock = {}
C_MerchantFrame = C_MerchantFrame or {}
C_MerchantFrame.GetItemInfo = function(i)
    local item = F.merchant[i]
    if not item then
        return nil
    end
    return { name = F.itemNames[item], texture = 0, price = F.merchantPrices[item] or 0, stackCount = 1,
        numAvailable = F.merchantStock[item] or -1,
        isPurchasable = true, isUsable = true, hasExtendedCost = F.merchantCosts[item] ~= nil, isQuestStartItem = false }
end
function GetMerchantItemCostInfo(i)
    local costs = F.merchantCosts[F.merchant[i]]
    return costs and #costs or 0
end
function GetMerchantItemCostItem(i, n)
    local c = F.merchantCosts[F.merchant[i]]
    c = c and c[n]
    if c then
        return c[1], c[2], c[3], nil
    end
end

function IsTradeskillTrainer()
    return true
end
function GetNumTrainerServices()
    return #F.trainer
end
function GetTrainerServiceInfo(i)
    local s = F.trainer[i]
    if s then
        return s[1], "", s[2], false
    end
end
function GetTrainerServiceSkillReq(i)
    local s = F.trainer[i]
    if s then
        return s[3], s[4], true
    end
end
function GetTrainerServiceItemLink(i)
    local s = F.trainer[i]
    return s and s[6]
end
function GetTrainerServiceCost(i)
    local s = F.trainer[i]
    return s and s[7] or 0, true
end

-- F.loot[slot] = { link, sourceGUID }
F.loot = {}
function GetNumLootItems()
    return #F.loot
end
function GetLootSlotLink(slot)
    return F.loot[slot] and F.loot[slot][1]
end
function GetLootSourceInfo(slot)
    return F.loot[slot] and F.loot[slot][2], 1
end

-- The quest window's rewards: F.questRewards[i] and F.questChoices[i] are { id, link }, either missing as when the
-- game hasn't sent the item's data yet, or a link alone. The log's, by quest: F.logRewards[questID] and
-- F.logChoices[questID], the same.
F.questRewards, F.questChoices, F.logRewards, F.logChoices = {}, {}, {}, {}
local function reward(r)
    if type(r) == "string" then
        return nil, r
    end
    return r and r.id, r and r.link
end
local function info(r)
    local id = reward(r)
    return "", 0, 1, 1, true, id
end
function GetNumQuestRewards()
    return #F.questRewards
end
function GetNumQuestChoices()
    return #F.questChoices
end
function GetQuestItemInfo(kind, i)
    return info((kind == "reward" and F.questRewards or F.questChoices)[i])
end
function GetQuestItemLink(kind, i)
    return select(2, reward((kind == "reward" and F.questRewards or F.questChoices)[i]))
end
local function logList(kind, q)
    return (kind == "reward" and F.logRewards or F.logChoices)[q] or {}
end
function GetNumQuestLogRewards(q)
    return #logList("reward", q)
end
function GetNumQuestLogChoices(q)
    return #logList("choice", q)
end
function GetQuestLogRewardInfo(i, q)
    return info(logList("reward", q)[i])
end
function GetQuestLogChoiceInfo(i, q)
    return info(logList("choice", q)[i])
end
function GetQuestLogItemLink(kind, i, q)
    return select(2, reward(logList(kind, q)[i]))
end
function GetTitleText()
    return F.questTitle
end
C_QuestLog.GetTitleForQuestID = function()
    return nil
end

-- ---------- The auction house ----------

F.ahResults, F.ahRows = {}, {}
C_AuctionHouse = {
    SendBrowseQuery = function(query)
        F.ahQuery = query
    end,
    GetBrowseResults = function()
        return F.ahResults
    end,
    -- F.ahBusy: another addon's query going (Auctionator's scans); the game queues what's sent meanwhile.
    IsThrottledMessageSystemReady = function()
        return not F.ahBusy
    end,
}
AuctionHouseFrame = CreateFrame("Frame", "AuctionHouseFrame", UIParent)
AuctionHouseFrame.BrowseResultsFrame = CreateFrame("Frame", nil, AuctionHouseFrame)
local itemList = CreateFrame("Frame", nil, AuctionHouseFrame.BrowseResultsFrame)
AuctionHouseFrame.BrowseResultsFrame.ItemList = itemList
function itemList:CallRefreshCallback() end
itemList.ScrollBox = CreateFrame("Frame", nil, itemList)
function itemList.ScrollBox:ForEachFrame(fn)
    for _, row in ipairs(F.ahRows) do
        fn(row)
    end
end
-- A browse row as Blizzard's table builder makes it (AuctionHouseTableBuilder.GetBrowseListLayout): the price first
-- (a Text and the money), then the item (its icon and name), the quantity, the favourite's star. The cells' widths are
-- the columns' less their padding, with the game's copper prices: 168 - 14, the rest, 60 - 10, 29 - 15.
function F.AuctionRow(item, count)
    local row = CreateFrame("Button", nil, itemList.ScrollBox)
    row.rowData = { itemKey = { itemID = item } }
    local price, name, quantity, favourite = CreateFrame("Frame", nil, row), CreateFrame("Frame", nil, row),
        CreateFrame("Frame", nil, row), CreateFrame("Frame", nil, row)
    price.Text, price.MoneyDisplay = price:CreateFontString(), CreateFrame("Frame", nil, price)
    name.Icon, name.IconBorder, name.Text = name:CreateTexture(), name:CreateTexture(), name:CreateFontString()
    quantity.Text = quantity:CreateFontString()
    quantity.Text:SetText(tostring(count or 1))
    favourite.FavoriteButton = CreateFrame("Button", nil, favourite)
    price:SetWidth(154)
    name:SetWidth(400)
    quantity:SetWidth(50)
    favourite:SetWidth(14)
    row.cells = { price, name, quantity, favourite }
    F.ahRows[#F.ahRows + 1] = row
    return row
end

-- ---------- The professions window and book ----------

F.windowRecipes, F.windowLearned, F.windowCats = {}, {}, {}
-- With no profession open, the game answers profession 0 with no name, never nil (Blizzard_ProfessionsFrame.lua's
-- Refresh and Professions.GetProfessionInfo test professionID == 0): an invented nil hid the API check's "skill line 0"
-- false alarm, 2026-11-11. The child profession, here, is never available, as in some NPC crafting.
C_TradeSkillUI.GetBaseProfessionInfo = function()
    return F.openProfession and { professionID = F.openProfession, professionName = "Cuisine" } or { professionID = 0, professionName = "" }
end
C_TradeSkillUI.GetChildProfessionInfo = function()
    return { professionID = 0, professionName = "" }
end
C_TradeSkillUI.IsTradeSkillReady = function()
    return F.openProfession ~= nil
end
C_TradeSkillUI.IsTradeSkillLinked = function()
    return false
end
C_TradeSkillUI.IsTradeSkillGuild = function()
    return false
end
C_TradeSkillUI.IsNPCCrafting = function()
    return false
end
-- As the game's, a new list at each call; and a new table of the TradeSkillRecipeInfo structure's 42 fields
-- (TradeSkillUITypesDocumentation), three lists among them, for each recipe asked about (KaLi Recipe's window read,
-- 2026-11-27: the fake's three fields had hidden what reading the window's every recipe at each list update made).
C_TradeSkillUI.GetFilteredRecipeIDs = function()
    return { unpack(F.windowRecipes) }
end
C_TradeSkillUI.GetRecipeInfo = function(id)
    local name = F.spellNames[id] or ("recipe " .. id)
    return { categoryID = F.windowCats[id] or 0, name = name, relativeDifficulty = 1, maxTrivialLevel = 0, itemLevel = 0,
        alternateVerb = "", numSkillUps = 1, canSkillUp = true, firstCraft = false, sourceType = 0,
        learned = F.windowLearned[id] ~= false, disabled = false, favorite = false, supportsQualities = false,
        craftable = true, disabledReason = "", recipeID = id, skillLineAbilityID = id, previousRecipeID = 0,
        nextRecipeID = 0, icon = 134400, hyperlink = "|cffffd000|Henchant:" .. id .. "|h[" .. name .. "]|h|r",
        currentRecipeExperience = 0, nextLevelRecipeExperience = 0, unlockedRecipeLevel = 0, earnedExperience = 0,
        supportsCraftingStats = false, hasSingleItemOutput = true, qualityItemIDs = {}, qualityIlvlBonuses = {},
        alwaysUsesLowestQuality = false, maxQuality = 0, qualityIDs = {}, canCreateMultiple = true, abilityVerb = "",
        abilityAllVerb = "", isRecraft = false, isDummyRecipe = false, isGatheringRecipe = false,
        isEnchantingRecipe = false, isSalvageRecipe = false }
end
-- Every recipe's schematic, learned or not: the data's reagents, or Blizzard's correction of them (F.corrected[id]:
-- { item, count }, with `kind` another type than plain and `required` for those; no item: one it doesn't say), a new
-- table each time (TradeSkillUITypesDocumentation).
F.corrected = {}
C_TradeSkillUI.GetRecipeSchematic = function(id)
    local row = KaLiRecipeDev.ns.RECIPES[id]
    local list, slots = F.corrected[id], {}
    if not list then
        list = {}
        for i = 7, row and #row or 0, 2 do
            list[#list + 1] = { row[i], row[i + 1] }
        end
    end
    for i, r in ipairs(list) do
        slots[i] = { reagents = { { itemID = r[1] } }, quantityRequired = r[2], reagentType = r.kind or 1,
            required = r.kind == nil or r.required == true, variableQuantities = {}, dataSlotIndex = i, slotIndex = i }
    end
    return { recipeID = id, icon = 134400, quantityMin = 1, quantityMax = 1, name = F.spellNames[id] or "", recipeType = 1,
        outputItemID = row and row[6] ~= 0 and row[6] or nil, reagentSlotSchematics = slots, isRecraft = false,
        hasCraftingOperationInfo = false }
end
C_TradeSkillUI.GetCategoryInfo = function()
    return nil
end
C_TradeSkillUI.GetProfessionInfoBySkillLineID = function()
    return nil
end
C_TradeSkillUI.GetTradeSkillDisplayName = function()
    return nil
end
function OpenProfessionUIToSkillLine(skill)
    F.openedSkill = skill
end

local function book(name)
    local f = CreateFrame("Frame", name, UIParent)
    f.ProfessionsContentFrame = CreateFrame("Frame", nil, f)
    for _, key in ipairs({ "PrimaryProfession1", "PrimaryProfession2", "SecondaryProfession1", "SecondaryProfession2",
        "SecondaryProfession3" }) do
        local slot = CreateFrame("Frame", nil, f.ProfessionsContentFrame)
        slot.StatusBar = CreateFrame("StatusBar", nil, slot)
        f.ProfessionsContentFrame[key] = slot
    end
    f:Hide()
    return f
end
ProfessionsFrame = CreateFrame("Frame", "ProfessionsFrame", UIParent)
ProfessionsFrame.CraftingPage = CreateFrame("Frame", nil, ProfessionsFrame)
ProfessionsFrame.CraftingPage.RankBar = CreateFrame("Frame", nil, ProfessionsFrame.CraftingPage)
ProfessionsFrame.BookPage = book(nil)
ProfessionsFrame:Hide()
ProfessionsBookFrame = book("ProfessionsBookFrame")

-- ---------- Bags' frames ----------

NUM_CONTAINER_FRAMES = 1
ContainerFrame1 = CreateFrame("Frame", "ContainerFrame1", UIParent)
ContainerFrame1.buttons = {}
function ContainerFrame1:UpdateItems() end
function ContainerFrame1:EnumerateValidItems()
    local i = 0
    return function()
        i = i + 1
        local b = self.buttons[i]
        if b then
            return i, b
        end
    end
end
function F.BagButton(bag, slot)
    local b = CreateFrame("Button", nil, ContainerFrame1)
    function b:GetBagID()
        return bag
    end
    function b:GetID()
        return slot
    end
    table.insert(ContainerFrame1.buttons, b)
    return b
end

-- ---------- The world map ----------

F.mapNames = { [1457] = "Darnassus", [1438] = "Teldrassil", [1436] = "Marche de l'Ouest" }
C_Map.GetMapInfo = function(id)
    return F.mapNames[id] and { mapID = id, name = F.mapNames[id] } or nil
end
C_Map.CanSetUserWaypointOnMap = function()
    return true
end
C_Map.SetUserWaypoint = function(point)
    F.waypoint = point
end
C_SuperTrack.SetSuperTrackedUserWaypoint = function(on)
    F.superTracked = on
end
UiMapPoint = {
    CreateFromCoordinates = function(map, x, y)
        return { uiMapID = map, position = CreateVector2D(x, y) }
    end,
}
-- Blizzard's pin mixin, the parts a pin uses (MapCanvas_DataProviderBase.lua).
MapCanvasPinMixin = {}
function MapCanvasPinMixin:OnLoad() end
function MapCanvasPinMixin:OnAcquired() end
function MapCanvasPinMixin:OnMouseEnter() end
function MapCanvasPinMixin:OnMouseLeave() end
function MapCanvasPinMixin:DisableInheritedMotionScriptsWarning()
    return false
end
function MapCanvasPinMixin:SetPosition(x, y)
    self.x, self.y = x, y
end
function MapCanvasPinMixin:SetScalingLimits(scaleFactor, startScale, endScale)
    self.scaleFactor, self.startScale, self.endScale = scaleFactor, startScale, endScale
end
function MapCanvasPinMixin:OnMouseUp(button)
    if self.OnMouseClickAction then
        self:OnMouseClickAction(button)
    end
end
-- Right clicks go through a pin to the map, which zooms out on them: the map asks it of each pin it hands out.
function MapCanvasPinMixin:ShouldMouseButtonBePassthrough(button)
    return button == "RightButton"
end
function MapCanvasPinMixin:CheckMouseButtonPassthrough(...)
    self:SetPassThroughButtons()
    local buttons = {}
    for i = 1, select("#", ...) do
        local button = select(i, ...)
        if self:ShouldMouseButtonBePassthrough(button) then
            buttons[#buttons + 1] = button
        end
    end
    self:SetPassThroughButtons(unpack(buttons))
end
MapCanvasDataProviderMixin = {}
function MapCanvasDataProviderMixin:GetMap()
    return self.owningMap
end
WorldMapFrame = CreateFrame("Frame", "WorldMapFrame", UIParent)
F.pins = {}
function WorldMapFrame:AddDataProvider(provider)
    provider.owningMap = self
    self.provider = provider
end
function WorldMapFrame:GetMapID()
    return F.mapShown or 1457
end
-- As Blizzard_MapCanvas.lua's AcquirePin: a frame from the template (the fake's CreateFrame builds it as the XML says);
-- a new pin with the mouse gets the map's own OnEnter and OnLeave, after the map asserts the template has none, and
-- the map's mouse-up handler; then OnLoad, the pin shown, OnAcquired, and the pin asked to let right clicks through
-- (CheckMouseButtonPassthrough, whose SetPassThroughButtons the game blocks in a fight when an addon's data provider
-- is the one acquiring: a map that never asked hid KaLi Recipe's blocked action, 2026-11-16). A real error, as in
-- game, if a template breaks the rule.
function WorldMapFrame:AcquirePin(template, ...)
    local pin = CreateFrame("Frame", nil, self, template)
    if pin:IsMouseEnabled() then
        if not pin:DisableInheritedMotionScriptsWarning() then
            assert(pin:GetScript("OnEnter") == nil, template .. ": the map asserts a pin template has no OnEnter of its own")
            assert(pin:GetScript("OnLeave") == nil, template .. ": the map asserts a pin template has no OnLeave of its own")
        end
        pin:SetScript("OnEnter", pin.OnMouseEnter)
        pin:SetScript("OnLeave", pin.OnMouseLeave)
        pin:SetScript("OnMouseUp", pin.OnMouseUp)
    end
    pin:OnLoad()
    pin:Show()
    pin:OnAcquired(...)
    pin:CheckMouseButtonPassthrough("RightButton")
    F.pins[#F.pins + 1] = pin
    return pin
end
function WorldMapFrame:RemoveAllPinsByTemplate()
    for _, pin in ipairs(F.pins) do
        pin:Hide()
    end
    F.pins = {}
end

-- Mask textures, which the shared fake doesn't make: frames made from here on can. And the addon's own XML templates,
-- which the runner reads from its XML files into F.xmlTemplates[name] = { kind, mixin, mouse, scripts, textures }: the
-- frame gets each texture with a parentKey, its atlas set, the mixin (missing, the game fails to make the frame), the
-- mouse, and each script as the method it names.
F.xmlTemplates = F.xmlTemplates or {}
local baseCreateFrame = CreateFrame
function CreateFrame(kind, name, parent, template)
    local f = baseCreateFrame(kind, name, parent, template)
    f.CreateMaskTexture = function()
        return baseCreateFrame("MaskTexture")
    end
    local t = template and F.xmlTemplates[template]
    if t then
        for key, atlas in pairs(t.textures or {}) do
            f[key] = f:CreateTexture()
            if atlas ~= "" then
                f[key]:SetAtlas(atlas)
            end
        end
        if t.mixin ~= "" then
            local mixin = _G[t.mixin]
            assert(type(mixin) == "table", template .. ": its mixin " .. t.mixin .. " doesn't exist yet")
            Mixin(f, mixin)
        end
        f:EnableMouse(t.mouse)
        for script, method in pairs(t.scripts) do
            f:SetScript(script, f[method] or error(template .. ": no method " .. tostring(method) .. " for " .. script))
        end
    end
    -- Blizzard's corner grip (PanelResizeButtonMixin, SharedUIPanelTemplates.lua): Init takes the window and its
    -- bounds and wraps its OnSizeChanged, which keeps the bounds and calls resizeCallback while the grip is held; the
    -- mouse down starts sizing, the mouse up stops it and calls resizeStoppedCallback.
    if template == "PanelResizeButtonTemplate" then
        function f:Init(target, minW, minH, maxW, maxH)
            self.target, self.minWidth, self.minHeight, self.maxWidth, self.maxHeight = target, minW, minH, maxW, maxH
            local original = target:GetScript("OnSizeChanged") or function() end
            target:SetScript("OnSizeChanged", function(t, w, h)
                original(t, w, h)
                if not self.isActive then
                    return
                end
                w = math.max(self.minWidth, math.min(self.maxWidth or w, w))
                h = math.max(self.minHeight, math.min(self.maxHeight or h, h))
                t:SetSize(w, h)
                if self.resizeCallback then
                    self.resizeCallback(self, w, h, self.isActive)
                end
            end)
        end
        f:SetScript("OnMouseDown", function(self)
            self.isActive = true
            self.target.sizing = "BOTTOMRIGHT"
        end)
        f:SetScript("OnMouseUp", function(self)
            self.isActive = false
            self.target.sizing = nil
            if self.resizeStoppedCallback then
                self.resizeStoppedCallback(self.target)
            end
        end)
    end
    -- Blizzard's ButtonFrameTemplate: its border a child frame at level 500, its title and close button at 510, and
    -- its inset ($parentInset, InsetFrameTemplate) at its own level.
    if template == "ButtonFrameTemplate" then
        f.Inset = baseCreateFrame("Frame", name and (name .. "Inset") or nil, f)
        f.Inset:SetFrameLevel(f:GetFrameLevel())
        f.NineSlice = baseCreateFrame("Frame", nil, f, "NineSlicePanelTemplate")
        f.CloseButton = baseCreateFrame("Button", nil, f, "UIPanelCloseButton")
        f.CloseButton:SetPoint("TOPRIGHT", 0, 3)
    end
    return f
end

-- Sounds: PlaySound returns whether it will play and a handle, as in game; F.sounds lists the kits played with their
-- handles and the volume asked (C_Sound.PlaySoundWithOptions's volumeOverride, else none), F.stopped the handles
-- StopSound was given, with the fade-out in milliseconds.
-- A sound's volume as GetSoundScaledVolume reads it back: the kit's own (SoundKit's VolumeFloat), or the one asked in
-- its place, the player's volumes at full.
F.sounds, F.stopped, F.soundHandle, F.scaled = {}, {}, 0, {}
F.kitVolume = { [3093] = 0.3, [1209] = 0.5, [1192] = 0.6 }
function PlaySound(kit)
    F.soundHandle = F.soundHandle + 1
    F.sounds[#F.sounds + 1] = { kit = kit, handle = F.soundHandle }
    F.scaled[F.soundHandle] = F.kitVolume[kit] or 1
    return F.soundRefused ~= kit, F.soundHandle
end
C_Sound = C_Sound or {}
function C_Sound.PlaySoundWithOptions(params)
    F.soundHandle = F.soundHandle + 1
    F.sounds[#F.sounds + 1] = { kit = params.soundKitID, handle = F.soundHandle, volume = params.volumeOverride,
        channel = params.uiSoundSubType }
    F.scaled[F.soundHandle] = params.volumeOverride or F.kitVolume[params.soundKitID] or 1
    return F.soundRefused ~= params.soundKitID, F.soundHandle
end
function C_Sound.GetSoundScaledVolume(handle)
    return F.scaled[handle] or 0
end
function StopSound(handle, fade)
    F.stopped[handle] = fade or 0
end
F.cvars.Sound_EnableAllSound, F.cvars.Sound_EnableSFX = "1", "1"
C_CVar.GetCVar = function(name)
    return F.cvars[name]
end

-- As the game's AddOnSettingMixin:Init (Blizzard_Setting.lua, SecureSetVariableTblDefaultValue): a setting writes its
-- default into the saved table when the key is nil. The addon's options read their defaults through, so nothing gets
-- written; the smoke test checks it.
do
    local register = Settings.RegisterAddOnSetting
    Settings.RegisterAddOnSetting = function(category, variable, key, tbl, varType, name, default)
        if tbl[key] == nil then
            tbl[key] = default
        end
        return register(category, variable, key, tbl, varType, name, default)
    end
end

-- What the API check looks for that the shared fake lacks: the font objects the addon names, and a few globals.
for _, name in ipairs({ "GameFontNormal", "GameFontNormalSmall", "GameFontNormalLarge", "GameFontHighlight", "GameFontHighlightSmall",
    "GameFontDisable", "GameFontDisableSmall", "GameFontHighlightMedium", "GameFontHighlightLarge", "GameFontDisableMed2" }) do
    _G[name] = _G[name] or CreateFont(name)
end
NUM_BAG_SLOTS = 4
ContainerFrameCombinedBags = CreateFrame("Frame", "ContainerFrameCombinedBags", UIParent)
ContainerFrameCombinedBags:Hide()

-- The minimap, round unless a test sets F.minimapShape (SexyMap and the like define GetMinimapShape), and the pointer.
Minimap = CreateFrame("Frame", "Minimap", UIParent)
Minimap:SetSize(198, 198)
function GetMinimapShape()
    return F.minimapShape or "ROUND"
end
F.cursor = { 0, 0 }
function GetCursorPosition()
    return F.cursor[1], F.cursor[2]
end
WOW_PROJECT_MAINLINE, WOW_PROJECT_ID = 1, 1

-- LibStub and LibDataBroker-1.1 as an information bar such as Titan Panel loads them, reduced to what the addon calls.
-- F.ldb.objects holds what was registered, as the bar would list it.
F.ldb = { objects = {} }
function F.ldb:NewDataObject(name, object)
    if self.objects[name] then
        return nil
    end
    self.objects[name] = object
    return object
end
function F.ldb:GetDataObjectByName(name)
    return self.objects[name]
end
LibStub = setmetatable({ libs = { ["LibDataBroker-1.1"] = F.ldb } }, {
    __call = function(self, major, silent)
        return self:GetLibrary(major, silent)
    end,
})
function LibStub:GetLibrary(major, silent)
    local lib = self.libs[major]
    if not lib and not silent then
        error("Cannot find a library instance of " .. tostring(major))
    end
    return lib, lib and 4 or nil
end

-- Baganator's corner widgets, reduced to what the addon calls (its API/Main.lua and ItemViewCommon/ItemButton.lua,
-- version 877). Each corner of a slot has a list of widgets and shows one: the first whose update says true. A widget
-- registered with a place goes into its corner's list at that rank, once. « quantity » is Baganator's own, the slot's
-- count, shown above one; the other names of its default lists have no widget here and are passed over, as Baganator
-- passes over a name whose addon is gone.
F.baganator = { widgets = {}, refreshes = 0, corners = { top_left = { "junk", "item_level" }, top_right = {},
    bottom_left = { "equipment_set" }, bottom_right = { "quantity" } } }
Baganator = { API = {} }
function Baganator.API.RegisterCornerWidget(label, id, onUpdate, onInit, defaultPosition)
    assert(id and label and onUpdate and onInit and not F.baganator.widgets[id])
    F.baganator.widgets[id] = { label = label, update = onUpdate, init = onInit }
    if defaultPosition then
        local list = F.baganator.corners[defaultPosition.corner]
        table.insert(list, math.min(defaultPosition.priority, #list + 1), id)
    end
end
function Baganator.API.GetCurrentCornerForWidget(id)
    for corner, list in pairs(F.baganator.corners) do
        for _, known in ipairs(list) do
            if known == id then
                return corner
            end
        end
    end
end
function Baganator.API.RequestItemButtonsRefresh()
    F.baganator.refreshes = F.baganator.refreshes + 1
end
Baganator.API.RegisterCornerWidget("Quantity", "quantity", function(_, details)
    return details.itemCount > 1
end, function(slot)
    return slot.Count
end)
-- A slot of Baganator's bags, its widgets made once and hidden (ApplyItemDetailSettings).
function F.BaganatorSlot()
    local slot = CreateFrame("Button", nil, UIParent)
    slot.Count = slot:CreateFontString()
    slot.widgets = {}
    for _, list in pairs(F.baganator.corners) do
        for _, id in ipairs(list) do
            local widget = F.baganator.widgets[id]
            if widget then
                slot.widgets[id] = widget.init(slot)
                slot.widgets[id]:Hide()
            end
        end
    end
    return slot
end
-- An item set on a slot (GetInfo, then the corners' callbacks): every widget hidden, then in each corner the first
-- whose update says true is shown and the others of the corner aren't asked. Returns the widget shown by corner.
function F.BaganatorSet(slot, details)
    local shown = {}
    for _, widget in pairs(slot.widgets) do
        widget:Hide()
    end
    for corner, list in pairs(F.baganator.corners) do
        for _, id in ipairs(list) do
            local widget = slot.widgets[id]
            if widget and F.baganator.widgets[id].update(widget, details) then
                widget:Show()
                shown[corner] = id
                break
            end
        end
    end
    return shown
end
