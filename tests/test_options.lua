-- LibStub stub: AceConfig/AceGUI calls become no-ops.
local noop = setmetatable({}, { __index = function() return function() end end })
LibStub = function() return noop end

local function setup()
	MobSpyDB, MobSpyCharDB = MobSpy.Saved.Load(nil, nil)
	MobSpy.Scanner = { seenNames = {} }
	MobSpy.Quest = { Available = function() return false end }
	MobSpy.Refresh = function() end
end

local function namesGroup(opts) return opts.args.names.args end

local function findByLabel(args, label)
	for _, opt in pairs(args) do
		if opt.name == label then return opt end
	end
end

function test_options_lists_saved_names()
	setup()
	MobSpy.Saved.SetWatched(MobSpyDB, "Rare One", true)
	MobSpy.Scanner.seenNames["defias thug"] = "Defias Thug"
	local args = namesGroup(MobSpy.Options.BuildTable())
	assertEq(findByLabel(args, "Rare One") ~= nil, true)
	assertEq(findByLabel(args, "Defias Thug") ~= nil, true)
end

function test_options_quest_disabled_without_questie()
	setup()
	local q = MobSpy.Options.BuildTable().args.filters.args.questOnly
	assertEq(q.disabled(), true)
	MobSpy.Quest.Available = function() return true end
	assertEq(q.disabled(), false)
end

function test_options_name_toggles_lists()
	setup()
	MobSpy.Scanner.seenNames["defias thug"] = "Defias Thug"
	local entry = findByLabel(namesGroup(MobSpy.Options.BuildTable()), "Defias Thug")
	entry.args.watch.set(nil, true)
	assertEq(MobSpyDB.watched["defias thug"], "Defias Thug")
	entry.args.hide.set(nil, true)
	assertEq(MobSpyDB.watched["defias thug"], nil); assertEq(entry.args.hide.get(), true)
end

function test_options_add_name()
	setup()
	local args = namesGroup(MobSpy.Options.BuildTable())
	args.addName.set(nil, "  Mor'Ladim ")
	args.addWatch.func()
	assertEq(MobSpyDB.watched["mor'ladim"], "Mor'Ladim")
end

function test_options_filter_multiselect()
	setup()
	local r = MobSpy.Options.BuildTable().args.filters.args.reactions
	r.set(nil, "neutral", false)
	assertEq(MobSpyCharDB.filter.reactions.neutral, false); assertEq(r.get(nil, "hostile"), true)
end

function test_options_panel_always_english()
	setup()
	MobSpy.SetLanguage("hu")
	local t = MobSpy.Options.BuildTable()
	assertEq(t.args.filters.name, "Filters"); assertEq(t.args.names.args.addWatch.name, "Watch")
end

function test_options_window_settings()
	setup()
	local applied = 0
	MobSpy.Window = { ApplyLayout = function() applied = applied + 1 end }
	local w = MobSpy.Options.BuildTable().args.window.args
	w.style.set(nil, "none"); w.alpha.set(nil, 0.3); w.scale.set(nil, 1.5); w.header.set(nil, false)
	assertEq(MobSpyDB.window.style, "none"); assertEq(MobSpyDB.window.alpha, 0.3)
	assertEq(MobSpyDB.window.scale, 1.5); assertEq(MobSpyDB.window.header, false); assertEq(applied, 4)
	assertEq(w.header.get(), false)
end

function test_options_nameplates_button()
	setup()
	local calls = 0
	MobSpy.TurnOnNameplates = function() calls = calls + 1 end
	local button = MobSpy.Options.BuildTable().args.general.args.nameplates
	assertEq(button.type, "execute"); assertEq(button.name, "Turn on enemy nameplates")
	button.func()
	assertEq(calls, 1)
end

function test_options_hide_plates_toggle()
	setup()
	local applied, turnedOn = 0, 0
	MobSpy.Scanner.ApplyPlates = function() applied = applied + 1 end
	MobSpy.TurnOnNameplates = function() turnedOn = turnedOn + 1 end
	local t = MobSpy.Options.BuildTable().args.general.args.hidePlates
	assertEq(t.get(), false)
	t.set(nil, true)
	assertEq(MobSpyDB.hidePlates, true); assertEq(turnedOn, 1); assertEq(applied, 1)
	t.set(nil, false)
	assertEq(MobSpyDB.hidePlates, false); assertEq(turnedOn, 1); assertEq(applied, 2)
end
