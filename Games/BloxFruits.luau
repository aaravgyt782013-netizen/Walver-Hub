--// ============================================================================
--//  WALVER HUB  |  BLOX FRUITS  |  v2.2
--//  Standalone hub for Delta / any executor with HttpGet + loadstring.
--//  Loaded by main.luau, which passes: (fetcher, Settings)
--//  The loader auto-updates: it always fetches the latest version through
--//  the website (https://walver-hub.vercel.app) with GitHub as fallback.
--// ----------------------------------------------------------------------------
--//  Tabs: ⭐ Info | ⚔️ Main | 💥 Combat | 💀 Boss | 🏃 Player | 👁️ ESP
--//        🍒 Fruit | 🗺️ Teleport | 🛒 Shop | 🔧 Misc | 🛡️ Safety | ⚙️ Settings
--//  Sea-aware: only shows what works in your current sea (1 / 2 / 3).
--//  v2.2: no more frozen toggles (every loop yields), config restore fixed,
--//        Safe Mode + random breaks, stuck-target protection, new themes.
--// ============================================================================

--// [1] Bootstrap ----------------------------------------------------------------
local fetcher, LoaderSettings = ...
LoaderSettings = LoaderSettings or {}

local VERSION = "v2.3.1"
local BASE_URL = "https://raw.githubusercontent.com/aaravgyt782013-netizen/Walver-Hub/refs/heads/main/"
local REPO_PREFIX = "{Repository}"

local function HttpGet(path)
	if fetcher and type(fetcher.get) == "function" then
		local ok, res = pcall(fetcher.get, REPO_PREFIX .. path)
		if ok and res then
			return res
		end
	end
	local ok, res = pcall(function()
		return game:HttpGet(BASE_URL .. path)
	end)
	if ok then
		return res
	end
	return nil
end

local function LoadLua(path)
	local chunk = nil
	if fetcher and type(fetcher.load) == "function" then
		local ok, res = pcall(fetcher.load, REPO_PREFIX .. path)
		if ok then
			chunk = res
		end
	end
	if type(chunk) ~= "function" then
		local src = HttpGet(path)
		if not src then
			warn("[Walver Hub] Cannot download " .. path)
			return nil
		end
		local err = nil
		chunk, err = loadstring(src)
		if type(chunk) ~= "function" then
			warn("[Walver Hub] Syntax error in " .. path .. ": " .. tostring(err))
			return nil
		end
	end
	local ok, res = pcall(chunk)
	if ok then
		return res
	end
	warn("[Walver Hub] Error running " .. path .. ": " .. tostring(res))
	return nil
end

--// [2] Services ----------------------------------------------------------------
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local TeleportService = game:GetService("TeleportService")
local HttpService = game:GetService("HttpService")
local Lighting = game:GetService("Lighting")
local VirtualInputManager = nil
pcall(function()
	VirtualInputManager = game:GetService("VirtualInputManager")
end)

local Player = Players.LocalPlayer
local Remotes = ReplicatedStorage:WaitForChild("Remotes", 15)
local CommF_ = Remotes and Remotes:FindFirstChild("CommF_")

local function GetExecutorName()
	local ok, name = pcall(function()
		return (identifyexecutor and identifyexecutor() or "Unknown")
	end)
	if ok and type(name) == "string" then
		return name
	end
	return "Unknown"
end

--// [3] Session (re-executing stops the old loops) ------------------------------
local Gen = (getgenv or getrenv or getfenv)()
local Session = (Gen.WalverHubSession or 0) + 1
Gen.WalverHubSession = Session

local function Alive()
	return Gen.WalverHubSession == Session
end

--// [4] Live status + info state ------------------------------------------------
local StartTick = tick()

local HubStatus = "🌙 Starting up..."
local HubStatusTime = tick()

-- Diagnostics: recent errors and which loops are alive. Shown in the Info tab.
local Diag = { Errors = {}, Running = {}, Insure = { Missing = {}, Misses = {}, Status = {}, Notified = {}, Recovering = false, CheckSeconds = 3, MissesToLoss = 3 }, Attacks = { ok = 0, fail = 0, last = "none", lastAt = 0 } }
local function RecordError(source, err)
	table.insert(Diag.Errors, 1, { source = source, text = tostring(err), at = tick() })
	while #Diag.Errors > 8 do
		table.remove(Diag.Errors)
	end
end

local function SetStatus(text)
	HubStatus = text
	HubStatusTime = tick()
end

local HubInfo = {
	FPS = 0,
	Ping = 0,
	MaxPlayers = 12,
	Executor = GetExecutorName(),
}

-- FPS counter
task.spawn(function()
	local frames = 0
	local last = tick()
	while Alive() do
		RunService.RenderStepped:Wait()
		frames = frames + 1
		if tick() - last >= 1 then
			HubInfo.FPS = frames
			frames = 0
			last = tick()
		end
	end
end)

-- Ping + max players
task.spawn(function()
	while Alive() do
		pcall(function()
			HubInfo.Ping = math.floor(Player:GetNetworkPing() * 1000)
		end)
		task.wait(2)
	end
end)
task.spawn(function()
	while Alive() and HubInfo.MaxPlayers == 12 do
		pcall(function()
			local data = HttpService:JSONDecode(game:HttpGet("https://games.roblox.com/v1/games/" .. tostring(game.PlaceId)))
			if type(data) == "table" and data.maxPlayers then
				HubInfo.MaxPlayers = data.maxPlayers
			end
		end)
		task.wait(10)
	end
end)

--// [5] Settings ----------------------------------------------------------------
local Settings = {
	-- Farming
	AutoFarmLevel = false,
	AutoFarmNearest = false,
	AutoBoss = false,
	BossName = "None",
	AutoElite = false,
	AutoSeaBeast = false,
	SeaBeastFilter = "",
	SeaBeastHeight = 40,
	SeaBeastFightLimit = 240,
	AutoSeaEvent = false,
	SeaEventNames = "Shark, Piranha, Terror Shark, Fish Crew, Ghost Ship",
	AutoKillMob = false,
	KillMobName = "",
	AutoClick = true,
	BringMobs = false,
	BringDistance = 200,
	FarmHeight = 15,
	UseSkills = false,
	SkillKeys = { Z = true, X = true, C = true, V = true, F = true },
	Weapon = "None",
	-- Combat
	KillAura = false,
	KillAuraRange = 40,
	AutoFarmPlayers = false,
	PlayerHeight = 12,
	AutoBuso = false,
	-- Stats
	StatType = "Melee",
	StatPoints = 50,
	AutoAddPoints = false,
	-- Player
	WalkSpeedOn = false,
	WalkSpeedValue = 50,
	JumpPowerOn = false,
	JumpPowerValue = 100,
	Fly = false,
	FlySpeed = 75,
	Noclip = false,
	InfiniteJump = false,
	NoStun = false,
	-- Visuals
	Fullbright = false,
	PlayerESP = false,
	EnemyESP = false,
	FruitESP = false,
	ChestESP = false,
	IslandESP = false,
	SeaBeastESP = false,
	NPCEsp = false,
	-- Collect
	AutoCollectFruit = false,
	AutoCollectChest = false,
	-- Performance
	FPSBoost = false,
	LowGraphics = false,
	-- Misc
	TweenSpeed = 350,
	AttackDelayTenths = 2,
	AntiAFK = true,
	-- Safety
	AutoLeaveOnStaff = false,
	AutoRejoinOnStaff = false,
	StaffNames = "",
	StaffUserIds = "",
	DontAttackFriends = true,
	HumanizeAttacks = true,
	AutoRejoinHours = false,
	RejoinHours = 6,
	FPSWatch = false,
	FPSLimit = 25,
	-- Boss extras
	CakeProgress = false,
	-- Anti-ban / stability (v2.2)
	SafeMode = true,
	RandomBreaks = true,
	Theme = "Nebula Violet",
	-- UI effects (v2.2.4)
	WindowAnimation = "Paint Pop",
	AnimationSpeed = 100,
	FloatingFX = true,
	ElementFX = true,
	-- Item insurance (v2.3.0)
	InsuranceOn = false,
	InsuranceItems = "",
	InsuranceMethod = "Farm Nearest Mobs",
	-- Tween system (v2.2.2)
	TweenMode = "Smooth",
	TweenThroughWalls = true,
	TweenArcHeight = 0,
	TweenSafeCap = 350,
	-- Low-HP escape (v2.2.1)
	EscapeLowHP = true,
	EscapeHPPercent = 50,
	ResumeHPPercent = 90,
	EscapeHeight = 300,
}

--// [6] Game data ---------------------------------------------------------------
local QuestsData = LoadLua("Utils/BloxFruits/GameModules/Quests.lua") or {}
local GuideData = LoadLua("Utils/BloxFruits/GameModules/GuideModule.lua") or {}

local NPCByQuest = {}
if type(GuideData) == "table" and type(GuideData.Data) == "table" and type(GuideData.Data.NPCs) == "table" then
	NPCByQuest = GuideData.Data.NPCs
end

-- Flat, level-sorted quest list: { Quest, Name(enemy), LevelReq, TaskCount }
local QuestList = {}
local ExcludedQuests = { BartiloQuest = true, CitizenQuest = true }
for questName, entries in pairs(QuestsData) do
	if type(entries) == "table" and not ExcludedQuests[questName] then
		for _, entry in ipairs(entries) do
			if type(entry) == "table" and entry.LevelReq and entry.Name then
				local taskCount = 0
				local mobName = nil
				if type(entry.Task) == "table" then
					for mob, count in pairs(entry.Task) do
						taskCount = taskCount + (tonumber(count) or 0)
						mobName = mobName or mob
					end
				end
				-- The quest's display name ("Bandits") is not always the mob's model
				-- name ("Bandit", the Task key). Farm by the mob name.
				table.insert(QuestList, {
					Quest = questName,
					QuestNum = tonumber(string.match(questName, "(%d+)$")) or 1,
					Name = entry.Name,
					Mob = mobName or entry.Name,
					LevelReq = entry.LevelReq,
					TaskCount = taskCount,
				})
			end
		end
	end
end
table.sort(QuestList, function(a, b)
	return a.LevelReq < b.LevelReq
end)

--// [5.5] Sea detection (only shows what works in the current sea) --------------
local SEA_PLACE_IDS = {
	[2753915549] = 1, -- Blox Fruits — First Sea
	[4442272183] = 2, -- Second Sea
	[7449423635] = 3, -- Third Sea
}
local SeaNames = {
	[1] = "🌊 First Sea (Main)",
	[2] = "🏝️ Second Sea (Dressrosa)",
	[3] = "🌴 Third Sea (Zou)",
}
local SeaRemoteSuffix = { [1] = "Main", [2] = "Dressrosa", [3] = "Zou" }

local CurrentSea = SEA_PLACE_IDS[game.PlaceId]
if not CurrentSea then
	pcall(function()
		local cap = workspace:GetAttribute("LEVEL_CAP")
		if cap == 700 then
			CurrentSea = 1
		elseif cap == 1500 then
			CurrentSea = 2
		elseif cap ~= nil then
			CurrentSea = 3
		end
	end)
end
if not CurrentSea then
	local data = Player:FindFirstChild("Data")
	local lvl = data and data:FindFirstChild("Level")
	lvl = lvl and lvl.Value or 0
	CurrentSea = (lvl >= 1500 and 3) or (lvl >= 700 and 2) or 1
end

