local function mob(t)
	local m = { guid = "Creature-0-1-2-3-476-00001", name = "Defias Thug", level = 10, reaction = 2,
		classification = "normal" }
	for k, v in pairs(t or {}) do m[k] = v end
	return m
end

function test_read_unit_creature()
	mock.units.nameplate1 = mob()
	local r = MobSpy.Scanner.ReadUnit("nameplate1")
	assertEq(r.guid, "Creature-0-1-2-3-476-00001"); assertEq(r.npcId, 476)
	assertEq(r.name, "Defias Thug"); assertEq(r.key, "defias thug")
	assertEq(r.level, 10); assertEq(r.reaction, "hostile"); assertEq(r.rank, "normal")
end

function test_read_unit_neutral()
	mock.units.nameplate1 = mob({ reaction = 4 })
	assertEq(MobSpy.Scanner.ReadUnit("nameplate1").reaction, "neutral")
end

function test_read_unit_player_skipped()
	mock.units.nameplate1 = mob({ player = true, guid = "Player-1-0000ABCD" })
	assertEq(MobSpy.Scanner.ReadUnit("nameplate1"), nil)
end

function test_read_unit_friendly_skipped()
	mock.units.nameplate1 = mob({ reaction = 5 })
	assertEq(MobSpy.Scanner.ReadUnit("nameplate1"), nil)
end

function test_read_unit_dead_skipped()
	mock.units.nameplate1 = mob({ dead = true })
	assertEq(MobSpy.Scanner.ReadUnit("nameplate1"), nil)
end

function test_read_unit_secret()
	local m = mob(); mock.units.nameplate1 = m; mock.secret[m.name] = true
	assertEq(MobSpy.Scanner.ReadUnit("nameplate1"), nil)
	m = mob({ name = "Other" }); mock.units.nameplate2 = m; mock.secret[m.guid] = true
	assertEq(MobSpy.Scanner.ReadUnit("nameplate2"), nil)
end

function test_read_unit_pet_guid_skipped()
	mock.units.nameplate1 = mob({ guid = "Pet-0-1-2-3-476-00001" })
	assertEq(MobSpy.Scanner.ReadUnit("nameplate1"), nil)
end

function test_read_unit_vehicle()
	mock.units.nameplate1 = mob({ guid = "Vehicle-0-1-2-3-99-00001" })
	assertEq(MobSpy.Scanner.ReadUnit("nameplate1").npcId, 99)
end

function test_classification_map()
	local function rank(c) mock.units.t = mob({ classification = c }); return MobSpy.Scanner.ReadUnit("t").rank end
	assertEq(rank("worldboss"), "elite"); assertEq(rank("trivial"), "normal"); assertEq(rank("minus"), "normal")
	assertEq(rank("rare"), "rare"); assertEq(rank("rareelite"), "rareelite"); assertEq(rank("elite"), "elite")
end

function test_read_unit_quest_icon()
	MobSpy.Quest = { Icon = function(guid) return guid == "Creature-0-1-2-3-476-00001" and "icon" or nil end }
	mock.units.nameplate1 = mob()
	assertEq(MobSpy.Scanner.ReadUnit("nameplate1").questIcon, "icon")
	MobSpy.Quest = nil
end

function test_scan_dedups_tokens()
	mock.units.nameplate1 = mob(); mock.units.target = mob()
	local units = MobSpy.Scanner.Scan({ "nameplate1", "target" })
	local n = 0
	for _ in pairs(units) do n = n + 1 end
	assertEq(n, 1)
end

function test_scan_keeps_gone_for_a_while() -- out of nameplate range, but likely still near
	MobSpy.Scanner.units = {}
	mock.time = 100; mock.units.nameplate1 = mob()
	MobSpy.Scanner.Scan({ "nameplate1", "target" })
	mock.units.nameplate1 = nil
	mock.time = 159
	local kept = MobSpy.Scanner.Scan({ "nameplate1", "target" })["Creature-0-1-2-3-476-00001"]
	assertEq(kept and kept.stale, true)
	mock.time = 160
	assertEq(next(MobSpy.Scanner.Scan({ "nameplate1", "target" })), nil)
end

function test_scan_seen_again_not_stale()
	MobSpy.Scanner.units = {}
	mock.units.nameplate1 = mob()
	MobSpy.Scanner.Scan({ "nameplate1" })
	MobSpy.Scanner.Scan({})
	local u = MobSpy.Scanner.Scan({ "nameplate1" })["Creature-0-1-2-3-476-00001"]
	assertEq(u.stale, nil)
end

