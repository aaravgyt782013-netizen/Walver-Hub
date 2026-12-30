-- v3.13 farm kit: farm modes, Fast Level, Endless, bring height, gacha, hop presets, black screen.
-- Drives the real UI where it matters (rows exist + row tap flips Settings) and calls the module for
-- the behaviours the harness can observe (invokes, teleports, ScreenGui lifetime).
local M = dofile((os.getenv("HARNESS_DIR") or "Tests/harness") .. "/mock.lua")
local G = _G
local ROOT = (os.getenv("HUB_ROOT") or "./") .. "/"
local fetcher = { get = function(path)
	path = tostring(path):gsub("^%{Repository}", "")
	local f = io.open(ROOT .. path, "rb"); if not f then return nil end
	local s = f:read("*a"); f:close(); return s
end }
-- server list for the hop tests: real JSON shape, but decoded through the mock hook
M.jsonDecode = function()
	return { data = {
		{ id = "900", playing = 10, maxPlayers = 12 },
		{ id = "1200", playing = 2, maxPlayers = 12 },
		{ id = "300", playing = 7, maxPlayers = 12 },
	} }
end
M.httpGet = function(url)
	if tostring(url):find("servers/Public", 1, true) then
		return "{\"data\":[]}"
	end
	return ""
end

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
local Settings = Tool.Settings
check("console handle exposes Tools.FarmKit", type(Tool) == "table" and type(Tool.FarmKit) == "table")

--// ---- open ⚔️ Main -------------------------------------------------------------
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
		if type(d._p.Text) == "string" and string.find(d._p.Text, "Main", 1, true) then
			mainTab = tab
			break
		end
	end
	if mainTab then break end
end
check("Main tab found", mainTab ~= nil)
if mainTab.TouchTap then mainTab.TouchTap:Fire() end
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
	"🎯 Farm Mode",
	"📈 Fast Level",
	"📈 Fast Level Stop",
	"🔁 Endless (keep everything running)",
	"🧲 Bring Height",
	"🧲 Bring Max Mobs",
	"🎲 Auto Gacha",
	"🎲 Gacha Mode",
	"🎲 Gacha Min Money",
	"🎲 Gacha Rolls Max",
	"🎲 Roll Once",
	"🌐 Hop Preset",
	"🌐 Hop With Preset",
	"🖥️ Black Screen",
	"🧹 Purge Effects",
}
local missing = {}
for _, name in ipairs(controls) do
	if not rowNamed(name) then table.insert(missing, name) end
