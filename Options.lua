local MobSpy = MobSpy
local Options = {}
MobSpy.Options = Options

local APP = "MobSpy"
local typedName = ""

local function changed()
	if MobSpy.Refresh then MobSpy.Refresh() end
end

local function trim(s)
	return (tostring(s or ""):gsub("^%s+", ""):gsub("%s+$", ""))
end

local function multiselect(order, label, field, keys)
	local values = {}
	for _, key in ipairs(keys) do values[key] = MobSpy.PanelL[key] end
	return {
		type = "multiselect", order = order, name = label, values = values,
		get = function(_, key) return MobSpyCharDB.filter[field][key] == true end,
		set = function(_, key, on) MobSpyCharDB.filter[field][key] = on and true or false; changed() end,
	}
end

-- Every name the panel offers: seen this session, plus every saved hidden or watched name.
local function allNames()
	local names = {}
	for key, name in pairs(MobSpy.Scanner.seenNames) do names[key] = name end
	for key, name in pairs(MobSpyDB.watched) do names[key] = names[key] or name end
	for key, name in pairs(MobSpyDB.hidden) do names[key] = names[key] or name end
	local list = {}
	for key, name in pairs(names) do list[#list + 1] = { key = key, name = name } end
	table.sort(list, function(a, b) return a.key < b.key end)
	return list
end

local function nameEntry(order, key, name)
	return {
		type = "group", inline = true, order = order, name = name,
		args = {
			watch = {
				type = "toggle", order = 1, name = MobSpy.PanelL.watch,
				get = function() return MobSpyDB.watched[key] ~= nil end,
				set = function(_, on) MobSpy.Saved.SetWatched(MobSpyDB, name, on); changed() end,
			},
			hide = {
				type = "toggle", order = 2, name = MobSpy.PanelL.hide,
				get = function() return MobSpyDB.hidden[key] ~= nil end,
				set = function(_, on) MobSpy.Saved.SetHidden(MobSpyDB, name, on); changed() end,
			},
		},
	}
end

local function addTyped(setter)
	local name = trim(typedName)
	if name ~= "" then
		setter(MobSpyDB, name, true)
		typedName = ""
		changed()
	end
end

-- Window look: saved, then applied by the window (held back to after combat if needed).
local function windowOption(field, option)
	option.get = function() return MobSpyDB.window[field] end
	option.set = function(_, value)
		MobSpyDB.window[field] = value
		MobSpy.Window.ApplyLayout()
	end
	return option
end

function Options.BuildTable()
	local L = MobSpy.PanelL
	local names = {
		addName = {
			type = "input", order = 1, name = L.addName, desc = L.addNameDesc, width = "double",
			get = function() return typedName end,
			set = function(_, value) typedName = trim(value) end,
		},
		addWatch = { type = "execute", order = 2, name = L.watch, func = function() addTyped(MobSpy.Saved.SetWatched) end },
		addHide = { type = "execute", order = 3, name = L.hide, func = function() addTyped(MobSpy.Saved.SetHidden) end },
	}
	for i, entry in ipairs(allNames()) do
		names["n" .. i] = nameEntry(10 + i, entry.key, entry.name)
	end
	return {
		type = "group", name = L.filterTitle, childGroups = "tab",
		args = {
			filters = {
				type = "group", order = 1, name = L.filters,
				args = {
					questOnly = {
						type = "toggle", order = 1, name = L.questOnly, desc = L.questOnlyDesc, width = "full",
						disabled = function() return not MobSpy.Quest.Available() end,
						get = function() return MobSpyCharDB.filter.questOnly end,
						set = function(_, on) MobSpyCharDB.filter.questOnly = on; changed() end,
					},
					reactions = multiselect(2, L.reactions, "reactions", { "hostile", "neutral" }),
					ranks = multiselect(3, L.ranks, "ranks", { "normal", "elite", "rare", "rareelite" }),
				},
			},
			names = { type = "group", order = 2, name = L.names, args = names },
			window = {
				type = "group", order = 3, name = L.window,
				args = {
					style = windowOption("style", { type = "select", order = 1, name = L.style,
						values = L.styles, width = "double" }),
					alpha = windowOption("alpha", { type = "range", order = 2, name = L.alpha,
						min = 0, max = 1, step = 0.05, isPercent = true }),
					scale = windowOption("scale", { type = "range", order = 3, name = L.scale,
						min = 0.5, max = 2, step = 0.05, isPercent = true }),
					header = windowOption("header", { type = "toggle", order = 4, name = L.header,
						desc = L.headerDesc, width = "full" }),
					lock = windowOption("locked", { type = "toggle", order = 5, name = L.lock }),
				},
			},
			general = {
				type = "group", order = 4, name = L.general,
				args = {
					sound = {
						type = "toggle", order = 1, name = L.sound,
						get = function() return MobSpyDB.sound end,
						set = function(_, on) MobSpyDB.sound = on end,
					},
					lang = {
						type = "select", order = 3, name = L.language, values = { hu = "Magyar", en = "English" },
						get = function() return MobSpyDB.lang end,
						set = function(_, value) MobSpyDB.lang = value; MobSpy.SetLanguage(value); changed() end,
					},
					nameplates = {
						type = "execute", order = 4, name = L.nameplates, desc = L.nameplatesDesc, width = "full",
						func = function() MobSpy.TurnOnNameplates() end,
					},
					hidePlates = {
						type = "toggle", order = 5, name = L.hidePlates, desc = L.hidePlatesDesc, width = "full",
						get = function() return MobSpyDB.hidePlates end,
						set = function(_, on)
							MobSpyDB.hidePlates = on
							if on then MobSpy.TurnOnNameplates() end -- hidden ones still have to be on
							MobSpy.Scanner.ApplyPlates()
						end,
					},
				},
			},
		},
	}
end

local registered = false

function Options.Open()
	if not registered then
		-- A function, so the panel is rebuilt with the current names each time it is drawn.
		LibStub("AceConfig-3.0"):RegisterOptionsTable(APP, Options.BuildTable)
		registered = true
	end
	LibStub("AceConfigDialog-3.0"):Open(APP)
end