function test_scan_forgets_dead_at_once()
	MobSpy.Scanner.units = {}
	mock.units.nameplate1 = mob()
	MobSpy.Scanner.Scan({ "nameplate1" })
	mock.units.nameplate1.dead = true
	assertEq(next(MobSpy.Scanner.Scan({ "nameplate1" })), nil)
end

function test_seen_names()
	mock.units.nameplate1 = mob()
	MobSpy.Scanner.Scan({ "nameplate1" })
	assertEq(MobSpy.Scanner.seenNames["defias thug"], "Defias Thug")
end

function test_instance_off()
	mock.units.target = mob(); mock.instance = true
	local got
	MobSpy.Scanner.OnChange = function(units) got = units end
	MobSpy.Scanner.Refresh()
	assertEq(MobSpy.Scanner.enabled, false); assertEq(next(got), nil)
	MobSpy.Scanner.OnChange = nil
end

function test_on_change_only_when_changed()
	mock.units.target = mob()
	local calls = 0
	MobSpy.Scanner.OnChange = function() calls = calls + 1 end
	MobSpy.Scanner.Refresh()        -- forced
	MobSpy.Scanner.Tick()           -- same mobs: no call
	mock.units.target.level = 11
	MobSpy.Scanner.Tick()           -- level changed: call
	assertEq(calls, 2)
	MobSpy.Scanner.OnChange = nil
end

function test_read_unit_player_controlled_skipped() -- enemy totems and guardians have Creature GUIDs
	mock.units.nameplate1 = mob({ controlled = true })
	assertEq(MobSpy.Scanner.ReadUnit("nameplate1"), nil)
end

function test_on_change_when_nameplates_toggle() -- V key or the options menu, with no mob change
	mock.units.target = mob(); mock.cvars.nameplateShowEnemies = "1"
	local calls = 0
	MobSpy.Scanner.OnChange = function() calls = calls + 1 end
	MobSpy.Scanner.Refresh()
	mock.cvars.nameplateShowEnemies = "0"
	MobSpy.Scanner.Tick()
	assertEq(calls, 2)
	MobSpy.Scanner.OnChange = nil
end

-- Hidden nameplates: a nameplate's UnitFrame drawn at alpha 0, the target's kept visible.
local function plateSetup(hide)
	MobSpyDB = { hidePlates = hide }
	MobSpy.Scanner.enabled = true
	MobSpy.Scanner.plates = {}
	local frames = {}
	C_NamePlate = { GetNamePlateForUnit = function(token) return frames[token] and { UnitFrame = frames[token] } end }
	hooksecurefunc = function(t, name, fn)
		local orig = t[name]
		t[name] = function(...) orig(...); fn(...) end
	end
	UnitIsUnit = function(a, b) return mock.target == a and b == "target" end
	local function frame(token)
		local f = { unit = token, alpha = 1, forbidden = false }
		function f:SetAlpha(a) self.alpha = a end
		function f:IsForbidden() return self.forbidden end
		frames[token] = f
		MobSpy.Scanner.plates[token] = true
		return f
	end
	return frame
end

function test_hidden_plates_keep_target_visible()
	local frame = plateSetup(true)
	local mobPlate, targetPlate = frame("nameplate1"), frame("nameplate2")
	mock.target = "nameplate2"
	MobSpy.Scanner.ApplyPlates()
	assertEq(mobPlate.alpha, 0); assertEq(targetPlate.alpha, 1)
end

function test_hidden_plate_stays_hidden_when_reset() -- the client or another addon sets alpha back
	local frame = plateSetup(true)
	local f = frame("nameplate1")
	MobSpy.Scanner.ApplyPlates()
	f:SetAlpha(1)
	assertEq(f.alpha, 0)
end

function test_plates_shown_again_when_off()
	local frame = plateSetup(true)
	local f = frame("nameplate1")
	MobSpy.Scanner.ApplyPlates()
	MobSpyDB.hidePlates = false
	MobSpy.Scanner.ApplyPlates()
	assertEq(f.alpha, 1)
	f:SetAlpha(0.5) -- the hook leaves a visible plate alone
	assertEq(f.alpha, 0.5)
end

function test_plates_untouched_when_never_hidden()
	local frame = plateSetup(false)
	local f = frame("nameplate1"); f.alpha = 0.7
	MobSpy.Scanner.ApplyPlates()
	assertEq(f.alpha, 0.7)
end

function test_plates_not_hidden_when_forbidden_or_in_instance()
	local frame = plateSetup(true)
	local f = frame("nameplate1"); f.forbidden = true
	MobSpy.Scanner.ApplyPlates()
	assertEq(f.alpha, 1)
	f.forbidden = false; MobSpy.Scanner.enabled = false
	MobSpy.Scanner.ApplyPlates()
	assertEq(f.alpha, 1)
end
