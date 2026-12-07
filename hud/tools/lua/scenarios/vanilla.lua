-- The folded chat as Blizzard shows it, without FlareUI (Ikar 2026-12-06: "in vanilla wow, the chat is broken when
-- collapsed. Also, the social icon shoudl be hidden when collapsed"). What FlareUI parks or hides shows then, and isn't
-- the chat's child, so the chat's alpha doesn't reach it: the docked tabs, children of the tab dock (FCFDock_UpdateTabs),
-- with its overflow button; the social button (QuickJoinToast.xml, on UIParent); the text-to-speech button, in a frame
-- of its own on UIParent (TextToSpeech.xml); the menu button, on the chat's side
-- column; the typing box, which ChatFrameEditBox.lua moves to UIParent, shown at 0.35 by the chat style « messagerie
-- instantanée ». A see-through frame still takes the mouse.
local F = FakeWoW
-- the chat low on the left, on the plate, as the smoke places it
do
    local dx, dy = 40 - ChatFrame1.left, 40 - (ChatFrame1.top - ChatFrame1.height)
    for _, part in ipairs({ ChatFrame1, unpack(ChatFrame1.attached) }) do
        part.left, part.top = part.left + dx, part.top + dy
    end
end
local dock = GeneralDockManager
local tab1 = CreateFrame("Button", "ChatFrame1Tab", dock)
local tab2 = CreateFrame("Button", "ChatFrame2Tab", dock)
dock.overflowButton = CreateFrame("Button", nil, dock)
CreateFrame("Button", "QuickJoinToastButton", UIParent)
CreateFrame("Frame", "TextToSpeechButtonFrame", UIParent)
CreateFrame("Button", "TextToSpeechButton", TextToSpeechButtonFrame)
CreateFrame("Button", "ChatFrameMenuButton", ChatFrame1.buttonFrame)
local box = ChatFrame1EditBox
local clickable = { tab1, tab2, dock.overflowButton, QuickJoinToastButton, TextToSpeechButton, ChatFrameMenuButton,
    box }
for _, f in ipairs(clickable) do
    f:EnableMouse(true)
end
-- the tab not picked faded by the game (FCFTab_UpdateAlpha), the box inactive
tab2:SetAlpha(0.4)
box:SetAlpha(0.35)
local names = { [dock] = "the tab dock", [tab1] = "the chat's tab", [tab2] = "the second tab",
    [dock.overflowButton] = "the dock's overflow button", [QuickJoinToastButton] = "the social button",
    [TextToSpeechButton] = "the text-to-speech button",
    [ChatFrameMenuButton] = "the menu button", [box] = "the typing box" }
-- what still shows or takes the mouse, named
local function showing(list)
    local out = {}
    for _, f in ipairs(list) do
        if f:GetEffectiveAlpha() > 0 or f:IsMouseEnabled() then
            out[#out + 1] = names[f]
        end
    end
    return table.concat(out, ", ")
end

login()
local o = ns.db.options
o.chatFolded, o.foldAnim, o.foldSound, o.chatPeekOnType = true, false, "none", false
ns.ApplyAll()
F.RunTimers()
expect(ns.Windows.Progress("ChatFrame1") == 1 and ChatFrame1:GetEffectiveAlpha() == 0, "setup: the chat folded")

local all = { dock, tab1, tab2, dock.overflowButton, QuickJoinToastButton, TextToSpeechButton, ChatFrameMenuButton,
    box }
expect(showing(all) == "", "folded without FlareUI, what shows with the chat still shows or takes the mouse: "
    .. showing(all))

-- A line typed in the folded chat, typing not unfolding it: the box shows as the game sets it (ChatFrameUtil.ActivateChat:
-- 1, then the keyboard), the rest stays hidden; the line sent (the box's Deactivate: 0.35, the keyboard let go), hidden
box:SetAlpha(1)
F.RunScript(box, "OnEditFocusGained")
F.RunTimers()
expect(ns.Windows.Progress("ChatFrame1") == 1 and box:GetAlpha() == 1 and box:IsMouseEnabled(),
    "a line typed in the folded chat, its box doesn't show as the game set it: alpha " .. tostring(box:GetAlpha()))
local rest = { dock, tab1, tab2, QuickJoinToastButton, TextToSpeechButton }
expect(showing(rest) == "", "a line typed in the folded chat, more than its box shows: " .. showing(rest))
box:SetAlpha(0.35)
F.RunScript(box, "OnEditFocusLost")
F.RunTimers()
expect(box:GetEffectiveAlpha() == 0 and not box:IsMouseEnabled(),
    "the line sent, the folded chat's typing box still shows or takes the mouse")

-- Unfolded: each as it was, the box as the game last set it
ns.Windows.Toggle("ChatFrame1")
F.RunTimers()
local wrong = {}
for f, alpha in pairs({ [dock] = 1, [tab1] = 1, [tab2] = 0.4, [QuickJoinToastButton] = 1, [TextToSpeechButton] = 1,
    [box] = 0.35 }) do
    if f:GetAlpha() ~= alpha then
        wrong[#wrong + 1] = names[f] .. " at " .. f:GetAlpha()
    end
end
for _, f in ipairs(clickable) do
    if not f:IsMouseEnabled() then
        wrong[#wrong + 1] = names[f] .. " deaf to the mouse"
    end
end
expect(ns.Windows.Progress("ChatFrame1") == 0 and #wrong == 0 and errors() == 0,
    "the chat unfolded, what shows with it isn't as it was: " .. table.concat(wrong, ", ") .. " " .. select(2, errors()))
