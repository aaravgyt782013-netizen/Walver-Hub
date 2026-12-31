-- v3.15.6: the LOADER is what every user actually runs, so it is tested directly here.
--
-- Reported: "nothing happens when I execute that". The old loader compiled whatever the network gave
-- it: an error page, a proxy comment or an empty body is still *valid Lua*, so
-- `loadstring("-- upstream timeout")()` produced an EMPTY chunk — no window, no error, nothing.
-- These checks prove that every one of those bodies is now rejected and painted on-screen, and that
-- a good body still boots the full hub with 22 tabs.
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

local loaderSource = read("main.luau")
check_source = loaderSource ~= nil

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

check("the loader exists", check_source, "main.luau missing")

-- serve files from disk exactly like the website/GitHub do, including the ?t= cache buster
local function serving()
	M.httpGet = function(url)
		url = tostring(url)
		local path = url:match("file=([^&]+)")
		if not path then
			path = url:match("/main/(.+)$")
		end
		if not path then return "" end
		path = path:gsub("?.*$", ""):gsub("%%(%x%x)", function(hex)
			return string.char(tonumber(hex, 16))
		end)
		return read(path) or ""
	end
end

local function bootPanel()
	local gui = M.findGui("WalverBoot")
	if not gui then return nil, nil end
	local card = nil
	for _, child in ipairs(gui:GetChildren()) do
		if tostring(child.Name) == "Card" then card = child break end
	end
	local label = nil
	if card then
		for _, child in ipairs(card:GetChildren()) do
			if tostring(child.Name) == "Status" then label = child break end
		end
	end
	return gui, label and tostring(label.Text) or nil
end

local function runLoader()
	local chunk = load(loaderSource, "loader")
	if not chunk then return false, "loader does not compile" end
	local ok, err = pcall(chunk)
	return ok, err
end

-- six seconds of mock time between runs: the loader debounces re-executes inside 5 s
local function pastDebounce()
	for _ = 1, 12 do M.advance(0.5) end
end

--// ---- 1. a proxy error page must not be treated as a script --------------------------------
M.httpGet = function() return "-- [Walver Hub] Upstream timed out for main.luau — execute again." end
local ok, err = runLoader()
check("a proxy comment body raises instead of silently doing nothing", ok == false, tostring(err))
local _, text = bootPanel()
check("the boot card is on screen", text ~= nil)
check("the card names the failure", text ~= nil and string.find(text, "failed", 1, true) ~= nil, tostring(text))
check("the card tells the user what to do", text ~= nil and string.find(text, "again", 1, true) ~= nil,
	tostring(text))

--// ---- 2. an empty response ----------------------------------------------------------------
pastDebounce()
M.httpGet = function() return "" end
ok, err = runLoader()
check("an empty response raises", ok == false, tostring(err))
local _, text2 = bootPanel()
check("the card explains the empty response", text2 ~= nil
	and (string.find(text2, "empty", 1, true) ~= nil or string.find(text2, "failed", 1, true) ~= nil),
	tostring(text2))

--// ---- 3. an HTML error page ---------------------------------------------------------------
pastDebounce()
M.httpGet = function() return "<!DOCTYPE html><html><body>502 Bad Gateway</body></html>" end
ok, err = runLoader()
check("an HTML page raises", ok == false, tostring(err))
local _, text3 = bootPanel()
check("the card explains the HTML body", text3 ~= nil and string.find(text3, "failed", 1, true) ~= nil,
	tostring(text3))

--// ---- 4. a good body boots the whole hub --------------------------------------------------
pastDebounce()
serving()
ok, err = runLoader()
check("the real loader runs", ok == true, tostring(err))
for _ = 1, 300 do
	if G.Walver and G.Walver.Boot and G.Walver.Boot.Done then break end
	M.advance(0.05)
end
local Tool = G.Walver
check("the loader boots the hub", type(Tool) == "table")
check("22 tabs after a real load", Tool and Tool.UI and Tool.UI.Window and #Tool.UI.Window.Tabs == 22,
	tostring(Tool and Tool.UI and Tool.UI.Window and #Tool.UI.Window.Tabs))
check("366 controls after a real load", Tool and Tool.Library and #Tool.Library.Controls == 366,
	tostring(Tool and Tool.Library and #Tool.Library.Controls))
for _ = 1, 8 do M.advance(0.5) end
local panelGui = M.findGui("WalverBoot")
check("the loading card is removed once the hub is up", panelGui == nil)

--// ---- 5. re-executing too fast says so instead of doing nothing ----------------------------
local ok2, err2 = runLoader()
check("a fast re-execute does not throw", ok2 == true, tostring(err2))
local _, text5 = bootPanel()
check("a fast re-execute explains itself", text5 ~= nil and string.find(text5, "wait", 1, true) ~= nil,
	tostring(text5))

print(string.format("%d checks, %d failed", checks, fails))
