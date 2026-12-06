local MobSpy = MobSpy
local Window = {}
MobSpy.Window = Window

local MAX_ROWS = 15
local ROW_HEIGHT = 16
local HEADER = 22   -- title bar height when shown
local EDGE = 6      -- padding inside the border
local FOOTER = 14   -- status line at the bottom: warnings and "+N" rows that do not fit
local WIDTH = 230
local DRAW_INTERVAL = 0.25 -- at most 4 redraws a second
local COLORS = { hostile = "ff4040", neutral = "ffd100" }
local STALE_COLOR = "808080" -- out of nameplate range, remembered for a while
local RANK_TAGS = { normal = "", elite = "+", rare = " R", rareelite = " R+" }
local WATCHED_ICON = "Interface\\TargetingFrame\\UI-RaidTargetingIcon_1" -- star raid marker
-- The default UI font has no ő and ű; the game's Arial Narrow is used for the window texts.
local FONT = "Fonts\\ARIALN.TTF"

local STYLES = {
	tooltip = { bgFile = "Interface\\Tooltips\\UI-Tooltip-Background",
		edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border", edgeSize = 12, inset = 3, tint = 0 },
	dialog = { bgFile = "Interface\\DialogFrame\\UI-DialogBox-Background",
		edgeFile = "Interface\\DialogFrame\\UI-DialogBox-Border", edgeSize = 16, inset = 4, tint = 1 },
	solid = { bgFile = "Interface\\Buttons\\WHITE8X8", edgeFile = "Interface\\Buttons\\WHITE8X8",
		edgeSize = 1, inset = 1, tint = 0 },
}

-- The backdrop table for a style name, or nil for "none" (borderless, transparent).
function Window.BackdropFor(style)
	if style == "none" then return nil end
	local s = STYLES[style] or STYLES.tooltip
	return { bgFile = s.bgFile, edgeFile = s.edgeFile, edgeSize = s.edgeSize,
		insets = { left = s.inset, right = s.inset, top = s.inset, bottom = s.inset } }
end

-- The bottom line: a warning, and how many rows did not fit. nil when there is nothing to say.
function Window.FooterText(status, total, shown)
	local more = total > shown and ("+" .. (total - shown)) or nil
	if status and more then return status .. "  " .. more end
	return status or more
end

local frame, rows, footerText, title, closeButton, gearButton, grip
local pending, dirty

-- The rows are secure buttons (they target a mob by name). While in combat the client
-- refuses to show, hide, move or re-attribute them, so those wait for PLAYER_REGEN_ENABLED;
-- only the texts change in combat.
local function inCombat()
	return InCombatLockdown and InCombatLockdown()
end

local function settings()
	return MobSpyDB.window
end

local function topOffset()
	return settings().header and HEADER or EDGE
end

local function savePosition()
	local point, _, relPoint, x, y = frame:GetPoint(1)
	local w = settings()
	w.point, w.relPoint, w.x, w.y = point, relPoint, x, y
	w.width, w.height = frame:GetWidth(), frame:GetHeight()
end

local function restorePosition()
	local w = settings()
	frame:ClearAllPoints()
	frame:SetPoint(w.point or "CENTER", UIParent, w.relPoint or "CENTER", w.x or 300, w.y or 0)
	frame:SetSize(w.width or WIDTH, w.height or (HEADER + 6 * ROW_HEIGHT + FOOTER + EDGE))
end

-- How many rows fit the height the user gave the window.
local function visibleRows()
	local room = frame:GetHeight() - topOffset() - FOOTER - EDGE
	return math.max(1, math.min(MAX_ROWS, math.floor(room / ROW_HEIGHT)))
end

local function startMoving()
	if not settings().locked and not inCombat() then frame:StartMoving() end
end

local function stopMoving()
	frame:StopMovingOrSizing()
	savePosition()
end

local function font(name, size)
	local f = CreateFont(name)
	f:SetFont(FONT, size, "")
	f:SetShadowOffset(1, -1)
	return f
end

local function createRow(i, fontObject)
	local row = CreateFrame("Button", "MobSpyRow" .. i, frame, "SecureActionButtonTemplate")
	row:SetHeight(ROW_HEIGHT)
	row:RegisterForClicks("AnyUp", "AnyDown")
	row:SetAttribute("type1", "macro") -- left click targets; the template acts once, on press or release (ActionButtonUseKeyDown)
	row:SetHighlightTexture("Interface\\QuestFrame\\UI-QuestTitleHighlight", "ADD")
	-- With the title bar hidden the list is the handle to move the window by.
	row:RegisterForDrag("LeftButton")
	row:SetScript("OnDragStart", startMoving)
	row:SetScript("OnDragStop", stopMoving)
	row.icon = row:CreateTexture(nil, "ARTWORK")
	row.icon:SetSize(14, 14)
	row.icon:SetPoint("LEFT", row, "LEFT", 0, 0)
	row.name = row:CreateFontString(nil, "OVERLAY")
	row.name:SetFontObject(fontObject)
	row.name:SetPoint("LEFT", row.icon, "RIGHT", 3, 0)
	row.name:SetJustifyH("LEFT")
	row.info = row:CreateFontString(nil, "OVERLAY")
	row.info:SetFontObject(fontObject)
	row.info:SetPoint("RIGHT", row, "RIGHT", 0, 0)
	row.info:SetJustifyH("RIGHT")
	row.name:SetPoint("RIGHT", row.info, "LEFT", -4, 0)
	row.name:SetWordWrap(false)
	return row
end

-- Texts can change in combat; visibility and the target macro only outside it.
local function draw()
	local list, status = pending and pending.rows or {}, pending and pending.status
	local shown = visibleRows()
	if #list == 0 and not status then status = MobSpy.L.noMobs end
	local footer = Window.FooterText(status, #list, shown)
	footerText:SetText(footer or "")
	for i = 1, MAX_ROWS do
		local row, data = rows[i], i <= shown and list[i] or nil
		if data then
			row.icon:SetTexture(data.questIcon or (data.watched and WATCHED_ICON) or nil)
			row.name:SetText(("|cff%s%s%s|r"):format(data.stale and STALE_COLOR or COLORS[data.reaction] or "ffffff", data.name,
				RANK_TAGS[data.rank] or ""))
			row.info:SetText(("×%d  %s"):format(data.count, MobSpy.Logic.LevelText(data)))
		else
			row.icon:SetTexture(nil)
			row.name:SetText("")
			row.info:SetText("")
		end
		if not inCombat() then
			row:SetAttribute("macrotext", data and ("/targetexact " .. data.name) or nil)
			row:SetShown(data ~= nil)
		end
	end
end

-- Style, opacity, scale, title bar and row positions from the settings. Moving secure rows
-- is refused in combat, so then it waits for the end of the fight.
function Window.ApplyLayout()
	if not frame then return end
	if inCombat() then
		Window.pendingLayout = true
		MobSpy.Print(MobSpy.L.combatLater)
		return
	end
	local w = settings()
	local backdrop = Window.BackdropFor(w.style)
	frame:SetBackdrop(backdrop)
	if backdrop then
		local tint = (STYLES[w.style] or STYLES.tooltip).tint
		frame:SetBackdropColor(tint, tint, tint, w.alpha)
		frame:SetBackdropBorderColor(0.6, 0.6, 0.6, 1)
	end
	frame:SetScale(w.scale)
	for _, element in ipairs({ title, closeButton, gearButton }) do element:SetShown(w.header) end
	local top = topOffset()
	for i, row in ipairs(rows) do
		row:ClearAllPoints()
		row:SetPoint("TOPLEFT", frame, "TOPLEFT", EDGE, -top - (i - 1) * ROW_HEIGHT)
		row:SetPoint("TOPRIGHT", frame, "TOPRIGHT", -EDGE, -top - (i - 1) * ROW_HEIGHT)
	end
	dirty = true
end

function Window.Create()
	if frame then return end
	local rowFont = font("MobSpyFont", 12)
	local titleFont = font("MobSpyTitleFont", 14)
	titleFont:SetTextColor(1, 0.82, 0)

	frame = CreateFrame("Frame", "MobSpyWindow", UIParent, "BackdropTemplate")
	frame:SetFrameStrata("MEDIUM")
	frame:SetClampedToScreen(true)
	frame:SetMovable(true)
	frame:SetResizable(true)
	if frame.SetResizeBounds then
		frame:SetResizeBounds(140, EDGE + ROW_HEIGHT + FOOTER + EDGE, 400, HEADER + MAX_ROWS * ROW_HEIGHT + FOOTER + EDGE)
	end
	-- The retail client keeps its own copy of moved frames and puts it back at login; MobSpy saves its own.
	if frame.SetDontSavePosition then pcall(frame.SetDontSavePosition, frame, true) end
	if frame.SetUserPlaced then pcall(frame.SetUserPlaced, frame, false) end
	frame:EnableMouse(true)
	frame:RegisterForDrag("LeftButton")
	frame:SetScript("OnDragStart", startMoving)
	frame:SetScript("OnDragStop", stopMoving)

	title = frame:CreateFontString(nil, "OVERLAY")
	title:SetFontObject(titleFont)
	title:SetPoint("TOPLEFT", frame, "TOPLEFT", 8, -6)
	title:SetText("MobSpy")

	closeButton = CreateFrame("Button", "MobSpyCloseButton", frame, "UIPanelCloseButton")
	closeButton:SetSize(20, 20)
	closeButton:SetPoint("TOPRIGHT", frame, "TOPRIGHT", 0, 0)
	closeButton:SetScript("OnClick", function() Window.Toggle() end)

	gearButton = CreateFrame("Button", "MobSpyFilterButton", frame)
	gearButton:SetSize(14, 14)
	gearButton:SetPoint("RIGHT", closeButton, "LEFT", -2, 0)
	gearButton:SetNormalTexture("Interface\\Buttons\\UI-OptionsButton")
	gearButton:SetHighlightTexture("Interface\\Buttons\\UI-Common-MouseHilight", "ADD")
	gearButton:SetScript("OnClick", function()
		if MobSpy.Options and MobSpy.Options.Open then MobSpy.Options.Open() end
	end)

	grip = CreateFrame("Button", "MobSpyResizeGrip", frame)
	grip:SetSize(14, 14)
	grip:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", -2, 2)
	grip:SetNormalTexture("Interface\\ChatFrame\\UI-ChatIM-SizeGrabber-Up")
	grip:SetHighlightTexture("Interface\\ChatFrame\\UI-ChatIM-SizeGrabber-Highlight")
	grip:SetScript("OnMouseDown", function()
		if not settings().locked and not inCombat() then frame:StartSizing("BOTTOMRIGHT") end
	end)
	grip:SetScript("OnMouseUp", function()
		stopMoving()
		dirty = true
	end)

	footerText = frame:CreateFontString(nil, "OVERLAY")
	footerText:SetFontObject(rowFont)
	footerText:SetTextColor(0.7, 0.7, 0.7)
	footerText:SetPoint("BOTTOMLEFT", frame, "BOTTOMLEFT", EDGE + 2, EDGE - 2)
	footerText:SetPoint("RIGHT", grip, "LEFT", -2, 0)
	footerText:SetJustifyH("LEFT")
	footerText:SetWordWrap(false)

	rows = {}
	for i = 1, MAX_ROWS do rows[i] = createRow(i, rowFont) end

	restorePosition()
	Window.ApplyLayout()
	frame:SetShown(settings().shown ~= false)

	-- Entering combat (fired just before the lockdown): the rows will re-sort while the target
	-- macros cannot follow, so the macros are cleared (a click does nothing rather than target
	-- another mob than the label) and every row that fits is shown, so mobs arriving mid-fight
	-- still get a visible label. Changes held back by combat are applied when it ends.
	local regen = CreateFrame("Frame")
	regen:RegisterEvent("PLAYER_REGEN_DISABLED")
	regen:RegisterEvent("PLAYER_REGEN_ENABLED")
	regen:SetScript("OnEvent", MobSpy.Guard("WindowRegen", function(_, event)
		if event == "PLAYER_REGEN_DISABLED" then
			local shown = visibleRows()
			for i, row in ipairs(rows) do
				row:SetAttribute("macrotext", nil)
				row:SetShown(i <= shown)
			end
			return
		end
		if Window.pendingLayout then
			Window.pendingLayout = nil
			Window.ApplyLayout()
		end
		if Window.pendingToggle then
			Window.pendingToggle = nil
			Window.Toggle()
		end
		dirty = true
	end))

	C_Timer.NewTicker(DRAW_INTERVAL, MobSpy.Guard("WindowDraw", function()
		if dirty and frame:IsShown() then
			dirty = false
			draw()
		end
	end))
end

-- Stores the rows to show; the ticker draws them (at most 4 times a second).
function Window.Update(list, status)
	pending = { rows = list, status = status }
	dirty = true
end

function Window.Toggle()
	if not frame then return end
	if inCombat() then
		Window.pendingToggle = true
		MobSpy.Print(MobSpy.L.combatLater)
		return
	end
	frame:SetShown(not frame:IsShown())
	settings().shown = frame:IsShown()
	dirty = true
end
