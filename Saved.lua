local MobSpy = MobSpy
local Saved = {}
MobSpy.Saved = Saved

local SCHEMA = 1

local function accountDefaults()
	return { schema = SCHEMA, hidden = {}, watched = {}, window = { locked = false, style = "tooltip", alpha = 0.75, scale = 1, header = true }, sound = true, lang = "hu", hidePlates = false }
end

local function charDefaults()
	return {
		schema = SCHEMA,
		filter = {
			questOnly = false,
			reactions = { hostile = true, neutral = true },
			ranks = { normal = true, elite = true, rare = true, rareelite = true },
		},
	}
end

-- Missing keys are filled from the defaults, nested tables included.
local function fill(saved, defaults)
	for key, value in pairs(defaults) do
		if saved[key] == nil then
			saved[key] = value
		elseif type(value) == "table" and type(saved[key]) == "table" then
			fill(saved[key], value)
		end
	end
	return saved
end

-- Saved data without our schema (missing, or the renamed Spy copy's) is dropped.
local function load(saved, defaults)
	if type(saved) ~= "table" or saved.schema ~= SCHEMA then
		return defaults
	end
	return fill(saved, defaults)
end

function Saved.Load(account, char)
	return load(account, accountDefaults()), load(char, charDefaults())
end

-- Hidden and watched are exclusive: turning one on for a name turns the other off.
local function set(lists, own, other, name, on)
	local key = MobSpy.Logic.Normalize(name)
	if on then
		lists[own][key] = name
		lists[other][key] = nil
	else
		lists[own][key] = nil
	end
end

function Saved.SetHidden(lists, name, on)
	set(lists, "hidden", "watched", name, on)
end

function Saved.SetWatched(lists, name, on)
	set(lists, "watched", "hidden", name, on)
end
