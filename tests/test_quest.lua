local function fakeQuestie(ready, icon)
	local api = { isReady = ready, calls = 0 }
	api.GetQuestObjectiveIconForUnit = function(guid)
		api.calls = api.calls + 1
		if icon == "throw" then error("boom") end
		return icon
	end
	Questie = { API = api }
	MobSpy.Quest.Invalidate()
	return api
end

function test_quest_absent()
	Questie = nil
	MobSpy.Quest.Invalidate()
	assertEq(MobSpy.Quest.Available(), false); assertEq(MobSpy.Quest.Icon("Creature-0-1-2-3-4-5"), nil)
end

function test_quest_not_ready()
	local api = fakeQuestie(false, "icon")
	assertEq(MobSpy.Quest.Available(), false); assertEq(MobSpy.Quest.Icon("g"), nil); assertEq(api.calls, 0)
	Questie = nil
end

function test_quest_icon_cached()
	local api = fakeQuestie(true, "icon")
	assertEq(MobSpy.Quest.Icon("g"), "icon"); assertEq(MobSpy.Quest.Icon("g"), "icon"); assertEq(api.calls, 1)
	MobSpy.Quest.Invalidate()
	MobSpy.Quest.Icon("g"); assertEq(api.calls, 2)
	Questie = nil
end

function test_quest_nil_cached()
	local api = fakeQuestie(true, nil)
	MobSpy.Quest.Icon("g"); MobSpy.Quest.Icon("g"); assertEq(api.calls, 1)
	Questie = nil
end

function test_quest_errors()
	fakeQuestie(true, "throw")
	assertEq(MobSpy.Quest.Icon("g"), nil)
	Questie = nil
end

function test_quest_hook()
	local api = fakeQuestie(true, "icon")
	local onReady, onUpdate
	api.RegisterOnReady = function(cb) onReady = cb end
	api.RegisterForQuestUpdates = function(cb) onUpdate = cb end
	local changes = 0
	MobSpy.Quest.Hook(function() changes = changes + 1 end)
	MobSpy.Quest.Icon("g")
	onUpdate(1, 1, 0)
	MobSpy.Quest.Icon("g")
	assertEq(api.calls, 2); assertEq(changes, 1)
	onReady(); assertEq(changes, 2)
	Questie = nil
end

function test_quest_hook_absent()
	Questie = nil
	MobSpy.Quest.Hook(function() end) -- no error
end
