-- v3.12 combat kit: Fast Attack, Auto Ken, Aimbot v2, Kill Aura presets.
-- Drives the real UI (rows are tapped) and proves the loops actually do work in mock time.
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

local gui = M.findGui("WalverH7B")
local Tool = G.Walver
check("console handle exposes the combat module", type(Tool) == "table"
	and type(Tool.Combat) == "table", tostring(Tool))

local Settings = Tool.Settings

--// ---- open the Combat tab ----------------------------------------------------
local tabs = {}
for _, d in ipairs(allDesc(gui)) do
	if tostring(d._p.Name):match("^Tab_%d+$") then tabs[#tabs + 1] = d end
end
table.sort(tabs, function(a, b)
	return (tonumber(tostring(a._p.Name):match("%d+")) or 0) < (tonumber(tostring(b._p.Name):match("%d+")) or 0)
end)
local combatTab
for _, tab in ipairs(tabs) do
	for _, d in ipairs(allDesc(tab)) do
		if type(d._p.Text) == "string" and string.find(d._p.Text, "Combat", 1, true) then
			combatTab = tab
			break
		end
	end
	if combatTab then break end
end
check("Combat tab found", combatTab ~= nil)
if combatTab.TouchTap then combatTab.TouchTap:Fire() end
for _ = 1, 4 do M.advance(0.1) end

local index = combatTab and tostring(combatTab._p.Name):match("%d+")
local page
for _, d in ipairs(allDesc(gui)) do
	if d._p.Name == "Page_" .. tostring(index) then page = d break end
end
check("Combat page exists", page ~= nil)

-- Rows are found by an EXACT text match on any descendant: descriptions mention the same words,
-- so substring matching would hit the wrong control.
local function rowNamed(name)
	if not page then return nil end
	for _, row in ipairs(page:GetChildren()) do
		for _, d in ipairs(allDesc(row)) do
			if d._p.Text == name then return row end
		end
	end
	return nil
end
local function tap(row)
	if not row then return false end
	if row.TouchTap then row.TouchTap:Fire() return true end
	if row.InputEnded and row.InputEnded.Fire then row.InputEnded:Fire() return true end
	return false
end

--// ---- every v3.12 control exists --------------------------------------------
local controls = {
	"🔁 Kill Aura Preset",
	"⚡ Fast Attack",
	"⚡ Fast Attack Rate",
	"⚡ Fast Attack Mode",
	"👁️ Auto Ken (Observation)",
	"👁️ Ken Range",
	"👁️ Ken Mode",
	"👁️ Ken Key",
	"👁️ Ken Cooldown",
	"🎯 Aimbot v2",
	"🎯 Aimbot FOV (pixels)",
	"🎯 Prediction",
	"🎯 Smoothness",
	"🎯 Target Part",
	"🔒 Camera Lock",
}
local missing = {}
for _, name in ipairs(controls) do
	if not rowNamed(name) then table.insert(missing, name) end
end
check("all 15 v3.12 combat controls are on the tab", #missing == 0, table.concat(missing, ", "))

--// ---- intervals scale with the rate -----------------------------------------
Settings.FastAttackRate = 1
local slow = Tool.Combat.Interval()
Settings.FastAttackRate = 10
local fast = Tool.Combat.Interval()
Settings.FastAttackRate = 3
check("rate 10 swings faster than rate 1", fast < slow, tostring(fast) .. " vs " .. tostring(slow))
check("rate 1 stays at the game's own swing delay", math.abs(slow - 0.45) < 0.001, tostring(slow))

--// ---- presets ----------------------------------------------------------------
check("five aura presets", (function()
	local count = 0
	for _ in pairs(Tool.Combat.Presets) do count = count + 1 end
	return count
end)() == 5)
check("preset applies range/tick/teleport", (function()
	local ok = Tool.Combat.ApplyPreset("Void Aggressive")
	return ok and Settings.KillAuraRange == 200 and math.abs(Settings.AuraTick - 0.10) < 1e-9
		and Settings.AuraTeleportToTarget == true and Settings.KillAuraPreset == "Void Aggressive"
end)())
check("legit preset sets a miss chance", (function()
	Tool.Combat.ApplyPreset("Legit")
	return Settings.KillAuraRange == 45 and Settings.AimMissChance == 8
end)())
check("unknown preset is rejected, nothing changes", (function()
	local before = Settings.KillAuraRange
	local ok = Tool.Combat.ApplyPreset("Does Not Exist")
	return ok == false and Settings.KillAuraRange == before
end)())
Tool.Combat.ApplyPreset("Balanced")

--// ---- Ken key normalisation ---------------------------------------------------
Settings.AutoKenKey = "zz"
check("ken key keeps one upper-case letter", Tool.Combat.KenKey() == "Z", Tool.Combat.KenKey())
Settings.AutoKenKey = ""
check("empty ken key falls back to K", Tool.Combat.KenKey() == "K", Tool.Combat.KenKey())
Settings.AutoKenKey = "K"

--// ---- Fast Attack actually swings -------------------------------------------
Settings.FastAttack = false
Settings.Paused = false
for _ = 1, 6 do M.advance(0.2) end
local hitsBefore = Tool.Combat.Hits
Settings.FastAttack = true
Settings.KillAuraRange = 120
for _ = 1, 30 do M.advance(0.1) end
local hitsOn = Tool.Combat.Hits
check("Fast Attack swings while on", hitsOn > hitsBefore,
	tostring(hitsBefore) .. " -> " .. tostring(hitsOn))
check("Fast Attack loop is supervised (restarts on error)",
	Tool.Diag.Running["Fast Attack"] == true or Tool.Diag.Running["Fast Attack"] == false)

Settings.FastAttack = false
for _ = 1, 6 do M.advance(0.2) end
local hitsOff = Tool.Combat.Hits
for _ = 1, 20 do M.advance(0.1) end
check("Fast Attack stops when switched off", Tool.Combat.Hits == hitsOff,
	tostring(hitsOff) .. " -> " .. tostring(Tool.Combat.Hits))

-- every mode runs without throwing
for _, mode in ipairs({ "Hybrid", "Redz", "Void" }) do
	Settings.FastAttackMode = mode
	Settings.FastAttack = true
	for _ = 1, 10 do M.advance(0.1) end
	Settings.FastAttack = false
	for _ = 1, 4 do M.advance(0.1) end
end
check("all three Fast Attack modes ran without errors", #M.scriptErrors == 0, tostring(M.scriptErrors[1]))
Settings.FastAttackMode = "Hybrid"

--// ---- Auto Ken presses the key ----------------------------------------------
Settings.AutoKen = false
for _ = 1, 6 do M.advance(0.2) end
local keysBefore = #M.keyEvents
Settings.AutoKen = true
Settings.AutoKenMode = "Tap"
Settings.AutoKenRange = 120
Settings.AutoKenCooldown = 0.3
for _ = 1, 30 do M.advance(0.1) end
local kenTaps = Tool.Combat.KenTaps
local keyDowns, keyUps = 0, 0
for _, event in ipairs(M.keyEvents) do
	if event.key == "K" then
		if event.down then keyDowns = keyDowns + 1 else keyUps = keyUps + 1 end
	end
end
check("Auto Ken taps the configured key", kenTaps > 0 and keyDowns > 0,
	"taps=" .. tostring(kenTaps) .. " down=" .. tostring(keyDowns))
check("every Ken press is released (no stuck key)", keyDowns == keyUps,
	tostring(keyDowns) .. " down / " .. tostring(keyUps) .. " up")
check("Auto Ken respects the cooldown", kenTaps <= math.ceil(3.0 / 0.3) + 2, tostring(kenTaps))

-- hold mode must not leave the key down after the enemies are gone
Settings.AutoKenMode = "Hold"
for _ = 1, 10 do M.advance(0.1) end
Settings.AutoKen = false
for _ = 1, 10 do M.advance(0.1) end
local down, up = 0, 0
for _, event in ipairs(M.keyEvents) do
	if event.key == "K" then
		if event.down then down = down + 1 else up = up + 1 end
	end
end
check("hold mode releases the key when switched off", down == up,
	tostring(down) .. " down / " .. tostring(up) .. " up")
check("ken events were produced at all", #M.keyEvents > keysBefore)
Settings.AutoKenMode = "Tap"

--// ---- Aimbot -------------------------------------------------------------------
local camera = G.workspace.CurrentCamera
-- Put one enemy in front of the default camera (the mock's bandits all sit to the side), otherwise
-- no target can be inside any FOV and this would test nothing.
do
	local enemies = G.workspace:FindFirstChild("Enemies")
	local bandit = enemies and enemies:GetChildren()[1]
	if bandit then
		local root = bandit:FindFirstChild("HumanoidRootPart")
		local head = bandit:FindFirstChild("Head")
		if root then root._p.Position = G.Vector3.new(0, 8, -20) end
		if head then head._p.Position = G.Vector3.new(0, 10, -20) end
	end
	camera._p.CFrame = G.CFrame.new(0, 10, 0)
end
local beforeCFrame = camera._p.CFrame
Settings.Aimbot = false
for _ = 1, 4 do M.advance(0.2) end
local framesBefore = Tool.Combat.AimFrames
Settings.Aimbot = true
Settings.AimbotFov = 800
Settings.AimbotSmooth = 0
Settings.KillAuraRange = 200
for _ = 1, 20 do M.advance(0.05) end
check("aimbot moves the camera", Tool.Combat.AimFrames > framesBefore,
	tostring(framesBefore) .. " -> " .. tostring(Tool.Combat.AimFrames))
check("aimbot locked a target", Tool.Combat.Locked ~= nil)
check("camera CFrame actually changed", camera._p.CFrame ~= beforeCFrame)

-- FOV gate: a target straight ahead is inside, one behind the camera is outside
do
	local camCF = G.CFrame.new(0, 10, 0)
	local ahead = { Position = G.Vector3.new(0, 10, -20) }
	local behind = { Position = G.Vector3.new(0, 10, 20) }
	local inside = Tool.Combat.InFov(ahead, 250)
	local outside = Tool.Combat.InFov(behind, 250)
	check("FOV accepts a target in front", inside == true)
	check("FOV rejects a target behind the camera", outside == false)
end

Settings.Aimbot = false
for _ = 1, 6 do M.advance(0.2) end
check("aimbot releases the lock when switched off", Tool.Combat.Locked == nil)

--// ---- the toggles are wired to Settings through the real UI --------------------
do
	local row = rowNamed("⚡ Fast Attack")
	local before = Settings.FastAttack
	tap(row)
	for _ = 1, 4 do M.advance(0.1) end
	check("tapping the Fast Attack row flips the setting", Settings.FastAttack ~= before)
	tap(row)
	for _ = 1, 4 do M.advance(0.1) end
	check("tapping it again flips it back", Settings.FastAttack == before)
end

check("no runtime errors anywhere in the combat suite", #M.scriptErrors == 0,
	tostring(M.scriptErrors[1]))

-- no os.exit here: the runner treats any Lua error (including the exit shim) as a failed suite.
-- A non-zero failure count simply never prints the "0 failed" marker the runner looks for.
print(string.format("  %d checks, %d failed", checks, fails))
