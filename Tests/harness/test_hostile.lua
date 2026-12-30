-- Hostile-client boot: properties rejected, tabs that only fire TouchTap, a broken logo asset.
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
	if cond then print(string.format("  ok   %s", name))
	else fails = fails + 1; print(string.format("  FAIL %s %s", name, extra or "")) end
end
local function allDesc(inst)
	local out = {}
	for _, c in ipairs(inst:GetDescendants()) do table.insert(out, c) end
	return out
end

-- injected faults ------------------------------------------------------------
M.FAIL_PROPS = {
	AutomaticCanvasSize = true,   -- old client rejects the scrolling helper
	ScrollBarThickness = true,
	UIStroke = true,              -- no strokes either
	UIGradient = true,
}
-- a logo "asset" that downloads but cannot be rendered
M.httpGet = function() return string.rep("PNG", 800) end

print("== hostile boot ==")
task.spawn(assert(load(slurp("Games/BloxFruits.luau"), "hub")), fetcher, {})
for _ = 1, 60 do M.advance(0.25) end

local core = M.game:GetService("CoreGui")
local gui = M.findGui("WalverH7B")
check("window survived rejected properties", gui ~= nil)
if not gui then os.exit(1) end

local tabs, pages = {}, {}
for _, d in ipairs(allDesc(gui)) do
	if tostring(d._p.Name):match("^Tab_%d+$") then tabs[#tabs + 1] = d end
	if tostring(d._p.Name):match("^Page_%d+$") then pages[d._p.Name] = d end
end
check("22 tabs", #tabs == 22, "#" .. #tabs)
check("22 pages exist (Frame fallback)", (function()
	local n = 0
	for _ in pairs(pages) do n = n + 1 end
	return n == 22
end)(), tostring(#tabs))

-- tabs that only ever see TouchTap (no Activated, no InputEnded)
local rendered, empty = 0, {}
for _, btn in ipairs(tabs) do
	if btn.TouchTap then btn.TouchTap:Fire() end
	for _ = 1, 2 do M.advance(0.1) end
	local idx = tostring(btn._p.Name):match("%d+")
	local page = pages["Page_" .. idx]
	if page and #page:GetChildren() >= 3 then rendered = rendered + 1 else empty[#empty + 1] = tostring(btn._p.Name) end
end
check("every tab renders from TouchTap alone", rendered == #tabs,
	tostring(rendered) .. "/" .. tostring(#tabs) .. " empty=" .. table.concat(empty, ","))

local logoGui = M.findGui("WalverHubToggle")
local logoBtn = logoGui and logoGui:FindFirstChild("Toggle")
check("logo button present", logoBtn ~= nil)
if logoBtn then
	-- a junk "image" must be rejected by the PNG signature check and the drawn mark used instead
	local markV = logoBtn:FindFirstChild("MarkV")
	local eye = logoBtn:FindFirstChild("EyeLeft")
	check("junk image rejected, drawn mark visible instead", logoBtn._class == "TextButton"
		and logoBtn._p.BackgroundColor3 ~= nil and markV ~= nil and markV._p.Visible == true
		and eye ~= nil)
	local win = gui:FindFirstChild("H7B_Window")
	local before = win._p.Visible
	if logoBtn.TouchTap then logoBtn.TouchTap:Fire() end
	M.advance(0.4)
	check("logo toggles the window (touch path)", win._p.Visible ~= before,
		tostring(before) .. "->" .. tostring(win._p.Visible))
	if logoBtn.TouchTap then logoBtn.TouchTap:Fire() end
	M.advance(0.4)
	check("logo restores the window", win._p.Visible == before, tostring(win._p.Visible))
end

-- the in-UI repair path: clear a page, press 🔧 Repair UI, expect rows back
-- open ⭐ Info first (the loop above left Settings open), then the repair acts on the open tab
for _, btn in ipairs(tabs) do
	if tostring(btn._p.Name) == "Tab_1" and btn.TouchTap then btn.TouchTap:Fire() end
end
for _ = 1, 4 do M.advance(0.15) end

local infoPage
for _, d in ipairs(allDesc(gui)) do
	if tostring(d._p.Name):match("^Page_%d+$") and d._p.Visible == true then infoPage = d end
end
if infoPage then
	local repairBtn
	for _, d in ipairs(allDesc(infoPage)) do
		if d._class == "TextButton" then
			for _, c in ipairs(d:GetChildren()) do
				if type(c._p.Text) == "string" and c._p.Text:find("Repair UI") then repairBtn = d end
			end
		end
	end
	check("repair button exists on ⭐ Info", repairBtn ~= nil, tostring(infoPage and infoPage._p.Name))
	if repairBtn then
		infoPage:ClearAllChildren()
		check("page emptied for the test", #infoPage:GetChildren() == 0)
		if repairBtn.TouchTap then repairBtn.TouchTap:Fire() end
		for _ = 1, 8 do M.advance(0.25) end
		check("repair redraws the page", #infoPage:GetChildren() > 10, "#" .. #infoPage:GetChildren())
	end
end

print(string.format("\n%d checks, %d failed", checks, fails))
if fails > 0 then os.exit(1) end
