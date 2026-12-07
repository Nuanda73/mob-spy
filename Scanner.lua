local MobSpy = MobSpy
local Readable = MobSpy.Readable
local Scanner = { units = {}, seenNames = {}, plates = {}, enabled = true }
MobSpy.Scanner = Scanner

local SCAN_INTERVAL = 1
local MEMORY = 60 -- seconds a mob stays listed after its nameplate goes (out of range, likely near)
local RANKS = { normal = "normal", elite = "elite", rare = "rare", rareelite = "rareelite",
	worldboss = "elite", trivial = "normal", minus = "normal" }

-- One mob behind a unit token, or nil when it is not an NPC mob we may list (player, pet,
-- friendly, dead, or anything the client keeps secret).
function Scanner.ReadUnit(token)
	if not Readable(UnitExists(token)) or Readable(UnitIsPlayer(token)) ~= false
		or Readable(UnitIsDead(token)) ~= false
		or Readable(UnitPlayerControlled(token)) ~= false then -- totems and guardians have Creature GUIDs
		return nil
	end
	local guid = Readable(UnitGUID(token))
	if type(guid) ~= "string" then return nil end
	local kind, npcId = guid:match("^(%a+)%-%d+%-%d+%-%d+%-%d+%-(%d+)%-")
	if kind ~= "Creature" and kind ~= "Vehicle" then return nil end
	local name = Readable((UnitName(token)))
	if type(name) ~= "string" or name == "" then return nil end
	local reaction = tonumber(Readable(UnitReaction(token, "player")))
	if not reaction or reaction >= 5 then return nil end
	local quest = MobSpy.Quest and MobSpy.Quest.Icon and MobSpy.Quest.Icon(guid)
	return {
		guid = guid,
		npcId = tonumber(npcId),
		name = name,
		key = MobSpy.Logic.Normalize(name),
		level = tonumber(Readable(UnitLevel(token))),
		reaction = reaction <= 3 and "hostile" or "neutral",
		rank = RANKS[Readable(UnitClassification(token)) or "normal"] or "normal",
		questIcon = quest,
	}
end

-- Every mob some token points at now, plus the ones seen in the last MEMORY seconds
-- (marked stale); a mob seen dead is dropped at once.
function Scanner.Scan(tokens)
	local now, units, dead = GetTime(), {}, {}
	for _, token in ipairs(tokens) do
		local unit = Scanner.ReadUnit(token)
		if unit and not units[unit.guid] then
			unit.seen = now
			units[unit.guid] = unit
			Scanner.seenNames[unit.key] = Scanner.seenNames[unit.key] or unit.name
		elseif not unit and Readable(UnitIsDead(token)) then
			local guid = Readable(UnitGUID(token))
			if guid then dead[guid] = true end
		end
	end
	for guid, old in pairs(Scanner.units) do
		if not units[guid] and not dead[guid] and old.seen and now - old.seen < MEMORY then
			old.stale = true
			units[guid] = old
		end
	end
	Scanner.units = units
	return units
end

-- What the list shows of a scan, to tell whether anything visible changed.
local function signature(units)
	local parts = {}
	for guid, u in pairs(units) do
		parts[#parts + 1] = table.concat({ guid, tostring(u.level), u.reaction, u.rank, tostring(u.questIcon), tostring(u.stale) }, "|")
	end
	table.sort(parts)
	return table.concat(parts, ";")
end

-- Hidden nameplates: they stay on, so MobSpy reads them, but their UnitFrame is drawn at
-- alpha 0 (as BetterBlizzPlates does on Forever; alpha is allowed in combat). The target's
-- stays visible, and nothing is hidden where MobSpy is off.
local hooked, hidden = {}, {}
local function wantHidden(frame)
	return MobSpyDB.hidePlates and Scanner.enabled
		and Readable(UnitIsUnit(Readable(frame.unit) or "none", "target")) ~= true
end

local function applyPlate(token)
	local plate = C_NamePlate.GetNamePlateForUnit(token)
	local frame = plate and plate.UnitFrame
	if not frame or frame:IsForbidden() then return end
	if wantHidden(frame) then
		if not hooked[frame] then
			hooked[frame] = true
			hooksecurefunc(frame, "SetAlpha", function(self, alpha)
				if alpha ~= 0 and not self:IsForbidden() and wantHidden(self) then self:SetAlpha(0) end
			end)
		end
		hidden[frame] = true
		frame:SetAlpha(0)
	elseif hidden[frame] then -- only plates MobSpy hid are given back; others are left alone
		hidden[frame] = nil
		frame:SetAlpha(1)
	end
end

function Scanner.ApplyPlates()
	for token in pairs(Scanner.plates) do applyPlate(token) end
end

local lastSignature
local function update(force)
	local inInstance = Readable(IsInInstance())
	local wasEnabled = Scanner.enabled
	Scanner.enabled = not inInstance
	if Scanner.enabled ~= wasEnabled then Scanner.ApplyPlates() end
	if Scanner.enabled then
		local tokens = { "target", "mouseover" }
		for token in pairs(Scanner.plates) do tokens[#tokens + 1] = token end
		Scanner.Scan(tokens)
	else
		Scanner.units = {}
	end
	-- The nameplate setting is part of what the window shows (its warning), and the V key
	-- changes it without any mob changing.
	local sig = (Scanner.enabled and "on:" or "off:") .. tostring(GetCVar("nameplateShowEnemies")) .. ":"
		.. signature(Scanner.units)
	if force or sig ~= lastSignature then
		lastSignature = sig
		if Scanner.OnChange then Scanner.OnChange(Scanner.units) end
	end
end

-- Rescan now and always report (e.g. after Questie reports a quest change).
function Scanner.Refresh()
	update(true)
end

-- Rescan; report only if something the list shows changed.
function Scanner.Tick()
	update(false)
end

local EVENTS = { "NAME_PLATE_UNIT_ADDED", "NAME_PLATE_UNIT_REMOVED", "PLAYER_TARGET_CHANGED",
	"UPDATE_MOUSEOVER_UNIT", "PLAYER_ENTERING_WORLD", "ZONE_CHANGED_NEW_AREA" }

function Scanner.Start()
	if not Scanner.frame then
		Scanner.frame = CreateFrame("Frame")
		Scanner.frame:SetScript("OnEvent", MobSpy.Guard("Scanner", function(_, event, token)
			if event == "NAME_PLATE_UNIT_ADDED" and type(token) == "string" then
				Scanner.plates[token] = true
				applyPlate(token)
			elseif event == "NAME_PLATE_UNIT_REMOVED" and type(token) == "string" then
				Scanner.plates[token] = nil
			elseif event == "PLAYER_TARGET_CHANGED" then
				Scanner.ApplyPlates()
			end
			update(false)
		end))
	end
	for _, event in ipairs(EVENTS) do Scanner.frame:RegisterEvent(event) end
	if not Scanner.ticker then
		Scanner.ticker = C_Timer.NewTicker(SCAN_INTERVAL, MobSpy.Guard("ScanTicker", Scanner.Tick))
	end
	update(true)
end

function Scanner.Stop()
	if Scanner.frame then Scanner.frame:UnregisterAllEvents() end
	if Scanner.ticker then
		Scanner.ticker:Cancel()
		Scanner.ticker = nil
	end
end
