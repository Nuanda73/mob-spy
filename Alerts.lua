local MobSpy = MobSpy
local Alerts = {}
MobSpy.Alerts = Alerts

local THROTTLE = 10 -- seconds between two alerts for the same name
local SOUND_DIR = "Interface\\AddOns\\mob-spy\\Sounds\\"

-- Rows that just appeared (not in prevKeys) and are quest or watched mobs, at most one alert
-- per name every THROTTLE seconds. Records the alert time in `last`.
function Alerts.Check(prevKeys, rows, now, last)
	local alert = {}
	for _, row in ipairs(rows) do
		if (row.questIcon or row.watched) and not prevKeys[row.key]
			and (last[row.key] == nil or now - last[row.key] >= THROTTLE) then
			last[row.key] = now
			alert[#alert + 1] = row
		end
	end
	return alert
end

-- A watched mob gets the louder sound.
function Alerts.Play(rows)
	if #rows == 0 or not (MobSpyDB and MobSpyDB.sound) then return end
	local watched = false
	for _, row in ipairs(rows) do
		if row.watched then watched = true end
	end
	PlaySoundFile(SOUND_DIR .. (watched and "detected-nearby.ogg" or "list-add.ogg"), "Master")
end
