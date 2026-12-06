local MobSpy = MobSpy
local Quest = {}
MobSpy.Quest = Quest

-- Per-GUID answers from Questie; false marks "asked, no icon". Cleared on quest changes.
local cache = {}

local function api()
	return type(Questie) == "table" and type(Questie.API) == "table" and Questie.API or nil
end

function Quest.Available()
	local a = api()
	return a ~= nil and a.isReady == true
end

function Quest.Invalidate()
	cache = {}
end

-- The Questie objective icon for a mob GUID, or nil (no Questie, not ready, no quest, or an error).
function Quest.Icon(guid)
	if not Quest.Available() then return nil end
	local cached = cache[guid]
	if cached == nil then
		local ok, icon = pcall(api().GetQuestObjectiveIconForUnit, guid)
		cached = (ok and type(icon) == "string") and icon or false
		cache[guid] = cached
	end
	return cached or nil
end

-- Calls onChange when Questie becomes ready and whenever a quest changes.
function Quest.Hook(onChange)
	local a = api()
	if not a then return end
	local function changed()
		Quest.Invalidate()
		onChange()
	end
	if type(a.RegisterOnReady) == "function" then pcall(a.RegisterOnReady, changed) end
	if type(a.RegisterForQuestUpdates) == "function" then pcall(a.RegisterForQuestUpdates, changed) end
end
