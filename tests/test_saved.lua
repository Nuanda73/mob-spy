function test_load_empty()
	local a, c = MobSpy.Saved.Load(nil, nil)
	assertEq(a.schema, 1); assertEq(a.lang, "hu"); assertEq(a.sound, true); assertEq(a.hidePlates, false)
	assertEq(c.schema, 1); assertEq(c.filter.reactions.neutral, true); assertEq(c.filter.questOnly, false)
end

function test_load_old_spy_data() -- leftover Spy-shaped MobSpyDB from the renamed copy
	local a = MobSpy.Saved.Load({ profileKeys = {}, kosData = {} }, nil)
	assertEq(a.schema, 1); assertEq(a.kosData, nil)
end

function test_load_keeps_lists()
	local a = MobSpy.Saved.Load({ schema = 1, hidden = { x = "X" } }, nil)
	assertEq(a.hidden.x, "X"); assertEq(a.sound, true)
end

function test_load_char_keeps_filter()
	local _, c = MobSpy.Saved.Load(nil, { schema = 1, filter = { questOnly = true } })
	assertEq(c.filter.questOnly, true); assertEq(c.filter.reactions.hostile, true)
end

function test_defaults_not_shared()
	local a1 = MobSpy.Saved.Load(nil, nil)
	a1.hidden.y = "Y"
	local a2 = MobSpy.Saved.Load(nil, nil)
	assertEq(a2.hidden.y, nil)
end

function test_hidden_watched_exclusive()
	local l = { hidden = {}, watched = {} }
	MobSpy.Saved.SetWatched(l, "Defias Thug", true)
	assertEq(l.watched["defias thug"], "Defias Thug")
	MobSpy.Saved.SetHidden(l, "defias thug", true)
	assertEq(l.watched["defias thug"], nil); assertEq(l.hidden["defias thug"], "defias thug")
	MobSpy.Saved.SetHidden(l, "Defias Thug", false)
	assertEq(l.hidden["defias thug"], nil)
end

function test_window_appearance_defaults()
	local a = MobSpy.Saved.Load(nil, nil)
	assertEq(a.window.style, "tooltip"); assertEq(a.window.alpha, 0.75)
	assertEq(a.window.scale, 1); assertEq(a.window.header, true)
end

function test_window_appearance_filled_for_old_data() -- 0.1.0 saved only locked/position
	local a = MobSpy.Saved.Load({ schema = 1, window = { locked = true, x = 5 } }, nil)
	assertEq(a.window.locked, true); assertEq(a.window.x, 5); assertEq(a.window.style, "tooltip")
end
