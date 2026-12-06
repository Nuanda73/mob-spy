-- Syntax check: lua tests/syntax.lua <file.lua> ... ; exits 1 on the first file that does not compile.
for i = 1, #arg do
	local ok, err = loadfile(arg[i])
	if not ok then
		print("SYNTAX " .. err)
		os.exit(1)
	end
end
print("syntax ok: " .. #arg .. " files")