-- Bosses per sea (names + levels mined from the game's own module).
local BossesBySea = {
	[1] = {
		"The Gorilla King", "Chef", "Yeti", "Vice Admiral", "Buggy", "Saber Expert",
		"Warden", "Chief Warden", "Swan", "Greybeard", "Magma Admiral",
		"Fishman Lord", "Wysper", "Thunder God", "Cyborg", "Ice Admiral",
	},
	[2] = {
		"Diamond", "Jeremy", "Orbitus", "Fajita", "Smoke Admiral",
		"Awakened Ice Admiral", "Tide Keeper", "Darkbeard", "Order",
	},
	[3] = {
		"Stone", "Hydra Leader", "Kilo Admiral", "Captain Elephant",
		"Beautiful Pirate", "Cake Queen", "Cake Prince", "Dough King",
		"rip_indra", "Soul Reaper", "Blackbeard",
	},
}

-- Bosses the hub knows about for THIS sea. "Refresh Bosses" adds whatever
-- spawns in-server (including models flagged IsBoss / RaidBoss).
local BossList = {}
local BossSet = {}
for _, name in ipairs(BossesBySea[CurrentSea] or {}) do
	table.insert(BossList, name)
	BossSet[name] = true
end

-- Cake mobs (Sea 3): killing them progresses the Cake Prince spawn bar.
local CakeMobSet = {
	["Head Baker"] = true,
	["Baking Staff"] = true,
	["Cake Guard"] = true,
	["Cookie Crafter"] = true,
}

--// [7] Core helpers ------------------------------------------------------------
local function GetCharacter()
	return Player.Character
end

local function GetHumanoid(char)
	char = char or GetCharacter()
	if char then
		return char:FindFirstChildOfClass("Humanoid")
	end
	return nil
end

local function GetRoot(char)
	char = char or GetCharacter()
	if char then
		return char:FindFirstChild("HumanoidRootPart")
	end
	return nil
end

-- Ground snap for every travel target. Returns a point ~4 studs above the floor
-- under pos, so the character lands on top of an island, never inside it.
-- Markers on the map can sit below the surface; the raw position is the fallback.
function Diag.Land(pos)
	local ok, result = pcall(function()
		local params = RaycastParams.new()
		params.FilterType = Enum.RaycastFilterType.Exclude
		local char = GetCharacter()
		params.FilterDescendantsInstances = char and { char } or {}
		local hit = workspace:Raycast(pos + Vector3.new(0, 500, 0), Vector3.new(0, -1000, 0), params)
		if hit then
			return Vector3.new(hit.Position.X, hit.Position.Y + 4, hit.Position.Z)
		end
		return pos + Vector3.new(0, 5, 0)
	end)
	if ok and result then
		return result
	end
	return pos + Vector3.new(0, 5, 0)
end

local function GetLevel()
	local data = Player:FindFirstChild("Data")
	local lvl = data and data:FindFirstChild("Level")
	if lvl then
		return lvl.Value
	end
	local stats = Player:FindFirstChild("leaderstats")
	local lvl2 = stats and stats:FindFirstChild("Level")
	return lvl2 and lvl2.Value or 0
end

local function GetBounty()
	local stats = Player:FindFirstChild("leaderstats")
	local bounty = stats and stats:FindFirstChild("Bounty/Honor")
	if bounty then
		return bounty.Value
	end
	return nil
end

local function GetDataValue(name)
	local ok, value = pcall(function()
		local data = Player:FindFirstChild("Data")
		local v = data and data:FindFirstChild(name)
		if v then
			return v.Value
		end
		return nil
	end)
	if ok then
		return value
	end
	return nil
end

local function ModelPart(model)
	if not model then
		return nil
	end
	if model:IsA("BasePart") then
		return model
	end
	return model:FindFirstChild("HumanoidRootPart") or model.PrimaryPart or model:FindFirstChildWhichIsA("BasePart", true)
end

local function TargetAlive(model)
	if not model then
		return false
	end
	local hum = model:FindFirstChildOfClass("Humanoid")
	return hum ~= nil and hum.Health > 0
end

local function EnemyRoot(model)
	if not model then
		return nil
	end
	return model:FindFirstChild("HumanoidRootPart") or model.PrimaryPart
end

local function GetToolAnywhere(name)
	if not name then
		return nil
	end
	local char = GetCharacter()
	if char then
		local tool = char:FindFirstChild(name)
		if tool and tool:IsA("Tool") then
			return tool
		end
	end
	local backpack = Player:FindFirstChild("Backpack")
	if backpack then
		local tool = backpack:FindFirstChild(name)
		if tool and tool:IsA("Tool") then
			return tool
		end
	end
	return nil
end

local function GetEquippedTool()
	local char = GetCharacter()
	if char then
		return char:FindFirstChildOfClass("Tool")
	end
	return nil
end

local function EquipSelected()
	local char = GetCharacter()
	local hum = GetHumanoid(char)
	if not char or not hum or hum.Health <= 0 then
		return
	end
	local equipped = GetEquippedTool()
	if Settings.Weapon and Settings.Weapon ~= "None" and equipped and equipped.Name == Settings.Weapon then
		return
	end
	local tool = nil
	if Settings.Weapon and Settings.Weapon ~= "None" then
		tool = GetToolAnywhere(Settings.Weapon)
	end
	if not tool then
		local backpack = Player:FindFirstChild("Backpack")
		if backpack then
			for _, item in ipairs(backpack:GetChildren()) do
				if item:IsA("Tool") then
					tool = item
					break
				end
			end
		end
	end
	if tool and tool.Parent ~= char then
		pcall(function()
			hum:EquipTool(tool)
		end)
	end
end

local function GetWeaponOptions()
	local opts = { "None" }
	local seen = { None = true }
	local function addFrom(container)
		if not container then
			return
		end
		for _, tool in ipairs(container:GetChildren()) do
			if tool:IsA("Tool") and not seen[tool.Name] then
				seen[tool.Name] = true
				table.insert(opts, tool.Name)
			end
		end
	end
	addFrom(Player:FindFirstChild("Backpack"))
	addFrom(GetCharacter())
	return opts
end

--// [8] Map helpers -------------------------------------------------------------
local function GetLocationNames()
	local worldOrigin = workspace:FindFirstChild("_WorldOrigin")
	local locations = worldOrigin and worldOrigin:FindFirstChild("Locations")
	local names = {}
	if locations then
		for _, child in ipairs(locations:GetChildren()) do
			table.insert(names, child.Name)
		end
	end
	table.sort(names)
	return names
end

local function GetLocationPos(name)
	local worldOrigin = workspace:FindFirstChild("_WorldOrigin")
	local locations = worldOrigin and worldOrigin:FindFirstChild("Locations")
	local location = locations and locations:FindFirstChild(name)
	if not location then
		return nil
	end
	if location:IsA("BasePart") then
		return location.Position
	end
	local part = location:FindFirstChildWhichIsA("BasePart", true)
	return part and part.Position or nil
end

--// [9] Remotes -----------------------------------------------------------------
-- Remote calls are paced (human-like gap between calls) and time-boxed, so a
-- server that never answers can't freeze the farm loop.
local lastInvokeAt = 0
local function InvokeCommF(...)
	if not CommF_ then
		return nil
	end
	local args = table.pack(...)
	local gap = Settings.SafeMode and 0.45 or 0.2
	local pause = gap - (tick() - lastInvokeAt)
	if pause > 0 then
		task.wait(pause)
	end
	lastInvokeAt = tick()
	local finished, result = false, nil
	task.spawn(function()
		local ok, res = pcall(CommF_.InvokeServer, CommF_, table.unpack(args, 1, args.n))
		if ok then
			result = res
		end
		finished = true
	end)
	local waited = 0
	while not finished and waited < 6 do
		task.wait(0.1)
		waited = waited + 0.1
	end
	return result
end

--// [10] NPCs -------------------------------------------------------------------
local npcCache = {}
local npcCacheTime = 0

local function RefreshNPCCache()
	npcCache = {}
	npcCacheTime = tick()
	local containers = {}
	local npcsFolder = workspace:FindFirstChild("NPCs")
	if npcsFolder then
		table.insert(containers, npcsFolder)
	end
	local rsNpcs = ReplicatedStorage:FindFirstChild("NPCs")
	if rsNpcs then
		table.insert(containers, rsNpcs)
	end
	for _, container in ipairs(containers) do
		for _, model in ipairs(container:GetChildren()) do
			npcCache[model.Name] = model
		end
	end
	-- Quest givers are also direct workspace children in Blox Fruits.
	for _, model in ipairs(workspace:GetChildren()) do
		if model:IsA("Model") and model:FindFirstChild("HumanoidRootPart") and model:FindFirstChildOfClass("Humanoid") then
			if not npcCache[model.Name] then
				npcCache[model.Name] = model
			end
		end
	end
end

local function FindNPCByName(name)
	if not name then
		return nil
	end
	local cached = npcCache[name]
	if cached and cached.Parent then
		return cached
	end
	if tick() - npcCacheTime > 10 then
		RefreshNPCCache()
		cached = npcCache[name]
		if cached and cached.Parent then
			return cached
		end
	end
	return nil
end

local function GetNPCList()
	if tick() - npcCacheTime > 10 then
		RefreshNPCCache()
	end
	local list = {}
	for name, model in pairs(npcCache) do
		if model and model.Parent then
			table.insert(list, name)
		end
	end
	table.sort(list)
	return list
end

--// [11] Movement: smooth tween -------------------------------------------------
-- Hover anchor. Movement and combat code call SetAnchor(cf) and the character is
-- held at that CFrame every frame while the lease is fresh (1 second). Without
-- this, gravity dropped the character between attack steps and after tweens.
local Anchor = nil
local AnchorConn = nil

local function EnsureAnchor()
	if AnchorConn then
		return
	end
	AnchorConn = RunService.Heartbeat:Connect(function()
		local a = Anchor
		if not a then
			return
		end
		if tick() > a.untilAt then
			Anchor = nil
			return
		end
		local hrp = GetRoot()
		if hrp then
			pcall(function()
				hrp.AssemblyLinearVelocity = Vector3.new(0, 0, 0)
			end)
			hrp.CFrame = a.cf
		end
	end)
end

local function SetAnchor(cf)
	EnsureAnchor()
	Anchor = { cf = cf, untilAt = tick() + 1 }
	local hrp = GetRoot()
	if hrp then
		hrp.CFrame = cf
	end
end

-- Low-HP escape state. While Escaping, all combat is paused and the character
-- hovers high above where the escape began until healed.
local Escaping = false
local EscapeOrigin = nil

--// Tween engine --------------------------------------------------------------
-- One engine for every move: NPCs, enemies, islands, fruit, chests and teleports.
--   Smooth  : fly a straight path at Settings.TweenSpeed (optional arc over walls).
--   Instant : one CFrame jump (only when Safe Mode is off).
--   Through walls: your collisions are off for the trip and restored after.
-- The hover anchor keeps the character in the air the whole way, so it never drops.
local TweenCancelId = 0

local function SaveCollisions(char)
	local saved = {}
	for _, part in ipairs(char:GetChildren()) do
		if part:IsA("BasePart") then
			saved[part] = part.CanCollide
		end
	end
	return saved
end

local function RestoreCollisions(saved)
	for part, value in pairs(saved) do
		pcall(function()
			if part.Parent then
				part.CanCollide = value
			end
		end)
	end
end

local function TweenTo(pos, speed, timeout, opts)
	opts = opts or {}
	speed = speed or Settings.TweenSpeed
	if Settings.SafeMode then
		speed = math.min(speed, Settings.TweenSafeCap or 350)
	end
	speed = math.max(speed, 20)
	local cancelId = TweenCancelId

	local char = GetCharacter()
	local hrp = GetRoot(char)
	local hum = GetHumanoid(char)
	if not char or not hrp or not hum or hum.Health <= 0 or Escaping then
		task.wait(0.2)
		return false
	end

	local start = hrp.Position
	local delta = pos - start
	local dist = delta.Magnitude
	if dist <= 4 then
		SetAnchor(CFrame.new(start))
		RunService.Heartbeat:Wait()
		return true
	end

	-- Instant jumps are never used in Safe Mode, even when a button asks for one.
	local wantInstant = (opts.instant or Settings.TweenMode == "Instant") and not Settings.SafeMode
	if wantInstant then
		SetAnchor(CFrame.new(pos))
		RunService.Heartbeat:Wait()
		return true
	end

	local limit = math.max(timeout or 15, dist / speed + 4)
	local arc = Settings.TweenArcHeight or 0
	local saved = Settings.TweenThroughWalls and SaveCollisions(char) or nil
	local traveled = 0
	local startTick = tick()
	local arrived = false

	while Alive() do
		if cancelId ~= TweenCancelId or Escaping then
			break
		end
		if tick() - startTick > limit then
			break
		end
		local dt = RunService.Heartbeat:Wait()
		if not dt or dt == 0 then
			dt = 1 / 60
		end
		local root = GetRoot()
		local hm = GetHumanoid()
		if not root or not hm or hm.Health <= 0 then
			break
		end

		traveled = math.min(dist, traveled + speed * dt)
		local t = traveled / dist
		local point = start + delta * t
		-- Arc: rise over obstacles in the middle of the trip, land at the target.
		point = point + Vector3.new(0, arc * math.sin(math.pi * t), 0)
		local cf = CFrame.new(point)
		if (pos - point).Magnitude > 0.5 then
			cf = CFrame.lookAt(point, pos)
		end
		SetAnchor(cf)

		if saved then
			for part in pairs(saved) do
				pcall(function()
					if part.Parent then
						part.CanCollide = false
					end
				end)
			end
		end

		if traveled >= dist then
			arrived = true
			break
		end
	end

	if arrived then
		SetAnchor(CFrame.new(pos))
	end
	if saved then
		RestoreCollisions(saved)
	end
	return arrived
end

-- Stop the current movement now. Farm loops will start a new move if their
-- toggles are still on, so turn those off first to stop completely.
local function StopTween()
	TweenCancelId = TweenCancelId + 1
	SetStatus("⏹ Movement stopped")
end

-- Targets we gave up on (stuck protection) are skipped for a while.
local IgnoredUntil = {}
local function Usable(model)
	return TargetAlive(model) and (IgnoredUntil[model] or 0) <= tick()
end

-- Move next to a spot: smooth tween in Safe Mode, instant CFrame otherwise.
local function MoveNear(pos)
	return TweenTo(pos, Settings.TweenSpeed, 30)
end

--// [12] Quest logic ------------------------------------------------------------
local currentQuestKey = nil
local questKillCount = 0
local questKillKey = nil

local function PickQuestForLevel(level)
	-- Highest quest whose LevelReq <= level, walking down until the NPC exists.
	for idx = #QuestList, 1, -1 do
		local quest = QuestList[idx]
		if quest.LevelReq <= level then
			local npcName = NPCByQuest[quest.Quest]
			if npcName and FindNPCByName(npcName) then
				return quest
			end
		end
	end
	-- Fallback: highest qualifying quest even if the NPC was not found yet.
	for idx = #QuestList, 1, -1 do
		if QuestList[idx].LevelReq <= level then
			return QuestList[idx]
		end
	end
	return nil
end

local function StartQuest(quest)
	if not quest then
		return false
	end
	local key = quest.Quest .. "|" .. quest.Name
	if currentQuestKey == key then
		return true
	end
	SetStatus("📜 Accepting quest: " .. quest.Quest .. " -> " .. quest.Name)
	InvokeCommF("AbandonQuest")
	local npcName = NPCByQuest[quest.Quest]
	local npc = npcName and FindNPCByName(npcName)
	if npc then
		local root = EnemyRoot(npc)
		if root then
			TweenTo(Diag.Land(root.Position + Vector3.new(0, 0, 5)), Settings.TweenSpeed, 30)
		end
	end
	task.wait(0.25)
	InvokeCommF("StartQuest", quest.Quest, quest.QuestNum or 1)
	currentQuestKey = key
	questKillCount = 0
	questKillKey = key
	return true
end

--// [13] Enemies / bosses / sea beasts / players --------------------------------
local function GetEnemiesFolder()
	return workspace:FindFirstChild("Enemies")
end


local function FindEnemy(name)
	local folder = GetEnemiesFolder()
	if not folder then
		return nil
	end
	local model = folder:FindFirstChild(name)
	if model and Usable(model) then
		return model
	end
	for _, child in ipairs(folder:GetChildren()) do
		if child.Name == name and Usable(child) then
			return child
		end
	end
	return nil
end

local function FindNearestEnemy()
	local folder = GetEnemiesFolder()
	local hrp = GetRoot()
	if not folder or not hrp then
		return nil
	end
	local best, bestDist = nil, math.huge
	for _, model in ipairs(folder:GetChildren()) do
		if Usable(model) then
			local root = EnemyRoot(model)
			if root then
				local dist = (root.Position - hrp.Position).Magnitude
				if dist < bestDist then
					best, bestDist = model, dist
				end
			end
		end
	end
	return best
end

local function FindNearestFromSet(set)
	local folder = GetEnemiesFolder()
	local hrp = GetRoot()
	if not folder or not hrp then
		return nil
	end
	local best, bestDist = nil, math.huge
	for _, model in ipairs(folder:GetChildren()) do
		if Usable(model) and set[model.Name] then
			local root = EnemyRoot(model)
			if root then
				local dist = (root.Position - hrp.Position).Magnitude
				if dist < bestDist then
					best, bestDist = model, dist
				end
			end
		end
	end
	return best
end

local function IsBossModel(model)
	if not model then
		return false
	end
	return model:GetAttribute("IsBoss") == true or model:GetAttribute("RaidBoss") == true
end

-- Nearest boss: known name list OR the game's own IsBoss/RaidBoss attribute
-- (works for every sea and for raid bosses like Cake Prince / Soul Reaper).
local function FindNearestBoss()
	local folder = GetEnemiesFolder()
	local hrp = GetRoot()
	if not folder or not hrp then
		return nil
	end
	local best, bestDist = nil, math.huge
	for _, model in ipairs(folder:GetChildren()) do
		if Usable(model) and (BossSet[model.Name] or IsBossModel(model)) then
			local root = EnemyRoot(model)
			if root then
				local dist = (root.Position - hrp.Position).Magnitude
				if dist < bestDist then
					best, bestDist = model, dist
				end
			end
		end
	end
	return best
end

local function IsEliteName(name)
	return string.find(string.lower(name), "elite", 1, true) ~= nil
end

local function FindNearestElite()
	local hrp = GetRoot()
	if not hrp then
		return nil
	end
	local function scan(container)
		if not container then
			return nil
		end
		local best, bestDist = nil, math.huge
		for _, model in ipairs(container:GetChildren()) do
			if Usable(model) and IsEliteName(model.Name) then
				local root = EnemyRoot(model)
				if root then
					local dist = (root.Position - hrp.Position).Magnitude
					if dist < bestDist then
						best, bestDist = model, dist
					end
				end
			end
		end
		return best
	end
	local best = scan(GetEnemiesFolder())
	if best then
		return best
	end
	return scan(workspace:FindFirstChild("Elite"))
end

-- Name helpers live in one table: Lua allows only 200 top-level locals per chunk.
local SeaNameTools = {}

function SeaNameTools.Folder()
	return workspace:FindFirstChild("SeaBeasts")
end

-- Comma list -> lowercase array. Empty list means "match anything".
function SeaNameTools.Parse(text)
	local out = {}
	for item in string.gmatch(tostring(text or ""), "[^,]+") do
		local trimmed = string.lower(string.match(item, "^%s*(.-)%s*$") or "")
		if trimmed ~= "" then
			table.insert(out, trimmed)
		end
	end
	return out
end

function SeaNameTools.Matches(name, list)
	if #list == 0 then
		return true
	end
	local lower = string.lower(tostring(name))
	for _, wanted in ipairs(list) do
		if string.find(lower, wanted, 1, true) then
			return true
		end
	end
	return false
end

function SeaNameTools.NearestBeast()
	local hrp = GetRoot()
	if not hrp then
		return nil
	end
	local filter = SeaNameTools.Parse(Settings.SeaBeastFilter)
	local function scan(container)
		if not container then
			return nil
		end
		local best, bestDist = nil, math.huge
		for _, model in ipairs(container:GetChildren()) do
			if Usable(model) and SeaNameTools.Matches(model.Name, filter) then
				local root = ModelPart(model)
				if root then
					local dist = (root.Position - hrp.Position).Magnitude
					if dist < bestDist then
						best, bestDist = model, dist
					end
				end
			end
		end
		return best
	end
	local best = scan(SeaNameTools.Folder())
	if best then
		return best
	end
	-- Fallback: sea beasts sometimes sit directly in workspace.
	best = scan(workspace:FindFirstChild("SeaBeast"))
	return best
end

-- Sea events (ships, sharks, sea crews): nearest usable model whose name matches
-- Settings.SeaEventNames, searched in the sea beast folder and the enemies folder.
function SeaNameTools.NearestEvent()
	local hrp = GetRoot()
	if not hrp then
		return nil
	end
	local names = SeaNameTools.Parse(Settings.SeaEventNames)
	if #names == 0 then
		return nil
	end
	local best, bestDist = nil, math.huge
	for _, container in ipairs({ SeaNameTools.Folder(), GetEnemiesFolder() }) do
		if container then
			for _, model in ipairs(container:GetChildren()) do
				if Usable(model) and SeaNameTools.Matches(model.Name, names) then
					local root = ModelPart(model)
					if root then
						local dist = (root.Position - hrp.Position).Magnitude
						if dist < bestDist then
							best, bestDist = model, dist
						end
					end
				end
			end
		end
	end
	return best
end

local function FindNearestPlayerCharacter()
	local hrp = GetRoot()
	if not hrp then
		return nil
	end
	local best, bestDist = nil, math.huge
	for _, plr in ipairs(Players:GetPlayers()) do
		local skip = false
		if plr ~= Player and plr.Character and Usable(plr.Character) then
			if Settings.DontAttackFriends then
				pcall(function()
					skip = plr:IsFriend() == true
				end)
			end
			if not skip then
				local root = EnemyRoot(plr.Character)
				if root then
					local dist = (root.Position - hrp.Position).Magnitude
					if dist < bestDist then
						best, bestDist = plr.Character, dist
					end
				end
			end
		end
	end
	return best
end

local function GetSpawnPos(enemyName)
	local worldOrigin = workspace:FindFirstChild("_WorldOrigin")
	local spawns = worldOrigin and worldOrigin:FindFirstChild("EnemySpawns")
	local spawn = spawns and spawns:FindFirstChild(enemyName)
	if not spawn then
		return nil
	end
	if spawn:IsA("BasePart") then
		return spawn.Position
	end
	local part = spawn:FindFirstChild("HumanoidRootPart") or spawn.PrimaryPart
	if not part then
		part = spawn:FindFirstChildWhichIsA("BasePart", true)
	end
	return part and part.Position or nil
end

local function BringMobsNear(targetModel)
	if not Settings.BringMobs or not targetModel then
		return
	end
	local folder = GetEnemiesFolder()
	local targetRoot = EnemyRoot(targetModel)
	if not folder or not targetRoot then
		return
	end
	local index = 0
	for _, model in ipairs(folder:GetChildren()) do
		if model ~= targetModel and model.Name == targetModel.Name and Usable(model) then
			local root = EnemyRoot(model)
			if root and (root.Position - targetRoot.Position).Magnitude <= Settings.BringDistance then
				index = index + 1
				local offset = Vector3.new((index % 3 - 1) * 4, 0, (math.floor(index / 3) % 3 - 1) * 4)
				root.CFrame = CFrame.new(targetRoot.Position + offset)
			end
		end
	end
end

--// [14] Combat -----------------------------------------------------------------
local skillReadyAt = {}

local function SendKey(keyName)
	local keyCode = Enum.KeyCode[keyName]
	if not keyCode or not VirtualInputManager then
		return
	end
	pcall(function()
		VirtualInputManager:SendKeyEvent(true, keyCode, false, game)
		VirtualInputManager:SendKeyEvent(false, keyCode, false, game)
	end)
end

local function UseSkills()
	if Escaping or not Settings.UseSkills then
		return
	end
	local now = tick()
	for keyName, enabled in pairs(Settings.SkillKeys) do
		if enabled and now >= (skillReadyAt[keyName] or 0) then
			SendKey(keyName)
			skillReadyAt[keyName] = now + 5
		end
	end
end

-- One attack per call, through ONE method. Stacking several methods doubled the
-- click rate, looked robotic, and virtual clicks could land on the hub's own UI.
-- Order: the equipped tool's Activate(); its TAP remote only if Activate errors;
-- a virtual click only when no weapon is equipped at all.
local function AttackOnce(targetPos)
	if Escaping then
		return false
	end
	local ok, how = (function()
		local tool = GetEquippedTool()
		if tool then
			if pcall(function()
				tool:Activate()
			end) then
				return true, tool.Name
			end
			local remote = tool:FindFirstChild("RemoteEvent")
			if remote and targetPos then
				return pcall(function()
					remote:FireServer("TAP", targetPos)
				end), tool.Name .. " (TAP)"
			end
			return false, "no tool"
		end
		if mouse1click then
			return pcall(mouse1click), "mouse"
		end
		if VirtualInputManager and workspace.CurrentCamera then
			local center = workspace.CurrentCamera.ViewportSize / 2
			return pcall(function()
				VirtualInputManager:SendMouseButtonEvent(center.X, center.Y, 0, true, game, 0)
				VirtualInputManager:SendMouseButtonEvent(center.X, center.Y, 0, false, game, 0)
			end), "virtual click"
		end
		return false, "no input method"
	end)()
	local attacks = Diag.Attacks
	if ok then
		attacks.ok = attacks.ok + 1
	else
		attacks.fail = attacks.fail + 1
	end
	attacks.last = tostring(how or "?")
	attacks.lastAt = tick()
	return ok
end

-- Humanized attack delay: random jitter around the base delay so the click
-- pattern doesn't look robotic (safety feature, on by default).
local function GetAttackDelay()
	local base = math.max(0.05, Settings.AttackDelayTenths / 10)
	if Settings.SafeMode then
		base = math.max(base, 0.2)
	end
	if Settings.HumanizeAttacks then
		return base * (0.7 + math.random() * 0.6) -- ±30% jitter
	end
	return base
end

--// [15] Farm loop --------------------------------------------------------------
local lastEquipTry = 0

-- kind: "kill" | "boss" | "elite" | "seabeast" | "quest" | "nearest"
-- True while insurance is recovering an item with this method.
function Diag.Insure.IsActive(method)
	return Diag.Insure.Recovering and Settings.InsuranceOn and Settings.InsuranceMethod == method
end

local function ModeActive(kind)
	if kind == "kill" then
		return Settings.AutoKillMob and Settings.KillMobName ~= ""
	elseif kind == "boss" then
		return Settings.AutoBoss or Diag.Insure.IsActive("Auto Boss")
	elseif kind == "elite" then
		return Settings.AutoElite
	elseif kind == "cake" then
		return Settings.CakeProgress
	elseif kind == "seabeast" then
		return Settings.AutoSeaBeast
	elseif kind == "seaevent" then
		return Settings.AutoSeaEvent
	elseif kind == "quest" then
		return Settings.AutoFarmLevel
	elseif kind == "nearest" then
		return Settings.AutoFarmNearest or Diag.Insure.IsActive("Farm Nearest Mobs")
	end
	return false
end

local function FindTarget()
	-- 1) Specific mob
	if Settings.AutoKillMob and Settings.KillMobName ~= "" then
		local name = Settings.KillMobName
		local enemy = FindEnemy(name)
		if enemy then
			return enemy, name, "kill"
		end
		if GetSpawnPos(name) then
			return nil, name, "kill"
		end
	end
	-- 2) Boss
	if ModeActive("boss") then
		if Settings.BossName and Settings.BossName ~= "None" then
			local name = Settings.BossName
			local enemy = FindEnemy(name)
			if enemy then
				return enemy, name, "boss"
			end
			if GetSpawnPos(name) then
				return nil, name, "boss"
			end
		else
			local enemy = FindNearestBoss()
			if enemy then
				return enemy, enemy.Name, "boss"
			end
		end
	end
	-- 3) Elite
	if Settings.AutoElite then
		local enemy = FindNearestElite()
		if enemy then
			return enemy, enemy.Name, "elite"
		end
	end
	-- 3.5) Cake mobs (Sea 3 — progresses the Cake Prince spawn bar)
	if Settings.CakeProgress then
		local enemy = FindNearestFromSet(CakeMobSet)
		if enemy then
			return enemy, enemy.Name, "cake"
		end
		local spawnPos = GetSpawnPos("Cake Guard") or GetSpawnPos("Cookie Crafter") or GetSpawnPos("Head Baker")
		if spawnPos then
			return nil, "Cake mobs", "cake"
		end
	end
	-- 4) Sea beast
	if Settings.AutoSeaBeast then
		local enemy = SeaNameTools.NearestBeast()
		if enemy then
			return enemy, enemy.Name, "seabeast"
		end
	end
	-- 4b) Sea event (ships, sharks, sea crews)
	if Settings.AutoSeaEvent then
		local enemy = SeaNameTools.NearestEvent()
		if enemy then
			return enemy, enemy.Name, "seaevent"
		end
	end
	-- 5) Quest
	if Settings.AutoFarmLevel then
		local quest = PickQuestForLevel(GetLevel())
		if quest then
			local mob = quest.Mob or quest.Name
			local enemy = FindEnemy(mob)
			if enemy then
				return enemy, mob, "quest", quest
			end
			if GetSpawnPos(mob) then
				return nil, mob, "quest", quest
			end
		end
	end
	-- 6) Nearest
	if ModeActive("nearest") then
		local enemy = FindNearestEnemy()
		if enemy then
			return enemy, enemy.Name, "nearest"
		end
	end
	return nil
