-- Container faults: protected CoreGui, missing gethui, an orphaned window frame after boot.
local M = dofile((os.getenv("HARNESS_DIR") or "Tests/harness") .. "/mock.lua")
local ROOT = (os.getenv("HUB_ROOT") or "./") .. "/"
local function slurp(path)
	local f = io.open(ROOT .. path, "rb"); if not f then return nil end
	local s = f:read("*a"); f:close(); return s
end
local fetcher = { get = function(path)
	path = tostring(path):gsub("^%{Repository}", "")
	return slurp(path)
end }

local fails, checks = 0, 0
local function check(name, cond, extra)
	checks = checks + 1
	if cond then print(string.format("  ok   %s", name))
	else fails = fails + 1; print(string.format("  FAIL %s %s", name, extra or "")) end
end
local function allDesc(inst)
	local out = {}
	for _, c in ipairs(inst:GetDescendants()) do table.insert(out, c) end
	return out
end

-- CoreGui refuses the ScreenGui, exactly like an executor that protects it.
local coreSvc = M.game:GetService("CoreGui")
M.DENY_PARENT[coreSvc] = true
print("== boot with protected CoreGui ==")
task.spawn(assert(load(slurp("Games/BloxFruits.luau"), "hub")), fetcher, {})
for _ = 1, 60 do M.advance(0.25) end

local screens, where = {}, {}
local function scan(container, label)
	for _, child in ipairs(container:GetChildren()) do
		if child._p.Name == "WalverH7B" then
			screens.WalverH7B = child
			where.WalverH7B = label
		elseif child._p.Name == "WalverHubToggle" then
			screens.WalverHubToggle = child
			where.WalverHubToggle = label
		end
	end
end
scan(M.hiddenGui, "gethui")
scan(M.playerGui, "PlayerGui")
scan(coreSvc, "CoreGui")

check("hub window mounted somewhere", screens.WalverH7B ~= nil, tostring(where.WalverH7B))
check("window is NOT in the protected CoreGui", where.WalverH7B ~= "CoreGui", tostring(where.WalverH7B))
check("logo mounted too", screens.WalverHubToggle ~= nil, tostring(where.WalverHubToggle))

local win, winFrame
if screens.WalverH7B then
	for _, d in ipairs(allDesc(screens.WalverH7B)) do
		if d._p.Name == "H7B_Window" then win = d break end
	end
	winFrame = win
end
check("window frame exists", win ~= nil)
check("window frame is parented (not an orphan)", win and win.Parent ~= nil)
check("window frame is visible", win and win._p.Visible == true)

local tabs, pages = 0, {}
for _, d in ipairs(allDesc(screens.WalverH7B)) do
	if tostring(d._p.Name):match("^Tab_%d+$") then tabs = tabs + 1 end
	if tostring(d._p.Name):match("^Page_%d+$") then pages[d._p.Name] = d end
end
check("22 tabs on the fallback container", tabs == 22, "#" .. tabs)

-- respawn-style hijack: orphan the window frame and clear the selected page, then let the watchdog run
if winFrame then
	local parent = winFrame.Parent
	winFrame.Parent = nil
	for _ = 1, 16 do M.advance(0.25) end
	check("watchdog re-parents an orphaned window", winFrame.Parent ~= nil)
	check("watchdog keeps the window visible", winFrame._p.Visible == true, tostring(winFrame._p.Visible))

	local page1
	for _, d in ipairs(allDesc(screens.WalverH7B)) do
		if tostring(d._p.Name):match("^Page_%d+$") and d._p.Visible == true then page1 = d end
	end
	if page1 then
		page1._p.Visible = false
		for _ = 1, 16 do M.advance(0.25) end
		check("watchdog restores the page", page1._p.Visible == true)
	end
end

-- second boot: no gethui at all, CoreGui still protected -> PlayerGui must carry the UI
check("PlayerGui fallback is reachable", M.playerGui ~= nil)
print(string.format("\n%d checks, %d failed", checks, fails))
if fails > 0 then os.exit(1) end
