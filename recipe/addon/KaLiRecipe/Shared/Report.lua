-- Copied from shared/addon/Report.lua by tools/sync_shared.py: edit the source, not this copy.
-- The bug report, shared by the KaLi addons: what the addon sees, as plain text, and the window that hands it over.
-- An addon reaches neither the clipboard nor the web, so the window gives two things to copy: a link that opens a new
-- issue in the browser, its title and question already there, then the report, pasted into it. The report stays out of
-- the link: a real one runs well past what a link carries, and a link holding only its start passes for the whole
-- (Ikar, 2026-11-11). No character or realm name goes in it.
--
-- The addon's UI/Report.lua sets Report.URL (where reports are posted, or nil), Report.MAIL (the address reports can
-- be mailed to, or nil), Report.StatusLines (more lines for the status, after Commands.StatusText()) and
-- Report.Sections ({ name, fn } in order, between the game's warnings and the list of addons). Opened with
-- Report.Open().
local _, ns = ...
local L = ns.L

local Report = {}
ns.Report = Report

Report.URL = nil
-- For a player without a GitHub account: KaLi's mailbox, which files each report as an issue without the sender's
-- address (Ikar 2026-11-24: "Can we have a mail maybe instead? Can it be processed? A gmail for kali?"; tools/mail).
Report.MAIL = nil
Report.Sections = {}

-- GitHub takes 65,536 characters in an issue.
local MAX_CHARS = 60000
local LOG_LINES = 100

local function plain(text)
    return (tostring(text):gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", ""):gsub("|A.-|a", ""):gsub("|T.-|t", ""):gsub("|H.-|h", ""):gsub("|h", ""))
end

local function dev()
    local d = ns.DevDB()
    return type(d) == "table" and d or {}
end

function Report.NoData()
    return "(no saved data: " .. tostring(ns.disabled) .. ")"
end

-- The names in list a that list b lacks.
local function without(a, b)
    local inB, out = {}, {}
    for _, name in ipairs(b or {}) do
        inB[name] = true
    end
    for _, name in ipairs(a or {}) do
        if not inB[name] then
            out[#out + 1] = name
        end
    end
    return out
end

local function statusText()
    local lines = { ns.Commands.StatusText() }
    if Report.StatusLines then
        lines[#lines + 1] = Report.StatusLines()
    end
    return table.concat(lines, "\n")
end

local function apiText()
    local r = ns.SelfCheck.Run()
    local lines = { string.format("checked %d, missing %d, not loaded so not checked %d", r.checked, #r.missing, r.skipped) }
    for _, m in ipairs(r.missing) do
        lines[#lines + 1] = "  missing: " .. m
    end
    lines[#lines + 1] = string.format("assumptions: %d tried, %d things not as the addon assumes", #r.assumed, r.failing)
    for _, a in ipairs(r.assumed) do
        lines[#lines + 1] = string.format("  %s: looked at %d%s", a.name, a.looked, a.note and (", " .. a.note) or "")
        for _, w in ipairs(a.wrong) do
            lines[#lines + 1] = "    not as assumed: " .. w
        end
    end
    local history = dev().apiChecks
    history = type(history) == "table" and history or {}
    for _, e in ipairs(history) do
        lines[#lines + 1] = string.format("  at login, build %s, %s, %s: %d missing, %d not as assumed", tostring(e.build),
            tostring(e.version), tostring(e.when), #(e.missing or {}), e.failing or 0)
        -- What didn't hold when the chat said so, which the check as it stands may no longer find.
        local told = type(e.told) == "table" and e.told
        if told and type(told.what) == "table" then
            lines[#lines + 1] = "    said in chat at " .. tostring(told.when) .. ", for:"
            for _, w in ipairs(told.what) do
                lines[#lines + 1] = "      " .. tostring(w)
            end
        end
    end
    -- What a patch broke: the difference with the last other build seen.
    local _, build = GetBuildInfo()
    for i = #history, 1, -1 do
        local e = history[i]
        if e.build ~= build then
            local gone, back = without(r.missing, e.missing), without(e.missing, r.missing)
            lines[#lines + 1] = string.format("  since build %s: newly missing %s; back %s", tostring(e.build),
                #gone > 0 and table.concat(gone, ", ") or "none", #back > 0 and table.concat(back, ", ") or "none")
            break
        end
    end
    return table.concat(lines, "\n")
end

-- What the player changed.
function Report.OptionsText()
    if not ns.db then
        return Report.NoData()
    end
    local lines = ns.Serialize(ns.db.options)
    return #lines > 0 and table.concat(lines, "\n") or "(all at their defaults)"
end

local function addonsText()
    local names = {}
    for i = 1, C_AddOns.GetNumAddOns() do
        local name = C_AddOns.GetAddOnInfo(i)
        if name and C_AddOns.IsAddOnLoaded(name) then
            names[#names + 1] = name .. " " .. tostring(C_AddOns.GetAddOnMetadata(name, "Version") or "?")
        end
    end
    return #names .. " loaded: " .. table.concat(names, ", ")
end

local function testsText()
    local t = dev().lastTests
    if type(t) ~= "table" then
        return "(never run in game)"
    end
    return string.format("%s, %s, build %s: %s", tostring(t.when), tostring(t.version), tostring(t.build or "?"),
        tostring(t.summary))
end

local function logText()
    local d = dev()
    local log = type(d.log) == "table" and d.log or {}
    local lines = { "debug mode " .. (d.debug and "on" or "off") .. ", " .. #log .. " lines" }
    for i = math.max(1, #log - LOG_LINES + 1), #log do
        lines[#lines + 1] = log[i]
    end
    return table.concat(lines, "\n")
end

-- What the game hides from addons, as this player's game does it (2026-12-07, after a player's error on a value it
-- hid): its restrictions on now, the ones forced for testing, and the events whose payload came with something hidden
-- since login, the most first.
local function hiddenText()
    local on = ns.Debug.Restrictions()
    local forced, of = ns.Commands.Forced()
    local events = {}
    for event, n in pairs(ns.HiddenCounts()) do
        events[#events + 1] = { event = event, n = n }
    end
    table.sort(events, function(a, b)
        if a.n ~= b.n then
            return a.n > b.n
        end
        return a.event < b.event
    end)
    for i, e in ipairs(events) do
        events[i] = e.event .. " " .. e.n
    end
    return "restricted now: " .. (#on > 0 and table.concat(on, ", ") or "none") .. "\nforced for testing: " .. forced
        .. " of " .. of .. "\npayloads hidden since login: " .. (#events > 0 and table.concat(events, ", ") or "none")
end

-- The most telling first, as a report too long loses its end.
local function sections()
    local list = {
        { "status", statusText },
        { "api check", apiText },
        { "errors", function()
            return ns.Debug.ErrorsText()
        end },
        { "game warnings", function()
            return ns.SelfCheck.WarningsText()
        end },
        { "hidden values", hiddenText },
    }
    for _, s in ipairs(Report.Sections) do
        list[#list + 1] = s
    end
    list[#list + 1] = { "addons", addonsText }
    list[#list + 1] = { "tests", testsText }
    list[#list + 1] = { "log", logText }
    return list
end

-- Each part is made apart, so one that fails leaves the others. No ``` in it, so it can't close the block the issue
-- pastes it in.
function Report.Text()
    local out = { string.format("%s bug report, %s", ns.TITLE, date("%Y-%m-%d %H:%M:%S")), "" }
    for _, s in ipairs(sections()) do
        local ok, text = pcall(s[2])
        out[#out + 1] = "== " .. s[1] .. " =="
        out[#out + 1] = plain(ok and text or "(failed: " .. tostring(text) .. ")")
        out[#out + 1] = ""
    end
    local text = table.concat(out, "\n"):gsub("```", "'''")
    if #text > MAX_CHARS then
        text = (text:sub(1, MAX_CHARS):match("^(.*)\n") or "") .. "\n(cut at " .. MAX_CHARS .. " characters)"
    end
    return text
end

-- Byte by byte, so accents arrive whole and no | reaches the edit box, where the game would read it as a code. The
-- letters are spelt out: %w follows the system's code page, and took the first byte of « é » for a letter (found
-- 2026-11-11, on Windows).
local function encode(text)
    return (text:gsub("[^A-Za-z0-9%-%._~]", function(c)
        return string.format("%%%02X", c:byte())
    end))
end

-- The address of a new issue: a title to finish, a line asking what happened, and a block saying to paste the report
-- in its place. A few hundred characters, which every browser and GitHub's sign-in keep. nil without Report.URL.
function Report.Link()
    if not Report.URL then
        return nil
    end
    return Report.URL .. "?title=" .. encode(ns.TITLE .. " " .. tostring(ns.VERSION) .. ": ") .. "&body="
        .. encode(L.REPORT_ASK .. "\n\n\n```text\n" .. L.REPORT_PASTE .. "\n```\n")
end

local frame
local current, link = "", ""
-- The window's height, and what the mailbox's lines add to it.
local HEIGHT, MAIL_HEIGHT = 540, 90

-- What the player types is undone, so the text stays whole for Ctrl+C.
local function readOnly(edit, text)
    edit:SetScript("OnTextChanged", function(self, userInput)
        if userInput then
            self:SetText(text())
            self:HighlightText()
        end
    end)
end

-- The game copies on the key itself, so the box lets go of the keyboard just after, and says what comes next.
local function onCopy(edit, hint, after)
    edit:SetScript("OnKeyDown", function(_, key)
        if key == "C" and (IsControlKeyDown() or IsMetaKeyDown and IsMetaKeyDown()) then
            C_Timer.After(0, function()
                edit:ClearFocus()
                hint:SetText(after)
            end)
        end
    end)
end

local function fill()
    current = Report.Text()
    frame.Box:SetText(current)
    frame.Box:SetCursorPosition(0)
    frame.Hint:SetText("")
    frame.LinkHint:SetText("")
    local address = Report.Link()
    link = address or ""
    frame.URL:SetShown(address ~= nil)
    frame.LinkCopy:SetShown(address ~= nil)
    frame.NoURL:SetShown(address == nil)
    frame.URL:SetText(link)
    frame.URL:SetCursorPosition(0)
    -- The mailbox's lines when there's one, the report's button under them; the window taller by as much.
    local mail = Report.MAIL
    frame.MailText:SetShown(mail ~= nil)
    frame.Mail:SetShown(mail ~= nil)
    frame.MailHint:SetText("")
    frame.Mail:SetText(mail or "")
    frame.Mail:SetCursorPosition(0)
    frame.Copy:ClearAllPoints()
    if mail then
        frame.Copy:SetPoint("TOPLEFT", frame.Mail, "BOTTOMLEFT", -6, -14)
    else
        frame.Copy:SetPoint("TOPLEFT", frame.LinkCopy, "BOTTOMLEFT", 0, -10)
    end
    frame:SetHeight(mail and HEIGHT + MAIL_HEIGHT or HEIGHT)
end

local function build()
    local function child(kind, template)
        local f = CreateFrame(kind, nil, nil, template)
        f:SetParent(frame)
        return f
    end
    local name = ns.ADDON .. "Report"
    frame = CreateFrame("Frame", name, nil, "DefaultPanelFlatTemplate")
    frame:SetParent(UIParent)
    frame:SetFrameStrata("DIALOG")
    frame:SetSize(560, HEIGHT)
    frame:SetPoint("CENTER")
    frame:SetTitle(L.REPORT_TITLE)
    ns.Movable(frame)
    tinsert(UISpecialFrames, name)

    -- Where Forever's own close button sits on this panel.
    ns.CloseButton(frame, 0, 3):SetSize(28, 28)

    local intro = frame:CreateFontString(nil, "ARTWORK", "GameFontHighlight")
    intro:SetPoint("TOPLEFT", 20, -34)
    intro:SetPoint("TOPRIGHT", -20, -34)
    intro:SetJustifyH("LEFT")
    intro:SetText(L.REPORT_INTRO)

    local label = frame:CreateFontString(nil, "ARTWORK", "GameFontNormal")
    label:SetPoint("TOPLEFT", intro, "BOTTOMLEFT", 0, -16)
    label:SetText(L.REPORT_ADDRESS)
    frame.URL = child("EditBox", "InputBoxTemplate")
    frame.URL:SetAutoFocus(false)
    -- The link runs past what an edit box may hold by default.
    frame.URL:SetMaxLetters(0)
    frame.URL:SetSize(400, 20)
    frame.URL:SetPoint("LEFT", label, "RIGHT", 14, 0)
    readOnly(frame.URL, function()
        return link
    end)
    frame.URL:SetScript("OnEscapePressed", frame.URL.ClearFocus)
    frame.NoURL = frame:CreateFontString(nil, "ARTWORK", "GameFontDisable")
    frame.NoURL:SetPoint("LEFT", label, "RIGHT", 8, 0)
    frame.NoURL:SetText(L.REPORT_NO_ADDRESS)

    frame.LinkCopy = child("Button", "UIPanelButtonTemplate")
    frame.LinkCopy:SetSize(200, 24)
    frame.LinkCopy:SetPoint("TOPLEFT", label, "BOTTOMLEFT", 0, -14)
    frame.LinkCopy:SetText(L.REPORT_LINK)
    frame.LinkCopy:SetScript("OnClick", function()
        ns.SafeCall(Report.SelectLink)
    end)
    frame.LinkHint = frame:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
    frame.LinkHint:SetPoint("LEFT", frame.LinkCopy, "RIGHT", 12, 0)
    onCopy(frame.URL, frame.LinkHint, L.REPORT_LINK_COPIED)

    -- Or, without a GitHub account, the mailbox's address: a click selects it for Ctrl+C.
    frame.MailText = frame:CreateFontString(nil, "ARTWORK", "GameFontHighlight")
    frame.MailText:SetPoint("TOPLEFT", frame.LinkCopy, "BOTTOMLEFT", 0, -14)
    frame.MailText:SetPoint("RIGHT", frame, "RIGHT", -20, 0)
    frame.MailText:SetJustifyH("LEFT")
    frame.MailText:SetText(L.REPORT_MAIL)
    frame.Mail = child("EditBox", "InputBoxTemplate")
    frame.Mail:SetAutoFocus(false)
    -- Room for the address, the rest of the line for the hint beside it.
    frame.Mail:SetSize(230, 20)
    frame.Mail:SetPoint("TOPLEFT", frame.MailText, "BOTTOMLEFT", 6, -8)
    readOnly(frame.Mail, function()
        return Report.MAIL or ""
    end)
    frame.Mail:SetScript("OnEscapePressed", frame.Mail.ClearFocus)
    frame.MailHint = frame:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
    frame.MailHint:SetPoint("LEFT", frame.Mail, "RIGHT", 12, 0)
    -- Up to the window's edge, a longer language's hint on two lines rather than past it.
    frame.MailHint:SetPoint("RIGHT", frame, "RIGHT", -20, 0)
    frame.MailHint:SetJustifyH("LEFT")
    local function selectMail(self)
        self:HighlightText()
        frame.MailHint:SetText(L.REPORT_PRESS_COPY)
    end
    frame.Mail:SetScript("OnEditFocusGained", selectMail)
    frame.Mail:SetScript("OnMouseUp", selectMail)
    onCopy(frame.Mail, frame.MailHint, L.REPORT_MAIL_COPIED)

    -- Then the report, to paste into the issue.
    frame.Copy = child("Button", "UIPanelButtonTemplate")
    frame.Copy:SetSize(200, 24)
    frame.Copy:SetPoint("TOPLEFT", frame.LinkCopy, "BOTTOMLEFT", 0, -10)
    frame.Copy:SetText(L.REPORT_COPY)
    frame.Copy:SetScript("OnClick", function()
        ns.SafeCall(Report.Select)
    end)
    frame.Hint = frame:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
    frame.Hint:SetPoint("LEFT", frame.Copy, "RIGHT", 12, 0)

    local scroll = child("ScrollFrame", "UIPanelScrollFrameTemplate")
    scroll:SetPoint("TOPLEFT", frame.Copy, "BOTTOMLEFT", 0, -12)
    scroll:SetPoint("BOTTOMRIGHT", -36, 16)
    frame.Box = CreateFrame("EditBox", nil, nil)
    frame.Box:SetParent(scroll)
    frame.Box:SetMultiLine(true)
    frame.Box:SetAutoFocus(false)
    frame.Box:SetFontObject(ChatFontNormal)
    frame.Box:SetWidth(484)
    scroll:SetScrollChild(frame.Box)
    readOnly(frame.Box, function()
        return current
    end)
    frame.Box:SetScript("OnEscapePressed", frame.Box.ClearFocus)
    onCopy(frame.Box, frame.Hint, L.REPORT_COPIED)

    frame:SetScript("OnShow", function()
        ns.SafeCall(fill)
    end)
    frame:Hide()
end

-- The button: the report made again, selected, for Ctrl+C.
function Report.Select()
    fill()
    frame.Box:SetFocus()
    frame.Box:HighlightText()
    frame.Hint:SetText(L.REPORT_PRESS_COPY)
end

-- The link's button: made again with the report, selected, for Ctrl+C.
function Report.SelectLink()
    fill()
    if link == "" then
        return
    end
    frame.URL:SetFocus()
    frame.URL:HighlightText()
    frame.LinkHint:SetText(L.REPORT_PRESS_COPY)
end

function Report.Open()
    if not frame then
        build()
    end
    if frame:IsShown() then
        fill()
    else
        frame:Show()
    end
    frame:Raise()
end

-- For the offline smoke test.
function Report.Frame()
    return frame
end