end

-- Session counters (shown in the Info tab).
local SessionStats = { Kills = 0, Quests = 0, StartLevel = nil, StartBounty = nil }
-- Human-like break schedule (anti-ban). OnBreak pauses the combat loops too.
local NextBreakAt = nil
local OnBreak = false

local function AnyFarmActive()
	return ModeActive("kill") or ModeActive("boss") or ModeActive("elite") or ModeActive("cake")
		or ModeActive("seabeast") or ModeActive("seaevent") or ModeActive("quest") or ModeActive("nearest")
end

local function MaybeHumanBreak()
	if not Settings.RandomBreaks then
		NextBreakAt = nil
		OnBreak = false
		return
	end
	if NextBreakAt == nil then
		NextBreakAt = tick() + math.random(25, 45) * 60
		return
	end
	if tick() < NextBreakAt then
		return
	end
	local resumeAt = tick() + math.random(45, 150)
	NextBreakAt = resumeAt + math.random(25, 45) * 60
	OnBreak = true
	while Alive() and Settings.RandomBreaks and AnyFarmActive() and tick() < resumeAt do
		SetStatus("☕ Human break: resting " .. tostring(math.ceil(resumeAt - tick())) .. "s (anti-ban)")
		task.wait(1)
	end
	OnBreak = false
end

-- One pass of farming. Every branch ends in a yield (the FarmLoop also yields),
-- so nothing here can spin the client.
local function FarmStep()
	if Escaping then
		task.wait(0.25)
		return
	end
	local target, name, kind, quest = FindTarget()
	if not name then
		SetStatus("🔎 No target for the selected mode in this sea - searching...")
		task.wait(1)
		return
	end

	local char = GetCharacter()
	local hrp = GetRoot(char)
	local hum = GetHumanoid(char)
	if not char or not hrp or not hum or hum.Health <= 0 then
		task.wait(0.5)
		return
	end

	if tick() - lastEquipTry > 2 then
		lastEquipTry = tick()
		EquipSelected()
	end

	if quest then
		StartQuest(quest)
		if not Alive() then
			return
		end
	end

	local enemy = target
	if not enemy then
		SetStatus("✈️ Flying to spawn: " .. name)
		local spawnPos = GetSpawnPos(name)
		if spawnPos then
			TweenTo(spawnPos + Vector3.new(0, 5, 0), Settings.TweenSpeed, 10)
		end
		task.wait(0.75) -- give the enemy time to spawn in
		return
	end

	local enemyRoot = EnemyRoot(enemy) or ModelPart(enemy)
	if not enemyRoot then
		task.wait(0.25)
		return
	end

	local seaKind = kind == "seabeast" or kind == "seaevent"
	local height = seaKind and Settings.SeaBeastHeight or Settings.FarmHeight
	local limit = seaKind and Settings.SeaBeastFightLimit or (kind == "boss" and 240 or 90)

	if (enemyRoot.Position - hrp.Position).Magnitude > height + 8 then
		SetStatus("✈️ Flying to target: " .. name)
		TweenTo(enemyRoot.Position + Vector3.new(0, height, 0), Settings.TweenSpeed, 10)
	end
	local fightStart = tick()
	local engaged = 0

	while Alive() and ModeActive(kind) and not Escaping do
		if not enemy.Parent or not TargetAlive(enemy) then
			break
		end
		if tick() - fightStart > limit then
			-- Stuck protection: this target took too long - skip it for a minute.
			IgnoredUntil[enemy] = tick() + 60
			SetStatus("⏭️ " .. name .. " took too long - switching targets")
			task.wait(0.5)
			break
		end
		local myHrp = GetRoot()
		local myHum = GetHumanoid()
		local eRoot = EnemyRoot(enemy) or ModelPart(enemy)
		if not myHrp or not myHum or myHum.Health <= 0 or not eRoot then
			break
		end
		BringMobsNear(enemy)
		local hoverOffset = Vector3.new(0, height, 0)
		if Settings.HumanizeAttacks then
			hoverOffset = hoverOffset + Vector3.new(math.random(-2, 2), math.random(-1, 1), math.random(-2, 2))
		end
		SetAnchor(CFrame.lookAt(eRoot.Position + hoverOffset, eRoot.Position))
		local killText = ""
		if quest and quest.TaskCount and quest.TaskCount > 0 then
			killText = " (kill " .. tostring(math.min(questKillCount + 1, quest.TaskCount)) .. "/" .. tostring(quest.TaskCount) .. ")"
		end
		if Settings.AutoClick or Settings.UseSkills then
			SetStatus("⚔️ Farming: " .. name .. killText)
		else
			SetStatus("⚠️ Auto Click and Skills are OFF - turn one on in ⚔️ Main or 💥 Combat")
		end
		engaged = engaged + 1
		if Settings.AutoClick then
			AttackOnce(eRoot.Position)
		end
		UseSkills()
		task.wait(GetAttackDelay())
	end

	if enemy and engaged > 0 and not TargetAlive(enemy) then
		SessionStats.Kills = SessionStats.Kills + 1
	end

	-- Quest kill counting: once the task is done, re-accept the next round.
	if quest and enemy and not TargetAlive(enemy) then
		questKillCount = questKillCount + 1
		if quest.TaskCount and quest.TaskCount > 0 and questKillCount >= quest.TaskCount then
			currentQuestKey = nil
			questKillCount = 0
			questKillKey = nil
			SessionStats.Quests = SessionStats.Quests + 1
		end
	end
end

local function FarmLoop()
	local lastWarn = 0
	while Alive() do
		if AnyFarmActive() then
			MaybeHumanBreak()
			local ok, err = pcall(FarmStep)
			if not ok and tick() - lastWarn > 5 then
				lastWarn = tick()
				RecordError("Farm", err)
				warn("[Walver Hub] Farm error: " .. tostring(err))
			end
			task.wait(0.1) -- always yield once per pass: never a busy loop
		else
			NextBreakAt = nil
			task.wait(0.25)
		end
	end
end

--// [16] Kill Aura loop ---------------------------------------------------------
local function KillAuraLoop()
	while Alive() do
		if Settings.KillAura and not OnBreak and not Escaping then
			local ok = pcall(function()
				local hrp = GetRoot()
				local folder = GetEnemiesFolder()
				if not hrp or not folder then
					return
				end
				local index = 0
				for _, model in ipairs(folder:GetChildren()) do
					if TargetAlive(model) then
						local root = EnemyRoot(model)
						if root and (root.Position - hrp.Position).Magnitude <= Settings.KillAuraRange then
							index = index + 1
							local angle = (index * 2.4) % (math.pi * 2)
							-- Pull horizontally only. Copying our Y onto the enemy made the hover
							-- feedback loop climb every frame (player lifts enemy, enemy lifts player).
							root.CFrame = CFrame.new(hrp.Position.X + math.cos(angle) * 6, root.Position.Y, hrp.Position.Z + math.sin(angle) * 6)
						end
					end
				end
				if index > 0 then
					SetStatus("💥 Kill Aura: " .. tostring(index) .. " enemies")
					if tick() - lastEquipTry > 2 then
						lastEquipTry = tick()
						EquipSelected()
					end
					-- Kill Aura is an attack feature: it attacks on its own, whatever Auto Click says.
					AttackOnce(hrp.Position)
					UseSkills()
				end
			end)
			task.wait(GetAttackDelay())
		else
			task.wait(0.25)
		end
	end
end

--// [17] Player hunter (bounty farm) loop ---------------------------------------
local function PlayerHunterLoop()
	while Alive() do
		if Settings.AutoFarmPlayers and not OnBreak and not Escaping then
			local ok = pcall(function()
				local target = FindNearestPlayerCharacter()
				if not target then
					return
				end
				local eRoot = EnemyRoot(target)
				local myHrp = GetRoot()
				local myHum = GetHumanoid()
				if not eRoot or not myHrp or not myHum or myHum.Health <= 0 then
					return
				end
				SetStatus("🔫 Bounty hunting: " .. target.Name)
				if tick() - lastEquipTry > 2 then
					lastEquipTry = tick()
					EquipSelected()
				end
				SetAnchor(CFrame.lookAt(eRoot.Position + Vector3.new(0, Settings.PlayerHeight, 0), eRoot.Position))
				if Settings.AutoClick then
					AttackOnce(eRoot.Position)
				end
				UseSkills()
			end)
			task.wait(GetAttackDelay())
		else
			task.wait(0.25)
		end
	end
end

--// [18] Fruits & chests --------------------------------------------------------
local fruitCache = {}
local fruitCacheTime = 0

local function IsFruitModel(model)
	if not model or not model:IsA("Model") then
		return false
	end
	if not string.find(string.lower(model.Name), "fruit", 1, true) then
		return false
	end
	local parent = model.Parent
	while parent do
		if parent.Name == "Characters" or parent.Name == "Backpack" then
			return false
		end
		parent = parent.Parent
	end
	return true
end

local function ScanFruits()
	if tick() - fruitCacheTime < 3 then
		return fruitCache
	end
	fruitCacheTime = tick()
	fruitCache = {}
	local seen = {}
	for _, model in ipairs(workspace:GetDescendants()) do
		if not seen[model] and IsFruitModel(model) then
			seen[model] = true
			table.insert(fruitCache, model)
		end
	end
	return fruitCache
end

local function ScanChests()
	local folder = workspace:FindFirstChild("ChestModels")
	local out = {}
	if folder then
		for _, model in ipairs(folder:GetChildren()) do
			table.insert(out, model)
		end
	end
	return out
end

local function ScanSeaBeasts()
	local folder = SeaNameTools.Folder()
	local out = {}
	if folder then
		for _, model in ipairs(folder:GetChildren()) do
			if TargetAlive(model) then
				table.insert(out, model)
			end
		end
	end
	return out
end

local function ScanIslands()
	local out = {}
	local seen = {}
	local locationSet = {}
	for _, locName in ipairs(GetLocationNames()) do
		locationSet[locName] = true
	end
	for _, child in ipairs(workspace:GetChildren()) do
		if child:IsA("Model") and not seen[child] then
			local lower = string.lower(child.Name)
			if locationSet[child.Name] or string.find(lower, "island", 1, true) then
				if ModelPart(child) then
					seen[child] = true
					table.insert(out, child)
				end
			end
		end
	end
	return out
end

local function FirePrompts(model)
	if not model then
		return
	end
	for _, descendant in ipairs(model:GetDescendants()) do
		if descendant:IsA("ProximityPrompt") and fireproximityprompt then
			pcall(fireproximityprompt, descendant)
		elseif descendant:IsA("ClickDetector") and fireclickdetector then
			pcall(fireclickdetector, descendant)
		end
	end
end

local function GoToModel(model)
	local part = ModelPart(model)
	if not part then
		return false
	end
	return TweenTo(part.Position + Vector3.new(0, 3, 0), Settings.TweenSpeed, 20)
end

local function CollectLoop()
	while Alive() do
		local acted = false
		if Settings.AutoCollectFruit or Diag.Insure.IsActive("Collect Fruit") then
			local fruits = ScanFruits()
			if #fruits > 0 then
				acted = true
				local hrp = GetRoot()
				local best, bestDist = nil, math.huge
				for _, fruit in ipairs(fruits) do
					local part = ModelPart(fruit)
					if part and hrp then
						local dist = (part.Position - hrp.Position).Magnitude
						if dist < bestDist then
							best, bestDist = fruit, dist
						end
					end
				end
				if best then
					SetStatus("🍒 Collecting fruit: " .. best.Name)
					if GoToModel(best) then
						FirePrompts(best)
						task.wait(0.5)
						GoToModel(best)
						FirePrompts(best)
					end
				end
			end
		end
		if Alive() and Settings.AutoCollectChest then
			local chests = ScanChests()
			if #chests > 0 then
				acted = true
				local hrp = GetRoot()
				local best, bestDist = nil, math.huge
				for _, chest in ipairs(chests) do
					local part = ModelPart(chest)
					if part and hrp then
						local dist = (part.Position - hrp.Position).Magnitude
						if dist < bestDist then
							best, bestDist = chest, dist
						end
					end
				end
				if best then
					SetStatus("🎁 Collecting chest")
					if GoToModel(best) then
						FirePrompts(best)
						task.wait(0.5)
					end
				end
			end
		end
		task.wait(acted and 0.25 or 1)
	end
end

--// [19] ESP --------------------------------------------------------------------
local ESPObjects = {} -- model -> { Highlight, Billboard, Text }

local function RemoveESP(model)
	local entry = ESPObjects[model]
	if entry then
		if entry.Highlight then
			pcall(function()
				entry.Highlight:Destroy()
			end)
		end
		if entry.Billboard then
			pcall(function()
				entry.Billboard:Destroy()
			end)
		end
		ESPObjects[model] = nil
	end
end

local function ClearAllESP()
	for model in pairs(ESPObjects) do
		RemoveESP(model)
	end
end

local function AddESP(model, label, color)
	if not model or not model.Parent then
		return
	end
	local part = ModelPart(model)
	if not part then
		return
	end
	local entry = ESPObjects[model]
	if not entry then
		local highlight = Instance.new("Highlight")
		highlight.FillTransparency = 0.5
		highlight.OutlineTransparency = 0
		highlight.Parent = model
		local billboard = Instance.new("BillboardGui")
		billboard.Size = UDim2.new(0, 140, 0, 35)
		billboard.AlwaysOnTop = true
		billboard.StudsOffset = Vector3.new(0, 3.5, 0)
		billboard.Adornee = part
		billboard.Parent = part
		local text = Instance.new("TextLabel")
		text.Size = UDim2.new(1, 0, 1, 0)
		text.BackgroundTransparency = 1
		text.TextScaled = true
		text.Font = Enum.Font.GothamBold
		text.TextStrokeTransparency = 0.3
		text.Parent = billboard
		entry = { Highlight = highlight, Billboard = billboard, Text = text }
		ESPObjects[model] = entry
	end
	if entry.Highlight then
		entry.Highlight.FillColor = color
		entry.Highlight.OutlineColor = color
	end
	if entry.Text then
		entry.Text.Text = label
		entry.Text.TextColor3 = color
	end
end

local function ESPLoop()
	while Alive() do
		local anyOn = Settings.PlayerESP or Settings.EnemyESP or Settings.FruitESP
			or Settings.ChestESP or Settings.IslandESP or Settings.SeaBeastESP or Settings.NPCEsp
		if not anyOn then
			task.wait(1)
		else
			local seen = {}
			if Settings.PlayerESP then
				for _, plr in ipairs(Players:GetPlayers()) do
					if plr ~= Player and plr.Character then
						local stats = plr:FindFirstChild("leaderstats")
						local b = stats and stats:FindFirstChild("Bounty/Honor")
						local suffix = b and (" | " .. tostring(b.Value)) or ""
						AddESP(plr.Character, plr.Name .. suffix, Color3.fromRGB(255, 80, 80))
						seen[plr.Character] = true
					end
				end
			end
			if Settings.EnemyESP then
				local folder = GetEnemiesFolder()
				if folder then
					for _, model in ipairs(folder:GetChildren()) do
						if TargetAlive(model) then
							local hum = model:FindFirstChildOfClass("Humanoid")
							AddESP(model, model.Name .. " [" .. tostring(math.floor(hum.Health)) .. "]", Color3.fromRGB(255, 170, 60))
							seen[model] = true
						end
					end
				end
			end
			if Settings.FruitESP then
				for _, model in ipairs(ScanFruits()) do
					AddESP(model, model.Name, Color3.fromRGB(120, 255, 120))
					seen[model] = true
				end
			end
			if Settings.ChestESP then
				for _, model in ipairs(ScanChests()) do
					AddESP(model, "Chest", Color3.fromRGB(255, 220, 80))
					seen[model] = true
				end
			end
			if Settings.IslandESP then
				for _, model in ipairs(ScanIslands()) do
					AddESP(model, model.Name, Color3.fromRGB(90, 160, 255))
					seen[model] = true
				end
			end
			if Settings.SeaBeastESP then
				for _, model in ipairs(ScanSeaBeasts()) do
					AddESP(model, model.Name, Color3.fromRGB(80, 200, 255))
					seen[model] = true
				end
			end
			if Settings.NPCEsp then
				for _, name in ipairs(GetNPCList()) do
					local model = FindNPCByName(name)
					if model and model.Parent then
						AddESP(model, name, Color3.fromRGB(200, 120, 255))
						seen[model] = true
					end
				end
			end
			for model in pairs(ESPObjects) do
				if not seen[model] or not model.Parent then
					RemoveESP(model)
				end
			end
			task.wait(2)
		end
	end
end

--// [20] Player mods ------------------------------------------------------------
local lastWalkSpeed = nil
local lastJumpPower = nil

