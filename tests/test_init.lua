local function setup()
	MobSpyDB, MobSpyCharDB = MobSpy.Saved.Load(nil, nil)
	MobSpy.Scanner = { units = {}, enabled = true, seenNames = {} }
	local out = { plays = 0 }
	MobSpy.Window = { Update = function(rows, status) out.rows, out.status = rows, status end }
	MobSpy.Alerts.Play = function(rows) if #rows > 0 then out.plays = out.plays + 1 end end
	mock.cvars.nameplateShowEnemies = "1"
	return out
end

local function unit(guid, name, icon)
	return { guid = guid, name = name, key = MobSpy.Logic.Normalize(name), level = 10, reaction = "hostile",
		rank = "normal", questIcon = icon }
end

function test_refresh_rows()
	local out = setup()
	MobSpy.Scanner.units = { a = unit("a", "Thug") }
	MobSpy.Refresh()
	assertEq(#out.rows, 1); assertEq(out.status, nil)
end

function test_refresh_status_instance()
	local out = setup()
	MobSpy.Scanner.enabled = false
	MobSpy.Refresh()
	assertEq(out.status, MobSpy.L.instanceOff)
end

function test_refresh_status_nameplates_off()
	local out = setup()
	mock.cvars.nameplateShowEnemies = "0"
	MobSpy.Scanner.units = { a = unit("a", "Thug") }
	MobSpy.Refresh()
	assertEq(out.status, MobSpy.L.nameplatesOff); assertEq(#out.rows, 1)
end

function test_refresh_alerts_once()
	local out = setup()
	mock.time = 100
	MobSpy.Scanner.units = { a = unit("a", "Q", "icon") }
	MobSpy.Refresh(); MobSpy.Refresh()
	assertEq(out.plays, 1)
end

function test_quest_only_ignored_without_questie()
	local out = setup()
	MobSpy.Quest = { Available = function() return false end }
	MobSpyCharDB.filter.questOnly = true
	MobSpy.Scanner.units = { a = unit("a", "Thug") }
	MobSpy.Refresh()
	assertEq(#out.rows, 1)
	MobSpy.Quest.Available = function() return true end
	MobSpy.Refresh()
	assertEq(#out.rows, 0)
	assertEq(MobSpyCharDB.filter.questOnly, true) -- the saved setting itself is kept
end

function test_mixed_row_hidden_when_only_neutral()
	local out = setup()
	MobSpy.Quest = { Available = function() return false end }
	MobSpyCharDB.filter.reactions.hostile = false
	local n = unit("b", "Thug"); n.reaction = "neutral"
	MobSpy.Scanner.units = { a = unit("a", "Thug"), b = n }
	MobSpy.Refresh()
	assertEq(#out.rows, 0)
end

function test_nameplates_command_turns_on_minor_mobs()
	setup()
	local set, refreshed = {}, false
	C_CVar = { SetCVar = function(name, value) set[name] = value end }
	InCombatLockdown = function() return false end
	MobSpy.Scanner.Refresh = function() refreshed = true end
	MobSpy.Print = function() end
	SlashCmdList.MOBSPY("nameplates")
	assertEq(set.nameplateShowEnemies, "1"); assertEq(set.nameplateShowAll, "1")
	assertEq(set.nameplateShowEnemyMinus, "1"); assertEq(refreshed, true)
end

function test_nameplates_command_leaves_range() -- the client draws them to 60 yards whatever is set
	setup()
	local set = {}
	C_CVar = { SetCVar = function(name, value) set[name] = value end }
	InCombatLockdown = function() return false end
	MobSpy.Scanner.Refresh = function() end
	MobSpy.Print = function() end
	MobSpy.TurnOnNameplates()
	assertEq(set.nameplateMaxDistance, nil)
end

local function keepSetup(hide, combat)
	setup()
	MobSpyDB.hidePlates = hide
	mock.cvars.nameplateShowEnemies = "0"; mock.cvars.nameplateShowAll = "0"
	local set = {}
	C_CVar = { SetCVar = function(name, value) set[name] = value end }
	InCombatLockdown = function() return combat end
	return set
end

function test_keep_nameplates_on_when_hidden()
	local set = keepSetup(true, false)
	MobSpy.KeepNameplatesOn()
	assertEq(set.nameplateShowEnemies, "1"); assertEq(set.nameplateShowAll, "1")
end

function test_keep_nameplates_on_waits_for_combat_end()
	local set = keepSetup(true, true)
	MobSpy.KeepNameplatesOn()
	assertEq(next(set), nil)
end

function test_keep_nameplates_on_only_with_hiding()
	local set = keepSetup(false, false)
	MobSpy.KeepNameplatesOn()
	assertEq(next(set), nil)
end
