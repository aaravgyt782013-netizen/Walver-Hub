-- Safety nets: the console handle, the emergency panel, and Repair from the console.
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

task.spawn(assert(load(slurp("Games/BloxFruits.luau"), "hub")), fetcher, {})
for _ = 1, 40 do M.advance(0.25) end

local Walver = _G.getgenv().Walver
check("getgenv().Walver console handle exists", Walver ~= nil)
if not Walver then
	print("1 checks, 1 failed"); os.exit(1)
end
check("handle exposes Scan / Diag / UI", type(Walver.Scan) == "table"
	and type(Walver.Diag) == "table" and type(Walver.UI) == "table")
check("scan miss budget counters are numbers", type(Walver.Scan.MissCount) == "number"
	and type(Walver.Scan.MissRefreshCount) == "number")
check("auto-learn is off by default (no namecall hook)", Walver.Settings.AutoLearn == false)
check("LogoAssetId setting exists", type(Walver.Settings.LogoAssetId) == "string")

-- emergency panel: built with raw instances, so it works even when the framework does not
local panel = Walver.UI.Emergency("harness test")
check("emergency panel builds", panel ~= nil and panel.Parent ~= nil)
if panel then
	local buttons, labels = 0, 0
	for _, d in ipairs(allDesc(panel)) do
		if d._class == "TextButton" then buttons = buttons + 1 end
		if d._class == "TextLabel" then labels = labels + 1 end
	end
	check("panel has 3 action buttons", buttons == 3, "#" .. buttons)
	check("panel explains the problem", labels >= 1)
	local shown
	for _, d in ipairs(allDesc(panel)) do
		if d._class == "TextButton" and d._p.Text == "SHOW WINDOW" then shown = d end
	end
	check("panel has SHOW WINDOW", shown ~= nil)
end

-- the panel must disappear again once the real window is healthy
local win = Walver.UI.Window
local healthy = win and (win.Main or win.Root)
if healthy then
	Walver.UI.EmergencyCheck()
	M.advance(0.1)
	check("panel is removed when the window is healthy", Walver.UI.EmergencyGui == nil)
end

-- Repair from the console redraws the open tab
local okRepair, info = Walver.UI.Repair("harness")
check("Walver.UI.Repair works", okRepair == true, tostring(info))
local gui = M.findGui("WalverH7B")
local rows = 0
for _, d in ipairs(allDesc(gui)) do
	if tostring(d._p.Name):match("^Page_%d+$") and d._p.Visible == true then rows = #d:GetChildren() end
end
check("open page still has rows after repair", rows > 10, "#" .. rows)

print(string.format("\n%d checks, %d failed", checks, fails))
if fails > 0 then os.exit(1) end
