local MobSpy = MobSpy

local shownKeys, lastAlert = {}, {}

local function nameplatesOn()
	return GetCVar("nameplateShowEnemies") == "1"
end

-- Scan result -> filtered rows -> sound for new quest/watched mobs -> window.
function MobSpy.Refresh()
	local filter = MobSpyCharDB.filter
	if filter.questOnly and not MobSpy.Quest.Available() then
		-- Without Questie (or before it is ready) "quest only" would empty the list, and its
		-- checkbox is greyed out, so it is ignored; the saved setting is kept.
		local copy = {}
		for k, v in pairs(filter) do copy[k] = v end
		copy.questOnly = false
		filter = copy
	end
	local rows = MobSpy.Logic.Build(MobSpy.Scanner.units, filter, MobSpyDB)
	MobSpy.Alerts.Play(MobSpy.Alerts.Check(shownKeys, rows, GetTime(), lastAlert))
	shownKeys = {}
	for _, row in ipairs(rows) do shownKeys[row.key] = true end
	local status
	if not MobSpy.Scanner.enabled then
		status = MobSpy.L.instanceOff
	elseif not nameplatesOn() then
		status = MobSpy.L.nameplatesOff
	end
	MobSpy.Window.Update(rows, status)
end

function MobSpy.TurnOnNameplates()
	if InCombatLockdown() then
		MobSpy.Print(MobSpy.L.nameplatesCombat)
		return
	end
	-- Minus: the weak "minor" mobs, whose nameplates the client can leave off.
	for _, cvar in ipairs({ "nameplateShowEnemies", "nameplateShowAll", "nameplateShowEnemyMinus" }) do
		pcall(C_CVar.SetCVar, cvar, "1")
	end
	MobSpy.Print(MobSpy.L.nameplatesDone)
	MobSpy.Scanner.Refresh()
end

-- With "Hide nameplates" on, switching them off (V key, another addon) only blinds MobSpy:
-- they are turned back on, quietly; in combat the client refuses, so after it.
function MobSpy.KeepNameplatesOn()
	if not MobSpyDB.hidePlates or InCombatLockdown() then return end
	for _, cvar in ipairs({ "nameplateShowEnemies", "nameplateShowAll" }) do
		if GetCVar(cvar) ~= "1" then pcall(C_CVar.SetCVar, cvar, "1") end
	end
end

local function debug()
	local L = MobSpy.L
	local function yesNo(v) return v and L.yes or L.no end
	local count = 0
	for _ in pairs(MobSpy.Scanner.units) do count = count + 1 end
	local plates = 0
	for _ in pairs(MobSpy.Scanner.plates) do plates = plates + 1 end
	MobSpy.Print(L.debugState:format(yesNo(MobSpy.Quest.Available()), yesNo(MobSpy.Scanner.enabled), count, plates))
	MobSpy.Print(L.debugCVars:format(tostring(GetCVar("nameplateShowEnemies")),
		tostring(GetCVar("nameplateShowAll")), tostring(GetCVar("nameplateShowEnemyMinus")),
		tostring(GetCVar("nameplateMaxDistance"))))
	MobSpy.Print(L.debugError:format(tostring(MobSpy.LastError or "-")))
end

SLASH_MOBSPY1 = "/mobspy"
SlashCmdList.MOBSPY = function(msg)
	local cmd = (msg or ""):lower():match("^%s*(%S*)")
	if cmd == "" then
		MobSpy.Window.Toggle()
	elseif cmd == "filter" then
		MobSpy.Options.Open()
	elseif cmd == "nameplates" then
		MobSpy.TurnOnNameplates()
	elseif cmd == "debug" then
		debug()
	else
		MobSpy.Print(MobSpy.L.help)
	end
end

if CreateFrame then
	local loader = CreateFrame("Frame")
	loader:RegisterEvent("ADDON_LOADED")
	loader:RegisterEvent("PLAYER_LOGIN")
	loader:SetScript("OnEvent", MobSpy.Guard("Init", function(self, event, name)
		if event == "ADDON_LOADED" and name == "mob-spy" then
			MobSpyDB, MobSpyCharDB = MobSpy.Saved.Load(MobSpyDB, MobSpyCharDB)
			MobSpy.SetLanguage(MobSpyDB.lang)
		elseif event == "PLAYER_LOGIN" then
			MobSpy.Window.Create()
			MobSpy.Scanner.OnChange = function() MobSpy.Refresh() end
			MobSpy.Quest.Hook(MobSpy.Guard("QuestUpdate", MobSpy.Scanner.Refresh))
			MobSpy.Scanner.Start()
			MobSpy.KeepNameplatesOn()
			self:UnregisterEvent("ADDON_LOADED")
			self:UnregisterEvent("PLAYER_LOGIN")
			self:RegisterEvent("PLAYER_REGEN_ENABLED")
			self:RegisterEvent("CVAR_UPDATE")
		elseif event == "PLAYER_REGEN_ENABLED" or event == "CVAR_UPDATE" then
			MobSpy.KeepNameplatesOn()
		end
	end))
end