local function PlayerModsLoop()
	while Alive() do
		local hum = GetHumanoid()
		if hum and hum.Health > 0 then
			if Settings.WalkSpeedOn then
				local ws = Settings.WalkSpeedValue
				if Settings.SafeMode then
					ws = math.min(ws, 40)
				end
				hum.WalkSpeed = ws
				lastWalkSpeed = ws
			elseif lastWalkSpeed ~= nil then
				hum.WalkSpeed = 16
				lastWalkSpeed = nil
			end
			if Settings.JumpPowerOn then
				local jp = Settings.JumpPowerValue
				if Settings.SafeMode then
					jp = math.min(jp, 120)
				end
				hum.UseJumpPower = true
				hum.JumpPower = jp
				lastJumpPower = jp
			elseif lastJumpPower ~= nil then
				hum.JumpPower = 50
				lastJumpPower = nil
			end
			if Settings.NoStun then
				pcall(function()
					hum:SetStateEnabled(Enum.HumanoidStateType.Ragdoll, false)
					hum:SetStateEnabled(Enum.HumanoidStateType.FallingDown, false)
					hum:SetStateEnabled(Enum.HumanoidStateType.GettingUp, false)
				end)
			end
		end
		task.wait(0.25)
	end
end

local flyVel, flyGyro = nil, nil

local function CleanupFly()
	if flyVel then
		pcall(function()
			flyVel:Destroy()
		end)
		flyVel = nil
	end
	if flyGyro then
		pcall(function()
			flyGyro:Destroy()
		end)
		flyGyro = nil
	end
end

local function FlyLoop()
	while Alive() do
		local char = GetCharacter()
		local hrp = GetRoot(char)
		local hum = GetHumanoid(char)
		if Settings.Fly and char and hrp and hum and hum.Health > 0 then
			if not flyVel or flyVel.Parent ~= hrp then
				CleanupFly()
				flyVel = Instance.new("BodyVelocity")
				flyVel.MaxForce = Vector3.new(100000, 100000, 100000)
				flyVel.P = 1000
				flyVel.Parent = hrp
				flyGyro = Instance.new("BodyGyro")
				flyGyro.MaxTorque = Vector3.new(100000, 100000, 100000)
				flyGyro.P = 1000
				flyGyro.Parent = hrp
			end
			local cam = workspace.CurrentCamera
			local move = Vector3.new(0, 0, 0)
			if cam then
				local cf = cam.CFrame
				if UserInputService:IsKeyDown(Enum.KeyCode.W) then
					move = move + (-cf.LookVector)
				end
				if UserInputService:IsKeyDown(Enum.KeyCode.S) then
					move = move + cf.LookVector
				end
				if UserInputService:IsKeyDown(Enum.KeyCode.A) then
					move = move + (-cf.RightVector)
				end
				if UserInputService:IsKeyDown(Enum.KeyCode.D) then
					move = move + cf.RightVector
				end
			end
			if UserInputService:IsKeyDown(Enum.KeyCode.Space) then
				move = move + Vector3.new(0, 1, 0)
			end
			if UserInputService:IsKeyDown(Enum.KeyCode.LeftControl) then
				move = move + Vector3.new(0, -1, 0)
			end
			if move.Magnitude > 0 then
				move = move.Unit
			end
			flyVel.Velocity = move * (Settings.SafeMode and math.min(Settings.FlySpeed, 80) or Settings.FlySpeed)
			if cam then
				flyGyro.CFrame = CFrame.lookAt(hrp.Position, hrp.Position + cam.CFrame.LookVector)
			end
		else
			CleanupFly()
		end
		task.wait()
	end
end

local noclipConn = RunService.Stepped:Connect(function()
	if not Alive() then
		if noclipConn then
			pcall(function()
				noclipConn:Disconnect()
			end)
		end
		return
	end
	if not Settings.Noclip then
		return
	end
	local char = GetCharacter()
	if char then
		for _, part in ipairs(char:GetChildren()) do
			if part:IsA("BasePart") then
				part.CanCollide = false
			end
		end
	end
end)

local infJumpConn = UserInputService.JumpRequest:Connect(function()
	if not Alive() then
		if infJumpConn then
			pcall(function()
				infJumpConn:Disconnect()
			end)
		end
		return
	end
	if Settings.InfiniteJump then
		local hum = GetHumanoid()
		if hum then
			pcall(function()
				hum:ChangeState(Enum.HumanoidStateType.Jumping)
			end)
		end
	end
end)

pcall(function()
	local VirtualUser = game:GetService("VirtualUser")
	Player.Idle:Connect(function()
		if Alive() and Settings.AntiAFK then
			pcall(function()
				VirtualUser:CaptureController()
				VirtualUser:ClickButton2(Vector2.new(0, 0))
			end)
		end
	end)
end)

--// [21] Fullbright -------------------------------------------------------------
local LightingDefaults = {}
pcall(function()
	LightingDefaults.FogEnd = Lighting.FogEnd
	LightingDefaults.FogStart = Lighting.FogStart
	LightingDefaults.Brightness = Lighting.Brightness
	LightingDefaults.GlobalShadows = Lighting.GlobalShadows
	LightingDefaults.ClockTime = Lighting.ClockTime
end)

local function ApplyFullbright(on)
	pcall(function()
		if on then
			Lighting.FogEnd = 1000000
			Lighting.FogStart = 0
			Lighting.Brightness = 2
			Lighting.GlobalShadows = false
			Lighting.ClockTime = 12
		else
			Lighting.FogEnd = LightingDefaults.FogEnd or 100000
			Lighting.FogStart = LightingDefaults.FogStart or 0
			Lighting.Brightness = LightingDefaults.Brightness or 1
			Lighting.GlobalShadows = LightingDefaults.GlobalShadows
			Lighting.ClockTime = LightingDefaults.ClockTime or 14
		end
	end)
end

--// [22] FPS Boost / Low Graphics (no-lag performance) ---------------------------
local boostApplied = false
local effectConn = nil

local function KillEffectsIn(instance, deep)
	local function kill(obj)
		pcall(function()
			if obj:IsA("ParticleEmitter") or obj:IsA("Trail") or obj:IsA("Beam") then
				obj.Enabled = false
			elseif obj:IsA("Fire") or obj:IsA("Smoke") or obj:IsA("Sparkles") then
				obj.Enabled = false
			elseif Settings.LowGraphics and (obj:IsA("Decal") or obj:IsA("Texture")) then
				obj.Texture = ""
			end
		end)
	end
	if deep then
		local count = 0
		for _, obj in ipairs(instance:GetDescendants()) do
			kill(obj)
			count = count + 1
			if count % 400 == 0 then
				task.wait() -- spread the sweep over frames
			end
		end
	else
		kill(instance)
	end
end

local function SetBoost(on)
	if on and not boostApplied then
		boostApplied = true
		SetStatus("🚀 FPS Boost: cleaning the map...")
		pcall(function()
			Lighting.GlobalShadows = false
			Lighting.FogEnd = 1000000
			Lighting.FogStart = 0
			workspace.Terrain.WaterWaveSize = 0
			workspace.Terrain.WaterWaveSpeed = 0
			workspace.Terrain.WaterReflectance = 0
			workspace.Terrain.WaterTransparency = 1
		end)
		KillEffectsIn(workspace, true)
		effectConn = workspace.DescendantAdded:Connect(function(obj)
			if Alive() and boostApplied then
				KillEffectsIn(obj, false)
			end
		end)
	elseif not on and boostApplied then
		boostApplied = false
		if effectConn then
			pcall(function()
				effectConn:Disconnect()
			end)
			effectConn = nil
		end
		ApplyFullbright(Settings.Fullbright)
	end
end

local function BoostLoop()
	while Alive() do
		SetBoost(Settings.FPSBoost or Settings.LowGraphics)
		task.wait(2)
	end
end

--// [23] Auto Buso Haki ---------------------------------------------------------
local function AutoBusoLoop()
	while Alive() do
		if Settings.AutoBuso then
			pcall(function()
				local char = GetCharacter()
				if char and not char:FindFirstChild("HasBuso") then
					InvokeCommF("Buso")
				end
			end)
			task.wait(2)
		else
			task.wait(0.5)
		end
	end
end

--// [24] Character respawn -------------------------------------------------------
local currentFlyChar = nil
Player.CharacterAdded:Connect(function(char)
	if not Alive() then
		return
	end
	currentQuestKey = nil
	questKillCount = 0
	questKillKey = nil
	if char ~= currentFlyChar then
		CleanupFly()
		currentFlyChar = char
	end
	task.delay(1, function()
		if Alive() then
			EquipSelected()
		end
	end)
end)

--// [25] Auto stats --------------------------------------------------------------
local function AutoStatsLoop()
	while Alive() do
		if Settings.AutoAddPoints then
			InvokeCommF("AddPoint", Settings.StatType, Settings.StatPoints)
			task.wait(3)
		else
			task.wait(0.5)
		end
	end
end

--// [26] Server / team / shop / codes -------------------------------------------
local function JoinTeam(teamName)
	InvokeCommF("SetTeam", teamName)
end

