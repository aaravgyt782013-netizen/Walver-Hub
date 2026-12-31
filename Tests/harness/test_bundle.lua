-- v3.15.4 bundle: the single file must boot the SAME hub as the modular build, with zero module
-- fetches. This is the "window opens, no tabs, no controls" insurance policy — if a client cannot
-- fetch Library/H7B.luau (blocked host, stale cache, a proxy hiccup), the bundle still has it inline.
local M = dofile((os.getenv("HARNESS_DIR") or "Tests/harness") .. "/mock.lua")
local G = _G
local ROOT = (os.getenv("HUB_ROOT") or "./") .. "/"

local function read(path)
	local handle = io.open(ROOT .. path, "rb")
	if not handle then return nil end
	local body = handle:read("*a")
	handle:close()
	return body
end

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

--// ---- the bundle exists and is in sync with the sources --------------------------------------
local bundle = read("WalverHub.bundle.luau")
check("the bundle file exists", type(bundle) == "string" and #bundle > 100000,
	string.format("(%d bytes)", bundle and #bundle or -1))

local hub = read("Games/BloxFruits.luau") or ""
local _, _, hubVersion = string.find(hub, 'local VERSION = "([^"]+)"')
local _, _, bundleVersion = string.find(bundle or "", "SINGLE%-FILE BUNDLE ([%w%.]+)")
check("the bundle carries the hub version", hubVersion ~= nil and bundleVersion == hubVersion,
	string.format("(hub %s vs bundle %s)", tostring(hubVersion), tostring(bundleVersion)))

for _, path in ipairs({
	"Library/H7B.luau", "Library/Hit.luau", "Library/Survival.luau",
	"Utils/BloxFruits/GameModules/Quests.lua", "Utils/BloxFruits/GameModules/GuideModule.lua",
}) do
	check("bundle inlines " .. path, string.find(bundle or "", 'SourceTable%["' .. path .. '"%]') ~= nil)
end
check("the bundle inlines the complete hub source",
	string.find(bundle or "", "function Tools.Assets.Load") ~= nil
	and string.find(bundle or "", "Window:Prebuild") ~= nil)

--// ---- it boots the whole UI with no module download ------------------------------------------
local chunk, err = load(bundle or "", "bundle")
check("the bundle compiles", type(chunk) == "function", tostring(err))

task.spawn(chunk)
local steps = 0
while steps < 600 do
	local Tool = G.Walver
	if Tool and Tool.Boot and Tool.Boot.Done then break end
	M.advance(0.02)
	steps = steps + 1
end

local Tool = G.Walver
check("the bundle boots the hub", type(Tool) == "table")
check("boot finished", Tool and Tool.Boot and Tool.Boot.Done == true)
check("no stalls", Tool and Tool.Boot and Tool.Boot.Stalled == nil, tostring(Tool and Tool.Boot and Tool.Boot.Stalled))

local win = Tool and Tool.UI and Tool.UI.Window
check("22 tabs from the bundle", (win and #win.Tabs or 0) == 22, tostring(win and #win.Tabs))
check("366 controls registered", Tool and Tool.Library and #Tool.Library.Controls == 366,
	tostring(Tool and Tool.Library and #Tool.Library.Controls))

local moduleFetches = {}
for _, url in ipairs(M.httpUrls or {}) do
	url = tostring(url)
	if string.find(url, "Library/", 1, true) or string.find(url, "GameModules", 1, true) then
		table.insert(moduleFetches, url)
	end
end
check("the bundle downloaded no modules", #moduleFetches == 0, table.concat(moduleFetches, " , "))

local errors = 0
for _, e in ipairs(M.scriptErrors or {}) do
	if string.find(tostring(e), "bundle") then errors = errors + 1 end
end
check("no bundle script errors", errors == 0, tostring((M.scriptErrors or {})[1]))

--// ---- the inlined UI framework is the real one ------------------------------------------------
check("the UI framework came from inside the bundle", type(Tool.Library) == "table"
	and type(Tool.Library.FitCanvas) == "function"
	and type(Tool.Library.StatusText) == "function")
check("the hit engine came from inside the bundle", type(Tool.Library.Hit) == "table"
	or type(Tool.Hit) == "table")
check("the quest data came from inside the bundle",
	type(Tool.Quests) == "table" and Tool.Quests.Chain ~= nil or type(Tool.Quests) == "table")

print(string.format("%d checks, %d failed", checks, fails))
