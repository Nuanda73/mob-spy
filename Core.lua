-- MobSpy: lists nearby NPC mobs, grouped by name, with Questie quest marks.
-- Core helpers. Loaded first; every other file starts with `local MobSpy = MobSpy`.
MobSpy = {}

-- The Forever client can hand addons secret values: displayable, but not comparable,
-- concatenable or usable as a table key. Everything read from the API goes through Readable.
function MobSpy.IsSecret(value)
	return issecretvalue ~= nil and issecretvalue(value) == true
end

function MobSpy.Readable(value)
	if value == nil or MobSpy.IsSecret(value) then
		return nil
	end
	return value
end

function MobSpy.Print(msg)
	if DEFAULT_CHAT_FRAME then
		DEFAULT_CHAT_FRAME:AddMessage("|cffff9933MobSpy:|r " .. tostring(msg))
	else
		print("MobSpy: " .. tostring(msg))
	end
end

-- Wraps an event or timer handler: an error is kept for /mobspy debug and announced once,
-- instead of breaking the handler for the rest of the session.
function MobSpy.Guard(label, fn)
	return function(...)
		local ok, err = pcall(fn, ...)
		if not ok then
			MobSpy.LastError = label .. ": " .. tostring(err)
			if not MobSpy.ErrorShown then
				MobSpy.ErrorShown = true
				MobSpy.Print("hiba / error: " .. MobSpy.LastError)
			end
		end
	end
end