local function ServerHop()
	local ok = pcall(function()
		local url = "https://games.roblox.com/v1/games/" .. tostring(game.GameId) .. "/servers/Public?sortOrder=Asc&limit=100"
		local data = HttpService:JSONDecode(game:HttpGet(url))
		local jobs = {}
		if type(data) == "table" and type(data.data) == "table" then
			for _, server in ipairs(data.data) do
				if server.id and server.id ~= game.JobId then
					table.insert(jobs, server.id)
				end
			end
		end
		if #jobs > 0 then
			TeleportService:TeleportToPlaceInstance(game.PlaceId, jobs[math.random(1, #jobs)], Player)
		else
			TeleportService:Teleport(game.PlaceId, Player)
		end
	end)
	if not ok then
		pcall(function()
			TeleportService:Teleport(game.PlaceId, Player)
		end)
	end
end

local function Rejoin()
	pcall(function()
		TeleportService:Teleport(game.PlaceId, Player)
	end)
end

local function CopyToClipboard(text)
	local ok = false
	pcall(function()
		if setclipboard then
			setclipboard(text)
			ok = true
		elseif toclipboard then
			toclipboard(text)
			ok = true
		end
	end)
	return ok
end

-- Shop catalog: { label, remote, argument }
local ShopItems = {
	-- Swords / items (bought through the shop NPC)
	{ "Cutlass", "BuyItem", "Cutlass" },
	{ "Katana", "BuyItem", "Katana" },
	{ "Dual Katana", "BuyItem", "Dual Katana" },
	{ "Iron Mace", "BuyItem", "Iron Mace" },
	{ "Dual Flintlock", "BuyItem", "Dual Flintlock" },
	{ "Flintlock", "BuyItem", "Flintlock" },
	{ "Musket", "BuyItem", "Musket" },
	{ "Pipe", "BuyItem", "Pipe" },
	{ "Cannon", "BuyItem", "Cannon" },
	{ "Bisento", "BuyItem", "Bisento" },
	{ "Triple Katana", "BuyItem", "Triple Katana" },
	{ "Kabucha", "BuyItem", "Kabucha" },
	{ "Slingshot", "BuyItem", "Slingshot" },
	{ "Refined Slingshot", "BuyItem", "Refined Slingshot" },
	{ "Soul Cane", "BuyItem", "Soul Cane" },
	{ "Bazooka", "BuyItem", "Bazooka" },
	{ "Dark Dagger", "BuyItem", "Dark Dagger" },
	{ "Swordsman Hat", "BuyItem", "Swordsman Hat" },
	{ "Tomoe Ring", "BuyItem", "Tomoe Ring" },
	{ "Black Cape", "BuyItem", "Black Cape" },
	{ "Geppo", "BuyItem", "Geppo" },
	{ "Soru", "BuyItem", "Soru" },
	-- Fighting styles
	{ "Black Leg", "BuyBlackLeg" },
	{ "Death Step", "BuyDeathStep" },
	{ "Dragon Talon", "BuyDragonTalon" },
	{ "Electric Claw", "BuyElectricClaw" },
	{ "Electro", "BuyElectro" },
	{ "Fishman Karate", "BuyFishmanKarate" },
	{ "Godhuman", "BuyGodhuman" },
	{ "Sanguine Art", "BuySanguineArt" },
	{ "Sharkman Karate", "BuySharkmanKarate" },
	{ "Superhuman", "BuySuperhuman" },
	-- Misc
	{ "Buso Haki", "BuyHaki" },
	{ "Ken Haki", "BuyKen" },
	{ "Race Reroll", "BlackbeardReward", "Reroll" },
	{ "Reset Stats", "BlackbeardReward", "Refund" },
}
local ShopLookup = {}
for _, entry in ipairs(ShopItems) do
	ShopLookup[entry[1]] = entry
end

local function BuyShopItem(label)
	local entry = ShopLookup[label]
	if not entry then
		return false
	end
	if entry[2] == "BuyItem" then
		InvokeCommF("BuyItem", entry[3])
	elseif entry[2] == "BlackbeardReward" then
		InvokeCommF("BlackbeardReward", entry[3], "2")
	else
		InvokeCommF(entry[2])
	end
	return true
end

local function RedeemAllCodes()
	local src = HttpGet("Utils/BloxFruits/Codes.json")
	if not src then
		return 0
	end
	local ok, codes = pcall(function()
		return HttpService:JSONDecode(src)
	end)
	if not ok or type(codes) ~= "table" then
		return 0
	end
	local count = 0
	for _, code in ipairs(codes) do
		if type(code) == "string" then
			local trimmed = string.gsub(code, "^%s*(.-)%s*$", "%1")
			if trimmed ~= "" then
				InvokeCommF("Redeem", trimmed)
				count = count + 1
				task.wait(0.4)
			end
		end
	end
	return count
end

--// [27] Banner / logo assets ---------------------------------------------------
local function LoadImageAsset(url, filename)
	local ok, asset = pcall(function()
		if not writefile or not getcustomasset then
			return nil
		end
		local data = game:HttpGet(url)
		if not data or #data < 1000 then
			return nil
		end
		writefile(filename, data)
		return getcustomasset(filename)
	end)
	if ok and type(asset) == "string" and #asset > 0 then
		return asset
	end
	return nil
end

--// [27b] UI effects (v2.2.4) ---------------------------------------------------
-- BEGIN UI effects
local UIFX = {}

-- Screen point the window grows from: the floating logo's center (nil until it exists).
function UIFX.Origin()
	local btn = Gen.WalverToggleBtn
	if btn and btn.Parent then
		local p = btn.AbsolutePosition
		local s = btn.AbsoluteSize
		return Vector2.new(p.X + s.X / 2, p.Y + s.Y / 2)
	end
	return nil
end

-- Push the animation settings into the window. Safe to call at any time.
function UIFX.ApplyWindow(win)
	if not win or type(win.SetAnimation) ~= "function" then
		return
	end
	pcall(function()
		win:SetAnimation({
			Style = Settings.WindowAnimation,
			Speed = (tonumber(Settings.AnimationSpeed) or 100) / 100,
			Origin = UIFX.Origin,
			Elements = Settings.ElementFX == true,
		})
	end)
end

-- Idle glow on the floating button. Turning it off stops the glow.
function UIFX.ApplyFloating()
	local stroke = Gen.WalverToggleStroke
	if not stroke then
		return
	end
	if Gen.WalverToggleGlow then
		pcall(function()
			Gen.WalverToggleGlow:Cancel()
		end)
		Gen.WalverToggleGlow = nil
	end
	stroke.Transparency = 0
	if Settings.FloatingFX then
		local glow = game:GetService("TweenService"):Create(
			stroke,
			TweenInfo.new(1.6, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true),
			{ Transparency = 0.6 }
		)
		glow:Play()
		Gen.WalverToggleGlow = glow
	end
end
-- END UI effects

--// [28] UI bootstrap -----------------------------------------------------------
local Library = LoadLua("Library/main.luau")
if not Library or not Library.MakeWindow then
	warn("[Walver Hub] UI Library failed to load. Check your internet / executor HttpGet.")
	return nil
end

local Window = nil
do
	local attempts = 0
	while Alive() and not Window and attempts < 3 do
		attempts = attempts + 1
		local ok, res = pcall(function()
			return Library:MakeWindow({
				Title = "Walver Hub",
				SubTitle = "Blox Fruits  |  " .. VERSION .. "  |  " .. SeaNames[CurrentSea] .. "  |  " .. HubInfo.Executor,
				ScriptFolder = "WalverHub",
			})
		end)
		if ok then
			Window = res
		else
			warn("[Walver Hub] MakeWindow attempt " .. attempts .. " failed: " .. tostring(res))
			task.wait(1)
		end
	end
end
if not Window then
	warn("[Walver Hub] Could not create the window.")
	return nil
end

-- Theme: restore the saved choice (Settings > 🎨 Theme). Default: Nebula Violet.
do
	local saved = nil
	pcall(function()
		saved = Library.Flags["Walver_Theme"]
	end)
	local wanted = type(saved) == "string" and saved or Settings.Theme
	local themeOk, themeErr = pcall(function()
		Library:SetTheme(wanted)
	end)
	if not themeOk then
		RecordError("Theme", themeErr)
		pcall(function()
			Library:SetTheme("Nebula Violet")
		end)
	end
end

local function Notify(title, content, duration)
	pcall(function()
		Window:Notify({
			Title = title,
			Content = content,
			Duration = duration or 5,
		})
	end)
end

pcall(function()
	Window:NewMinimizer(Enum.KeyCode.RightControl)
end)
UIFX.ApplyWindow(Window)

-- Config bindings: sync saved flags back into Settings after the UI is built.
local Bindings = {}
local function Bind(setting, flag, apply)
	table.insert(Bindings, { setting = setting, flag = flag, apply = apply })
end

--// [29] Safety & watchdog loops -------------------------------------------------
local function ParseList(text)
	local out = {}
	for _, item in string.gmatch(tostring(text or ""), "[^,%s]+") do
		table.insert(out, string.lower(item))
	end
	return out
end

-- Staff = names / user IDs YOU configure (the game exposes no admin API).
local function IsStaff(plr)
	for _, needle in ipairs(ParseList(Settings.StaffNames)) do
		if string.lower(plr.Name) == needle or string.lower(plr.DisplayName) == needle then
			return true
		end
	end
	for _, idText in ipairs(ParseList(Settings.StaffUserIds)) do
		if tonumber(idText) == plr.UserId then
			return true
		end
	end
	return false
end

local function StaffWatchLoop()
	while Alive() do
		if Settings.AutoLeaveOnStaff or Settings.AutoRejoinOnStaff then
			pcall(function()
				for _, plr in ipairs(Players:GetPlayers()) do
					if plr ~= Player and IsStaff(plr) then
						local action = Settings.AutoRejoinOnStaff and "rejoining..." or "leaving!"
						SetStatus("🛡️ Staff detected: " .. plr.Name .. " — " .. action)
						Notify("🛡️ Walver Safety", "Staff joined: " .. plr.Name .. ". " .. action, 5)
						task.wait(1)
						if Settings.AutoRejoinOnStaff then
							Rejoin()
						else
							pcall(function()
								Player:Kick("Walver Hub 🛡️: staff joined — auto-left to protect your account.")
							end)
						end
						return
					end
				end
			end)
		end
		task.wait(5)
	end
end

-- Long sessions look suspicious: optionally rejoin after X hours (config is
-- kept by the loader's queue-on-teleport, so farming continues).
local function SessionRefreshLoop()
	while Alive() do
		if Settings.AutoRejoinHours then
			local uptime = tick() - StartTick
			if uptime >= Settings.RejoinHours * 3600 then
				SetStatus("🔄 Session refresh: rejoining after " .. tostring(Settings.RejoinHours) .. "h of farming")
				task.wait(1)
				Rejoin()
			end
		end
		task.wait(30)
	end
end

--// [30c] Item insurance (v2.3.0) ----------------------------------------------
-- You list items to insure. If a listed item is missing from your backpack and
-- your character for 3 checks in a row (about 9s), the hub recovers it with the
-- method you pick. Items are matched by name part, case-insensitive.
-- "Dragon Talon, Kitsune" -> { "dragon talon", "kitsune" }
function Diag.Insure.Split(text)
	local out, seen = {}, {}
	for part in string.gmatch(tostring(text or ""), "[^,]+") do
		local term = string.lower(part:match("^%s*(.-)%s*$"))
		if term ~= "" and not seen[term] then
			seen[term] = true
			table.insert(out, term)
		end
	end
	return out
end

-- Names of every tool in the backpack and the character, lowercased.
function Diag.Insure.Owned()
	local names = {}
	local function add(container)
		if container then
			for _, item in ipairs(container:GetChildren()) do
				if item:IsA("Tool") then
					table.insert(names, string.lower(item.Name))
				end
			end
		end
	end
	add(Player:FindFirstChild("Backpack"))
	add(GetCharacter())
	return names
end

-- Save the insurance list through the library flags so it persists.
function Diag.Insure.Save(text)
	Settings.InsuranceItems = text
	pcall(function()
		Library.Flags["Walver_InsuranceItems"] = text
	end)
end

function Diag.Insure.Add(name)
	local term = string.lower(tostring(name or ""):match("^%s*(.-)%s*$"))
	if term == "" then
		return false
	end
	for _, existing in ipairs(Diag.Insure.Split(Settings.InsuranceItems)) do
		if existing == term then
			return false
		end
	end
	local list = Settings.InsuranceItems
	if list ~= "" then
		list = list .. ", "
	end
	Diag.Insure.Save(list .. tostring(name):match("^%s*(.-)%s*$"))
	return true
end

function Diag.Insure.Check()
	local insure = Diag.Insure
	local terms = Diag.Insure.Split(Settings.InsuranceItems)
	local char = GetCharacter()
	local hum = GetHumanoid(char)
	local backpack = Player:FindFirstChild("Backpack")
	if #terms == 0 or not char or not hum or hum.Health <= 0 or not backpack then
		-- Nothing to check, or the character is loading or dead. That is not a loss.
		return
	end

	local owned = Diag.Insure.Owned()
	local missing = {}
	for _, term in ipairs(terms) do
		local found = false
		for _, name in ipairs(owned) do
			if string.find(name, term, 1, true) then
				found = true
				break
			end
		end
		if found then
			insure.Misses[term] = 0
			insure.Status[term] = "✅ owned"
			if insure.Notified[term] then
				insure.Notified[term] = nil
				Notify("🛡️ Insurance", "Recovered: " .. term, 5)
			end
		else
			insure.Misses[term] = (insure.Misses[term] or 0) + 1
			if insure.Misses[term] >= Diag.Insure.MissesToLoss then
				table.insert(missing, term)
				insure.Status[term] = "⚠️ MISSING - recovering"
				if not insure.Notified[term] then
					insure.Notified[term] = true
					Notify("🛡️ Insurance", "Missing: " .. term .. ". Recovering with " .. Settings.InsuranceMethod .. ".", 6)
				end
			else
				insure.Status[term] = "❔ not found, checking again"
			end
		end
	end
	insure.Missing = missing
	insure.Recovering = #missing > 0
	if insure.Recovering then
		SetStatus("🛡️ Insurance: recovering " .. table.concat(missing, ", ") .. " (" .. Settings.InsuranceMethod .. ")")
	end
end

function Diag.Insure.Refresh()
	local insure = Diag.Insure
	if not insure.Para then
		return
	end
	local lines = {}
	for _, term in ipairs(Diag.Insure.Split(Settings.InsuranceItems)) do
		table.insert(lines, term .. ": " .. (insure.Status[term] or "waiting"))
	end
	local text = "Off"
	if Settings.InsuranceOn then
		text = #lines > 0 and table.concat(lines, "\n") or "No items listed. Add one above."
	elseif #lines > 0 then
		text = "Off (turn on Insurance to protect):\n" .. table.concat(lines, "\n")
	end
	pcall(function()
		insure.Para.DESCRIPTION_LABEL.Text = text
	end)
end

function Diag.Insure.Loop()
	while Alive() do
		local insure = Diag.Insure
		if Settings.InsuranceOn then
			local ok, err = pcall(Diag.Insure.Check)
			if not ok then
				RecordError("Insurance", err)
			end
		else
			insure.Recovering = false
			insure.Missing = {}
			insure.Misses = {}
			insure.Notified = {}
		end
		pcall(Diag.Insure.Refresh)
		task.wait(Diag.Insure.CheckSeconds)
	end
end

-- FPS watchdog: if FPS stays under the limit for ~1 minute, hop servers.
local function FPSWatchLoop()
	local lowStreak = 0
	while Alive() do
		if Settings.FPSWatch then
			if HubInfo.FPS > 0 and HubInfo.FPS < Settings.FPSLimit then
				lowStreak = lowStreak + 1
				if lowStreak >= 12 then
					lowStreak = 0
					SetStatus("🐌 FPS below " .. tostring(Settings.FPSLimit) .. " for a minute — hopping servers")
					task.wait(1)
					ServerHop()
				end
			else
				lowStreak = 0
			end
		else
			lowStreak = 0
		end
		task.wait(5)
	end
end

-- Sea travel (remotes mined from the game: TravelMain / TravelDressrosa / TravelZou)
-- Sea travel. The server answers the Travel remote and then moves the player to
-- the other sea's place, which restarts the script there (the loader re-queues
-- it). If the place does not change, the server refused, so we say why and retry.
local TravelBusy = false
local function TravelToSea(sea)
	if TravelBusy then
		Notify("Walver Hub", "A sea travel is already in progress", 3)
		return
	end
	if sea == CurrentSea then
		Notify("Walver Hub", "You are already in " .. SeaNames[sea], 3)
		return
	end
	local suffix = SeaRemoteSuffix[sea]
	if not suffix then
		return
	end
	if not CommF_ then
		Notify("Walver Hub", "Travel remote not found. Rejoin and try again.", 6)
		RecordError("Travel", "CommF_ missing")
		return
	end
	TravelBusy = true
	task.spawn(function()
		local startPlace = game.PlaceId
		for attempt = 1, 2 do
			Notify("Walver Hub", "Traveling to " .. SeaNames[sea] .. " (attempt " .. attempt .. ")...", 4)
			SetStatus("🚢 Traveling to " .. SeaNames[sea] .. "...")
			local result = InvokeCommF("Travel" .. suffix)
			local waited = 0
			while waited < 8 and game.PlaceId == startPlace do
				task.wait(1)
				waited = waited + 1
			end
			if game.PlaceId ~= startPlace then
				Notify("Walver Hub", "Arrived. If the hub does not reload, execute it again.", 6)
				break
			end
			RecordError("Travel", "server did not change sea (result: " .. tostring(result) .. ")")
			if attempt == 2 then
				Notify("Walver Hub", "Travel refused. Check the level and story requirements for " .. SeaNames[sea] .. ".", 8)
			end
		end
		TravelBusy = false
	end)
end

--// ---- ⭐ INFO TAB (top) ----
local InfoTab = Window:MakeTab({ Name = "⭐ Info", Icon = "gem" })

local infoTitle = InfoTab:AddParagraph("⭐ WALVER HUB " .. VERSION, SeaNames[CurrentSea] .. " | " .. HubInfo.Executor .. " | The script auto-updates every time you execute.")

-- Banner image injected into the tab container (falls back silently).
do
	local container = nil
	pcall(function()
		if infoTitle and infoTitle.DESTROY_ELEMENT and infoTitle.DESTROY_ELEMENT.Parent then
			container = infoTitle.DESTROY_ELEMENT.Parent
		end
	end)
	local bannerAsset = LoadImageAsset(BASE_URL .. "Assets/Banner.png", "walver_banner.png")
	if container and bannerAsset then
		pcall(function()
			local img = Instance.new("ImageLabel")
			img.Name = "WalverBanner"
			img.BackgroundTransparency = 1
			img.Size = UDim2.new(1, 0, 0, 92)
			img.Image = bannerAsset
			img.ScaleType = Enum.ScaleType.Fit
			img.Parent = container
		end)
	end
end

InfoTab:AddSection("📌 Status — what the hub is doing right now")
local statusPara = InfoTab:AddParagraph("Status", HubStatus)

InfoTab:AddSection("👤 Player Profile")
local profilePara = InfoTab:AddParagraph("You", "Loading...")

InfoTab:AddSection("🌍 Server Info")
local serverPara = InfoTab:AddParagraph("Server", "Loading...")

-- Plain-text health report: pasted into Discord when something doesn't work.
local function BuildDiagReport()
	local lines = {}
	local function add(text)
		table.insert(lines, text)
	end
	add("Walver Hub " .. VERSION .. " | " .. tostring(CurrentSea and SeaNames[CurrentSea] or "Unknown sea") .. " | " .. HubInfo.Executor)
	add("PlaceId " .. tostring(game.PlaceId) .. " | Players " .. tostring(#Players:GetPlayers()) .. " | Ping " .. tostring(HubInfo.Ping) .. "ms")
	add("Remotes: " .. (CommF_ and "CommF_ found" or "CommF_ MISSING (quests, stats and travel will not work)"))
	local enemies = GetEnemiesFolder()
	add("Enemies folder: " .. (enemies and (tostring(#enemies:GetChildren()) .. " models") or "MISSING"))
	local char = GetCharacter()
	local hum = GetHumanoid(char)
	add("Character: " .. (char and "found" or "missing") .. " | Health " .. (hum and tostring(math.floor(hum.Health)) or "n/a"))
	local tool = GetEquippedTool()
	add("Weapon: " .. (tool and tool.Name or "none equipped"))
	local atk = Diag.Attacks
	add("Attacks: " .. tostring(atk.ok) .. " ok, " .. tostring(atk.fail) .. " failed | last: " .. tostring(atk.last) .. (atk.lastAt > 0 and (" (" .. tostring(math.floor(tick() - atk.lastAt)) .. "s ago)") or ""))
	add("Low-HP escape: " .. (Escaping and "ACTIVE (healing, combat paused)" or ("ready at " .. tostring(Settings.EscapeHPPercent) .. "% HP")))
	local running = 0
	for _, on in pairs(Diag.Running) do
		if on then
			running = running + 1
		end
	end
	add("Loops running: " .. tostring(running) .. "/15")
	add("Status: " .. tostring(HubStatus))
	if #Diag.Errors == 0 then
		add("Recent errors: none")
	else
		add("Recent errors (newest first):")
		for i, e in ipairs(Diag.Errors) do
			if i > 5 then
				break
			end
			add("  [" .. e.source .. "] " .. string.sub(e.text, 1, 160))
		end
	end
	return table.concat(lines, "\n")
end

InfoTab:AddSection("📊 Session Stats")
local sessionPara = InfoTab:AddParagraph("This session", "Starting...")

InfoTab:AddSection("🛡️ Protection")
local protectPara = InfoTab:AddParagraph("Active safety", "Loading...")

InfoTab:AddSection("🩺 Diagnostics")
local diagPara = InfoTab:AddParagraph("Health check", "Checking...")
InfoTab:AddButton({
	Name = "📋 Copy Diagnostics Report",
	Description = "Copies the health report. Paste it in Discord when a feature doesn't work.",
	Callback = function()
		if CopyToClipboard(BuildDiagReport()) then
			Notify("Walver Hub", "Diagnostics copied to clipboard.", 4)
		else
			Notify("Walver Hub", "Clipboard not supported by this executor. Read the Health check instead.", 6)
		end
	end,
})

InfoTab:AddSection("💬 Community")
pcall(function()
	InfoTab:AddDiscordInvite({
		Name = "Walver Hub | Discord",
		Invite = "https://dc.gg/walvers",
		Banner = Color3.fromRGB(124, 92, 255),
	})
end)

InfoTab:AddSection("🔗 Quick Links")
InfoTab:AddButton({
	Name = "📋 Copy Loadstring",
	Description = "Copies the always-up-to-date loadstring",
	Callback = function()
		if CopyToClipboard('loadstring(game:HttpGet("https://walver-hub.vercel.app/api/lua?file=main.luau"))()') then
			Notify("Walver Hub", "Loadstring copied to clipboard!", 3)
		else
			Notify("Walver Hub", "Clipboard not supported on this executor.", 3)
		end
	end,
})
InfoTab:AddButton({
	Name = "🆔 Copy Job ID",
	Description = "Share your server's Job ID",
	Callback = function()
		if CopyToClipboard(game.JobId) then
			Notify("Walver Hub", "Job ID copied!", 3)
		else
			Notify("Walver Hub", "Clipboard not supported.", 3)
		end
	end,
})
InfoTab:AddButton({
	Name = "💬 Copy Discord Invite",
	Callback = function()
		if CopyToClipboard("https://dc.gg/walvers") then
			Notify("Walver Hub", "Discord invite copied!", 3)
		else
			Notify("Walver Hub", "Clipboard not supported.", 3)
		end
	end,
})

--// ---- ⚔️ MAIN TAB ----
local MainTab = Window:MakeTab({ Name = "⚔️ Main", Icon = "sword" })

MainTab:AddSection("⚔️ Auto Farm")
MainTab:AddToggle({
	Name = "⚔️ Auto Farm Level",
	Description = "Accepts the quest for your level and farms that enemy",
	Default = Settings.AutoFarmLevel,
	Flag = "Walver_AutoFarmLevel",
	Callback = function(v)
		Settings.AutoFarmLevel = v
	end,
})
Bind("AutoFarmLevel", "Walver_AutoFarmLevel")
MainTab:AddToggle({
	Name = "🎯 Auto Farm Nearest",
	Description = "Attacks the closest enemy (no quest needed)",
	Default = Settings.AutoFarmNearest,
	Flag = "Walver_AutoFarmNearest",
	Callback = function(v)
		Settings.AutoFarmNearest = v
	end,
})
Bind("AutoFarmNearest", "Walver_AutoFarmNearest")
MainTab:AddToggle({
	Name = "🖱️ Auto Click",
	Description = "Repeatedly clicks to attack while farming",
	Default = Settings.AutoClick,
	Flag = "Walver_AutoClick",
	Callback = function(v)
		Settings.AutoClick = v
	end,
})
Bind("AutoClick", "Walver_AutoClick")
MainTab:AddToggle({
	Name = "🧲 Bring Mobs",
	Description = "Pulls same-name enemies to the one you are attacking",
	Default = Settings.BringMobs,
	Flag = "Walver_BringMobs",
	Callback = function(v)
		Settings.BringMobs = v
	end,
})
Bind("BringMobs", "Walver_BringMobs")
MainTab:AddSlider({
	Name = "🧲 Bring Distance",
	Description = "Max studs away mobs are pulled from",
	Min = 50,
	Max = 500,
	Increment = 10,
	Default = Settings.BringDistance,
	Flag = "Walver_BringDistance",
	Callback = function(v)
		Settings.BringDistance = v
	end,
})
Bind("BringDistance", "Walver_BringDistance")
MainTab:AddSlider({
	Name = "🛫 Farm Height",
	Description = "How high above the enemy you hover while farming",
	Min = 0,
	Max = 100,
	Increment = 1,
	Default = Settings.FarmHeight,
	Flag = "Walver_FarmHeight",
	Callback = function(v)
		Settings.FarmHeight = v
	end,
})
Bind("FarmHeight", "Walver_FarmHeight")
MainTab:AddButton({
	Name = "🎯 Teleport To Target Enemy",
	Description = "Instantly moves above the quest/nearest enemy",
	Callback = function()
		task.spawn(function()
			local target, name = FindTarget()
			local root = target and (EnemyRoot(target) or ModelPart(target))
			local hrp = GetRoot()
			if root and hrp then
				MoveNear(root.Position + Vector3.new(0, Settings.FarmHeight, 0))
				Notify("Walver Hub", "Teleported to " .. tostring(name), 3)
			else
				Notify("Walver Hub", "No enemy found right now.", 3)
			end
		end)
	end,
})

MainTab:AddSection("⚔️ Weapons")
local weaponDropdown = MainTab:AddDropdown({
	Name = "⚔️ Select Tool",
	Description = "Weapon used by Auto Farm / Kill Aura / Auto Click",
	Options = GetWeaponOptions(),
	Default = "None",
	Flag = "Walver_Weapon",
	Callback = function(v)
		Settings.Weapon = v
		EquipSelected()
	end,
})
Bind("Weapon", "Walver_Weapon", function()
	EquipSelected()
end)
MainTab:AddButton({
	Name = "🔄 Refresh Weapons",
	Description = "Re-scan your backpack for tools",
	Callback = function()
		task.spawn(function()
			pcall(function()
				weaponDropdown:Clear()
			end)
			local opts = GetWeaponOptions()
			pcall(function()
				weaponDropdown:Add(table.unpack(opts))
			end)
			Notify("Walver Hub", "Weapons list refreshed.", 3)
		end)
	end,
})

MainTab:AddSection("🧠 Auto Stats")
MainTab:AddDropdown({
	Name = "🧠 Stat",
	Description = "Stat points are added to",
	Options = { "Melee", "Defense", "Sword", "Gun", "Demon Fruit" },
	Default = Settings.StatType,
	Flag = "Walver_StatType",
	Callback = function(v)
		Settings.StatType = v
	end,
})
Bind("StatType", "Walver_StatType")
MainTab:AddSlider({
	Name = "📊 Points Per Click",
	Min = 10,
	Max = 1000,
	Increment = 10,
	Default = Settings.StatPoints,
	Flag = "Walver_StatPoints",
	Callback = function(v)
		Settings.StatPoints = v
	end,
})
Bind("StatPoints", "Walver_StatPoints")
MainTab:AddToggle({
	Name = "🧠 Auto Add Points",
	Description = "Repeatedly spends points on the selected stat",
	Default = Settings.AutoAddPoints,
	Flag = "Walver_AutoAddPoints",
	Callback = function(v)
		Settings.AutoAddPoints = v
	end,
})
Bind("AutoAddPoints", "Walver_AutoAddPoints")
MainTab:AddButton({
	Name = "⚡ Add Points Now",
	Callback = function()
		InvokeCommF("AddPoint", Settings.StatType, Settings.StatPoints)
		Notify("Walver Hub", "Added " .. tostring(Settings.StatPoints) .. " to " .. Settings.StatType, 4)
	end,
})

--// ---- 💥 COMBAT TAB ----
local CombatTab = Window:MakeTab({ Name = "💥 Combat", Icon = "crosshair" })

CombatTab:AddSection("💥 Kill Aura")
CombatTab:AddToggle({
	Name = "💥 Kill Aura",
	Description = "Pulls every enemy near you into range and attacks",
	Default = Settings.KillAura,
	Flag = "Walver_KillAura",
	Callback = function(v)
		Settings.KillAura = v
	end,
})
Bind("KillAura", "Walver_KillAura")
CombatTab:AddSlider({
	Name = "💥 Kill Aura Range",
	Description = "Studs around you that count as 'in range'",
	Min = 10,
	Max = 300,
	Increment = 5,
	Default = Settings.KillAuraRange,
	Flag = "Walver_KillAuraRange",
	Callback = function(v)
		Settings.KillAuraRange = v
	end,
})
Bind("KillAuraRange", "Walver_KillAuraRange")

CombatTab:AddSection("🔫 Bounty Hunter")
CombatTab:AddToggle({
	Name = "🔫 Auto Farm Players (Bounty)",
	Description = "Hunts the nearest player and fights them",
	Default = Settings.AutoFarmPlayers,
	Flag = "Walver_AutoFarmPlayers",
	Callback = function(v)
		Settings.AutoFarmPlayers = v
	end,
})
Bind("AutoFarmPlayers", "Walver_AutoFarmPlayers")
CombatTab:AddSlider({
	Name = "🛫 Hunter Height",
	Description = "How high above the target player you hover",
	Min = 5,
	Max = 60,
	Increment = 1,
	Default = Settings.PlayerHeight,
	Flag = "Walver_PlayerHeight",
	Callback = function(v)
		Settings.PlayerHeight = v
	end,
})
Bind("PlayerHeight", "Walver_PlayerHeight")

CombatTab:AddSection("🌀 Skills & Haki")
CombatTab:AddToggle({
	Name = "🌀 Use Skills",
	Description = "Presses the selected skill keys while farming",
	Default = Settings.UseSkills,
	Flag = "Walver_UseSkills",
	Callback = function(v)
		Settings.UseSkills = v
	end,
})
Bind("UseSkills", "Walver_UseSkills")
CombatTab:AddDropdown({
	Name = "🎮 Skill Keys",
	Description = "Which keys count as skills",
	Options = { "Z", "X", "C", "V", "F" },
	Default = { "Z", "X", "C", "V", "F" },
	MultiSelect = true,
	Flag = "Walver_SkillKeys",
	Callback = function(v)
		local map = {}
		if type(v) == "table" then
			for _, key in ipairs(v) do
				map[key] = true
			end
		end
		Settings.SkillKeys = map
	end,
})
Bind("SkillKeys", "Walver_SkillKeys")
CombatTab:AddToggle({
	Name = "🥋 Auto Buso Haki",
	Description = "Turns Buso Haki on automatically (needs it unlocked)",
	Default = Settings.AutoBuso,
	Flag = "Walver_AutoBuso",
	Callback = function(v)
		Settings.AutoBuso = v
	end,
})
Bind("AutoBuso", "Walver_AutoBuso")

--// ---- 💀 BOSS TAB ----
local BossTab = Window:MakeTab({ Name = "💀 Boss", Icon = "skull" })

BossTab:AddSection("💀 Boss Farm")
local bossOptions = { "None" }
for _, name in ipairs(BossList) do
	table.insert(bossOptions, name)
end
local bossDropdown = BossTab:AddDropdown({
	Name = "💀 Boss",
	Description = "Pick a boss, or None to attack any known boss nearby",
	Options = bossOptions,
	Default = Settings.BossName,
	Flag = "Walver_BossName",
	Callback = function(v)
		Settings.BossName = v
	end,
})
Bind("BossName", "Walver_BossName")
BossTab:AddToggle({
	Name = "💀 Auto Boss Farm",
	Description = "Farms the selected boss (or any boss in the list)",
	Default = Settings.AutoBoss,
	Flag = "Walver_AutoBoss",
	Callback = function(v)
		Settings.AutoBoss = v
	end,
})
Bind("AutoBoss", "Walver_AutoBoss")
BossTab:AddButton({
	Name = "🔄 Refresh Bosses",
	Description = "Adds bosses currently in the server to the list",
	Callback = function()
		task.spawn(function()
			local folder = GetEnemiesFolder()
			local added = 0
			if folder then
				for _, model in ipairs(folder:GetChildren()) do
					if not BossSet[model.Name] and TargetAlive(model) then
						BossSet[model.Name] = true
						table.insert(BossList, model.Name)
						pcall(function()
							bossDropdown:Add(model.Name)
						end)
						added = added + 1
					end
				end
			end
			Notify("Walver Hub", "Boss list refreshed. Added " .. tostring(added) .. ".", 3)
		end)
	end,
})

BossTab:AddSection("🍰 Cake Prince Progress")
if CurrentSea == 3 then
	BossTab:AddToggle({
		Name = "🍰 Farm Cake Mobs (Prince Progress)",
		Description = "Kills Head Baker / Baking Staff / Cake Guard / Cookie Crafter to fill the Cake Prince spawn bar",
		Default = Settings.CakeProgress,
		Flag = "Walver_CakeProgress",
		Callback = function(v)
			Settings.CakeProgress = v
		end,
	})
	Bind("CakeProgress", "Walver_CakeProgress")
else
	BossTab:AddParagraph("🍰 Cake Prince Progress", "Cake mobs only exist in the Third Sea — this section activates automatically when you travel there.")
end

BossTab:AddSection("👾 Elite / Sea Beast")
BossTab:AddToggle({
	Name = "👾 Auto Elite Hunter",
	Description = "Farms elite enemies (name contains 'Elite')",
	Default = Settings.AutoElite,
	Flag = "Walver_AutoElite",
	Callback = function(v)
		Settings.AutoElite = v
	end,
})
Bind("AutoElite", "Walver_AutoElite")
BossTab:AddToggle({
	Name = "🐙 Auto Sea Beast",
	Description = "Farms the nearest sea beast",
	Default = Settings.AutoSeaBeast,
	Flag = "Walver_AutoSeaBeast",
	Callback = function(v)
		Settings.AutoSeaBeast = v
	end,
})
Bind("AutoSeaBeast", "Walver_AutoSeaBeast")
BossTab:AddTextBox({
	Name = "🐙 Sea Beast Filter",
	Description = "Comma-separated name parts (e.g. Leviathan). Empty = any sea beast",
	Default = Settings.SeaBeastFilter,
	Placeholder = "Leviathan, Sea Beast",
	Flag = "Walver_SeaBeastFilter",
	Callback = function(v)
		Settings.SeaBeastFilter = v
	end,
})
Bind("SeaBeastFilter", "Walver_SeaBeastFilter")
BossTab:AddSlider({
	Name = "🐙 Sea Beast Hover Height",
	Description = "Studs above the sea beast while you attack",
	Min = 10,
	Max = 150,
	Increment = 5,
	Default = Settings.SeaBeastHeight,
	Flag = "Walver_SeaBeastHeight",
	Callback = function(v)
		Settings.SeaBeastHeight = v
	end,
})
Bind("SeaBeastHeight", "Walver_SeaBeastHeight")
BossTab:AddSlider({
	Name = "⏱️ Sea Beast Max Fight (s)",
	Description = "Skip a sea beast that takes longer than this",
	Min = 60,
	Max = 600,
	Increment = 30,
	Default = Settings.SeaBeastFightLimit,
	Flag = "Walver_SeaBeastFightLimit",
	Callback = function(v)
		Settings.SeaBeastFightLimit = v
	end,
})
Bind("SeaBeastFightLimit", "Walver_SeaBeastFightLimit")
BossTab:AddToggle({
	Name = "⛵ Auto Sea Event",
	Description = "Farms sea event enemies (names below). Names are a best guess - check them in game",
	Default = Settings.AutoSeaEvent,
	Flag = "Walver_AutoSeaEvent",
	Callback = function(v)
		Settings.AutoSeaEvent = v
	end,
})
Bind("AutoSeaEvent", "Walver_AutoSeaEvent")
BossTab:AddTextBox({
	Name = "⛵ Sea Event Names",
	Description = "Comma-separated name parts to farm during sea events",
	Default = Settings.SeaEventNames,
	Placeholder = "Shark, Piranha, Ghost Ship",
	Flag = "Walver_SeaEventNames",
	Callback = function(v)
		Settings.SeaEventNames = v
	end,
})
Bind("SeaEventNames", "Walver_SeaEventNames")

BossTab:AddSection("🧟 Kill Specific Mob")
BossTab:AddTextBox({
	Name = "🧟 Mob Name",
	Description = "Exact enemy name (e.g. Bandit, Sea Soldier)",
	Default = Settings.KillMobName,
	Placeholder = "Enemy name",
	Flag = "Walver_KillMobName",
	Callback = function(v)
		Settings.KillMobName = v
	end,
})
Bind("KillMobName", "Walver_KillMobName")
BossTab:AddToggle({
	Name = "🧟 Auto Kill Mob",
	Description = "Farms the mob named above (teleports to its spawn)",
	Default = Settings.AutoKillMob,
	Flag = "Walver_AutoKillMob",
	Callback = function(v)
		Settings.AutoKillMob = v
	end,
})
Bind("AutoKillMob", "Walver_AutoKillMob")

--// ---- 🏃 PLAYER TAB ----
local PlayerTab = Window:MakeTab({ Name = "🏃 Player", Icon = "user" })

PlayerTab:AddSection("🏃 Movement")
PlayerTab:AddToggle({
	Name = "🏃 WalkSpeed",
	Default = Settings.WalkSpeedOn,
	Flag = "Walver_WalkSpeedOn",
	Callback = function(v)
		Settings.WalkSpeedOn = v
	end,
})
Bind("WalkSpeedOn", "Walver_WalkSpeedOn")
PlayerTab:AddSlider({
	Name = "🏃 WalkSpeed Value",
	Min = 16,
	Max = 500,
	Increment = 1,
	Default = Settings.WalkSpeedValue,
	Flag = "Walver_WalkSpeedValue",
	Callback = function(v)
		Settings.WalkSpeedValue = v
	end,
})
Bind("WalkSpeedValue", "Walver_WalkSpeedValue")
PlayerTab:AddToggle({
	Name = "🦘 JumpPower",
	Default = Settings.JumpPowerOn,
	Flag = "Walver_JumpPowerOn",
	Callback = function(v)
		Settings.JumpPowerOn = v
	end,
})
Bind("JumpPowerOn", "Walver_JumpPowerOn")
PlayerTab:AddSlider({
	Name = "🦘 JumpPower Value",
	Min = 50,
	Max = 500,
	Increment = 5,
	Default = Settings.JumpPowerValue,
	Flag = "Walver_JumpPowerValue",
	Callback = function(v)
		Settings.JumpPowerValue = v
	end,
})
Bind("JumpPowerValue", "Walver_JumpPowerValue")
PlayerTab:AddToggle({
	Name = "🕊️ Fly",
	Description = "WASD + Space/Ctrl to fly around",
	Default = Settings.Fly,
	Flag = "Walver_Fly",
	Callback = function(v)
		Settings.Fly = v
	end,
})
Bind("Fly", "Walver_Fly")
PlayerTab:AddSlider({
	Name = "🕊️ Fly Speed",
	Min = 10,
	Max = 300,
	Increment = 5,
	Default = Settings.FlySpeed,
	Flag = "Walver_FlySpeed",
	Callback = function(v)
		Settings.FlySpeed = v
	end,
})
Bind("FlySpeed", "Walver_FlySpeed")
PlayerTab:AddToggle({
	Name = "👻 Noclip",
	Description = "Walk through walls",
	Default = Settings.Noclip,
	Flag = "Walver_Noclip",
	Callback = function(v)
		Settings.Noclip = v
	end,
})
Bind("Noclip", "Walver_Noclip")
PlayerTab:AddToggle({
	Name = "🦘 Infinite Jump",
	Default = Settings.InfiniteJump,
	Flag = "Walver_InfiniteJump",
	Callback = function(v)
		Settings.InfiniteJump = v
	end,
})
Bind("InfiniteJump", "Walver_InfiniteJump")

PlayerTab:AddSection("🛡️ Other")
PlayerTab:AddToggle({
	Name = "🛡️ No Stun",
	Description = "Disables ragdoll / knockdown states",
	Default = Settings.NoStun,
	Flag = "Walver_NoStun",
	Callback = function(v)
		Settings.NoStun = v
	end,
})
Bind("NoStun", "Walver_NoStun")
PlayerTab:AddToggle({
	Name = "💤 Anti AFK",
	Description = "Stops the 20 minute idle kick",
	Default = Settings.AntiAFK,
	Flag = "Walver_AntiAFK",
	Callback = function(v)
		Settings.AntiAFK = v
	end,
})
Bind("AntiAFK", "Walver_AntiAFK")
PlayerTab:AddButton({
	Name = "💀 Reset Character",
	Description = "Respawn (stuck? use this)",
	Callback = function()
		pcall(function()
			Player.Character:BreakJoints()
		end)
	end,
})

--// ---- 👁️ ESP TAB ----
local ESPTab = Window:MakeTab({ Name = "👁️ ESP", Icon = "eye" })

ESPTab:AddSection("🔆 Visuals")
ESPTab:AddToggle({
	Name = "🔆 Fullbright",
	Description = "Brightens the map and removes fog",
	Default = Settings.Fullbright,
	Flag = "Walver_Fullbright",
	Callback = function(v)
		Settings.Fullbright = v
		ApplyFullbright(v)
	end,
})
Bind("Fullbright", "Walver_Fullbright", function(v)
	ApplyFullbright(v)
end)

ESPTab:AddSection("👁️ ESP")
ESPTab:AddToggle({
	Name = "🔴 Player ESP",
	Description = "Highlights players and shows bounty",
	Default = Settings.PlayerESP,
	Flag = "Walver_PlayerESP",
	Callback = function(v)
		Settings.PlayerESP = v
	end,
})
Bind("PlayerESP", "Walver_PlayerESP")
ESPTab:AddToggle({
	Name = "🟠 Enemy ESP",
	Description = "Highlights enemies with remaining HP",
	Default = Settings.EnemyESP,
	Flag = "Walver_EnemyESP",
	Callback = function(v)
		Settings.EnemyESP = v
	end,
})
Bind("EnemyESP", "Walver_EnemyESP")
ESPTab:AddToggle({
	Name = "🟢 Fruit ESP",
	Description = "Highlights devil fruits on the ground",
	Default = Settings.FruitESP,
	Flag = "Walver_FruitESP",
	Callback = function(v)
		Settings.FruitESP = v
	end,
})
Bind("FruitESP", "Walver_FruitESP")
ESPTab:AddToggle({
	Name = "🟡 Chest ESP",
	Description = "Highlights chests",
	Default = Settings.ChestESP,
	Flag = "Walver_ChestESP",
	Callback = function(v)
		Settings.ChestESP = v
	end,
})
Bind("ChestESP", "Walver_ChestESP")
ESPTab:AddToggle({
	Name = "🔵 Island ESP",
	Description = "Highlights islands / locations",
	Default = Settings.IslandESP,
	Flag = "Walver_IslandESP",
	Callback = function(v)
		Settings.IslandESP = v
	end,
})
Bind("IslandESP", "Walver_IslandESP")
ESPTab:AddToggle({
	Name = "🩵 Sea Beast ESP",
	Description = "Highlights sea beasts",
	Default = Settings.SeaBeastESP,
	Flag = "Walver_SeaBeastESP",
	Callback = function(v)
		Settings.SeaBeastESP = v
	end,
})
Bind("SeaBeastESP", "Walver_SeaBeastESP")
ESPTab:AddToggle({
	Name = "🟣 NPC ESP",
	Description = "Highlights quest givers and NPCs",
	Default = Settings.NPCEsp,
	Flag = "Walver_NPCEsp",
	Callback = function(v)
		Settings.NPCEsp = v
	end,
})
Bind("NPCEsp", "Walver_NPCEsp")
ESPTab:AddButton({
	Name = "🧹 Clear All ESP",
	Callback = function()
		ClearAllESP()
	end,
})

--// ---- 🍒 FRUIT TAB ----
local FruitTab = Window:MakeTab({ Name = "🍒 Fruit", Icon = "apple" })

FruitTab:AddSection("🍒 Collect")
FruitTab:AddToggle({
	Name = "🍒 Auto Collect Fruit",
	Description = "Flies to ground fruits and picks them up",
	Default = Settings.AutoCollectFruit,
	Flag = "Walver_AutoCollectFruit",
	Callback = function(v)
		Settings.AutoCollectFruit = v
	end,
})
Bind("AutoCollectFruit", "Walver_AutoCollectFruit")
FruitTab:AddToggle({
	Name = "🎁 Auto Collect Chest",
	Description = "Flies to chests and opens them",
	Default = Settings.AutoCollectChest,
	Flag = "Walver_AutoCollectChest",
	Callback = function(v)
		Settings.AutoCollectChest = v
	end,
})
Bind("AutoCollectChest", "Walver_AutoCollectChest")
FruitTab:AddButton({
	Name = "🍒 Collect Nearest Fruit Now",
	Callback = function()
		task.spawn(function()
			local fruits = ScanFruits()
			if #fruits == 0 then
				Notify("Walver Hub", "No fruit found on the ground.", 3)
				return
			end
			local hrp = GetRoot()
			local best, bestDist = nil, math.huge
			for _, fruit in ipairs(fruits) do
				local part = ModelPart(fruit)
				if part and hrp then
					local dist = (part.Position - hrp.Position).Magnitude
					if dist < bestDist then
						best, bestDist = fruit, dist
					end
				end
			end
			if best and GoToModel(best) then
				FirePrompts(best)
				Notify("Walver Hub", "Went to: " .. best.Name, 3)
			end
		end)
	end,
})
FruitTab:AddParagraph("💡 Tip", "Enable 🟢 Fruit ESP + 🍒 Auto Collect Fruit and the hub handles the rest. Picked-up fruits go to your inventory; eat/store them from the normal game menu.")

--// ---- 🗺️ TELEPORT TAB ----
local TeleportTab = Window:MakeTab({ Name = "🗺️ Teleport", Icon = "map" })

local locationNames = GetLocationNames()
if #locationNames == 0 then
	locationNames = { "None" }
end
local selectedLocation = locationNames[1]

TeleportTab:AddSection("🗺️ Locations")
TeleportTab:AddDropdown({
	Name = "🗺️ Location",
	Description = "Islands / key locations in the current sea",
	Options = locationNames,
	Default = locationNames[1],
	Flag = "Walver_Location",
	Callback = function(v)
		selectedLocation = v
	end,
})
TeleportTab:AddButton({
	Name = "⚡ Teleport",
	Description = "Instant teleport to the selected location",
	Callback = function()
		local pos = GetLocationPos(selectedLocation)
		local hrp = GetRoot()
		if pos and hrp then
			TweenTo(Diag.Land(pos), Settings.TweenSpeed, 30, { instant = true })
		else
			Notify("Walver Hub", "Location not found in this sea.", 3)
		end
	end,
})
TeleportTab:AddButton({
	Name = "🕊️ Tween To Location",
	Description = "Flies smoothly to the selected location",
	Callback = function()
		task.spawn(function()
			SetStatus("✈️ Flying to: " .. tostring(selectedLocation))
			local pos = GetLocationPos(selectedLocation)
			if pos then
				TweenTo(Diag.Land(pos), Settings.TweenSpeed, 60)
			else
				Notify("Walver Hub", "Location not found in this sea.", 3)
			end
		end)
	end,
})
TeleportTab:AddButton({
	Name = "📜 Teleport To Quest NPC",
	Description = "Moves you to the NPC for your current level quest",
	Callback = function()
		task.spawn(function()
			local quest = PickQuestForLevel(GetLevel())
			local npcName = quest and NPCByQuest[quest.Quest]
			local npc = npcName and FindNPCByName(npcName)
			local root = npc and EnemyRoot(npc)
			local hrp = GetRoot()
			if root and hrp then
				MoveNear(Diag.Land(root.Position + Vector3.new(0, 0, 5)))
				Notify("Walver Hub", "Teleported to " .. tostring(npcName), 3)
			else
				Notify("Walver Hub", "Quest NPC not found in this sea.", 3)
			end
		end)
	end,
})

TeleportTab:AddButton({
	Name = "⏹ Stop Movement",
	Description = "Stops the current tween now",
	Callback = StopTween,
})

TeleportTab:AddSection("🧍 NPCs")
do
	local npcNames = GetNPCList()
	if #npcNames == 0 then
		npcNames = { "None" }
	end
	local selectedNPC = npcNames[1]
	local npcDropdown = TeleportTab:AddDropdown({
		Name = "🧍 NPC",
		Description = "Every quest giver / NPC in this sea",
		Options = npcNames,
		Default = npcNames[1],
		Flag = "Walver_NPC",
		Callback = function(v)
			selectedNPC = v
		end,
	})
	TeleportTab:AddButton({
		Name = "⚡ Teleport To NPC",
		Callback = function()
			local npc = FindNPCByName(selectedNPC)
			local root = npc and EnemyRoot(npc)
			local hrp = GetRoot()
			if root and hrp then
				MoveNear(Diag.Land(root.Position + Vector3.new(0, 0, 5)))
			else
				Notify("Walver Hub", "NPC not found.", 3)
			end
		end,
	})
	TeleportTab:AddButton({
		Name = "🔄 Refresh NPCs",
		Callback = function()
			task.spawn(function()
				RefreshNPCCache()
				pcall(function()
					npcDropdown:Clear()
				end)
				local list = GetNPCList()
				if #list > 0 then
					pcall(function()
						npcDropdown:Add(table.unpack(list))
					end)
				end
				Notify("Walver Hub", "NPC list refreshed (" .. tostring(#list) .. ").", 3)
			end)
		end,
	})
end

TeleportTab:AddSection("⚓ Team")
TeleportTab:AddButton({
	Name = "🏴‍☠️ Join Pirates",
	Callback = function()
		JoinTeam("Pirates")
		Notify("Walver Hub", "Tried to join Pirates.", 3)
	end,
})
TeleportTab:AddButton({
	Name = "🔫 Join Marines",
	Callback = function()
		JoinTeam("Marines")
		Notify("Walver Hub", "Tried to join Marines.", 3)
	end,
})

TeleportTab:AddSection("🌊 Travel Between Seas")
TeleportTab:AddParagraph("📍 Current Sea", SeaNames[CurrentSea] .. " — the hub shows only what works here.")
TeleportTab:AddButton({
	Name = "🌊 1️⃣ Travel To First Sea",
	Description = "Needs to be unlocked in-game (story progress)",
	Callback = function()
		TravelToSea(1)
	end,
})
TeleportTab:AddButton({
	Name = "🏝️ 2️⃣ Travel To Second Sea",
	Description = "Needs Level 700 + story progress",
	Callback = function()
		TravelToSea(2)
	end,
})
TeleportTab:AddButton({
	Name = "🌴 3️⃣ Travel To Third Sea",
	Description = "Needs Level 1500 + story progress",
	Callback = function()
		TravelToSea(3)
	end,
})

--// ---- 🛒 SHOP TAB ----
local ShopTab = Window:MakeTab({ Name = "🛒 Shop", Icon = "shoppingcart" })

local shopOptions = {}
for _, entry in ipairs(ShopItems) do
	table.insert(shopOptions, entry[1])
end
local selectedShopItem = shopOptions[1]

ShopTab:AddSection("🛒 Buy")
ShopTab:AddDropdown({
	Name = "🛒 Item",
	Description = "Swords, guns, fighting styles, Haki",
	Options = shopOptions,
	Default = selectedShopItem,
	Flag = "Walver_ShopItem",
	Callback = function(v)
		selectedShopItem = v
	end,
})
ShopTab:AddButton({
	Name = "💰 Buy Selected",
	Description = "Stand near the correct NPC, then click",
	Callback = function()
		if BuyShopItem(selectedShopItem) then
			Notify("Walver Hub", "Tried to buy: " .. tostring(selectedShopItem), 3)
		else
			Notify("Walver Hub", "Select an item first.", 3)
		end
	end,
})
ShopTab:AddParagraph("📌 Note", "Purchases only work while standing near the matching NPC (sword dealer, fighting style teacher, item shop). The game rejects them otherwise.")

ShopTab:AddSection("🎁 Codes")
ShopTab:AddButton({
	Name = "🎁 Redeem All Codes",
	Description = "Redeems every known code at once",
	Callback = function()
		task.spawn(function()
			local count = RedeemAllCodes()
			Notify("Walver Hub", "Tried " .. tostring(count) .. " codes. (Expired ones are ignored by the game)", 6)
		end)
	end,
})

--// ---- 🔧 MISC TAB ----
local MiscTab = Window:MakeTab({ Name = "🔧 Misc", Icon = "settings2" })

MiscTab:AddSection("🚀 Performance (no lag)")
MiscTab:AddToggle({
	Name = "🚀 FPS Boost",
	Description = "Disables particles, trails, beams, shadows and water waves",
	Default = Settings.FPSBoost,
	Flag = "Walver_FPSBoost",
	Callback = function(v)
		Settings.FPSBoost = v
	end,
})
Bind("FPSBoost", "Walver_FPSBoost")
MiscTab:AddToggle({
	Name = "🖼️ Low Graphics",
	Description = "Also strips textures/deals — biggest FPS gain, uglier map",
	Default = Settings.LowGraphics,
	Flag = "Walver_LowGraphics",
	Callback = function(v)
		Settings.LowGraphics = v
	end,
})
Bind("LowGraphics", "Walver_LowGraphics")

MiscTab:AddSection("🖥️ Server")
MiscTab:AddButton({
	Name = "🌐 Server Hop",
	Description = "Join a random public server",
	Callback = function()
		Notify("Walver Hub", "Server hopping...", 3)
		task.wait(0.5)
		ServerHop()
	end,
})
MiscTab:AddButton({
	Name = "🔁 Rejoin",
	Callback = function()
		Rejoin()
	end,
})
MiscTab:AddButton({
	Name = "🆔 Copy Job ID",
	Callback = function()
		if CopyToClipboard(game.JobId) then
			Notify("Walver Hub", "Job ID copied!", 3)
		end
	end,
})

--// ---- 🛡️ SAFETY TAB ----
local SafetyTab = Window:MakeTab({ Name = "🛡️ Safety", Icon = "shield" })

SafetyTab:AddSection("🛡️ Item Insurance")
SafetyTab:AddParagraph("What it does", "List items you never want to lose. If one goes missing from your backpack for about 9 seconds, the hub grinds to get it back using the method below. Items are matched by name part, so Kitsune matches Kitsune-Kitsune.")
SafetyTab:AddToggle({
	Name = "🛡️ Item Insurance",
	Description = "Watch the insured items and recover any that go missing",
	Default = Settings.InsuranceOn,
	Flag = "Walver_InsuranceOn",
	Callback = function(v)
		Settings.InsuranceOn = v
	end,
})
Bind("InsuranceOn", "Walver_InsuranceOn")
SafetyTab:AddDropdown({
	Name = "🔁 Recovery Method",
	Description = "How to get a missing item back. Pick the one that fits where the item comes from",
	Options = { "Farm Nearest Mobs", "Collect Fruit", "Auto Boss" },
	Default = Settings.InsuranceMethod,
	Flag = "Walver_InsuranceMethod",
	Callback = function(v)
		Settings.InsuranceMethod = v
	end,
})
Bind("InsuranceMethod", "Walver_InsuranceMethod")
SafetyTab:AddTextBox({
	Name = "➕ Add Item to Insurance",
	Description = "Type an item or fruit name, then press Enter. Names can be partial",
	Placeholder = "Dragon Talon, Kitsune",
	Flag = "Walver_InsuranceAdd",
	Callback = function(v)
		if Diag.Insure.Add(v) then
			Notify("🛡️ Insurance", "Insured: " .. tostring(v), 3)
		end
	end,
})
SafetyTab:AddButton({
	Name = "🛡️ Insure Equipped Item",
	Description = "Adds the tool you are holding to the insurance list",
	Callback = function()
		local tool = GetEquippedTool()
		if not tool then
			Notify("🛡️ Insurance", "Equip the item first, then press this button.", 4)
			return
		end
		if Diag.Insure.Add(tool.Name) then
			Notify("🛡️ Insurance", "Insured: " .. tool.Name, 3)
		else
			Notify("🛡️ Insurance", tool.Name .. " is already insured.", 3)
		end
	end,
})
SafetyTab:AddButton({
	Name = "🧹 Clear Insurance List",
	Description = "Removes every insured item",
	Callback = function()
		Diag.Insure.Save("")
		Diag.Insure.Misses = {}
		Diag.Insure.Status = {}
		Diag.Insure.Notified = {}
		Notify("🛡️ Insurance", "Insurance list cleared.", 3)
	end,
})
Diag.Insure.Para = SafetyTab:AddParagraph("Insured items", "Loading...")

SafetyTab:AddSection("🚨 Staff Watch")
SafetyTab:AddParagraph("🚨 How it works", "There is no public 'admin' API in Roblox, so you list the staff's names / user IDs here (comma separated). When one joins, the hub notifies you and acts.")
SafetyTab:AddToggle({
	Name = "🚪 Auto Leave On Staff Join",
	Description = "Disconnects instantly when a listed name/user joins",
	Default = Settings.AutoLeaveOnStaff,
	Flag = "Walver_AutoLeaveOnStaff",
	Callback = function(v)
		Settings.AutoLeaveOnStaff = v
	end,
})
Bind("AutoLeaveOnStaff", "Walver_AutoLeaveOnStaff")
SafetyTab:AddToggle({
	Name = "🔁 Auto Rejoin On Staff Join",
	Description = "Hops to a fresh server instead of leaving (keeps farming)",
	Default = Settings.AutoRejoinOnStaff,
	Flag = "Walver_AutoRejoinOnStaff",
	Callback = function(v)
		Settings.AutoRejoinOnStaff = v
	end,
})
Bind("AutoRejoinOnStaff", "Walver_AutoRejoinOnStaff")
SafetyTab:AddTextBox({
	Name = "👤 Staff Names",
	Description = "Comma separated, e.g. SomeAdmin, AnotherMod",
	Default = Settings.StaffNames,
	Placeholder = "Name1, Name2",
	Flag = "Walver_StaffNames",
	Callback = function(v)
		Settings.StaffNames = v
	end,
})
Bind("StaffNames", "Walver_StaffNames")
SafetyTab:AddTextBox({
	Name = "🆔 Staff User IDs",
	Description = "Comma separated Roblox user IDs",
	Default = Settings.StaffUserIds,
	Placeholder = "123456, 789012",
	Flag = "Walver_StaffUserIds",
	Callback = function(v)
		Settings.StaffUserIds = v
	end,
})
Bind("StaffUserIds", "Walver_StaffUserIds")

SafetyTab:AddSection("🕵️ Anti-Ban (human-like)")
SafetyTab:AddToggle({
	Name = "🎲 Humanized Attacks",
	Description = "Random ±30% attack delay + small hover wobble so the pattern is not robotic",
	Default = Settings.HumanizeAttacks,
	Flag = "Walver_HumanizeAttacks",
	Callback = function(v)
		Settings.HumanizeAttacks = v
	end,
})
Bind("HumanizeAttacks", "Walver_HumanizeAttacks")
SafetyTab:AddToggle({
	Name = "🤝 Don't Attack Friends",
	Description = "Bounty Hunter skips your Roblox friends",
	Default = Settings.DontAttackFriends,
	Flag = "Walver_DontAttackFriends",
	Callback = function(v)
		Settings.DontAttackFriends = v
	end,
})
Bind("DontAttackFriends", "Walver_DontAttackFriends")

SafetyTab:AddSection("🛡️ Safe Mode & Breaks")
SafetyTab:AddToggle({
	Name = "🛡️ Safe Mode",
	Description = "Caps speed (WalkSpeed 40, Fly 80, JumpPower 120), tweens instead of teleporting, slower attacks and remote calls",
	Default = Settings.SafeMode,
	Flag = "Walver_SafeMode",
	Callback = function(v)
		Settings.SafeMode = v
	end,
})
Bind("SafeMode", "Walver_SafeMode")
SafetyTab:AddToggle({
	Name = "☕ Random Breaks",
	Description = "Rests 45-150 s every 25-45 min of farming, like a real player (pauses the combat loops too)",
	Default = Settings.RandomBreaks,
	Flag = "Walver_RandomBreaks",
	Callback = function(v)
		Settings.RandomBreaks = v
	end,
})
Bind("RandomBreaks", "Walver_RandomBreaks")

SafetyTab:AddSection("🛟 Low-HP Escape")
SafetyTab:AddToggle({
	Name = "🛟 Escape When Low HP",
	Description = "Below the threshold, all attacks stop and you hover high in the sky until healed, so you stop getting killed",
	Default = Settings.EscapeLowHP,
	Flag = "Walver_EscapeLowHP",
	Callback = function(v)
		Settings.EscapeLowHP = v
	end,
})
Bind("EscapeLowHP", "Walver_EscapeLowHP")
SafetyTab:AddSlider({
	Name = "💔 Escape at HP %",
	Description = "Escape when HP falls to this percent of max HP",
	Min = 10,
	Max = 90,
	Increment = 5,
	Default = Settings.EscapeHPPercent,
	Flag = "Walver_EscapeHPPercent",
	Callback = function(v)
		Settings.EscapeHPPercent = v
	end,
})
Bind("EscapeHPPercent", "Walver_EscapeHPPercent")
SafetyTab:AddSlider({
	Name = "💚 Resume at HP %",
	Description = "Resume farming once HP is back to this percent (never below the escape value + 10)",
	Min = 50,
	Max = 100,
	Increment = 5,
	Default = Settings.ResumeHPPercent,
	Flag = "Walver_ResumeHPPercent",
	Callback = function(v)
		Settings.ResumeHPPercent = v
	end,
})
Bind("ResumeHPPercent", "Walver_ResumeHPPercent")
SafetyTab:AddSlider({
	Name = "🕊️ Escape Height",
	Description = "How many studs above the escape point you hover",
	Min = 100,
	Max = 600,
	Increment = 25,
	Default = Settings.EscapeHeight,
	Flag = "Walver_EscapeHeight",
	Callback = function(v)
		Settings.EscapeHeight = v
	end,
})
Bind("EscapeHeight", "Walver_EscapeHeight")

SafetyTab:AddSection("⏱️ Session Safety")
SafetyTab:AddToggle({
	Name = "🔄 Auto Rejoin Every X Hours",
	Description = "Refreshes your session to avoid ultra-long-session flags; farming resumes automatically",
	Default = Settings.AutoRejoinHours,
	Flag = "Walver_AutoRejoinHours",
	Callback = function(v)
		Settings.AutoRejoinHours = v
	end,
})
Bind("AutoRejoinHours", "Walver_AutoRejoinHours")
SafetyTab:AddSlider({
	Name = "⏱️ Rejoin After (hours)",
	Min = 1,
	Max = 12,
	Increment = 1,
	Default = Settings.RejoinHours,
	Flag = "Walver_RejoinHours",
	Callback = function(v)
		Settings.RejoinHours = v
	end,
})
Bind("RejoinHours", "Walver_RejoinHours")
SafetyTab:AddToggle({
	Name = "🐌 Auto Hop On Low FPS",
	Description = "If FPS stays below the limit for a minute, hop to a better server",
	Default = Settings.FPSWatch,
	Flag = "Walver_FPSWatch",
	Callback = function(v)
		Settings.FPSWatch = v
	end,
})
Bind("FPSWatch", "Walver_FPSWatch")
SafetyTab:AddSlider({
	Name = "🐌 FPS Limit",
	Min = 10,
	Max = 60,
	Increment = 5,
	Default = Settings.FPSLimit,
	Flag = "Walver_FPSLimit",
	Callback = function(v)
		Settings.FPSLimit = v
	end,
})
Bind("FPSLimit", "Walver_FPSLimit")
SafetyTab:AddParagraph("🛡️ Reminder", "No script is 100% undetectable. Play smart: use humanized attacks, moderate speeds, an alt account, and these safety toggles.")

--// ---- ⚙️ SETTINGS TAB ----
local SettingsTab = Window:MakeTab({ Name = "⚙️ Settings", Icon = "settings" })

SettingsTab:AddSection("⚙️ Farm Settings")
SettingsTab:AddSlider({
	Name = "✈️ Tween Speed",
	Description = "Studs/sec used when flying to NPCs / enemies / locations",
	Min = 50,
	Max = 1500,
	Increment = 10,
	Default = Settings.TweenSpeed,
	Flag = "Walver_TweenSpeed",
	Callback = function(v)
		Settings.TweenSpeed = v
	end,
})
Bind("TweenSpeed", "Walver_TweenSpeed")
SettingsTab:AddSection("🌀 Tween System")
SettingsTab:AddDropdown({
	Name = "🌀 Tween Mode",
	Description = "Smooth = fly at Tween Speed. Instant = one jump (never used in Safe Mode)",
	Options = { "Smooth", "Instant" },
	Default = Settings.TweenMode,
	Flag = "Walver_TweenMode",
	Callback = function(v)
		Settings.TweenMode = v
	end,
})
Bind("TweenMode", "Walver_TweenMode")
SettingsTab:AddToggle({
	Name = "🧱 Tween Through Walls",
	Description = "Your collisions are off during a tween, so walls, gates and floors don't block the trip",
	Default = Settings.TweenThroughWalls,
	Flag = "Walver_TweenThroughWalls",
	Callback = function(v)
		Settings.TweenThroughWalls = v
	end,
})
Bind("TweenThroughWalls", "Walver_TweenThroughWalls")
SettingsTab:AddSlider({
	Name = "⬆️ Tween Arc Height",
	Description = "Lifts the trip over obstacles. 0 = straight line",
	Min = 0,
	Max = 300,
	Increment = 10,
	Default = Settings.TweenArcHeight,
	Flag = "Walver_TweenArcHeight",
	Callback = function(v)
		Settings.TweenArcHeight = v
	end,
})
Bind("TweenArcHeight", "Walver_TweenArcHeight")
SettingsTab:AddSlider({
	Name = "🛡️ Safe Mode Tween Cap",
	Description = "Top tween speed while Safe Mode is on. Turn Safe Mode off to remove the cap",
	Min = 100,
	Max = 1000,
	Increment = 10,
	Default = Settings.TweenSafeCap,
	Flag = "Walver_TweenSafeCap",
	Callback = function(v)
		Settings.TweenSafeCap = v
	end,
})
Bind("TweenSafeCap", "Walver_TweenSafeCap")
SettingsTab:AddButton({
	Name = "⏹ Stop Movement",
	Description = "Stops the current tween now (turn off farm toggles to stop it restarting)",
	Callback = StopTween,
})
SettingsTab:AddSlider({
	Name = "🖱️ Attack Delay (x0.1s)",
	Description = "2 = attack every 0.2s. Lower = faster (riskier)",
	Min = 1,
	Max = 20,
	Increment = 1,
	Default = Settings.AttackDelayTenths,
	Flag = "Walver_AttackDelay",
	Callback = function(v)
		Settings.AttackDelayTenths = v
	end,
})
Bind("AttackDelayTenths", "Walver_AttackDelay")

SettingsTab:AddSection("🎬 Animations")
SettingsTab:AddDropdown({
	Name = "🎬 Window Animation",
	Description = "Paint Pop = the window grows out of the floating logo with a paint splash. Slide, Zoom, or Off",
	Options = { "Paint Pop", "Slide", "Zoom", "Off" },
	Default = Settings.WindowAnimation,
	Flag = "Walver_WindowAnimation",
	Callback = function(v)
		Settings.WindowAnimation = v
		UIFX.ApplyWindow(Window)
	end,
})
Bind("WindowAnimation", "Walver_WindowAnimation", function()
	UIFX.ApplyWindow(Window)
end)
SettingsTab:AddSlider({
	Name = "⏩ Animation Speed %",
	Description = "100 = normal. Higher is faster, lower is slower. Applies to the window",
	Min = 50,
	Max = 200,
	Increment = 10,
	Default = Settings.AnimationSpeed,
	Flag = "Walver_AnimationSpeed",
	Callback = function(v)
		Settings.AnimationSpeed = v
		UIFX.ApplyWindow(Window)
	end,
})
Bind("AnimationSpeed", "Walver_AnimationSpeed", function()
	UIFX.ApplyWindow(Window)
end)
SettingsTab:AddToggle({
	Name = "🔘 Button Press Effects",
	Description = "Buttons squash when pressed and spring back. Turn off for a flat look",
	Default = Settings.ElementFX,
	Flag = "Walver_ElementFX",
	Callback = function(v)
		Settings.ElementFX = v
		UIFX.ApplyWindow(Window)
	end,
})
Bind("ElementFX", "Walver_ElementFX", function()
	UIFX.ApplyWindow(Window)
end)
SettingsTab:AddToggle({
	Name = "✨ Floating Button Effects",
	Description = "Glowing outline, hover grow, press squash, and a spin when tapped",
	Default = Settings.FloatingFX,
	Flag = "Walver_FloatingFX",
	Callback = function(v)
		Settings.FloatingFX = v
		UIFX.ApplyFloating()
	end,
})
Bind("FloatingFX", "Walver_FloatingFX", function()
	UIFX.ApplyFloating()
end)

SettingsTab:AddSection("🎨 UI")
SettingsTab:AddDropdown({
	Name = "🎨 Theme",
	Description = "Nebula Violet (default), Abyss Ocean, Ember Gold or the classic Darker",
	Options = { "Nebula Violet", "Abyss Ocean", "Ember Gold", "Darker" },
	Default = Settings.Theme,
	Flag = "Walver_Theme",
	Callback = function(v)
		if type(v) ~= "string" then
			return
		end
		Settings.Theme = v
		pcall(function()
			Library:SetTheme(v)
		end)
	end,
})
Bind("Theme", "Walver_Theme")
SettingsTab:AddSlider({
	Name = "🔍 UI Scale (%)",
	Min = 60,
	Max = 160,
	Increment = 5,
	Default = 100,
	Flag = "Walver_UIScale",
	Callback = function(v)
		pcall(function()
			Library:SetUIScale(v / 100)
		end)
	end,
})
SettingsTab:AddButton({
	Name = "🗑️ Destroy UI",
	Description = "Stops Walver Hub completely (re-execute to bring it back)",
	Callback = function()
		ClearAllESP()
		CleanupFly()
		Gen.WalverHubSession = Session + 1
		pcall(function()
			Window:Destroy()
		end)
		pcall(function()
			Library:Destroy()
		end)
		pcall(function()
			if Gen.WalverToggleGui then
				Gen.WalverToggleGui:Destroy()
				Gen.WalverToggleGui = nil
			end
		end)
	end,
})
SettingsTab:AddParagraph("ℹ️ About", "Walver Hub " .. VERSION .. " — Blox Fruits. Auto Farm, Kill Aura, Boss/Elite/Sea Beast, Bounty Hunter, 7x ESP, Fruits, Teleport, Shop, FPS Boost. Your settings save automatically and reload next execute. RightControl hides/shows the UI; the floating logo button also toggles it. Use at your own risk — exploits can get your account banned.")

--// [30] Config sync (saved flags -> Settings) -----------------------------------
-- The UI library saves toggles as 0 (ON) / 1 (OFF). Convert each saved value back
-- to the type its Settings field uses, so an OFF toggle (1) is never read as "on".
local function NormalizeFlag(current, value)
	if type(current) == "boolean" then
		if type(value) == "number" then
			return value == 0
		elseif type(value) == "boolean" then
			return value
		end
		return nil
	elseif type(current) == "number" then
		return tonumber(value)
	elseif type(current) == "string" then
		if type(value) == "string" then
			return value
		end
		return nil
	end
	return nil
end

task.spawn(function()
	task.wait(0.6)
	local flags = Library.Flags
	for _, b in ipairs(Bindings) do
		local ok, raw = pcall(function()
			return flags[b.flag]
		end)
		if ok and raw ~= nil then
			if b.setting == "SkillKeys" then
				local map = {}
				if type(raw) == "table" then
					for _, key in ipairs(raw) do
						map[key] = true
					end
				end
				Settings.SkillKeys = map
			else
				local value = NormalizeFlag(Settings[b.setting], raw)
				if value ~= nil then
					Settings[b.setting] = value
				end
			end
			if b.apply then
				pcall(b.apply, Settings[b.setting])
			end
		end
	end
	-- Pick a default weapon if none chosen yet.
	if Settings.Weapon == "None" then
		local opts = GetWeaponOptions()
		if #opts > 1 then
			Settings.Weapon = opts[2]
		end
	end
	EquipSelected()
end)

--// [31] Floating toggle button (tap = open/close the UI, drag to move) ----------
task.spawn(function()
	task.wait(0.3)
	if not Alive() then
		return
	end
	local logoAsset = LoadImageAsset(BASE_URL .. "Assets/Logo.png", "walver_logo.png")

	local gui = Instance.new("ScreenGui")
	gui.Name = "WalverHubToggle"
	gui.ResetOnSpawn = false
	gui.DisplayOrder = 999999
	gui.IgnoreGuiInset = true

	local parented = false
	pcall(function()
		local root = (gethui and gethui()) or game:GetService("CoreGui")
		gui.Parent = root
		parented = true
	end)
	if not parented then
		pcall(function()
			gui.Parent = Player:FindFirstChildOfClass("PlayerGui")
		end)
	end

	local btn
	if logoAsset then
		btn = Instance.new("ImageButton")
		btn.Image = logoAsset
		btn.BackgroundTransparency = 1
	else
		btn = Instance.new("TextButton")
		btn.Text = "W"
		btn.Font = Enum.Font.GothamBlack
		btn.TextColor3 = Color3.fromRGB(255, 255, 255)
		btn.BackgroundColor3 = Color3.fromRGB(124, 92, 255)
		btn.BorderSizePixel = 0
	end
	btn.Name = "Toggle"
	btn.Size = UDim2.fromOffset(52, 52)
	btn.Position = UDim2.new(0, 14, 0.45, 0)
	btn.AutoButtonColor = true
	btn.Parent = gui

	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, 12)
	corner.Parent = btn

	local stroke = Instance.new("UIStroke")
	stroke.Color = Color3.fromRGB(124, 92, 255)
	stroke.Thickness = 2
	stroke.Parent = btn
	pcall(function()
		local grad = Instance.new("UIGradient")
		grad.Color = ColorSequence.new(Color3.fromRGB(168, 85, 247), Color3.fromRGB(34, 211, 238))
		grad.Parent = stroke
	end)

	Gen.WalverToggleGui = gui
	Gen.WalverToggleBtn = btn
	Gen.WalverToggleStroke = stroke

	-- Button motion: grows on hover, squashes on press, springs back, spins on tap.
	local TweenService = game:GetService("TweenService")
	local bscale = Instance.new("UIScale")
	bscale.Scale = 1
	bscale.Parent = btn
	local hovering = false
	local spinTween = nil
	local function Ease(obj, prop, value, seconds, style, dir)
		local tw = TweenService:Create(obj, TweenInfo.new(seconds, style, dir), { [prop] = value })
		tw:Play()
		return tw
	end
	btn.MouseEnter:Connect(function()
		hovering = true
		Ease(bscale, "Scale", 1.12, 0.18, Enum.EasingStyle.Back, Enum.EasingDirection.Out)
	end)
	btn.MouseLeave:Connect(function()
		hovering = false
		Ease(bscale, "Scale", 1, 0.2, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
	end)
	btn.InputBegan:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			if Settings.FloatingFX then
				Ease(bscale, "Scale", 0.88, 0.08, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
			end
		end
	end)
	btn.InputEnded:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			Ease(bscale, "Scale", (hovering and 1.12 or 1), 0.35, Enum.EasingStyle.Back, Enum.EasingDirection.Out)
		end
	end)

	-- Drag + tap detection
	local dragging = false
	local moved = false
	local dragStart, startPos

	btn.InputBegan:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			dragging = true
			moved = false
			dragStart = input.Position
			startPos = btn.Position
		end
	end)

	UserInputService.InputChanged:Connect(function(input)
		if dragging and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
			local delta = input.Position - dragStart
			if math.abs(delta.X) + math.abs(delta.Y) > 8 then
				moved = true
			end
			if moved then
				btn.Position = UDim2.new(startPos.X.Scale, startPos.X.Offset + delta.X, startPos.Y.Scale, startPos.Y.Offset + delta.Y)
			end
		end
	end)

	btn.InputEnded:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			if dragging and not moved and Alive() then
				-- Tap: open / close the hub UI, with a quick spin
				if Settings.FloatingFX then
					if spinTween then
						pcall(function()
							spinTween:Cancel()
						end)
					end
					spinTween = Ease(btn, "Rotation", btn.Rotation + 360, 0.55, Enum.EasingStyle.Quint, Enum.EasingDirection.Out)
					spinTween.Completed:Connect(function()
						btn.Rotation = 0
					end)
				end
				pcall(function()
					Window:Minimize()
				end)
			end
			dragging = false
		end
	end)

	UIFX.ApplyFloating()
end)

--// [31b] Low-HP escape -----------------------------------------------------------
-- Below the threshold: stop all combat and hover high in the sky until healed.
local function HealthGuardLoop()
	while Alive() do
		local char = GetCharacter()
		local hum = GetHumanoid(char)
		local hrp = GetRoot(char)
		if Settings.EscapeLowHP and hum and hrp and hum.Health > 0 then
			local maxHp = hum.MaxHealth or 100
			local pct = (hum.Health / maxHp) * 100
			local resumeAt = math.max(Settings.ResumeHPPercent, Settings.EscapeHPPercent + 10)
			if not Escaping and pct <= Settings.EscapeHPPercent then
				Escaping = true
				EscapeOrigin = hrp.Position
				Notify("Walver Hub", "Low HP: lifting you to safety until healed.", 5)
			end
			if Escaping then
				if pct >= resumeAt or not EscapeOrigin then
					Escaping = false
					EscapeOrigin = nil
					Notify("Walver Hub", "Healed: resuming.", 4)
				else
					SetStatus("🛟 Escaping: " .. tostring(math.floor(pct)) .. "% HP, resume at " .. tostring(resumeAt) .. "%")
					SetAnchor(CFrame.new(EscapeOrigin + Vector3.new(0, Settings.EscapeHeight, 0)))
				end
			end
		elseif Escaping then
			-- Turned off, or the character died: release the escape.
			Escaping = false
			EscapeOrigin = nil
		end
		task.wait(0.1)
	end
end

--// [32] Start ------------------------------------------------------------------
-- Supervisor: a loop that throws restarts after a growing pause, so one bad
-- frame can't silently kill a feature, and a failing loop never spins.
local function Supervise(name, fn)
	local failures = 0
	while Alive() do
		Diag.Running[name] = true
		local ok, err = pcall(fn)
		Diag.Running[name] = false
		if ok then
			return
		end
		failures = failures + 1
		RecordError(name, err)
		if failures <= 3 or failures % 20 == 0 then
			warn("[Walver Hub] " .. name .. " error (" .. tostring(failures) .. "): " .. tostring(err))
		end
		task.wait(math.min(2 * failures, 15))
	end
end

task.spawn(Supervise, "Farm", FarmLoop)
task.spawn(Supervise, "Kill Aura", KillAuraLoop)
task.spawn(Supervise, "Player hunter", PlayerHunterLoop)
task.spawn(Supervise, "Collect", CollectLoop)
task.spawn(Supervise, "ESP", ESPLoop)
task.spawn(Supervise, "Player mods", PlayerModsLoop)
task.spawn(Supervise, "Fly", FlyLoop)
task.spawn(Supervise, "Boost", BoostLoop)
task.spawn(Supervise, "Buso", AutoBusoLoop)
task.spawn(Supervise, "Auto stats", AutoStatsLoop)
task.spawn(Supervise, "Staff watch", StaffWatchLoop)
task.spawn(Supervise, "Session refresh", SessionRefreshLoop)
task.spawn(Supervise, "FPS watch", FPSWatchLoop)
task.spawn(Supervise, "Low-HP escape", HealthGuardLoop)
task.spawn(Supervise, "Insurance", Diag.Insure.Loop)

-- Live Info tab updater (status / profile / server) — Void-hub style.
local lastDiagAt = 0
task.spawn(function()
	while Alive() do
		-- Idle watchdog
		if tick() - HubStatusTime > 3 then
			if AnyFarmActive() or Settings.KillAura or Settings.AutoCollectFruit or Settings.AutoCollectChest then
				HubStatus = "⚙️ Running (moving or waiting; no new step yet)"
			else
				HubStatus = "🌙 Idle — turn on Auto Farm / Kill Aura / Collect in the tabs"
			end
		end
		pcall(function()
			statusPara.DESCRIPTION_LABEL.Text = HubStatus
		end)

		pcall(function()
			local bounty = GetBounty()
			local fragments = GetDataValue("Fragments")
			local race = GetDataValue("Race")
			local lines = {}
			table.insert(lines, "👤 " .. Player.DisplayName .. " (@" .. Player.Name .. ")")
			table.insert(lines, "⭐ Level: " .. tostring(GetLevel()))
			if bounty ~= nil then
				table.insert(lines, "💰 Bounty/Honor: " .. tostring(bounty))
			end
			if fragments ~= nil then
				table.insert(lines, "💎 Fragments: " .. tostring(fragments))
			end
			if race ~= nil then
				table.insert(lines, "🧬 Race: " .. tostring(race))
			end
			profilePara.DESCRIPTION_LABEL.Text = table.concat(lines, "\n")
		end)

		pcall(function()
			local uptime = math.floor(tick() - StartTick)
			local hours = math.floor(uptime / 3600)
			local minutes = math.floor((uptime % 3600) / 60)
			local seconds = uptime % 60
			local uptimeText = string.format("%02d:%02d:%02d", hours, minutes, seconds)
			local lines = {}
			table.insert(lines, "🖥️ FPS: " .. tostring(HubInfo.FPS) .. "  |  📶 Ping: " .. tostring(HubInfo.Ping) .. " ms")
			table.insert(lines, "👥 Players: " .. tostring(Players.NumPlayers) .. " / " .. tostring(HubInfo.MaxPlayers) .. "  |  🌊 " .. SeaNames[CurrentSea])
			table.insert(lines, "⏱️ Session: " .. uptimeText .. "  |  🧩 " .. HubInfo.Executor)
			table.insert(lines, "🆔 Job: " .. tostring(game.JobId))
			serverPara.DESCRIPTION_LABEL.Text = table.concat(lines, "\n")
		end)

		pcall(function()
			local level = GetLevel()
			if SessionStats.StartLevel == nil and level > 0 then
				SessionStats.StartLevel = level
			end
			local bounty = GetBounty()
			if SessionStats.StartBounty == nil and bounty ~= nil then
				SessionStats.StartBounty = bounty
			end
			local levelGain = 0
			if SessionStats.StartLevel ~= nil then
				levelGain = level - SessionStats.StartLevel
			end
			local bountyGain = 0
			if bounty ~= nil and SessionStats.StartBounty ~= nil then
				bountyGain = bounty - SessionStats.StartBounty
			end
			local lines = {
				"⚔️ Kills: " .. tostring(SessionStats.Kills) .. "   📜 Quests done: " .. tostring(SessionStats.Quests),
				"📈 Levels gained: +" .. tostring(levelGain) .. "   💰 Bounty gained: +" .. tostring(bountyGain),
			}
			if NextBreakAt and Settings.RandomBreaks then
				table.insert(lines, "☕ Next human break in about " .. tostring(math.max(0, math.ceil((NextBreakAt - tick()) / 60))) .. " min")
			end
			sessionPara.DESCRIPTION_LABEL.Text = table.concat(lines, "\n")
		end)

		pcall(function()
			local function onOff(v)
				return v and "🟢 ON" or "⚪ OFF"
			end
			local lines = {
				"🛡️ Safe Mode: " .. onOff(Settings.SafeMode) .. "   🎲 Humanized: " .. onOff(Settings.HumanizeAttacks),
				"☕ Random Breaks: " .. onOff(Settings.RandomBreaks) .. "   🤝 Friends safe: " .. onOff(Settings.DontAttackFriends),
				"🚪 Staff auto-leave: " .. onOff(Settings.AutoLeaveOnStaff or Settings.AutoRejoinOnStaff) .. "   🔄 Session refresh: " .. onOff(Settings.AutoRejoinHours),
			}
			protectPara.DESCRIPTION_LABEL.Text = table.concat(lines, "\n")
		end)

		if tick() - lastDiagAt >= 3 then
			lastDiagAt = tick()
			pcall(function()
				diagPara.DESCRIPTION_LABEL.Text = BuildDiagReport()
			end)
		end

		task.wait(1)
	end
end)

-- Populate weapons shortly after load
task.spawn(function()
	task.wait(3)
	pcall(function()
		weaponDropdown:Clear()
	end)
	pcall(function()
		weaponDropdown:Add(table.unpack(GetWeaponOptions()))
	end)
end)

-- Loader setting: auto-join team (Settings table passed to the loadstring)
if LoaderSettings.JoinTeam == "Pirates" or LoaderSettings.JoinTeam == "Marines" then
	task.spawn(function()
		task.wait(3)
		JoinTeam(LoaderSettings.JoinTeam)
	end)
end

SetStatus("🌙 Idle — turn on Auto Farm in the ⚔️ Main tab (" .. SeaNames[CurrentSea] .. ")")
Notify("Walver Hub", "Loaded " .. VERSION .. " in " .. SeaNames[CurrentSea] .. "! Tap the floating logo to open/close.", 6)
warn("[Walver Hub] Loaded " .. VERSION .. " for " .. Player.Name .. " via " .. HubInfo.Executor .. " | " .. SeaNames[CurrentSea])

return Settings
