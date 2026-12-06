local MobSpy = MobSpy
local Readable = MobSpy.Readable
local Scanner = { units = {}, seenNames = {}, plates = {}, enabled = true }
MobSpy.Scanner = Scanner

local SCAN_INTERVAL = 1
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

-- Every mob some token points at now; mobs no token points at any more are gone.
function Scanner.Scan(tokens)
	local units = {}
	for _, token in ipairs(tokens) do
		local unit = Scanner.ReadUnit(token)
		if unit and not units[unit.guid] then
			units[unit.guid] = unit
			Scanner.seenNames[unit.key] = Scanner.seenNames[unit.key] or unit.name
		end
	end
	Scanner.units = units
	return units
end

-- What the list shows of a scan, to tell whether anything visible changed.
local function signature(units)
	local parts = {}
	for guid, u in pairs(units) do
		parts[#parts + 1] = table.concat({ guid, tostring(u.level), u.reaction, u.rank, tostring(u.questIcon) }, "|")
	end
	table.sort(parts)
	return table.concat(parts, ";")
end

local lastSignature
local function update(force)
	local inInstance = Readable(IsInInstance())
	Scanner.enabled = not inInstance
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
			elseif event == "NAME_PLATE_UNIT_REMOVED" and type(token) == "string" then
				Scanner.plates[token] = nil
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
