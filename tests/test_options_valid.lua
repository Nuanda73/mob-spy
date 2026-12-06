-- Runs the real AceConfigRegistry validator over the panel table (it rejects unknown keys).
local function setup()
	MobSpyDB, MobSpyCharDB = MobSpy.Saved.Load(nil, nil)
	MobSpy.Scanner = { seenNames = { ["defias thug"] = "Defias Thug" } }
	MobSpy.Quest = { Available = function() return true end }
end

function test_options_table_valid()
	setup()
	MobSpy.Saved.SetWatched(MobSpyDB, "Rare One", true)
	LibStub("AceConfigRegistry-3.0"):ValidateOptionsTable(MobSpy.Options.BuildTable(), "MobSpy")
end
