local function row(key, t)
	t = t or {}
	return { key = key, name = key, questIcon = t.icon, watched = t.watched or false }
end

function test_alert_new_quest_row()
	local got = MobSpy.Alerts.Check({}, { row("a", { icon = "i" }) }, 100, {})
	assertEq(#got, 1); assertEq(got[1].key, "a")
end

function test_alert_new_watched_row()
	assertEq(#MobSpy.Alerts.Check({}, { row("w", { watched = true }) }, 100, {}), 1)
end

function test_no_alert_plain_row()
	assertEq(#MobSpy.Alerts.Check({}, { row("p") }, 100, {}), 0)
end

function test_no_alert_already_present()
	assertEq(#MobSpy.Alerts.Check({ a = true }, { row("a", { icon = "i" }) }, 100, {}), 0)
end

function test_throttle_10s()
	local last = {}
	assertEq(#MobSpy.Alerts.Check({}, { row("a", { icon = "i" }) }, 100, last), 1)
	assertEq(#MobSpy.Alerts.Check({}, { row("a", { icon = "i" }) }, 105, last), 0)
	assertEq(#MobSpy.Alerts.Check({}, { row("a", { icon = "i" }) }, 111, last), 1)
end

function test_play_sound_choice()
	local played = {}
	PlaySoundFile = function(path, channel) played[#played + 1] = path .. "@" .. channel end
	MobSpyDB = { sound = true }
	MobSpy.Alerts.Play({ row("a", { icon = "i" }) })
	MobSpy.Alerts.Play({ row("a", { icon = "i" }), row("w", { watched = true }) })
	MobSpy.Alerts.Play({})
	MobSpyDB.sound = false
	MobSpy.Alerts.Play({ row("a", { icon = "i" }) })
	assertEq(#played, 2)
	assertEq(played[1], "Interface\\AddOns\\mob-spy\\Sounds\\list-add.ogg@Master")
	assertEq(played[2], "Interface\\AddOns\\mob-spy\\Sounds\\detected-nearby.ogg@Master")
	PlaySoundFile, MobSpyDB = nil, nil
end
