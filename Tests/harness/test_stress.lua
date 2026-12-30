-- Stress: everything ON at once for two minutes of mock time.
-- This is the regression test for "when I run the script the game gets stuck": the loops must stay
-- bounded (shared scan cache, bounded purge) and nothing may throw while all features are armed.
local M = dofile((os.getenv("HARNESS_DIR") or "Tests/harness") .. "/mock.lua")
local G = _G
local ROOT = (os.getenv("HUB_ROOT") or "./") .. "/"
local fetcher = { get = function(path)
	path = tostring(path):gsub("^%{Repository}", "")
	local f = io.open(ROOT .. path, "rb"); if not f then return nil end
	local s = f:read("*a"); f:close(); return s
end }
M.httpGet = function(url)
	if tostring(url):find("servers/Public", 1, true) then return "{\"data\":[]}" end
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

local Tool = G.Walver
check("hub booted", type(Tool) == "table")
local Settings = Tool.Settings

--// ---- arm everything -----------------------------------------------------------
Settings.Paused = false
Settings.KillAura = true
Settings.AutoClick = true
Settings.UseSkills = true
Settings.FastAttack = true
Settings.FastAttackRate = 10
Settings.FastAttackMode = "Hybrid"
Settings.AutoKen = true
Settings.Aimbot = true
Settings.AimbotFov = 800
Settings.AimbotLock = true
Settings.AutoFarmLevel = true
Settings.AutoCollectChest = true
Settings.AutoCollectFruit = true
Settings.BringMobs = true
Settings.AutoHover = true
Settings.Endless = true
Settings.FastLevel = true
Settings.GachaAuto = true
Settings.GachaMinMoney = 0
Settings.LairAuto = true
Settings.LairTarget = "Hydra Island"
Settings.AutoSaber = true
Settings.RaceTarget = "V2"
Settings.RaceRunning = true
Settings.RaceIsland = "Jungle"
Settings.RaceNpc = "Saber Expert"
Settings.PurgeEffects = true
Settings.BlackScreen = true
Settings.ESPPlayers = true
Settings.AutoBuso = true
Settings.BuyHaki = "Buso"
Settings.BuyStyle = "Superhuman"
Settings.BuyMoneyFloor = 0
Settings.StorageAuto = true
Settings.ConfigAutoSave = false

local scansBefore = Tool.Combat.Scan.Scans or 0
local purgeBefore = Tool.FarmKit.Purge.Seen or 0
local errorsBefore = #M.scriptErrors

--// ---- two minutes of mock time ---------------------------------------------------
for _ = 1, 480 do M.advance(0.25) end

check("no script errors with every feature on", #M.scriptErrors == errorsBefore,
	tostring(M.scriptErrors[errorsBefore + 1]))
check("no recorded loop failure exploded", (function()
	local count = 0
	if Tool.Diag and Tool.Diag.Errors then
		for _ in pairs(Tool.Diag.Errors) do count = count + 1 end
	end
	return count < 12
end)(), "diag errors")

--// ---- bounded work ----------------------------------------------------------------
local scans = (Tool.Combat.Scan.Scans or 0) - scansBefore
check("target scans stay cached (not one per frame)", scans > 0 and scans < 700, tostring(scans))
local purge = (Tool.FarmKit.Purge.Seen or 0) - purgeBefore
check("effect purge stays bounded per pass", purge < 20000, tostring(purge))

-- a ten second window with the aimbot running must not scan every tick
local before = Tool.Combat.Scan.Scans or 0
for _ = 1, 40 do M.advance(0.25) end
local window = (Tool.Combat.Scan.Scans or 0) - before
check("aimbot does not rescan 40x in ten seconds", window < 60, tostring(window))

--// ---- the loops are all still alive ------------------------------------------------
local names = { "Kill Aura", "Fast Attack", "Auto Ken", "Aimbot", "Fast Level", "Endless",
	"Auto Gacha", "Sea Lair", "Auto Saber", "Race machine", "Perf guard" }
local missing = {}
for _, name in ipairs(names) do
	if Tool.Diag.Running[name] == nil then table.insert(missing, name) end
end
check("every v3.12-v3.15 loop is registered and supervised", #missing == 0, table.concat(missing, ", "))

--// ---- panic switch still works ------------------------------------------------------
Settings.Paused = true
for _ = 1, 20 do M.advance(0.5) end
local pausedScans = Tool.Combat.Scan.Scans or 0
for _ = 1, 20 do M.advance(0.5) end
check("pause stops the work (no new scans)", (Tool.Combat.Scan.Scans or 0) == pausedScans,
	tostring(Tool.Combat.Scan.Scans) .. " vs " .. tostring(pausedScans))
Settings.Paused = false

--// ---- the guard sheds load instead of freezing -------------------------------------
do
	Settings.Aimbot = true
	Settings.FastAttack = true
	Settings.PurgeEffects = true
	Settings.LairAuto = true
	Settings.AutoSaber = true
	Settings.RaceRunning = true
	local off = Tool.Perf.Shed()
	check("guard switches the expensive features off", #off >= 4, table.concat(off, ","))
	check("shed features are really off", Settings.Aimbot == false and Settings.FastAttack == false
		and Settings.PurgeEffects == false and Settings.LairAuto == false)
	check("shed features are remembered to be re-enabled by you", #off == 6, table.concat(off, ","))
end

-- Fast Attack cannot be driven below the safety floor
do
	Settings.FastAttackRate = 10
	Tool.Perf.Low = false
	local normal = Tool.Combat.Interval()
	Tool.Perf.Low = true
	local guarded = Tool.Combat.Interval()
	Tool.Perf.Low = false
	check("fast attack has a hard floor (never faster than 0.07s)", normal >= 0.07, tostring(normal))
	check("a struggling client gets double the interval", guarded >= normal * 1.9,
		tostring(normal) .. " -> " .. tostring(guarded))
end

check("still no script errors after the whole run", #M.scriptErrors == errorsBefore,
	tostring(M.scriptErrors[errorsBefore + 1]))
print(string.format("  %d checks, %d failed", checks, fails))
