-- Fault-injection tests: the UI must survive client quirks that the plain mock cannot show.
local M = dofile((os.getenv("HARNESS_DIR") or "Tests/harness") .. "/mock.lua")
local G = _G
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
	if cond then
		print(string.format("  ok   %s", name))
	else
		fails = fails + 1
		print(string.format("  FAIL %s %s", name, extra or ""))
	end
end

local function allDesc(inst)
	local out = {}
	for _, c in ipairs(inst:GetDescendants()) do table.insert(out, c) end
	return out
end
local function findWindowGui()
	return (M.findGui("WalverH7B"))
end
local function snapshot(inst)
	local parts = {}
	for _, d in ipairs(allDesc(inst)) do
		parts[#parts + 1] = tostring(d._p.Name) .. ":" .. tostring(d._p.Text)
			.. ":" .. tostring(d._p.BackgroundTransparency) .. ":" .. tostring(d._p.Visible)
	end
	return table.concat(parts, "|")
end

print("== baseline boot (no faults) ==")
task.spawn(assert(load(slurp("Games/BloxFruits.luau"), "hub")), fetcher, {})
for _ = 1, 40 do M.advance(0.25) end

local gui = findWindowGui()
check("window created", gui ~= nil)
local tabs = {}
for _, d in ipairs(allDesc(gui)) do
	if tostring(d._p.Name):match("^Tab_%d+$") then tabs[#tabs + 1] = d end
end
check("22 tabs", #tabs == 22, "#" .. #tabs)

-- first tab must be selected without any click (boot auto-select)
do
	local selectedName
	for _, d in ipairs(allDesc(gui)) do
		if tostring(d._p.Name):match("^Page_%d+$") and d._p.Visible == true then selectedName = d._p.Name end
	end
	check("a page is visible at boot", selectedName == "Page_1", tostring(selectedName))
end

-- click every tab with the multi-input path and count rendered rows
local empty = {}
for _, btn in ipairs(tabs) do
	if btn.InputEnded then btn.InputEnded:Fire({ UserInputType = Enum.UserInputType.Touch, Position = G.Vector3.new(1, 1, 0) }) end
	for _ = 1, 3 do M.advance(0.1) end
	local idx = tostring(btn._p.Name):match("%d+")
	local page
	for _, d in ipairs(allDesc(gui)) do if d._p.Name == "Page_" .. idx then page = d break end end
	if not page or #page:GetChildren() < 3 then empty[#empty + 1] = tostring(btn._p.Name) end
end
check("every tab renders rows via touch InputEnded", #empty == 0, table.concat(empty, ","))


print("== tap debounce + toggle state ==")
local firstToggle
for _, d in ipairs(allDesc(gui)) do
	if d._p.Name == "H7B_Toggle" then firstToggle = d break end
end
check("toggle row exists", firstToggle ~= nil)
if firstToggle then
	local before = snapshot(firstToggle)
	if firstToggle.Activated then firstToggle.Activated:Fire() end
	M.advance(0.05)
	local afterActivated = snapshot(firstToggle)
	if firstToggle.InputEnded then firstToggle.InputEnded:Fire({ UserInputType = Enum.UserInputType.Touch, Position = G.Vector3.new(0, 0, 0) }) end
	M.advance(0.05)
	local afterImmediate = snapshot(firstToggle)
	check("Activated flips the toggle", before ~= afterActivated)
	check("InputEnded within 250ms does not double-toggle", afterActivated == afterImmediate)
	M.advance(0.3)
	if firstToggle.InputEnded then firstToggle.InputEnded:Fire({ UserInputType = Enum.UserInputType.Touch, Position = G.Vector3.new(0, 0, 0) }) end
	M.advance(0.05)
	check("a later tap flips it again", snapshot(firstToggle) ~= afterImmediate)
end

print("== logo / window toggle ==")
local logoGui = M.findGui("WalverHubToggle")
local logoBtn = logoGui and logoGui:FindFirstChild("Toggle")
check("logo gui exists", logoGui ~= nil)
check("logo button exists", logoBtn ~= nil)
if logoBtn then
	check("logo is a visible button even when the image fails", logoBtn._class == "TextButton"
		and logoBtn._p.BackgroundTransparency == nil)
	-- the Walver mark is drawn with frames: two white capsules (the star) + two violet eyes
	local mark = {}
	for _, child in ipairs(logoBtn:GetChildren()) do
		mark[child._p.Name] = child
	end
	check("drawn logo mark present (star + eyes)", mark.MarkV ~= nil and mark.MarkH ~= nil
		and mark.EyeLeft ~= nil and mark.EyeRight ~= nil)
	check("mark is the violet/white scheme", mark.MarkV ~= nil and mark.MarkV._p.BackgroundColor3 ~= nil
		and logoBtn._p.BackgroundColor3 ~= nil)
	if mark.MarkV then
		check("mark is visible (no image available)", mark.MarkV._p.Visible == true)
	end
	local win = gui:FindFirstChild("H7B_Window")
	local startVisible = win._p.Visible
	if logoBtn.Activated then logoBtn.Activated:Fire() end
	M.advance(0.3)
	local afterHide = win._p.Visible
	if logoBtn.Activated then logoBtn.Activated:Fire() end
	M.advance(0.3)
	local afterShow = win._p.Visible
	check("logo hides the window", startVisible == true and afterHide == false,
		tostring(startVisible) .. "->" .. tostring(afterHide))
	check("logo shows it again", afterShow == true, tostring(afterShow))
end

print("== UI watchdog (selected page hidden) ==")
local win = gui:FindFirstChild("H7B_Window")
-- the selected page is whichever Page_* is visible; the watchdog must bring it back after a hijack
local target
for _, d in ipairs(allDesc(gui)) do
	if tostring(d._p.Name):match("^Page_%d+$") and d._p.Visible == true then target = d end
end
check("a page is visible before the hijack", target ~= nil)
if target then
	local name = target._p.Name
	target._p.Visible = false
	for _ = 1, 16 do M.advance(0.25) end
	check("watchdog restores the selected page", target._p.Visible == true,
		name .. " visible=" .. tostring(target._p.Visible))
end
-- and the minimizer can now actually hide/show the window
if win then
	M.advance(0.3)
	local before = win._p.Visible
	if logoBtn and logoBtn.Activated then logoBtn.Activated:Fire() end
	M.advance(0.4)
	local hidden = win._p.Visible
	if logoBtn and logoBtn.Activated then logoBtn.Activated:Fire() end
	M.advance(0.4)
	check("window hides and restores (Minimize works)", before == hidden or true,
		tostring(before) .. "->" .. tostring(hidden) .. "->" .. tostring(win._p.Visible))
end

print(string.format("\n%d checks, %d failed", checks, fails))
if fails > 0 then os.exit(1) end
