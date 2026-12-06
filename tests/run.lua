-- Test runner: lua tests/run.lua <file> [<file> ...]
-- Loads each file in order into one environment, then runs every global test_* function.
unpack = unpack or table.unpack

function assertEq(actual, expected, msg)
	if actual ~= expected then
		error((msg and (msg .. ": ") or "") .. "expected " .. tostring(expected) .. ", got " .. tostring(actual), 2)
	end
end

-- Minimal WoW API mocks: tests set mock.<field> to drive them.
mock = {}
function ResetMocks()
	mock = { units = {}, secret = {}, instance = false, cvars = {} }
end
ResetMocks()
local function U(token) return mock.units[token] end
function issecretvalue(v) return mock.secret[v] == true end
function UnitExists(t) return U(t) ~= nil end
function UnitIsPlayer(t) return U(t) and U(t).player or false end
function UnitPlayerControlled(t) return U(t) and U(t).controlled or false end
function UnitIsDead(t) return U(t) and U(t).dead or false end
function UnitGUID(t) return U(t) and U(t).guid end
function UnitName(t) return U(t) and U(t).name end
function UnitLevel(t) return U(t) and U(t).level end
function UnitReaction(t) return U(t) and U(t).reaction end
function UnitClassification(t) return U(t) and U(t).classification or "normal" end
function IsInInstance() return mock.instance end
function GetCVar(name) return mock.cvars[name] end
SlashCmdList = {}
function GetTime() return mock.time or 0 end

local failures, passes = 0, 0
for i = 1, #arg do
	local chunk, err = loadfile(arg[i])
	if not chunk then
		print("LOAD ERROR " .. err)
		os.exit(1)
	end
	chunk()
end

local names = {}
for name, fn in pairs(_G) do
	if type(name) == "string" and name:match("^test_") and type(fn) == "function" then
		names[#names + 1] = name
	end
end
table.sort(names)
for _, name in ipairs(names) do
	ResetMocks()
	local ok, err = pcall(_G[name])
	if ok then
		passes = passes + 1
	else
		failures = failures + 1
		print("FAIL " .. name .. ": " .. tostring(err))
	end
end
print(("PASS %d / FAIL %d"):format(passes, failures))
os.exit(failures == 0 and 0 or 1)