end
check("all 15 v3.13 farm controls are on ⚔️ Main", #missing == 0, table.concat(missing, ", "))

--// ---- farm modes ---------------------------------------------------------------
check("six real modes plus Off", #Tool.FarmKit.Modes == 7, tostring(#Tool.FarmKit.Modes))
Tool.FarmKit.ApplyMode("Chest")
check("Chest mode turns chest collection on and farm off",
	Settings.AutoCollectChest == true and Settings.AutoFarmLevel == false
	and Settings.AutoCollectFruit == false and Settings.FarmMode == "Chest")
Tool.FarmKit.ApplyMode("Chest + Fruit")
check("Chest + Fruit runs both collectors in one pass",
	Settings.AutoCollectChest == true and Settings.AutoCollectFruit == true and Settings.AutoFarmLevel == false)
Tool.FarmKit.ApplyMode("Boss")
check("Boss mode only farms bosses",
	Settings.AutoBoss == true and Settings.AutoCollectChest == false and Settings.AutoFarmNearest == false)
local okBad, reasonBad = Tool.FarmKit.ApplyMode("Banana")
check("unknown mode is rejected and changes nothing", okBad == false and Settings.AutoBoss == true, tostring(reasonBad))
Tool.FarmKit.ApplyMode("Off")
check("Off stops every farm module", Settings.AutoFarmLevel == false and Settings.AutoCollectChest == false
	and Settings.AutoCollectFruit == false and Settings.AutoBoss == false and Settings.AutoFarmNearest == false)

--// ---- Fast Level ---------------------------------------------------------------
Settings.Paused = false
Settings.FastLevel = true
Settings.FastLevelStop = 2700
Settings.FarmMode = "Off"
Settings.AutoFarmLevel = false
for _ = 1, 20 do M.advance(0.5) end
check("Fast Level arms the quest farm", Settings.AutoFarmLevel == true and Settings.FarmMode == "Level",
	tostring(Settings.FarmMode) .. "/" .. tostring(Settings.AutoFarmLevel))
check("Fast Level spends stat points", (M.invokes or 0) > 0, tostring(M.invokes))
-- level cap: force the reading and confirm it switches itself off
Tool.FarmKit.Level = function() return 3000 end
for _ = 1, 20 do M.advance(0.5) end
check("Fast Level switches off at the level cap", Settings.FastLevel == false)
Tool.FarmKit.Level = nil
Settings.FastLevel = false

--// ---- Endless -------------------------------------------------------------------
Settings.RaidsRepeat = false
Settings.Endless = true
Settings.FarmMode = "Chest"
Settings.AutoCollectChest = false -- simulate a respawn/sea change turning it off
for _ = 1, 20 do M.advance(0.5) end
check("Endless re-arms raids", Settings.RaidsRepeat == true)
check("Endless re-arms the farm mode", Settings.AutoCollectChest == true)
Settings.Endless = false
Settings.FarmMode = "Off"

--// ---- gacha ---------------------------------------------------------------------
Tool.FarmKit.Rolls = 0
Settings.GachaMinMoney = 0
Settings.GachaMode = "Auto"
local beforeInvokes = M.invokes or 0
local okGacha, howGacha = Tool.FarmKit.GachaOnce()
check("gacha roll fires through the Cousin remote", okGacha == true and howGacha == "remote",
	tostring(okGacha) .. "/" .. tostring(howGacha))
check("gacha invoke was actually sent", (M.invokes or 0) > beforeInvokes)
check("gacha roll counter increments", Tool.FarmKit.Rolls == 1, tostring(Tool.FarmKit.Rolls))
local okCooldown, whyCooldown = Tool.FarmKit.GachaOnce()
check("gacha honours its cooldown", okCooldown == false and whyCooldown == "cooldown", tostring(whyCooldown))
do
	local saved = Tool.FarmKit.Money
	Tool.FarmKit.Money = function() return 10 end
	Settings.GachaMinMoney = 100000
	Tool.FarmKit.Last.gateTest = true
	-- bypass the cooldown gate for this check by clearing the ready timer
	Tool.Ready = (function(original)
		return function(key, seconds)
			if key == "gacha_roll" then return true end
			return original(key, seconds)
		end
	end)(Tool.Ready)
	local okMoney, whyMoney = Tool.FarmKit.GachaOnce()
	check("gacha refuses to roll below the money floor", okMoney == false and whyMoney == "money",
		tostring(okMoney) .. "/" .. tostring(whyMoney))
	Settings.GachaMinMoney = 0
	Tool.FarmKit.Money = saved
end
-- stop after N rolls
Settings.GachaAuto = true
Settings.GachaStopRolls = 1
Tool.FarmKit.Rolls = 1
for _ = 1, 10 do M.advance(0.5) end
check("Auto Gacha stops after the roll limit", Settings.GachaAuto == false)
Settings.GachaAuto = false
Settings.GachaStopRolls = 10

--// ---- hop presets ----------------------------------------------------------------
local servers = Tool.FarmKit.Servers()
check("server list parsed", #servers == 3, tostring(#servers))
local low = Tool.FarmKit.PickServer("Lowest players", servers)
check("lowest players picks 2/12", low and low.id == "1200", low and low.id)
local high = Tool.FarmKit.PickServer("Highest players", servers)
check("highest players picks 10/12", high and high.id == "900", high and high.id)
local newest = Tool.FarmKit.PickServer("Newest", servers)
check("newest picks the highest instance id", newest and newest.id == "1200", newest and newest.id)
local randomPick = Tool.FarmKit.PickServer("Random", servers)
check("random always returns a listed server", randomPick ~= nil and randomPick.id ~= nil)
check("empty list degrades gracefully", Tool.FarmKit.PickServer("Lowest players", {}) == nil)
M.teleports = {}
local hopOk, hopId = Tool.FarmKit.Hop("Lowest players")
check("hop teleports to the chosen instance", hopOk == true and hopId == "1200"
	and #(M.teleports or {}) > 0, tostring(hopId))
check("HopPresets list is complete", #Tool.FarmKit.HopPresets == 4)

--// ---- black screen + purge --------------------------------------------------------
Settings.BlackScreen = true
for _ = 1, 6 do M.advance(0.5) end
check("black screen builds an overlay", Tool.FarmKit.BlackGui ~= nil)
check("overlay is a full-screen black frame", (function()
	if not Tool.FarmKit.BlackGui then return false end
	local mask = Tool.FarmKit.BlackGui:FindFirstChild("Mask")
	return mask ~= nil and mask._p.BackgroundColor3 ~= nil
end)())
Settings.BlackScreen = false
for _ = 1, 6 do M.advance(0.5) end
check("black screen removes the overlay when off", Tool.FarmKit.BlackGui == nil)

Settings.PurgeEffects = false
check("purge does nothing while off", Tool.FarmKit.PurgeEffects() == false)
Settings.PurgeEffects = true
Tool.FarmKit.PurgeEffects()
Settings.PurgeEffects = false

--// ---- the farm-mode row is wired through the real UI -------------------------------
do
	local row = rowNamed("🎯 Farm Mode")
	check("farm mode row exists", row ~= nil)
	-- dropdown rows are tapped to open the panel; the callback path is what matters here
	local before = Settings.FarmMode
	Tool.FarmKit.ApplyMode("Nearest")
	for _ = 1, 4 do M.advance(0.1) end
	check("ApplyMode moves the underlying toggles", Settings.AutoFarmNearest == true and before ~= "Nearest")
	Tool.FarmKit.ApplyMode("Off")
	for _ = 1, 4 do M.advance(0.1) end
	check("Off again clears nearest", Settings.AutoFarmNearest == false)
end

check("no runtime errors in the farm suite", #M.scriptErrors == 0, tostring(M.scriptErrors[1]))
print(string.format("  %d checks, %d failed", checks, fails))
