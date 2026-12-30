-- v3.14 utility kit: store-fruit modes, haki/style buying, Auto Saber and the Race machine.
-- The buying paths are proven by recording remote calls; the guided machines are proven by their step
-- bookkeeping and by reporting a precise reason instead of silently doing nothing.
local M = dofile((os.getenv("HARNESS_DIR") or "Tests/harness") .. "/mock.lua")
local G = _G
local ROOT = (os.getenv("HUB_ROOT") or "./") .. "/"
local fetcher = { get = function(path)
	path = tostring(path):gsub("^%{Repository}", "")
	local f = io.open(ROOT .. path, "rb"); if not f then return nil end
	local s = f:read("*a"); f:close(); return s
end }
task.spawn(assert(load(assert(fetcher.get("Games/BloxFruits.luau")), "hub")), fetcher, {})
for _ = 1, 40 do M.advance(0.25) end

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

local Tool = G.Walver
check("console handle exposes Tools.Utility", type(Tool) == "table" and type(Tool.Utility) == "table")
local Settings = Tool.Settings
local Utility = Tool.Utility

--// ---- controls present on the Main tab ------------------------------------------
local gui = M.findGui("WalverH7B")
local tabs = {}
for _, d in ipairs(allDesc(gui)) do
	if tostring(d._p.Name):match("^Tab_%d+$") then tabs[#tabs + 1] = d end
end
table.sort(tabs, function(a, b)
	return (tonumber(tostring(a._p.Name):match("%d+")) or 0) < (tonumber(tostring(b._p.Name):match("%d+")) or 0)
end)
local mainTab
for _, tab in ipairs(tabs) do
	for _, d in ipairs(allDesc(tab)) do
		if type(d._p.Text) == "string" and string.find(d._p.Text, "Main", 1, true) then mainTab = tab break end
	end
	if mainTab then break end
end
check("Main tab found", mainTab ~= nil)
if mainTab and mainTab.TouchTap then mainTab.TouchTap:Fire() end
for _ = 1, 4 do M.advance(0.1) end
local index = mainTab and tostring(mainTab._p.Name):match("%d+")
local page
for _, d in ipairs(allDesc(gui)) do
	if d._p.Name == "Page_" .. tostring(index) then page = d break end
end
check("Main page exists", page ~= nil)

local function rowNamed(name)
	if not page then return nil end
	for _, row in ipairs(page:GetChildren()) do
		for _, d in ipairs(allDesc(row)) do
			if d._p.Text == name then return row end
		end
	end
	return nil
end

local controls = {
	"📦 Auto Store Fruit",
	"📦 Store Mode",
	"📦 Favourite Fruits",
	"🥋 Auto Buy Haki",
	"🥋 Auto Buy Style",
	"🥋 Buy Money Floor",
	"🗡️ Auto Saber",
	"🗡️ Saber Island",
	"🗡️ Saber NPC",
	"🏃 Race Target",
	"🏃 Race Island",
	"🏃 Race NPC",
	"🏃 Run Race Machine",
	"✅ Race: Next Step",
	"🗺️ Where am I in the checklist?",
}
local missing = {}
for _, name in ipairs(controls) do
	if not rowNamed(name) then table.insert(missing, name) end
end
check("all 15 v3.14 utility controls are on the Main tab", #missing == 0, table.concat(missing, ", "))

--// ---- store modes ----------------------------------------------------------------
local fakeFruits = {
	{ name = "Dragon-Dragon", lower = "dragon-dragon" },
	{ name = "Rocket-Rocket", lower = "rocket-rocket" },
	{ name = "Spin-Spin", lower = "spin-spin" },
}
Settings.StoreFavourites = "Dragon, Leopard, Kitsune"
check("favourites parse", Utility.IsFavourite("Dragon-Dragon") == true
	and Utility.IsFavourite("Spin-Spin") == false)
Settings.StoreFruitMode = "Store all"
check("Store all protects nothing", next(Utility.KeepSet(fakeFruits)) == nil)
Settings.StoreFruitMode = "Keep favourites"
local favKeep = Utility.KeepSet(fakeFruits)
check("Keep favourites protects only the listed fruit", favKeep["Dragon-Dragon"] == true
	and favKeep["Rocket-Rocket"] == nil)
Settings.StoreFruitMode = "Keep N"
Settings.StorageKeep = 1
local keepN = Utility.KeepSet(fakeFruits)
local keptCount = 0
for _ in pairs(keepN) do keptCount = keptCount + 1 end
check("Keep N protects exactly N fruits", keptCount == 1, tostring(keptCount))
check("Keep N keeps the most valuable one", keepN["Dragon-Dragon"] == true)
Settings.StoreFruitMode = "Keep N"

--// ---- buying haki / styles ---------------------------------------------------------
check("haki table has the four haki", (function()
	local n = 0
	for _ in pairs(Utility.Buys.Haki) do n = n + 1 end
	return n
end)() == 4)
check("style table has eight styles", (function()
	local n = 0
	for _ in pairs(Utility.Buys.Style) do n = n + 1 end
	return n
end)() == 8)
local sentBefore = Utility.Sent or 0
local invokesBefore = M.invokes or 0
local okBuy, whyBuy = Utility.Fire(Utility.BuyCommand("Haki", "Buso"))
check("BuyHaki Buso is sent as a remote call", okBuy == true and (M.invokes or 0) > invokesBefore,
	tostring(whyBuy))
check("buy counter moves", (Utility.Sent or 0) == sentBefore + 1)
local okStyle = Utility.Fire(Utility.BuyCommand("Style", "Godhuman"))
check("style purchase is sent", okStyle == true)
check("unknown style returns no command", Utility.BuyCommand("Style", "Nope") == nil)
check("firing an empty command fails cleanly", Utility.Fire(nil) == false)

-- money floor: the loop must not buy below it
do
	local savedMoney = Tool.FarmKit.Money
	Tool.FarmKit.Money = function() return 1000 end
	Settings.BuyHaki = "Buso"
	Settings.BuyMoneyFloor = 500000
	-- a queued purchase from the previous check may still be in flight: let it land first
	for _ = 1, 4 do M.advance(0.5) end
	local before = Utility.Sent or 0
	for _ = 1, 40 do M.advance(0.5) end
	check("money floor blocks the purchase", (Utility.Sent or 0) == before,
		tostring(Utility.Sent) .. " vs " .. tostring(before))
	Settings.BuyMoneyFloor = 0
	for _ = 1, 40 do M.advance(0.5) end
	check("with no floor the purchase goes through", (Utility.Sent or 0) > before,
		tostring(Utility.Sent) .. " vs " .. tostring(before))
	Settings.BuyHaki = "Off"
	Settings.BuyMoneyFloor = 500000
	Tool.FarmKit.Money = savedMoney
end

--// ---- Auto Saber -------------------------------------------------------------------
Settings.Paused = false
Settings.AutoSaber = true
Settings.SaberIsland = "Nowhere-Island"
Settings.SaberNpc = "Saber Expert"
for _ = 1, 20 do M.advance(0.5) end
check("Saber machine reports why it cannot travel", type(Utility.Last) == "string"
	and string.find(Utility.Last, "island not found", 1, true) ~= nil, tostring(Utility.Last))
check("Saber machine reports the island it looked for", string.find(tostring(Utility.Last), "Nowhere-Island", 1, true) ~= nil,
	tostring(Utility.Last))
-- reward detection stops the machine
do
	local savedHas = Utility.HasTool
	Utility.HasTool = function(name) return string.find(string.lower(tostring(name)), "saber", 1, true) ~= nil end
	for _ = 1, 20 do M.advance(0.5) end
	check("Saber machine stops when a Saber is owned", Settings.AutoSaber == false)
	Utility.HasTool = savedHas
end
Settings.AutoSaber = false
Settings.SaberIsland = "Jungle"

--// ---- race machine -------------------------------------------------------------------
Settings.RaceTarget = "Off"
check("race step is nil with no target", Utility.RaceStep() == nil)
Settings.RaceTarget = "V2"
local step, index, total = Utility.RaceStep()
check("race checklist loads for V2", step ~= nil and index == 1 and total == 4,
	tostring(index) .. "/" .. tostring(total))
Settings.RaceStep = 1
local okNext, nextStep = Utility.RaceNext()
check("Next Step advances the checklist", okNext == true and Settings.RaceStep == 2, tostring(nextStep))
Settings.RaceStep = 4
Utility.RaceNext()
check("checklist wraps back to the first step", Settings.RaceStep == 1, tostring(Settings.RaceStep))
Settings.RaceStep = 1
check("V3 and V4 have their own lists", #Utility.RaceSteps.V3 == 5 and #Utility.RaceSteps.V4 == 4)

Settings.RaceRunning = true
Settings.RaceIsland = ""
Settings.RaceNpc = ""
for _ = 1, 20 do M.advance(0.5) end
check("race machine asks for an island or npc first",
	string.find(tostring(Utility.Last), "set the race island", 1, true) ~= nil, tostring(Utility.Last))
Settings.RaceRunning = false
Settings.RaceTarget = "Off"

--// ---- Saber checklist steps ---------------------------------------------------------
do
	Utility.Reset("Saber")
	local step, index, total = Utility.Current("Saber")
	check("Saber checklist starts at travel", step ~= nil and index == 1 and total == 4,
		tostring(index) .. "/" .. tostring(total))
	check("Saber step 1 names the island action", step and step.auto == "island", step and tostring(step.auto))
	Utility.Advance("Saber")
	local step2, index2 = Utility.Current("Saber")
	check("Saber step advances to the NPC", step2 ~= nil and index2 == 2 and step2.auto == "npc")
	Utility.Progress.Saber = 4
	Utility.Advance("Saber")
	check("Saber checklist wraps", Utility.Current("Saber") == nil or Utility.Progress.Saber == 1,
		tostring(Utility.Progress.Saber))
	Utility.Reset("Saber")
end

--// ---- Sea lairs ------------------------------------------------------------------------
local lairCtl = { "🌊 Lair Target", "🌊 Auto Sea Lair", "🌊 Lair Radius", "🌊 Lair Height",
	"🌊 Lair Respawn Wait", "🌊 Go To Lair Now" }
local lairMissing = {}
for _, name in ipairs(lairCtl) do
	if not rowNamed(name) then table.insert(lairMissing, name) end
end
check("all six Sea Lair controls are on the Main tab", #lairMissing == 0, table.concat(lairMissing, ", "))

local lairCount = 0
for _ in pairs(Tool.Lair.Targets) do lairCount = lairCount + 1 end
check("seven lairs are defined", lairCount == 7, tostring(lairCount))
check("lair lookup works", Tool.Lair.Get("Hydra Island") ~= nil and Tool.Lair.Get("Hydra Island").mob == "hydra")
check("unknown lair returns nil", Tool.Lair.Get("Atlantis") == nil)

Settings.LairAuto = true
Settings.LairTarget = "Off"
for _ = 1, 6 do M.advance(0.5) end
check("lair loop idles with no target", Tool.Lair.State == "off" or Tool.Lair.State == "unknown lair",
	tostring(Tool.Lair.State))
Settings.LairTarget = "Atlantis"
for _ = 1, 6 do M.advance(0.5) end
check("lair loop rejects an unknown target", Tool.Lair.State == "unknown lair", tostring(Tool.Lair.State))
Settings.LairTarget = "Hydra Island"
Settings.KillAura = false
for _ = 1, 8 do M.advance(0.5) end
check("lair loop reports a state for a real lair", type(Tool.Lair.State) == "string"
	and Tool.Lair.State ~= "unknown lair", tostring(Tool.Lair.State))
check("lair loop never leaves the aura off once it has a target",
	Settings.KillAura == true or Tool.Lair.State ~= "fighting hydra", tostring(Tool.Lair.State))
check("no MoveTo error from Go Now", (function()
	local ok, reason = Tool.Lair.GoNow()
	return type(ok) == "boolean" and reason ~= nil
end)())
Settings.LairAuto = false
Settings.LairTarget = "Off"

--// ---- the two machines are supervised ------------------------------------------------
check("no runtime errors in the utility suite", #M.scriptErrors == 0, tostring(M.scriptErrors[1]))
print(string.format("  %d checks, %d failed", checks, fails))
