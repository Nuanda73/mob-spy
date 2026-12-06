local function u(guid, name, t)
	t = t or {}
	return { guid = guid, name = name, key = MobSpy.Logic.Normalize(name), level = t.level or 10,
		reaction = t.reaction or "hostile", rank = t.rank or "normal", questIcon = t.icon }
end
local function all()
	return { questOnly = false, reactions = { hostile = true, neutral = true },
		ranks = { normal = true, elite = true, rare = true, rareelite = true } }
end
local function noLists() return { hidden = {}, watched = {} } end

function test_group_counts()
	local rows = MobSpy.Logic.Group({ a = u("a", "Thug"), b = u("b", "Thug", { level = 11 }), c = u("c", "Gnoll") })
	assertEq(#rows, 2)
	local thug = rows[1].key == "thug" and rows[1] or rows[2]
	assertEq(thug.count, 2); assertEq(thug.minLevel, 10); assertEq(thug.maxLevel, 11)
end

function test_group_mixed()
	local r = MobSpy.Logic.Group({ a = u("a", "X", { reaction = "neutral" }), b = u("b", "X", { rank = "rare" }) })[1]
	assertEq(r.reaction, "hostile"); assertEq(r.rank, "rare"); assertEq(r.count, 2)
end

function test_group_rank_order()
	local r = MobSpy.Logic.Group({ a = u("a", "X", { rank = "elite" }), b = u("b", "X", { rank = "rareelite" }),
		c = u("c", "X", { rank = "rare" }) })[1]
	assertEq(r.rank, "rareelite")
end

function test_group_quest_icon()
	local r = MobSpy.Logic.Group({ a = u("a", "X"), b = u("b", "X", { icon = "i" }) })[1]
	assertEq(r.questIcon, "i")
end

function test_level_text()
	local function lt(units) return MobSpy.Logic.LevelText(MobSpy.Logic.Group(units)[1]) end
	assertEq(lt({ a = u("a", "X", { level = 9 }), b = u("b", "X", { level = -1 }) }), "9-??")
	assertEq(lt({ a = u("a", "X", { level = -1 }) }), "??")
	assertEq(lt({ a = u("a", "X", { level = 10 }) }), "10")
	assertEq(lt({ a = u("a", "X", { level = 9 }), b = u("b", "X", { level = 11 }) }), "9-11")
end

function test_hidden_beats_quest()
	local rows = MobSpy.Logic.Build({ a = u("a", "X", { icon = "i" }) }, all(), { hidden = { x = "X" }, watched = {} })
	assertEq(#rows, 0)
end

function test_watched_beats_quest_only()
	local f = { questOnly = true, reactions = { hostile = false, neutral = false }, ranks = { normal = false } }
	local rows = MobSpy.Logic.Build({ a = u("a", "Rare One") }, f, { hidden = {}, watched = { ["rare one"] = "Rare One" } })
	assertEq(#rows, 1); assertEq(rows[1].watched, true)
end

function test_quest_only_filter()
	local f = all(); f.questOnly = true
	local rows = MobSpy.Logic.Build({ a = u("a", "Q", { icon = "i" }), b = u("b", "P") }, f, noLists())
	assertEq(#rows, 1); assertEq(rows[1].name, "Q")
end

function test_filters()
	local f = all(); f.reactions.neutral = false
	assertEq(#MobSpy.Logic.Build({ a = u("a", "N", { reaction = "neutral" }) }, f, noLists()), 0)
	f = all(); f.ranks.elite = false
	assertEq(#MobSpy.Logic.Build({ a = u("a", "E", { rank = "elite" }) }, f, noLists()), 0)
	assertEq(#MobSpy.Logic.Build({ a = u("a", "E", { rank = "normal" }) }, f, noLists()), 1)
end

function test_sort_order()
	local rows = MobSpy.Logic.Build({ a = u("a", "Zed", { icon = "i" }), b = u("b", "Abe"), c = u("c", "Mid"),
		d = u("d", "Bob") }, all(), { hidden = {}, watched = { mid = "Mid" } })
	assertEq(rows[1].name, "Zed"); assertEq(rows[2].name, "Mid"); assertEq(rows[3].name, "Abe"); assertEq(rows[4].name, "Bob")
end

function test_normalize_utf8()
	assertEq(MobSpy.Logic.Normalize("  ÉLITE Thug "), "élite thug")
end

function test_normalize_hungarian()
	assertEq(MobSpy.Logic.Normalize("ŐRÜLT ŰR"), "őrült űr")
end

function test_normalize_cyrillic()
	assertEq(MobSpy.Logic.Normalize("ВОЛК Ёж"), "волк ёж")
end

function test_group_stale_only_when_all_stale()
	local a, b = u("a", "X"), u("b", "X")
	a.stale = true
	assertEq(MobSpy.Logic.Group({ a = a, b = b })[1].stale, false)
	b.stale = true
	assertEq(MobSpy.Logic.Group({ a = a, b = b })[1].stale, true)
end
