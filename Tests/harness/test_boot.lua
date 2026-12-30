-- v3.15.2 boot safety: the window must never come up half-built and silent.
--
-- The reported failure looked like this: header fine, ONE tab (⭐ Info), an empty page, and a status
-- strip reading "0 modules · 0 controls" — the boot chunk was parked inside the Info tab, on a
-- synchronous `game:HttpGet` for the banner image. Everything below locks that in:
--   * the boot path makes ZERO HTTP calls,
--   * downloads happen on a worker thread and can fail without hurting anything,
--   * every phase stamps a name, so a stall names itself on the status strip,
--   * the framework can render that stamp (H7B.StatusNote → StatusText).
local M = dofile((os.getenv("HARNESS_DIR") or "Tests/harness") .. "/mock.lua")
local G = _G
local ROOT = (os.getenv("HUB_ROOT") or "./") .. "/"
local fetcher = { get = function(path)
	path = tostring(path):gsub("^%{Repository}", "")
	local f = io.open(ROOT .. path, "rb"); if not f then return nil end
	local s = f:read("*a"); f:close(); return s
end }
task.spawn(assert(load(assert(fetcher.get("Games/BloxFruits.luau")), "hub")), fetcher, {})

-- step in small slices and stop the moment the boot finishes, so the HTTP counter below only covers
-- the build itself (the floating button's own download runs 0.3 s later)
local steps = 0
while steps < 500 do
	local Tool = G.Walver
	if Tool and Tool.Boot and Tool.Boot.Done then break end
	M.advance(0.02)
	steps = steps + 1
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

local Tool = G.Walver
check("getgenv().Walver exists", type(Tool) == "table")
local Boot = Tool and Tool.Boot
local Assets = Tool and Tool.Assets
local Settings = Tool and Tool.Settings

--// ---- the regression that caused the freeze ------------------------------------------------
-- The build must not fetch a single image. Background stats loops (games.roblox.com) are allowed —
-- they run on their own threads and never hold the window.
local assetFetches = {}
for _, url in ipairs(M.httpUrls or {}) do
	url = tostring(url)
	if string.find(url, "Assets/", 1, true) or string.find(url, "api/logo", 1, true) then
		table.insert(assetFetches, url)
	end
end
check("boot fetched zero images", #assetFetches == 0, table.concat(assetFetches, " , "))
print(string.format("  info %d HTTP call(s) during boot, all background: %s",
	M.httpCalls or 0, table.concat(M.httpUrls or {}, " , ")))

check("boot finished", type(Boot) == "table" and Boot.Done == true)
check("boot was not flagged as stalled", Boot and Boot.Stalled == nil, tostring(Boot and Boot.Stalled))
check("boot took less than 2s of mock time", Boot and (Boot.Took or 99) < 2,
	string.format("(%.2fs)", Boot and Boot.Took or -1))
check("boot trace text names the stage", type(Boot and Boot.Text) == "function"
	and string.find(Boot.Text(), "tabs", 1, true) ~= nil, Boot and Boot.Text and Boot.Text() or "n/a")

--// ---- every tab was stamped, in build order ------------------------------------------------
local tabMarks = {}
for _, mark in ipairs(Boot.Marks or {}) do
	if string.sub(tostring(mark.stage), 1, 4) == "tab " then
		table.insert(tabMarks, mark.stage)
	end
end
check("all 22 tabs are stamped", #tabMarks == 22, string.format("(%d)", #tabMarks))
check("the first stamp is the Info tab", tabMarks[1] == "tab ⭐ Info", tostring(tabMarks[1]))
check("the last tab is stamped last", tabMarks[#tabMarks] == "tab ⚙️ Settings", tostring(tabMarks[#tabMarks]))
check("marks carry the tab count they were made at", type((Boot.Marks or {})[1]) == "table"
	and type(Boot.Marks[1].tabs) == "number")

-- the Info page is drawn before the other 21 tabs exist, so a later failure still leaves a usable
-- page (diagnostics + repair button) instead of the empty pane the player reported
local renderAt, mainAt = nil, nil
for index, mark in ipairs(Boot.Marks or {}) do
	if mark.stage == "render info page" then renderAt = index end
	if mark.stage == "tab ⚔️ Main" then mainAt = index end
end
check("the Info page is rendered before the Main tab is built",
	type(renderAt) == "number" and type(mainAt) == "number" and renderAt < mainAt,
	string.format("(%s vs %s)", tostring(renderAt), tostring(mainAt)))
local infoRows = 0
local rootGui = M.findGui("WalverH7B")
if rootGui then
	for _, d in ipairs(rootGui:GetDescendants()) do
		if tostring(d.Name):match("^Page_1$") then
			infoRows = #d:GetChildren()
		end
	end
end
check("the Info page really has content", infoRows > 8, string.format("(%d rows)", infoRows))

--// ---- asset loader: cache-only reads, worker-thread downloads -------------------------------
check("Tools.Assets exists", type(Assets) == "table" and type(Assets.Load) == "function")
local before = M.httpCalls or 0
Assets.Get("Logo.png", "walver_probe_missing.png")
check("a cache miss does not touch the network", (M.httpCalls or 0) == before)

-- the harness resumes task.spawn inline, so "did it defer" is proven by the Busy guard instead:
-- a cache name that is already downloading is never downloaded twice, and a miss never yields the
-- boot thread a value it does not have.
local loadsBefore = Assets.Downloads or 0
Assets.Busy["walver_probe_busy.png"] = true
local returned = Assets.Load("Logo.png", "walver_probe_busy.png")
check("a busy cache name is not downloaded again", (Assets.Downloads or 0) == loadsBefore,
	string.format("(%d → %d)", loadsBefore, Assets.Downloads))
check("a miss returns nil, never a fake asset", returned == nil)
Assets.Busy["walver_probe_busy.png"] = nil

local missValue = Assets.Load("Logo.png", "walver_probe_miss.png")
check("a failed load returns nil", missValue == nil)
check("a failed download is counted, not raised", (Assets.Failures or 0) >= 1,
	string.format("(%d failures, %s)", Assets.Failures or -1, tostring(Assets.LastError)))

check("IsPng rejects an empty body", Assets.IsPng("") == false)
check("IsPng rejects an error page", Assets.IsPng(string.rep("x", 4000)) == false)
check("IsPng accepts a PNG signature", Assets.IsPng("\137PNG" .. string.rep("x", 4000)) == true)

-- a good body goes through writefile + getcustomasset and is cached
local png = "\137PNG" .. string.rep("\0", 3000)
M.httpGet = function() return png end
local direct = Assets.Download("Logo.png", "walver_probe_raw.png")
check("Download returns a custom asset for a real PNG", type(direct) == "string" and #direct > 0,
	tostring(direct))
Assets.Load("Logo.png", "walver_probe_ok.png")
local asset = Assets.Get("Logo.png", "walver_probe_ok.png")
check("a successful download is cached", type(asset) == "string" and #asset > 0, tostring(asset))
check("the cache keeps the custom asset", Assets.Cache["walver_probe_ok.png"] == asset)
local callsBeforeHit = M.httpCalls or 0
check("a cache hit is returned without another download",
	Assets.Get("Logo.png", "walver_probe_ok.png") == asset and (M.httpCalls or 0) == callsBeforeHit)
M.httpGet = function() return "" end

-- apply callbacks fire for hits immediately and for misses after the worker lands
local applied = nil
Assets.Load("Logo.png", "walver_probe_ok.png", function(value) applied = value end)
check("a cache hit applies immediately", applied == asset, tostring(applied))

local late = nil
Assets.Load("Logo.png", "walver_probe_late.png", function(value) late = value end)
for _ = 1, 8 do M.advance(0.05) end
check("a failed late download leaves the callback alone", late == nil)

--// ---- the status strip can actually show a boot stall ---------------------------------------
local Library = Tool.Library
check("the framework is exposed as Walver.Library", type(Library) == "table")
check("StatusText exists", type(Library and Library.StatusText) == "function")
check("the strip is clean once the boot finished", Library and Library.StatusNote == nil,
	tostring(Library and Library.StatusNote))
local built = Library and Library.StatusText() or ""
check("the strip reports controls and modules", string.find(built, "controls", 1, true) ~= nil, built)

Library.StatusNote = "⏳ tab ⚔️ Main"
check("a boot stamp is visible on the strip",
	string.find(Library.StatusText(), "⏳ tab ⚔️ Main", 1, true) ~= nil, Library.StatusText())
Library.StatusNote = "⚠️ boot stuck at tab 🏴 Raids"
check("a stall warning is visible on the strip",
	string.find(Library.StatusText(), "boot stuck at tab 🏴 Raids", 1, true) ~= nil, Library.StatusText())
Library.StatusNote = function()
	return "fn note"
end
check("a function note is supported", string.find(Library.StatusText(), "fn note", 1, true) ~= nil)
Library.StatusNote = nil
check("clearing the note cleans the strip",
	string.find(Library.StatusText(), "⏳", 1, true) == nil)

--// ---- the strip on screen matches the builder ------------------------------------------------
local gui = M.findGui("WalverH7B")
local strip = nil
if gui then
	for _, d in ipairs(gui:GetDescendants()) do
		if tostring(d.Name) == "StatusStrip" then strip = d break end
	end
end
local statusLabel = strip and (strip:GetChildren()[1] or nil)
for _ = 1, 25 do M.advance(0.05) end
check("the on-screen strip exists", type(statusLabel) == "table", tostring(strip))
check("the strip is repainted from StatusText", type(statusLabel) == "table"
	and tostring(statusLabel.Text) == tostring(Library.StatusText()),
	string.format("(%s vs %s)", tostring(statusLabel and statusLabel.Text), tostring(Library.StatusText())))

--// ---- v3.15.3: every tab on the rail before its body runs ----------------------------------
local win = Tool.UI and Tool.UI.Window
check("the window is reachable from the console handle", type(win) == "table" and type(win.Tabs) == "table")
local names, unique = {}, {}
local duplicates = {}
for _, tab in ipairs((win and win.Tabs) or {}) do
	names[tostring(tab.Name)] = true
	if unique[tostring(tab.Name)] then
		table.insert(duplicates, tostring(tab.Name))
	end
	unique[tostring(tab.Name)] = true
end
check("22 tabs on the rail", (win and #win.Tabs or 0) == 22, tostring(win and #win.Tabs))
check("no duplicate tab titles (prebuild + MakeTab never double up)", #duplicates == 0,
	table.concat(duplicates, " , "))

local prebuildAt, mainTabs = nil, nil
for index, mark in ipairs(Boot.Marks or {}) do
	if mark.stage == "prebuild tabs" then prebuildAt = index end
	if mark.stage == "tab ⚔️ Main" and mark.tabs then mainTabs = mark.tabs end
end
check("the rail is prebuilt before the Main body", type(prebuildAt) == "number")
check("all 22 rail entries existed before the Main body ran", mainTabs == 22, tostring(mainTabs))
check("every tab title is on the rail", names["⚙️ Settings"] == true and names["⚔️ Main"] == true
	and names["🏴 Raids"] == true)

-- a prebuilt tab that never receives controls must SAY so instead of being an empty pane
local probe = win and win:Prebuild({ { "🧪 Prebuild probe", "" } })
check("Prebuild creates a rail entry", type(probe) == "table" and #probe == 1)
win:Select(probe[1], true)
for _ = 1, 6 do M.advance(0.05) end
local notice = nil
for _, child in ipairs(probe[1].Page:GetChildren()) do
	for _, d in ipairs({ child }) do
		local text = d._p.Text
		if type(text) == "string" and string.find(text, "did not finish building", 1, true) then
			notice = text
		end
	end
	for _, d in ipairs(child:GetChildren()) do
		local text = d._p.Text
		if type(text) == "string" and string.find(text, "did not finish building", 1, true) then
			notice = text
		end
	end
end
check("an unfinished tab explains itself", notice ~= nil, tostring(probe[1] and probe[1].Name))
check("the unfinished tab is recorded as an error", #(Library.Errors or {}) > 0,
	tostring((Library.Errors or {})[1]))

--// ---- v3.15.3: the canvas is sized when the client ignores AutomaticCanvasSize --------------
check("FitCanvas is exposed", type(Library and Library.FitCanvas) == "function")
local fakePage = {
	AutomaticCanvasSize = Enum.AutomaticSize.None,
	AbsoluteContentSize = { Y = 420 },
	CanvasSize = UDim2.new(0, 0, 0, 0),
}
check("FitCanvas sizes a page whose canvas the client ignores", Library.FitCanvas(fakePage) == true)
check("the canvas is tall enough for the content", fakePage.CanvasSize.Y.Offset >= 420,
	tostring(fakePage.CanvasSize.Y.Offset))
local automaticPage = {
	AutomaticCanvasSize = Enum.AutomaticSize.Y,
	AbsoluteContentSize = { Y = 420 },
	CanvasSize = UDim2.new(0, 0, 0, 0),
}
check("FitCanvas leaves a client-managed canvas alone", Library.FitCanvas(automaticPage) == false)
check("FitCanvas survives a page without a canvas", Library.FitCanvas({}) == false)
check("FitCanvas survives nil", Library.FitCanvas(nil) == false)

--// ---- no unbounded instance waits in the hub source ------------------------------------------
local hubSource = io.open(ROOT .. "Games/BloxFruits.luau", "rb")
local source = hubSource and hubSource:read("*a") or ""
if hubSource then hubSource:close() end
local unbounded = {}
for name in string.gmatch(source, ":WaitForChild%s*%(%s*[\"'][^\"']+[\"']%s*%)") do
	table.insert(unbounded, name)
end
check("every WaitForChild has a timeout", #unbounded == 0, table.concat(unbounded, " , "))

--// ---- the diagnostics report carries the trace ----------------------------------------------
check("Settings are exposed for the report", type(Settings) == "table")

print(string.format("%d checks, %d failed", checks, fails))
