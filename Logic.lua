local MobSpy = MobSpy
local Logic = {}
MobSpy.Logic = Logic

-- Lower case of one Unicode code point, for the scripts WoW names use: Latin-1, Latin
-- Extended-A (ő, ű, ł, č ...) and Cyrillic. Anything else is returned unchanged.
local function lowerCodepoint(cp)
	if cp >= 0x41 and cp <= 0x5A then return cp + 32 end
	if cp >= 0xC0 and cp <= 0xDE and cp ~= 0xD7 then return cp + 32 end
	if cp >= 0x0100 and cp <= 0x0137 or cp >= 0x014A and cp <= 0x0177 then
		return cp % 2 == 0 and cp + 1 or cp -- capital on even, small on odd
	end
	if cp >= 0x0139 and cp <= 0x0148 or cp >= 0x0179 and cp <= 0x017E then
		return cp % 2 == 1 and cp + 1 or cp -- capital on odd, small on even
	end
	if cp == 0x0178 then return 0xFF end -- Ÿ
	if cp >= 0x0410 and cp <= 0x042F then return cp + 32 end -- А-Я
	if cp >= 0x0400 and cp <= 0x040F then return cp + 80 end -- Ѐ-Џ (Ё)
	return cp
end

-- Lua 5.1 has no utf8 library: one- and two-byte UTF-8 characters are decoded by hand,
-- which covers every letter above; longer ones are kept as they are.
local function lowerChar(ch)
	if #ch == 1 then return ch:lower() end
	if #ch ~= 2 then return ch end
	local b1, b2 = ch:byte(1, 2)
	local cp = lowerCodepoint((b1 - 0xC0) * 64 + (b2 - 0x80))
	if cp < 0x80 then return string.char(cp) end
	return string.char(0xC0 + math.floor(cp / 64), 0x80 + cp % 64)
end

local function utf8Lower(s)
	return (s:gsub("[%z\1-\127\194-\244][\128-\191]*", lowerChar))
end

-- The key a mob name is stored and compared by: trimmed, lower case.
function Logic.Normalize(name)
	return (utf8Lower(tostring(name)):gsub("^%s+", ""):gsub("%s+$", ""))
end

local RANK_ORDER = { normal = 1, elite = 2, rare = 3, rareelite = 4 }

-- Units (by GUID) -> one row per normalized name. A row is hostile if any of its units is,
-- takes the rarest rank and the first quest icon; skull levels (-1) only set row.skull.
-- A row is stale when every unit of it is out of sight (remembered by the scanner).
function Logic.Group(units)
	local byKey, rows = {}, {}
	for guid, unit in pairs(units) do
		local row = byKey[unit.key]
		if not row then
			row = { key = unit.key, name = unit.name, count = 0, skull = false, reaction = unit.reaction,
				rank = unit.rank, guids = {}, stale = true }
			byKey[unit.key] = row
			rows[#rows + 1] = row
		end
		row.count = row.count + 1
		row.guids[#row.guids + 1] = guid
		if unit.level == -1 then
			row.skull = true
		elseif unit.level then
			row.minLevel = math.min(row.minLevel or unit.level, unit.level)
			row.maxLevel = math.max(row.maxLevel or unit.level, unit.level)
		end
		if unit.reaction == "hostile" then row.reaction = "hostile" end
		if (RANK_ORDER[unit.rank] or 1) > (RANK_ORDER[row.rank] or 1) then row.rank = unit.rank end
		row.questIcon = row.questIcon or unit.questIcon
		row.stale = row.stale and unit.stale == true -- grey only when no unit of it is in sight
	end
	return rows
end

function Logic.LevelText(row)
	local text
	if row.minLevel then
		text = row.minLevel == row.maxLevel and tostring(row.minLevel) or (row.minLevel .. "-" .. row.maxLevel)
	end
	if row.skull then
		return text and (text .. "-??") or "??"
	end
	return text or ""
end

-- Precedence: hidden never shows; watched always shows; the rest must pass every filter.
function Logic.Passes(row, filter, lists)
	if lists.hidden[row.key] then return false end
	if lists.watched[row.key] then return true end
	if filter.questOnly and not row.questIcon then return false end
	if not filter.reactions[row.reaction] then return false end
	return filter.ranks[row.rank] == true
end

local function group(row)
	if row.questIcon then return 1 end
	if row.watched then return 2 end
	return 3
end

function Logic.Sort(rows)
	table.sort(rows, function(a, b)
		local ga, gb = group(a), group(b)
		if ga ~= gb then return ga < gb end
		return a.name < b.name
	end)
end

function Logic.Build(units, filter, lists)
	local shown = {}
	for _, row in ipairs(Logic.Group(units)) do
		row.watched = lists.watched[row.key] ~= nil
		if Logic.Passes(row, filter, lists) then
			shown[#shown + 1] = row
		end
	end
	Logic.Sort(shown)
	return shown
end
