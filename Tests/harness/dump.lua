-- Runner: boot H7B + the hub headless, then click every tab and report what actually renders.
package.path = (os.getenv("HARNESS_DIR") or "Tests/harness") .. "/?.lua;" .. package.path
local M = dofile((os.getenv("HARNESS_DIR") or "Tests/harness") .. "/mock.lua")
local G = _G
local ROOT = (os.getenv("HUB_ROOT") or "./") .. "/"

local function slurp(path)
	local f = assert(io.open(ROOT .. path, "rb"), "missing file " .. path)
	local s = f:read("*a")
	f:close()
	return s
end

-- The hub asks its fetcher for "{Repository}Games/BloxFruits.luau" style paths.
local fetcher = {
	get = function(path)
		path = tostring(path):gsub("^%{Repository}", "")
		local ok, data = pcall(slurp, path)
		if ok then return data end
		return nil
	end,
}

local function runChunk(src, name, ...)
	local chunk, err = load(src, name)
	if not chunk then
		print("PARSE FAIL " .. name .. ": " .. tostring(err))
		os.exit(1)
	end
	local ok, res = pcall(chunk, ...)
	if not ok then
		print("RUNTIME FAIL " .. name .. ": " .. tostring(res))
	end
	return ok, res
end

print("== booting hub ==")
local hubSrc = slurp("Games/BloxFruits.luau")
local chunk, perr = load(hubSrc, "BloxFruits.luau")
if not chunk then print("PARSE FAIL: " .. tostring(perr)) os.exit(1) end
task.spawn(chunk, fetcher, {})

-- give every spawned loop a few virtual seconds
for _ = 1, 40 do M.advance(0.25) end

print("\n== script errors ==")
for i, e in ipairs(M.scriptErrors) do print(i, e) end
if #M.scriptErrors == 0 then print("none") end

print("\n== warnings ==")
local seen = {}
for _, w in ipairs(M.warnings or {}) do
	if not seen[w] then
		seen[w] = true
		print(w)
	end
end

--// locate the window
local function allDesc(inst)
	local out = {}
	for _, c in ipairs(inst:GetDescendants()) do table.insert(out, c) end
	return out
end

local roots = {}
for _, svcName in ipairs({ "CoreGui", "Players" }) do
	local svc = M.services[svcName]
	if svc then
		for _, d in ipairs(allDesc(svc)) do
			if d:IsA("ScreenGui") or d:IsA("LayerCollector") then table.insert(roots, d) end
		end
	end
end
print("\n== screens found: " .. #roots)
for _, r in ipairs(roots) do print("  " .. tostring(r._p.Name) .. " (" .. r._class .. ") children=" .. #r:GetChildren()) end

local window
for _, r in ipairs(roots) do
	local found = r:FindFirstChild("Tab_1", true)
	if found then window = r break end
end
if not window then
	print("NO WINDOW/TABS FOUND -- dumping top-level names")
	for _, r in ipairs(roots) do
		for _, c in ipairs(r:GetChildren()) do print("   child: " .. tostring(c._p.Name)) end
	end
	os.exit(0)
end

local tabs = {}
for _, d in ipairs(allDesc(window)) do
	if tostring(d._p.Name):match("^Tab_%d+$") then table.insert(tabs, d) end
end
table.sort(tabs, function(a, b)
	return (tonumber(tostring(a._p.Name):match("%d+")) or 0) < (tonumber(tostring(b._p.Name):match("%d+")) or 0)
end)
print("\n== tabs: " .. #tabs)

local function captions(tabButton)
	local c = tabButton:FindFirstChild("Caption")
	return c and tostring(c._p.Text or "") or "<no caption>"
end

for _, btn in ipairs(tabs) do
	local label = captions(btn)
	local before = #M.scriptErrors
	if btn.Activated then btn.Activated:Fire() end
	for _ = 1, 4 do M.advance(0.1) end
	local page
	local idx = tostring(btn._p.Name):match("%d+")
	for _, d in ipairs(allDesc(window)) do
		if d._p.Name == "Page_" .. tostring(idx) then page = d break end
	end
	local kids = page and #page:GetChildren() or -1
	local visible = page and page._p.Visible
	local errs = #M.scriptErrors - before
	print(string.format("%-4s caption=%-22s page=%s children=%d visible=%s errors=%d",
		tostring(btn._p.Name), label, page and "yes" or "MISSING", kids, tostring(visible), errs))
end

print("\n== errors after clicking every tab ==")
for i = #M.scriptErrors, 1, -1 do
	if i < #M.scriptErrors - 12 then break end
	print(i, M.scriptErrors[i])
end
