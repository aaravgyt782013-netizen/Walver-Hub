-- Enable every toggle, then let every loop run for a simulated minute and collect errors.
local M = dofile((os.getenv("HARNESS_DIR") or "Tests/harness") .. "/mock.lua")
local ROOT = (os.getenv("HUB_ROOT") or "./") .. "/"
local fetcher = { get = function(path)
	path = tostring(path):gsub("^%{Repository}", "")
	local f = io.open(ROOT .. path, "rb"); if not f then return nil end
	local s = f:read("*a"); f:close(); return s
end }
task.spawn(assert(load(assert(fetcher.get("Games/BloxFruits.luau")), "hub")), fetcher, {})
for _ = 1, 40 do M.advance(0.25) end

local function allDesc(inst)
	local out = {}
	for _, c in ipairs(inst:GetDescendants()) do table.insert(out, c) end
	return out
end
local gui
for _, g in ipairs(M.services.CoreGui:GetChildren()) do if g._p.Name == "WalverH7B" then gui = g end end

local tabs = {}
for _, d in ipairs(allDesc(gui)) do
	if tostring(d._p.Name):match("^Tab_%d+$") then tabs[#tabs + 1] = d end
end
table.sort(tabs, function(a, b)
	return (tonumber(tostring(a._p.Name):match("%d+")) or 0) < (tonumber(tostring(b._p.Name):match("%d+")) or 0)
end)

local toggled = 0
for _, btn in ipairs(tabs) do
	if btn.TouchTap then btn.TouchTap:Fire() end
	for _ = 1, 3 do M.advance(0.1) end
	local idx = tostring(btn._p.Name):match("%d+")
	local page
	for _, d in ipairs(allDesc(gui)) do if d._p.Name == "Page_" .. idx then page = d break end end
	if page then
		for _, row in ipairs(page:GetChildren()) do
			if row._p.Name == "H7B_Toggle" then
				if row.TouchTap then row.TouchTap:Fire() end
				toggled = toggled + 1
				M.advance(0.08)
			end
		end
	end
end
print(string.format("== enabled %d toggles", toggled))

local beforeErrors = #M.scriptErrors
for i = 1, 120 do
	M.advance(0.5)
	if i % 40 == 0 then print("  t=" .. (i * 0.5) .. "s errors=" .. (#M.scriptErrors - beforeErrors)) end
end

local seen = {}
print("\n== script errors during soak ==")
for i = beforeErrors + 1, #M.scriptErrors do
	local e = tostring(M.scriptErrors[i])
	local key = e:gsub("%d+", "N")
	if not seen[key] then seen[key] = true print("  " .. e) end
end
if #M.scriptErrors == beforeErrors then print("  none") end

print("\n== hub warnings (unique, errors first) ==")
local seenW = {}
for _, w in ipairs(M.warnings or {}) do
	if (w:find("error") or w:find("Error") or w:find("failed")) and not seenW[w] then
		seenW[w] = true
		print("  " .. w)
	end
end
if not next(seenW) then print("  none") end
