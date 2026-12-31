--//
--//  WALVER HUB  |  BLOX FRUITS  |  v2.4
--//  Standalone hub for Delta / any executor with HttpGet + loadstring.
--//  Loaded by main.luau, which passes: (fetcher, Settings)
--//  The loader auto-updates: it always fetches the latest version through
--//  the website (https://walver-hub.vercel.app) with GitHub as fallback.
--//
--//  Tabs: ⭐ Info | ⚔️ Main | 🎄 Christmas | 💥 Combat | 💀 Boss | 🏃 Player
--//        👁️ ESP | 🍒 Fruit | 🗺️ Teleport | 🛒 Shop | 🔧 Misc | 🛡️ Safety
--//        ⚙️ Settings
--//  Sea-aware: only shows what works in your current sea (1 / 2 / 3).
--//  v2.4: Christmas event automation (presents, elves, gift boxes, Krampus,
--//        chimneys, shops), dedicated Leviathan hunt, and the Smart Guard
--//        (anti-stuck, death resume, lag throttle, humanized remote pacing).
--//  v2.2: no more frozen toggles (every loop yields), config restore fixed,
--//        Safe Mode + random breaks, stuck-target protection, new themes.
--//

--// [1] Bootstrap
local fetcher, LoaderSettings = ...
LoaderSettings = LoaderSettings or {}

local VERSION = "v3.15.6"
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

--// [2] Services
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

--// [3] Session (re-executing stops the old loops)
local Gen = (getgenv or getrenv or getfenv)()
local Session = (Gen.WalverHubSession or 0) + 1
Gen.WalverHubSession = Session

local function Alive()
	return Gen.WalverHubSession == Session
end

--// [4] Live status + info state
local StartTick = tick()

local HubStatus = "🌙 Starting up..."
local HubStatusTime = tick()

-- Diagnostics: recent errors and which loops are alive. Shown in the Info tab.
local Diag = { Errors = {}, Running = {}, Insure = { Missing = {}, Misses = {}, Status = {}, Notified = {}, Recovering = false, CheckSeconds = 3, MissesToLoss = 3 } }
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

-- Everything reusable lives on ONE table: Lua allows only 200 top-level locals
-- per chunk (this file is at the limit), so helpers and engines (sea naming,
-- Christmas, Leviathan, Smart Guard) are added as fields of `Tools` instead of
-- new top-level locals. Declared here so early helpers like InvokeCommF can
-- consult Tools.Guard before the UI exists.
local Tools = {}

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

--// [5] Settings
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
	-- ESP quality (v2.4.1)
	ESP_MaxDistance = 1500,
	ESP_ShowDistance = true,
	RareFruitAlert = false,
	-- Collect
	AutoCollectFruit = false,
	AutoCollectChest = false,
	CollectRange = 800,
	AutoSnipe = false,
	SnipeRange = 1000,
	SnipeTier = "Any",
	SnipeCooldown = 3,
	SnipeDealer = false,
	SnipeBuy = false,
	SnipeBuyPayload = "Name",
	SnipeBuyCooldown = 5,
	EventAlerts = true,
	EventFilter = "All",
	EventRange = 1500,
	EventTravel = false,
	EventTravelCooldown = 10,
	StorageReach = 60,
	StorageAuto = false,
	StorageKeep = 3,
	StorageCooldown = 2,
	StoragePayload = "Name",
	BoatAuto = false,
	BoatPayload = "None",
	BoatArrive = 40,
	-- v3.7.0 Mastery farm (📈 Mastery tab)
	MasteryAuto = false,
	MasteryTarget = 100,
	MasteryWeapon = "",
	MasteryUseSkills = true,
	MasteryHoverHeight = 25,
	MasteryFarmStarted = false,
	-- v3.8.0 Fishing (🎣 Fishing tab)
	FishingAuto = false,
	FishingRod = "",
	FishingCastPath = "Auto",
	FishingMinigame = "click",
	FishingCastTimeout = 8,
	FishingBiteTimeout = 20,
	FishingRepeatDelay = 1.5,
	-- v3.9.0 Trading (🤝 Trading tab)
	TradingAuto = false,
	TradingDecline = false,
	TradingValueMode = "off",
	TradingPayload = "None",
	TradingTarget = "",
	TradingExtraWhitelist = "",
	-- v3.10.0 Quests (📜 Quests tab, 8 chains)
	QuestsChain = "None",
	QuestsAuto = false,
	QuestsFarmHeight = 25,
	QuestsRetryDelay = 3,
	QuestsPayload = "None",
	QuestsExtraGoals = "",
	QuestsFarmStarted = false,
	-- v3.11.0 Raids (🏴 Raids tab)
	RaidsAuto = false,
	RaidsType = "Law",
	RaidsBuyChips = false,
	RaidsRepeat = true,
	RaidsChipPayload = "None",
	RaidsEnterPayload = "None",
	RaidsRetryDelay = 4,
	-- Master pause (v2.4.1): stops every automation loop without re-executing
	Paused = false,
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
	-- Empty-server hopping (v2.4.1)
	AutoHopAlone = false,
	HopAlonePlayers = 1,
	-- Safe travel (v2.4.2)
	SafeLanding = true,
	WaterGuard = true,
	SkyHopHeight = 240,
	SkyHopDistance = 250,
	-- Hover engine + silent hit (v2.5)
	AutoHover = false,
	HoverHeight = 30,
	HoverStyle = "velocity lock",
	AntiFallStrength = 80,
	CeilingHandling = "clamp",
	SmoothXZ = true,
	AuraTeleportToTarget = false,
	AuraPerEnemyCooldown = 0.35,
	AuraHitsPerSecond = 20,
	-- v3.1.1: universal hit chain + survival
	-- Off by default: installing a __namecall hook taxes every remote call in the game, and the
	-- melee/click chain works without it. Turn it on (⚔️ Combat → Learn hit packet) when you want
	-- the exact packet.
	AutoLearn = false,
	-- Paste a Roblox image id here (rbxassetid://…) to use a real logo instead of the drawn "W".
	-- Empty = try the hub's own logo file, then fall back to the drawn mark.
	LogoAssetId = "",
	FirstSeaMode = "auto",
	MeleeEngageDistance = 6,
	SurvivalOn = true,
	SurvivalLowHp = 70,
	SurvivalResumeHp = 95,
	SurvivalEscapeOffset = 350,
	SurvivalPreferSafe = true,
	SurvivalAutoRespawn = true,
	SurvivalResumeOnDeath = true,
	SurvivalAutoHeal = true,
	SurvivalAntiAggro = true,
	SurvivalOffConfirmed = false,
	AuraTick = 0.15,
	AuraPlayers = true,
	AuraIgnoreTeam = true,
	SilentHitRemote = false,
	-- Auto aim / dodge (v2.5)
	AimEnabled = false,
	AimLead = 1,
	AimMissChance = 0,
	DodgeEnabled = false,
	DodgeDistance = 25,
	DodgeCooldown = 1.5,
	-- Combat kit (v3.12): Fast Attack, Auto Ken, Aimbot v2, Kill Aura presets
	FastAttack = false,
	FastAttackRate = 3,
	FastAttackMode = "Hybrid",
	AutoKen = false,
	AutoKenRange = 45,
	AutoKenMode = "Tap",
	AutoKenKey = "K",
	AutoKenCooldown = 1.2,
	Aimbot = false,
	AimbotFov = 250,
	AimbotPrediction = 0.15,
	AimbotPart = "Head",
	AimbotSmooth = 0.35,
	AimbotLock = false,
	KillAuraPreset = "Balanced",
	-- Farm kit (v3.13)
	FarmMode = "Off",
	FastLevel = false,
	FastLevelStop = 2600,
	Endless = false,
	GachaAuto = false,
	GachaMode = "Auto",
	GachaMinMoney = 100000,
	GachaCooldown = 8,
	GachaStopRolls = 10,
	HopPreset = "Lowest players",
	BlackScreen = false,
	PurgeEffects = false,
	-- Utility kit (v3.14)
	StoreFruit = false,
	StoreFruitMode = "Keep N",
	StoreFavourites = "Dragon, Leopard, Kitsune, Dough, Venom",
	BuyHaki = "Off",
	BuyStyle = "Off",
	BuyMoneyFloor = 500000,
	AutoSaber = false,
	SaberNpc = "Saber Expert",
	SaberIsland = "Jungle",
	RaceTarget = "Off",
	RaceIsland = "",
	RaceNpc = "",
	RaceRunning = false,
	RaceAutoAdvance = true,
	-- Sea lairs (v3.15)
	LairTarget = "Off",
	LairAuto = false,
	LairRadius = 300,
	LairHeight = 25,
	LairCooldown = 20,
	-- Performance (v3.15.1)
	CombatScanInterval = 0.3,
	PerfGuard = true,
	-- Bring mobs v2 (v2.5)
	BringOffset = 8,
	BringMaxMobs = 10,
	BringThrottle = 0.1,
	BringYOffset = 2,
	BringIgnoreBosses = true,
	-- Whitelist (v2.5)
	WhiteNames = "",
	WhiteIds = "",
	WhiteFriends = true,
	-- Config v2 / log / palette / keys (v2.5)
	ConfigAutoSave = true,
	ConfigAutoLoad = true,
	ConfigProfile = "default",
	ScanInterval = 60,
	Keybinds = {},
	Waypoints = {},
	Profiles = {},
	ToastsOn = true,
	LogRetention = 200,
	LogVerbosity = "INFO",
	PaletteOpen = false,
	PaletteQuery = "",
	WaypointName = "home",
	-- Boss extras
	CakeProgress = false,
	-- Anti-ban / stability (v2.2)
	SafeMode = true,
	RandomBreaks = true,
	Theme = "Nebula Violet",
	UIEngine = "H7B",
	H7BTheme = "Walver Dark",
	UIScale = 100,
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
	-- Christmas event (v2.4.0)
	ChristmasMaster = false,
	ChristmasPresents = true,
	ChristmasGiftBoxes = true,
	ChristmasElves = true,
	ChristmasKrampus = true,
	ChristmasPickups = true,
	ChristmasChimneys = false,
	ChristmasShops = false,
	ChristmasShopExp = true,
	ChristmasShopFragments = false,
	ChristmasShopHats = false,
	ChristmasGacha = false,
	ChristmasHeight = 16,
	ChristmasElfNames = "Elf",
	ChristmasBoxNames = "Gift Box, GiftBox, Present Box, Crate",
	-- Leviathan hunt (v2.4.0)
	LeviathanAuto = false,
	LeviathanBribeSpy = false,
	LeviathanFragmentCap = 6000,
	LeviathanDeliver = true,
	LeviathanHeight = 25,
	LeviathanFightLimit = 600,
	-- Smart Guard (v2.4.0)
	AntiStuck = true,
	AutoRespawn = true,
	LagGuard = true,
	PingLimit = 600,
}

--// [6] Game data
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

--// [5.5] Sea detection (only shows what works in the current sea)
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

--// [7] Core helpers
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

--// [8] Map helpers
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

--// [9] Remotes
-- Remote calls are paced (human-like gap between calls) and time-boxed, so a
-- server that never answers can't freeze the farm loop.
local lastInvokeAt = 0
local function InvokeCommF(...)
	if not CommF_ then
		return nil
	end
	local args = table.pack(...)
	local gap = Settings.SafeMode and 0.45 or 0.2
	-- Human pacing: every remote call waits a slightly different amount, so the
	-- traffic never looks like a fixed-timer bot. Lag guard doubles the gap when
	-- the server is struggling (dropped calls are what get quests stuck).
	if Settings.HumanizeAttacks then
		gap = gap * (0.85 + math.random() * 0.4)
	end
	if Tools.Guard and Tools.Guard.Throttled then
		gap = gap * 2
	end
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

--// [10] NPCs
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

--// [11] Movement: smooth tween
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

--// Tween engine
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
	speed = tonumber(speed) or tonumber(Settings.TweenSpeed) or 350
	if Settings.SafeMode then
		speed = math.min(speed, tonumber(Settings.TweenSafeCap) or 350)
	end
	-- Human path: the same trip is never flown at exactly the same speed twice,
	-- so movement speed never reads as a constant.
	if Settings.HumanizeAttacks then
		speed = speed * (0.94 + math.random() * 0.12)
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

--// [11b] Safe travel (v2.4.2)
-- Why this exists: the old teleport put you exactly 5 studs above a location
Tools.Safe = Tools.Safe or {}
Tools.Safe.LastGround = nil
Tools.Safe.WetSince = nil
Tools.Safe.LandmarkY = nil

function Tools.Safe.IsWater(inst)
	if not inst then
		return false
	end
	local ok, isWater = pcall(function()
		return inst.Material == Enum.Material.Water
	end)
	if ok and isWater then
		return true
	end
	local name = string.lower(tostring(inst.Name or ""))
	return string.find(name, "water", 1, true) ~= nil
		or string.find(name, "ocean", 1, true) ~= nil
		or string.find(name, "seafloor", 1, true) ~= nil
		or string.find(name, "void", 1, true) ~= nil
end

-- Where is the walkable floor below `pos`? Returns pos-or-nil.
-- A downward ray from high above is the only reliable way to know the TOP of a
-- floating island (the marker is frequently under the mesh).
function Tools.Safe.Ground(pos, height)
	height = Tools.Num(height, 400)
	if type(workspace.Raycast) ~= "function" then
		return nil
	end
	local ok, hit = pcall(function()
		local params = RaycastParams.new()
		params.FilterType = Enum.RaycastFilterType.Exclude
		local filter = {}
		local char = GetCharacter()
		if char then
			for _, part in ipairs(char:GetDescendants()) do
				if part:IsA("BasePart") then
					table.insert(filter, part)
				end
			end
		end
		params.FilterDescendantsInstances = filter
		return workspace:Raycast(pos + Vector3.new(0, height, 0), Vector3.new(0, -(height + 900), 0), params)
	end)
	if not ok or not hit or not hit.Position then
		return nil
	end
	local hitPart = hit.Instance
	if hitPart then
		local node = hitPart
		for _ = 1, 3 do
			if not node then
				break
			end
			if node:FindFirstChildOfClass("Humanoid") then
				return nil -- an NPC / mob / player, not ground
			end
			node = node.Parent
		end
	end
	if hitPart and Tools.Safe.IsWater(hitPart) then
		return nil
	end
	local normal = hit.Normal or Vector3.new(0, 1, 0)
	if normal.Y < 0.5 then
		return nil -- a cliff/wall face, not a floor
	end
	return hit.Position + Vector3.new(0, 4, 0)
end

-- Find the nearest island/land part around a marker and use its top surface.
function Tools.Safe.NearbyLand(pos)
	local best, bestDist = nil, 900
	local containers = { workspace }
	local map = workspace:FindFirstChild("Map")
	if map then
		table.insert(containers, map)
	end
	for _, container in ipairs(containers) do
		for _, child in ipairs(container:GetChildren()) do
			local part = nil
			if child:IsA("BasePart") then
				part = child
			elseif child:IsA("Model") then
				part = child.PrimaryPart or child:FindFirstChildWhichIsA("BasePart", true)
			end
			-- Never "land" on a character (including your own) or a mob.
			local isActor = child:FindFirstChildOfClass("Humanoid") ~= nil
			if not isActor and child.Name == "Characters" then
				isActor = true
			end
			if part and not isActor and not Tools.Safe.IsWater(part) then
				local flat = Vector3.new(part.Position.X, 0, part.Position.Z)
				local dist = (flat - Vector3.new(pos.X, 0, pos.Z)).Magnitude
				if dist < bestDist then
					best, bestDist = part, dist
				end
			end
		end
	end
	return best
end

function Tools.Safe.Landing(pos, opts)
	if not Settings.SafeLanding then
		return pos + Vector3.new(0, 5, 0)
	end
	local ground = Tools.Safe.Ground(pos)
	if ground then
		return ground
	end
	-- Waypoints: the player physically stood on the saved spot, so never trade it
	-- for "some other island's floor" - just arrive slightly above it.
	if opts and opts.exact then
		return pos + Vector3.new(0, 5, 0)
	end
	local land = Tools.Safe.NearbyLand(pos)
	if land then
		local ground2 = Tools.Safe.Ground(land.Position)
		if ground2 then
			return ground2
		end
		return land.Position + Vector3.new(0, 8, 0)
	end
	-- Nothing solid anywhere near: arrive high above the marker and let the
	-- character drop onto whatever is there instead of inside it.
	return pos + Vector3.new(0, Tools.Num(Settings.SkyHopHeight, 240), 0)
end

-- After the move: if we somehow ended up under the target, put us back on top.
function Tools.Safe.Verify(target)
	if not target or not Settings.SafeLanding then
		return
	end
	RunService.Heartbeat:Wait()
	local hrp = GetRoot()
	if hrp and hrp.Position.Y < target.Y - 12 then
		SetAnchor(CFrame.new(target + Vector3.new(0, 6, 0)))
	end
end

-- The one travel entry point for the whole hub: safe landing + sky hop.
function Tools.Safe.Go(pos, opts)
	opts = opts or {}
	if not pos then
		return false
	end
	local target = Tools.Safe.Landing(pos, opts)
	local hrp = GetRoot()
	if not hrp then
		return false
	end
	local flatDist = (Vector3.new(target.X, 0, target.Z) - Vector3.new(hrp.Position.X, 0, hrp.Position.Z)).Magnitude
	local skyHop = Tools.Num(Settings.SkyHopDistance, 250)
	local sky = Tools.Num(Settings.SkyHopHeight, 240)
	if Settings.SafeLanding and not opts.noSkyHop and flatDist > skyHop then
		-- Horizontal part: one jump to the sky ABOVE the destination.
		SetAnchor(CFrame.new(target + Vector3.new(0, sky, 0)))
		RunService.Heartbeat:Wait()
		if not Alive() then
			return false
		end
		-- Vertical part: fly straight down onto the surface. No water crossing.
		local landed = TweenTo(target, Settings.TweenSpeed, 25, opts)
		if not landed then
			SetAnchor(CFrame.new(target))
		end
		Tools.Safe.Verify(target)
		return true
	end
	local ok = TweenTo(target, Settings.TweenSpeed, opts.timeout or 60, opts)
	Tools.Safe.Verify(target)
	return ok
end

-- Called about once a second from the guard loop.
function Tools.Safe.Track()
	local hrp = GetRoot()
	local hum = GetHumanoid()
	if not hrp or not hum or hum.Health <= 0 then
		return
	end
	local ground = Tools.Safe.Ground(hrp.Position, 160)
	if ground and (hrp.Position.Y - ground.Y) < 40 then
		Tools.Safe.LastGround = ground
		Tools.Safe.LandmarkY = ground.Y
	end
	if not Settings.WaterGuard then
		Tools.Safe.WetSince = nil
		return
	end
	local swimming = false
	pcall(function()
		swimming = hum:GetState() == Enum.HumanoidStateType.Swimming
	end)
	local belowWorld = Tools.Safe.LandmarkY and hrp.Position.Y < (Tools.Safe.LandmarkY - 220)
	if swimming or belowWorld then
		Tools.Safe.WetSince = Tools.Safe.WetSince or tick()
		if tick() - Tools.Safe.WetSince > 1.2 then
			Tools.Safe.WetSince = nil
			local rescue = Tools.Safe.LastGround
			if rescue then
				SetAnchor(CFrame.new(rescue + Vector3.new(0, 6, 0)))
			else
				SetAnchor(CFrame.new(hrp.Position + Vector3.new(0, 150, 0)))
			end
			Tools.Notice("water_rescue", "🌊 Rescued you out of the water (Safe Landing).", 8, 5)
		end
	else
		Tools.Safe.WetSince = nil
	end
end

-- Targets we gave up on (stuck protection) are skipped for a while.
local IgnoredUntil = {}
local function Usable(model)
	return TargetAlive(model) and (IgnoredUntil[model] or 0) <= tick()
end

-- Move next to a spot. Goes through the safe-travel engine so you land on a
-- real surface instead of inside geometry or in the sea.
local function MoveNear(pos)
	return Tools.Safe.Go(pos, { timeout = 40 })
end

--// [12] Quest logic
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
			Tools.Safe.Go(root.Position + Vector3.new(0, 3, 5), { noSkyHop = true })
		end
	end
	task.wait(0.25)
	InvokeCommF("StartQuest", quest.Quest, quest.QuestNum or 1)
	currentQuestKey = key
	questKillCount = 0
	questKillKey = key
	return true
end

--// [13] Enemies / bosses / sea beasts / players
local function GetEnemiesFolder()
	return workspace:FindFirstChild("Enemies")
end


local function FindEnemy(name)
	local wanted = string.lower(tostring(name or ""))
	if wanted == "" then
		return nil
	end
	local folder = GetEnemiesFolder()
	if folder then
		local model = folder:FindFirstChild(name)
		if model and Usable(model) then
			return model
		end
		for _, child in ipairs(folder:GetChildren()) do
			local lower = string.lower(child.Name)
			if Usable(child) and (lower == wanted or string.find(lower, wanted, 1, true)) then
				return child
			end
		end
	end
	-- Fallback: event mobs and some bosses spawn outside workspace.Enemies.
	-- A bounded scan (workspace + Map, one folder level deep) keeps
	-- "farm any name I type" working without walking the whole game.
	local containers = { workspace }
	local map = workspace:FindFirstChild("Map")
	if map then
		table.insert(containers, map)
	end
	for _, container in ipairs(containers) do
		for _, child in ipairs(container:GetChildren()) do
			if child:IsA("Model") and child:FindFirstChildOfClass("Humanoid") and Usable(child)
				and string.find(string.lower(child.Name), wanted, 1, true) then
				return child
			end
			if child:IsA("Folder") then
				for _, grand in ipairs(child:GetChildren()) do
					if grand:IsA("Model") and grand:FindFirstChildOfClass("Humanoid") and Usable(grand)
						and string.find(string.lower(grand.Name), wanted, 1, true) then
						return grand
					end
				end
			end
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

-- (The `Tools` table itself is declared at the top of the file: the remote
-- pacing helper needs it before this point.)

function Tools.Folder()
	return workspace:FindFirstChild("SeaBeasts")
end

-- Comma list -> lowercase array. Empty list means "match anything".
function Tools.Parse(text)
	local out = {}
	for item in string.gmatch(tostring(text or ""), "[^,]+") do
		local trimmed = string.lower(string.match(item, "^%s*(.-)%s*$") or "")
		if trimmed ~= "" then
			table.insert(out, trimmed)
		end
	end
	return out
end

function Tools.Matches(name, list)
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

function Tools.NearestBeast()
	local hrp = GetRoot()
	if not hrp then
		return nil
	end
	local filter = Tools.Parse(Settings.SeaBeastFilter)
	local function scan(container)
		if not container then
			return nil
		end
		local best, bestDist = nil, math.huge
		for _, model in ipairs(container:GetChildren()) do
			if Usable(model) and Tools.Matches(model.Name, filter) then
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
	local best = scan(Tools.Folder())
	if best then
		return best
	end
	-- Fallback: sea beasts sometimes sit directly in workspace.
	best = scan(workspace:FindFirstChild("SeaBeast"))
	return best
end

-- Sea events (ships, sharks, sea crews): nearest usable model whose name matches
-- Settings.SeaEventNames, searched in the sea beast folder and the enemies folder.
function Tools.NearestEvent()
	local hrp = GetRoot()
	if not hrp then
		return nil
	end
	local names = Tools.Parse(Settings.SeaEventNames)
	if #names == 0 then
		return nil
	end
	local best, bestDist = nil, math.huge
	for _, container in ipairs({ Tools.Folder(), GetEnemiesFolder() }) do
		if container then
			for _, model in ipairs(container:GetChildren()) do
				if Usable(model) and Tools.Matches(model.Name, names) then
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
	if not spawn and spawns then
		local wanted = string.lower(tostring(enemyName or ""))
		for _, child in ipairs(spawns:GetChildren()) do
			if string.find(string.lower(child.Name), wanted, 1, true) then
				spawn = child
				break
			end
		end
	end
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
	if not Settings.BringMobs then
		return
	end
	local folder = GetEnemiesFolder()
	local hrp = GetRoot()
	if not folder or not hrp then
		return
	end
	local distance = Tools.Num(Settings.BringDistance, 200)
	local offset = Tools.Num(Settings.BringOffset, 8)
	local yOffset = Tools.Num(Settings.BringYOffset, 2)
	local maxMobs = Tools.Num(Settings.BringMaxMobs, 10)
	local moved = 0
	local function isBoss(model)
		local ok, boss = pcall(function()
			return model:GetAttribute("Boss") == true
		end)
		if ok and boss then
			return true
		end
		return string.find(string.lower(model.Name), "boss", 1, true) ~= nil
	end
	-- Void Hub mechanic: put the mob in FRONT of the player, once per tick,
	-- throttled, random X/Z so they never stack on one stud.
	for _, model in ipairs(folder:GetChildren()) do
		if moved >= maxMobs then
			break
		end
		if model ~= targetModel and Usable(model) then
			local root = EnemyRoot(model)
			local skip = root == nil or (Settings.BringIgnoreBosses and isBoss(model))
			if not skip then
				local dist = (root.Position - hrp.Position).Magnitude
				if dist > 6 and dist <= distance then
					local ok = pcall(function()
						if root.Anchored then
							return
						end
						local look = hrp.CFrame.LookVector or Vector3.new(0, 0, -1)
						root.CFrame = CFrame.new(hrp.Position + look * offset
							+ Vector3.new(math.random(-2, 2), yOffset, math.random(-2, 2)))
					end)
					if ok then
						moved = moved + 1
					end
				end
			end
		end
	end
	if moved > 0 then
		Tools.Hit.LastBring = tick()
	end
end

-- Continuous bring loop (Void Hub style): throttled, max N per pass.
Tools.Bring = Tools.Bring or {}
function Tools.Bring.Loop()
	while Alive() do
		if Settings.BringMobs and not Settings.Paused
			and (Settings.AutoFarmLevel or Settings.AutoFarmNearest or Settings.KillAura or Settings.AutoKillMob) then
			pcall(BringMobsNear, nil)
			task.wait(math.max(0.05, Tools.Num(Settings.BringThrottle, 0.1)))
		else
			task.wait(0.4)
		end
	end
end

--// [14] Combat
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
	local ready = {}
	for keyName, enabled in pairs(Settings.SkillKeys) do
		if enabled and now >= (skillReadyAt[keyName] or 0) then
			table.insert(ready, keyName)
		end
	end
	if #ready == 0 then
		return
	end
	-- Random order + a small gap between keys. A fixed Z,X,C,V,F burst on the
	-- same frame every 5 s is the easiest pattern to flag, and it also throws
	-- every skill out at once (wasted cooldowns).
	for index = #ready, 2, -1 do
		local swap = math.random(index)
		ready[index], ready[swap] = ready[swap], ready[index]
	end
	local fired = 0
	for _, keyName in ipairs(ready) do
		if fired >= 3 then
			break
		end
		SendKey(keyName)
		skillReadyAt[keyName] = tick() + 5 + math.random() * 2
		fired = fired + 1
		if fired < #ready then
			task.wait(0.05 + math.random() * 0.07)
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
	local tool = GetEquippedTool()
	if tool then
		if pcall(function()
			tool:Activate()
		end) then
			return true
		end
		local remote = tool:FindFirstChild("RemoteEvent")
		if remote and targetPos then
			return pcall(function()
				remote:FireServer("TAP", targetPos)
			end)
		end
		return false
	end
	if mouse1click then
		return pcall(mouse1click)
	end
	if VirtualInputManager and workspace.CurrentCamera then
		local center = workspace.CurrentCamera.ViewportSize / 2
		return pcall(function()
			VirtualInputManager:SendMouseButtonEvent(center.X, center.Y, 0, true, game, 0)
			VirtualInputManager:SendMouseButtonEvent(center.X, center.Y, 0, false, game, 0)
		end)
	end
	return false
end

-- Humanized attack delay: random jitter around the base delay so the click
-- pattern doesn't look robotic (safety feature, on by default).
local function GetAttackDelay()
	local base = math.max(0.05, Settings.AttackDelayTenths / 10)
	if Settings.SafeMode then
		base = math.max(base, 0.2)
	end
	if Settings.HumanizeAttacks then
		base = base * (0.7 + math.random() * 0.6) -- ±30% jitter
	end
	if Tools.Guard and Tools.Guard.Throttled then
		base = base * 1.6 -- high ping: fewer inputs, nothing gets dropped
	end
	return base
end

--// [15] Farm loop
local lastEquipTry = 0

-- kind: "kill" | "boss" | "elite" | "seabeast" | "quest" | "nearest"
-- True while insurance is recovering an item with this method.
function Diag.Insure.IsActive(method)
	return Diag.Insure.Recovering and Settings.InsuranceOn and Settings.InsuranceMethod == method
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
	return Tools.Safe.Go(part.Position + Vector3.new(0, 3, 0), { noSkyHop = true, timeout = 20 })
end

local function ModeActive(kind)
	if Settings.Paused then
		return false -- master pause: every farm mode reads as OFF
	end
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
	-- 0) Fruit / chest collection goes through the farm loop while it runs.
	-- Two loops driving the character at the same time is what made the old
	-- collector and the farmer fight each other (jitter, missed targets), so the
	-- farmer owns the character and treats a fruit as the highest-priority target.
	if Settings.AutoCollectFruit then
		local fruit = Tools.ESP.Nearest(Tools.ESP.ScanFruits(), Settings.CollectRange)
		if fruit then
			return fruit, fruit.Name, "fruit"
		end
	end
	if Settings.AutoCollectChest then
		local chest = Tools.ESP.Nearest(Tools.ESP.ScanChests(), Settings.CollectRange)
		if chest then
			return chest, "Chest", "chest"
		end
	end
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
		local enemy = Tools.NearestBeast()
		if enemy then
			return enemy, enemy.Name, "seabeast"
		end
	end
	-- 4b) Sea event (ships, sharks, sea crews)
	if Settings.AutoSeaEvent then
		local enemy = Tools.NearestEvent()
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

	if kind == "fruit" or kind == "chest" then
		local part = ModelPart(target)
		if part then
			SetStatus(kind == "fruit" and ("🍒 Collecting fruit: " .. tostring(name)) or "🎁 Collecting chest")
			Tools.Safe.Go(part.Position + Vector3.new(0, 3, 0), { noSkyHop = true })
			FirePrompts(target)
			task.wait(0.4)
			TweenTo(part.Position, Settings.TweenSpeed, 10)
			FirePrompts(target)
			-- Do not keep re-targeting a fruit that refuses to be picked up.
			IgnoredUntil[target] = tick() + 30
		end
		task.wait(0.3)
		return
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

--// [16] Kill Aura loop
local function KillAuraLoop()
	local hoverOn = false
	while Alive() do
		local active = Settings.KillAura and not OnBreak and not Escaping and not Settings.Paused
		if not active then
			if hoverOn then
				Tools.Hover.Disable()
				hoverOn = false
			end
			task.wait(0.25)
		else
			-- RedzHub/Void style: hover above, then a SPHERE scan that does not
			-- filter Y, so mobs below the player are still inside the aura.
			if Settings.AutoHover and not hoverOn then
				hoverOn = Tools.Hover.Enable(Settings.HoverHeight)
			end
			pcall(function()
				local hrp = GetRoot()
				if not hrp then
					return
				end
				local range = Tools.Num(Settings.KillAuraRange, 120)
				local targets = Tools.Hit.Enumerate(Settings.AuraPlayers ~= false)
				local now = tick()
				local hits = 0
				local lastModel = nil
				local lastStep = nil
				-- Never bail out because the detector came back empty: when no hit remote was found we
				-- are in Fallback (tool -> click -> melee -> skills) and the aura keeps hitting.
				for _, entry in ipairs(targets) do
					local distance = (entry.hrp.Position - hrp.Position).Magnitude
					if distance <= range and Tools.Survival.Allowed(entry.model) and Tools.Hit.CanFire(entry.model, now) then
						if Settings.AuraTeleportToTarget then
							Tools.Safe.Go(entry.hrp.Position + Vector3.new(0, Tools.Num(Settings.FarmHeight, 15), 0), { noSkyHop = true, timeout = 6 })
						end
						Tools.Aim.AimAt(entry.hrp)
						if Tools.Hit.Fire(entry.model, hrp) then
							hits = hits + 1
							lastModel = entry.model
							lastStep = Tools.Hit.LastStep
						end
					end
				end
				if hits > 0 then
					local suffix = lastStep and (" · " .. tostring(lastStep)) or ""
					SetStatus("💥 Kill Aura: " .. tostring(hits) .. " hits (" .. tostring(range) .. " studs)" .. suffix)
					-- In remote mode the hit already went out; a second local click would
					-- only add animation packets, which silent hit exists to avoid.
					if Settings.AutoClick and Tools.Hit.Mode ~= "remote" then
						AttackOnce(hrp.Position)
					end
					UseSkills()
					if lastModel then
						BringMobsNear(lastModel)
					end
				end
			end)
			task.wait(math.max(0.05, Tools.Num(Settings.AuraTick, 0.15)))
		end
	end
end

--// [17] Player hunter (bounty farm) loop
local function PlayerHunterLoop()
	while Alive() do
		if Settings.AutoFarmPlayers and not OnBreak and not Escaping and not Settings.Paused then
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

--// [18] Fruits & chests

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

-- Scanning lives in Tools.ESP (see [19]) so ESP and the collector share ONE
-- optimised implementation. These wrappers keep the old call sites working.
local function ScanFruits()
	return Tools.ESP.ScanFruits()
end

local function ScanChests()
	return Tools.ESP.ScanChests()
end

local function ScanSeaBeasts()
	return Tools.ESP.ScanSeaBeasts()
end

local function ScanIslands()
	return Tools.ESP.ScanIslands()
end

local function CollectLoop()
	while Alive() do
		local acted = false
		-- The farm loop collects fruit/chests itself while it is running, so this
		-- loop only works when no farm mode owns the character (otherwise the two
		-- loops fight over the same tweens and miss each other's targets).
		if Settings.Paused or AnyFarmActive() then
			task.wait(0.5)
		else
			if Settings.AutoCollectFruit or Diag.Insure.IsActive("Collect Fruit") then
				local fruits = ScanFruits()
				if #fruits > 0 then
					acted = true
					local best = Tools.ESP.Nearest(fruits, Settings.CollectRange)
					if best then
						SetStatus("🍒 Collecting fruit: " .. best.Name)
						if GoToModel(best) then
							FirePrompts(best)
							task.wait(0.5)
							GoToModel(best)
							FirePrompts(best)
							IgnoredUntil[best] = tick() + 30
						end
					end
				end
			end
			if Alive() and Settings.AutoCollectChest then
				local chests = ScanChests()
				if #chests > 0 then
					acted = true
					local best = Tools.ESP.Nearest(chests, Settings.CollectRange)
					if best then
						SetStatus("🎁 Collecting chest")
						if GoToModel(best) then
							FirePrompts(best)
							task.wait(0.5)
							IgnoredUntil[best] = tick() + 30
						end
					end
				end
			end
			task.wait(acted and 0.25 or 1)
		end
	end
end

--// [19] ESP
-- One highlight + one billboard per object, pooled in ESPObjects.
local ESPObjects = {} -- object -> { Highlight, Billboard, Text }
local ESPLimit = 90

Tools.ESP = Tools.ESP or {}
Tools.ESP.Colors = {
	Player = Color3.fromRGB(255, 80, 80),
	Enemy = Color3.fromRGB(255, 170, 60),
	Fruit = Color3.fromRGB(120, 255, 120),
	Chest = Color3.fromRGB(255, 220, 80),
	Island = Color3.fromRGB(90, 160, 255),
	SeaBeast = Color3.fromRGB(80, 200, 255),
	NPC = Color3.fromRGB(200, 120, 255),
}
Tools.ESP.Cache = { fruitAt = nil, fruits = {} }
-- Enough to catch the fruits people actually hop servers for.
Tools.ESP.RareNames = {
	"dragon", "kitsune", "leopard", "dough", "spirit", "venom", "shadow",
	"buddha", "mammoth", "t-rex", "gas", "yet", "phoenix", "blizzard",
	"portal", "control", "sound", "pain", "gravity", "quake",
}

function Tools.ESP.Distance(part)
	local hrp = GetRoot()
	if not hrp or not part then
		return nil
	end
	return (part.Position - hrp.Position).Magnitude
end

function Tools.ESP.Limit()
	return math.max(100, Tools.Num(Settings.ESP_MaxDistance, 1500))
end

-- "Bandit [42] · 118m"
function Tools.ESP.Label(name, part, extra)
	local text = tostring(name or "?")
	if extra ~= nil and tostring(extra) ~= "" then
		text = text .. " [" .. tostring(extra) .. "]"
	end
	if Settings.ESP_ShowDistance then
		local dist = Tools.ESP.Distance(part)
		if dist then
			text = text .. " · " .. tostring(math.floor(dist)) .. "m"
		end
	end
	return text
end

-- Nearest single object from a list, optionally limited by distance.
function Tools.ESP.Nearest(list, maxDist)
	local best, bestDist = nil, Tools.Num(maxDist, math.huge)
	local hrp = GetRoot()
	if not hrp then
		return nil, nil
	end
	for _, obj in ipairs(list or {}) do
		if obj and obj.Parent and (IgnoredUntil[obj] or 0) <= tick() then
			local part = nil
			pcall(function()
				part = ModelPart(obj)
			end)
			if part then
				local dist = (part.Position - hrp.Position).Magnitude
				if dist < bestDist then
					best, bestDist = obj, dist
				end
			end
		end
	end
	return best, bestDist
end

-- Build a nearest-first list of { obj, part, dist, label, color } for ESP.
function Tools.ESP.Collect(list, color, nameOf, extraOf)
	local out = {}
	local hrp = GetRoot()
	for _, obj in ipairs(list or {}) do
		if obj and obj.Parent then
			local part = nil
			pcall(function()
				part = ModelPart(obj)
			end)
			if part then
				local dist = hrp and (part.Position - hrp.Position).Magnitude or 0
				local name = nameOf and nameOf(obj) or obj.Name
				local extra = extraOf and extraOf(obj) or nil
				table.insert(out, {
					obj = obj,
					part = part,
					dist = dist,
					color = color,
					label = Tools.ESP.Label(name, part, extra),
				})
			end
		end
	end
	table.sort(out, function(a, b)
		return a.dist < b.dist
	end)
	return out
end

-- Fruits: bounded scan. Fruits are workspace models; walking every descendant
-- of the whole game every few seconds is what used to stutter the client.
function Tools.ESP.ScanFruits()
	local cache = Tools.ESP.Cache
	-- nil means "never scanned yet": comparing against 0 breaks during the first
	-- seconds of a session (tick() starts near 0), which is how a cache can look
	-- permanently empty.
	if cache.fruitAt and tick() - cache.fruitAt < 2 then
		return cache.fruits
	end
	cache.fruitAt = tick()
	local out, seen = {}, {}
	local function scan(container, depth)
		for _, child in ipairs(container:GetChildren()) do
			if not seen[child] and IsFruitModel(child) then
				seen[child] = true
				table.insert(out, child)
			elseif depth < 2 and (child:IsA("Folder") or child:IsA("Model")) and Tools.Has(child.Name, { "fruit", "drop" }) then
				scan(child, depth + 1)
			end
		end
	end
	scan(workspace, 0)
	cache.fruits = out
	return out
end

function Tools.ESP.ScanChests()
	local out, seen = {}, {}
	local folder = workspace:FindFirstChild("ChestModels")
	if folder then
		for _, child in ipairs(folder:GetChildren()) do
			if not seen[child] and ModelPart(child) then
				seen[child] = true
				table.insert(out, child)
			end
		end
	end
	if #out == 0 then
		-- Fallback for servers that keep chests somewhere else.
		for _, child in ipairs(workspace:GetChildren()) do
			if not seen[child] and (child:IsA("Model") or child:IsA("BasePart")) then
				if string.find(string.lower(child.Name), "chest", 1, true) and ModelPart(child) then
					seen[child] = true
					table.insert(out, child)
				end
			end
		end
	end
	return out
end

function Tools.ESP.ScanSeaBeasts()
	local out, seen = {}, {}
	local function scan(container, keywords)
		if not container then
			return
		end
		for _, model in ipairs(container:GetChildren()) do
			if not seen[model] and TargetAlive(model) and Tools.Has(model.Name, keywords) then
				seen[model] = true
				table.insert(out, model)
			end
		end
	end
	scan(Tools.Folder(), { "sea beast", "seabeast", "beast", "leviathan", "hydra", "terror" })
	if #out == 0 then
		scan(workspace, { "sea beast", "seabeast", "leviathan", "terror shark" })
	end
	return out
end

-- The game's own location markers. They always exist, which is why they are the
-- guaranteed fallback for Island ESP.
function Tools.ESP.LocationMarkers()
	local out = {}
	local worldOrigin = workspace:FindFirstChild("_WorldOrigin")
	local locations = worldOrigin and worldOrigin:FindFirstChild("Locations")
	if locations then
		for _, child in ipairs(locations:GetChildren()) do
			if child:IsA("BasePart") then
				table.insert(out, child)
			end
		end
	end
	return out
end

function Tools.ESP.ScanIslands()
	local out, seen = {}, {}
	local markerNames = {}
	for _, marker in ipairs(Tools.ESP.LocationMarkers()) do
		markerNames[string.lower(marker.Name)] = true
	end
	-- Real island models can live in workspace or in a Map/Islands folder.
	local containers = { workspace }
	for _, child in ipairs(workspace:GetChildren()) do
		if (child:IsA("Folder") or child:IsA("Model")) and Tools.Has(child.Name, { "map", "island", "location" }) then
			table.insert(containers, child)
		end
	end
	for _, container in ipairs(containers) do
		for _, child in ipairs(container:GetChildren()) do
			if not seen[child] and (child:IsA("Model") or child:IsA("BasePart")) then
				local lower = string.lower(child.Name)
				if markerNames[lower] or string.find(lower, "island", 1, true) then
					local part = ModelPart(child)
					if part then
						seen[child] = true
						table.insert(out, child)
					end
				end
			end
		end
	end
	if #out == 0 then
		-- No island models this server: label the location markers instead.
		return Tools.ESP.LocationMarkers()
	end
	return out
end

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

local function AddESP(model, label, color, offsetY)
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
		highlight.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
		highlight.Parent = model
		local billboard = Instance.new("BillboardGui")
		billboard.Size = UDim2.new(0, 170, 0, 34)
		billboard.AlwaysOnTop = true
		billboard.StudsOffset = Vector3.new(0, offsetY or 3.5, 0)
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
	if entry.Billboard and offsetY then
		entry.Billboard.StudsOffset = Vector3.new(0, offsetY, 0)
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
			if next(ESPObjects) ~= nil then
				ClearAllESP()
			end
			task.wait(1)
		else
			local seen = {}
			local count = 0
			local maxDist = Tools.ESP.Limit()
			local colors = Tools.ESP.Colors
			local function add(item)
				if count >= ESPLimit or not item or not item.obj or not item.obj.Parent then
					return false
				end
				if item.dist and item.dist > maxDist then
					return false
				end
				AddESP(item.obj, item.label, item.color, item.offsetY)
				seen[item.obj] = true
				count = count + 1
				return true
			end
			-- Per-category budget: 25 each. One busy category (usually enemies)
			-- must never starve the others, e.g. islands or chests.
			local function addMany(items)
				local used = 0
				for _, item in ipairs(items) do
					if used >= 25 or count >= ESPLimit then
						break
					end
					if add(item) then
						used = used + 1
					end
				end
			end

			if Settings.PlayerESP then
				local list = {}
				for _, plr in ipairs(Players:GetPlayers()) do
					if plr ~= Player and plr.Character then
						table.insert(list, plr.Character)
					end
				end
				addMany(Tools.ESP.Collect(list, colors.Player, nil, function(char)
					local owner = Players:GetPlayerFromCharacter(char)
					local stats = owner and owner:FindFirstChild("leaderstats")
					local bounty = stats and stats:FindFirstChild("Bounty/Honor")
					if bounty then
						return tostring(bounty.Value)
					end
					return nil
				end))
			end

			if Settings.EnemyESP then
				local list = {}
				local folder = GetEnemiesFolder()
				if folder then
					for _, model in ipairs(folder:GetChildren()) do
						if TargetAlive(model) then
							table.insert(list, model)
						end
					end
				end
				addMany(Tools.ESP.Collect(list, colors.Enemy, nil, function(model)
					local hum = model:FindFirstChildOfClass("Humanoid")
					if hum then
						return tostring(math.floor(hum.Health))
					end
					return nil
				end))
			end

			if Settings.FruitESP then
				addMany(Tools.ESP.Collect(Tools.ESP.ScanFruits(), colors.Fruit))
			end

			if Settings.ChestESP then
				addMany(Tools.ESP.Collect(Tools.ESP.ScanChests(), colors.Chest))
			end

			if Settings.IslandESP then
				local items = Tools.ESP.Collect(Tools.ESP.ScanIslands(), colors.Island)
				for _, item in ipairs(items) do
					-- Islands are big: float the label higher so it clears the terrain.
					item.offsetY = 45
				end
				addMany(items)
			end

			if Settings.SeaBeastESP then
				addMany(Tools.ESP.Collect(Tools.ESP.ScanSeaBeasts(), colors.SeaBeast))
			end

			if Settings.NPCEsp then
				local list = {}
				local scanned = 0
				for _, name in ipairs(GetNPCList()) do
					scanned = scanned + 1
					if scanned > 300 or count >= ESPLimit then
						break
					end
					local model = FindNPCByName(name)
					if model and model.Parent then
						table.insert(list, model)
					end
				end
				addMany(Tools.ESP.Collect(list, colors.NPC))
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

--// [19c] WORLD EVENTS (v3.3.0)
-- Pure detection: Tools.Scan's `events` kind + Tools.Scan.GetLightingState() for moon windows, and
-- Tools.Scan.WatchEvent() for spawn alerts. No remote is fired anywhere in this tab.
Tools.Events = Tools.Events or {}
Tools.Events.Alerts = 0
Tools.Events.Last = "idle"
Tools.Events.LastAlertAt = -999
Tools.Events.Started = false
Tools.Events.Keys = { "Kitsune", "Full Moon", "Meteor", "Chalice", "Mirage" }
Tools.Events.Words = {
	["Kitsune"] = { "kitsune", "shrine" },
	["Full Moon"] = { "moon" },
	["Meteor"] = { "meteor" },
	["Chalice"] = { "chalice" },
	["Mirage"] = { "mirage" },
}

function Tools.Events.KeyOf(name)
	local lower = string.lower(tostring(name or ""))
	for _, key in ipairs(Tools.Events.Keys) do
		for _, word in ipairs(Tools.Events.Words[key] or {}) do
			if string.find(lower, word, 1, true) then
				return key
			end
		end
	end
	return nil
end

function Tools.Events.Filter()
	local want = tostring(Settings.EventFilter or "All")
	if want == "All" or want == "" then
		return nil
	end
	return want
end

function Tools.Events.DetectorUp()
	if not (Tools.Scan and Tools.Scan.Online) then
		return false
	end
	return Tools.Scan.Online("events")
end

-- Everything the tab considers "a live event": detected event models/folders plus the moon window
-- the lighting state implies. Distance is only meaningful for world models.
function Tools.Events.Live()
	local out = {}
	local hrp = GetRoot()
	local range = Tools.Num(Settings.EventRange, 1500)
	local want = Tools.Events.Filter()
	if Tools.Scan and Tools.Scan.Get then
		for _, entry in ipairs(Tools.Scan.Get("events")) do
			local inst = entry.instance
			local key = Tools.Events.KeyOf(entry.name)
			if inst and key and (want == nil or want == key) then
				local part = nil
				pcall(function()
					part = ModelPart(inst)
				end)
				local dist = nil
				if part and hrp then
					dist = (part.Position - hrp.Position).Magnitude
				end
				if want ~= nil or dist == nil or dist <= range then
					table.insert(out, { Name = entry.name, Key = key, Instance = inst, Dist = dist })
				end
			end
		end
	end
	local lit = nil
	pcall(function()
		lit = Tools.Scan.GetLightingState()
	end)
	if type(lit) == "table" and lit.FullMoon and (want == nil or want == "Full Moon") then
		table.insert(out, {
			Name = "Full Moon" .. (lit.MoonObject and (" (" .. tostring(lit.MoonObject) .. ")") or ""),
			Key = "Full Moon",
			Instance = nil,
			Dist = nil,
			Lighting = true,
		})
	end
	table.sort(out, function(a, b)
		if (a.Dist == nil) ~= (b.Dist == nil) then
			return a.Dist ~= nil
		end
		if a.Dist and b.Dist then
			return a.Dist < b.Dist
		end
		return a.Name < b.Name
	end)
	return out
end

function Tools.Events.ListText()
	if not Tools.Events.DetectorUp() then
		local lit = nil
		pcall(function()
			lit = Tools.Scan.GetLightingState()
		end)
		if type(lit) == "table" and lit.FullMoon then
			return "detector offline — retry (no event models discovered)\nLighting: Full Moon detected · clock " .. tostring(lit.ClockTime or "?")
		end
		return "detector offline — retry (no event models discovered yet; 🔄 Rescan Events)"
	end
	local live = Tools.Events.Live()
	if #live == 0 then
		return "No event in range " .. tostring(math.floor(Tools.Num(Settings.EventRange, 1500))) .. "m · filter " .. tostring(Settings.EventFilter or "All")
	end
	local lines = {}
	for i, item in ipairs(live) do
		if i > 6 then
			table.insert(lines, "… " .. tostring(#live - 6) .. " more")
			break
		end
		local where = item.Dist and (tostring(math.floor(item.Dist)) .. "m") or "lighting"
		table.insert(lines, string.format("● %s · %s · %s", item.Key, item.Name, where))
	end
	return table.concat(lines, "\n")
end

function Tools.Events.LightText()
	local lit = nil
	pcall(function()
		lit = Tools.Scan.GetLightingState()
	end)
	if type(lit) ~= "table" then
		return "Lighting: unreadable (detector offline — retry)"
	end
	return string.format("Lighting: clock %s · %s · brightness %s · %s", tostring(lit.ClockTime or "?"), lit.Night and "night" or "day", tostring(lit.Brightness or "?"), lit.FullMoon and ("full moon (" .. tostring(lit.MoonObject or "?") .. ")") or "no moon object")
end

function Tools.Events.StatusText()
	local live = Tools.Events.Live()
	return string.format("Events: %d live · filter %s · alerts %d · detector %s\nLast: %s", #live, tostring(Settings.EventFilter or "All"), Tools.Events.Alerts, Tools.Events.DetectorUp() and "online" or "offline", tostring(Tools.Events.Last))
end

-- Called by WatchEvent. Only fires when alerts are on, the key matches the filter and it is in range.
function Tools.Events.Alert(inst, key)
	if not Settings.EventAlerts then
		return
	end
	local want = Tools.Events.Filter()
	if want ~= nil and want ~= key then
		return
	end
	local name = "?"
	pcall(function()
		name = tostring(inst.Name)
	end)
	local dist = nil
	pcall(function()
		local part = ModelPart(inst)
		local hrp = GetRoot()
		if part and hrp then
			dist = (part.Position - hrp.Position).Magnitude
		end
	end)
	if dist and dist > Tools.Num(Settings.EventRange, 1500) then
		return
	end
	Tools.Events.Alerts = Tools.Events.Alerts + 1
	Tools.Events.LastAlertAt = tick()
	Tools.Events.Last = "alert: " .. key .. " — " .. name
	Notify("🌋 World Event", key .. ": " .. name .. (dist and string.format(" (%.0fm)", dist) or ""), 6)
	Tools.Log.Add("INFO", "Event detected: " .. key .. " · " .. name)
end

-- Subscribe once (WatchEvent replays anything already discovered, then reports new spawns).
function Tools.Events.Begin()
	if Tools.Events.Started then
		return
	end
	Tools.Events.Started = true
	for _, key in ipairs(Tools.Events.Keys) do
		for _, word in ipairs(Tools.Events.Words[key] or {}) do
			pcall(function()
				Tools.Scan.WatchEvent(word, function(inst)
					Tools.Events.Alert(inst, key)
				end)
			end)
		end
	end
end

-- Walk to the nearest detected event model. Lighting-only "events" cannot be walked to.
function Tools.Events.GoNearest()
	local best, bestDist = nil, math.huge
	for _, item in ipairs(Tools.Events.Live()) do
		if item.Instance and item.Dist and item.Dist < bestDist then
			best, bestDist = item.Instance, item.Dist
		end
	end
	if not best then
		Tools.Events.Last = "nothing walkable in range"
		return false
	end
	local reached = false
	pcall(function()
		reached = GoToModel(best)
	end)
	if reached then
		Tools.Events.Last = string.format("went to %s (%.0fm)", tostring(best.Name), bestDist)
		SetStatus("🌋 Events: " .. tostring(best.Name))
	end
	return reached
end

function Tools.Events.Step()
	if Settings.Paused then
		return
	end
	Tools.Events.Begin()
	if not Tools.Events.DetectorUp() then
		Tools.Events.Last = "detector offline — retry"
		if Tools.Scan.Age and Tools.Scan.Age() > 10 then
			Tools.Scan.Refresh("events")
		end
		return
	end
	if Settings.EventTravel and tick() - (Tools.Events.LastAlertAt or -999) > Tools.Num(Settings.EventTravelCooldown, 10) then
		pcall(Tools.Events.GoNearest)
	end
end

function Tools.Events.Loop()
	while Alive() do
		local ok, err = pcall(Tools.Events.Step)
		if not ok then
			Tools.Events.Last = "error: " .. tostring(err)
		end
		task.wait(1)
	end
end

--// [20] Player mods
local lastWalkSpeed = nil
local lastJumpPower = nil

local function PlayerModsLoop()
	while Alive() do
		local hum = GetHumanoid()
		if hum and hum.Health > 0 then
			if Settings.WalkSpeedOn then
				local ws = Settings.WalkSpeedValue
				if Settings.SafeMode then
					local capped = math.min(ws, 40)
					if capped ~= ws then
						-- Explain the clamp once, so a slider that "does nothing"
						-- does not look broken.
						Tools.Notice("safemode_walkspeed", "🛡️ Safe Mode caps WalkSpeed at 40 - turn Safe Mode off for the full speed.", 120, 7)
					end
					ws = capped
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
					local capped = math.min(jp, 120)
					if capped ~= jp then
						Tools.Notice("safemode_jump", "🛡️ Safe Mode caps JumpPower at 120 - turn Safe Mode off for the full value.", 120, 7)
					end
					jp = capped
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

--// [20b] STORAGE (v3.4.0)
-- Deposits fruit from the backpack into the dock/storage the game exposes. Everything is read through
-- Tools.Scan: the storage object + its remote (GetStorageState), and the backpack (GetInventory).
-- No name is hardcoded, and every attempt is pcall'd, rate-limited and verified by re-reading the bag.
Tools.Storage = Tools.Storage or {}
Tools.Storage.Stored = 0
Tools.Storage.Fails = 0
Tools.Storage.Last = "idle"
Tools.Storage.LastAt = -999
Tools.Storage.State = nil

function Tools.Storage.IsFruit(item)
	if not item or not item.lower then
		return false
	end
	if string.find(item.lower, "fruit", 1, true) then
		return true
	end
	local _, rank = Tools.Scan.RarityOf(item.name)
	return (rank or 0) > 0
end

function Tools.Storage.Fruits()
	local out = {}
	for _, item in ipairs(Tools.Scan.GetInventory() or {}) do
		if Tools.Storage.IsFruit(item) then
			table.insert(out, item)
		end
	end
	return out
end

function Tools.Storage.Keep()
	return math.max(0, Tools.Num(Settings.StorageKeep, 3))
end

-- How many are over the threshold right now. The threshold itself comes from the v3.14 store mode
-- (keep N / store all / keep favourites) when Tools.Utility is loaded.
function Tools.Storage.Excess()
	local fruits = Tools.Storage.Fruits()
	local total = #fruits
	if Tools.Utility and type(Tools.Utility.KeepSet) == "function" then
		local keep = Tools.Utility.KeepSet(fruits)
		local kept = 0
		for _, item in ipairs(fruits) do
			if keep[item.name] then
				kept = kept + 1
			end
		end
		return math.max(0, total - kept), total
	end
	return math.max(0, total - Tools.Storage.Keep()), total
end

function Tools.Storage.Payload(remote, name)
	local mode = tostring(Settings.StoragePayload or "Name")
	if string.find(mode, "Invoke", 1, true) then
		return remote:InvokeServer(name)
	elseif string.find(mode, "1", 1, true) then
		return remote:FireServer(name, 1)
	end
	return remote:FireServer(name)
end

function Tools.Storage.CountNamed(name)
	local lower = string.lower(tostring(name or ""))
	local n = 0
	for _, item in ipairs(Tools.Scan.GetInventory() or {}) do
		if item.lower == lower then
			n = n + 1
		end
	end
	return n
end

function Tools.Storage.StatusText()
	local state = Tools.Storage.State
	local near = state and state.nearStorage and "in range" or "out of range"
	local excess, total = Tools.Storage.Excess()
	return string.format("Storage: %s · %s · %d fruit in bag · keep %d · %d to store\nNoops: %d · stored %d · last: %s", Tools.Storage.DetectorText(), near, total, Tools.Storage.Keep(), excess, Tools.Storage.Fails, Tools.Storage.Stored, tostring(Tools.Storage.Last))
end

function Tools.Storage.DetectorText()
	local state = Tools.Storage.State
	if state == nil then
		return "detector offline — retry"
	end
	if state.storageRemote == nil then
		return "detector offline — retry (no store remote)"
	end
	return "detector online"
end

function Tools.Storage.Refresh()
	local ok, state = pcall(function()
		return Tools.Scan.GetStorageState()
	end)
	Tools.Storage.State = ok and state or nil
	if Tools.Storage.State == nil then
		Tools.Storage.Last = "detector offline — retry (storage)"
	end
	return Tools.Storage.State
end

-- One deposit: fire the discovered store remote, then prove the bag actually shrank.
function Tools.Storage.Store(item)
	if not item then
		Tools.Storage.Last = "nothing to store"
		return false
	end
	local state = Tools.Storage.Refresh()
	if state == nil then
		Tools.Storage.Last = "detector offline — retry (storage)"
		return false
	end
	if not state.storageRemote then
		Tools.Storage.Last = "detector offline — retry (no store remote)"
		return false
	end
	if not state.nearStorage then
		Tools.Storage.Last = "not near storage"
		return false
	end
	local gap = Tools.Num(Settings.StorageCooldown, 2)
	if tick() - (Tools.Storage.LastAt or -999) < gap then
		Tools.Storage.Last = string.format("cooling down (%.1fs left)", gap - (tick() - Tools.Storage.LastAt))
		return false
	end
	Tools.Storage.LastAt = tick()
	local before = Tools.Storage.CountNamed(item.name)
	local ok, err = pcall(Tools.Storage.Payload, state.storageRemote, item.name)
	if not ok then
		Tools.Storage.Last = "remote error: " .. tostring(err)
		return false
	end
	task.wait(0.4)
	if Tools.Scan.InvalidateState then
		Tools.Scan.InvalidateState()
	end
	local after = Tools.Storage.CountNamed(item.name)
	if after < before then
		Tools.Storage.Stored = Tools.Storage.Stored + 1
		Tools.Storage.Last = string.format("stored %s (%s)", tostring(item.name), tostring(state.storageRemote.Name))
		SetStatus("📦 Storage: stored " .. tostring(item.name))
		return true
	end
	Tools.Storage.Fails = Tools.Storage.Fails + 1
	Tools.Storage.Last = string.format("%s via %s → bag unchanged (payload may differ on this build)", tostring(item.name), tostring(state.storageRemote.Name))
	return false
end

function Tools.Storage.Step()
	if Settings.Paused or not Settings.StorageAuto then
		return
	end
	local state = Tools.Storage.Refresh()
	if state == nil or not state.storageRemote then
		return -- StatusText already says "detector offline — retry"
	end
	if not state.nearStorage then
		Tools.Storage.Last = "not near storage"
		return
	end
	local excess = Tools.Storage.Excess()
	if excess <= 0 then
		return
	end
	local fruits = Tools.Storage.Fruits()
	if Tools.Utility and type(Tools.Utility.KeepSet) == "function" then
		local keep = Tools.Utility.KeepSet(fruits)
		for _, item in ipairs(fruits) do
			if not keep[item.name] then
				pcall(Tools.Storage.Store, item)
				return
			end
		end
		return
	end
	-- store the lowest-value fruit first so a mythical is never dumped by accident
	table.sort(fruits, function(a, b)
		local _, ra = Tools.Scan.RarityOf(a.name)
		local _, rb = Tools.Scan.RarityOf(b.name)
		if (ra or 0) ~= (rb or 0) then
			return (ra or 0) < (rb or 0)
		end
		return a.lower < b.lower
	end)
	pcall(Tools.Storage.Store, fruits[1])
end

function Tools.Storage.Loop()
	while Alive() do
		local ok, err = pcall(Tools.Storage.Step)
		if not ok then
			Tools.Storage.Last = "error: " .. tostring(err)
		end
		task.wait(1)
	end
end

--// [20c] BOAT / SAIL (v3.5.0)
-- Spawn → helm → heading → arrival. Reads the boat through Tools.Scan.GetBoatState(); the spawn/helm
-- names come from the detector, and control is written on the vehicle seat (there is no "heading remote"
-- in the game — a boat is driven by its seat, so that is what this drives, pcall'd and rate-limited).
Tools.Boat = Tools.Boat or {}
Tools.Boat.Spawns = 0
Tools.Boat.Ticks = 0
Tools.Boat.Last = "idle"
Tools.Boat.LastAt = -999
Tools.Boat.Steer = 0
Tools.Boat.Throttle = 0
Tools.Boat.Target = nil

function Tools.Boat.State()
	local ok, state = pcall(function()
		return Tools.Scan.GetBoatState()
	end)
	return ok and state or nil
end

function Tools.Boat.SpawnRemote()
	local remote = nil
	pcall(function()
		remote = Tools.Scan.GetRemote("spawnboat") or Tools.Scan.GetRemote("boat") or Tools.Scan.GetRemote("sail")
	end)
	return remote
end

-- Nearest boat model the detector found (used for the helm prompt even when GetBoatState is empty).
function Tools.Boat.NearestBoat()
	local best, bestDist = nil, math.huge
	for _, entry in ipairs(Tools.Scan.Get("boats")) do
		local dist = Tools.Scan.InstanceDistance(entry.instance)
		if dist and dist < bestDist then
			best, bestDist = entry.instance, dist
		end
	end
	return best, bestDist
end

function Tools.Boat.Spawn()
	local remote = Tools.Boat.SpawnRemote()
	if not remote then
		Tools.Boat.Last = "detector offline — retry (no spawn remote)"
		return false
	end
	local mode = tostring(Settings.BoatPayload or "None")
	local ok, err = pcall(function()
		if string.find(string.lower(mode), "invoke", 1, true) then
			return remote:InvokeServer()
		elseif mode == "Name" then
			return remote:FireServer("boat")
		end
		return remote:FireServer()
	end)
	if not ok then
		Tools.Boat.Last = "spawn error: " .. tostring(err)
		return false
	end
	Tools.Boat.Spawns = Tools.Boat.Spawns + 1
	Tools.Boat.Last = "spawned via " .. tostring(remote.Name)
	SetStatus("⛵ Boat: spawning")
	return true
end

-- Finding the helm: whatever prompt/clickable the boat carries.
function Tools.Boat.Seat()
	local boat = Tools.Boat.NearestBoat()
	if not boat and Tools.Boat.State() then
		boat = Tools.Scan.Get("boats")[1] and Tools.Scan.Get("boats")[1].instance or nil
	end
	if not boat then
		return nil, nil
	end
	local seat = nil
	pcall(function()
		seat = boat:FindFirstChildWhichIsA("VehicleSeat", true) or boat:FindFirstChildWhichIsA("Seat", true)
	end)
	return boat, seat
end

function Tools.Boat.Helm()
	local boat, seat = Tools.Boat.Seat()
	if not boat then
		Tools.Boat.Last = "no boat found"
		return false
	end
	local fired = false
	pcall(function()
		for _, descendant in ipairs(boat:GetDescendants()) do
			if descendant:IsA("ProximityPrompt") and fireproximityprompt then
				pcall(fireproximityprompt, descendant)
				fired = true
			elseif descendant:IsA("ClickDetector") and fireclickdetector then
				pcall(fireclickdetector, descendant)
				fired = true
			end
		end
	end)
	if seat then
		pcall(function()
			local char = Tools.Scan.LocalCharacter()
			local hum = char and char:FindFirstChildOfClass("Humanoid")
			if hum then
				hum.Sit = true
			end
		end)
	end
	if fired or seat then
		Tools.Boat.Last = "took the helm"
		return true
	end
	Tools.Boat.Last = "no helm prompt on the boat"
	return false
end

-- Nearest island as a sail target (the detector already classifies them).
function Tools.Boat.Waypoint()
	local best, bestDist, bestName = nil, math.huge, nil
	for _, entry in ipairs(Tools.Scan.Get("islands")) do
		local dist = Tools.Scan.InstanceDistance(entry.instance)
		if dist and dist < bestDist then
			best, bestDist, bestName = entry.instance, dist, entry.name
		end
	end
	return best, bestDist, bestName
end

-- One drive tick: throttle 1, steer proportional to the bearing error, pcall'd property writes.
function Tools.Boat.Drive()
	local boat, seat = Tools.Boat.Seat()
	if not seat then
		Tools.Boat.Last = "no seat to steer"
		return false
	end
	local target = Tools.Boat.Waypoint()
	if not target then
		Tools.Boat.Last = "no island to sail to"
		return false
	end
	local tpos = nil
	pcall(function()
		local part = target.PrimaryPart or target:FindFirstChildWhichIsA("BasePart", true)
		tpos = part and part.Position or nil
	end)
	local root = Tools.Scan.RootPart()
	if not tpos or not root then
		Tools.Boat.Last = "no position to steer from"
		return false
	end
	local delta = tpos - root.Position
	local arrive = Tools.Num(Settings.BoatArrive, 40)
	local dist = Vector3.new(delta.X, 0, delta.Z).Magnitude
	if dist <= arrive then
		Tools.Boat.Throttle = 0
		Tools.Boat.Steer = 0
		Tools.Boat.Last = string.format("arrived (%.0fm)", dist)
		return true
	end
	local function angleOf(v)
		if math.atan2 then
			return math.atan2(v.X, v.Z)
		end
		return math.atan(v.X, v.Z) -- Luau supports atan(y, x); vanilla Lua 5.4 dropped atan2
	end
	local want = angleOf(delta)
	local have = 0
	pcall(function()
		local cf = root.CFrame
		have = angleOf(cf.LookVector)
	end)
	local diff = ((want - have + math.pi) % (2 * math.pi)) - math.pi
	local steer = diff * 2
	if steer < -1 then
		steer = -1
	elseif steer > 1 then
		steer = 1
	end
	local ok = pcall(function()
		seat.ThrottleFloat = 1
		seat.SteerFloat = steer
		seat.Throttle = 1
		seat.Steer = math.floor(steer * 10)
	end)
	if not ok then
		Tools.Boat.Last = "seat rejected control"
		return false
	end
	Tools.Boat.Throttle = 1
	Tools.Boat.Steer = steer
	Tools.Boat.Target = target.Name
	Tools.Boat.Ticks = Tools.Boat.Ticks + 1
	Tools.Boat.Last = string.format("sailing to %s (%.0fm, steer %.2f)", tostring(target.Name), dist, steer)
	return true
end

function Tools.Boat.Stop()
	local _, seat = Tools.Boat.Seat()
	if seat then
		pcall(function()
			seat.ThrottleFloat = 0
			seat.SteerFloat = 0
			seat.Throttle = 0
			seat.Steer = 0
		end)
	end
	Tools.Boat.Throttle = 0
	Tools.Boat.Steer = 0
	Tools.Boat.Last = "stopped"
end

function Tools.Boat.StatusText()
	local state = Tools.Boat.State()
	if state == nil then
		return "Boat: detector offline — retry"
	end
	local spawn = Tools.Boat.SpawnRemote()
	local lines = {
		string.format("Boat: %s · %s · seat %s", state.hasBoat and "in the water" or "none", state.hasBoat and (tostring(state.hp or "?") .. "/" .. tostring(state.maxHp or "?")) or "-", state.seatOccupied and "you" or "empty"),
		string.format("Spawn remote: %s · heading %s · tick %d", spawn and tostring(spawn.Name) or "not discovered", Tools.Boat.Throttle == 1 and ("→ " .. tostring(Tools.Boat.Target or "?")) or "idle", Tools.Boat.Ticks),
		"Last: " .. tostring(Tools.Boat.Last),
	}
	return table.concat(lines, "\n")
end

function Tools.Boat.Step()
	if Settings.Paused or not Settings.BoatAuto then
		return
	end
	local state = Tools.Boat.State()
	if state == nil then
		Tools.Boat.Last = "detector offline — retry"
		return
	end
	if not state.hasBoat then
		if tick() - (Tools.Boat.LastAt or -999) < 5 then
			return
		end
		Tools.Boat.LastAt = tick()
		pcall(Tools.Boat.Spawn)
		return
	end
	if not state.seatOccupied then
		if tick() - (Tools.Boat.LastAt or -999) < 2 then
			return
		end
		Tools.Boat.LastAt = tick()
		pcall(Tools.Boat.Helm)
		return
	end
	pcall(Tools.Boat.Drive)
end

function Tools.Boat.Loop()
	while Alive() do
		local ok, err = pcall(Tools.Boat.Step)
		if not ok then
			Tools.Boat.Last = "error: " .. tostring(err)
		end
		task.wait(0.1)
	end
end

--// [20d] MASTERY FARM (v3.7.0)
-- Reads the equipped weapon's mastery through Tools.Scan (no hardcoded item names), then runs the
-- idle farm: hover at the configured height, Kill Aura on, skills on, until the target is reached.
-- A nil reading is "detector offline": the tab shows the banner and the loop does nothing — it never
-- guesses a mastery value and never claims progress it cannot see.
Tools.Mastery = Tools.Mastery or {}
Tools.Mastery.Auto = false
Tools.Mastery.Ticks = 0
Tools.Mastery.Last = "idle"
Tools.Mastery.LastAt = -999
Tools.Mastery.Offline = false
Tools.Mastery.Done = false
Tools.Mastery.Started = false
Tools.Mastery.Reads = 0
Tools.Mastery.Best = nil

function Tools.Mastery.WeaponName()
	local configured = tostring(Settings.MasteryWeapon or "")
	if configured ~= "" then
		return configured
	end
	local name = nil
	pcall(function()
		local tool = GetEquippedTool()
		name = tool and tool.Name or nil
	end)
	return name
end

-- { name, mastery, target, offline } — mastery is nil when the game does not expose it.
function Tools.Mastery.Read()
	local name = Tools.Mastery.WeaponName()
	Tools.Mastery.Reads = Tools.Mastery.Reads + 1
	if not name then
		return { name = nil, mastery = nil, target = Tools.Num(Settings.MasteryTarget, 100), offline = true, why = "no weapon equipped" }
	end
	local value = nil
	pcall(function()
		value = Tools.Scan.GetMastery(name)
	end)
	if type(value) ~= "number" then
		return { name = name, mastery = nil, target = Tools.Num(Settings.MasteryTarget, 100), offline = true, why = "mastery not exposed for " .. tostring(name) }
	end
	if Tools.Mastery.Best == nil or value > Tools.Mastery.Best then
		Tools.Mastery.Best = value
	end
	return { name = name, mastery = value, target = Tools.Num(Settings.MasteryTarget, 100), offline = false }
end

function Tools.Mastery.StatusText()
	local read = Tools.Mastery.Read()
	local equipped = read.name or "none"
	if read.offline then
		return table.concat({
			string.format("Mastery: detector offline — retry (%s)", tostring(read.why or "unknown")),
			string.format("Equipped: %s · target %d · auto %s", equipped, read.target, Settings.MasteryAuto and "ON" or "off"),
			"Last: " .. tostring(Tools.Mastery.Last),
		}, "\n")
	end
	local pct = read.target > 0 and math.floor((read.mastery / read.target) * 100) or 100
	return table.concat({
		string.format("Mastery: %s %d / %d (%d%%)", equipped, read.mastery, read.target, pct),
		string.format("Auto %s · hover %d · skills %s · ticks %d", Settings.MasteryAuto and "ON" or "off",
			Tools.Num(Settings.MasteryHoverHeight, 25), Settings.MasteryUseSkills and "ON" or "off", Tools.Mastery.Ticks),
		"Last: " .. tostring(Tools.Mastery.Last),
	}, "\n")
end

function Tools.Mastery.Start()
	Tools.Mastery.Auto = true
	Tools.Mastery.Done = false
	Tools.Mastery.Last = "armed — waiting for a mastery reading"
	Settings.MasteryAuto = true
	pcall(function()
		Library.Flags["Walver_MasteryAuto"] = true
	end)
	return true
end

function Tools.Mastery.Stop(reason)
	Tools.Mastery.Auto = false
	Settings.MasteryAuto = false
	pcall(function()
		Library.Flags["Walver_MasteryAuto"] = false
	end)
	-- Only undo what this module turned on; a player's own Kill Aura setting stays as they left it.
	if Settings.MasteryFarmStarted then
		Settings.MasteryFarmStarted = false
		pcall(function()
			Settings.KillAura = false
		end)
	end
	Tools.Mastery.Last = tostring(reason or "stopped")
	return true
end

function Tools.Mastery.Step()
	if Settings.Paused or not Settings.MasteryAuto then
		return
	end
	if tick() - (Tools.Mastery.LastAt or -999) < 0.5 then
		return
	end
	Tools.Mastery.LastAt = tick()
	Tools.Mastery.Ticks = Tools.Mastery.Ticks + 1
	local read = Tools.Mastery.Read()
	Tools.Mastery.Offline = read.offline
	if read.offline then
		Tools.Mastery.Last = "detector offline — retry (" .. tostring(read.why or "?") .. ")"
		return
	end
	if read.mastery >= read.target then
		Tools.Mastery.Done = true
		Tools.Mastery.Stop(string.format("target reached (%d/%d) — stopped", read.mastery, read.target))
		pcall(function()
			Notify("Walver Mastery", string.format("%s is at %d/%d mastery — farm stopped.", tostring(read.name), read.mastery, read.target), 6)
		end)
		return
	end
	-- Farm: hover at the mastery height, Kill Aura on, skills as configured.
	local hovered = false
	pcall(function()
		if not Tools.Hover.On then
			hovered = Tools.Hover.Enable(Tools.Num(Settings.MasteryHoverHeight, 25))
		end
	end)
	if not Settings.KillAura then
		Settings.KillAura = true
		Settings.MasteryFarmStarted = true
	end
	if Settings.MasteryUseSkills and not Settings.UseSkills then
		Settings.UseSkills = true
	end
	Tools.Mastery.Last = string.format("farming %s · %d/%d mastery", tostring(read.name), read.mastery, read.target)
	Tools.Mastery.Started = true
	if hovered then
		SetStatus("📈 Mastery: " .. tostring(read.name) .. " " .. tostring(read.mastery) .. "/" .. tostring(read.target))
	end
end

function Tools.Mastery.Loop()
	while Alive() do
		local ok, err = pcall(Tools.Mastery.Step)
		if not ok then
			Tools.Mastery.Last = "error: " .. tostring(err)
		end
		task.wait(0.25)
	end
end

--// [20e] FISHING (v3.8.0)
-- Detect: rod in the bag + a fishing prompt/remote from Tools.Scan + the bite/minigame nodes the
-- fishing UI shows. Attempt: equip the rod, fire the cast path, wait for a bite, send the minigame
-- input, fire the reel path. Verify: the phase only advances when the state actually changed — a
-- timeout recasts and is counted, it is never reported as a catch.
Tools.Fishing = Tools.Fishing or {}
Tools.Fishing.Phase = "idle"
Tools.Fishing.LastAt = -999
Tools.Fishing.Last = "idle"
Tools.Fishing.Casts = 0
Tools.Fishing.Bites = 0
Tools.Fishing.Reels = 0
Tools.Fishing.Timeouts = 0
Tools.Fishing.PhaseAt = 0
Tools.Fishing.Since = 0

function Tools.Fishing.State()
	local ok, state = pcall(function()
		return Tools.Scan.GetFishingState()
	end)
	return ok and state or nil
end

function Tools.Fishing.RodName()
	local configured = tostring(Settings.FishingRod or "")
	if configured ~= "" then
		return configured
	end
	local state = Tools.Fishing.State()
	return state and state.rod or nil
end

function Tools.Fishing.Prompt()
	local function scan()
		local best, bestDist = nil, math.huge
		pcall(function()
			for _, entry in ipairs(Tools.Scan.Get("fishingPrompts")) do
				local dist = Tools.Scan.InstanceDistance(entry.instance)
				if dist and dist < bestDist then
					best, bestDist = entry, dist
				end
			end
		end)
		return best, bestDist
	end
	local best, bestDist = scan()
	if best then
		return best.instance, bestDist
	end
	-- Miss: one refresh, same rule GetRemote uses. A rod can be dropped after the boot scan.
	pcall(function()
		Tools.Scan.Invalidate()
		Tools.Scan.Refresh("fishing prompt miss")
	end)
	best, bestDist = scan()
	return best and best.instance or nil, bestDist
end

function Tools.Fishing.CastRemote()
	local remote = nil
	pcall(function()
		remote = Tools.Scan.GetRemote("cast") or Tools.Scan.GetRemote("fishing")
	end)
	return remote
end

function Tools.Fishing.ReelRemote()
	local remote = nil
	pcall(function()
		remote = Tools.Scan.GetRemote("reel") or Tools.Scan.GetRemote("fishing")
	end)
	return remote
end

-- Fire a prompt/clickdetector/cast remote, in that preference order unless the player pinned a path.
function Tools.Fishing.FireCast()
	local path = tostring(Settings.FishingCastPath or "Auto")
	local prompt = Tools.Fishing.Prompt()
	local remote = Tools.Fishing.CastRemote()
	local did = false
	if prompt and path ~= "Remote" then
		pcall(function()
			if prompt:IsA("ProximityPrompt") and fireproximityprompt then
				fireproximityprompt(prompt)
				did = true
			elseif prompt:IsA("ClickDetector") and fireclickdetector then
				fireclickdetector(prompt)
				did = true
			end
		end)
	end
	if not did and remote and (path ~= "Prompt") then
		did = pcall(function()
			remote:FireServer()
		end)
	end
	if did then
		Tools.Fishing.Casts = Tools.Fishing.Casts + 1
		Tools.Fishing.SetPhase("waiting", "cast " .. tostring(Tools.Fishing.Casts))
	else
		Tools.Fishing.Last = "detector offline — retry (no cast path)"
	end
	return did
end

function Tools.Fishing.EquipRod()
	local name = Tools.Fishing.RodName()
	if not name then
		return false
	end
	local ok = pcall(function()
		local tool = GetEquippedTool()
		if tool and string.find(string.lower(tool.Name), "rod", 1, true) then
			return true
		end
		local target = nil
		pcall(function()
			target = GetToolAnywhere(name)
		end)
		if not target then
			local bag = Player:FindFirstChild("Backpack")
			for _, item in ipairs(bag and bag:GetChildren() or {}) do
				if string.find(string.lower(tostring(item.Name or "")), "rod", 1, true) then
					target = item
					break
				end
			end
		end
		local hum = GetHumanoid()
		if target and hum then
			hum:EquipTool(target)
		end
	end)
	return ok
end

-- The minigame input. Touch clients get a screen tap, keyboard clients a key, and either way the
-- reel remote goes out afterwards.
function Tools.Fishing.MinigameInput()
	local mode = tostring(Settings.FishingMinigame or "click")
	if mode == "key" then
		pcall(function()
			if VirtualInputManager then
				VirtualInputManager:SendKeyEvent(true, Enum.KeyCode.E, false, game)
				VirtualInputManager:SendKeyEvent(false, Enum.KeyCode.E, false, game)
			end
		end)
	elseif mode == "click" then
		if mouse1click then
			pcall(mouse1click)
		else
			pcall(function()
				if VirtualInputManager and workspace.CurrentCamera then
					local center = workspace.CurrentCamera.ViewportSize / 2
					VirtualInputManager:SendMouseButtonEvent(center.X, center.Y, 0, true, game, 0)
					VirtualInputManager:SendMouseButtonEvent(center.X, center.Y, 0, false, game, 0)
				end
			end)
		end
	end
end

function Tools.Fishing.Reel()
	local remote = Tools.Fishing.ReelRemote()
	local did = false
	if remote then
		did = pcall(function()
			remote:FireServer()
		end)
	end
	if not did then
		local prompt = Tools.Fishing.Prompt()
		if prompt then
			did = pcall(function()
				if prompt:IsA("ProximityPrompt") and fireproximityprompt then
					fireproximityprompt(prompt)
					return true
				elseif prompt:IsA("ClickDetector") and fireclickdetector then
					fireclickdetector(prompt)
					return true
				end
				return false
			end)
		end
	end
	if did then
		Tools.Fishing.Reels = Tools.Fishing.Reels + 1
		Tools.Fishing.SetPhase("collect", "reeled " .. tostring(Tools.Fishing.Reels))
	else
		Tools.Fishing.Last = "detector offline — retry (no reel path)"
	end
	return did
end

function Tools.Fishing.SetPhase(phase, why)
	Tools.Fishing.Phase = phase
	Tools.Fishing.PhaseAt = tick()
	if why then
		Tools.Fishing.Last = why
	end
end

function Tools.Fishing.StatusText()
	local state = Tools.Fishing.State()
	if state == nil then
		return "Fishing: detector offline — retry"
	end
	local prompt, dist = Tools.Fishing.Prompt()
	local lines = {
		string.format("Fishing: %s · rod %s · phase %s", state.hasRod and "ready" or "no rod",
			tostring(Tools.Fishing.RodName() or "none"), tostring(Tools.Fishing.Phase)),
		string.format("Cast path: %s · reel %s · prompt %s", tostring(Settings.FishingCastPath or "Auto"),
			Tools.Fishing.ReelRemote() and tostring(Tools.Fishing.ReelRemote().Name) or "not discovered",
			prompt and string.format("%s (%dm)", tostring(prompt.Name), math.floor(dist or 0)) or "none"),
		string.format("Casts %d · bites %d · reels %d · timeouts %d", Tools.Fishing.Casts,
			Tools.Fishing.Bites, Tools.Fishing.Reels, Tools.Fishing.Timeouts),
		"Last: " .. tostring(Tools.Fishing.Last),
	}
	return table.concat(lines, "\n")
end

function Tools.Fishing.Step()
	if Settings.Paused or not Settings.FishingAuto then
		if Tools.Fishing.Phase ~= "idle" then
			Tools.Fishing.SetPhase("idle", "off")
		end
		return
	end
	local now = tick()
	if now - (Tools.Fishing.LastAt or -999) < 0.1 then
		return
	end
	Tools.Fishing.LastAt = now
	local state = Tools.Fishing.State()
	if state == nil then
		Tools.Fishing.Last = "detector offline — retry"
		Tools.Fishing.SetPhase("offline", "detector offline — retry")
		return
	end
	if not state.hasRod then
		Tools.Fishing.Last = "detector offline — retry (no rod in the bag)"
		Tools.Fishing.SetPhase("offline")
		return
	end
	local waited = now - (Tools.Fishing.PhaseAt or 0)

	if Tools.Fishing.Phase == "idle" or Tools.Fishing.Phase == "offline" then
		pcall(Tools.Fishing.EquipRod)
		pcall(Tools.Fishing.FireCast)
		return
	end

	if Tools.Fishing.Phase == "waiting" then
		if state.biteActive then
			Tools.Fishing.Bites = Tools.Fishing.Bites + 1
			pcall(Tools.Fishing.MinigameInput)
			pcall(Tools.Fishing.Reel)
			return
		end
		if waited > Tools.Num(Settings.FishingCastTimeout, 8) then
			Tools.Fishing.Timeouts = Tools.Fishing.Timeouts + 1
			Tools.Fishing.SetPhase("idle", "no bite in " .. tostring(math.floor(waited)) .. "s — recasting")
		end
		return
	end

	if Tools.Fishing.Phase == "collect" then
		if state.minigameActive and waited < 0.4 then
			pcall(Tools.Fishing.MinigameInput)
			return
		end
		if waited > Tools.Num(Settings.FishingRepeatDelay, 1.5) then
			Tools.Fishing.SetPhase("idle", "collected — casting again")
		end
	end
end

function Tools.Fishing.Loop()
	while Alive() do
		local ok, err = pcall(Tools.Fishing.Step)
		if not ok then
			Tools.Fishing.Last = "error: " .. tostring(err)
		end
		task.wait(0.1)
	end
end

--// [20f] TRADING (v3.9.0)
-- Detect: the trade GUI (sender + both offer panels) through Tools.Scan.GetTradeState. Attempt: accept or
-- decline through a discovered trade remote. Verify: a decision is only recorded after the fire went
-- through, and the same sender is not acted on twice inside 10 s. Defaults are OFF — a trade moves real
-- items, so nothing happens until the player asks for it.
Tools.Trading = Tools.Trading or {}
Tools.Trading.Last = "idle"
Tools.Trading.LastAt = -999
Tools.Trading.Handled = {}
Tools.Trading.History = {}
Tools.Trading.Accepts = 0
Tools.Trading.Declines = 0
Tools.Trading.Ignored = 0

function Tools.Trading.State()
	local ok, state = pcall(function()
		return Tools.Scan.GetTradeState()
	end)
	return ok and state or nil
end

function Tools.Trading.Names()
	local set = Tools.White.Split(Settings.WhiteNames)
	for name in pairs(Tools.White.Split(Settings.TradingExtraWhitelist)) do
		set[name] = true
	end
	return set
end

function Tools.Trading.Whitelisted(sender)
	if not sender then
		return false
	end
	return Tools.Trading.Names()[string.lower(tostring(sender))] == true
end

-- Deal weight: rarity rank + 1 per item, so two rares can outweigh a legendary; unknown names count 1.
function Tools.Trading.Value(items)
	local total = 0
	for _, name in ipairs(items or {}) do
		local _, rank = Tools.Scan.RarityOf(name)
		total = total + (tonumber(rank) or 0) + 1
	end
	return total
end

-- A generic "trade" remote must never be used for accept/decline when its name says it SENDS a request:
-- firing SendTrade in place of AcceptTrade would spam invites instead of accepting a deal.
-- Words that make a remote the WRONG tool for a decision. Accepting through DeclineTrade (or vice
-- versa) is worse than doing nothing, so a name that carries any of them is rejected outright.
Tools.Trading.Blocked = {
	accept = { "send", "offer", "request", "invite", "decline", "cancel", "reject", "deny" },
	decline = { "send", "offer", "request", "invite", "accept" },
}

function Tools.Trading.IsSender(remote)
	return Tools.Trading.IsBlocked(remote, "accept")
end

function Tools.Trading.IsBlocked(remote, kind)
	if not remote then
		return true
	end
	local name = string.lower(tostring(remote.Name or ""))
	for _, word in ipairs(Tools.Trading.Blocked[kind] or Tools.Trading.Blocked.accept) do
		if string.find(name, word, 1, true) then
			return true
		end
	end
	return false
end

function Tools.Trading.Remote(kind)
	local remote = nil
	pcall(function()
		if kind == "accept" or kind == "decline" then
			local pattern = (kind == "accept") and "accept" or "decline"
			local candidate = Tools.Scan.GetRemote(pattern .. "trade") or Tools.Scan.GetRemote(pattern)
			if not Tools.Trading.IsBlocked(candidate, kind) then
				remote = candidate
			else
				local generic = Tools.Scan.GetRemote("trade")
				remote = (not Tools.Trading.IsBlocked(generic, kind)) and generic or nil
			end
		else
			remote = Tools.Scan.GetRemote("sendtrade") or Tools.Scan.GetRemote("trade") or Tools.Scan.GetRemote("offer")
		end
	end)
	return remote
end

function Tools.Trading.Fire(kind, target)
	local remote = Tools.Trading.Remote(kind)
	if not remote then
		Tools.Trading.Last = "detector offline — retry (no " .. tostring(kind) .. " remote)"
		return false
	end
	local payload = tostring(Settings.TradingPayload or "None")
	local ok = pcall(function()
		local args = {}
		if payload == "Name" and target then
			args = { tostring(target) }
		end
		if string.find(string.lower(payload), "invoke", 1, true) then
			remote:InvokeServer(table.unpack(args))
		else
			remote:FireServer(table.unpack(args))
		end
	end)
	if not ok then
		Tools.Trading.Last = tostring(kind) .. " error (payload shape?)"
		return false
	end
	return true
end

function Tools.Trading.Record(entry)
	table.insert(Tools.Trading.History, 1, entry)
	while #Tools.Trading.History > 6 do
		table.remove(Tools.Trading.History)
	end
end

function Tools.Trading.Accept(sender)
	if Tools.Trading.Fire("accept", sender) then
		Tools.Trading.Accepts = Tools.Trading.Accepts + 1
		Tools.Trading.Last = "accepted " .. tostring(sender or "?")
		Tools.Trading.Record(string.format("%s — accepted", tostring(sender or "?")))
		return true
	end
	return false
end

function Tools.Trading.Decline(sender, why)
	if Tools.Trading.Fire("decline", sender) then
		Tools.Trading.Declines = Tools.Trading.Declines + 1
		Tools.Trading.Last = "declined " .. tostring(sender or "?") .. (why and (" (" .. tostring(why) .. ")") or "")
		Tools.Trading.Record(string.format("%s — declined%s", tostring(sender or "?"), why and (" (" .. tostring(why) .. ")") or ""))
		return true
	end
	return false
end

-- Decide without firing: "accept" | "decline" | "wait", plus a human reason.
function Tools.Trading.Decide(state)
	if state == nil then
		return "wait", "detector offline — retry"
	end
	if not state.incomingRequest then
		return "wait", "no request"
	end
	if not Settings.TradingAuto then
		return "wait", "auto is off — request left for you"
	end
	local sender = state.sender
	if not Tools.Trading.Whitelisted(sender) then
		if Settings.TradingDecline then
			return "decline", "not whitelisted: " .. tostring(sender or "unknown")
		end
		return "wait", "not whitelisted: " .. tostring(sender or "unknown") .. " (decline is off)"
	end
	local mine = Tools.Trading.Value(state.offered)
	local theirs = Tools.Trading.Value(state.requested)
	local mode = tostring(Settings.TradingValueMode or "off")
	if mode ~= "off" and #state.requested > 0 then
		if mode == "equal" and theirs > mine then
			return "decline", string.format("value %d < %d", mine, theirs)
		end
		if mode == "profit" and mine > 0 and theirs >= mine then
			return "decline", string.format("no profit (%d vs %d)", mine, theirs)
		end
	end
	return "accept", string.format("whitelisted%s", (#state.requested > 0 and string.format(" · value %d vs %d", mine, theirs) or ""))
end

function Tools.Trading.Step()
	if Settings.Paused then
		return
	end
	local now = tick()
	if now - (Tools.Trading.LastAt or -999) < 0.5 then
		return
	end
	Tools.Trading.LastAt = now
	local state = Tools.Trading.State()
	local decision, reason = Tools.Trading.Decide(state)
	if decision == "wait" then
		if state and state.incomingRequest and reason ~= "no request" then
			Tools.Trading.Last = reason
		end
		return
	end
	local key = string.lower(tostring(state.sender or "?"))
	local lastAt = Tools.Trading.Handled[key]
	if lastAt and now - lastAt < 10 then
		return
	end
	local fired = false
	if decision == "accept" then
		fired = Tools.Trading.Accept(state.sender)
	elseif decision == "decline" then
		fired = Tools.Trading.Decline(state.sender, reason)
	end
	if fired then
		Tools.Trading.Handled[key] = now
	end
end

-- Outgoing request: unverifiable client-side (the server decides whether the other player receives it).
function Tools.Trading.Request(target)
	local who = tostring(target or Settings.TradingTarget or "")
	if who == "" then
		Tools.Trading.Last = "no target player set"
		return false
	end
	if Tools.Trading.Fire("send", who) then
		Tools.Trading.Last = "request sent to " .. who .. " (unverifiable client-side)"
		Tools.Trading.Record(who .. " — request sent")
		return true
	end
	return false
end

function Tools.Trading.StatusText()
	local state = Tools.Trading.State()
	if state == nil then
		return "Trading: detector offline — retry"
	end
	local count = 0
	for _ in pairs(Tools.Trading.Names()) do
		count = count + 1
	end
	local accept = Tools.Trading.Remote("accept")
	local decline = Tools.Trading.Remote("decline")
	local lines = {
		string.format("Trading: %s · sender %s · auto %s · decline %s", state.incomingRequest and "request open" or "no request",
			tostring(state.sender or "-"), Settings.TradingAuto and "ON" or "off", Settings.TradingDecline and "ON" or "off"),
		string.format("Whitelisted: %d · value %s · accept %s · decline %s", count, tostring(Settings.TradingValueMode or "off"),
			accept and tostring(accept.Name) or "not discovered", decline and tostring(decline.Name) or "not discovered"),
		string.format("Offered: %d · requested: %d · accept %d · decline %d", #state.offered, #state.requested,
			Tools.Trading.Accepts, Tools.Trading.Declines),
		"Last: " .. tostring(Tools.Trading.Last),
	}
	for index, entry in ipairs(Tools.Trading.History) do
		if index > 3 then
			break
		end
		lines[#lines + 1] = "  · " .. tostring(entry)
	end
	return table.concat(lines, "\n")
end

function Tools.Trading.Loop()
	while Alive() do
		local ok, err = pcall(Tools.Trading.Step)
		if not ok then
			Tools.Trading.Last = "error: " .. tostring(err)
		end
		task.wait(0.25)
	end
end

--// [20g] QUESTS (v3.10.0) — eight chains, one state machine
-- The chains are GOAL descriptors (the weapon/style/fruit that ends the chain) plus the NPC words that
-- belong to it. The steps are NOT hardcoded: they come from the live quest tracker via
-- Tools.Scan.GetQuestState (mob, current/required, giver) and from the inventory via GetInventory.
-- Order per chain: done? -> turn in? -> farm? -> need a tracked quest (never guess an NPC).
Tools.Quests = Tools.Quests or {}
Tools.Quests.Order = { "yama", "tushita", "cdk", "godhuman", "superhuman", "styles", "racev4", "awaken" }
Tools.Quests.Chains = {
	yama = { label = "Yama", goals = { "yama" }, npcs = { "yama" } },
	tushita = { label = "Tushita", goals = { "tushita" }, npcs = { "tushita" } },
	cdk = { label = "Cursed Dual Katana", goals = { "cursed dual", "cdk" }, npcs = { "cursed" } },
	godhuman = { label = "Godhuman", goals = { "godhuman" }, npcs = { "godhuman", "master" } },
	superhuman = { label = "Superhuman", goals = { "superhuman" }, npcs = { "superhuman", "master" } },
	styles = { label = "Special styles", goals = { "death step", "sharkman karate", "electric claw", "dragon talon", "dragon breath" }, npcs = { "master", "teacher" } },
	racev4 = { label = "Race V4", goals = { "race awakening", "race v4", "v4" }, npcs = { "race", "awakening", "mysterious" } },
	awaken = { label = "Awakened fruit", goals = { "awakened" }, npcs = { "awaken" } },
}
-- A mob whose name carries one of these is a boss step: the runner switches the boss farm on instead of
-- hovering with Kill Aura.
Tools.Quests.BossWords = { "captain", "king", "queen", "beast", "boss", "reaper", "skeleton", "indra", "darkbeard", "katakuri" }

Tools.Quests.Last = "idle"
Tools.Quests.LastAt = -999
Tools.Quests.LastFireAt = -999
Tools.Quests.Retries = 0
Tools.Quests.TurnIns = 0
Tools.Quests.Farms = 0
Tools.Quests.Board = {}

function Tools.Quests.Def()
	local key = tostring(Settings.QuestsChain or "None")
	return Tools.Quests.Chains[key], key
end

function Tools.Quests.GoalPatterns(def)
	local out = {}
	for _, pattern in ipairs(def.goals or {}) do
		out[#out + 1] = string.lower(pattern)
	end
	for extra in pairs(Tools.White.Split(Settings.QuestsExtraGoals)) do
		out[#out + 1] = extra
	end
	return out
end

-- Done when any goal pattern shows up in the bag (tool or fruit) — the detector's inventory list.
function Tools.Quests.GoalInBag(def)
	local patterns = Tools.Quests.GoalPatterns(def)
	for _, item in ipairs(Tools.Scan.GetInventory() or {}) do
		for _, pattern in ipairs(patterns) do
			if string.find(item.lower, pattern, 1, true) then
				return item.name, pattern
			end
		end
	end
	return nil
end

function Tools.Quests.IsBossMob(mob)
	local lower = string.lower(tostring(mob or ""))
	for _, word in ipairs(Tools.Quests.BossWords) do
		if string.find(lower, word, 1, true) then
			return true
		end
	end
	return false
end

function Tools.Quests.State()
	local ok, state = pcall(function()
		return Tools.Scan.GetQuestState()
	end)
	return ok and state or nil
end

function Tools.Quests.Remote(kind)
	local remote = nil
	pcall(function()
		if kind == "turnin" then
			remote = Tools.Scan.GetRemote("completequest") or Tools.Scan.GetRemote("questcomplete")
				or Tools.Scan.GetRemote("turnin") or Tools.Scan.GetRemote("finishquest")
		else
			remote = Tools.Scan.GetRemote("startquest") or Tools.Scan.GetRemote("acceptquest")
				or Tools.Scan.GetRemote("quest")
		end
	end)
	return remote
end

function Tools.Quests.Fire(kind, questName)
	local remote = Tools.Quests.Remote(kind)
	if not remote then
		return false, "detector offline — retry (no " .. tostring(kind) .. " remote)"
	end
	local payload = tostring(Settings.QuestsPayload or "None")
	local ok, err = pcall(function()
		if payload == "Name" then
			remote:FireServer(tostring(questName or ""))
		elseif string.find(string.lower(payload), "invoke", 1, true) then
			remote:InvokeServer(tostring(questName or ""))
		else
			remote:FireServer()
		end
	end)
	if not ok then
		return false, tostring(kind) .. " error (payload shape?)"
	end
	return true, remote
end

-- Never guess: an untracked quest means the player has to start it at its NPC first.
function Tools.Quests.Accept(def)
	local npcs = Tools.Scan.Get("npcs") or {}
	for _, entry in ipairs(npcs) do
		local name = string.lower(tostring(entry.name or ""))
		for _, pattern in ipairs(def.npcs or {}) do
			if string.find(name, string.lower(pattern), 1, true) then
				local fired = false
				pcall(function()
					local model = entry.instance
					for _, child in ipairs(model:GetDescendants()) do
						if child:IsA("ProximityPrompt") and fireproximityprompt then
							fireproximityprompt(child)
							fired = true
						end
					end
				end)
				if fired then
					return true, "talked to " .. tostring(entry.name)
				end
			end
		end
	end
	return false, "no quest tracked — start the chain at its NPC, then this runner takes over"
end

function Tools.Quests.Stage(key)
	local def = Tools.Quests.Chains[key]
	if not def then
		return "—", "not a chain"
	end
	local done, pattern = Tools.Quests.GoalInBag(def)
	if done then
		return "done", "in bag: " .. tostring(done)
	end
	local state = Tools.Quests.State()
	if state and state.hasQuest then
		if state.current >= state.required and state.required > 0 then
			return "turn-in", string.format("%s %d/%d", tostring(state.mobName or "?"), state.current, state.required)
		end
		return "farming", string.format("%s %d/%d", tostring(state.mobName or "?"), state.current, state.required)
	end
	return "waiting", "no quest tracked"
end

function Tools.Quests.RefreshBoard()
	local board = {}
	for _, key in ipairs(Tools.Quests.Order) do
		local def = Tools.Quests.Chains[key]
		local stage, detail = Tools.Quests.Stage(key)
		board[#board + 1] = string.format("%s %s — %s (%s)", stage == "done" and "✅" or (stage == "farming" and "⚔️" or (stage == "turn-in" and "📤" or "⏳")),
			def.label, stage, detail)
	end
	Tools.Quests.Board = board
	return board
end

function Tools.Quests.StatusText()
	local def, key = Tools.Quests.Def()
	if not def then
		return "Quests: no chain selected\n" .. table.concat(Tools.Quests.RefreshBoard(), "\n")
	end
	local stage, detail = Tools.Quests.Stage(key)
	local turnIn = Tools.Quests.Remote("turnin")
	local lines = {
		string.format("Quests: %s · %s (%s) · auto %s", def.label, stage, detail, Settings.QuestsAuto and "ON" or "off"),
		string.format("Turn-in remote: %s · retries %d · turn-ins %d · farms %d", turnIn and tostring(turnIn.Name) or "not discovered",
			Tools.Quests.Retries, Tools.Quests.TurnIns, Tools.Quests.Farms),
		"Last: " .. tostring(Tools.Quests.Last),
	}
	for index, line in ipairs(Tools.Quests.RefreshBoard()) do
		if index > 8 then
			break
		end
		lines[#lines + 1] = "  · " .. line
	end
	return table.concat(lines, "\n")
end

function Tools.Quests.StopFarming(reason)
	if Settings.QuestsFarmStarted then
		Settings.QuestsFarmStarted = false
		pcall(function()
			Settings.KillAura = false
			Settings.AutoBoss = false
		end)
	end
	Tools.Quests.Last = tostring(reason or "stopped")
end

function Tools.Quests.Step()
	if Settings.Paused then
		return
	end
	local now = tick()
	if now - (Tools.Quests.LastAt or -999) < 0.5 then
		return
	end
	Tools.Quests.LastAt = now
	local def, key = Tools.Quests.Def()
	if not def then
		return
	end
	if not Settings.QuestsAuto then
		if Tools.Quests.Last ~= "auto is off" then
			Tools.Quests.Last = "auto is off"
		end
		return
	end
	local stage, detail = Tools.Quests.Stage(key)
	if stage == "done" then
		if Settings.QuestsFarmStarted then
			Tools.Quests.StopFarming("chain complete — " .. tostring(detail))
			pcall(function()
				Notify("Walver Quests", def.label .. ": " .. tostring(detail), 6)
			end)
		end
		return
	end
	if stage == "waiting" then
		if now - (Tools.Quests.LastFireAt or -999) < Tools.Num(Settings.QuestsRetryDelay, 3) then
			return
		end
		Tools.Quests.LastFireAt = now
		Tools.Quests.Retries = Tools.Quests.Retries + 1
		local ok, why = Tools.Quests.Accept(def)
		Tools.Quests.Last = why
		return
	end
	if stage == "turn-in" then
		if now - (Tools.Quests.LastFireAt or -999) < Tools.Num(Settings.QuestsRetryDelay, 3) then
			return
		end
		Tools.Quests.LastFireAt = now
		local state = Tools.Quests.State()
		local ok, why = Tools.Quests.Fire("turnin", state and state.questName or nil)
		if ok then
			Tools.Quests.TurnIns = Tools.Quests.TurnIns + 1
			Tools.Quests.Last = "turned in " .. tostring(state and state.questName or "")
		else
			Tools.Quests.Retries = Tools.Quests.Retries + 1
			Tools.Quests.Last = tostring(why)
		end
		return
	end
	-- farming: hover + Kill Aura, or the boss farm when the tracked mob is a boss.
	local state = Tools.Quests.State()
	local boss = state and Tools.Quests.IsBossMob(state.mobName)
	if boss then
		if not Settings.AutoBoss then
			Settings.AutoBoss = true
			Settings.QuestsFarmStarted = true
		end
		Tools.Quests.Last = "boss step: " .. tostring(state.mobName) .. " via 💀 Boss farm"
	else
		pcall(function()
			if not Tools.Hover.On then
				Tools.Hover.Enable(Tools.Num(Settings.QuestsFarmHeight, 25))
			end
		end)
		if not Settings.KillAura then
			Settings.KillAura = true
			Settings.QuestsFarmStarted = true
		end
		Tools.Quests.Last = string.format("farming %s · %d/%d", tostring(state.mobName or "?"), state.current, state.required)
	end
	Tools.Quests.Farms = Tools.Quests.Farms + 1
end

function Tools.Quests.Loop()
	while Alive() do
		local ok, err = pcall(Tools.Quests.Step)
		if not ok then
			Tools.Quests.Last = "error: " .. tostring(err)
		end
		task.wait(0.25)
	end
end

--// [20h] RAIDS (v3.11.0)
-- Detect: Tools.Scan.GetRaidState (raid model, boss-name enemy, chips in the bag) + the discovered
-- raidRemotes. Attempt: buy a chip if allowed, enter, clear waves with Kill Aura + skills, fight the boss,
-- then wait for the reward and (optionally) go again. Verify: a phase only advances on an observed state
-- change; a timeout retries with a delay and is counted — never a fake "cleared".
-- Wave counting and the reward pickup are NOT readable client-side, and the tab says so instead of faking
-- them: it reports "waves not readable" and a completion when the raid model disappears.
Tools.Raids = Tools.Raids or {}
Tools.Raids.Phase = "idle"
Tools.Raids.Last = "idle"
Tools.Raids.LastAt = -999
Tools.Raids.LastFireAt = -999
Tools.Raids.PhaseAt = 0
Tools.Raids.Enters = 0
Tools.Raids.Chips = 0
Tools.Raids.Completions = 0
Tools.Raids.Timeouts = 0
Tools.Raids.SeenRaid = false

function Tools.Raids.State()
	local ok, state = pcall(function()
		return Tools.Scan.GetRaidState()
	end)
	return ok and state or nil
end

function Tools.Raids.Remote(kind)
	local remote = nil
	pcall(function()
		if kind == "enter" then
			remote = Tools.Scan.GetRemote("enterraid") or Tools.Scan.GetRemote("raidenter")
				or Tools.Scan.GetRemote("raid") or Tools.Scan.GetRemote("dungeon")
		elseif kind == "chip" then
			remote = Tools.Scan.GetRemote("buychip") or Tools.Scan.GetRemote("chip")
				or Tools.Scan.GetRemote("buyraid")
		else
			remote = Tools.Scan.GetRemote("raidexit") or Tools.Scan.GetRemote("leaveraid")
		end
	end)
	return remote
end

function Tools.Raids.Fire(kind, payloadSetting)
	local remote = Tools.Raids.Remote(kind)
	if not remote then
		Tools.Raids.Last = "detector offline — retry (no " .. tostring(kind) .. " remote)"
		return false
	end
	local payload = tostring(payloadSetting or "None")
	local ok = pcall(function()
		if string.find(string.lower(payload), "invoke", 1, true) then
			remote:InvokeServer()
		elseif payload == "Type" then
			remote:FireServer(tostring(Settings.RaidsType or "Law"))
		else
			remote:FireServer()
		end
	end)
	if not ok then
		Tools.Raids.Last = tostring(kind) .. " error (payload shape?)"
		return false
	end
	return true
end

function Tools.Raids.SetPhase(phase, why)
	Tools.Raids.Phase = phase
	Tools.Raids.PhaseAt = tick()
	if why then
		Tools.Raids.Last = why
	end
end

function Tools.Raids.EnableFight()
	pcall(function()
		if not Tools.Hover.On then
			Tools.Hover.Enable(Tools.Num(Settings.FarmHeight, 15))
		end
	end)
	if not Settings.KillAura then
		Settings.KillAura = true
		Settings.RaidsFarmStarted = true
	end
	if not Settings.UseSkills then
		Settings.UseSkills = true
		Settings.RaidsSkillsStarted = true
	end
end

function Tools.Raids.Stop(reason)
	if Settings.RaidsFarmStarted then
		Settings.RaidsFarmStarted = false
		pcall(function()
			Settings.KillAura = false
		end)
	end
	if Settings.RaidsSkillsStarted then
		Settings.RaidsSkillsStarted = false
		pcall(function()
			Settings.UseSkills = false
		end)
	end
	Tools.Raids.SetPhase("idle", reason or "stopped")
end

function Tools.Raids.StatusText()
	local state = Tools.Raids.State()
	if state == nil then
		return "Raids: detector offline — retry"
	end
	local enter = Tools.Raids.Remote("enter")
	local chip = Tools.Raids.Remote("chip")
	local raidWord = "not in a raid"
	if state.inRaid then
		raidWord = "in raid (" .. tostring(state.raidType or "?") .. ")"
	end
	local lines = {
		string.format("Raids: %s · phase %s · type %s", raidWord,
			tostring(Tools.Raids.Phase), tostring(Settings.RaidsType or "Law")),
		string.format("Chips %d · boss %s · enter %s · chip %s", state.chipCount,
			state.bossSpawned and "spawned" or "not yet",
			enter and tostring(enter.Name) or "not discovered",
			chip and tostring(chip.Name) or "not discovered"),
		string.format("Enters %d · chips bought %d · completions %d · timeouts %d", Tools.Raids.Enters,
			Tools.Raids.Chips, Tools.Raids.Completions, Tools.Raids.Timeouts),
		"Waves: not readable client-side — the phase advances on the boss/enemy state, not on a guess",
		"Last: " .. tostring(Tools.Raids.Last),
	}
	return table.concat(lines, "\n")
end

function Tools.Raids.Step()
	if Settings.Paused then
		return
	end
	local now = tick()
	if now - (Tools.Raids.LastAt or -999) < 0.5 then
		return
	end
	Tools.Raids.LastAt = now
	if not Settings.RaidsAuto then
		if Tools.Raids.Phase ~= "idle" then
			Tools.Raids.SetPhase("idle", "auto is off")
		end
		return
	end
	local state = Tools.Raids.State()
	if state == nil then
		Tools.Raids.SetPhase("offline", "detector offline — retry")
		return
	end
	local waited = now - (Tools.Raids.PhaseAt or 0)
	local retry = Tools.Num(Settings.RaidsRetryDelay, 4)

	-- In a raid: fight. The boss phase is just the fight with the boss flag on.
	if state.inRaid then
		Tools.Raids.SeenRaid = true
		Tools.Raids.EnableFight()
		if state.bossSpawned then
			if Tools.Raids.Phase ~= "boss" then
				Tools.Raids.SetPhase("boss", "boss spawned — fighting")
			end
		elseif Tools.Raids.Phase ~= "waves" then
			Tools.Raids.SetPhase("waves", "clearing waves (boss not up yet)")
		end
		return
	end

	-- Raid model gone: this is the only honest completion signal a client gets.
	if Tools.Raids.SeenRaid then
		Tools.Raids.SeenRaid = false
		Tools.Raids.Completions = Tools.Raids.Completions + 1
		Tools.Raids.Stop("raid finished — collect the reward chest")
		pcall(function()
			Notify("Walver Raids", "Raid finished. Reward chest is yours — collect it, then the runner can go again.", 7)
		end)
		if not Settings.RaidsRepeat then
			Settings.RaidsAuto = false
			pcall(function()
				Library.Flags["Walver_RaidsAuto"] = false
			end)
		end
		return
	end

	if state.chipCount <= 0 and Settings.RaidsBuyChips then
		if now - (Tools.Raids.LastFireAt or -999) < retry then
			return
		end
		Tools.Raids.LastFireAt = now
		if Tools.Raids.Fire("chip", Settings.RaidsChipPayload) then
			Tools.Raids.Chips = Tools.Raids.Chips + 1
			Tools.Raids.SetPhase("buy", "chip bought (" .. tostring(Tools.Raids.Chips) .. ")")
		else
			Tools.Raids.Timeouts = Tools.Raids.Timeouts + 1
		end
		return
	end

	if state.chipCount > 0 or not Settings.RaidsBuyChips then
		if now - (Tools.Raids.LastFireAt or -999) < retry then
			return
		end
		Tools.Raids.LastFireAt = now
		if Tools.Raids.Fire("enter", Settings.RaidsEnterPayload) then
			Tools.Raids.Enters = Tools.Raids.Enters + 1
			Tools.Raids.SetPhase("entering", "enter fired (" .. tostring(Tools.Raids.Enters) .. ")")
		else
			Tools.Raids.Timeouts = Tools.Raids.Timeouts + 1
			Tools.Raids.SetPhase("idle", tostring(Tools.Raids.Last))
		end
	end
	if waited > retry * 6 and Tools.Raids.Phase == "entering" then
		Tools.Raids.Timeouts = Tools.Raids.Timeouts + 1
		Tools.Raids.SetPhase("idle", "enter did not start a raid — retrying")
	end
end

function Tools.Raids.Loop()
	while Alive() do
		local ok, err = pcall(Tools.Raids.Step)
		if not ok then
			Tools.Raids.Last = "error: " .. tostring(err)
		end
		task.wait(0.25)
	end
end

--// [21] Fullbright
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

--// [22] FPS Boost / Low Graphics (no-lag performance)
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

--// [23] Auto Buso Haki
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

--// [24] Character respawn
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

--// [25] Auto stats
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

--// [26] Server / team / shop / codes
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

--// [26b] FARM KIT (v3.13) — farm modes, fast level, endless, gacha, hop presets, graphics
-- Every block is a small, self-contained loop or one-shot action. Nothing here hooks the client, and
-- every remote call is pcall'd and rate-limited the same way the rest of the hub does it.
Tools.FarmKit = Tools.FarmKit or { Rolls = 0, Last = {}, GodMode = false }

-- Notify lives in the UI bootstrap *after* this block, so talk through the toast library (or the
-- status strip) and never through an undefined local.
function Tools.FarmKit.Say(title, text, seconds)
	local ok = pcall(function()
		Tools.Toast.Show(tostring(title), tostring(text), tonumber(seconds) or 5)
	end)
	if not ok then
		pcall(SetStatus, tostring(title) .. ": " .. tostring(text))
	end
end

Tools.FarmKit.Modes = { "Off", "Level", "Chest", "Fruit", "Boss", "Nearest", "Chest + Fruit" }
Tools.FarmKit.HopPresets = { "Lowest players", "Highest players", "Newest", "Random" }

-- setting name -> the UI flag that has to move with it
Tools.FarmKit.Flags = {
	AutoFarmLevel = "Walver_AutoFarmLevel",
	AutoCollectChest = "Walver_AutoCollectChest",
	AutoCollectFruit = "Walver_AutoCollectFruit",
	AutoBoss = "Walver_AutoBoss",
	AutoFarmNearest = "Walver_AutoFarmNearest",
	PureEffects = "Walver_PurgeEffects",
	BlackScreen = "Walver_BlackScreen",
	Endless = "Walver_Endless",
	FastLevel = "Walver_FastLevel",
	GachaAuto = "Walver_GachaAuto",
}

function Tools.FarmKit.SyncFlags(map)
	pcall(function()
		local flags = Window and Window.Flags
		if not flags then
			return
		end
		for name, value in pairs(map) do
			local element = flags[name]
			if element and element.SetValue then
				element:SetValue(value)
			end
		end
	end)
end

function Tools.FarmKit.Plan(mode)
	local plans = {
		["Level"] = { AutoFarmLevel = true },
		["Chest"] = { AutoCollectChest = true },
		["Fruit"] = { AutoCollectFruit = true },
		["Boss"] = { AutoBoss = true },
		["Nearest"] = { AutoFarmNearest = true },
		["Chest + Fruit"] = { AutoCollectChest = true, AutoCollectFruit = true },
	}
	return plans[tostring(mode)] or {}
end

-- One farm mode at a time: exactly the modules the mode needs stay on, everything else stops.
function Tools.FarmKit.ApplyMode(mode)
	mode = tostring(mode or "Off")
	local plan = Tools.FarmKit.Plan(mode)
	if mode ~= "Off" and next(plan) == nil then
		return false, "unknown mode"
	end
	Settings.FarmMode = mode
	local changed = {}
	for setting, flag in pairs(Tools.FarmKit.Flags) do
		if setting == "AutoFarmLevel" or setting == "AutoCollectChest" or setting == "AutoCollectFruit"
			or setting == "AutoBoss" or setting == "AutoFarmNearest" then
			local want = plan[setting] == true
			Settings[setting] = want
			changed[flag] = want
		end
	end
	Tools.FarmKit.SyncFlags(changed)
	if mode == "Off" then
		SetStatus("🌾 Farm mode off")
	else
		SetStatus("🌾 Farm mode: " .. mode)
	end
	Tools.Log.Add("INFO", "Farm mode -> " .. mode)
	return true
end

--// ---- 📈 Fast Level -----------------------------------------------------------
function Tools.FarmKit.Level()
	local ok, level = pcall(GetLevel)
	if ok and tonumber(level) then
		return tonumber(level)
	end
	return nil
end

function Tools.FarmKit.SpendPoints()
	-- Blox Fruits only exposes "spend one point of a stat"; add them slowly so the
	-- request order looks like a player clicking, not a burst.
	pcall(function()
		InvokeCommF("AddPoint", Settings.StatType or "Melee", 1)
	end)
end

function Tools.FarmKit.FastLevelLoop()
	while Alive() do
		if Settings.FastLevel and not Settings.Paused and not OnBreak and not Escaping then
			pcall(function()
				local cap = Tools.Num(Settings.FastLevelStop, 2600)
				local level = Tools.FarmKit.Level()
				if level and cap > 0 and level >= cap then
					Settings.FastLevel = false
					Tools.FarmKit.SyncFlags({ Walver_FastLevel = false })
					Tools.FarmKit.Say("📈 Fast Level", "Reached the level cap you set (" .. tostring(cap) .. "). Switched off.", 8)
					return
				end
				-- Fast level IS quest farming: make sure the quest farm is the active mode.
				if not Settings.AutoFarmLevel and Settings.FarmMode ~= "Level" then
					Tools.FarmKit.ApplyMode("Level")
				end
				Tools.FarmKit.SpendPoints()
				SetStatus("📈 Fast Level: quest farming" .. (level and (" · level " .. tostring(level)) or ""))
			end)
			task.wait(3)
		else
			task.wait(1.5)
		end
	end
end

--// ---- 🔁 Endless --------------------------------------------------------------
function Tools.FarmKit.EndlessLoop()
	while Alive() do
		if Settings.Endless and not Settings.Paused then
			pcall(function()
				-- raids and quests stop after one run unless told to repeat
				if Settings.RaidsRepeat == false then
					Settings.RaidsRepeat = true
					Tools.FarmKit.SyncFlags({ Walver_RaidsRepeat = true })
				end
				-- re-arm the farm mode if a respawn / sea change turned a module off
				local mode = tostring(Settings.FarmMode or "Off")
				if mode ~= "Off" then
					local plan = Tools.FarmKit.Plan(mode)
					for setting in pairs(plan) do
						if not Settings[setting] then
							Tools.FarmKit.ApplyMode(mode)
							break
						end
					end
				end
				SetStatus("🔁 Endless: raids + quests + farm stay armed")
			end)
			task.wait(4)
		else
			task.wait(2)
		end
	end
end

--// ---- 🎲 Auto Gacha -----------------------------------------------------------
function Tools.FarmKit.Money()
	-- Blox Fruits keeps money in different places depending on the version; try the ones that
	-- exist and return nil when none can be read (the gate then simply does not block).
	local value = nil
	pcall(function()
		value = value or Player:GetAttribute("Money") or Player:GetAttribute("Cash") or Player:GetAttribute("Beli")
	end)
	pcall(function()
		local stats = Player:FindFirstChild("leaderstats")
		for _, name in ipairs({ "Money", "Cash", "Beli", "Coins" }) do
			local entry = stats and stats:FindFirstChild(name)
			if entry and entry.Value then
				value = value or entry.Value
			end
		end
	end)
	return tonumber(value)
end

function Tools.FarmKit.GachaOnce()
	if not Tools.Ready("gacha_roll", Tools.Num(Settings.GachaCooldown, 8)) then
		return false, "cooldown"
	end
	local floor = Tools.Num(Settings.GachaMinMoney, 100000)
	if floor > 0 then
		local money = Tools.FarmKit.Money()
		if money and money < floor then
			return false, "money"
		end
	end
	local mode = tostring(Settings.GachaMode or "Auto")
	-- 1) the cousin remote (community-known: CommF_ "Cousin" "Buy")
	if mode ~= "NPC only" then
		local ok, sent = pcall(function()
			local remotes = ReplicatedStorage:FindFirstChild("Remotes")
			local commF = (remotes and remotes:FindFirstChild("CommF_"))
				or ReplicatedStorage:FindFirstChild("CommF_")
			if not commF then
				return false
			end
			commF:InvokeServer("Cousin", "Buy")
			return true
		end)
		if ok and sent then
			Tools.FarmKit.Rolls = Tools.FarmKit.Rolls + 1
			Tools.Notice("gacha_roll", "🎲 Gacha roll " .. tostring(Tools.FarmKit.Rolls) .. " sent (Cousin remote)", 30, 4)
			return true, "remote"
		end
	end
	-- 2) the NPC itself: walk up, use its prompt / its buy button
	if mode ~= "Remote only" then
		local npc, part = Tools.FindNearest({ "gacha", "zioles", "cousin", "fruit dealer", "blox fruit dealer" },
			{ maxDepth = 4, maxDist = 600, maxNodes = 4000 })
		if npc then
			if part then
				pcall(function()
					Tools.Safe.Go(part.Position + Vector3.new(0, 3, 0), { noSkyHop = true, timeout = 8 })
				end)
			end
			FirePrompts(npc)
			if Tools.GuiClick({ "roll", "buy", "gacha", "cousin" }) then
				Tools.FarmKit.Rolls = Tools.FarmKit.Rolls + 1
				Tools.Notice("gacha_roll", "🎲 Gacha roll " .. tostring(Tools.FarmKit.Rolls) .. " via the NPC menu", 30, 4)
				return true, "npc"
			end
			return false, "no button"
		end
	end
	return false, "no gacha found"
end

function Tools.FarmKit.GachaLoop()
	while Alive() do
		if Settings.GachaAuto and not Settings.Paused and not OnBreak then
			local stopAfter = Tools.Num(Settings.GachaStopRolls, 10)
			if stopAfter > 0 and Tools.FarmKit.Rolls >= stopAfter then
				Settings.GachaAuto = false
				Tools.FarmKit.SyncFlags({ Walver_GachaAuto = false })
				Tools.FarmKit.Say("🎲 Auto Gacha", "Rolled " .. tostring(Tools.FarmKit.Rolls) .. " times — switched off.", 8)
			else
				local ok, reason = Tools.FarmKit.GachaOnce()
				if not ok and reason == "money" then
					SetStatus("🎲 Auto Gacha: waiting for money")
				elseif not ok and reason == "no gacha found" then
					SetStatus("🎲 Auto Gacha: gacha machine not in range")
				end
			end
			task.wait(1)
		else
			task.wait(1.5)
		end
	end
end

--// ---- 🌐 Server hop presets -----------------------------------------------------
function Tools.FarmKit.Servers()
	local list = {}
	pcall(function()
		local url = "https://games.roblox.com/v1/games/" .. tostring(game.PlaceId)
			.. "/servers/Public?sortOrder=Asc&limit=100"
		local data = HttpService:JSONDecode(game:HttpGet(url))
		for _, server in ipairs((type(data) == "table" and type(data.data) == "table") and data.data or {}) do
			if server.id and server.id ~= game.JobId then
				table.insert(list, {
					id = tostring(server.id),
					playing = tonumber(server.playing) or 0,
					max = tonumber(server.maxPlayers) or 12,
					ping = tonumber(server.ping),
				})
			end
		end
	end)
	return list
end

function Tools.FarmKit.PickServer(preset, list)
	preset = tostring(preset or "Lowest players")
	list = list or {}
	local pick = nil
	if preset == "Lowest players" then
		for _, server in ipairs(list) do
			if not pick or server.playing < pick.playing then
				pick = server
			end
		end
	elseif preset == "Highest players" then
		for _, server in ipairs(list) do
			if not pick or server.playing > pick.playing then
				pick = server
			end
		end
	elseif preset == "Newest" then
		-- the list has no creation time; the highest instance id is the closest honest proxy
		local function rank(id)
			return tonumber(id) or 0
		end
		for _, server in ipairs(list) do
			if not pick or rank(server.id) > rank(pick.id) then
				pick = server
			end
		end
	elseif preset == "Random" then
		if #list > 0 then
			pick = list[math.random(1, #list)]
		end
	end
	if not pick and #list > 0 then
		pick = list[1]
	end
	return pick
end

function Tools.FarmKit.Hop(preset)
	preset = tostring(preset or Settings.HopPreset or "Lowest players")
	local list = Tools.FarmKit.Servers()
	local server = Tools.FarmKit.PickServer(preset, list)
	Tools.FarmKit.Last.Hop = { preset = preset, candidates = #list, pick = server and server.id or nil }
	if not server then
		Tools.FarmKit.Say("🌐 Server hop", "No public server listed — using a fresh one.", 6)
		pcall(function()
			TeleportService:Teleport(game.PlaceId, Player)
		end)
		return false, "no servers"
	end
	Tools.FarmKit.Say("🌐 Server hop", preset .. ": " .. tostring(server.playing) .. "/" .. tostring(server.max) .. " players", 5)
	pcall(function()
		TeleportService:TeleportToPlaceInstance(game.PlaceId, server.id, Player)
	end)
	return true, server.id
end

--// ---- 🖥️ Black screen + effect purge -------------------------------------------
-- Effect purge without GetDescendants(): that call builds a 50k-entry array on a full Blox Fruits
-- workspace, which is a freeze by itself. This walks a bounded queue and remembers where it stopped,
-- so each pass is cheap and the whole tree is still covered over a handful of passes.
Tools.FarmKit.Purge = { Queue = {}, Seen = 0, Disabled = 0 }

Tools.FarmKit.PurgeClasses = {
	ParticleEmitter = true, Beam = true, Trail = true, Smoke = true, Fire = true, Sparkles = true,
}

function Tools.FarmKit.PurgeEffects(budget)
	if not Settings.PurgeEffects then
		return false
	end
	local pass = Tools.FarmKit.Purge
	budget = budget or (Tools.Perf and Tools.Perf.Low and 400 or 1200)
	if #pass.Queue == 0 then
		pass.Queue = { workspace }
	end
	local visited = 0
	local disabled = 0
	while #pass.Queue > 0 and visited < budget do
		local item = table.remove(pass.Queue)
		visited = visited + 1
		if item and item.Parent ~= nil then
			local class = nil
			pcall(function()
				class = item.ClassName
			end)
			if Tools.FarmKit.PurgeClasses[class] and item.Enabled ~= false then
				pcall(function()
					item.Enabled = false
				end)
				disabled = disabled + 1
			end
			pcall(function()
				for _, child in ipairs(item:GetChildren()) do
					table.insert(pass.Queue, child)
				end
			end)
		end
	end
	pass.Seen = (pass.Seen or 0) + visited
	pass.Disabled = (pass.Disabled or 0) + disabled
	return disabled > 0
end

function Tools.FarmKit.BlackScreen(on)
	pcall(function()
		local existing = Tools.FarmKit.BlackGui
		if existing then
			existing:Destroy()
			Tools.FarmKit.BlackGui = nil
		end
		if not on then
			return
		end
		-- same ladder the rest of the hub uses: gethui > CoreGui > PlayerGui
		local container = nil
		pcall(function()
			container = gethui and gethui() or nil
		end)
		if not container then
			pcall(function()
				container = game:GetService("CoreGui")
			end)
		end
		if not container then
			pcall(function()
				container = Player:FindFirstChild("PlayerGui")
			end)
		end
		if not container then
			return
		end
		local gui = Instance.new("ScreenGui")
		gui.Name = "WalverBlackScreen"
		gui.IgnoreGuiInset = true
		gui.ResetOnSpawn = false
		gui.DisplayOrder = 1
		local frame = Instance.new("Frame")
		frame.Name = "Mask"
		frame.Size = UDim2.new(1, 0, 1, 0)
		frame.BackgroundColor3 = Color3.fromRGB(0, 0, 0)
		frame.BorderSizePixel = 0
		frame.Parent = gui
		gui.Parent = container
		Tools.FarmKit.BlackGui = gui
	end)
end

function Tools.FarmKit.GraphicsLoop()
	local lowered = false
	while Alive() do
		if Settings.BlackScreen then
			if not Tools.FarmKit.BlackGui then
				Tools.FarmKit.BlackScreen(true)
			end
		elseif Tools.FarmKit.BlackGui then
			Tools.FarmKit.BlackScreen(false)
		end
		if Settings.PurgeEffects and Tools.Ready("purge_effects", 20) then
			Tools.FarmKit.PurgeEffects()
		end
		if Settings.BlackScreen and not lowered then
			lowered = true
			pcall(function()
				for _, effect in ipairs(Lighting:GetChildren()) do
					pcall(function()
						effect.Enabled = false
					end)
				end
			end)
		end
		task.wait(1)
	end
end

--// [26c] UTILITY KIT (v3.14) — store fruit, haki/style buying, saber + race machines
Tools.Utility = Tools.Utility or { Buys = 0, SaberTries = 0, RaceStep = 1, Last = "", State = "idle" }

function Tools.Utility.Say(title, text, seconds)
	local ok = pcall(function()
		Tools.Toast.Show(tostring(title), tostring(text), tonumber(seconds) or 5)
	end)
	if not ok then
		pcall(SetStatus, tostring(title) .. ": " .. tostring(text))
	end
end

--// ---- 📦 Auto Store Fruit ------------------------------------------------------
-- The storage loop already existed; what was missing is *what* counts as excess. Redz-style modes:
-- keep N, store everything, or keep only the fruits you list as favourites.
function Tools.Utility.Favourites()
	local out = {}
	for item in string.gmatch(tostring(Settings.StoreFavourites or ""), "[^,]+") do
		local name = string.lower((string.gsub(item, "^%s*(.-)%s*$", "%1")))
		if name ~= "" then
			out[name] = true
		end
	end
	return out
end

function Tools.Utility.IsFavourite(name)
	local lower = string.lower(tostring(name or ""))
	if lower == "" then
		return false
	end
	for favourite in pairs(Tools.Utility.Favourites()) do
		if string.find(lower, favourite, 1, true) then
			return true
		end
	end
	return false
end

-- Which fruits the store loop should keep, as a set of item names.
function Tools.Utility.KeepSet(fruits)
	local mode = tostring(Settings.StoreFruitMode or "Keep N")
	local keep = {}
	if mode == "Store all" then
		return keep
	end
	if mode == "Keep favourites" then
		for _, item in ipairs(fruits or {}) do
			if Tools.Utility.IsFavourite(item.name) then
				keep[item.name] = true
			end
		end
		return keep
	end
	-- Keep N: keep the N most valuable fruits (the storage step already sorts by rarity)
	local sorted = {}
	for index, item in ipairs(fruits or {}) do
		sorted[index] = item
	end
	table.sort(sorted, function(a, b)
		local _, ra = Tools.Scan.RarityOf(a.name)
		local _, rb = Tools.Scan.RarityOf(b.name)
		return (ra or 0) > (rb or 0)
	end)
	for index = 1, math.min(Tools.Storage.Keep(), #sorted) do
		keep[sorted[index].name] = true
	end
	return keep
end

--// ---- 🥋 Auto buy Haki / fighting styles ----------------------------------------
-- Command names are the community-known CommF_ calls; every one is pcall'd and only fired when the
-- money floor is met. "Custom" lets you correct one without waiting for a release.
Tools.Utility.Buys = {
	Haki = {
		["Buso"] = { "BuyHaki", "Buso" },
		["Ken"] = { "BuyHaki", "Ken" },
		["Geppo"] = { "BuyHaki", "Geppo" },
		["Soru"] = { "BuyHaki", "Soru" },
	},
	Style = {
		["Black Leg"] = { "BuyBlackLeg" },
		["Fishman Karate"] = { "BuyFishmanKarate" },
		["Superhuman"] = { "BuySuperhuman" },
		["Death Step"] = { "BuyDeathStep" },
		["Sharkman Karate"] = { "BuySharkmanKarate" },
		["Dragon Talon"] = { "BuyDragonTalon" },
		["Electric Claw"] = { "BuyElectricClaw" },
		["Godhuman"] = { "BuyGodhuman" },
	},
}

function Tools.Utility.BuyCommand(kind, name)
	local table_ = Tools.Utility.Buys[kind]
	return table_ and table_[tostring(name)] or nil
end

function Tools.Utility.Fire(command)
	if type(command) ~= "table" or #command == 0 then
		return false, "no command"
	end
	local function send()
		local ok, err = pcall(function()
			InvokeCommF(unpack(command))
		end)
		if not ok then
			Tools.Utility.Last = "buy error: " .. tostring(err)
			return false
		end
		Tools.Utility.Sent = (Tools.Utility.Sent or 0) + 1
		return true
	end
	-- InvokeCommF waits between calls, and a UI callback is not a coroutine: spawning is the only
	-- way a button press can buy without throwing "attempt to yield across metamethod".
	if coroutine.isyieldable and not coroutine.isyieldable() then
		task.spawn(send)
		return true, "queued"
	end
	local ok, sent = pcall(send)
	if ok and sent then
		return true, "sent"
	end
	return false, tostring(sent)
end

function Tools.Utility.BuyLoop()
	local lastTry = 0
	while Alive() do
		local wanted = {}
		local haki = tostring(Settings.BuyHaki or "Off")
		local style = tostring(Settings.BuyStyle or "Off")
		if haki ~= "Off" then
			if haki == "All" then
				for name in pairs(Tools.Utility.Buys.Haki) do
					table.insert(wanted, { "Haki", name })
				end
			else
				table.insert(wanted, { "Haki", haki })
			end
		end
		if style ~= "Off" then
			table.insert(wanted, { "Style", style })
		end
		if #wanted == 0 or Settings.Paused or OnBreak then
			task.wait(2)
		elseif tick() - lastTry < 10 then
			task.wait(1)
		else
			lastTry = tick()
			pcall(function()
				local money = Tools.FarmKit.Money()
				local floor = Tools.Num(Settings.BuyMoneyFloor, 500000)
				if money and money < floor then
					SetStatus("🥋 Buy: waiting for money (" .. tostring(math.floor(money)) .. "/" .. tostring(floor) .. ")")
					return
				end
				for _, entry in ipairs(wanted) do
					local command = Tools.Utility.BuyCommand(entry[1], entry[2])
					local ok, reason = Tools.Utility.Fire(command)
					Tools.Utility.Last = tostring(entry[2]) .. " → " .. (ok and "sent" or tostring(reason))
					SetStatus("🥋 Buy " .. entry[1] .. ": " .. Tools.Utility.Last)
				end
			end)
			task.wait(2)
		end
	end
end

--// ---- 🗡️ / 🏃 guided machines (Saber, Race) -------------------------------------
Tools.Utility.IslandCache = Tools.Utility.IslandCache or { At = 0, List = {} }

-- Island scans walk the workspace, so they are cached: the lair / saber / race machines would
-- otherwise rescan the whole map every few seconds.
function Tools.Utility.Islands()
	local now = tick()
	if now - (Tools.Utility.IslandCache.At or 0) < 20 and #(Tools.Utility.IslandCache.List or {}) > 0 then
		return Tools.Utility.IslandCache.List
	end
	local list = {}
	pcall(function()
		list = Tools.ESP.ScanIslands()
	end)
	if #list > 0 then
		Tools.Utility.IslandCache.List = list
		Tools.Utility.IslandCache.At = now
	end
	return list
end

function Tools.Utility.FindIsland(name)
	name = string.lower(tostring(name or ""))
	if name == "" then
		return nil
	end
	for _, island in ipairs(Tools.Utility.Islands()) do
		if string.find(string.lower(tostring(island.Name or "")), name, 1, true) then
			return island
		end
	end
	return nil
end

function Tools.Utility.TravelTo(name)
	local island = Tools.Utility.FindIsland(name)
	if not island then
		return false, "island not found"
	end
	local part = ModelPart(island)
	if not part then
		return false, "island has no part"
	end
	local hrp = GetRoot()
	if hrp and (hrp.Position - part.Position).Magnitude < 120 then
		return true, "already there"
	end
	pcall(function()
		Tools.Safe.Go(part.Position + Vector3.new(0, 5, 0), { noSkyHop = true, timeout = 30 })
	end)
	return true, "travelling"
end

function Tools.Utility.TalkTo(keyword)
	local npc, part = Tools.FindNearest({ string.lower(tostring(keyword or "")) },
		{ maxDepth = 4, maxDist = 500, maxNodes = 4000 })
	if not npc then
		return false, "npc not found"
	end
	if part then
		pcall(function()
			Tools.Safe.Go(part.Position + Vector3.new(0, 3, 0), { noSkyHop = true, timeout = 12 })
		end)
	end
	FirePrompts(npc)
	local clicked = false
	pcall(function()
		clicked = Tools.GuiClick({ "next", "accept", "quest", "yes", "talk" }) == true
	end)
	return true, clicked and "dialog clicked" or "prompt fired"
end

function Tools.Utility.HasTool(keyword)
	local lower = string.lower(tostring(keyword or ""))
	if lower == "" then
		return false
	end
	local backpack = Player:FindFirstChild("Backpack")
	for _, container in ipairs({ backpack, Player.Character }) do
		if container then
			for _, item in ipairs(container:GetChildren()) do
				if item:IsA("Tool") and string.find(string.lower(item.Name), lower, 1, true) then
					return true
				end
			end
		end
	end
	return false
end

-- Saber: the well-known loop — go to the jungle island, talk to the Saber Expert, fight what he
-- spawns, and stop the moment a Saber tool is in the bag. Every step is reported, so if a game
-- version changed the order you can see exactly where it stopped instead of watching nothing happen.
function Tools.Utility.SaberLoop()
	while Alive() do
		if not (Settings.AutoSaber and not Settings.Paused and not OnBreak and not Escaping) then
			task.wait(2)
		else
			pcall(function()
				if Tools.Utility.HasTool("saber") then
					Settings.AutoSaber = false
					Tools.FarmKit.SyncFlags({ Walver_AutoSaber = false })
					Tools.Utility.Say("🗡️ Auto Saber", "Saber is in your inventory — switched off.", 10)
					return
				end
				local step, index, total = Tools.Utility.Current("Saber")
				local island = tostring(Settings.SaberIsland or "Jungle")
				local npc = tostring(Settings.SaberNpc or "Saber Expert")
				local action = step and step.auto or "manual"
				if action == "island" then
					local ok, reason = Tools.Utility.TravelTo(island)
					Tools.Utility.Last = ok and ("travelling to " .. island) or (tostring(reason) .. " (" .. island .. ")")
					if ok then
						Tools.Utility.Advance("Saber")
					end
				elseif action == "npc" then
					local ok, reason = Tools.Utility.TalkTo(npc)
					Tools.Utility.Last = tostring(reason)
					Tools.Utility.SaberTries = Tools.Utility.SaberTries + 1
					if ok then
						Tools.Utility.Advance("Saber")
					end
				elseif action == "fight" then
					-- he spawns the fight: keep the aura on and let it do the work
					if not Settings.KillAura then
						Settings.KillAura = true
						Tools.FarmKit.SyncFlags({ Walver_KillAura = true })
					end
					local mob = Tools.FindNearest({ "saber" }, { maxDepth = 4, maxDist = 200, maxNodes = 3000 })
					Tools.Utility.Last = mob and "fighting the Saber spawn" or "nothing to fight yet"
					if not mob then
						Tools.Utility.Advance("Saber")
					end
				elseif action == "reward" then
					-- no Saber in the bag after the fight: back to looking for him
					Tools.Utility.Progress.Saber = math.max(1, index - 1)
					Tools.Utility.Last = "no Saber yet — going back to the NPC"
				else
					Tools.Utility.Last = "waiting for you to confirm this step"
				end
				local nowStep = Tools.Utility.Current("Saber")
				SetStatus(string.format("🗡️ Auto Saber %d/%d: %s — %s", index, total,
					tostring(nowStep and nowStep.label or step and step.label), tostring(Tools.Utility.Last)))
			end)
			task.wait(6)
		end
	end
end

-- Step lists for the guided machines. Each entry is a label plus the automation that step can do on
-- its own; anything the game does not expose (a ritual, a dialogue choice) stays a manual "Next Step".
Tools.Utility.Lists = {
	Saber = {
		{ label = "Travel to the Saber island", auto = "island" },
		{ label = "Talk to the Saber NPC (prompt + dialogue)", auto = "npc" },
		{ label = "Fight what spawns until the Saber drops", auto = "fight" },
		{ label = "Confirm the Saber is in your bag", auto = "reward" },
	},
	V2 = {
		{ label = "Travel to the Race V2 trial island", auto = "island" },
		{ label = "Talk to the trial NPC", auto = "npc" },
		{ label = "Survive / finish the trial", auto = "fight" },
		{ label = "Confirm Race V2", auto = "race" },
	},
	V3 = {
		{ label = "Travel to the Race V3 island", auto = "island" },
		{ label = "Talk to the trial NPC", auto = "npc" },
		{ label = "Pay the fragment cost", auto = "manual" },
		{ label = "Finish the trial", auto = "fight" },
		{ label = "Confirm Race V3", auto = "race" },
	},
	V4 = {
		{ label = "Travel to the Trial of God", auto = "island" },
		{ label = "Talk to the trial NPC", auto = "npc" },
		{ label = "Finish the trial with your team", auto = "fight" },
		{ label = "Confirm Race V4", auto = "race" },
	},
}

-- Back-compat: the old plain-string tables the v3.14 UI/tests used.
Tools.Utility.RaceSteps = Tools.Utility.RaceSteps or {}
for _, race in ipairs({ "V2", "V3", "V4" }) do
	local labels = {}
	for _, step in ipairs(Tools.Utility.Lists[race]) do
		table.insert(labels, step.label)
	end
	Tools.Utility.RaceSteps[race] = labels
end

Tools.Utility.Progress = Tools.Utility.Progress or { Saber = 1, V2 = 1, V3 = 1, V4 = 1 }

function Tools.Utility.Current(key)
	key = tostring(key or "")
	if key == "Race" then
		key = tostring(Settings.RaceTarget or "Off")
	end
	local steps = Tools.Utility.Lists[key]
	if not steps then
		return nil, 0, 0
	end
	local index = math.clamp(tonumber(Tools.Utility.Progress[key]) or 1, 1, #steps)
	return steps[index], index, #steps
end

function Tools.Utility.Advance(key)
	key = tostring(key or "")
	if key == "Race" then
		key = tostring(Settings.RaceTarget or "Off")
	end
	local steps = Tools.Utility.Lists[key]
	if not steps then
		return false, "no such checklist"
	end
	local index = math.clamp(tonumber(Tools.Utility.Progress[key]) or 1, 1, #steps)
	local label = steps[index].label
	Tools.Utility.Progress[key] = (index >= #steps) and 1 or (index + 1)
	return true, label
end

function Tools.Utility.Reset(key)
	key = tostring(key or "")
	if key == "Race" then
		key = tostring(Settings.RaceTarget or "Off")
	end
	if Tools.Utility.Lists[key] then
		Tools.Utility.Progress[key] = 1
		return true
	end
	return false
end

-- Does the game already show the race you are going for? Tried on every attribute the client can
-- expose; when nothing is readable we return false and the checklist stays manual.
function Tools.Utility.RaceDetected(target)
	target = tostring(target or "")
	if target == "" then
		return false
	end
	local found = false
	pcall(function()
		for _, name in ipairs({ "Race", "RaceV2", "RaceV3", "RaceV4", "RaceName" }) do
			local value = Player:GetAttribute(name)
			if value ~= nil and string.find(string.upper(tostring(value)), target, 1, true) then
				found = true
			end
		end
	end)
	pcall(function()
		local stats = Player:FindFirstChild("leaderstats")
		local race = stats and stats:FindFirstChild("Race")
		if race and race.Value and string.find(string.upper(tostring(race.Value)), target, 1, true) then
			found = true
		end
	end)
	return found
end

--// ---- 🩺 Performance guard ---------------------------------------------------------
-- One place that knows whether this client is coping. Loops ask `Tools.Perf.Low` and slow themselves
-- down instead of queueing more work on a phone that is already behind.
Tools.Perf = Tools.Perf or { Low = false, Frame = 0, Slow = 0, Checks = 0, Downgrades = 0 }

function Tools.Perf.Loop()
	local interval = 0.5
	local last = tick()
	while Alive() do
		task.wait(interval)
		if Settings.PerfGuard == false then
			Tools.Perf.Low = false
			Tools.Perf.Slow = 0
			last = tick()
		else
			local now = tick()
			local delta = now - last
			last = now
			Tools.Perf.Frame = delta
			Tools.Perf.Checks = (Tools.Perf.Checks or 0) + 1
			-- 3× the interval we asked for means the scheduler is starved
			if delta > interval * 3 then
				Tools.Perf.Slow = (Tools.Perf.Slow or 0) + 1
			else
				Tools.Perf.Slow = 0
			end
			-- A stall (one iteration taking >3x the interval after the client was fine) is the
			-- signature of a real freeze. Recording it with the status text is what turns "it got
			-- stuck" into something you can paste back to me.
			if delta > interval * 6 then
				Tools.Perf.Stalls = (Tools.Perf.Stalls or 0) + 1
				Tools.Perf.LastStall = { frame = delta, at = os.date("%H:%M:%S"), status = tostring(HubStatus or "") }
				Tools.Log.Add("WARN", string.format("Stall of %.2fs while: %s", delta, tostring(HubStatus or "?")))
			end
			local wasLow = Tools.Perf.Low
			Tools.Perf.Low = (Tools.Perf.Slow or 0) >= 4
			if Tools.Perf.Low then
				Tools.Perf.LowSince = Tools.Perf.LowSince or tick()
				local lowFor = tick() - Tools.Perf.LowSince
				local shedCooldown = 60
				if lowFor > 20 and tick() - (Tools.Perf.ShedAt or -999) > shedCooldown then
					pcall(Tools.Perf.Shed)
					Tools.Perf.LowSince = tick()
				end
			else
				Tools.Perf.LowSince = nil
			end
			if Tools.Perf.Low and not wasLow then
				Tools.Perf.Downgrades = (Tools.Perf.Downgrades or 0) + 1
				Tools.FarmKit.Say("🩺 Performance",
					"Frame time is high — combat scans, effect purge and the lair loop are slowing down.", 8)
				Tools.Log.Add("WARN", string.format("Perf guard: frame %.2fs, downgrading", delta))
			end
		end
	end
end

function Tools.Perf.Text()
	return string.format("frame %.2fs · scans %d · purged %d · stalls %d · %s",
		tonumber(Tools.Perf.Frame) or 0,
		tonumber(Tools.Combat and Tools.Combat.Scan and Tools.Combat.Scan.Scans) or 0,
		tonumber(Tools.FarmKit and Tools.FarmKit.Purge and Tools.FarmKit.Purge.Seen) or 0,
		tonumber(Tools.Perf.Stalls) or 0,
		Tools.Perf.Low and "THROTTLED" or "ok")
end

-- Which optional features the guard is allowed to switch off, cheapest-to-lose first.
Tools.Perf.Sheddable = { "PurgeEffects", "Aimbot", "FastAttack", "LairAuto", "AutoSaber", "RaceRunning" }

function Tools.Perf.Shed()
	local off = {}
	for _, key in ipairs(Tools.Perf.Sheddable) do
		if Settings[key] == true then
			Settings[key] = false
			off[#off + 1] = key
			local flag = Tools.FarmKit.Flags and Tools.FarmKit.Flags[key]
			if flag then
				Tools.FarmKit.SyncFlags({ [flag] = false })
			end
		end
	end
	Tools.Perf.ShedAt = tick()
	if #off > 0 then
		Tools.FarmKit.Say("🩺 Performance",
			"Client was falling behind — switched off: " .. table.concat(off, ", ") .. ". Turn them back on when it recovers.", 10)
		Tools.Log.Add("WARN", "Perf shed: " .. table.concat(off, ", "))
	end
	return off
end

--// ---- 🌊 Sea Lairs ---------------------------------------------------------------
Tools.Lair = Tools.Lair or { State = "idle", ClearedAt = 0, Target = nil }

-- Each lair: the island to travel to and the mob keyword to look for. Names are the ones the client
-- exposes; every one can be re-pointed from the UI without a release.
Tools.Lair.Targets = {
	["Hydra Island"] = { island = "Hydra", mob = "hydra", note = "Hydra (Third Sea) — island boss/event mobs" },
	["Kitsune Island"] = { island = "Kitsune", mob = "kitsune", note = "Kitsune shrine mobs" },
	["Frozen Dimension"] = { island = "Frozen", mob = "frozen", note = "Frozen Dimension — ice mobs" },
	["Prehistoric Island"] = { island = "Prehistoric", mob = "dino", note = "Prehistoric — dino mobs" },
	["Haunted Ship"] = { island = "Haunted", mob = "ghost", note = "Haunted Ship — ghost crew" },
	["Cursed Ship"] = { island = "Cursed", mob = "cursed", note = "Cursed Ship — cursed crew" },
	["Castle on the Sea"] = { island = "Castle", mob = "stone", note = "Castle on the Sea — stone guards" },
}

function Tools.Lair.Get(name)
	return Tools.Lair.Targets[tostring(name or "")]
end

function Tools.Lair.FindMob(lair)
	if not lair then
		return nil, nil
	end
	local range = Tools.Num(Settings.LairRadius, 300)
	local npc, part = Tools.FindNearest({ string.lower(tostring(lair.mob or "")) },
		{ maxDepth = 5, maxDist = range, maxNodes = 6000 })
	return npc, part
end

function Tools.Lair.Step()
	if not (Settings.LairAuto and not Settings.Paused and not OnBreak and not Escaping) then
		Tools.Lair.State = "off"
		return
	end
	local lair = Tools.Lair.Get(Settings.LairTarget)
	if not lair then
		Tools.Lair.State = "unknown lair"
		return
	end
	Tools.Lair.Target = Settings.LairTarget
	-- Only scan for mobs when we are plausibly at the lair: a full-tree search every tick is what
	-- turns "auto lair" into a stutter on a phone.
	local island = Tools.Utility.FindIsland(lair.island)
	local hrp = GetRoot()
	local nearLair = true
	if island and hrp then
		local islandPart = ModelPart(island)
		if islandPart and (islandPart.Position - hrp.Position).Magnitude > 400 then
			nearLair = false
			Tools.Lair.State = "travelling to " .. tostring(lair.island)
			pcall(function()
				Tools.Safe.Go(islandPart.Position + Vector3.new(0, 20, 0), { noSkyHop = true, timeout = 20 })
			end)
		end
	end
	if not nearLair then
		return
	end
	local mob, part = Tools.Lair.FindMob(lair)
	if mob then
		Tools.Lair.ClearedAt = 0
		Tools.Lair.State = "fighting " .. tostring(lair.mob)
		if not Settings.KillAura then
			Settings.KillAura = true
			Tools.FarmKit.SyncFlags({ Walver_KillAura = true })
		end
		if part then
			pcall(function()
				Tools.Safe.Go(part.Position + Vector3.new(0, Tools.Num(Settings.LairHeight, 25), 0),
					{ noSkyHop = true, timeout = 10 })
			end)
		end
		return
	end
	-- no mob: either the lair is cleared (wait for respawn) or we are not there yet
	if Tools.Lair.ClearedAt == 0 then
		Tools.Lair.ClearedAt = tick()
	end
	local cooled = tick() - Tools.Lair.ClearedAt > Tools.Num(Settings.LairCooldown, 20)
	if cooled then
		Tools.Lair.State = "waiting for " .. tostring(lair.mob) .. " to respawn"
		local okTravel, reason = Tools.Utility.TravelTo(lair.island)
		if not okTravel then
			Tools.Lair.State = "waiting for " .. tostring(lair.mob) .. " (" .. tostring(reason) .. ")"
		end
	else
		Tools.Lair.State = "cleared — collecting"
	end
end

function Tools.Lair.Loop()
	while Alive() do
		local ok, err = pcall(Tools.Lair.Step)
		if not ok then
			Tools.Lair.State = "error: " .. tostring(err)
		end
		if Settings.LairAuto and not Settings.Paused then
			SetStatus("🌊 Sea Lair: " .. tostring(Tools.Lair.State) .. " · " .. tostring(Settings.LairTarget))
		end
		task.wait(Tools.Perf and Tools.Perf.Low and 3 or 2)
	end
end

function Tools.Lair.GoNow()
	local lair = Tools.Lair.Get(Settings.LairTarget)
	if not lair then
		return false, "pick a lair first"
	end
	local mob, part = Tools.Lair.FindMob(lair)
	if part then
		Tools.Safe.Go(part.Position + Vector3.new(0, Tools.Num(Settings.LairHeight, 25), 0),
			{ noSkyHop = true, timeout = 10 })
		return true, "moved to " .. tostring(lair.mob)
	end
	local ok, reason = Tools.Utility.TravelTo(lair.island)
	return ok, reason
end

function Tools.Utility.RaceStep()
	local target = tostring(Settings.RaceTarget or "Off")
	if not Tools.Utility.Lists[target] then
		return nil
	end
	-- Settings.RaceStep is the saved mirror so an old config keeps its place
	Tools.Utility.Progress[target] = tonumber(Settings.RaceStep) or Tools.Utility.Progress[target] or 1
	local step, index, total = Tools.Utility.Current(target)
	return step and step.label or nil, index, total
end

function Tools.Utility.RaceNext()
	local step, index, total = Tools.Utility.RaceStep()
	if not step then
		return false, "no race target"
	end
	local ok, label = Tools.Utility.Advance(tostring(Settings.RaceTarget))
	Settings.RaceStep = Tools.Utility.Progress[tostring(Settings.RaceTarget)]
	local nextStep = Tools.Utility.RaceStep()
	Tools.Utility.Say("🏃 Race machine", "Step " .. tostring(Settings.RaceStep) .. "/" .. tostring(total), 4)
	return ok, nextStep or label
end

function Tools.Utility.RaceLoop()
	local lastReport = 0
	while Alive() do
		if not (Settings.RaceRunning and not Settings.Paused and not OnBreak) then
			task.wait(2)
		else
			pcall(function()
				local step, index, total = Tools.Utility.RaceStep()
				if not step then
					Settings.RaceRunning = false
					Tools.FarmKit.SyncFlags({ Walver_RaceRunning = false })
					return
				end
				if Settings.RaceAutoAdvance ~= false and Tools.Utility.RaceDetected(Settings.RaceTarget) then
					Settings.RaceRunning = false
					Tools.FarmKit.SyncFlags({ Walver_RaceRunning = false })
					Tools.Utility.Progress[tostring(Settings.RaceTarget)] = 1
					Tools.Utility.Say("🏃 Race machine", tostring(Settings.RaceTarget) .. " detected — machine stopped.", 10)
					return
				end
				local island = tostring(Settings.RaceIsland or "")
				local npc = tostring(Settings.RaceNpc or "")
				if island == "" and npc == "" then
					Tools.Utility.Last = "set the race island / npc name first"
				else
					local travelText = "no island set"
					if island ~= "" then
						local okTravel, travelReason = Tools.Utility.TravelTo(island)
						travelText = okTravel and "travelled to " .. island or tostring(travelReason)
					end
					local talkText = "no npc set"
					if npc ~= "" then
						local okTalk, talkReason = Tools.Utility.TalkTo(npc)
						talkText = okTalk and tostring(talkReason) or "npc: " .. tostring(talkReason)
					end
					Tools.Utility.Last = string.format("%s (%d/%d) · %s · %s", step, index, total, travelText, talkText)
				end
				if tick() - lastReport > 6 then
					lastReport = tick()
					SetStatus("🏃 Race " .. tostring(Settings.RaceTarget) .. ": " .. tostring(Tools.Utility.Last))
				end
			end)
			task.wait(6)
		end
	end
end

--// [27] Banner / logo assets
-- Order matters: the website proxy first (same host as the loader, which is known to answer),
-- then the repo, then a file cached by an earlier execute. Nested helpers keep the main chunk
-- under Luau's 200-local ceiling.
--// [27a.1] Asset loader (v3.15.2) — the boot thread never waits on the network
-- The Info banner used to be DOWNLOADED synchronously while the tabs were still being built: one
-- slow `game:HttpGet` (serverless cold start, blocked host, dead CDN) parked the whole boot at
-- "1 tab · 0 controls" and the window looked frozen for good. Assets are now cache-first and every
-- download runs on its own worker thread, so a dead CDN costs a placeholder — never the UI.
Tools.Assets = Tools.Assets or { Cache = {}, Busy = {}, Downloads = 0, Failures = 0, LastError = nil }

function Tools.Assets.IsPng(data)
	-- a proxy error page is "long enough" but is not an image: check the signature first
	return type(data) == "string" and #data > 1000 and string.sub(data, 1, 4) == "\137PNG"
end

-- Disk cache only (readfile + getcustomasset). No network, so it is safe on the boot thread.
function Tools.Assets.FromDisk(cacheName)
	if not cacheName or not readfile or not getcustomasset then
		return nil
	end
	local ok, data = pcall(readfile, cacheName)
	if not ok or not Tools.Assets.IsPng(data) then
		return nil
	end
	local okAsset, asset = pcall(getcustomasset, cacheName)
	if okAsset and type(asset) == "string" and #asset > 0 then
		return asset
	end
	return nil
end

-- Cache hit or disk hit only — never touches the network.
function Tools.Assets.Get(name, cacheName)
	if not cacheName then
		return nil
	end
	local hit = Tools.Assets.Cache[cacheName]
	if hit ~= nil then
		return hit or nil
	end
	local asset = Tools.Assets.FromDisk(cacheName)
	Tools.Assets.Cache[cacheName] = asset or false
	return asset
end

function Tools.Assets.Sources(name)
	local list = {}
	if name == "Logo.png" then
		-- our own host proxies the repo PNG: raw.githubusercontent is blocked on some networks,
		-- while the loader's own domain is proven to work.
		table.insert(list, "https://walver-hub.vercel.app/api/logo")
	end
	table.insert(list, BASE_URL .. "Assets/" .. tostring(name))
	table.insert(list, BASE_URL .. "Assets/" .. tostring(name) .. "?t=" .. tostring(math.floor(tick())))
	return list
end

-- Worker-thread only: this is the only place that may block on the network.
function Tools.Assets.Download(name, cacheName)
	for _, url in ipairs(Tools.Assets.Sources(name)) do
		local ok, body = pcall(function()
			return game:HttpGet(url)
		end)
		if ok and Tools.Assets.IsPng(body) then
			if writefile and getcustomasset then
				if pcall(writefile, cacheName, body) then
					local okAsset, asset = pcall(getcustomasset, cacheName)
					if okAsset and type(asset) == "string" and #asset > 0 then
						return asset
					end
				end
			end
			return nil, "downloaded but could not be cached"
		end
	end
	return nil, "no source returned a PNG"
end

-- Background load: returns a cached asset immediately if there is one, otherwise starts a worker
-- and calls `apply(asset)` when (if) the download lands. Never yields, never throws.
function Tools.Assets.Load(name, cacheName, apply)
	local asset = Tools.Assets.Get(name, cacheName)
	if asset then
		if apply then
			pcall(apply, asset)
		end
		return asset
	end
	if not cacheName or Tools.Assets.Busy[cacheName] then
		return nil
	end
	Tools.Assets.Busy[cacheName] = true
	Tools.Assets.Downloads = Tools.Assets.Downloads + 1
	task.spawn(function()
		local ok, result, why = pcall(Tools.Assets.Download, name, cacheName)
		Tools.Assets.Busy[cacheName] = nil
		if ok and result then
			Tools.Assets.Cache[cacheName] = result
			if apply then
				pcall(apply, result)
			end
		else
			Tools.Assets.Failures = Tools.Assets.Failures + 1
			Tools.Assets.LastError = tostring(why or result)
		end
	end)
	return nil
	-- note: the worker may outlive this call; it never touches the boot thread's stack.
end

function Tools.Assets.Text()
	return string.format("%d image(s) · %d failed%s", Tools.Assets.Downloads, Tools.Assets.Failures,
		Tools.Assets.LastError and (" · " .. Tools.Assets.LastError) or "")
end

-- Compat alias: the old synchronous loader is now a pure cache read (no network, no yield).
local function LoadImageAsset(name, cacheName)
	return Tools.Assets.Get(name, cacheName)
end

--// [27b] UI effects (v2.2.4)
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
-- `Window` is a later local, so the window is reached through Tools.UI (set at boot). Reading the
-- local here would resolve to a global nil and make the logo look dead on every platform.
function UIFX.ToggleWindow()
	local now = tick()
	if now - (UIFX.LastToggle or 0) < 0.25 then
		return false
	end
	UIFX.LastToggle = now
	local win = Tools.UI and Tools.UI.Window
	if not win then
		return false
	end
	local ok = pcall(function()
		win:Minimize()
	end)
	pcall(function()
		-- The floating logo is the normal way back; the H7B minimizer chip is only used as a
		-- fallback when the logo GUI is missing entirely, so a dead logo can never lock the UI away.
		local logo = Gen.WalverToggleBtn
		local logoAlive = logo ~= nil and logo.Parent ~= nil
		if win.Minimizer and win.Minimizer.Button then
			win.Minimizer.Button.Visible = win.Minimized and not logoAlive
		end
	end)
	pcall(function()
		SetStatus(win.Minimized and "🌙 Hub hidden — tap the Walver logo to open"
			or "🌙 Hub open")
	end)
	return ok
end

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

--// [28] UI bootstrap (Walver H7B first, legacy library as the automatic fallback)
local Library = nil
do
	if tostring(Settings.UIEngine or "H7B") ~= "Legacy" then
		Library = LoadLua("Library/H7B.luau")
		if Library and Library.MakeWindow then
			Tools.UIEngine = "H7B"
		else
			Library = nil
		end
	end
	if not Library then
		Library = LoadLua("Library/main.luau")
		Tools.UIEngine = "Legacy"
	end
end
if not Library or not Library.MakeWindow then
	-- v3.15.6: never leave this silent. Raw instances only — the UI framework is exactly what is
	-- missing, so nothing here may depend on it.
	local reason = "The UI framework (Library/H7B.luau) did not load: its download failed or was blocked."
	pcall(function()
		local gui = Instance.new("ScreenGui")
		gui.Name = "WalverFrameworkError"
		gui.ResetOnSpawn = false
		gui.DisplayOrder = 2147483647
		local parents = {}
		pcall(function()
			if gethui then
				table.insert(parents, gethui())
			end
		end)
		pcall(function()
			table.insert(parents, game:GetService("CoreGui"))
		end)
		pcall(function()
			table.insert(parents, Player:FindFirstChildOfClass("PlayerGui"))
		end)
		for _, parent in ipairs(parents) do
			if parent then
				pcall(function()
					gui.Parent = parent
				end)
				if gui.Parent then
					break
				end
			end
		end
		if gui.Parent then
			local frame = Instance.new("Frame")
			frame.Size = UDim2.new(0, 360, 0, 104)
			frame.Position = UDim2.new(0, 16, 1, -136)
			frame.BackgroundColor3 = Color3.fromRGB(14, 12, 24)
			frame.BorderSizePixel = 0
			frame.Parent = gui
			local corner = Instance.new("UICorner")
			corner.CornerRadius = UDim.new(0, 12)
			corner.Parent = frame
			local label = Instance.new("TextLabel")
			label.BackgroundTransparency = 1
			label.Size = UDim2.new(1, -20, 1, -16)
			label.Position = UDim2.new(0, 10, 0, 8)
			label.Font = Enum.Font.Gotham
			label.TextSize = 12
			label.TextWrapped = true
			label.TextXAlignment = Enum.TextXAlignment.Left
			label.TextYAlignment = Enum.TextYAlignment.Top
			label.TextColor3 = Color3.fromRGB(255, 138, 138)
			label.Text = "⚠️ Walver Hub could not start.\n" .. reason
				.. "\nRe-execute in a few seconds. If it keeps happening, use the single-file build (WalverHub.bundle.luau)."
			label.Parent = frame
		end
	end)
	warn("[Walver Hub] UI framework failed to load (H7B and legacy). Check your internet / executor HttpGet.")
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
Tools.UI = Tools.UI or {}
Tools.UI.Window = Window

--// [28a] Boot trace + stall watchdog (v3.15.2)
-- The whole hub is ONE top-level chunk: every tab is built inline. If a single step yields forever
-- (a synchronous download) or throws, the window stays at "1 tab · 0 controls" with no clue at all.
-- Each build phase now stamps its name, the status strip shows that stamp, and a watchdog turns a
-- six-second silence into a visible warning naming the exact step.
Tools.Boot = Tools.Boot or { Stage = "boot", Marks = {}, Done = false, Started = tick(), Last = tick(), Stalled = nil }

function Tools.Boot.Mark(stage)
	Tools.Boot.Stage = tostring(stage)
	Tools.Boot.Last = tick()
	local marks = Tools.Boot.Marks
	table.insert(marks, { at = Tools.Boot.Last, stage = Tools.Boot.Stage, tabs = (Window and Window.Tabs and #Window.Tabs) or 0 })
	while #marks > 40 do
		table.remove(marks, 1)
	end
	pcall(function()
		if Library then
			Library.StatusNote = "⏳ " .. Tools.Boot.Stage
		end
	end)
	return Tools.Boot.Stage
end

function Tools.Boot.Finish()
	Tools.Boot.Done = true
	Tools.Boot.Last = tick()
	Tools.Boot.Took = tick() - (Tools.Boot.Started or tick())
	pcall(function()
		if Library then
			Library.StatusNote = nil
		end
	end)
end

function Tools.Boot.Text()
	local tabs = (Window and Window.Tabs and #Window.Tabs) or 0
	return string.format("%s · %d tabs · %.1fs%s", tostring(Tools.Boot.Stage), tabs,
		Tools.Boot.Done and (Tools.Boot.Took or 0) or (tick() - (Tools.Boot.Started or tick())),
		Tools.Boot.Done and "" or " (booting)")
end

-- A silent 6 s gap is a stall: say so on the strip, in the log and in a toast, so a screenshot
-- alone tells us which step died instead of "it is stuck here".
task.spawn(function()
	task.wait(2)
	local lastStage, since = Tools.Boot.Stage, tick()
	while Alive() and not Tools.Boot.Done do
		if Tools.Boot.Stage ~= lastStage then
			lastStage, since = Tools.Boot.Stage, tick()
		end
		if tick() - since > 6 and not Tools.Boot.Stalled then
			Tools.Boot.Stalled = lastStage
			RecordError("boot stall", tostring(lastStage))
			pcall(function()
				if Library then
					Library.StatusNote = "⚠️ boot stuck at " .. tostring(lastStage)
				end
			end)
			pcall(function()
				if Tools.Say then
					Tools.Say("Walver Hub", "Boot is stuck at " .. tostring(lastStage) .. " — the window works, the build is waiting.")
				elseif Window and Window.Notify then
					Window:Notify({ Title = "Walver Hub", Content = "Boot is stuck at " .. tostring(lastStage) .. ".", Duration = 15 })
				end
			end)
		end
		task.wait(0.5)
	end
end)

Tools.Boot.Mark("core engines")

-- Re-render the open tab from its specs. Specs keep their element state (Value / Label), so a
-- repair restores a page's contents without losing toggle values or resetting the hub.
function Tools.UI.Repair(why)
	local win = Tools.UI.Window
	if not win or not win.Tabs or #win.Tabs == 0 then
		return false, "no window"
	end
	local tab = win.Selected or win.Tabs[1]
	local ok, err = pcall(function()
		if Library and Library.EnsureMount then
			pcall(Library.EnsureMount)
		end
		if tab.Page and tab.Page.ClearAllChildren then
			tab.Page:ClearAllChildren()
		end
		tab.Built = false
		win.Selected = nil
		win:Select(tab, true)
	end)
	if not ok then
		RecordError("repair", err)
		return false, tostring(err)
	end
	Tools.Log.Add("WARN", "UI repaired on demand (" .. tostring(why or "user") .. ") — tab "
		.. tostring(tab.Name))
	return true, tab.Name
end

-- Theme: restore the saved choice (Settings > 🎨 Theme). Default: Nebula Violet.
do
	local saved = nil
	pcall(function()
		saved = Library.Flags["Walver_Theme"]
	end)
	local wanted = type(saved) == "string" and saved or Settings.Theme
	-- H7B ships its own presets; map the legacy theme names onto them so an old
	-- config keeps its look instead of silently dropping to the default.
	local LegacyToH7B = {
		["Nebula Violet"] = "Walver Dark",
		["Abyss Ocean"] = "Walver Ocean",
		["Ember Gold"] = "Walver Blood",
		["Darker"] = "Walver Legacy",
	}
	if Tools.UIEngine == "H7B" then
		wanted = Settings.H7BTheme or LegacyToH7B[wanted] or "Redz Violet"
		-- Redz-style look by default: the old dark-blue palette is opt-in now.
		if wanted == "Walver Dark" then
			wanted = "Redz Violet"
		end
	end
	local themeOk, themeErr = pcall(function()
		Library:SetTheme(wanted)
	end)
	if not themeOk then
		RecordError("Theme", themeErr)
		pcall(function()
			Library:SetTheme(Tools.UIEngine == "H7B" and "Walver Dark" or "Nebula Violet")
		end)
	end
	if Tools.UIEngine == "H7B" then
		pcall(function()
			Library:SetScale(Settings.UIScale)
		end)
	end
end

-- Diagnostics handles: let the Info tab / tests reach the live window without
-- adding top-level locals (the file sits at 199 of Roblox's 200).
Tools.UIRef = Library
Tools.WindowRef = Window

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
-- Palette is installed further down, once Tools.Palette exists (see the
-- startup block: it must wrap Window:MakeTab BEFORE the tabs are created).

-- Config bindings: sync saved flags back into Settings after the UI is built.
local Bindings = {}
local function Bind(setting, flag, apply)
	table.insert(Bindings, { setting = setting, flag = flag, apply = apply })
end

--// [29c] v2.5 CORE: hover, silent hit, filters, config v2, keys, palette, log
-- Everything here hangs off `Tools` (the file sits at 199 of Roblox's 200
-- top-level locals). Rules: one scheduler, one hit path, one log, every remote
-- call pcall'd and rate-limited, every new control player-configurable.

--// ---- [29c.1] Log ring buffer
Tools.Log = Tools.Log or { Buffer = {}, Level = 3 }
Tools.Log.Levels = { DEBUG = 1, INFO = 2, WARN = 3, ERROR = 4 }

function Tools.Log.Add(level, message)
	level = tostring(level or "INFO")
	local cap = Tools.Num(Settings.LogRetention, 200)
	local buf = Tools.Log.Buffer
	table.insert(buf, { at = os.date("%H:%M:%S"), level = level, text = tostring(message) })
	while #buf > cap do
		table.remove(buf, 1)
	end
	local want = Tools.Log.Levels[tostring(Settings.LogVerbosity or "INFO")] or 2
	if (Tools.Log.Levels[level] or 2) >= want then
		print("[Walver " .. level .. "] " .. tostring(message))
	end
end

function Tools.Log.Text(limit)
	local buf = Tools.Log.Buffer
	local out = {}
	local startAt = math.max(1, #buf - (limit or 12) + 1)
	for index = startAt, #buf do
		local entry = buf[index]
		table.insert(out, entry.at .. " " .. entry.level .. " " .. entry.text)
	end
	if #out == 0 then
		return "No log lines yet."
	end
	return table.concat(out, "\n")
end

function Tools.Log.Copy()
	local ok = pcall(function()
		setclipboard(Tools.Log.Text(math.max(20, Tools.Num(Settings.LogRetention, 200))))
	end)
	if ok then
		Tools.Toast.Show("📜 Log", "Copied the log to your clipboard.", 4)
	else
		Tools.Toast.Show("📜 Log", "Clipboard not supported by this executor.", 5)
	end
end

--// ---- [29c.2] Toast queue
Tools.Toast = Tools.Toast or { Queue = {} }

function Tools.Toast.Show(title, content, duration)
	duration = Tools.Num(duration, 5)
	Tools.Log.Add("INFO", tostring(title) .. " | " .. tostring(content))
	if not Settings.ToastsOn then
		return
	end
	if not Window then
		return
	end
	pcall(function()
		Window:Notify({ Title = tostring(title), Content = tostring(content), Duration = duration })
	end)
end

--// ---- [29c.3] Whitelist
Tools.White = Tools.White or {}

function Tools.White.Split(text)
	local out = {}
	for piece in string.gmatch(tostring(text or ""), "[^,]+") do
		local item = string.lower((string.gsub(piece, "^%s*(.-)%s*$", "%1")))
		if item ~= "" then
			out[item] = true
		end
	end
	return out
end

function Tools.White.Check(plr)
	if not plr then
		return false
	end
	if plr == Player then
		return true
	end
	local names = Tools.White.Split(Settings.WhiteNames)
	if names[string.lower(plr.Name)] then
		return true
	end
	local ids = Tools.White.Split(Settings.WhiteIds)
	if ids[tostring(plr.UserId)] then
		return true
	end
	if Settings.WhiteFriends and plr ~= Player then
		local ok, isFriend = pcall(function()
			return Player:IsFriendsWith(plr.UserId)
		end)
		if ok and isFriend then
			return true
		end
	end
	return false
end

--// ---- [29c.4] Silent hit
-- Reference hubs fire the game's own damage remote. Blox Fruits validates swings
-- server-side, so a generic remote often does not exist: we scan once, cache it,
-- and fall back to activating the equipped weapon (the path that actually works).
Tools.Hit = Tools.Hit or {
	Remotes = nil,
	Cooldowns = {},
	Recent = {},
	Mode = "chain",
	Fallback = false,
	LastStep = "idle",
	Strikes = 0,
	Learned = nil,
	Learning = false,
	LearnUntil = 0,
	LearnSamples = {},
	LastEquip = 0,
}

-- Names that could be the game's damage/M1 path. Used to rank what the detector found AND to
-- decide which outgoing calls the learn hook should capture.
Tools.Hit.Patterns = { "combat", "attack", "m1", "basic", "punch", "hit", "damage", "swing", "weapon", "melee", "slash" }

-- Shared pure helpers (Library/Hit.luau). Optional: the inline versions below are the fallback if
-- the file cannot be fetched, so a CDN hiccup never leaves the chain without a matcher.
Tools.HitLib = nil
pcall(function()
	local lib = LoadLua("Library/Hit.luau")
	if type(lib) == "table" and type(lib.Matches) == "function" then
		Tools.HitLib = lib
		if type(lib.Patterns) == "table" and #lib.Patterns > 0 then
			Tools.Hit.Patterns = lib.Patterns
		end
	end
end)

function Tools.Hit.Matches(name)
	if Tools.HitLib then
		local ok, matched = pcall(Tools.HitLib.Matches, name)
		if ok then
			return matched == true
		end
	end
	local lower = string.lower(tostring(name or ""))
	for _, pattern in ipairs(Tools.Hit.Patterns) do
		if string.find(lower, pattern, 1, true) then
			return true
		end
	end
	return false
end

-- Collect every plausible hit remote: detector kinds first, then a raw ReplicatedStorage sweep so a
-- name the keyword sets missed is still reachable when Silent Hit is on.
function Tools.Hit.Scan()
	local seen, list = {}, {}
	local function add(instance)
		if instance and not seen[instance] then
			seen[instance] = true
			table.insert(list, instance)
		end
	end
	pcall(function()
		for _, kind in ipairs({ "combatRemotes", "remotes" }) do
			for _, entry in ipairs(Tools.Scan.Get(kind)) do
				if Tools.Hit.Matches(entry.name) then
					add(entry.instance)
				end
			end
		end
	end)
	pcall(function()
		local function sweep(container, depth)
			for _, child in ipairs(container:GetChildren()) do
				local isRemote = false
				pcall(function()
					isRemote = child:IsA("RemoteEvent") or child:IsA("RemoteFunction")
				end)
				if isRemote and Tools.Hit.Matches(child.Name) then
					add(child)
				elseif depth < 2 and child:IsA("Folder") and string.find(string.lower(child.Name), "remote", 1, true) then
					sweep(child, depth + 1)
				end
			end
		end
		sweep(ReplicatedStorage, 0)
	end)
	Tools.Hit.Remotes = list
	-- "remote" only when the user opted into silent hit; otherwise the chain starts with the tool.
	Tools.Hit.Mode = (#list > 0 and Settings.SilentHitRemote) and "remote" or "chain"
	Tools.Hit.Fallback = (#list == 0)
	Tools.Log.Add("INFO", "Hit: " .. tostring(#list) .. " candidate remote(s) · mode " .. Tools.Hit.Mode .. (Tools.Hit.Fallback and " · fallback" or ""))
	return list
end

-- True when no remote was discovered — the tab/status bar shows "Fallback mode active" and the
-- chain below keeps working instead of switching the feature off.
function Tools.Hit.InFallback()
	return Tools.Hit.Fallback == true
end

--// AUTO-LEARN -----------------------------------------------------------------
-- Two honest paths:
--   1) executor hook (hookmetamethod __namecall / __index) captures the packet the player's own
--      M1/skill sends — the "learn it from your own click" trick.
--   2) when no hook API exists we say so and fall back to the probe chain instead of pretending.
function Tools.Hit.Hookable()
	local ok = false
	pcall(function()
		ok = type(hookmetamethod) == "function" and type(getnamecallmethod) == "function"
	end)
	return ok
end

function Tools.Hit.Learn(seconds)
	local untilAt = tick() + math.min(tonumber(seconds) or 10, 30)
	Tools.Hit.LearnUntil = untilAt
	if Tools.Hit.Learning then
		return true, "already listening"
	end
	if not Tools.Hit.Hookable() then
		Tools.Hit.LearnReason = "executor has no hookmetamethod — using probe chain instead"
		return false, Tools.Hit.LearnReason
	end
	Tools.Hit.Learning = true
	local ok, err = pcall(function()
		local original = hookmetamethod(game, "__namecall", function(self, ...)
			-- Re-entrancy guard: a namecall fired from inside our own handler must not be learned
			-- twice and must never recurse.
			-- Fast path FIRST. This handler stays installed on every remote call in the game, so
			-- it must cost one comparison when the listen window is closed. It used to allocate
			-- { ... } and call getnamecallmethod()/select() on *every* namecall forever, which
			-- turned into client-wide stutter ("the game freezes when I execute").
			if tick() > Tools.Hit.LearnUntil then
				return original(self, ...)
			end
			if Tools.Hit.HookBusy then
				return original(self, ...)
			end
			Tools.Hit.HookBusy = true
			local method = getnamecallmethod()
			-- Vararg is captured HERE (a nested function cannot see `...`).
			local argCount = select("#", ...)
			local argList = { ... }
			if (method == "FireServer" or method == "InvokeServer") and tick() <= Tools.Hit.LearnUntil then
				pcall(function()
					local name = tostring(self.Name or "")
					if Tools.Hit.Matches(name) or self:IsA("RemoteEvent") or self:IsA("RemoteFunction") then
						local args = argList
						table.insert(Tools.Hit.LearnSamples, {
							remote = self,
							name = name,
							method = method,
							args = args,
							count = argCount,
							at = tick(),
						})
						if Tools.Hit.Matches(name) then
							Tools.Hit.Learned = Tools.Hit.LearnSamples[#Tools.Hit.LearnSamples]
							Tools.Hit.LearnUntil = 0
						end
					end
				end)
			end
			Tools.Hit.HookBusy = false
			return original(self, ...)
		end)
		Tools.Hit.HookHandle = original
	end)
	-- the window is bounded: after it, restore the original __namecall so the game pays nothing
	task.spawn(function()
		while Alive() and tick() <= (Tools.Hit.LearnUntil or 0) do
			task.wait(0.5)
		end
		if Tools.Hit.HookHandle then
			Tools.Hit.StopLearn()
			Tools.Hit.LearnReason = Tools.Hit.Learned and "learned" or "listen window closed (nothing captured)"
		end
	end)
	if not ok then
		Tools.Hit.Learning = false
		Tools.Hit.LearnReason = "hook failed: " .. tostring(err)
		return false, Tools.Hit.LearnReason
	end
	Tools.Hit.LearnReason = "listening for your M1 for " .. tostring(math.floor(untilAt - tick())) .. "s"
	return true, Tools.Hit.LearnReason
end

function Tools.Hit.StopLearn()
	Tools.Hit.LearnUntil = 0
	if Tools.Hit.HookHandle and hookmetamethod then
		pcall(function()
			hookmetamethod(game, "__namecall", Tools.Hit.HookHandle)
		end)
	end
	Tools.Hit.HookHandle = nil
	Tools.Hit.Learning = false
end

function Tools.Hit.LearnedText()
	local learned = Tools.Hit.Learned
	if not learned then
		return Tools.Hit.LearnReason ~= "none" and Tools.Hit.LearnReason or "nothing learned yet (tap M1 once while listening)"
	end
	return string.format("%s:%s (%d args)", tostring(learned.name), tostring(learned.method), tonumber(learned.count) or 0)
end

--// STRIKE CHAIN ---------------------------------------------------------------
-- Steps are tried in order, each pcall'd, and the first one that goes through is reported so the
-- status bar can name it. Nothing here is a spin loop: the caller's per-enemy + global caps apply.
function Tools.Hit.RootPos(model)
	local part = nil
	pcall(function()
		part = model:FindFirstChild("HumanoidRootPart") or model.PrimaryPart or model:FindFirstChildWhichIsA("BasePart", true)
	end)
	return part and part.Position or nil
end

function Tools.Hit.StepLearned(model, pos)
	local learned = Tools.Hit.Learned
	if not learned or not learned.remote then
		return false, "learned: none"
	end
	local ok = pcall(function()
		local args = {}
		for index, value in ipairs(learned.args or {}) do
			local t = typeof and typeof(value) or type(value)
			if t == "Instance" then
				args[index] = model
			elseif t == "CFrame" then
				args[index] = CFrame.new(pos or (model.PrimaryPart and model.PrimaryPart.Position) or Vector3.new())
			elseif t == "Vector3" then
				args[index] = pos or Vector3.new()
			else
				args[index] = value
			end
		end
		if learned.method == "InvokeServer" then
			learned.remote:InvokeServer(table.unpack(args, 1, learned.count or #args))
		else
			learned.remote:FireServer(table.unpack(args, 1, learned.count or #args))
		end
	end)
	return ok, "learned"
end

function Tools.Hit.StepTool()
	local tool = nil
	pcall(function()
		tool = GetEquippedTool()
	end)
	if not tool then
		return false, "tool: none"
	end
	local ok = pcall(function()
		tool:Activate()
	end)
	return ok, "tool"
end

function Tools.Hit.StepRemote(model, pos)
	local list = Tools.Hit.Remotes or {}
	if #list == 0 then
		return false, "remote: none discovered"
	end
	-- Cap probing: try at most three candidates per strike, cheapest argument shape first.
	local tries = 0
	for _, remote in ipairs(list) do
		tries = tries + 1
		if tries > 3 then
			break
		end
		local ok = pcall(function()
			if remote:IsA("RemoteFunction") then
				remote:InvokeServer(model)
			elseif pos then
				remote:FireServer(CFrame.new(pos), 1, "BasicAttack")
			else
				remote:FireServer(model)
			end
		end)
		if ok then
			return true, "remote"
		end
	end
	return false, "remote: all candidates errored"
end

function Tools.Hit.StepSkills()
	if not Settings.UseSkills then
		return false, "skills: off"
	end
	local ok = pcall(UseSkills)
	return ok, "skills"
end

-- Melee: hop to the target's XZ at melee distance, face it, then click/activate. This is the path a
-- Lv.1 fist-only account needs, and it works with touch because it never presses a key.
function Tools.Hit.StepMelee(model, pos)
	local hrp = nil
	pcall(function()
		hrp = GetRoot()
	end)
	if not hrp or not pos then
		return false, "melee: no position"
	end
	local stand = Tools.Num(Settings.MeleeEngageDistance, 6)
	local target = pos
	local offset = (hrp.Position - pos)
	offset = Vector3.new(offset.X, 0, offset.Z)
	if offset.Magnitude < 0.1 then
		offset = Vector3.new(1, 0, 0)
	end
	local spot = target + offset.Unit * stand + Vector3.new(0, math.max(0, hrp.Position.Y - pos.Y), 0)
	local ok = pcall(function()
		hrp.CFrame = CFrame.lookAt(spot, Vector3.new(target.X, spot.Y, target.Z))
	end)
	if not ok then
		return false, "melee: teleport refused"
	end
	pcall(function()
		local tool = GetEquippedTool()
		if tool then
			tool:Activate()
		elseif mouse1click then
			mouse1click()
		end
	end)
	return true, "melee"
end

function Tools.Hit.StepLastResort(model, pos)
	local ok = pcall(AttackOnce, pos)
	return ok, "click"
end

-- The chain itself. `strike` skips the expensive steps when a cheaper one already landed.
function Tools.Hit.Strike(model, hrp)
	local now = tick()
	local cap = math.max(1, Tools.Num(Settings.AuraHitsPerSecond, 20))
	local kept = {}
	for _, at in ipairs(Tools.Hit.Recent) do
		if now - at < 1 then
			table.insert(kept, at)
		end
	end
	Tools.Hit.Recent = kept
	if #kept >= cap then
		return false, "capped"
	end
	local pos = Tools.Hit.RootPos(model) or (hrp and hrp.Position)
	if not pos then
		return false, "no target position"
	end
	local order = { "learned", "tool", "remote", "skills", "melee", "click" }
	if Tools.Hit.Learned == nil then
		order = { "tool", "remote", "skills", "melee", "click" }
	end
	for _, step in ipairs(order) do
		local ok, label = false, step
		if step == "learned" then
			ok, label = Tools.Hit.StepLearned(model, pos)
		elseif step == "tool" then
			ok, label = Tools.Hit.StepTool()
		elseif step == "remote" then
			ok, label = Tools.Hit.StepRemote(model, pos)
		elseif step == "skills" then
			ok, label = Tools.Hit.StepSkills()
		elseif step == "melee" then
			ok, label = Tools.Hit.StepMelee(model, pos)
		elseif step == "click" then
			ok, label = Tools.Hit.StepLastResort(model, pos)
		end
		if ok then
			Tools.Hit.LastStep = step
			Tools.Hit.Strikes = Tools.Hit.Strikes + 1
			Tools.Hit.Recent[#Tools.Hit.Recent + 1] = now
			return true, step
		end
		Tools.Hit.LastFail = label
	end
	return false, "chain exhausted"
end

function Tools.Hit.CanFire(model, now)
	local cd = Tools.Num(Settings.AuraPerEnemyCooldown, 0.35)
	cd = math.max(0.2, math.min(2, cd))
	local last = Tools.Hit.Cooldowns[model]
	if last and (now - last) < cd then
		return false
	end
	Tools.Hit.Cooldowns[model] = now
	-- Drop dead entries so the table cannot grow for a whole session.
	local kept = 0
	for key in pairs(Tools.Hit.Cooldowns) do
		kept = kept + 1
		if kept > 400 then
			Tools.Hit.Cooldowns = {}
			Tools.Hit.Cooldowns[model] = now
			break
		end
	end
	return true
end

-- Kept for the older call sites: one Fire == one chain attempt.
function Tools.Hit.Fire(model, hrp)
	local ok, step = Tools.Hit.Strike(model, hrp)
	if not ok then
		Tools.Log.Add("DEBUG", "Hit chain: " .. tostring(step))
	end
	return ok
end

--// PLATFORM: touch + First Sea profile --------------------------------------
-- Mobile first: touch input cannot use VirtualInputManager the way a keyboard can, and BodyVelocity
-- hover is unreliable on touch clients, so the platform profile swaps both.
Tools.Platform = Tools.Platform or { Applied = false, Sea1 = false, Touch = false }

function Tools.Platform.DetectTouch()
	local ok, value = pcall(function()
		return UserInputService.TouchEnabled
	end)
	Tools.Platform.Touch = ok and value == true
	Tools.Mobile = Tools.Platform.Touch
	return Tools.Platform.Touch
end

function Tools.Platform.IsSea1()
	if Settings.FirstSeaMode == "on" then
		return true
	end
	if Settings.FirstSeaMode == "off" then
		return false
	end
	if (tonumber(CurrentSea) or 1) == 1 then
		return true
	end
	local level = 0
	pcall(function()
		level = tonumber(GetLevel()) or 0
	end)
	return level > 0 and level < 700
end

-- Applied once at boot, and only when the sliders still hold their shipped defaults, so a player's
-- own tuning is never overwritten.
function Tools.Platform.Apply()
	Tools.Platform.DetectTouch()
	Tools.Platform.Sea1 = Tools.Platform.IsSea1()
	if Tools.Platform.Sea1 then
		-- Only when the sliders still sit on the shipped defaults (40 / 30 / 15), so tuning survives.
		if Tools.Num(Settings.KillAuraRange, 40) <= 45 then
			Settings.KillAuraRange = 80
		end
		if Tools.Num(Settings.HoverHeight, 30) == 30 then
			Settings.HoverHeight = 20
		end
		if Tools.Num(Settings.FarmHeight, 15) == 15 then
			Settings.FarmHeight = 20
		end
		Tools.Hover.Height = Tools.Num(Settings.HoverHeight, 20)
	end
	if Tools.Platform.Touch and Settings.HoverStyle ~= "platform" then
		-- Per-Heartbeat CFrame hover instead of BodyVelocity: touch clients get their velocity
		-- zeroed by the local controller far more often.
		Settings.HoverStyle = "cframe lock"
	end
	Tools.Platform.Applied = true
	Tools.Log.Add("INFO", string.format(
		"Platform: %s · First Sea mode %s · aura range %d · hover %d",
		Tools.Platform.Touch and "touch" or "keyboard",
		Tools.Platform.Sea1 and "ON" or "off",
		Tools.Num(Settings.KillAuraRange, 60),
		Tools.Num(Settings.HoverHeight, 20)
	))
end

--// SURVIVAL: always-on watchdog ------------------------------------------------
-- This module is deliberately NOT gated by Kill Aura / Farm / Bounty toggles. Only its own switch
-- (with a confirmation dialog) can turn it off; everything else asks it for permission to fight.
Tools.Survival = Tools.Survival or {
	On = true,
	Escaping = false,
	Reason = "idle",
	Zone = "unknown",
	LastSnap = 0,
	LastHeal = 0,
	Deaths = 0,
	RobloxJoins = 0,
	DeathPos = nil,
	DeathAt = 0,
	ItemSignature = nil,
	Missing = {},
	ZonesAt = 0,
	Zones = {},
}

Tools.SurvivalLib = nil
pcall(function()
	local lib = LoadLua("Library/Survival.luau")
	if type(lib) == "table" and type(lib.Decide) == "function" then
		Tools.SurvivalLib = lib
	end
end)

Tools.Survival.ZoneNames = { "safezone", "safe zone", "spawn", "barrier", "forcefield", "novice", "firstsea" }
Tools.Survival.Risky = { "bandit", "marine", "pirate", "boss", "enemy", "mob" }

function Tools.Survival.ZoneParts()
	local now = tick()
	if now - Tools.Survival.ZonesAt < 20 and #Tools.Survival.Zones > 0 then
		return Tools.Survival.Zones
	end
	local list = {}
	pcall(function()
		for _, item in ipairs(workspace:GetDescendants()) do
			local ok, name = pcall(function()
				return string.lower(item.Name or "")
			end)
			if ok and name ~= "" then
				for _, pattern in ipairs(Tools.Survival.ZoneNames) do
					if string.find(name, pattern, 1, true) then
						local part = nil
						if item.Size and item.Position then
							part = item
						else
							pcall(function()
								part = item:FindFirstChildWhichIsA("BasePart", true)
							end)
						end
						if part then
							table.insert(list, part)
						end
						break
					end
				end
			end
		end
	end)
	Tools.Survival.Zones = list
	Tools.Survival.ZonesAt = now
	return list
end

function Tools.Survival.InSafeZone(pos)
	if not pos then
		return false
	end
	for _, part in ipairs(Tools.Survival.ZoneParts()) do
		-- Axis-aligned box test off Position/Size: works on rotated zones approximately (good enough
		-- for a keep-out check) and, unlike PointToObjectSpace, cannot be nil on odd part mocks.
		local ok, inside = pcall(function()
			if Tools.SurvivalLib then
				return Tools.SurvivalLib.InBox(pos, part.Position, part.Size, 4, 12)
			end
			local size = part.Size or Vector3.new(20, 20, 20)
			local p = part.Position or pos
			return math.abs(pos.X - p.X) <= size.X / 2 + 4
				and math.abs(pos.Y - p.Y) <= size.Y / 2 + 12
				and math.abs(pos.Z - p.Z) <= size.Z / 2 + 4
		end)
		if ok and inside then
			return true
		end
	end
	return false
end

function Tools.Survival.NearestZone(pos)
	local best, bestDistance = nil, math.huge
	for _, part in ipairs(Tools.Survival.ZoneParts()) do
		local ok, distance = pcall(function()
			return ((part.Position - pos) * Vector3.new(1, 0.25, 1)).Magnitude
		end)
		if ok and distance < bestDistance then
			best, bestDistance = part, distance
		end
	end
	return best
end

-- Snap with the network owner released first: setting CFrame on a part the server still owns is
-- what makes a "teleport" look like a rubber-band on mobile.
function Tools.Survival.Snap(cf)
	local hrp = GetRoot()
	if not hrp or not cf then
		return false
	end
	local hum = GetHumanoid()
	local ok = pcall(function()
		pcall(function()
			hrp:SetNetworkOwner(nil)
		end)
		pcall(function()
			if hum then
				hum.PlatformStand = false
			end
		end)
		local wasAnchored = hrp.Anchored
		hrp.Anchored = true
		hrp.CFrame = cf
		task.delay(1.5, function()
			pcall(function()
				if hrp and hrp.Parent then
					hrp.Anchored = wasAnchored
				end
			end)
		end)
		task.delay(1.5, function()
			pcall(function()
				hrp:SetNetworkOwner(Player)
			end)
		end)
	end)
	Tools.Survival.LastSnap = tick()
	return ok
end

function Tools.Survival.Heal()
	local now = tick()
	if now - Tools.Survival.LastHeal < 2 then
		return false
	end
	Tools.Survival.LastHeal = now
	local healed = false
	pcall(function()
		local hum = GetHumanoid()
		if not hum then
			return
		end
		local backpack = Player:FindFirstChildOfClass("Backpack")
		local containers = { Player.Character, backpack }
		for _, container in ipairs(containers) do
			if container then
				for _, item in ipairs(container:GetChildren()) do
					local name = string.lower(item.Name or "")
					if string.find(name, "heal", 1, true) or string.find(name, "fruit", 1, true) or string.find(name, "potion", 1, true) then
						if container == backpack and hum then
							pcall(function()
								hum:EquipTool(item)
							end)
						end
						local ok = pcall(function()
							if item.Activate then
								item:Activate()
							end
						end)
						healed = healed or ok
					end
				end
			end
		end
	end)
	return healed
end

function Tools.Survival.Escape(reason)
	if Tools.Survival.Escaping then
		return true
	end
	local hrp = GetRoot()
	if not hrp then
		return false
	end
	local pos = hrp.Position
	Tools.Survival.Escaping = true
	Tools.Survival.Reason = tostring(reason or "low hp")
	Escaping = true
	EscapeOrigin = pos
	-- Combat off first, so nothing keeps dragging the character back into the mobs.
	pcall(function()
		Settings.KillAura = false
		Settings.AutoFarm = false
		Settings.AutoFarmPlayers = false
	end)
	local zone = Tools.Survival.NearestZone(pos)
	local destination = nil
	if Settings.SurvivalPreferSafe and zone then
		destination = CFrame.new(zone.Position + Vector3.new(0, 12, 0))
	else
		destination = CFrame.new(pos + Vector3.new(0, Tools.Num(Settings.SurvivalEscapeOffset, 350), 0))
	end
	Tools.Survival.Snap(destination)
	Notify("Walver Survival", "Escaping (" .. Tools.Survival.Reason .. "): combat paused, moving to safety.", 5)
	Tools.Survival.RecoverItem()
	return true
end

function Tools.Survival.Resume()
	if not Tools.Survival.Escaping then
		return
	end
	Tools.Survival.Escaping = false
	Tools.Survival.Reason = "resumed"
	Escaping = false
	EscapeOrigin = nil
	if Settings.SurvivalResumeOnDeath then
		pcall(function()
			Settings.KillAura = true
		end)
	end
	Notify("Walver Survival", "Healed: combat resumed.", 3)
end

function Tools.Survival.HpPct()
	local hum = GetHumanoid()
	if not hum or (hum.MaxHealth or 0) <= 0 then
		return 0
	end
	return (hum.Health / hum.MaxHealth) * 100
end

-- Anti-aggro: the aura must never start a fight inside a safe zone, or against a Marine while the
-- player is under the level the config says is safe.
function Tools.Survival.Allowed(model)
	if not Tools.Survival.On or not Settings.SurvivalAntiAggro then
		return true
	end
	local pos = Tools.Hit.RootPos(model)
	if not pos then
		return true
	end
	if Tools.Survival.InSafeZone(pos) then
		return false
	end
	local hrp = GetRoot()
	if hrp and Tools.Survival.InSafeZone(hrp.Position) then
		return false
	end
	return true
end

function Tools.Survival.RecoverItem()
	-- Insurance watchdog hook: if a recorded item vanished while we were in a risky area, shout.
	local missing = Tools.Survival.Missing
	if #missing == 0 then
		return false
	end
	table.remove(missing, 1)
	Tools.Survival.Losses = (Tools.Survival.Losses or 0) + 1
	Notify("Walver Survival", "Item loss detected — check Storage/Insurance before fighting again.", 6)
	Tools.Log.Add("WARN", "Survival: insured item missing (" .. tostring(#missing + 1) .. " in queue)")
	return true
end

function Tools.Survival.ItemGuard()
	local bag = Player:FindFirstChild("Backpack") or Player:FindFirstChildOfClass("Backpack")
	if not bag then
		return
	end
	local names = {}
	for _, item in ipairs(bag:GetChildren()) do
		table.insert(names, item.Name)
	end
	local signature = table.concat(names, "|")
	local count = #names
	local previous = Tools.Survival.ItemCount
	-- Baseline: the bag is legitimately empty at spawn and changes while a tool is equipped, so the
	-- first two readings only record a signature. No alarm before that.
	Tools.Survival.ItemReads = (Tools.Survival.ItemReads or 0) + 1
	if Tools.Survival.ItemReads <= 2 then
		Tools.Survival.ItemSignature = signature
		Tools.Survival.ItemCount = count
		return
	end
	if Tools.Survival.ItemSignature and previous and count < previous then
		-- Something left the bag without us depositing it: record, then let the recovery hook speak.
		table.insert(Tools.Survival.Missing, {
			at = tick(),
			before = Tools.Survival.ItemSignature,
			after = signature,
			lost = previous - count,
		})
		Tools.Survival.RecoverItem()
	end
	Tools.Survival.ItemSignature = signature
	Tools.Survival.ItemCount = count
end

function Tools.Survival.OnDeath()
	Tools.Survival.Deaths = Tools.Survival.Deaths + 1
	local hrp = GetRoot()
	Tools.Survival.DeathPos = hrp and hrp.Position or nil
	Tools.Survival.DeathAt = tick()
	Tools.Log.Add("WARN", "Survival: died at " .. tostring(Tools.Survival.DeathPos) .. " (" .. tostring(Tools.Survival.Reason) .. ")")
	Tools.Survival.Escaping = false
	Escaping = false
	EscapeOrigin = nil
end

function Tools.Survival.Loop()
	while Alive() do
		pcall(function()
			if not Tools.Survival.On then
				return
			end
			local hum, hrp = GetHumanoid(), GetRoot()
			if hum and hrp and hum.Health > 0 then
				local pct = Tools.Survival.HpPct()
				Tools.Survival.Zone = Tools.Survival.InSafeZone(hrp.Position) and "safe zone" or "field"
				local escapeAt = Tools.Num(Settings.SurvivalLowHp, 70)
				local resumeAt = math.max(Tools.Num(Settings.SurvivalResumeHp, 95), escapeAt + 5)
				if not Tools.Survival.Escaping and pct <= escapeAt then
					Tools.Survival.Escape("hp " .. tostring(math.floor(pct)) .. "%")
				elseif Tools.Survival.Escaping then
					if pct >= resumeAt then
						Tools.Survival.Resume()
					elseif tick() - Tools.Survival.LastSnap > 2 then
						local zone = Tools.Survival.NearestZone(hrp.Position)
						if zone then
							Tools.Survival.Snap(CFrame.new(zone.Position + Vector3.new(0, 12, 0)))
						else
							Tools.Survival.Snap(CFrame.new(hrp.Position + Vector3.new(0, Tools.Num(Settings.SurvivalEscapeOffset, 350), 0)))
						end
					end
				end
				if Settings.SurvivalAutoHeal and pct < 60 then
					Tools.Survival.Heal()
				end
				if Settings.SurvivalAutoHeal and pct < 80 and Tools.Survival.Zone == "field" and tick() - Tools.Survival.LastSnap > 3 then
					local zone = Tools.Survival.NearestZone(hrp.Position)
					if zone then
						Tools.Survival.Snap(CFrame.new(zone.Position + Vector3.new(0, 12, 0)))
					end
				end
				if Settings.SurvivalAutoRespawn and Tools.Survival.Escaping then
					SetStatus("🛟 Survival: " .. tostring(math.floor(pct)) .. "% · " .. Tools.Survival.Reason)
				end
				Tools.Survival.ItemGuard()
			end
		end)
		task.wait(0.25)
	end
end

-- Status-bar chips. Replaces the old "detector missed it, so switch the feature off" rule: a miss
-- now advertises that the fallback chain is doing the work, with the feature still ON.
function Tools.StatusChips()
	local chips = {}
	if Tools.Hit.InFallback and Tools.Hit.InFallback() then
		table.insert(chips, "⚠️ Fallback mode active")
	end
	if Tools.Platform and Tools.Platform.Sea1 then
		table.insert(chips, "🏝️ First Sea mode")
	end
	if Tools.Survival and Tools.Survival.Escaping then
		table.insert(chips, "🛟 Survival")
	end
	if #chips == 0 then
		return ""
	end
	return "  ·  " .. table.concat(chips, "  ·  ")
end

function Tools.Hit.WantedPlayer(plr)
	if not plr or plr == Player or not plr.Character then
		return false
	end
	if Settings.DontAttackFriends and Tools.White.Check(plr) then
		return false
	end
	if Settings.AuraIgnoreTeam and plr.Team and Player.Team and plr.Team == Player.Team then
		return false
	end
	local hum = plr.Character:FindFirstChildOfClass("Humanoid")
	return hum ~= nil and hum.Health > 0
end

-- Cached enemy enumeration. Every combat loop asks this question ("who is around me?"), and the answer
-- only changes a few times a second. Caching here is what keeps a phone from walking the workspace
-- dozens of times per second.
Tools.Hit.Cache = Tools.Hit.Cache or { At = 0, Key = nil, List = {} }

function Tools.Hit.Enumerate(includePlayers, force)
	local now = tick()
	local key = includePlayers and "players" or "mobs"
	local ttl = (Tools.Perf and Tools.Perf.Low) and 0.9 or 0.3
	if not force and Tools.Hit.Cache.Key == key and (now - (Tools.Hit.Cache.At or 0)) < ttl then
		return Tools.Hit.Cache.List or {}
	end
	local out = {}
	local seen = {}
	local function add(model, plr)
		if not model or seen[model] then
			return
		end
		local hum = model:FindFirstChildOfClass("Humanoid")
		local root = model:FindFirstChild("HumanoidRootPart") or model.PrimaryPart
		if not hum or hum.Health <= 0 or not root then
			return
		end
		if plr == Player or (plr and Tools.White.Check(plr)) then
			return
		end
		seen[model] = true
		table.insert(out, { model = model, hrp = root, hum = hum, player = plr })
	end
	local folder = GetEnemiesFolder()
	if folder then
		for _, model in ipairs(folder:GetChildren()) do
			add(model, nil)
		end
	end
	-- Mobs/bosses that live outside workspace.Enemies (event mobs).
	local scanned = 0
	for _, child in ipairs(workspace:GetChildren()) do
		scanned = scanned + 1
		if scanned > 400 then
			break
		end
		if child:IsA("Model") and child:FindFirstChildOfClass("Humanoid") then
			add(child, nil)
		end
	end
	if includePlayers then
		for _, plr in ipairs(Players:GetPlayers()) do
			if Tools.Hit.WantedPlayer(plr) then
				add(plr.Character, plr)
			end
		end
	end
	Tools.Hit.Cache.Key = key
	Tools.Hit.Cache.At = now
	Tools.Hit.Cache.List = out
	return out
end

--// ---- [29c.6] Hover controller
-- One owner of the player's Y. velocity lock (smooth), cframe lock (rigid) or
-- platform (invisible anchored part under you).
Tools.Hover = Tools.Hover or { On = false, BV = nil, BF = nil, Platform = nil, Height = 30 }

function Tools.Hover.GroundY(pos)
	local ground = Tools.Safe.Ground(pos, 300)
	if ground then
		return ground.Y - 4
	end
	return pos.Y
end

function Tools.Hover.HeightFor(feature)
	if feature == "boss" then
		return Tools.Num(Settings.BossHeight, Settings.HoverHeight)
	elseif feature == "seabeast" then
		return Tools.Num(Settings.SeaBeastHeight, Settings.HoverHeight)
	elseif feature == "leviathan" then
		return Tools.Num(Settings.LeviathanHeight, Settings.HoverHeight)
	elseif feature == "hunter" then
		return Tools.Num(Settings.HunterHeight, Settings.HoverHeight)
	elseif feature == "farm" then
		return Tools.Num(Settings.FarmHeight, Settings.HoverHeight)
	end
	return Tools.Num(Settings.HoverHeight, 30)
end

function Tools.Hover.Enable(height)
	local hrp = GetRoot()
	if not hrp then
		return false
	end
	Tools.Hover.Height = Tools.Num(height, Tools.Hover.HeightFor())
	if not Tools.Hover.On then
		Tools.Hover.On = true
		if Settings.HoverStyle == "velocity lock" then
			pcall(function()
				local bv = Instance.new("BodyVelocity")
				bv.MaxForce = Vector3.new(1e5, 1e5, 1e5)
				bv.Velocity = Vector3.new(0, 0, 0)
				bv.Parent = hrp
				Tools.Hover.BV = bv
				local bf = Instance.new("BodyForce")
				local mass = 1
				pcall(function()
					mass = hrp:GetMass()
				end)
				bf.Force = Vector3.new(0, (Tools.Num(workspace.Gravity, 196.2) + 9.8) * mass, 0)
				bf.Parent = hrp
				Tools.Hover.BF = bf
			end)
		elseif Settings.HoverStyle == "platform" then
			pcall(function()
				local part = Instance.new("Part")
				part.Size = Vector3.new(6, 1, 6)
				part.Transparency = 1
				part.CanCollide = true
				part.Anchored = true
				part.Name = "WalverHoverPad"
				part.Parent = workspace
				Tools.Hover.Platform = part
			end)
		end
	end
	return true
end

function Tools.Hover.Disable()
	Tools.Hover.On = false
	for _, body in ipairs({ Tools.Hover.BV, Tools.Hover.BF }) do
		if body then
			pcall(function()
				body:Destroy()
			end)
		end
	end
	Tools.Hover.BV, Tools.Hover.BF = nil, nil
	if Tools.Hover.Platform then
		pcall(function()
			Tools.Hover.Platform:Destroy()
		end)
		Tools.Hover.Platform = nil
	end
end

function Tools.Hover.CeilingBlocked(hrp)
	local blocked = false
	pcall(function()
		local params = RaycastParams.new()
		params.FilterType = Enum.RaycastFilterType.Exclude
		params.FilterDescendantsInstances = { hrp.Parent }
		blocked = workspace:Raycast(hrp.Position, Vector3.new(0, 4, 0), params) ~= nil
	end)
	return blocked
end

function Tools.Hover.Update()
	if not Tools.Hover.On then
		return
	end
	local hrp = GetRoot()
	local hum = GetHumanoid()
	if not hrp or not hum or hum.Health <= 0 then
		Tools.Hover.Disable()
		return
	end
	local groundY = Tools.Hover.GroundY(hrp.Position)
	local targetY = groundY + Tools.Hover.Height
	local style = Settings.HoverStyle
	if style == "cframe lock" then
		if math.abs(hrp.Position.Y - targetY) > 0.5 then
			if Tools.Hover.CeilingBlocked(hrp) and Settings.CeilingHandling == "clamp" then
				targetY = hrp.Position.Y
			end
			hrp.CFrame = CFrame.new(hrp.Position.X, targetY, hrp.Position.Z)
		end
	elseif style == "platform" and Tools.Hover.Platform then
		Tools.Hover.Platform.CFrame = CFrame.new(hrp.Position.X, groundY + Tools.Hover.Height - 3, hrp.Position.Z)
	elseif Tools.Hover.BV then
		local delta = targetY - hrp.Position.Y
		-- Anti-fall: knocked below the target? snap instead of waiting to fall.
		local strength = Tools.Num(Settings.AntiFallStrength, 80) / 100
		if delta > 8 then
			hrp.CFrame = CFrame.new(hrp.Position.X, targetY, hrp.Position.Z)
		else
			-- Smooth XZ: bleed horizontal drift instead of gliding off the spot
			-- (knockback, conveyor platforms, teammates bumping you).
			local keep = 0
			if Settings.SmoothXZ then
				keep = 0.55
				pcall(function()
					local velocity = hrp.AssemblyLinearVelocity
					if velocity then
						Tools.Hover.BV.Velocity = Vector3.new(velocity.X * keep, delta * (4 + 8 * strength), velocity.Z * keep)
						return
					end
				end)
			end
			Tools.Hover.BV.Velocity = Vector3.new(0, delta * (4 + 8 * strength), 0)
		end
	end
end

function Tools.Hover.Loop()
	while Alive() do
		if Tools.Hover.On and not Settings.Paused then
			pcall(Tools.Hover.Update)
		end
		RunService.Heartbeat:Wait()
	end
end

--// ---- [29c.7] Auto aim + auto dodge
Tools.Aim = Tools.Aim or {}
Tools.Dodge = Tools.Dodge or { Last = 0 }

function Tools.Aim.AimAt(targetRoot)
	if not Settings.AimEnabled or not targetRoot then
		return
	end
	pcall(function()
		local cam = workspace.CurrentCamera
		local origin = cam.CFrame.Position
		local lead = Tools.Num(Settings.AimLead, 1)
		local velocity = targetRoot.AssemblyLinearVelocity or Vector3.new(0, 0, 0)
		local aimPoint = targetRoot.Position + velocity * (lead * 0.15)
		if math.random() * 100 < Tools.Num(Settings.AimMissChance, 0) then
			aimPoint = aimPoint + Vector3.new(math.random(-4, 4), math.random(-2, 2), math.random(-4, 4))
		end
		cam.CFrame = CFrame.lookAt(origin, aimPoint)
	end)
end

function Tools.Dodge.Try(healthNow)
	if not Settings.DodgeEnabled or tick() - Tools.Dodge.Last < Tools.Num(Settings.DodgeCooldown, 1.5) then
		return
	end
	local hrp = GetRoot()
	if not hrp then
		return
	end
	Tools.Dodge.Last = tick()
	local distance = Tools.Num(Settings.DodgeDistance, 25)
	local angle = math.random() * math.pi * 2
	-- exact = true: a dodge stays within `distance` studs of a spot the player is
	-- already standing safely on. Searching for "some other floor" would fling the
	-- character across the map, which is the opposite of what a dodge is for.
	Tools.Safe.Go(hrp.Position + Vector3.new(math.cos(angle) * distance, 0, math.sin(angle) * distance), {
		noSkyHop = true,
		exact = true,
		timeout = 3,
	})
	Tools.Log.Add("DEBUG", "Dodge triggered")
end

function Tools.Dodge.Loop()
	local lastHealth = nil
	while Alive() do
		local hum = GetHumanoid()
		if hum then
			if lastHealth and hum.Health < lastHealth and not Settings.Paused then
				pcall(Tools.Dodge.Try, hum.Health)
			end
			lastHealth = hum.Health
		end
		task.wait(0.2)
	end
end

--// ---- [29c.7b] COMBAT KIT (v3.12): Fast Attack, Auto Ken, Aimbot v2, Aura presets
-- One module, no new top-level locals (this file sits on Luau's 200-local ceiling).
-- Each block takes the strongest approach from the hubs that do it best, instead of one
-- compromise implementation:
--   Fast Attack  Redz  = tool:Activate() at a multiple of the swing delay (fewest packets)
--                Void  = the weapon's own TAP remote with a position (works when Activate is gated)
--                Hybrid= Activate first, remote only when Activate throws  <-- our default
--   Auto Ken     tap / hold / ken+dodge, range + cooldown, never spams the key
--   Aimbot       FOV in pixels (angle fallback), velocity prediction, smoothing, camera lock
--   Aura presets Balanced / Redz Sphere / Void Aggressive / Legit / Rage
Tools.Combat = Tools.Combat or { Hits = 0, KenTaps = 0, AimFrames = 0, Locked = nil }

Tools.Combat.Presets = {
	Balanced = { range = 80, tick = 0.15, hover = 20, teleport = false, miss = 0,
		note = "our defaults: sphere scan, no height filter" },
	["Redz Sphere"] = { range = 120, tick = 0.15, hover = 20, teleport = false, miss = 0,
		note = "Redz sphere: wide range, hover, hits land straight down" },
	["Void Aggressive"] = { range = 200, tick = 0.10, hover = 25, teleport = true, miss = 0,
		note = "Void aggressive: teleport-to-target, fastest reliable ticks" },
	Legit = { range = 45, tick = 0.35, hover = 12, teleport = false, miss = 8,
		note = "legit pace: short range, slow ticks, deliberate misses" },
	Rage = { range = 300, tick = 0.05, hover = 30, teleport = true, miss = 0,
		note = "rage: maximum range and speed, highest ban risk" },
}

-- Write values back into the visible controls so a preset never lies about the sliders.
function Tools.Combat.SetFlags(map)
	pcall(function()
		local flags = Window and Window.Flags
		if not flags then
			return
		end
		for name, value in pairs(map) do
			local element = flags[name]
			if element and element.SetValue then
				element:SetValue(value)
			end
		end
	end)
end

function Tools.Combat.ApplyPreset(name)
	name = tostring(name or "")
	local preset = Tools.Combat.Presets[name]
	if not preset then
		return false
	end
	Settings.KillAuraPreset = name
	Settings.KillAuraRange = preset.range
	Settings.AuraTick = preset.tick
	Settings.HoverHeight = preset.hover
	Settings.AuraTeleportToTarget = preset.teleport
	Settings.AimMissChance = preset.miss
	Tools.Combat.SetFlags({
		Walver_KillAuraRange = preset.range,
		Walver_AuraTick = preset.tick,
		Walver_HoverHeight = preset.hover,
		Walver_AuraTeleportToTarget = preset.teleport,
		Walver_AimMissChance = preset.miss,
	})
	SetStatus("💥 Preset: " .. name .. " · " .. tostring(preset.note))
	Tools.Toast.Show("💥 Kill Aura", name .. " — " .. tostring(preset.note), 4)
	Tools.Log.Add("INFO", "Aura preset " .. name)
	return true
end

-- Enemies inside `range`, nearest first, filtered exactly like the aura does.
-- ONE scan serves every combat loop (aura, fast attack, ken, aimbot): the old code walked the whole
-- workspace in each loop, and the aimbot alone did that 33 times a second, which is what made the
-- client stutter on a phone. `Tools.Combat.Scan` refreshes at most every `ScanInterval` seconds.
Tools.Combat.Scan = Tools.Combat.Scan or { At = 0, Raw = {}, Scans = 0 }

function Tools.Combat.ScanInterval()
	local base = Tools.Num(Settings.CombatScanInterval, 0.3)
	if Tools.Perf and Tools.Perf.Low then
		return math.max(base * 3, 0.9) -- slow client: scan far less often
	end
	return math.max(0.1, base)
end

function Tools.Combat.Targets(range)
	local now = tick()
	local interval = Tools.Combat.ScanInterval()
	if now - (Tools.Combat.Scan.At or 0) >= interval then
		Tools.Combat.Scan.At = now
		Tools.Combat.Scan.Scans = (Tools.Combat.Scan.Scans or 0) + 1
		Tools.Combat.Scan.Raw = Tools.Hit.Enumerate(Settings.AuraPlayers ~= false)
	end
	local out = {}
	local hrp = GetRoot()
	if not hrp then
		return out
	end
	range = Tools.Num(range, Tools.Num(Settings.KillAuraRange, 80))
	for _, entry in ipairs(Tools.Combat.Scan.Raw or {}) do
		local root = entry.hrp
		if root and root.Parent ~= nil then
			local distance = (root.Position - hrp.Position).Magnitude
			if distance <= range and Tools.Survival.Allowed(entry.model) then
				table.insert(out, { model = entry.model, hrp = root, distance = distance })
			end
		end
	end
	table.sort(out, function(a, b)
		return a.distance < b.distance
	end)
	return out
end

function Tools.Combat.Strike(tool, pos)
	-- Void style: the weapon's own remote, aimed at the target position.
	if tool then
		local ok, remote = pcall(function()
			return tool:FindFirstChild("RemoteEvent") or tool:FindFirstChildWhichIsA("RemoteEvent", true)
		end)
		if ok and remote then
			local fired = pcall(function()
				remote:FireServer("TAP", pos)
			end)
			if fired then
				return true, "remote"
			end
		end
	end
	return AttackOnce(pos), "click"
end

function Tools.Combat.Interval()
	local rate = math.clamp(Tools.Num(Settings.FastAttackRate, 3), 1, 10)
	-- A hard floor: below ~0.07 s the client is only queuing packets, and on a phone that reads as a
	-- freeze. 10× still lands ~14 swings a second, which is more than the game's own cooldown.
	local interval = math.max(0.07, 0.45 / rate)
	if Tools.Perf and Tools.Perf.Low then
		interval = interval * 2
	end
	return interval
end

function Tools.Combat.FastAttackLoop()
	local lastNote = 0
	local lastStatus = 0
	while Alive() do
		if not (Settings.FastAttack and not OnBreak and not Escaping and not Settings.Paused) then
			task.wait(0.2)
		else
			local ok, err = pcall(function()
				local tool = GetEquippedTool()
				local targets = Tools.Combat.Targets(Settings.KillAuraRange)
				if not tool and #targets == 0 then
					if tick() - lastNote > 6 then
						lastNote = tick()
						SetStatus("⚡ Fast Attack: idle — equip a weapon or put an enemy in range")
					end
					return
				end
				local mode = tostring(Settings.FastAttackMode or "Hybrid")
				local strikes = 0
				for index = 1, math.min(#targets, 3) do
					local target = targets[index]
					if Settings.AimEnabled then
						Tools.Aim.AimAt(target.hrp)
					end
					if mode == "Void" then
						if Tools.Combat.Strike(tool, target.hrp.Position) then
							strikes = strikes + 1
						end
					elseif tool then
						local activated = pcall(function()
							tool:Activate()
						end)
						if activated then
							strikes = strikes + 1
						elseif mode == "Hybrid" and Tools.Combat.Strike(tool, target.hrp.Position) then
							strikes = strikes + 1
						end
					elseif AttackOnce(target.hrp.Position) then
						strikes = strikes + 1
					end
				end
				if strikes == 0 and tool then
					-- nothing landed: still keep the swing rhythm going on the weapon itself
					pcall(function()
						tool:Activate()
					end)
					strikes = 1
				end
				Tools.Combat.Hits = Tools.Combat.Hits + strikes
				if tick() - lastStatus > 2 then
					lastStatus = tick()
					SetStatus(string.format("⚡ Fast Attack x%d (%s): %d swings · %d targets", Tools.Num(Settings.FastAttackRate, 3), mode, strikes, #targets))
				end
			end)
			if not ok then
				Tools.Log.Add("WARN", "Fast Attack: " .. tostring(err))
			end
			task.wait(Tools.Combat.Interval())
		end
	end
end

function Tools.Combat.KenKey()
	local name = string.upper(string.sub(tostring(Settings.AutoKenKey or "K"), 1, 1))
	if name == "" then
		name = "K"
	end
	return name
end

function Tools.Combat.PressKey(name, down)
	if not VirtualInputManager then
		return false
	end
	local keyCode = Enum.KeyCode[name]
	if not keyCode then
		return false
	end
	return pcall(function()
		VirtualInputManager:SendKeyEvent(down and true or false, keyCode, false, game)
	end)
end

function Tools.Combat.KenLoop()
	local held = false
	local lastTap = 0
	while Alive() do
		local active = Settings.AutoKen and not OnBreak and not Escaping and not Settings.Paused
		local inRange = active and #Tools.Combat.Targets(Settings.AutoKenRange) > 0
		if held and not inRange then
			Tools.Combat.PressKey(Tools.Combat.KenKey(), false)
			held = false
		end
		if inRange then
			local key = Tools.Combat.KenKey()
			if tostring(Settings.AutoKenMode) == "Hold" then
				if not held then
					held = Tools.Combat.PressKey(key, true)
				end
			else
				local cooldown = math.max(0.2, Tools.Num(Settings.AutoKenCooldown, 1.2))
				if tick() - lastTap >= cooldown then
					lastTap = tick()
					if Tools.Combat.PressKey(key, true) then
						Tools.Combat.PressKey(key, false)
						Tools.Combat.KenTaps = Tools.Combat.KenTaps + 1
						if tostring(Settings.AutoKenMode) == "Ken + Dodge" then
							pcall(Tools.Dodge.Try, GetHumanoid() and GetHumanoid().Health)
						end
						SetStatus("👁️ Auto Ken: " .. key .. " (" .. tostring(Settings.AutoKenMode) .. ") · " .. tostring(Tools.Combat.KenTaps) .. " taps")
					end
				end
			end
		end
		task.wait(0.1)
	end
end

function Tools.Combat.Part(model, mode)
	if not model then
		return nil
	end
	local ok, head = pcall(function()
		return model:FindFirstChild("Head")
	end)
	local ok2, torso = pcall(function()
		return model:FindFirstChild("UpperTorso") or model:FindFirstChild("Torso") or model:FindFirstChild("HumanoidRootPart")
	end)
	mode = tostring(mode or "Head")
	if mode == "Torso" then
		return (ok2 and torso) or (ok and head)
	end
	if mode == "Nearest" then
		local cam = workspace.CurrentCamera
		local best, bestDistance
		if cam then
			for _, child in ipairs(model:GetChildren()) do
				local isPart = pcall(function()
					return child:IsA("BasePart")
				end)
				if isPart and child.Position then
					local distance = (child.Position - cam.CFrame.Position).Magnitude
					if not bestDistance or distance < bestDistance then
						best, bestDistance = child, distance
					end
				end
			end
		end
		return best or (ok2 and torso) or (ok and head)
	end
	return (ok and head) or (ok2 and torso)
end

-- Pixel FOV when the camera can project, angle FOV (px/10 degrees) when it cannot.
function Tools.Combat.InFov(part, limitPx)
	local cam = workspace.CurrentCamera
	-- a streamed-out or unpositioned part must not be treated as "in front of you"
	if not cam or not part or not part.Position then
		return false, math.huge
	end
	limitPx = math.max(20, Tools.Num(limitPx, 250))
	local ok, screenPos, onScreen = pcall(function()
		return cam:WorldToViewportPoint(part.Position)
	end)
	if ok and type(screenPos) == "Vector3" then
		local viewport = cam.ViewportSize or Vector2.new(1280, 720)
		local centre = Vector2.new(viewport.X / 2, viewport.Y / 2)
		local offset = (Vector2.new(screenPos.X, screenPos.Y) - centre).Magnitude
		local scaled = limitPx * math.max(0.4, viewport.Y / 1080)
		return offset <= scaled, offset
	end
	local toPart = part.Position - cam.CFrame.Position
	local magnitude = toPart.Magnitude
	if magnitude < 0.01 then
		return true, 0
	end
	-- divide instead of reading .Unit so this works on every Vector3 implementation
	local direction = toPart / magnitude
	local angle = math.deg(math.acos(math.clamp(cam.CFrame.LookVector:Dot(direction), -1, 1)))
	return angle <= limitPx / 10, angle * 10
end

function Tools.Combat.AimbotTick()
	local cam = workspace.CurrentCamera
	if not cam then
		return
	end
	local range = math.max(Tools.Num(Settings.KillAuraRange, 80), Tools.Num(Settings.AutoKenRange, 45))
	local targets = Tools.Combat.Targets(range)
	local chosen, part
	if Settings.AimbotLock and Tools.Combat.Locked then
		for _, target in ipairs(targets) do
			if target.model == Tools.Combat.Locked then
				chosen, part = target, Tools.Combat.Part(target.model, Settings.AimbotPart)
				break
			end
		end
	end
	if not part then
		for _, target in ipairs(targets) do
			local candidate = Tools.Combat.Part(target.model, Settings.AimbotPart)
			if candidate and Tools.Combat.InFov(candidate, Settings.AimbotFov) then
				chosen, part = target, candidate
				break
			end
		end
	end
	Tools.Combat.Locked = chosen and chosen.model or nil
	if not part or not part.Position then
		return
	end
	local lead = Tools.Num(Settings.AimbotPrediction, 0.15) * 0.2
	local velocity = part.AssemblyLinearVelocity or Vector3.new(0, 0, 0)
	local goal = CFrame.lookAt(cam.CFrame.Position, part.Position + velocity * lead)
	local blend = math.clamp(1 - Tools.Num(Settings.AimbotSmooth, 0.35), 0.05, 1)
	local current = cam.CFrame
	if current.Lerp then
		cam.CFrame = current:Lerp(goal, blend)
	else
		local from, to = current.Position, goal.Position
		cam.CFrame = CFrame.new(from + (to - from) * blend)
	end
	Tools.Combat.AimFrames = Tools.Combat.AimFrames + 1
end

function Tools.Combat.AimbotLoop()
	while Alive() do
		if Settings.Aimbot and not Settings.Paused and not OnBreak and not Escaping then
			pcall(Tools.Combat.AimbotTick)
			-- 33 camera writes a second is fine on a PC; on a client the guard has flagged as slow,
			-- half of that still tracks a moving target smoothly.
			task.wait(Tools.Perf and Tools.Perf.Low and 0.08 or 0.03)
		else
			Tools.Combat.Locked = nil
			task.wait(0.2)
		end
	end
end

--// ---- [29c.8] Waypoints
Tools.Waypoints = Tools.Waypoints or {}

function Tools.Waypoints.Get()
	return Settings.Waypoints or {}
end

function Tools.Waypoints.Save(name)
	local hrp = GetRoot()
	name = tostring(name or "")
	name = string.gsub(name, "^%s*(.-)%s*$", "%1")
	if not hrp or name == "" then
		Tools.Toast.Show("📍 Waypoints", "Stand somewhere and type a name first.", 4)
		return false
	end
	Settings.Waypoints = Settings.Waypoints or {}
	Settings.Waypoints[name] = { x = math.floor(hrp.Position.X), y = math.floor(hrp.Position.Y), z = math.floor(hrp.Position.Z) }
	Settings.WaypointName = name
	Tools.Waypoints.Refresh()
	Tools.Toast.Show("📍 Waypoints", "Saved '" .. name .. "'.", 4)
	return true
end

function Tools.Waypoints.Teleport(name)
	local point = Tools.Waypoints.Get()[name]
	if not point then
		Tools.Toast.Show("📍 Waypoints", "No waypoint called '" .. tostring(name) .. "'.", 4)
		return false
	end
	return Tools.Safe.Go(Vector3.new(point.x, point.y, point.z), { exact = true })
end

function Tools.Waypoints.Delete(name)
	local list = Tools.Waypoints.Get()
	if list[name] then
		list[name] = nil
		Tools.Waypoints.Refresh()
		Tools.Toast.Show("📍 Waypoints", "Deleted '" .. tostring(name) .. "'.", 3)
		return true
	end
	return false
end

function Tools.Waypoints.Names()
	local out = {}
	for name in pairs(Tools.Waypoints.Get()) do
		table.insert(out, name)
	end
	table.sort(out)
	if #out == 0 then
		return { "None" }
	end
	return out
end

-- Keep the dropdown in Teleport → 📍 Waypoints in sync with the saved list.
function Tools.Waypoints.Refresh()
	local pick = Tools.UI and Tools.UI.WaypointPick
	if not pick then
		return
	end
	local names = Tools.Waypoints.Names()
	pcall(function()
		pick:SetEnabled(names)
		if Settings.WaypointName == nil or not Tools.Waypoints.Get()[Settings.WaypointName] then
			Settings.WaypointName = names[1]
		end
	end)
end

--// ---- [29c.9] Config v2
Tools.Config = Tools.Config or {
	Dir = "WalverHub",
	File = "config_v3.json",
	PrevFile = "config_v2.json",
	Schema = 3,
	Last = "",
	Loaded = false,
}

function Tools.Config.Serialize()
	local payload = {
		schema = Tools.Config.Schema or 3,
		version = VERSION,
		profile = Settings.ConfigProfile or "default",
		savedAt = os.time and os.time() or 0,
		settings = {},
		profiles = Settings.Profiles or {},
	}
	for key, value in pairs(Settings) do
		if key ~= "Profiles" and key ~= "Keybinds" and key ~= "Waypoints" then
			payload.settings[key] = value
		end
	end
	payload.keybinds = Settings.Keybinds or {}
	payload.waypoints = Settings.Waypoints or {}
	-- schema 3: the UI block lives next to (not inside) settings so a v2 file can be
	-- upgraded without guessing which of its keys were presentation.
	payload.ui = {
		engine = Settings.UIEngine or "H7B",
		theme = Settings.H7BTheme or "Walver Dark",
		legacyTheme = Settings.Theme,
		scale = Settings.UIScale or 100,
		animations = {
			window = Settings.WindowAnimation,
			speed = Settings.AnimationSpeed,
			elements = Settings.ElementFX,
		},
	}
	local ok, encoded = pcall(function()
		return HttpService:JSONEncode(payload)
	end)
	if not ok then
		return nil
	end
	return encoded
end

function Tools.Config.Path()
	return Tools.Config.Dir .. "/" .. Tools.Config.File
end

function Tools.Config.Save(silent)
	local encoded = Tools.Config.Serialize()
	if not encoded then
		return false
	end
	local ok = pcall(function()
		if not isfolder(Tools.Config.Dir) then
			makefolder(Tools.Config.Dir)
		end
		writefile(Tools.Config.Path(), encoded)
	end)
	if ok then
		Tools.Config.Last = encoded
		if not silent then
			Tools.Toast.Show("🗂️ Config", "Saved to " .. Tools.Config.Path(), 4)
		end
	else
		if not silent then
			Tools.Toast.Show("🗂️ Config", "This executor cannot write files - use Export to clipboard.", 6)
		end
	end
	return ok
end

-- v1 -> v2 migration: old names that were renamed, plus type clamps.
Tools.Config.Aliases = {
	RenderDistance = "ESP_MaxDistance",
	MaxRenderDistance = "ESP_MaxDistance",
	CollectDistance = "CollectRange",
	AuraRange = "KillAuraRange",
	HoverHeightFarm = "FarmHeight",
}

function Tools.Config.Apply(payload)
	if type(payload) ~= "table" then
		return false
	end
	local applied = 0
	local function merge(source)
		for key, value in pairs(source or {}) do
			local target = key
			if Settings[target] == nil and Tools.Config.Aliases[key] then
				target = Tools.Config.Aliases[key]
			end
			if Settings[target] ~= nil and type(Settings[target]) == type(value) then
				Settings[target] = value
				applied = applied + 1
			end
		end
	end
	merge(payload.settings)
	merge(payload)
	if type(payload.keybinds) == "table" then
		Settings.Keybinds = payload.keybinds
	end
	if type(payload.waypoints) == "table" then
		Settings.Waypoints = payload.waypoints
	end
	if type(payload.profiles) == "table" then
		Settings.Profiles = payload.profiles
	end
	if type(payload.profile) == "string" then
		Settings.ConfigProfile = payload.profile
	end
	-- schema 3: ui block. A v2 file has no ui block, so its theme/scale simply keep
	-- whatever the live settings already say (nothing is reset by an upgrade).
	local ui = payload.ui
	if type(ui) == "table" then
		if type(ui.engine) == "string" then
			Settings.UIEngine = ui.engine
			applied = applied + 1
		end
		if type(ui.theme) == "string" then
			Settings.H7BTheme = ui.theme
			applied = applied + 1
		end
		if type(ui.legacyTheme) == "string" then
			Settings.Theme = ui.legacyTheme
		end
		if tonumber(ui.scale) then
			Settings.UIScale = tonumber(ui.scale)
			applied = applied + 1
		end
		if type(ui.animations) == "table" then
			if type(ui.animations.window) == "string" then
				Settings.WindowAnimation = ui.animations.window
			end
			if tonumber(ui.animations.speed) then
				Settings.AnimationSpeed = tonumber(ui.animations.speed)
			end
			if type(ui.animations.elements) == "boolean" then
				Settings.ElementFX = ui.animations.elements
			end
		end
	end
	Tools.Log.Add("INFO", "Config applied: " .. tostring(applied) .. " values (schema " .. tostring(payload.schema or 1) .. " -> v3)")
	return true
end

function Tools.Config.Load()
	local raw = nil
	pcall(function()
		if isfile(Tools.Config.Path()) then
			raw = readfile(Tools.Config.Path())
		end
	end)
	if not raw then
		-- v2 fallback: the schema-2 file a previous hub version wrote.
		pcall(function()
			local prev = Tools.Config.Dir .. "/" .. Tools.Config.PrevFile
			if isfile(prev) then
				raw = readfile(prev)
			end
		end)
	end
	if not raw then
		-- v1 fallback: the old settings file the library used to write.
		pcall(function()
			if isfile("WalverHub/LibrarySettings.json") then
				raw = readfile("WalverHub/LibrarySettings.json")
			end
		end)
	end
	if not raw or raw == "" then
		return false
	end
	local ok, payload = pcall(function()
		return HttpService:JSONDecode(raw)
	end)
	if not ok or type(payload) ~= "table" then
		return false
	end
	Tools.Config.Loaded = Tools.Config.Apply(payload)
	return Tools.Config.Loaded
end

function Tools.Config.Export()
	local encoded = Tools.Config.Serialize()
	if not encoded then
		return
	end
	local ok = pcall(function()
		setclipboard(encoded)
	end)
	Tools.Toast.Show("🗂️ Config", ok and "Config copied to clipboard (" .. tostring(#encoded) .. " bytes)." or "Clipboard unavailable.", 6)
end

function Tools.Config.Import()
	local raw = nil
	pcall(function()
		raw = getclipboard and getclipboard() or nil
	end)
	if not raw or raw == "" then
		Tools.Toast.Show("🗂️ Config", "Clipboard is empty - copy a config first.", 5)
		return false
	end
	local ok, payload = pcall(function()
		return HttpService:JSONDecode(raw)
	end)
	if not ok then
		Tools.Toast.Show("🗂️ Config", "That clipboard text is not valid config JSON.", 6)
		return false
	end
	local applied = Tools.Config.Apply(payload)
	if applied then
		Tools.Config.Save(true)
		Tools.Toast.Show("🗂️ Config", "Imported. Re-execute (or rejoin) to apply everything cleanly.", 7)
	end
	return applied
end

function Tools.Config.SaveProfile(name)
	name = tostring(name or Settings.ConfigProfile or "default")
	Settings.Profiles = Settings.Profiles or {}
	local snapshot = {}
	for key, value in pairs(Settings) do
		if key ~= "Profiles" then
			snapshot[key] = value
		end
	end
	Settings.Profiles[name] = snapshot
	Settings.ConfigProfile = name
	Tools.Config.Save(true)
	Tools.Toast.Show("🗂️ Config", "Profile '" .. name .. "' saved.", 4)
end

function Tools.Config.LoadProfile(name)
	local snapshot = (Settings.Profiles or {})[name]
	if not snapshot then
		Tools.Toast.Show("🗂️ Config", "No profile called '" .. tostring(name) .. "'.", 4)
		return false
	end
	Tools.Config.Apply({ settings = snapshot })
	Settings.ConfigProfile = name
	Tools.Toast.Show("🗂️ Config", "Loaded profile '" .. name .. "'. Re-execute to apply everything.", 6)
	return true
end

function Tools.Config.DeleteProfile(name)
	if (Settings.Profiles or {})[name] then
		Settings.Profiles[name] = nil
		Tools.Toast.Show("🗂️ Config", "Deleted profile '" .. tostring(name) .. "'.", 4)
	end
end

function Tools.Config.ProfileNames()
	local out = {}
	for name in pairs(Settings.Profiles or {}) do
		table.insert(out, name)
	end
	table.sort(out)
	if #out == 0 then
		return { "default" }
	end
	return out
end

-- Auto-save on change: cheap hash of the serialized payload every few seconds.
-- Defaults snapshot: taken once, before any UI binding or config load can change
-- a value, so "Reset All" restores the shipped defaults (not the loaded profile).
function Tools.Config.SnapshotDefaults()
	if Tools.Config.Defaults then
		return Tools.Config.Defaults
	end
	local copy = {}
	for key, value in pairs(Settings) do
		if type(value) ~= "table" then
			copy[key] = value
		end
	end
	Tools.Config.Defaults = copy
	return copy
end

function Tools.Config.ResetAll()
	local defaults = Tools.Config.Defaults or Tools.Config.SnapshotDefaults()
	local restored = 0
	for key, value in pairs(defaults) do
		if Settings[key] ~= nil then
			Settings[key] = value
			restored = restored + 1
		end
	end
	Settings.Profiles = {}
	Settings.Keybinds = {}
	Settings.Waypoints = {}
	Tools.Config.Save(true)
	Tools.Toast.Show("🗂️ Config", "Reset " .. tostring(restored) .. " settings to defaults - re-execute to rebuild the UI with them.", 7)
	return restored
end

function Tools.Config.Loop()
	while Alive() do
		if Settings.ConfigAutoSave then
			local encoded = Tools.Config.Serialize()
			if encoded and encoded ~= Tools.Config.Last then
				Tools.Config.Save(true)
			end
		end
		task.wait(5)
	end
end

--// ---- [29c.10] Keybinds
Tools.Keys = Tools.Keys or { Actions = {
	{ id = "Pause", label = "Pause / Resume all automation", dflt = "P" },
	{ id = "KillAura", label = "Kill Aura", dflt = "K" },
	{ id = "Fly", label = "Fly", dflt = "F" },
	{ id = "ESP", label = "Master ESP (all categories)", dflt = "E" },
	{ id = "Palette", label = "Command palette", dflt = "RightControl" },
	{ id = "Hover", label = "Hover engine", dflt = "H" },
	{ id = "Menu", label = "Show / hide the hub window", dflt = "RightShift" },
} }

function Tools.Keys.Bound(action)
	local binds = Settings.Keybinds or {}
	return binds[action] or nil
end

function Tools.Keys.Set(action, keyName)
	Settings.Keybinds = Settings.Keybinds or {}
	Settings.Keybinds[action] = tostring(keyName)
	Tools.Toast.Show("⌨️ Keybinds", tostring(action) .. " is now " .. tostring(keyName) .. ".", 4)
end

function Tools.Keys.Reset()
	Settings.Keybinds = {}
	Tools.Toast.Show("⌨️ Keybinds", "Keybinds reset to defaults.", 4)
end

function Tools.Keys.Run(action)
	if action == "Pause" then
		Settings.Paused = not Settings.Paused
		if Settings.Paused then
			pcall(StopTween)
		end
		Tools.Toast.Show("⏸ Pause", Settings.Paused and "All automation paused." or "Automation resumed.", 4)
	elseif action == "KillAura" then
		Settings.KillAura = not Settings.KillAura
		Tools.Toast.Show("💥 Kill Aura", Settings.KillAura and "ON" or "OFF", 3)
	elseif action == "Fly" then
		Settings.Fly = not Settings.Fly
		Tools.Toast.Show("🕊️ Fly", Settings.Fly and "ON" or "OFF", 3)
	elseif action == "ESP" then
		local on = not (Settings.PlayerESP or Settings.EnemyESP or Settings.FruitESP or Settings.ChestESP
			or Settings.IslandESP or Settings.SeaBeastESP or Settings.NPCEsp)
		Settings.PlayerESP, Settings.EnemyESP, Settings.FruitESP = on, on, on
		Settings.ChestESP, Settings.IslandESP, Settings.SeaBeastESP, Settings.NPCEsp = on, on, on, on
		Tools.Toast.Show("👁️ ESP", on and "All categories ON" or "All categories OFF", 3)
	elseif action == "Hover" then
		Settings.AutoHover = not Settings.AutoHover
		if not Settings.AutoHover then
			Tools.Hover.Disable()
		end
		Tools.Toast.Show("🛰️ Hover", Settings.AutoHover and "ON" or "OFF", 3)
	elseif action == "Palette" then
		Tools.Palette.Toggle()
	elseif action == "Menu" then
		-- keyboard escape hatch: the floating logo is the primary toggle, this is the backup
		pcall(UIFX.ToggleWindow)
	end
end

function Tools.Keys.Start()
	pcall(function()
		UserInputService.InputBegan:Connect(function(input, processed)
			if processed then
				return
			end
			local pressed = input.KeyCode
			if not pressed then
				return
			end
			-- Normalise once: executors expose KeyCode as an EnumItem, a string
			-- ("Enum.KeyCode.P") or a bare name. Compare full names, never substrings,
			-- so "P" can never fire for "LeftShift" and one press fires one action.
			local pressedName = string.upper(tostring(pressed))
			pressedName = string.gsub(pressedName, "^ENUM%.KEYCODE%.", "")
			pressedName = string.gsub(pressedName, "^KEYCODE%.", "")
			for _, action in ipairs(Tools.Keys.Actions) do
				local bound = Tools.Keys.Bound(action.id)
				local keyName = string.upper(tostring(bound or action.dflt or ""))
				if keyName ~= "" and pressedName == keyName then
					pcall(Tools.Keys.Run, action.id)
				end
			end
		end)
	end)
end

--// ---- [29c.11] Command palette
Tools.Palette = Tools.Palette or { Items = {}, Enabled = false }

function Tools.Palette.Install(win)
	if not win or Tools.Palette.Installed then
		return
	end
	local origMakeTab = win.MakeTab
	if type(origMakeTab) ~= "function" then
		return
	end
	win.MakeTab = function(self, config)
		local tab = origMakeTab(self, config)
		local title = (config and config.Name) or "?"
		if type(tab) ~= "table" then
			return tab
		end
		local function wrap(method, kind)
			local original = tab[method]
			if type(original) ~= "function" then
				return
			end
			tab[method] = function(_, options, ...)
				local element = original(tab, options, ...)
				if kind ~= "Section" and kind ~= "Paragraph" and type(options) == "table" and options.Name then
					table.insert(Tools.Palette.Items, {
						tab = title,
						kind = kind,
						name = options.Name,
						callback = options.Callback,
						value = options.Default,
					})
				end
				return element
			end
		end
		wrap("AddToggle", "Toggle")
		wrap("AddButton", "Button")
		wrap("AddSlider", "Slider")
		wrap("AddDropdown", "Dropdown")
		wrap("AddTextBox", "TextBox")
		return tab
	end
	Tools.Palette.Installed = true
	Tools.Log.Add("INFO", "Command palette installed")
end

function Tools.Palette.Find(query)
	query = string.lower(tostring(query or ""))
	local out = {}
	if query == "" then
		return out
	end
	for _, item in ipairs(Tools.Palette.Items) do
		if string.find(string.lower(item.name), query, 1, true) then
			table.insert(out, item)
		end
	end
	return out
end

function Tools.Palette.Run(query)
	local matches = Tools.Palette.Find(query)
	if #matches == 0 then
		Tools.Toast.Show("🔎 Palette", "No control matches '" .. tostring(query) .. "'.", 4)
		return false
	end
	local item = matches[1]
	if type(item.callback) ~= "function" then
		Tools.Toast.Show("🔎 Palette", item.name .. " (" .. item.tab .. ") has no direct action - open that tab.", 5)
		return false
	end
	pcall(function()
		if item.kind == "Toggle" then
			local nextValue = not (item.value == true)
			item.value = nextValue
			item.callback(nextValue)
		else
			item.callback()
		end
	end)
	Tools.Toast.Show("🔎 Palette", item.name .. " (" .. item.tab .. ")", 4)
	return true
end

function Tools.Palette.Toggle()
	Settings.PaletteOpen = not Settings.PaletteOpen
	Tools.Toast.Show("🔎 Palette", "Type a control name in Settings → 🔎 Command Palette, then Run.", 5)
end

-- Install here: this block runs after the window exists but BEFORE any tab is
-- created, which is the only window where the wrappers can see every control.
pcall(function()
	if Tools.Palette and Tools.Palette.Install then
		Tools.Palette.Install(Window)
	end
end)

--// [29d] FEATURE DETECTION: Tools.Scan (self-healing game surface) ------------
-- One walker owns every game name the hub depends on. Nothing downstream may
-- hardcode an instance name: features ask Tools.Scan for a kind, and if the kind
-- is empty the feature shows "detector offline - retry" instead of pretending to work.
--
--   Tools.Scan.Get(kind)        -> { {instance=…, name=…, class=…}, … }  (never nil)
--   Tools.Scan.First(kind)      -> instance or nil
--   Tools.Scan.Match(kind, txt) -> entries whose lower name contains txt
--   Tools.Scan.Online(kind)     -> true when the last walk found at least one
--   Tools.Scan.OnChange(kind,fn)  fires when a kind's membership changes
--   Tools.Scan.Refresh()        -> re-walk + re-classify (60 s loop, version watch)
--   Tools.Scan.Health()         -> { {kind=…, online=…, count=…}, … } for the UI

Tools.Scan = Tools.Scan or {
	Cache = {},
	Status = {},
	Subs = {},
	At = -999,
	Scans = 0,
	Version = nil,
	Nodes = 0,
	LastError = nil,
	Budget = 25000,
	Depth = 9,
}

-- Every keyword is a *pattern*, never an id. allow = must contain one of these,
-- deny = never match even if it contains an allow word.
Tools.Scan.Specs = {
	combatRemotes = {
		classes = { RemoteEvent = true, RemoteFunction = true },
		allow = { "attack", "hit", "damage", "swing", "combat", "melee", "slash", "strike" },
		deny = { "buy", "sell", "trade", "chat", "quest", "shop", "gift", "code", "group", "team", "store", "storage", "deposit" },
	},
	storeRemotes = {
		classes = { RemoteEvent = true, RemoteFunction = true },
		allow = { "store", "storage", "deposit", "inventory", "backpack", "putaway", "stash", "warehouse" },
		deny = { "team", "group", "chat" },
	},
	tradeRemotes = {
		classes = { RemoteEvent = true, RemoteFunction = true },
		allow = { "trade", "exchange", "offer" },
		deny = {},
	},
	shopRemotes = {
		classes = { RemoteEvent = true, RemoteFunction = true },
		allow = { "shop", "buy", "purchase", "stock", "storefront", "gacha", "roll" },
		deny = { "gift", "code" },
	},
	raidRemotes = {
		classes = { RemoteEvent = true, RemoteFunction = true },
		allow = { "raid", "chip", "dungeon", "wave" },
		deny = {},
	},
	-- generic net catch-all: lets GetRemote() find a remote whose name matches no keyword set
	remotes = {
		classes = { RemoteEvent = true, RemoteFunction = true, UnreliableRemoteEvent = true, BindableEvent = true },
		allow = {},
		-- the catch-all still refuses things no feature should ever fire
		deny = { "chat", "gift", "code", "group", "team", "admin", "command", "report", "kick", "ban" },
	},
	fishingPrompts = {
		classes = { ProximityPrompt = true, ClickDetector = true },
		allow = { "fish", "fishing", "rod", "cast", "reel", "bobber" },
		deny = {},
	},
	fruitModels = {
		classes = { Model = true, Tool = true, MeshPart = true, Part = true },
		allow = { "fruit" },
		deny = { "fruitshop", "fruitstore", "fruit dealer", "gacha" },
	},
	chests = {
		classes = { Model = true, MeshPart = true, Part = true },
		allow = { "chest", "crate", "treasure", "coffer", "lootbox" },
		deny = { "storage" },
	},
	islands = {
		classes = { Model = true, MeshPart = true, Part = true },
		allow = { "island", "location", "marker" },
		deny = { "boat", "ship" },
	},
	enemies = {
		classes = { Model = true },
		allow = { "enemy", "enemies", "mob", "monster", "boss", "bandit", "pirate", "marine", "beast", "elf", "cake" },
		deny = { "npc", "vendor", "questgiver" },
		humanoid = true,
	},
	npcs = {
		classes = { Model = true },
		allow = { "npc", "citizen", "vendor", "quest", "guide", "teacher", "blacksmith" },
		deny = {},
		humanoid = true,
	},
	boats = {
		classes = { Model = true, MeshPart = true, Part = true },
		allow = { "boat", "ship", "sail", "helm", "ferry", "dinghy" },
		deny = {},
	},
	shops = {
		classes = { Model = true, MeshPart = true, Part = true },
		allow = { "shop", "stall", "market", "vendor stand" },
		deny = {},
	},
	storageObjects = {
		classes = { Model = true, MeshPart = true, Part = true },
		allow = { "storage", "warehouse", "stash", "deposit", "locker" },
		deny = {},
	},
	events = {
		classes = { Model = true, MeshPart = true, Part = true, Folder = true },
		allow = { "kitsune", "meteor", "chalice", "mirage", "event", "moon", "seasonal", "santa", "halloween", "easter", "summer" },
		deny = {},
	},
	prompts = {
		classes = { ProximityPrompt = true, ClickDetector = true },
		allow = {},
		deny = {},
	},
}

Tools.Scan.Kinds = {}
for kind in pairs(Tools.Scan.Specs) do
	table.insert(Tools.Scan.Kinds, kind)
end
table.sort(Tools.Scan.Kinds)

function Tools.Scan.Get(kind)
	local list = Tools.Scan.Cache[kind]
	if type(list) ~= "table" then
		return {}
	end
	return list
end

function Tools.Scan.Online(kind)
	if Tools.Scan.Status[kind] == nil then
		return false
	end
	return Tools.Scan.Status[kind] == true and #Tools.Scan.Get(kind) > 0
end

function Tools.Scan.Count(kind)
	return #Tools.Scan.Get(kind)
end

function Tools.Scan.First(kind)
	local list = Tools.Scan.Get(kind)
	return list[1] and list[1].instance or nil
end

function Tools.Scan.Match(kind, needle)
	local out = {}
	needle = string.lower(tostring(needle or ""))
	if needle == "" then
		return Tools.Scan.Get(kind)
	end
	for _, entry in ipairs(Tools.Scan.Get(kind)) do
		if string.find(entry.lower, needle, 1, true) then
			table.insert(out, entry)
		end
	end
	return out
end

function Tools.Scan.OnChange(kind, fn)
	if type(fn) ~= "function" then
		return
	end
	Tools.Scan.Subs[kind] = Tools.Scan.Subs[kind] or {}
	table.insert(Tools.Scan.Subs[kind], fn)
end

-- Names can be "CombatAttackHit", "AttackHit_Remote" or "Remotes/Attack" - match on
-- the instance name only, lowercased, so a folder or a model's child cannot fake it.
function Tools.Scan.KeywordHit(lower, spec)
	for _, deny in ipairs(spec.deny or {}) do
		if string.find(lower, deny, 1, true) then
			return false
		end
	end
	local allow = spec.allow or {}
	if #allow == 0 then
		return true
	end
	for _, word in ipairs(allow) do
		if string.find(lower, word, 1, true) then
			return true
		end
	end
	return false
end

function Tools.Scan.ClassAllowed(instance, spec)
	local ok, className = pcall(function()
		return instance.ClassName
	end)
	if not ok or type(className) ~= "string" then
		return false
	end
	local classes = spec.classes
	if not classes then
		return false
	end
	if not classes[className] then
		return false
	end
	if spec.humanoid then
		local hasHumanoid = false
		pcall(function()
			hasHumanoid = instance:FindFirstChildOfClass("Humanoid") ~= nil
		end)
		if not hasHumanoid then
			return false
		end
	end
	return true
end

-- One bounded walk. Roots are containers only - never :GetDescendants() on the whole
-- game - and the node budget stops a pathological map from freezing a frame.
function Tools.Scan.Walk()
	local roots = {}
	local function addRoot(inst)
		if inst then
			table.insert(roots, inst)
		end
	end
	pcall(function()
		addRoot(workspace)
	end)
	pcall(function()
		addRoot(ReplicatedStorage)
	end)
	pcall(function()
		local lighting = game:GetService("Lighting")
		if lighting then
			addRoot(lighting)
		end
	end)

	local nodes = {}
	local budget = Tools.Scan.Budget or 25000
	local maxDepth = Tools.Scan.Depth or 9
	local visited = 0

	local function walk(inst, depth)
		if visited >= budget or depth > maxDepth then
			return
		end
		visited = visited + 1
		local okName, name = pcall(function()
			return inst.Name
		end)
		if not okName or type(name) ~= "string" then
			return
		end
		nodes[#nodes + 1] = { instance = inst, name = name, lower = string.lower(name) }
		local okChildren, children = pcall(function()
			return inst:GetChildren()
		end)
		if not okChildren or type(children) ~= "table" then
			return
		end
		for _, child in ipairs(children) do
			walk(child, depth + 1)
		end
	end

	for _, root in ipairs(roots) do
		walk(root, 0)
	end
	Tools.Scan.Nodes = visited
	return nodes
end

function Tools.Scan.Classify(nodes)
	local buckets = {}
	for _, kind in ipairs(Tools.Scan.Kinds) do
		buckets[kind] = {}
	end
	for _, node in ipairs(nodes) do
		for _, kind in ipairs(Tools.Scan.Kinds) do
			local spec = Tools.Scan.Specs[kind]
			if Tools.Scan.ClassAllowed(node.instance, spec) and Tools.Scan.KeywordHit(node.lower, spec) then
				table.insert(buckets[kind], {
					instance = node.instance,
					name = node.name,
					lower = node.lower,
				})
			end
		end
	end
	-- deterministic order: name, then class, so the UI and tests see a stable list
	for _, kind in ipairs(Tools.Scan.Kinds) do
		table.sort(buckets[kind], function(a, b)
			return a.lower < b.lower
		end)
	end
	return buckets
end

function Tools.Scan.Signature(list)
	local parts = {}
	for index, entry in ipairs(list) do
		if index > 40 then
			break
		end
		parts[index] = entry.lower
	end
	return table.concat(parts, "|")
end

function Tools.Scan.Refresh(reason)
	local ok, err = pcall(function()
		local nodes = Tools.Scan.Walk()
		local buckets = Tools.Scan.Classify(nodes)
		local changed = {}
		for _, kind in ipairs(Tools.Scan.Kinds) do
			local before = Tools.Scan.Cache[kind] or {}
			local after = buckets[kind] or {}
			local wasOnline = Tools.Scan.Status[kind]
			local isOnline = #after > 0
			if Tools.Scan.Signature(before) ~= Tools.Scan.Signature(after) then
				table.insert(changed, kind)
			end
			Tools.Scan.Cache[kind] = after
			Tools.Scan.Status[kind] = isOnline
			if wasOnline ~= isOnline then
				Tools.Log.Add(isOnline and "INFO" or "WARN", "Detector " .. kind .. (isOnline and " online (" .. tostring(#after) .. ")" or " OFFLINE"))
			end
		end
		Tools.Scan.At = tick()
		Tools.Scan.Scans = Tools.Scan.Scans + 1
		Tools.Scan.Version = Tools.Scan.VersionStamp()
		for _, kind in ipairs(changed) do
			for _, fn in ipairs(Tools.Scan.Subs[kind] or {}) do
				pcall(fn, Tools.Scan.Get(kind))
			end
		end
		if #changed > 0 then
			Tools.Log.Add("DEBUG", "Scan refresh (" .. tostring(reason or "loop") .. "): " .. table.concat(changed, ", ") .. " · " .. tostring(Tools.Scan.Nodes) .. " nodes")
		end
		-- the facade + state caches are only valid between walks
		if Tools.Scan.Invalidate then
			Tools.Scan.Invalidate()
		end
		if Tools.Scan.InvalidateState then
			Tools.Scan.InvalidateState()
		end
		if Tools.Scan.DispatchEvents then
			Tools.Scan.DispatchEvents()
		end
	end)
	if not ok then
		Tools.Scan.LastError = tostring(err)
		Tools.Log.Add("ERROR", "Scan failed: " .. tostring(err))
		return false
	end
	return true
end

function Tools.Scan.VersionStamp()
	local stamp = nil
	pcall(function()
		stamp = tostring(game.PlaceVersion or "") .. ":" .. tostring(game.GameId or "") .. ":" .. tostring(game.JobId or "")
	end)
	return stamp
end

function Tools.Scan.Age()
	return math.max(0, tick() - (Tools.Scan.At or 0))
end

function Tools.Scan.Health()
	local out = {}
	for _, kind in ipairs(Tools.Scan.Kinds) do
		table.insert(out, {
			kind = kind,
			online = Tools.Scan.Online(kind),
			count = Tools.Scan.Count(kind),
		})
	end
	return out
end

function Tools.Scan.Summary()
	local on, off = 0, 0
	for _, kind in ipairs(Tools.Scan.Kinds) do
		if Tools.Scan.Online(kind) then
			on = on + 1
		else
			off = off + 1
		end
	end
	return on, off
end

function Tools.Scan.Text()
	local lines = {}
	for _, kind in ipairs(Tools.Scan.Kinds) do
		table.insert(lines, (Tools.Scan.Online(kind) and "✔ " or "✖ ") .. kind .. " (" .. tostring(Tools.Scan.Count(kind)) .. ")")
	end
	table.insert(lines, "last walk: " .. tostring(math.floor(Tools.Scan.Age())) .. "s ago · " .. tostring(Tools.Scan.Nodes) .. " nodes")
	return table.concat(lines, "\n")
end

-- The 60 s loop. Re-walks on a timer, on a game-version change, and right after the
-- character respawns (folders are rebuilt on death/teleport in Blox Fruits).
function Tools.Scan.Loop()
	-- Deliberately does NOT exit on death: folders are rebuilt on respawn, so the
	-- detector must survive the character being gone and re-walk the moment it is back.
	local lastCharacter = nil
	while Alive() do
		pcall(function()
			local interval = Tools.Num(Settings.ScanInterval, 60)
			local character = GetCharacter()
			local characterChanged = character ~= nil and character ~= lastCharacter
			if character then
				lastCharacter = character
			end
			local versionChanged = Tools.Scan.VersionStamp() ~= Tools.Scan.Version
			local reason = nil
			if Tools.Scan.Scans == 0 then
				reason = "boot"
			elseif versionChanged then
				reason = "version"
			elseif characterChanged then
				reason = "respawn"
			elseif Tools.Scan.Age() >= interval then
				reason = "timer"
			end
			if reason then
				Tools.Scan.Refresh(reason)
			end
		end)
		task.wait(2)
	end
end

-- Push the detector state into the Settings paragraph (1 Hz, via the hub refresh loop).
function Tools.Scan.StatusText()
	local on, off = Tools.Scan.Summary()
	local head = "Detector: " .. tostring(on) .. " online · " .. tostring(off) .. " offline"
	if off > 0 then
		local missing = {}
		for _, kind in ipairs(Tools.Scan.Kinds) do
			if not Tools.Scan.Online(kind) then
				table.insert(missing, kind)
			end
		end
		head = head .. " (" .. table.concat(missing, ", ") .. ")"
	end
	return head .. "\n" .. Tools.Scan.Text()
end

--// [19a] SCAN FACADE (v3.1.0 spec)
-- The five public lookups every tab is allowed to use:
--   Tools.Scan.GetRemote(nameOrPattern)  -> RemoteEvent/RemoteFunction/Unreliable instance or nil
--   Tools.Scan.GetModel(pattern)         -> detected model/part/folder instance or nil
--   Tools.Scan.WatchEvent(pattern, cb)   -> cb(instance) once per newly discovered match
--   Tools.Scan.GetStock()                -> { { name, lower, source }, … } or nil
--   Tools.Scan.GetLightingState()        -> { ClockTime, Brightness, Night, FullMoon, … } or nil
-- Contract: every producer runs inside pcall; a failure caches nil for the TTL and never throws.
-- Every answer is cached for Tools.Scan.LookTTL (1 s); the underlying walk refreshes every 60 s.
Tools.Scan.Look = {}
Tools.Scan.LookTTL = 1
-- Live-client fix (v3.11.1): every GetRemote miss used to trigger a full 25k-node rescan. The 1 Hz
-- status text and the feature loops ask for remote names that simply do not exist on a given
-- profile, so the client rescanned non-stop and the UI froze right after boot. A miss now costs
-- nothing for MissTTL seconds, and misses may trigger at most one rescan per MissCooldown seconds.
Tools.Scan.MissCache = {}
Tools.Scan.MissTTL = 10
Tools.Scan.MissRefreshAt = 0
Tools.Scan.MissCooldown = 5
Tools.Scan.MissCount = 0
Tools.Scan.MissRefreshCount = 0
Tools.Scan.Events = {}
Tools.Scan.RemoteKinds = { "combatRemotes", "shopRemotes", "storeRemotes", "tradeRemotes", "raidRemotes", "remotes" }
Tools.Scan.ModelKinds = { "fruitModels", "storageObjects", "chests", "boats", "shops", "npcs", "enemies", "islands", "events" }
Tools.Scan.EventKinds = { "events", "prompts", "fishingPrompts", "combatRemotes", "shopRemotes", "tradeRemotes", "raidRemotes" }

function Tools.Scan.Invalidate()
	Tools.Scan.Look = {}
	Tools.Scan.MissCache = {}
	Tools.Scan.MissRefreshAt = 0
end

function Tools.Scan.Cached(key, producer)
	local now = tick()
	local hit = Tools.Scan.Look[key]
	if hit and (now - (hit.at or 0)) < (Tools.Scan.LookTTL or 1) then
		return hit.value
	end
	local ok, value = pcall(producer)
	if not ok then
		Tools.Scan.LastError = tostring(value)
		value = nil
	end
	Tools.Scan.Look[key] = { at = now, value = value }
	return value
end

-- Shared matcher: plain substring on the lowercased instance name (never a Lua pattern, so a
-- tab cannot accidentally match half the game with a stray "-").
function Tools.Scan.PatternHit(entry, pattern)
	if not entry then
		return false
	end
	local want = tostring(pattern or "")
	if want == "" then
		return true
	end
	return string.find(tostring(entry.lower or ""), string.lower(want), 1, true) ~= nil
end

function Tools.Scan.FindByKinds(kinds, pattern)
	local best = nil
	for _, kind in ipairs(kinds) do
		for _, entry in ipairs(Tools.Scan.Get(kind)) do
			if Tools.Scan.PatternHit(entry, pattern) then
				-- an exact name always beats a substring match further down the list
				if string.lower(tostring(pattern or "")) == tostring(entry.lower) then
					return entry.instance, kind
				end
				if best == nil and entry.instance then
					best = entry.instance
				end
			end
		end
	end
	return best, nil
end

function Tools.Scan.GetRemote(nameOrPattern, timeoutSeconds)
	if nameOrPattern == nil then
		return nil -- nil is a programming error, not a request for "anything"
	end
	local found = Tools.Scan.Cached("remote:" .. tostring(nameOrPattern), function()
		return Tools.Scan.FindByKinds(Tools.Scan.RemoteKinds, nameOrPattern)
	end)
	if found ~= nil then
		Tools.Scan.MissCache[tostring(nameOrPattern)] = nil
		return found
	end
	local now = tick()
	local missedAt = Tools.Scan.MissCache[tostring(nameOrPattern)]
	if missedAt ~= nil and (now - missedAt) < (Tools.Scan.MissTTL or 10) then
		return nil -- recently confirmed absent: never rescan for it again
	end
	Tools.Scan.MissCount = (Tools.Scan.MissCount or 0) + 1
	-- budgeted miss refresh: at most one rescan per cooldown, shared by every caller
	if (now - (Tools.Scan.MissRefreshAt or 0)) >= (Tools.Scan.MissCooldown or 5) then
		Tools.Scan.MissRefreshAt = now
		Tools.Scan.MissRefreshCount = (Tools.Scan.MissRefreshCount or 0) + 1
		Tools.Scan.Refresh("remote miss")
		found = Tools.Scan.FindByKinds(Tools.Scan.RemoteKinds, nameOrPattern)
		if found ~= nil then
			Tools.Scan.MissCache[tostring(nameOrPattern)] = nil
			return found
		end
	end
	Tools.Scan.MissCache[tostring(nameOrPattern)] = now
	local waitFor = tonumber(timeoutSeconds)
	if waitFor and waitFor > 0 then
		local deadline = tick() + math.min(waitFor, 2)
		while tick() < deadline do
			-- a caller outside a coroutine (console / test harness) cannot yield: stop waiting
			if not pcall(task.wait, 0.1) then
				return nil
			end
			found = Tools.Scan.FindByKinds(Tools.Scan.RemoteKinds, nameOrPattern)
			if found ~= nil then
				Tools.Scan.MissCache[tostring(nameOrPattern)] = nil
				return found
			end
		end
	end
	return nil
end

function Tools.Scan.GetModel(pattern, parent)
	if pattern == nil then
		return nil
	end
	if parent ~= nil then
		-- scoped read: walk only that container, same matcher semantics, same nil-on-failure rule
		return Tools.Scan.StateCached("model:" .. tostring(pattern) .. "@" .. tostring(parent.Name), 1, function()
			local want = string.lower(tostring(pattern))
			local found = nil
			for _, child in ipairs(parent:GetChildren()) do
				local lower = string.lower(tostring(child.Name or ""))
				if want == "" or string.find(lower, want, 1, true) then
					found = child
					if lower == want then
						return child
					end
				end
			end
			return found
		end)
	end
	return Tools.Scan.Cached("model:" .. tostring(pattern), function()
		return Tools.Scan.FindByKinds(Tools.Scan.ModelKinds, pattern)
	end)
end

function Tools.Scan.EventMatches(pattern)
	local out = {}
	for _, kind in ipairs(Tools.Scan.EventKinds) do
		for _, entry in ipairs(Tools.Scan.Get(kind)) do
			if Tools.Scan.PatternHit(entry, pattern) and entry.instance then
				table.insert(out, entry.instance)
			end
		end
	end
	return out
end

-- WatchEvent(pattern, cb): cb(instance) fires once per newly discovered match — immediately for
-- anything already cached, then on every refresh that brings a new match. Never fires twice for
-- the same instance unless that instance was destroyed and a new one took its place.
function Tools.Scan.WatchEvent(pattern, cb)
	if type(cb) ~= "function" then
		return nil
	end
	local key = string.lower(tostring(pattern or ""))
	local slot = Tools.Scan.Events[key]
	if not slot then
		slot = { pattern = key, subs = {} }
		Tools.Scan.Events[key] = slot
	end
	-- per-subscriber memory: a late subscriber still gets everything currently discovered,
	-- while an early one is never told about the same instance twice
	local sub = { fn = cb, seen = {}, connected = true }
	table.insert(slot.subs, sub)
	pcall(function()
		for _, inst in ipairs(Tools.Scan.EventMatches(key)) do
			if not sub.seen[inst] then
				sub.seen[inst] = true
				pcall(cb, inst)
			end
		end
	end)
	-- disconnect handle: watcher:Disconnect() or Tools.Scan.UnwatchEvent(pattern, cb)
	local handle = { fn = cb, pattern = key, connected = true }
	function handle:Disconnect()
		if not self.connected then
			return false
		end
		self.connected = false
		return Tools.Scan.UnwatchEvent(self.pattern, self.fn)
	end
	return handle
end

function Tools.Scan.UnwatchEvent(pattern, cb)
	local key = string.lower(tostring(pattern or ""))
	local slot = Tools.Scan.Events[key]
	if not slot or not slot.subs then
		return false
	end
	for i, sub in ipairs(slot.subs) do
		if sub.fn == cb then
			sub.connected = false
			table.remove(slot.subs, i)
			return true
		end
	end
	return false
end

-- Called at the tail of every refresh: dispatch newly seen matches, forget destroyed ones.
function Tools.Scan.DispatchEvents()
	for _, slot in pairs(Tools.Scan.Events) do
		local matches = Tools.Scan.EventMatches(slot.pattern)
		for _, sub in ipairs(slot.subs or {}) do
			for _, inst in ipairs(matches) do
				if not sub.seen[inst] then
					sub.seen[inst] = true
					pcall(sub.fn, inst)
				end
			end
			local stale = {}
			for inst in pairs(sub.seen) do
				local alive = false
				pcall(function()
					alive = inst.Parent ~= nil
				end)
				if not alive then
					table.insert(stale, inst)
				end
			end
			for _, inst in ipairs(stale) do
				sub.seen[inst] = nil
			end
		end
	end
end

-- Rarity words live in one place so stock, sniper and events agree on them.
Tools.Scan.RarityWords = {
	{ name = "Mythical", rank = 3, words = { "dragon", "leopard", "kitsune", "dough", "mammoth", "gas", "t-rex", "trex", "yeti", "spirit", "venom", "control", "shadow", "gravity", "blizzard", "portal" } },
	{ name = "Legendary", rank = 2, words = { "buddha", "rumble", "phoenix", "sound", "spider", "love", "creation", "pain", "quake", "magma", "light", "ice", "dark", "barrier", "revive", "diamond", "chop", "spring", "door" } },
	{ name = "Rare", rank = 1, words = { "rubber", "bomb", "spike", "flame", "falcon", "sand", "smoke", "blade", "ghost" } },
}

function Tools.Scan.RarityOf(name)
	local lower = string.lower(tostring(name or ""))
	for _, tier in ipairs(Tools.Scan.RarityWords) do
		for _, word in ipairs(tier.words) do
			if string.find(lower, word, 1, true) then
				return tier.name, tier.rank
			end
		end
	end
	return "Common", 0
end

-- Stock read: the dealer's own GUI if one is open, otherwise the dealer/shop names the detector
-- found in the world. Names only — ranking (tier/price) is the calling tab's job.
Tools.Scan.StockKeys = { "shop", "store", "dealer", "stock", "buy", "fruit" }

function Tools.Scan.GetStock()
	return Tools.Scan.Cached("stock", function()
		local out, seen = {}, {}
		local function numeric(text)
			local raw = tostring(text or "")
			local clean = string.gsub(raw, "[^%d%.,]", "")
			clean = string.gsub(clean, ",", "")
			local n = tonumber(clean)
			if not n then
				return nil
			end
			local lower = string.lower(raw)
			if string.find(lower, "m", 1, true) then
				n = n * 1000000
			elseif string.find(lower, "k", 1, true) then
				n = n * 1000
			end
			return math.floor(n)
		end
		local function consider(text, source, priceText)
			local name = tostring(text or "")
			name = string.gsub(name, "%s+", " ")
			name = string.gsub(name, "^%s+", "")
			name = string.gsub(name, "%s+$", "")
			if name == "" or #name > 48 then
				return
			end
			local key = string.lower(name)
			if seen[key] then
				return
			end
			seen[key] = true
			local rarity = Tools.Scan.RarityOf(name)
			local price = numeric(priceText)
			if price == nil then
				price = numeric(string.match(name, "%b()"))
			end
			table.insert(out, { name = name, lower = key, source = source, rarity = rarity, price = price })
		end
		local player = Players and Players.LocalPlayer
		pcall(function()
			local gui = player and player:FindFirstChild("PlayerGui")
			if not gui then
				return
			end
			local function shopish(name)
				local lower = string.lower(tostring(name or ""))
				for _, word in ipairs(Tools.Scan.StockKeys) do
					if string.find(lower, word, 1, true) then
						return true
					end
				end
				return false
			end
			local nodes = 0
			local function harvest(container, depth)
				for _, child in ipairs(container:GetChildren()) do
					nodes = nodes + 1
					if nodes > 3000 then
						return
					end
					if child:IsA("TextLabel") then
						local text = nil
						pcall(function()
							text = child.Text
						end)
						if text and tostring(text) ~= "" then
							consider(text, "gui")
						end
					elseif depth < 4 and (child:IsA("Frame") or child:IsA("ScrollingFrame") or child:IsA("TextButton") or child:IsA("ImageButton") or child:IsA("CanvasGroup")) then
						harvest(child, depth + 1)
					end
				end
			end
			local roots, prefixed = {}, 0
			for _, child in ipairs(gui:GetChildren()) do
				local isGui = false
				pcall(function()
					isGui = child:IsA("ScreenGui") or child:IsA("BillboardGui") or child:IsA("SurfaceGui") or child:IsA("Folder")
				end)
				if isGui then
					table.insert(roots, child)
					if shopish(child.Name) then
						prefixed = prefixed + 1
					end
				end
			end
			-- Prefer containers that name themselves shop/store/dealer/stock; only fall back to
			-- "every container" when the game gives us nothing to go on.
			for _, root in ipairs(roots) do
				if prefixed == 0 or shopish(root.Name) then
					harvest(root, 0)
				end
			end
		end)
		for _, kind in ipairs({ "shops", "npcs" }) do
			for _, entry in ipairs(Tools.Scan.Get(kind)) do
				consider(entry.name, "world")
			end
		end
		return out
	end)
end

-- Lighting state: clock/brightness for event windows (Full Moon, night-only spawns) plus any
-- child of Lighting that names a moon. Purely read; nothing is written back.
function Tools.Scan.GetLightingState()
	return Tools.Scan.Cached("lighting", function()
		local state = { ClockTime = nil, Brightness = nil, FogEnd = nil, Sky = nil, MoonObject = nil, Night = false, FullMoon = false }
		local clock = nil
		pcall(function()
			clock = tonumber(Lighting.ClockTime)
			state.ClockTime = clock
		end)
		pcall(function()
			state.Brightness = tonumber(Lighting.Brightness)
		end)
		pcall(function()
			state.FogEnd = tonumber(Lighting.FogEnd)
		end)
		pcall(function()
			local sky = Lighting:FindFirstChildOfClass("Sky")
			state.Sky = sky and sky.Name or nil
		end)
		pcall(function()
			for _, child in ipairs(Lighting:GetChildren()) do
				local lower = string.lower(tostring(child.Name or ""))
				if string.find(lower, "moon", 1, true) then
					state.MoonObject = child.Name
				end
			end
		end)
		if clock then
			state.Night = clock >= 18 or clock < 6
		end
		state.FullMoon = (state.MoonObject ~= nil)
		return state
	end)
end

--// [19d] SCAN STATE GETTERS (final spec)
-- Every getter below is pcall-guarded, cached for its own TTL, and returns nil when it cannot read
-- anything at all — nil is the "detector offline" signal a tab must show, never a silent no-op.
-- Nothing here writes to the game: these are read-only observations.
Tools.Scan.State = { At = {}, Value = {} }

function Tools.Scan.StateCached(key, ttl, producer)
	local now = tick()
	local at = Tools.Scan.State.At[key]
	if at and (now - at) < (ttl or 1) then
		return Tools.Scan.State.Value[key]
	end
	local ok, value = pcall(producer)
	if not ok then
		Tools.Scan.LastError = tostring(value)
		value = nil
	end
	Tools.Scan.State.At[key] = now
	Tools.Scan.State.Value[key] = value
	return value
end

function Tools.Scan.InvalidateState()
	Tools.Scan.State.At = {}
	Tools.Scan.State.Value = {}
end

function Tools.Scan.LocalCharacter()
	local char = nil
	pcall(function()
		char = Players.LocalPlayer and Players.LocalPlayer.Character or nil
	end)
	return char
end

function Tools.Scan.RootPart()
	local char = Tools.Scan.LocalCharacter()
	local root = nil
	pcall(function()
		root = char and (char:FindFirstChild("HumanoidRootPart") or char.PrimaryPart) or nil
	end)
	return root
end

function Tools.Scan.InstanceDistance(inst)
	local root = Tools.Scan.RootPart()
	if not root then
		return nil
	end
	local pos = nil
	pcall(function()
		if inst:IsA("BasePart") then
			pos = inst.Position
		else
			local part = inst:FindFirstChild("HumanoidRootPart") or inst.PrimaryPart or inst:FindFirstChildWhichIsA("BasePart", true)
			if not part then
				-- Prompts and click detectors hang off a part: walk up until something has a Position.
				local cursor = inst.Parent
				local guard = 0
				while cursor and guard < 4 and not part do
					guard = guard + 1
					if cursor.Position then
						part = cursor
					end
					cursor = cursor.Parent
				end
			end
			pos = part and part.Position or nil
		end
	end)
	if not pos then
		return nil
	end
	return (pos - root.Position).Magnitude
end

-- Inventory: Backpack + equipped tools, 5 s cache.
function Tools.Scan.GetInventory()
	return Tools.Scan.StateCached("inventory", 5, function()
		local player = Players.LocalPlayer
		if not player then
			return nil
		end
		local out, seen = {}, {}
		local function addTool(tool, equipped)
			local name = nil
			pcall(function()
				name = tostring(tool.Name)
			end)
			if not name or name == "" then
				return
			end
			local key = string.lower(name)
			if seen[key] then
				return
			end
			seen[key] = true
			table.insert(out, { name = name, lower = key, kind = "tool", equipped = equipped and true or false, instance = tool })
		end
		local backpack = nil
		pcall(function()
			backpack = player:FindFirstChild("Backpack")
		end)
		if backpack then
			local list = nil
			pcall(function()
				list = backpack:GetChildren()
			end)
			for _, tool in ipairs(list or {}) do
				addTool(tool, false)
			end
		end
		local char = Tools.Scan.LocalCharacter()
		if char then
			local list = nil
			pcall(function()
				list = char:GetChildren()
			end)
			for _, tool in ipairs(list or {}) do
				local isTool = false
				pcall(function()
					isTool = tool:IsA("Tool")
				end)
				if isTool then
					addTool(tool, true)
				end
			end
		end
		table.sort(out, function(a, b)
			return a.lower < b.lower
		end)
		return out
	end)
end

-- Mastery: from tool attributes when the game exposes them, else nil (unknown, not zero).
function Tools.Scan.GetMastery(toolOrFruit)
	if toolOrFruit == nil then
		return nil
	end
	local want = string.lower(tostring(toolOrFruit))
	return Tools.Scan.StateCached("mastery:" .. want, 5, function()
		local match = nil
		for _, item in ipairs(Tools.Scan.GetInventory() or {}) do
			if item.lower == want or string.find(item.lower, want, 1, true) then
				match = item
				break
			end
		end
		if not match or not match.instance then
			return nil
		end
		local value = nil
		for _, attr in ipairs({ "Mastery", "MasteryLevel", "MasteryLevelCurrent", "MasteryPoints", "Exp", "Level" }) do
			pcall(function()
				local v = match.instance:GetAttribute(attr)
				if value == nil and type(v) == "number" then
					value = v
				end
			end)
			if value ~= nil then
				break
			end
		end
		return value
	end)
end

-- Quest: parsed from the quest tracker the game renders (a client cannot read the controller).
function Tools.Scan.GetQuestState()
	return Tools.Scan.StateCached("quest", 2, function()
		local player = Players.LocalPlayer
		local gui = nil
		pcall(function()
			gui = player and player:FindFirstChild("PlayerGui") or nil
		end)
		if not gui then
			return nil
		end
		local state = { hasQuest = false, questName = nil, mobName = nil, current = 0, required = 0, npcName = nil }
		local nodes = 0
		local function consider(text)
			local line = tostring(text or "")
			local cur, req = string.match(line, "(%d+)%s*/%s*(%d+)")
			if not cur then
				return
			end
			local mob = string.match(line, "[Dd]efeat%s+([%w%s'%-]-)%s*%d+%s*/")
			local npc = string.match(line, "[Ff]rom%s+([%w%s'%-]-)%s*$")
			state.hasQuest = true
			state.current = tonumber(cur) or 0
			state.required = tonumber(req) or 0
			state.questName = line
			state.mobName = mob and string.gsub(mob, "%s+$", "") or state.mobName
			state.npcName = npc and string.gsub(npc, "^%s+", "") or state.npcName
		end
		pcall(function()
			local function walk(container, depth)
				for _, child in ipairs(container:GetChildren()) do
					nodes = nodes + 1
					if nodes > 2000 then
						return
					end
					if child:IsA("TextLabel") then
						local text = nil
						pcall(function()
							text = child.Text
						end)
						if text and tostring(text) ~= "" then
							consider(text)
						end
					elseif depth < 5 and (child:IsA("Frame") or child:IsA("ScrollingFrame") or child:IsA("TextButton") or child:IsA("CanvasGroup") or child:IsA("ScreenGui") or child:IsA("BillboardGui") or child:IsA("SurfaceGui") or child:IsA("Folder")) then
						walk(child, depth + 1)
					end
				end
			end
			walk(gui, 0)
		end)
		if not state.hasQuest then
			return nil
		end
		return state
	end)
end

-- Raid: raid-ish model present, boss-name enemies present, chips counted from the inventory.
function Tools.Scan.GetRaidState()
	return Tools.Scan.StateCached("raid", 2, function()
		local raidModel = nil
		for _, kind in ipairs({ "events", "islands" }) do
			for _, entry in ipairs(Tools.Scan.Get(kind)) do
				if string.find(entry.lower, "raid", 1, true) or string.find(entry.lower, "dungeon", 1, true) then
					raidModel = entry.instance
				end
			end
		end
		local boss = false
		for _, entry in ipairs(Tools.Scan.Get("enemies")) do
			if string.find(entry.lower, "boss", 1, true) or string.find(entry.lower, "law", 1, true) or string.find(entry.lower, "pirate king", 1, true) then
				boss = true
			end
		end
		local chips = 0
		for _, item in ipairs(Tools.Scan.GetInventory() or {}) do
			if string.find(item.lower, "chip", 1, true) or string.find(item.lower, "fragment", 1, true) then
				chips = chips + 1
			end
		end
		return {
			inRaid = raidModel ~= nil,
			raidType = raidModel and tostring(raidModel.Name) or nil,
			wavesCleared = 0,
			bossSpawned = boss,
			canEnter = Tools.Scan.Online("raidRemotes"),
			chipCount = chips,
		}
	end)
end

-- Boat: nearest detected boat, its humanoid HP, and whether someone is sitting in it.
function Tools.Scan.GetBoatState()
	return Tools.Scan.StateCached("boat", 1, function()
		local best, bestDist = nil, math.huge
		for _, entry in ipairs(Tools.Scan.Get("boats")) do
			local dist = Tools.Scan.InstanceDistance(entry.instance)
			if dist and dist < bestDist then
				best, bestDist = entry, dist
			end
		end
		local seat = false
		pcall(function()
			local char = Tools.Scan.LocalCharacter()
			local hum = char and char:FindFirstChildOfClass("Humanoid")
			seat = (hum and hum.Sit) and true or false
		end)
		if not best then
			return { hasBoat = false, hp = nil, maxHp = nil, position = nil, seatOccupied = seat, distance = nil }
		end
		local hp, maxHp, pos = nil, nil, nil
		pcall(function()
			local hum = best.instance:FindFirstChildOfClass("Humanoid")
			if hum then
				hp, maxHp = hum.Health, hum.MaxHealth
			end
			local part = best.instance.PrimaryPart or best.instance:FindFirstChildWhichIsA("BasePart", true)
			pos = part and part.Position or nil
		end)
		return { hasBoat = true, name = best.name, hp = hp, maxHp = maxHp, position = pos, seatOccupied = seat, distance = bestDist }
	end)
end

-- Fishing: rod in inventory, prompt availability, and whatever the fishing UI shows.
function Tools.Scan.GetFishingState()
	return Tools.Scan.StateCached("fishing", 0.5, function()
		local rod = nil
		for _, item in ipairs(Tools.Scan.GetInventory() or {}) do
			if string.find(item.lower, "rod", 1, true) then
				rod = item
				break
			end
		end
		local state = {
			hasRod = rod ~= nil,
			rod = rod and rod.name or nil,
			castState = Tools.Scan.Online("fishingPrompts") and "prompt" or "unknown",
			biteActive = false,
			minigameActive = false,
			minigameTarget = nil,
		}
		local player = Players.LocalPlayer
		local gui = nil
		pcall(function()
			gui = player and player:FindFirstChild("PlayerGui") or nil
		end)
		if gui then
			local nodes = 0
			pcall(function()
				local function walk(container, depth)
					for _, child in ipairs(container:GetChildren()) do
						nodes = nodes + 1
						if nodes > 1500 then
							return
						end
						local lower = string.lower(tostring(child.Name or ""))
						if string.find(lower, "bite", 1, true) then
							state.biteActive = true
						end
						if string.find(lower, "minigame", 1, true) or string.find(lower, "fishbar", 1, true) then
							state.minigameActive = true
						end
						if depth < 4 and (child:IsA("Frame") or child:IsA("ScrollingFrame") or child:IsA("TextButton") or child:IsA("ScreenGui") or child:IsA("BillboardGui") or child:IsA("SurfaceGui") or child:IsA("Folder")) then
							walk(child, depth + 1)
						end
					end
				end
				walk(gui, 0)
			end)
		end
		return state
	end)
end

-- Trade: a trade-shaped GUI counts as an incoming request; labels fill in the offers.
function Tools.Scan.GetTradeState()
	return Tools.Scan.StateCached("trade", 1, function()
		local player = Players.LocalPlayer
		local gui = nil
		pcall(function()
			gui = player and player:FindFirstChild("PlayerGui") or nil
		end)
		local state = { incomingRequest = false, sender = nil, offered = {}, requested = {}, myOffer = {} }
		if gui then
			local nodes = 0
			pcall(function()
				local function walk(container, depth)
					for _, child in ipairs(container:GetChildren()) do
						nodes = nodes + 1
						if nodes > 1500 then
							return
						end
						local lower = string.lower(tostring(child.Name or ""))
						if string.find(lower, "trade", 1, true) or string.find(lower, "exchange", 1, true) then
							if child:IsA("ScreenGui") or child:IsA("Frame") then
								state.incomingRequest = true
							end
						end
						if child:IsA("TextLabel") then
							local text = nil
							pcall(function()
								text = tostring(child.Text)
							end)
							local who = text and string.match(text, "[Ff]rom%s+([%w_]+)")
							if who then
								state.sender = who
							end
						end
						if depth < 4 and (child:IsA("Frame") or child:IsA("ScrollingFrame") or child:IsA("TextButton") or child:IsA("ScreenGui") or child:IsA("BillboardGui") or child:IsA("SurfaceGui") or child:IsA("Folder")) then
							walk(child, depth + 1)
						end
					end
				end
				walk(gui, 0)
			end)
			-- The two offer panels: item names only, bounded, so the trading tab can weigh a deal instead of
			-- guessing. A panel is found by its name (offer/give/have vs want/request/receive).
			pcall(function()
				local function collect(container, bucket, budget)
					local count = 0
					local function visit(node, depth)
						if count >= budget or depth > 4 then
							return
						end
						for _, child in ipairs(node:GetChildren()) do
							if child:IsA("TextLabel") then
								local text = nil
								pcall(function()
									text = tostring(child.Text or "")
								end)
								if text and #text > 0 and #text <= 40 then
									local l = string.lower(text)
									if not (string.find(l, "accept", 1, true) or string.find(l, "decline", 1, true)
										or string.find(l, "trade", 1, true) or string.find(l, "value", 1, true)) then
										bucket[#bucket + 1] = text
										count = count + 1
									end
								end
							elseif child:IsA("Frame") or child:IsA("ScrollingFrame") or child:IsA("Folder") then
								visit(child, depth + 1)
							end
						end
					end
					visit(container, 0)
				end
				local function panels(node, depth)
					if depth > 3 then
						return
					end
					for _, child in ipairs(node:GetChildren()) do
						local l = string.lower(tostring(child.Name or ""))
						if string.find(l, "offer", 1, true) or string.find(l, "give", 1, true)
							or string.find(l, "have", 1, true) or string.find(l, "mytrade", 1, true) then
							collect(child, state.offered, 8)
						elseif string.find(l, "want", 1, true) or string.find(l, "request", 1, true)
							or string.find(l, "receive", 1, true) or string.find(l, "theirtrade", 1, true) then
							collect(child, state.requested, 8)
						elseif not child:IsA("TextLabel") then
							panels(child, depth + 1)
						end
					end
				end
				panels(gui, 0)
			end)
		end
		return state
	end)
end

-- Storage: nearest detected storage object inside reach, plus the discovered store remote.
function Tools.Scan.GetStorageState()
	return Tools.Scan.StateCached("storage", 2, function()
		local best, bestDist = nil, math.huge
		for _, entry in ipairs(Tools.Scan.Get("storageObjects")) do
			local dist = Tools.Scan.InstanceDistance(entry.instance)
			if dist and dist < bestDist then
				best, bestDist = entry, dist
			end
		end
		local reach = Tools.Num(Settings.StorageReach, 60)
		local near = best ~= nil and bestDist <= math.max(10, reach)
		return {
			nearStorage = near,
			storageType = best and best.name or nil,
			distance = bestDist,
			storageRemote = Tools.Scan.GetRemote("store") or Tools.Scan.GetRemote("storage") or (Tools.Scan.Get("storeRemotes")[1] and Tools.Scan.Get("storeRemotes")[1].instance or nil),
		}
	end)
end

-- Events: one table with every flag the World Events tab and its tests need.
function Tools.Scan.GetEventState()
	return Tools.Scan.StateCached("events", 2, function()
		local state = { kitsuneIsland = false, fullMoon = false, meteor = false, chalice = false, mirage = false, sharkAnchor = false }
		local best = nil
		for _, entry in ipairs(Tools.Scan.Get("events")) do
			if string.find(entry.lower, "kitsune", 1, true) or string.find(entry.lower, "shrine", 1, true) then
				state.kitsuneIsland = true
			end
			if string.find(entry.lower, "meteor", 1, true) then
				state.meteor = true
			end
			if string.find(entry.lower, "chalice", 1, true) then
				state.chalice = true
			end
			if string.find(entry.lower, "mirage", 1, true) then
				state.mirage = true
			end
			if string.find(entry.lower, "shark", 1, true) or string.find(entry.lower, "anchor", 1, true) then
				state.sharkAnchor = true
			end
			if best == nil then
				best = entry
			end
		end
		local lit = Tools.Scan.GetLightingState()
		state.fullMoon = (type(lit) == "table" and lit.FullMoon) and true or false
		state.moonObject = type(lit) == "table" and lit.MoonObject or nil
		state.clockTime = type(lit) == "table" and lit.ClockTime or nil
		state.any = state.kitsuneIsland or state.fullMoon or state.meteor or state.chalice or state.mirage or state.sharkAnchor
		return state
	end)
end

--// [19b] FRUIT SNIPER (v3.2.0)
-- Every remote / model / prompt name comes from Tools.Scan. Nothing here is hardcoded,
-- and when the detector has no fruit spawns the sniper states it and stays put.
Tools.Sniper = Tools.Sniper or {}
Tools.Sniper.Sniped = 0
Tools.Sniper.Skipped = 0
Tools.Sniper.Last = "idle"
Tools.Sniper.LastAt = 0
Tools.Sniper.LastSnatch = -999
Tools.Sniper.Armed = false
Tools.Sniper.Stock = {}
Tools.Sniper.StockAt = 0
Tools.Sniper.StockSource = "none"
Tools.Sniper.ScanAt = 0
-- Priority table: game knowledge, not instance names. A rename of the *model* does not
-- matter, only the fruit word inside it, so this survives updates.
Tools.Sniper.Tiers = {
	{ Name = "Mythical", Rank = 3, Words = { "dragon", "leopard", "kitsune", "dough", "mammoth", "gas", "t-rex", "trex", "yeti", "spirit", "venom", "control", "shadow", "gravity", "blizzard", "portal" } },
	{ Name = "Legendary", Rank = 2, Words = { "buddha", "rumble", "phoenix", "sound", "spider", "love", "creation", "pain", "quake", "magma", "light", "ice", "dark", "barrier", "revive", "diamond", "chop", "spring", "door" } },
	{ Name = "Rare", Rank = 1, Words = { "rubber", "bomb", "spike", "flame", "falcon", "sand", "smoke", "blade", "ghost" } },
}

function Tools.Sniper.TierOf(name)
	local lower = string.lower(tostring(name or ""))
	if lower == "" then
		return "Common", 0
	end
	for _, tier in ipairs(Tools.Sniper.Tiers) do
		for _, word in ipairs(tier.Words) do
			if string.find(lower, word, 1, true) then
				return tier.Name, tier.Rank
			end
		end
	end
	return "Common", 0
end

-- Rank floor from the "Minimum tier" dropdown (Any = 0).
function Tools.Sniper.Floor()
	local want = tostring((Settings and Settings.SnipeTier) or "Any")
	if want == "Any" or want == "" then
		return 0
	end
	for _, tier in ipairs(Tools.Sniper.Tiers) do
		if tier.Name == want then
			return tier.Rank
		end
	end
	return 0
end

-- Tools.Scan returns descriptor records ({ instance, name, lower }); features only ever
-- need the instance, so unwrap in one place.
function Tools.Sniper.Instance(entry)
	if type(entry) == "table" then
		return entry.instance
	end
	return entry
end

function Tools.Sniper.DetectorUp(kind)
	if not (Tools.Scan and Tools.Scan.Online) then
		return false
	end
	return Tools.Scan.Online(kind) == true
end

-- Spawns the detector knows about, filtered by range + tier, best first.
function Tools.Sniper.Candidates()
	local out = {}
	if not (Tools.Scan and Tools.Scan.Get) then
		return out
	end
	local hrp = GetRoot()
	if not hrp then
		return out
	end
	local range = Tools.Num(Settings.SnipeRange, 1000)
	local floor = Tools.Sniper.Floor()
	for _, entry in ipairs(Tools.Scan.Get("fruitModels")) do
		local model = Tools.Sniper.Instance(entry)
		local part = nil
		pcall(function()
			part = ModelPart(model)
		end)
		if model and part then
			local dist = (part.Position - hrp.Position).Magnitude
			if dist <= range then
				local tier, rank = Tools.Sniper.TierOf(model.Name)
				if rank >= floor then
					table.insert(out, { Model = model, Part = part, Dist = dist, Tier = tier, Rank = rank, Name = tostring(model.Name) })
				end
			end
		end
	end
	table.sort(out, function(a, b)
		if a.Rank ~= b.Rank then
			return a.Rank > b.Rank
		end
		return a.Dist < b.Dist
	end)
	return out
end

-- Dealer stock is *read*, never assumed: TextLabels inside PlayerGui that name a fruit
-- (with a real tier) plus dealer model names the detector found in the world.
function Tools.Sniper.StockScan()
	local found, seen = {}, {}
	local raw = nil
	pcall(function()
		raw = Tools.Scan.GetStock()
	end)
	local fromGui = false
	if type(raw) == "table" then
		for _, entry in ipairs(raw) do
			local tier, rank = Tools.Sniper.TierOf(entry.name)
			if rank > 0 then
				local key = tostring(entry.lower or string.lower(tostring(entry.name)))
				if not seen[key] then
					seen[key] = true
					table.insert(found, { Name = entry.name, Tier = tier, Rank = rank, Source = entry.source, Price = entry.price, Rarity = entry.rarity })
					if entry.source == "gui" then
						fromGui = true
					end
				end
			end
		end
	end
	table.sort(found, function(a, b)
		if a.Rank ~= b.Rank then
			return a.Rank > b.Rank
		end
		return a.Name < b.Name
	end)
	Tools.Sniper.Stock = found
	Tools.Sniper.StockAt = tick()
	if #found == 0 then
		Tools.Sniper.StockSource = "none"
	else
		Tools.Sniper.StockSource = fromGui and "dealer gui" or "world"
	end
	return found
end

-- Button path: the stock read has a 1 s cache, so force a fresh read when the user asks.
function Tools.Sniper.RefreshStock()
	if Tools.Scan and Tools.Scan.Invalidate then
		Tools.Scan.Invalidate()
	end
	return Tools.Sniper.StockScan()
end

function Tools.Sniper.ListText()
	if not Tools.Sniper.DetectorUp("fruitModels") then
		return "detector offline — retry (no fruit models discovered yet; 🔄 Rescan Spawns)"
	end
	local list = Tools.Sniper.Candidates()
	if #list == 0 then
		return string.format("No spawn within %dm (tier ≥ %s). Detector is online — just nothing on the ground.", math.floor(Tools.Num(Settings.SnipeRange, 1000)), tostring(Settings.SnipeTier or "Any"))
	end
	local lines = {}
	for i, item in ipairs(list) do
		if i > 6 then
			table.insert(lines, "… " .. tostring(#list - 6) .. " more")
			break
		end
		local dot = "⚪"
		if item.Rank >= 3 then
			dot = "🔴"
		elseif item.Rank == 2 then
			dot = "🟠"
		elseif item.Rank == 1 then
			dot = "🟡"
		end
		table.insert(lines, string.format("%s %s · %dm · %s", dot, item.Name, math.floor(item.Dist), item.Tier))
	end
	return table.concat(lines, "\n")
end

function Tools.Sniper.StockText()
	if #Tools.Sniper.Stock == 0 then
		if not Tools.Sniper.DetectorUp("shops") then
			return "detector offline — retry (no dealer/shop model discovered yet; 🔄 Refresh Stock)"
		end
		return "No stock visible. Open the Fruit Dealer's shop in game, then press 🔄 Refresh Stock."
	end
	local lines = { "Stock (" .. tostring(Tools.Sniper.StockSource) .. ") · refreshed " .. tostring(math.floor(tick() - Tools.Sniper.StockAt)) .. "s ago" }
	for i, item in ipairs(Tools.Sniper.Stock) do
		if i > 8 then
			table.insert(lines, "… " .. tostring(#Tools.Sniper.Stock - 8) .. " more")
			break
		end
		table.insert(lines, string.format("• %s — %s", item.Name, item.Tier))
	end
	return table.concat(lines, "\n")
end

function Tools.Sniper.StatusText()
	local detector = Tools.Sniper.DetectorUp("fruitModels") and "online" or "offline"
	local state = "off"
	if Settings.AutoSnipe then
		state = Tools.Sniper.Armed and "armed" or "waiting"
	end
	return string.format("Sniper: %s · detector %s · sniped %d · skipped %d\nLast: %s", state, detector, Tools.Sniper.Sniped, Tools.Sniper.Skipped, tostring(Tools.Sniper.Last))
end

-- One snipe: walk to the best spawn and fire whatever prompt/clickable it carries.
function Tools.Sniper.Snatch()
	local list = Tools.Sniper.Candidates()
	if #list == 0 then
		Tools.Sniper.Skipped = Tools.Sniper.Skipped + 1
		Tools.Sniper.Last = "nothing in range"
		return false
	end
	local target = list[1]
	Tools.Sniper.LastSnatch = tick()
	SetStatus("🍒 Sniper: " .. target.Name)
	local reached = false
	pcall(function()
		reached = GoToModel(target.Model)
	end)
	if not reached then
		IgnoredUntil[target.Model] = tick() + 10
		Tools.Sniper.Last = "could not reach " .. target.Name
		return false
	end
	pcall(FirePrompts, target.Model)
	task.wait(0.35)
	pcall(FirePrompts, target.Model)
	IgnoredUntil[target.Model] = tick() + 15
	Tools.Sniper.Sniped = Tools.Sniper.Sniped + 1
	Tools.Sniper.Last = string.format("sniped %s (%s)", target.Name, target.Tier)
	return true
end

-- Dealer leg: only walks + opens the prompt. The purchase click itself is NOT sent,
-- because the arguments of a shop remote cannot be discovered — it stays manual.
function Tools.Sniper.Dealer()
	if not Tools.Sniper.DetectorUp("shops") then
		Tools.Sniper.Last = "detector offline — retry (shops)"
		return false
	end
	local floor = Tools.Sniper.Floor()
	local want = nil
	for _, item in ipairs(Tools.Sniper.Stock) do
		if item.Rank >= floor then
			want = item
			break
		end
	end
	if not want then
		Tools.Sniper.Last = "no stock at or above " .. tostring(Settings.SnipeTier or "Any")
		return false
	end
	local hrp = GetRoot()
	if not hrp then
		return false
	end
	local best, bestDist = nil, math.huge
	for _, entry in ipairs(Tools.Scan.Get("shops")) do
		local shop = Tools.Sniper.Instance(entry)
		local part = nil
		pcall(function()
			part = ModelPart(shop)
		end)
		if shop and part then
			local dist = (part.Position - hrp.Position).Magnitude
			if dist < bestDist then
				best, bestDist = shop, dist
			end
		end
	end
	if not best then
		Tools.Sniper.Last = "no dealer model found"
		return false
	end
	local reached = false
	pcall(function()
		reached = GoToModel(best)
	end)
	if reached then
		pcall(FirePrompts, best)
		Tools.Sniper.Last = "dealer opened for " .. want.Name
		SetStatus("🏪 Sniper: dealer → " .. want.Name)
		return true
	end
	Tools.Sniper.Last = "could not reach the dealer"
	return false
end

--// Purchase leg. The remote's NAME is discovered through Tools.Scan; its arguments are not, so
-- the payload is explicit (dropdown), pcall'd, rate-limited, and the result is VERIFIED against a
-- fresh stock read instead of assumed.
Tools.Sniper.BuyAt = -999
Tools.Sniper.Buys = 0
Tools.Sniper.LastBuy = "—"

function Tools.Sniper.Payload(remote, name)
	local mode = tostring(Settings.SnipeBuyPayload or "Name")
	if string.find(mode, "Invoke", 1, true) then
		return remote:InvokeServer(name)
	elseif string.find(mode, "1", 1, true) then
		return remote:FireServer(name, 1)
	end
	return remote:FireServer(name)
end

function Tools.Sniper.BuyText()
	return string.format("Buy: %s · payload %s · bought %d · last: %s", Settings.SnipeBuy and "armed" or "off", tostring(Settings.SnipeBuyPayload or "Name"), Tools.Sniper.Buys, tostring(Tools.Sniper.LastBuy))
end

-- Best stock entry at or above the tier floor (nil when nothing qualifies).
function Tools.Sniper.BuyTarget()
	local floor = Tools.Sniper.Floor()
	for _, item in ipairs(Tools.Sniper.Stock) do
		if item.Rank >= floor then
			return item
		end
	end
	return nil
end

-- Pattern first ("buy", "shop"), then any detected shop remote — the kind already encodes the
-- meaning, so a remote named "PurchaseFruitStock" still works. nil when nothing was discovered.
function Tools.Sniper.ShopRemote()
	local remote = nil
	pcall(function()
		remote = Tools.Scan.GetRemote("buy") or Tools.Scan.GetRemote("shop")
		if not remote then
			local list = Tools.Scan.Get("shopRemotes")
			if list[1] then
				remote = list[1].instance
			end
		end
	end)
	return remote
end

function Tools.Sniper.Buy(name)
	if not name or tostring(name) == "" then
		Tools.Sniper.LastBuy = "no stock entry selected"
		return false
	end
	if not Tools.Sniper.DetectorUp("shopRemotes") then
		Tools.Sniper.LastBuy = "detector offline — retry (shopRemotes)"
		return false
	end
	local gap = Tools.Num(Settings.SnipeBuyCooldown, 5)
	if tick() - (Tools.Sniper.BuyAt or 0) < gap then
		Tools.Sniper.LastBuy = string.format("cooling down (%.1fs left)", gap - (tick() - Tools.Sniper.BuyAt))
		return false
	end
	local remote = Tools.Sniper.ShopRemote()
	if not remote then
		Tools.Sniper.LastBuy = "detector offline — retry (no shop remote discovered)"
		return false
	end
	Tools.Sniper.BuyAt = tick()
	-- snapshot before: the entry must be gone from a fresh read for the buy to count
	if Tools.Scan.Invalidate then
		Tools.Scan.Invalidate()
	end
	Tools.Sniper.StockScan()
	local ok, err = pcall(Tools.Sniper.Payload, remote, name)
	if not ok then
		Tools.Sniper.LastBuy = "remote error: " .. tostring(err)
		return false
	end
	task.wait(0.6)
	if Tools.Scan.Invalidate then
		Tools.Scan.Invalidate()
	end
	local after = Tools.Sniper.StockScan()
	local stillThere = false
	for _, item in ipairs(after) do
		if string.lower(tostring(item.Name)) == string.lower(tostring(name)) then
			stillThere = true
		end
	end
	if not stillThere then
		Tools.Sniper.Buys = Tools.Sniper.Buys + 1
		Tools.Sniper.LastBuy = string.format("bought %s via %s", tostring(name), tostring(remote.Name))
		SetStatus("🛒 Sniper: bought " .. tostring(name))
		return true
	end
	Tools.Sniper.LastBuy = string.format("%s via %s → stock unchanged (payload may differ on this build)", tostring(name), tostring(remote.Name))
	return false
end

function Tools.Sniper.Step()
	if Settings.Paused then
		Tools.Sniper.Armed = false
		return
	end
	if not (Tools.Scan and Tools.Scan.Online) then
		Tools.Sniper.Last = "detector offline — retry"
		Tools.Sniper.LastBuy = "detector offline — retry"
		return
	end
	-- Buy leg: independent of sniping on purpose — buying stock should not need Auto Snipe.
	if Settings.SnipeBuy then
		if Tools.Sniper.DetectorUp("shopRemotes") then
			if tick() - (Tools.Sniper.StockAt or 0) > 5 then
				pcall(Tools.Sniper.StockScan)
			end
			local target = Tools.Sniper.BuyTarget()
			if target then
				pcall(Tools.Sniper.Buy, target.Name)
			end
		else
			Tools.Sniper.LastBuy = "detector offline — retry (shopRemotes)"
		end
	end
	if not Settings.AutoSnipe then
		Tools.Sniper.Armed = false
		return
	end
	Tools.Sniper.Armed = true
	if not Tools.Sniper.DetectorUp("fruitModels") then
		Tools.Sniper.Last = "detector offline — retry (fruitModels)"
		-- ask for a fresh walk, but never more than once every 10 s
		if Tools.Scan.Age and Tools.Scan.Age() > 10 then
			Tools.Scan.Refresh("sniper")
		end
		return
	end
	if tick() - (Tools.Sniper.StockAt or 0) > 5 then
		pcall(Tools.Sniper.StockScan)
	end
	if tick() - (Tools.Sniper.LastSnatch or 0) < Tools.Num(Settings.SnipeCooldown, 3) then
		return
	end
	Tools.Sniper.Snatch()
	if Settings.SnipeDealer then
		pcall(Tools.Sniper.Dealer)
	end
end

function Tools.Sniper.Loop()
	while Alive() do
		local ok, err = pcall(Tools.Sniper.Step)
		if not ok then
			Tools.Sniper.Last = "error: " .. tostring(err)
		end
		task.wait(0.5)
	end
end

--// [29b] EVENT ENGINES: Christmas, Leviathan, Smart Guard
-- Everything here hangs off the `Tools` table (see note at [13]) so the file

Tools.Christmas = Tools.Christmas or {}
Tools.Leviathan = Tools.Leviathan or {}
Tools.Guard = Tools.Guard or {}
Tools.Hooks = Tools.Hooks or {}
Tools.NoticeAt = Tools.NoticeAt or {}
Tools.Cooldowns = Tools.Cooldowns or {}

--// ---- shared utilities
-- One notice per key per `seconds`: a failed lookup can never spam the screen.
function Tools.Notice(key, text, seconds, duration)
	local now = tick()
	local last = Tools.NoticeAt[key]
	if last and now - last < (seconds or 30) then
		return false
	end
	Tools.NoticeAt[key] = now
	SetStatus(text)
	Notify("Walver Hub", text, duration or 4)
	return true
end

-- "Am I allowed to do this again yet?" One shared cooldown table so prompts and
-- dialogs are not spammed (a spammy prompt looks bot-like and can re-open UI).
function Tools.Ready(key, seconds)
	local at = Tools.Cooldowns[key] or 0
	if tick() < at then
		return false
	end
	Tools.Cooldowns[key] = tick() + (seconds or 3)
	return true
end

-- Human pause: a random gap around `base` so timings never look timer-driven.
function Tools.Pause(base, spread)
	task.wait(math.max(0, (base or 0.2) + math.random() * (spread or 0)))
end

-- Saved configs can come back as strings, so every numeric setting is parsed
-- once instead of blowing up inside arithmetic later.
function Tools.Num(value, fallback)
	local number = tonumber(value)
	if number == nil then
		return fallback
	end
	return number
end

-- Does `name` contain any of the (lowercase) keywords?
function Tools.Has(name, keywords)
	if type(keywords) ~= "table" then
		return false
	end
	local lower = string.lower(tostring(name or ""))
	for _, word in ipairs(keywords) do
		if word ~= "" and string.find(lower, word, 1, true) then
			return true
		end
	end
	return false
end

-- Bounded nearest-object search.
-- opts: maxDepth (5), maxNodes (5000), maxDist (3000), containers (table).
-- Returns instance, part.
function Tools.FindNearest(keywords, opts)
	opts = opts or {}
	local hrp = GetRoot()
	if not hrp or type(keywords) ~= "table" or #keywords == 0 then
		return nil, nil
	end
	local maxNodes = opts.maxNodes or 5000
	local maxDepth = opts.maxDepth or 5
	local best, bestPart, bestDist = nil, nil, opts.maxDist or 3000
	local nodes = 0

	local function partOf(inst)
		if inst:IsA("BasePart") then
			return inst
		end
		return inst:FindFirstChild("HumanoidRootPart")
			or inst.PrimaryPart
			or inst:FindFirstChildWhichIsA("BasePart", false)
	end

	local function walk(inst, depth)
		if nodes >= maxNodes then
			return
		end
		nodes = nodes + 1
		if inst ~= workspace and Tools.Has(inst.Name, keywords) then
			local part = partOf(inst)
			if part then
				local dist = (part.Position - hrp.Position).Magnitude
				if dist < bestDist then
					best, bestPart, bestDist = inst, part, dist
				end
			end
		end
		if depth >= maxDepth then
			return
		end
		for _, child in ipairs(inst:GetChildren()) do
			if nodes >= maxNodes then
				return
			end
			if child:IsA("Model") or child:IsA("Folder") or child:IsA("BasePart") then
				walk(child, depth + 1)
			end
		end
	end

	local containers = opts.containers
	if not containers then
		containers = { workspace }
		for _, name in ipairs({ "Map", "SeaBeasts", "Enemies", "ChestModels", "NPCs", "_WorldOrigin" }) do
			local child = workspace:FindFirstChild(name)
			if child then
				table.insert(containers, child)
			end
		end
	end
	for _, container in ipairs(containers) do
		if container then
			walk(container, 0)
		end
	end
	return best, bestPart
end

-- Fire a ProximityPrompt / ClickDetector without needing a real mouse.
function Tools.Interact(inst)
	if not inst or not inst.Parent then
		return false
	end
	local prompt = nil
	pcall(function()
		prompt = inst:IsA("ProximityPrompt") and inst or inst:FindFirstChildWhichIsA("ProximityPrompt", true)
	end)
	if prompt and prompt.Enabled then
		local ok = pcall(function()
			if fireproximityprompt then
				fireproximityprompt(prompt)
			else
				prompt:InputHoldBegin()
				task.wait(math.max(prompt.HoldDuration or 0, 0.1))
				prompt:InputHoldEnd()
			end
		end)
		if ok then
			return true
		end
	end
	local click = nil
	pcall(function()
		click = inst:FindFirstChildWhichIsA("ClickDetector", true)
	end)
	if click then
		local ok = pcall(function()
			if fireclickdetector then
				fireclickdetector(click)
			end
		end)
		if ok then
			return true
		end
	end
	return false
end

-- Click a GUI button whose text (or child label) contains one of the keywords.
function Tools.GuiClick(keywords)
	if type(keywords) ~= "table" or #keywords == 0 then
		return false
	end
	local gui = Player:FindFirstChildOfClass("PlayerGui")
	if not gui then
		return false
	end
	local clicked = false
	pcall(function()
		for _, inst in ipairs(gui:GetDescendants()) do
			if clicked then
				return
			end
			if inst:IsA("GuiButton") and inst.Visible then
				local label = ""
				if inst:IsA("TextButton") then
					label = inst.Text or ""
				end
				if label == "" and inst:FindFirstChildOfClass("TextLabel") then
					label = inst:FindFirstChildOfClass("TextLabel").Text or ""
				end
				label = string.lower(tostring(label))
				if label ~= "" and Tools.Has(label, keywords) then
					clicked = true
					if firesignal then
						firesignal(inst.MouseButton1Click)
					else
						inst.MouseButton1Click:Fire()
					end
				end
			end
		end
	end)
	return clicked
end

function Tools.FindTool(keywords)
	local char = GetCharacter()
	local backpack = Player:FindFirstChild("Backpack")
	for _, container in ipairs({ char, backpack }) do
		if container then
			for _, tool in ipairs(container:GetChildren()) do
				if tool:IsA("Tool") and Tools.Has(tool.Name, keywords) then
					return tool
				end
			end
		end
	end
	return nil
end

function Tools.Equip(tool)
	local char = GetCharacter()
	local hum = GetHumanoid(char)
	if not char or not hum or hum.Health <= 0 or not tool then
		return false
	end
	if tool.Parent == char then
		return true
	end
	local ok = pcall(function()
		hum:EquipTool(tool)
	end)
	return ok and tool.Parent == char
end

-- Shared fight helper: hover over ONE object and attack it until it dies, goes
-- away, or the time limit is reached. Returns true when it was killed/removed.
function Tools.Engage(inst, part, label, height, limit, stillWanted)
	if not inst or not inst.Parent then
		return false
	end
	height = Tools.Num(height, 16)
	limit = Tools.Num(limit, 120)
	local started = tick()
	local lastMove = 0
	while Alive() and not Escaping do
		-- Turning the toggle off must stop the fight immediately, not 90s later.
		if stillWanted and not stillWanted() then
			return false
		end
		if not inst.Parent then
			return true
		end
		local hum = inst:FindFirstChildOfClass("Humanoid")
		if hum and hum.Health <= 0 then
			return true
		end
		local root = (part and part.Parent) and part
			or inst:FindFirstChild("HumanoidRootPart")
			or inst.PrimaryPart
			or inst:FindFirstChildWhichIsA("BasePart", true)
		if not root then
			return false
		end
		local myRoot = GetRoot()
		local myHum = GetHumanoid()
		if not myRoot or not myHum or myHum.Health <= 0 then
			return false
		end
		if tick() - started > limit then
			IgnoredUntil[inst] = tick() + 45
			SetStatus("⏭️ " .. tostring(label) .. " took too long - skipping")
			return false
		end
		local dist = (root.Position - myRoot.Position).Magnitude
		if dist > height + 25 and tick() - lastMove > 4 then
			lastMove = tick()
			SetStatus("✈️ Moving to " .. tostring(label))
			TweenTo(root.Position + Vector3.new(0, height, 0), Settings.TweenSpeed, 15)
		else
			local jitter = Vector3.zero
			if Settings.HumanizeAttacks then
				jitter = Vector3.new(math.random(-2, 2), math.random(-1, 1), math.random(-2, 2))
			end
			SetAnchor(CFrame.lookAt(root.Position + Vector3.new(0, height, 0) + jitter, root.Position))
			if tick() - lastEquipTry > 2 then
				lastEquipTry = tick()
				EquipSelected()
			end
			if Settings.AutoClick then
				AttackOnce(root.Position)
			end
			UseSkills()
			SetStatus("⚔️ Fighting: " .. tostring(label))
		end
		task.wait(GetAttackDelay())
	end
	return false
end

-- Event loops must not fight the main farm loop (or each other) for the same
-- character. `Tools.Hooks.Busy` is wired up in the start section because the
-- farm mode helpers are declared after this block.
function Tools.FarmConflict(tag)
	local busy = false
	if Tools.Hooks.Busy then
		busy = Tools.Hooks.Busy(tag) == true
	elseif Tools.Hooks.Farming then
		busy = Tools.Hooks.Farming() == true
	end
	if busy then
		Tools.Notice(tag .. "_busy", "⚠️ Another farm/event mode is ON - turn it off so " .. tag .. " can run.", 45, 5)
		task.wait(2)
		return true
	end
	return false
end

--// ---- CHRISTMAS EVENT (Update 31)
-- North Pole exists in every sea during the event:
--   First Sea  : beside Frozen Village
--   Second Sea : near Cursed Ship
--   Third Sea  : the Candy Cane island in Sea of Treats
-- The island is found through the game's own Locations folder, so it works in
-- every sea without hardcoded coordinates.

Tools.Christmas.Marked = nil
Tools.Christmas.PoleCache = { at = 0, pos = nil }
Tools.Christmas.PoleNames = { "north pole", "northpole", "christmas" }
Tools.Christmas.BoxNames = { "gift box", "giftbox", "gift_box", "present box", "crate", "lootbox" }

function Tools.Christmas.Candy()
	local value = GetDataValue("Candy")
	if value == nil then
		value = GetDataValue("Candies")
	end
	if value == nil then
		pcall(function()
			value = Player:GetAttribute("Candy")
		end)
	end
	return value
end

function Tools.Christmas.PolePos()
	if Tools.Christmas.Marked then
		return Tools.Christmas.Marked
	end
	local cache = Tools.Christmas.PoleCache
	if cache.pos and tick() - cache.at < 20 then
		return cache.pos
	end
	local pos = nil
	pcall(function()
		for _, name in ipairs(GetLocationNames()) do
			if Tools.Has(name, Tools.Christmas.PoleNames) then
				pos = GetLocationPos(name)
				if pos then
					break
				end
			end
		end
	end)
	if not pos then
		local ok, _, part = pcall(function()
			return Tools.FindNearest(Tools.Christmas.PoleNames, { maxDepth = 2, maxNodes = 1200, maxDist = 20000 })
		end)
		if ok then
			pos = part and part.Position or nil
		end
	end
	cache.at, cache.pos = tick(), pos
	return pos
end

function Tools.Christmas.GoToPole()
	local pos = Tools.Christmas.PolePos()
	if not pos then
		return false
	end
	local root = GetRoot()
	if not root then
		return false
	end
	-- Island-level check only: the shops, chimney houses and gift boxes sit
	-- 50-250 studs apart, so the individual steps do the precise approach and
	-- the route never ping-pongs back to the tree.
	if (root.Position - pos).Magnitude > 300 then
		SetStatus("🎄 Flying to the North Pole...")
		Tools.Safe.Go(pos + Vector3.new(0, 25, 0))
	end
	return true
end

function Tools.Christmas.Active()
	return Settings.ChristmasMaster == true
end

-- Present on the tree circle: walk into it, talk to it if it has a prompt.
function Tools.Christmas.StepPresents()
	local inst, part = Tools.FindNearest({ "present", "holiday gift" }, { maxDepth = 4, maxDist = 800, maxNodes = 4500 })
	if not inst or not part then
		return false
	end
	local boxNames = Tools.Parse(Settings.ChristmasBoxNames)
	for _, extra in ipairs(Tools.Christmas.BoxNames) do
		table.insert(boxNames, extra)
	end
	if Tools.Has(inst.Name, boxNames) then
		return false -- a breakable box, handled by StepBoxes
	end
	local root = GetRoot()
	if not root then
		return false
	end
	if (part.Position - root.Position).Magnitude > 12 then
		SetStatus("🎁 Moving to a present...")
		Tools.Safe.Go(part.Position + Vector3.new(0, 5, 0), { noSkyHop = true })
		return true
	end
	SetAnchor(CFrame.lookAt(part.Position + Vector3.new(0, 5, 0), part.Position))
	-- One interaction attempt every 3 s: the circle prompt should not be spammed.
	if tick() >= (Tools.Christmas.NextPresentAt or 0) then
		Tools.Christmas.NextPresentAt = tick() + 3
		if Tools.Interact(inst) then
			Tools.Notice("xmas_present", "🎁 Present collected!", 20, 4)
		end
	end
	task.wait(0.4)
	return true
end

-- Candy / Ornament / Stocking drops: just walk over them.
function Tools.Christmas.StepPickups()
	local inst, part = Tools.FindNearest({ "ornament", "stocking", "candy" }, { maxDepth = 4, maxDist = 600, maxNodes = 4500 })
	if not inst or not part then
		return false
	end
	if inst:FindFirstChildOfClass("Humanoid") then
		return false -- that's a mob, not a drop
	end
	local world = workspace:FindFirstChild("_WorldOrigin")
	if world and inst:IsDescendantOf(world) then
		return false -- a map decoration (Candy Cane island part), not a drop
	end
	if inst:IsA("Model") and #inst:GetDescendants() > 6 then
		return false -- a decoration model, not a pickup
	end
	if (IgnoredUntil[inst] or 0) > tick() then
		return false
	end
	local root = GetRoot()
	if not root then
		return false
	end
	if (part.Position - root.Position).Magnitude > 6 then
		SetStatus("🍬 Collecting " .. tostring(inst.Name) .. "...")
		TweenTo(part.Position + Vector3.new(0, 3, 0), Settings.TweenSpeed, 15)
	else
		SetAnchor(CFrame.new(part.Position + Vector3.new(0, 3, 0)))
	end
	Tools.Interact(inst)
	task.wait(0.3)
	return true
end

-- Elves, Krampus and thieves: everything with a Humanoid whose name matches.
function Tools.Christmas.FightMob(keywords, limit)
	local folder = GetEnemiesFolder()
	local root = GetRoot()
	if folder and root then
		local best, bestPart, bestDist = nil, nil, 1200
		for _, model in ipairs(folder:GetChildren()) do
			if Usable(model) and Tools.Has(model.Name, keywords) then
				local part = EnemyRoot(model)
				if part then
					local dist = (part.Position - root.Position).Magnitude
					if dist < bestDist then
						best, bestPart, bestDist = model, part, dist
					end
				end
			end
		end
		if best then
			Tools.Engage(best, bestPart, best.Name, math.max(10, Settings.ChristmasHeight), limit, Tools.Christmas.Active)
			return true
		end
	end
	local inst, part = Tools.FindNearest(keywords, { maxDepth = 4, maxDist = 900, maxNodes = 4000 })
	if inst and part and inst:FindFirstChildOfClass("Humanoid") and (IgnoredUntil[inst] or 0) <= tick() then
		Tools.Engage(inst, part, inst.Name, math.max(10, Settings.ChristmasHeight), limit, Tools.Christmas.Active)
		return true
	end
	return false
end

function Tools.Christmas.StepElves()
	local names = Tools.Parse(Settings.ChristmasElfNames)
	if #names == 0 then
		names = { "elf" }
	end
	return Tools.Christmas.FightMob(names, 90)
end

function Tools.Christmas.StepKrampus()
	return Tools.Christmas.FightMob({ "krampus" }, 240)
end

-- Breakable gift boxes / crates around the island.
function Tools.Christmas.StepBoxes()
	local names = Tools.Parse(Settings.ChristmasBoxNames)
	if #names == 0 then
		names = Tools.Christmas.BoxNames
	end
	local inst, part = Tools.FindNearest(names, { maxDepth = 5, maxDist = 600, maxNodes = 5000 })
	if not inst or not part then
		return false
	end
	if (IgnoredUntil[inst] or 0) > tick() then
		return false -- this box already timed out; let the route move on
	end
	Tools.Engage(inst, part, "Gift box", math.max(8, Settings.ChristmasHeight), 45, Tools.Christmas.Active)
	return true
end

-- Chimney route: hover over the chimney, then drop into it.
function Tools.Christmas.StepChimneys()
	local inst, part = Tools.FindNearest({ "chimney" }, { maxDepth = 5, maxDist = 600, maxNodes = 5000 })
	if not inst or not part then
		return false
	end
	SetStatus("🏠 Chimney route")
	Tools.Safe.Go(part.Position + Vector3.new(0, 30, 0), { noSkyHop = true })
	SetAnchor(CFrame.new(part.Position + Vector3.new(0, 4, 0)))
	if Tools.Ready("xmas_chimney", 4) then
		Tools.Interact(inst)
	end
	task.wait(1)
	return true
end

-- Candy shops (Magic Elf / Greedy Elf / Santa Claws). Off by default: it spends.
function Tools.Christmas.WantedShopItems()
	local wanted = {}
	if Settings.ChristmasShopExp then
		table.insert(wanted, "2x exp")
	end
	if Settings.ChristmasShopFragments then
		table.insert(wanted, "fragment")
	end
	if Settings.ChristmasShopHats then
		table.insert(wanted, "elf hat")
		table.insert(wanted, "santa hat")
		table.insert(wanted, "sleigh")
	end
	return wanted
end

function Tools.Christmas.StepShops()
	local wanted = Tools.Christmas.WantedShopItems()
	if #wanted == 0 then
		return false
	end
	local npc, part = Tools.FindNearest({ "magic elf", "greedy elf", "santa claws" }, { maxDepth = 4, maxDist = 600, maxNodes = 5000 })
	if not npc or not part then
		return false
	end
	local root = GetRoot()
	if not root then
		return false
	end
	if (part.Position - root.Position).Magnitude > 10 then
		SetStatus("🛒 Walking to " .. tostring(npc.Name) .. "...")
		Tools.Safe.Go(part.Position + Vector3.new(0, 3, 6), { noSkyHop = true })
		task.wait(0.3)
		return true
	end
	if Tools.Ready("xmas_shop", 4) then
		Tools.Interact(npc)
	end
	task.wait(0.8)
	if Tools.GuiClick(wanted) then
		Tools.Notice("xmas_shop", "🛒 Bought from " .. tostring(npc.Name) .. ".", 30, 5)
	else
		Tools.GuiClick({ "buy", "purchase", "confirm", "yes" })
	end
	task.wait(1)
	return true
end

-- Winter Gacha. Off by default: it spends 250 candy per roll.
function Tools.Christmas.StepGacha()
	local machine, part = Tools.FindNearest({ "gacha" }, { maxDepth = 4, maxDist = 700, maxNodes = 5000 })
	if not machine or not part then
		return false
	end
	local root = GetRoot()
	if not root then
		return false
	end
	if (part.Position - root.Position).Magnitude > 12 then
		SetStatus("🎰 Walking to the Winter Gacha...")
		Tools.Safe.Go(part.Position + Vector3.new(0, 4, 8), { noSkyHop = true })
		task.wait(0.3)
		return true
	end
	if Tools.Ready("xmas_gacha", 6) then
		Tools.Interact(machine)
	end
	task.wait(0.8)
	if Tools.GuiClick({ "roll", "spin", "gacha", "250" }) then
		Tools.Notice("xmas_gacha", "🎰 Roll requested (250 candy). The machine has a 1 hour cooldown.", 30, 5)
	end
	task.wait(2)
	return true
end

function Tools.Christmas.StatusText()
	local lines = {}
	local pole = Tools.Christmas.PolePos()
	local root = GetRoot()
	if pole then
		local dist = root and math.floor((root.Position - pole).Magnitude) or 0
		table.insert(lines, "🧭 North Pole: found, " .. tostring(dist) .. " studs away")
	else
		table.insert(lines, "🧭 North Pole: not found (event live? or press 'Mark North Pole Here' while standing on it)")
	end
	local candy = Tools.Christmas.Candy()
	table.insert(lines, "🍬 Candy: " .. (candy ~= nil and tostring(candy) or "not shown in Data"))
	table.insert(lines, "🎁 Presents: " .. (Settings.ChristmasPresents and "watching the tree circle" or "off"))
	table.insert(lines, "🧝 Elves: " .. (Settings.ChristmasElves and tostring(Settings.ChristmasElfNames) or "off")
		.. "   📦 Boxes: " .. (Settings.ChristmasGiftBoxes and "on" or "off")
		.. "   👹 Krampus: " .. (Settings.ChristmasKrampus and "on" or "off"))
	table.insert(lines, "🧺 Pickups: " .. (Settings.ChristmasPickups and "on" or "off")
		.. "   🏠 Chimneys: " .. (Settings.ChristmasChimneys and "on" or "off"))
	table.insert(lines, "🛒 Shops: " .. (Settings.ChristmasShops and "on (spends candy)" or "off")
		.. "   🎰 Gacha: " .. (Settings.ChristmasGacha and "on (spends candy)" or "off"))
	return table.concat(lines, "\n")
end

-- One pass of the Christmas route, highest value first.
function Tools.Christmas.Step()
	Settings.ChristmasHeight = Tools.Num(Settings.ChristmasHeight, 16)
	if Tools.FarmConflict("🎄 Christmas") then
		return
	end
	if not Tools.Christmas.GoToPole() then
		Tools.Notice("xmas_pole", "🎄 North Pole not found yet. If the event is live and you are on the island, press 'Mark North Pole Here'.", 60, 6)
		task.wait(3)
		return
	end
	if Settings.ChristmasPickups and Tools.Christmas.StepPickups() then
		return
	end
	if Settings.ChristmasKrampus and Tools.Christmas.StepKrampus() then
		return
	end
	if Settings.ChristmasElves and Tools.Christmas.StepElves() then
		return
	end
	if Settings.ChristmasGiftBoxes and Tools.Christmas.StepBoxes() then
		return
	end
	if Settings.ChristmasChimneys and Tools.Christmas.StepChimneys() then
		return
	end
	if Settings.ChristmasShops and Tools.Christmas.StepShops() then
		return
	end
	if Settings.ChristmasGacha and Tools.Christmas.StepGacha() then
		return
	end
	if Settings.ChristmasPresents then
		-- A present that is actually in the world (or its circle) comes first;
		-- otherwise just hold the tree circle and wait for the drop.
		if Tools.Christmas.StepPresents() then
			return
		end
		local pole = Tools.Christmas.PolePos()
		local root = GetRoot()
		if pole and root then
			if (root.Position - pole).Magnitude > 30 then
				Tools.Safe.Go(pole + Vector3.new(0, 10, 0), { noSkyHop = true })
			else
				local bob = math.sin(tick()) * 1.5
				SetAnchor(CFrame.new(pole + Vector3.new(0, 10 + bob, 0)))
				SetStatus("🎁 Holding the present circle - free gifts drop at the big tree (hourly-ish)")
			end
		end
		task.wait(0.5)
		return
	end
	task.wait(0.3)
end

function Tools.Christmas.Loop()
	local lastUi = 0
	while Alive() do
		if not Settings.ChristmasMaster or Settings.Paused then
			task.wait(0.5)
		elseif Escaping then
			task.wait(0.5)
		else
			local ok, err = pcall(Tools.Christmas.Step)
			if not ok then
				RecordError("Christmas", err)
				SetStatus("🎄 Christmas error: " .. tostring(err))
				warn("[Walver Hub] Christmas error: " .. tostring(err))
				task.wait(2)
			end
			if tick() - lastUi > 2 and Tools.Christmas.Para then
				lastUi = tick()
				pcall(function()
					Tools.Christmas.Para.DESCRIPTION_LABEL.Text = Tools.Christmas.StatusText()
				end)
			end
			task.wait(0.2)
		end
	end
end

--// ---- LEVIATHAN HUNT (Third Sea)
-- Requirement chain the hub follows:
--   Sea Danger Level 6 -> group of 5+ -> Spy bribe (fragments) or a Frozen
--   Dimension sea event -> Frozen Watcher summons it -> break tails/segments
--   -> harpoon the Heart -> deliver it to Tiki Outpost.

Tools.Leviathan.Para = nil

function Tools.Leviathan.Active()
	return Settings.LeviathanAuto == true
end

function Tools.Leviathan.TikiPos()
	local pos = nil
	pcall(function()
		for _, name in ipairs(GetLocationNames()) do
			if Tools.Has(name, { "tiki" }) then
				pos = GetLocationPos(name)
				if pos then
					break
				end
			end
		end
	end)
	if pos then
		return pos
	end
	local ok, _, part = pcall(function()
		return Tools.FindNearest({ "tiki" }, { maxDepth = 2, maxNodes = 1500, maxDist = 20000 })
	end)
	if ok and part then
		return part.Position
	end
	return nil
end

-- Tails / segments first: the head cannot be damaged before they are gone.
function Tools.Leviathan.Part(keywords, exclude)
	local root = GetRoot()
	if not root then
		return nil, nil
	end
	local containers = { workspace:FindFirstChild("SeaBeasts"), workspace:FindFirstChild("Leviathan"), workspace }
	local best, bestPart, bestDist = nil, nil, 3000
	for _, container in ipairs(containers) do
		if container then
			for _, model in ipairs(container:GetChildren()) do
				local name = model.Name
				if Tools.Has(name, keywords) and not (exclude and Tools.Has(name, exclude))
					and (IgnoredUntil[model] or 0) <= tick() then
					local part = ModelPart(model)
					if part then
						local dist = (part.Position - root.Position).Magnitude
						if dist < bestDist then
							best, bestPart, bestDist = model, part, dist
						end
					end
				end
			end
		end
	end
	if best then
		return best, bestPart
	end
	-- Deeper fallback: some servers parent the boss inside an event folder.
	local ok, inst, part = pcall(function()
		return Tools.FindNearest(keywords, { maxDepth = 4, maxNodes = 4000, maxDist = 3000 })
	end)
	if ok and inst and part and not (exclude and Tools.Has(inst.Name, exclude)) then
		return inst, part
	end
	return nil, nil
end

function Tools.Leviathan.Segment()
	return Tools.Leviathan.Part({ "leviathan", "segment", "tail" }, { "head" })
end

function Tools.Leviathan.Head()
	return Tools.Leviathan.Part({ "leviathan head", "leviathan_head", "leviathan" }, { "segment", "tail" })
end

function Tools.Leviathan.Heart()
	local heart, part = Tools.FindNearest({ "heart" }, { maxDepth = 4, maxDist = 600, maxNodes = 4000 })
	if not heart then
		return nil, nil
	end
	-- Never chase a Heart that another player already carries.
	for _, plr in ipairs(Players:GetPlayers()) do
		if plr ~= Player and plr.Character and heart:IsDescendantOf(plr.Character) then
			return nil, nil
		end
	end
	return heart, part
end

function Tools.Leviathan.Facts()
	local frags = GetDataValue("Fragments")
	local danger = nil
	pcall(function()
		danger = Player:GetAttribute("SeaDangerLevel")
			or workspace:GetAttribute("SeaDangerLevel")
			or workspace:GetAttribute("DangerLevel")
	end)
	return {
		sea = CurrentSea,
		level = GetLevel(),
		fragments = frags or 0,
		players = #Players:GetPlayers(),
		danger = danger,
	}
end

function Tools.Leviathan.StatusText()
	local facts = Tools.Leviathan.Facts()
	local lines = {}
	table.insert(lines, "🌊 Sea: " .. tostring(SeaNames[facts.sea] or "unknown"))
	table.insert(lines, "⚔️ Level: " .. tostring(facts.level) .. "   💎 Fragments: " .. tostring(facts.fragments))
	table.insert(lines, "👥 Players in server: " .. tostring(facts.players) .. " (the hunt needs a group of 5+)")
	table.insert(lines, "☠️ Sea Danger: " .. (facts.danger ~= nil and tostring(facts.danger) or "not visible - raise it to 6 in game"))
	table.insert(lines, "🕵️ Bribe Spy: " .. (Settings.LeviathanBribeSpy and ("on, cap " .. tostring(Settings.LeviathanFragmentCap)) or "off"))
	table.insert(lines, "🚚 Deliver heart: " .. (Settings.LeviathanDeliver and "on" or "off"))
	local beast = Tools.Leviathan.Segment() or Tools.Leviathan.Head()
	table.insert(lines, "🐋 Leviathan: " .. (beast and ("engaged (" .. beast.Name .. ")") or "not up yet"))
	return table.concat(lines, "\n")
end

function Tools.Leviathan.DeliverHeart(heart, heartPart)
	local root = GetRoot()
	if not root then
		return
	end
	local harpoon = Tools.FindTool({ "harpoon", "beast hunter" })
	if (heartPart.Position - root.Position).Magnitude > 18 then
		SetStatus("🫀 Heart spotted - moving onto it")
		TweenTo(heartPart.Position + Vector3.new(0, 6, 0), Settings.TweenSpeed, 20)
		Tools.Interact(heart)
		if harpoon then
			Tools.Equip(harpoon)
			pcall(function()
				harpoon:Activate()
			end)
		end
		task.wait(0.6)
		return
	end
	SetAnchor(CFrame.lookAt(heartPart.Position + Vector3.new(0, 4, 6), heartPart.Position))
	if harpoon then
		Tools.Equip(harpoon)
		pcall(function()
			harpoon:Activate()
		end)
	end
	Tools.Interact(heart)
	Tools.Notice("levi_heart", "🫀 Heart! Deliver it to Tiki Outpost before it expires (about 1 minute).", 20, 6)
	local tiki = Tools.Leviathan.TikiPos()
	if tiki then
		SetStatus("🚚 Delivering the heart to Tiki Outpost...")
		Tools.Safe.Go(tiki + Vector3.new(0, 8, 0))
	else
		Tools.Notice("levi_tiki", "🚚 Tiki Outpost not found - open 🗺️ Teleport and go there fast.", 30, 6)
	end
	task.wait(0.5)
end

function Tools.Leviathan.Step()
	Settings.LeviathanHeight = Tools.Num(Settings.LeviathanHeight, 25)
	Settings.LeviathanFightLimit = Tools.Num(Settings.LeviathanFightLimit, 600)
	if CurrentSea ~= 3 then
		Tools.Notice("levi_sea", "🐋 Leviathan is Third Sea only - travel there from the 🗺️ Teleport tab first.", 90, 6)
		task.wait(3)
		return
	end
	if Tools.FarmConflict("🐋 Leviathan") then
		return
	end
	local root = GetRoot()
	local hum = GetHumanoid()
	if not root or not hum or hum.Health <= 0 then
		task.wait(0.5)
		return
	end

	-- 1) The Heart is time-limited: drop everything and take it.
	local heart, heartPart = Tools.Leviathan.Heart()
	if heart and heartPart and Settings.LeviathanDeliver then
		Tools.Leviathan.DeliverHeart(heart, heartPart)
		return
	end

	-- 2) Tails / segments, then the head.
	local segment, segPart = Tools.Leviathan.Segment()
	if segment and segPart then
		Tools.Engage(segment, segPart, "Leviathan segment", Settings.LeviathanHeight, Settings.LeviathanFightLimit, Tools.Leviathan.Active)
		return
	end
	local head, headPart = Tools.Leviathan.Head()
	if head and headPart then
		Tools.Engage(head, headPart, "Leviathan head", Settings.LeviathanHeight, Settings.LeviathanFightLimit, Tools.Leviathan.Active)
		return
	end

	-- 3) Summon: the Frozen Watcher inside the Frozen Dimension.
	local watcher, watcherPart = Tools.FindNearest({ "frozen watcher" }, { maxDepth = 4, maxDist = 1500, maxNodes = 4000 })
	if watcher and watcherPart then
		if (watcherPart.Position - root.Position).Magnitude > 12 then
			SetStatus("❄️ Walking to the Frozen Watcher...")
			Tools.Safe.Go(watcherPart.Position + Vector3.new(0, 3, 6), { noSkyHop = true })
		else
			if Tools.Ready("levi_watcher", 4) then
				Tools.Interact(watcher)
				Tools.Notice("levi_watcher", "❄️ Asked the Frozen Watcher to summon the Leviathan.", 30, 5)
			end
		end
		task.wait(0.8)
		return
	end

	-- 4) Frozen Dimension event: fly into it (it spawns a portal/whirlpool).
	local dimension, dimPart = Tools.FindNearest({ "frozen dimension" }, { maxDepth = 3, maxDist = 5000, maxNodes = 4000 })
	if dimension and dimPart then
		SetStatus("❄️ Frozen Dimension found - entering")
		Tools.Safe.Go(dimPart.Position + Vector3.new(0, 10, 0))
		if Tools.Ready("levi_dimension", 4) then
			Tools.Interact(dimension)
		end
		task.wait(0.5)
		return
	end

	-- 5) Spy bribe (the reliable way to trigger the dimension).
	if Settings.LeviathanBribeSpy then
		local spy, spyPart = Tools.FindNearest({ "spy" }, { maxDepth = 4, maxDist = 800, maxNodes = 4000 })
		if spy and spyPart then
			local facts = Tools.Leviathan.Facts()
			local cap = tonumber(Settings.LeviathanFragmentCap) or 6000
			if facts.fragments >= cap then
				if (spyPart.Position - root.Position).Magnitude > 10 then
					SetStatus("🕵️ Walking to the Spy...")
					Tools.Safe.Go(spyPart.Position + Vector3.new(0, 3, 6), { noSkyHop = true })
				elseif Tools.Ready("levi_spy", 6) then
					Tools.Interact(spy)
					task.wait(1)
					Tools.GuiClick({ "bribe", "pay", "accept", "yes" })
					local after = Tools.Leviathan.Facts()
					if after.fragments < facts.fragments then
						Tools.Notice("levi_spy", "🕵️ Spy bribed (" .. tostring(facts.fragments - after.fragments) .. " fragments). Sail around for the Frozen Dimension.", 60, 6)
					else
						Tools.Notice("levi_spy_wait", "🕵️ Spy dialog opened - press Bribe once if the hub could not click it.", 60, 6)
					end
				end
			else
				Tools.Notice("levi_frag", "🕵️ Not enough fragments to bribe the Spy (" .. tostring(facts.fragments) .. " / " .. tostring(cap) .. ").", 120, 5)
			end
			task.wait(1)
			return
		end
	end

	-- 6) Nothing to do yet: explain exactly what is missing.
	local facts = Tools.Leviathan.Facts()
	if facts.players < 5 then
		Tools.Notice("levi_group", "🐋 The hunt needs a group of 5+ players. Invite people or hop to a busier server.", 90, 6)
	elseif facts.danger ~= nil and tonumber(facts.danger) and tonumber(facts.danger) < 6 then
		Tools.Notice("levi_danger", "🐋 Sea Danger Level is " .. tostring(facts.danger) .. " - raise it to 6 (sea events) for the Frozen Dimension.", 90, 6)
	else
		Tools.Notice("levi_wait", "🐋 No Leviathan yet: bribe the Spy or sail at Danger 6 until the Frozen Dimension appears.", 60, 6)
	end
	task.wait(3)
end

function Tools.Leviathan.Loop()
	local lastUi = 0
	while Alive() do
		if not Settings.LeviathanAuto or Settings.Paused then
			task.wait(0.5)
		elseif Escaping then
			task.wait(0.5)
		else
			local ok, err = pcall(Tools.Leviathan.Step)
			if not ok then
				RecordError("Leviathan", err)
				SetStatus("🐋 Leviathan error: " .. tostring(err))
				warn("[Walver Hub] Leviathan error: " .. tostring(err))
				task.wait(2)
			end
			if tick() - lastUi > 3 and Tools.Leviathan.Para then
				lastUi = tick()
				pcall(function()
					Tools.Leviathan.Para.DESCRIPTION_LABEL.Text = Tools.Leviathan.StatusText()
				end)
			end
			task.wait(0.2)
		end
	end
end

--// ---- SMART GUARD (anti-stuck / death resume / lag throttle)
Tools.Guard.Throttled = false
Tools.Guard.DeadSince = nil
Tools.Guard.LastPos = nil
Tools.Guard.LastMove = tick()
Tools.Guard.PingStreak = 0
Tools.Guard.StuckStage = 0

function Tools.Guard.Tick()
	local char = GetCharacter()
	local hum = GetHumanoid(char)
	local root = GetRoot(char)
	local alive = char ~= nil and hum ~= nil and hum.Health > 0

	-- Safe travel: remember the last solid ground and rescue from water.
	if Tools.Ready("safe_track", 1) then
		pcall(Tools.Safe.Track)
	end

	-- Death: report once, let Roblox respawn, then resume cleanly.
	if not alive then
		if not Tools.Guard.DeadSince then
			Tools.Guard.DeadSince = tick()
			SetStatus("💀 Character is down - waiting for respawn (loops pause safely)")
			Notify("🛡️ Walver Guard", "You died. The hub pauses and resumes automatically after respawn.", 4)
		end
		-- Click the game's own respawn button instead of waiting for the timer.
		if Settings.AutoRespawn and tick() - Tools.Guard.DeadSince > 2 and Tools.Ready("respawn_click", 3) then
			Tools.GuiClick({ "respawn", "play again", "continue" })
		end
		return
	end
	if Tools.Guard.DeadSince then
		local downtime = math.floor(tick() - Tools.Guard.DeadSince)
		Tools.Guard.DeadSince = nil
		Tools.Guard.LastPos = nil
		Tools.Guard.StuckStage = 0
		IgnoredUntil = {}
		if Settings.AutoRespawn then
			SetStatus("✅ Respawned after " .. tostring(downtime) .. "s - resuming")
			Notify("🛡️ Walver Guard", "Back up. Farming resumes where it left off.", 4)
		end
	end

	-- Anti-stuck: a farm loop is on but nothing is happening. Kills count as
	-- progress too, so a long boss fight never looks like a freeze.
	if Tools.Hooks.Kills then
		local kills = Tools.Hooks.Kills()
		if kills ~= nil and Tools.Guard.LastKills ~= nil and kills ~= Tools.Guard.LastKills then
			Tools.Guard.LastMove = tick()
			Tools.Guard.StuckStage = 0
		end
		Tools.Guard.LastKills = kills
	end
	if root then
		if Settings.AntiStuck and Tools.Hooks.Farming and Tools.Hooks.Farming() then
			local moved = Tools.Guard.LastPos and (root.Position - Tools.Guard.LastPos).Magnitude or 999
			if moved < 3 then
				if tick() - Tools.Guard.LastMove > 240 then
					Tools.Guard.LastMove = tick()
					Tools.Guard.StuckStage = Tools.Guard.StuckStage + 1
					IgnoredUntil = {}
					TweenCancelId = TweenCancelId + 1 -- cancel the stuck move, the loop re-plans
					SetStatus("🧠 Anti-stuck: re-planning movement")
					if Tools.Guard.StuckStage >= 3 then
						Tools.Guard.StuckStage = 0
						Notify("🛡️ Walver Guard", "Stuck 3 times in a row. Try another target / mode, or rejoin.", 8)
					end
				end
			else
				Tools.Guard.LastMove = tick()
				Tools.Guard.StuckStage = 0
			end
			Tools.Guard.LastPos = root.Position
		else
			Tools.Guard.LastPos = root.Position
			Tools.Guard.LastMove = tick()
		end
	end

	-- Rare fruit alert (opt-in): pings you when a rare fruit is on the map.
	if Settings.RareFruitAlert and Tools.Ready("rare_fruit_scan", 8) then
		local ok, fruits = pcall(Tools.ESP.ScanFruits)
		if ok and fruits then
			for _, fruit in ipairs(fruits) do
				local lower = string.lower(fruit.Name)
				local hit = nil
				for _, rare in ipairs(Tools.ESP.RareNames) do
					if string.find(lower, rare, 1, true) then
						hit = rare
						break
					end
				end
				if hit and Tools.Notice("rare_" .. hit, "⭐ Rare fruit spawned: " .. fruit.Name, 300, 8) then
					break
				end
			end
		end
	end

	-- Empty server? A solo server respawns slowly and nobody helps with bosses,
	-- so hopping is usually the better grind. Opt-in.
	if Settings.AutoHopAlone then
		local wanted = math.max(1, Tools.Num(Settings.HopAlonePlayers, 1))
		local players = #Players:GetPlayers()
		if players <= wanted then
			Tools.Guard.AloneSince = Tools.Guard.AloneSince or tick()
			if tick() - Tools.Guard.AloneSince > 45 and Tools.Ready("hop_alone", 180) then
				Notify("🛡️ Walver Guard", "Server is quiet (" .. tostring(players) .. " player(s)) - hopping to a busier one.", 6)
				SetStatus("🌐 Empty server - hopping")
				ServerHop()
			end
		else
			Tools.Guard.AloneSince = nil
		end
	end

	-- Lag guard: when the server is dropping packets, slow down instead of
	-- hammering it (dropped inputs are the #1 cause of "the script is stuck").
	if Settings.LagGuard then
		local limit = tonumber(Settings.PingLimit) or 600
		if HubInfo.Ping and HubInfo.Ping > limit then
			Tools.Guard.PingStreak = Tools.Guard.PingStreak + 1
		else
			Tools.Guard.PingStreak = 0
		end
		local was = Tools.Guard.Throttled
		Tools.Guard.Throttled = Tools.Guard.PingStreak >= 10
		if Tools.Guard.Throttled and not was then
			Notify("🛡️ Walver Guard", "High ping (" .. tostring(HubInfo.Ping) .. " ms): slowing actions so inputs are not dropped.", 6)
		elseif not Tools.Guard.Throttled and was then
			Notify("🛡️ Walver Guard", "Ping recovered - normal speed restored.", 4)
		end
	else
		Tools.Guard.Throttled = false
		Tools.Guard.PingStreak = 0
	end
end

function Tools.Guard.Loop()
	while Alive() do
		local ok, err = pcall(Tools.Guard.Tick)
		if not ok then
			RecordError("Guard", err)
		end
		task.wait(1)
	end
end

--// [29] Safety & watchdog loops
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

--// [30c] Item insurance (v2.3.0)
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
Tools.Boot.Mark("tab ⭐ Info")
local InfoTab = Window:MakeTab({ Name = "⭐ Info", Icon = "gem" })

local infoTitle = InfoTab:AddParagraph("⭐ WALVER HUB " .. VERSION, SeaNames[CurrentSea] .. " | " .. HubInfo.Executor .. " | The script auto-updates every time you execute.")

-- The Walver mark in the tab header: painted from the on-disk cache only, then filled in by a
-- worker thread if a download lands later. The boot thread never waits for it (see [27a.1]) — the
-- old version fetched the banner here, synchronously, which is what parked the window at
-- "1 tab · 0 controls" on a slow CDN.
do
	local container = nil
	pcall(function()
		if infoTitle and infoTitle.DESTROY_ELEMENT and infoTitle.DESTROY_ELEMENT.Parent then
			container = infoTitle.DESTROY_ELEMENT.Parent
		end
	end)
	if container then
		local mark = nil
		pcall(function()
			mark = Instance.new("ImageLabel")
			mark.Name = "WalverBanner"
			mark.BackgroundTransparency = 1
			mark.ImageTransparency = 1
			mark.Size = UDim2.new(0, 0, 0, 0)
			mark.ScaleType = Enum.ScaleType.Fit
			mark.Parent = container
		end)
		if mark then
			Tools.Assets.Load("Logo.png", "walver_logo.png", function(asset)
				pcall(function()
					mark.Size = UDim2.new(1, 0, 0, 72)
					mark.Image = asset
					mark.ImageTransparency = 0
				end)
			end)
		end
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
	add("Low-HP escape: " .. (Escaping and "ACTIVE (healing, combat paused)" or ("ready at " .. tostring(Settings.EscapeHPPercent) .. "% HP")))
	local running = 0
	for _, on in pairs(Diag.Running) do
		if on then
			running = running + 1
		end
	end
	add("Loops running: " .. tostring(running) .. "/18")
	add("Status: " .. tostring(HubStatus))
	pcall(function()
		add("Boot: " .. Tools.Boot.Text())
		add("Images: " .. Tools.Assets.Text())
	end)
	local uiErrors = (Library and Library.Errors) or {}
	if #uiErrors == 0 then
		add("UI render errors: none")
	else
		add("UI render errors (newest first):")
		for i, e in ipairs(uiErrors) do
			if i > 4 then
				break
			end
			add("  [!] " .. string.sub(tostring(e), 1, 150))
		end
	end
	if Tools.Scan and Tools.Scan.MissCount then
		add("Scan: " .. tostring(Tools.Scan.MissRefreshCount or 0) .. " rescans for "
			.. tostring(Tools.Scan.MissCount or 0) .. " remote misses (budget: 1 per "
			.. tostring(Tools.Scan.MissCooldown or 5) .. "s)")
	end
	pcall(function()
		local selected = Window and Window.Selected
		add("Tab open: " .. tostring(selected and selected.Name or "none")
			.. " | modules: " .. tostring(Library and Library.ModuleCount and Library.ModuleCount() or "n/a"))
	end)
	if Tools.UI and Tools.UI.BootError then
		add("BOOT ERROR: " .. string.sub(tostring(Tools.UI.BootError), 1, 160))
	end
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

InfoTab:AddButton({
	Name = "🔧 Repair UI (blank page fix)",
	Description = "Redraws the tab you are on without losing your settings. Use it if a page ever looks empty or stops responding — no re-execute needed.",
	Callback = function()
		local ok, info = Tools.UI.Repair("button")
		Notify("Walver Hub", ok and ("UI repaired — " .. tostring(info) .. " redrawn") or ("Repair failed: " .. tostring(info)), 6)
	end,
})

InfoTab:AddSection("📊 Session Stats")
local sessionPara = InfoTab:AddParagraph("This session", "Starting...")

InfoTab:AddSection("🛡️ Protection")
local protectPara = InfoTab:AddParagraph("Active safety", "Loading...")
InfoTab:AddButton({
	Name = "⏸ Pause / Resume All Automation",
	Description = "Freezes every farm, event, collector and guard action without re-executing the hub. Press again to resume.",
	Callback = function()
		Settings.Paused = not Settings.Paused
		if Settings.Paused then
			pcall(StopTween)
			SetStatus("⏸ Paused - automation stopped")
			Notify("Walver Hub", "Paused. Nothing will farm, collect or run events until you press it again.", 6)
		else
			SetStatus("▶️ Resumed")
			Notify("Walver Hub", "Resumed.", 3)
		end
	end,
})

InfoTab:AddSection("🩺 Diagnostics")
local diagPara = InfoTab:AddParagraph("Health check", "Checking...")
pcall(function()
	local perfPara = InfoTab:AddParagraph("🩺 Performance", "measuring…")
	task.spawn(function()
		while Alive() do
			pcall(function()
				if perfPara and perfPara.SetTitle then
					perfPara:SetTitle("🩺 Performance — " .. Tools.Perf.Text())
				end
			end)
			task.wait(3)
		end
	end)
end)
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

InfoTab:AddSection("📜 Log & Toasts")
Tools.UI = Tools.UI or {}
Tools.UI.LogPara = InfoTab:AddParagraph("Recent log", "Waiting for events...")
InfoTab:AddButton({
	Name = "📋 Copy Log",
	Description = "Copies the ring buffer (last N lines) to your clipboard",
	Callback = function()
		Tools.Log.Copy()
	end,
})
InfoTab:AddSlider({
	Name = "📜 Log Retention",
	Description = "How many log lines to keep in memory",
	Min = 50,
	Max = 1000,
	Increment = 50,
	Default = Settings.LogRetention,
	Flag = "Walver_LogRetention",
	Callback = function(v)
		Settings.LogRetention = v
	end,
})
Bind("LogRetention", "Walver_LogRetention")
InfoTab:AddDropdown({
	Name = "🔊 Log Verbosity",
	Options = { "DEBUG", "INFO", "WARN", "ERROR" },
	Default = Settings.LogVerbosity,
	Flag = "Walver_LogVerbosity",
	Callback = function(v)
		Settings.LogVerbosity = v
	end,
})
Bind("LogVerbosity", "Walver_LogVerbosity")
InfoTab:AddToggle({
	Name = "💬 Toast Notifications",
	Description = "Show the popup notifications (everything is always written to the log)",
	Default = Settings.ToastsOn,
	Flag = "Walver_ToastsOn",
	Callback = function(v)
		Settings.ToastsOn = v
	end,
})
Bind("ToastsOn", "Walver_ToastsOn")

--// ---- ⚔️ MAIN TAB ----
-- Draw the Info page NOW, before the other 21 tabs are built: if a later tab ever throws, the
-- player still sees a working page with the diagnostics instead of an empty pane. Rendering is
-- idempotent (Tab.Built), so the final "open the first tab" step stays a no-op.
Tools.Boot.Mark("render info page")
pcall(function()
	Window:Select(InfoTab, true)
end)

--// v3.15.3 — put every remaining tab on the rail BEFORE its body runs
-- One throwing section used to end the whole build: the window kept only the tabs created so far
-- (the reported "only ⭐ Info, 0 modules, 0 controls"). Prebuilding the rail means a failure costs
-- that tab's controls, not the other twenty. `MakeTab` fills these entries in by name, so the build
-- code below is untouched and nothing is created twice.
Tools.Boot.Mark("prebuild tabs")
do
	local remaining = {
		{ "⚔️ Main", "sword" }, { "🎄 Christmas", "gift" }, { "💥 Combat", "crosshair" },
		{ "💀 Boss", "skull" }, { "🏃 Player", "user" }, { "👁️ ESP", "eye" },
		{ "🍒 Fruit", "apple" }, { "🍒 Sniper", "target" }, { "🌋 Events", "globe" },
		{ "📦 Storage", "archive" }, { "⛵ Boat", "navigation" }, { "📈 Mastery", "award" },
		{ "🎣 Fishing", "fish" }, { "🤝 Trading", "handshake" }, { "📜 Quests", "scroll" },
		{ "🏴 Raids", "flag" }, { "🗺️ Teleport", "map" }, { "🛒 Shop", "shoppingcart" },
		{ "🔧 Misc", "settings2" }, { "🛡️ Safety", "shield" }, { "⚙️ Settings", "settings" },
	}
	pcall(function()
		Window:Prebuild(remaining)
	end)
end

Tools.Boot.Mark("tab ⚔️ Main")
local MainTab = Window:MakeTab({ Name = "⚔️ Main", Icon = "sword" })

MainTab:AddSection("🧰 v3.14 Utility Kit — store fruit · haki/styles · saber · race")
MainTab:AddToggle({
	Name = "📦 Auto Store Fruit",
	Description = "Stores fruits at the storage NPC using the mode below (needs you in storage range)",
	Default = Settings.StorageAuto,
	Flag = "Walver_StorageAuto",
	Callback = function(v)
		Settings.StorageAuto = v
	end,
})
Bind("StorageAuto", "Walver_StorageAuto")
MainTab:AddDropdown({
	Name = "📦 Store Mode",
	Description = "Keep N = old behaviour · Store all = dump every fruit · Keep favourites = only your list survives",
	Options = { "Keep N", "Store all", "Keep favourites" },
	Default = Settings.StoreFruitMode,
	Flag = "Walver_StoreFruitMode",
	Callback = function(v)
		if type(v) == "string" then
			Settings.StoreFruitMode = v
		end
	end,
})
Bind("StoreFruitMode", "Walver_StoreFruitMode")
MainTab:AddTextBox({
	Name = "📦 Favourite Fruits",
	Description = "Comma list that 'Keep favourites' protects, e.g. Dragon, Leopard, Kitsune",
	Default = Settings.StoreFavourites,
	Placeholder = "Dragon, Leopard, Kitsune",
	Flag = "Walver_StoreFavourites",
	Callback = function(v)
		Settings.StoreFavourites = tostring(v or "")
	end,
})
Bind("StoreFavourites", "Walver_StoreFavourites", function(v)
	Settings.StoreFavourites = tostring(v or "")
end)
MainTab:AddDropdown({
	Name = "🥋 Auto Buy Haki",
	Description = "Buys the haki you are missing at the haki teacher (Buso / Ken / Geppo / Soru), respecting the money floor",
	Options = { "Off", "Buso", "Ken", "Geppo", "Soru", "All" },
	Default = Settings.BuyHaki,
	Flag = "Walver_BuyHaki",
	Callback = function(v)
		if type(v) == "string" then
			Settings.BuyHaki = v
		end
	end,
})
Bind("BuyHaki", "Walver_BuyHaki")
MainTab:AddDropdown({
	Name = "🥋 Auto Buy Style",
	Description = "Buys a fighting style from its teacher (Black Leg … Godhuman) when you can afford it",
	Options = { "Off", "Black Leg", "Fishman Karate", "Superhuman", "Death Step", "Sharkman Karate", "Dragon Talon", "Electric Claw", "Godhuman" },
	Default = Settings.BuyStyle,
	Flag = "Walver_BuyStyle",
	Callback = function(v)
		if type(v) == "string" then
			Settings.BuyStyle = v
		end
	end,
})
Bind("BuyStyle", "Walver_BuyStyle")
MainTab:AddSlider({
	Name = "🥋 Buy Money Floor",
	Description = "Never buy below this much money (0 = buy as soon as it is possible)",
	Min = 0,
	Max = 5000000,
	Increment = 50000,
	Default = Settings.BuyMoneyFloor,
	Flag = "Walver_BuyMoneyFloor",
	Callback = function(v)
		Settings.BuyMoneyFloor = v
	end,
})
Bind("BuyMoneyFloor", "Walver_BuyMoneyFloor")

MainTab:AddSection("🌊 v3.15 Sea Lairs · guided steps")
MainTab:AddDropdown({
	Name = "🌊 Lair Target",
	Description = "Which sea lair to run: Hydra / Kitsune / Frozen / Prehistoric / Haunted Ship / Cursed Ship / Castle",
	Options = { "Off", "Hydra Island", "Kitsune Island", "Frozen Dimension", "Prehistoric Island", "Haunted Ship", "Cursed Ship", "Castle on the Sea" },
	Default = Settings.LairTarget,
	Flag = "Walver_LairTarget",
	Callback = function(v)
		if type(v) == "string" then
			Settings.LairTarget = v
			Tools.Lair.ClearedAt = 0
		end
	end,
})
Bind("LairTarget", "Walver_LairTarget")
MainTab:AddToggle({
	Name = "🌊 Auto Sea Lair",
	Description = "Travels to the lair, kills its mobs with the aura on, and waits for the respawn between clears",
	Default = Settings.LairAuto,
	Flag = "Walver_LairAuto",
	Callback = function(v)
		Settings.LairAuto = v
		if v then
			local lair = Tools.Lair.Get(Settings.LairTarget)
			Tools.Utility.Say("🌊 Sea Lair", lair and ("Target: " .. tostring(Settings.LairTarget)) or "Pick a lair target first.", 6)
		end
	end,
})
Bind("LairAuto", "Walver_LairAuto")
MainTab:AddSlider({
	Name = "🌊 Lair Radius",
	Description = "Studs around you that count as 'the lair's mobs'",
	Min = 50,
	Max = 800,
	Increment = 25,
	Default = Settings.LairRadius,
	Flag = "Walver_LairRadius",
	Callback = function(v)
		Settings.LairRadius = v
	end,
})
Bind("LairRadius", "Walver_LairRadius")
MainTab:AddSlider({
	Name = "🌊 Lair Height",
	Description = "How high above each lair mob you hover before hitting it",
	Min = 0,
	Max = 60,
	Increment = 1,
	Default = Settings.LairHeight,
	Flag = "Walver_LairHeight",
	Callback = function(v)
		Settings.LairHeight = v
	end,
})
Bind("LairHeight", "Walver_LairHeight")
MainTab:AddSlider({
	Name = "🌊 Lair Respawn Wait",
	Description = "Seconds to wait before travelling back once a lair looks cleared",
	Min = 0,
	Max = 120,
	Increment = 5,
	Default = Settings.LairCooldown,
	Flag = "Walver_LairCooldown",
	Callback = function(v)
		Settings.LairCooldown = v
	end,
})
Bind("LairCooldown", "Walver_LairCooldown")
MainTab:AddButton({
	Name = "🌊 Go To Lair Now",
	Description = "Jump to the lair's mobs (or its island) right now",
	Callback = function()
		local ok, reason = Tools.Lair.GoNow()
		Notify("🌊 Sea Lair", ok and tostring(reason) or ("No move: " .. tostring(reason)), 6)
	end,
})

MainTab:AddSection("🗡️ Auto Saber · 🏃 Race Awakening (guided)")
MainTab:AddToggle({
	Name = "🗡️ Auto Saber",
	Description = "Travels to the Saber island, talks to the expert, keeps the aura on for the fight, and stops when a Saber is in your bag",
	Default = Settings.AutoSaber,
	Flag = "Walver_AutoSaber",
	Callback = function(v)
		Settings.AutoSaber = v
		if v then
			Tools.Utility.Say("🗡️ Auto Saber", "Island: " .. tostring(Settings.SaberIsland) .. " · NPC: " .. tostring(Settings.SaberNpc), 6)
		end
	end,
})
Bind("AutoSaber", "Walver_AutoSaber")
MainTab:AddTextBox({
	Name = "🗡️ Saber Island",
	Description = "Island name the machine travels to (default Jungle)",
	Default = Settings.SaberIsland,
	Placeholder = "Jungle",
	Flag = "Walver_SaberIsland",
	Callback = function(v)
		Settings.SaberIsland = tostring(v or "")
	end,
})
Bind("SaberIsland", "Walver_SaberIsland", function(v)
	Settings.SaberIsland = tostring(v or "")
end)
MainTab:AddTextBox({
	Name = "🗡️ Saber NPC",
	Description = "NPC keyword the machine talks to (default Saber Expert)",
	Default = Settings.SaberNpc,
	Placeholder = "Saber Expert",
	Flag = "Walver_SaberNpc",
	Callback = function(v)
		Settings.SaberNpc = tostring(v or "")
	end,
})
Bind("SaberNpc", "Walver_SaberNpc", function(v)
	Settings.SaberNpc = tostring(v or "")
end)
MainTab:AddDropdown({
	Name = "🏃 Race Target",
	Description = "Which race awakening you are going for — the machine shows the checklist and does the travel/talk",
	Options = { "Off", "V2", "V3", "V4" },
	Default = Settings.RaceTarget,
	Flag = "Walver_RaceTarget",
	Callback = function(v)
		if type(v) == "string" then
			Settings.RaceTarget = v
			Settings.RaceStep = 1
		end
	end,
})
Bind("RaceTarget", "Walver_RaceTarget")
MainTab:AddTextBox({
	Name = "🏃 Race Island",
	Description = "Island the trial is on for your version (leave empty to only use the NPC)",
	Default = Settings.RaceIsland,
	Placeholder = "island name",
	Flag = "Walver_RaceIsland",
	Callback = function(v)
		Settings.RaceIsland = tostring(v or "")
	end,
})
Bind("RaceIsland", "Walver_RaceIsland", function(v)
	Settings.RaceIsland = tostring(v or "")
end)
MainTab:AddTextBox({
	Name = "🏃 Race NPC",
	Description = "NPC keyword for the trial (leave empty to only use the island)",
	Default = Settings.RaceNpc,
	Placeholder = "npc name",
	Flag = "Walver_RaceNpc",
	Callback = function(v)
		Settings.RaceNpc = tostring(v or "")
	end,
})
Bind("RaceNpc", "Walver_RaceNpc", function(v)
	Settings.RaceNpc = tostring(v or "")
end)
MainTab:AddToggle({
	Name = "🏃 Run Race Machine",
	Description = "Walks the checklist: travels to the island and talks to the NPC every pass",
	Default = Settings.RaceRunning,
	Flag = "Walver_RaceRunning",
	Callback = function(v)
		Settings.RaceRunning = v
	end,
})
Bind("RaceRunning", "Walver_RaceRunning")
MainTab:AddButton({
	Name = "✅ Race: Next Step",
	Description = "Mark the current checklist step done and move to the next one",
	Callback = function()
		local ok, step = Tools.Utility.RaceNext()
		Notify("🏃 Race machine", ok and ("Next: " .. tostring(step)) or ("No step: " .. tostring(step)), 6)
	end,
})
MainTab:AddButton({
	Name = "🗺️ Where am I in the checklist?",
	Description = "Shows the current race step in a toast",
	Callback = function()
		local step, index, total = Tools.Utility.RaceStep()
		Notify("🏃 Race " .. tostring(Settings.RaceTarget),
			step and (tostring(index) .. "/" .. tostring(total) .. " — " .. tostring(step)) or "Pick a race target first.", 8)
	end,
})
MainTab:AddButton({
	Name = "✅ Saber: Next Step",
	Description = "Mark the current Saber step done (the machine also advances on its own when a step succeeds)",
	Callback = function()
		local ok, label = Tools.Utility.Advance("Saber")
		local step, index, total = Tools.Utility.Current("Saber")
		Notify("🗡️ Auto Saber", ok and (string.format("Step %d/%d — %s", index, total, tostring(step and step.label))) or tostring(label), 8)
	end,
})
MainTab:AddButton({
	Name = "🗺️ Saber: Where am I?",
	Description = "Shows the current Saber step in a toast",
	Callback = function()
		local step, index, total = Tools.Utility.Current("Saber")
		Notify("🗡️ Auto Saber", step and (string.format("%d/%d — %s", index, total, step.label)) or "no checklist", 8)
	end,
})
MainTab:AddToggle({
	Name = "🏃 Race Auto-Advance",
	Description = "Stops the race machine and resets the checklist as soon as the game shows your new race",
	Default = Settings.RaceAutoAdvance,
	Flag = "Walver_RaceAutoAdvance",
	Callback = function(v)
		Settings.RaceAutoAdvance = v
	end,
})
Bind("RaceAutoAdvance", "Walver_RaceAutoAdvance")

MainTab:AddSection("🌾 v3.13 Farm Kit — mode · fast level · endless · gacha · hop")
MainTab:AddDropdown({
	Name = "🎯 Farm Mode",
	Description = "One switch for what to farm: Level / Chest / Fruit / Boss / Nearest / Chest + Fruit (everything else stops)",
	Options = { "Off", "Level", "Chest", "Fruit", "Boss", "Nearest", "Chest + Fruit" },
	Default = Settings.FarmMode,
	Flag = "Walver_FarmMode",
	Callback = function(v)
		if type(v) == "string" then
			Tools.FarmKit.ApplyMode(v)
		end
	end,
})
Bind("FarmMode", "Walver_FarmMode", function(v)
	if type(v) == "string" and v ~= "" then
		Settings.FarmMode = v
	end
end)
MainTab:AddToggle({
	Name = "📈 Fast Level",
	Description = "Quest-farms and spends your stat points until the level cap you set — the Ajjan 'Fast Level' behaviour",
	Default = Settings.FastLevel,
	Flag = "Walver_FastLevel",
	Callback = function(v)
		Settings.FastLevel = v
		if v then
			Tools.FarmKit.ApplyMode("Level")
			Tools.Toast.Show("📈 Fast Level", "Quest farming · stops at level " .. tostring(Settings.FastLevelStop), 4)
		end
	end,
})
Bind("FastLevel", "Walver_FastLevel")
MainTab:AddSlider({
	Name = "📈 Fast Level Stop",
	Description = "Switches Fast Level off when you reach this level (0 = never stop)",
	Min = 0,
	Max = 2700,
	Increment = 50,
	Default = Settings.FastLevelStop,
	Flag = "Walver_FastLevelStop",
	Callback = function(v)
		Settings.FastLevelStop = v
	end,
})
Bind("FastLevelStop", "Walver_FastLevelStop")
MainTab:AddToggle({
	Name = "🔁 Endless (keep everything running)",
	Description = "Re-arms raids, quests and your farm mode if a death, respawn or sea change turns them off",
	Default = Settings.Endless,
	Flag = "Walver_Endless",
	Callback = function(v)
		Settings.Endless = v
	end,
})
Bind("Endless", "Walver_Endless")
MainTab:AddSlider({
	Name = "🧲 Bring Height",
	Description = "How high above your feet brought mobs are placed (Void style)",
	Min = 0,
	Max = 30,
	Increment = 1,
	Default = Settings.BringYOffset,
	Flag = "Walver_BringYOffset",
	Callback = function(v)
		Settings.BringYOffset = v
	end,
})
Bind("BringYOffset", "Walver_BringYOffset")
MainTab:AddSlider({
	Name = "🧲 Bring Max Mobs",
	Description = "How many mobs one bring pass may move",
	Min = 1,
	Max = 30,
	Increment = 1,
	Default = Settings.BringMaxMobs,
	Flag = "Walver_BringMaxMobs",
	Callback = function(v)
		Settings.BringMaxMobs = v
	end,
})
Bind("BringMaxMobs", "Walver_BringMaxMobs")
MainTab:AddToggle({
	Name = "🎲 Auto Gacha",
	Description = "Rolls the fruit gacha (Cousin remote, falling back to the NPC menu) while you are near it",
	Default = Settings.GachaAuto,
	Flag = "Walver_GachaAuto",
	Callback = function(v)
		Settings.GachaAuto = v
		if v then
			Tools.FarmKit.Rolls = 0
		end
	end,
})
Bind("GachaAuto", "Walver_GachaAuto")
MainTab:AddDropdown({
	Name = "🎲 Gacha Mode",
	Description = "Auto = remote then NPC · Remote only = CommF_ Cousin · NPC only = walk up and press its buy button",
	Options = { "Auto", "Remote only", "NPC only" },
	Default = Settings.GachaMode,
	Flag = "Walver_GachaMode",
	Callback = function(v)
		if type(v) == "string" then
			Settings.GachaMode = v
		end
	end,
})
Bind("GachaMode", "Walver_GachaMode")
MainTab:AddSlider({
	Name = "🎲 Gacha Min Money",
	Description = "Do not roll below this much money (0 = no check; skipped when the game hides your money)",
	Min = 0,
	Max = 500000,
	Increment = 5000,
	Default = Settings.GachaMinMoney,
	Flag = "Walver_GachaMinMoney",
	Callback = function(v)
		Settings.GachaMinMoney = v
	end,
})
Bind("GachaMinMoney", "Walver_GachaMinMoney")
MainTab:AddSlider({
	Name = "🎲 Gacha Rolls Max",
	Description = "Stop Auto Gacha after this many rolls (0 = unlimited)",
	Min = 0,
	Max = 100,
	Increment = 1,
	Default = Settings.GachaStopRolls,
	Flag = "Walver_GachaStopRolls",
	Callback = function(v)
		Settings.GachaStopRolls = v
	end,
})
Bind("GachaStopRolls", "Walver_GachaStopRolls")
MainTab:AddButton({
	Name = "🎲 Roll Once",
	Description = "One gacha roll right now, using the mode above",
	Callback = function()
		local ok, reason = Tools.FarmKit.GachaOnce()
		Notify("🎲 Gacha", ok and ("Roll sent (" .. tostring(reason) .. ")") or ("No roll: " .. tostring(reason)), 5)
	end,
})
MainTab:AddDropdown({
	Name = "🌐 Hop Preset",
	Description = "Which public server to choose: lowest players / highest players / newest / random",
	Options = { "Lowest players", "Highest players", "Newest", "Random" },
	Default = Settings.HopPreset,
	Flag = "Walver_HopPreset",
	Callback = function(v)
		if type(v) == "string" then
			Settings.HopPreset = v
		end
	end,
})
Bind("HopPreset", "Walver_HopPreset")
MainTab:AddButton({
	Name = "🌐 Hop With Preset",
	Description = "Hop to a server picked by the preset above",
	Callback = function()
		Tools.FarmKit.Hop(Settings.HopPreset)
	end,
})
MainTab:AddToggle({
	Name = "🖥️ Black Screen",
	Description = "Covers the game with black so the GPU only draws the hub — the NoLag trick",
	Default = Settings.BlackScreen,
	Flag = "Walver_BlackScreen",
	Callback = function(v)
		Settings.BlackScreen = v
		Tools.FarmKit.BlackScreen(v)
	end,
})
Bind("BlackScreen", "Walver_BlackScreen")
MainTab:AddToggle({
	Name = "🧹 Purge Effects",
	Description = "Disables particles, beams and trails around you in passes (big FPS win on phones)",
	Default = Settings.PurgeEffects,
	Flag = "Walver_PurgeEffects",
	Callback = function(v)
		Settings.PurgeEffects = v
	end,
})
Bind("PurgeEffects", "Walver_PurgeEffects")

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


MainTab:AddSection("🧲 Bring Mobs (Void style)")
MainTab:AddSlider({
	Name = "🧲 Bring Offset",
	Description = "How far IN FRONT of you the mobs are placed",
	Min = 5,
	Max = 30,
	Increment = 1,
	Default = Settings.BringOffset,
	Flag = "Walver_BringOffset",
	Callback = function(v)
		Settings.BringOffset = v
	end,
})
Bind("BringOffset", "Walver_BringOffset")
MainTab:AddSlider({
	Name = "👥 Max Mobs Per Pass",
	Description = "Never move more than this many mobs per gather tick",
	Min = 1,
	Max = 50,
	Increment = 1,
	Default = Settings.BringMaxMobs,
	Flag = "Walver_BringMaxMobs",
	Callback = function(v)
		Settings.BringMaxMobs = v
	end,
})
Bind("BringMaxMobs", "Walver_BringMaxMobs")
MainTab:AddSlider({
	Name = "⏱️ Bring Throttle",
	Description = "Seconds between gather passes",
	Min = 0.05,
	Max = 0.5,
	Increment = 0.05,
	Default = Settings.BringThrottle,
	Flag = "Walver_BringThrottle",
	Callback = function(v)
		Settings.BringThrottle = v
	end,
})
Bind("BringThrottle", "Walver_BringThrottle")
MainTab:AddSlider({
	Name = "⬆️ Bring Y Offset",
	Description = "Vertical offset where mobs are placed in front of you",
	Min = 0,
	Max = 20,
	Increment = 1,
	Default = Settings.BringYOffset,
	Flag = "Walver_BringYOffset",
	Callback = function(v)
		Settings.BringYOffset = v
	end,
})
Bind("BringYOffset", "Walver_BringYOffset")
MainTab:AddToggle({
	Name = "👹 Ignore Bosses When Bringing",
	Description = "Bosses/anchored mobs are never teleported (Void Hub guard)",
	Default = Settings.BringIgnoreBosses,
	Flag = "Walver_BringIgnoreBosses",
	Callback = function(v)
		Settings.BringIgnoreBosses = v
	end,
})
Bind("BringIgnoreBosses", "Walver_BringIgnoreBosses")

--// ---- 🎄 CHRISTMAS TAB (sits right below ⚔️ Main)
-- Stored on Tools, not a new local: the chunk is exactly at Roblox's 200 local
-- limit, so every added feature has to reuse a table instead of a name.
Tools.Boot.Mark("tab 🎄 Christmas")
Tools.Christmas.Tab = Window:MakeTab({ Name = "🎄 Christmas", Icon = "gift" })

Tools.Christmas.Tab:AddSection("🎄 Christmas Event (Update 31)")
Tools.Christmas.Tab:AddParagraph(
	"How the route works",
	"While the event is live the North Pole exists in EVERY sea (First: beside Frozen Village | Second: near Cursed Ship | Third: the Candy Cane island in Sea of Treats).\n"
		.. "The hub finds the island from the game's own Locations list, so there are no hardcoded spots and nothing to update when the map changes.\n"
		.. "Turn the ⚔️ Main farm toggles OFF while the Christmas route runs - one character can only do one thing at a time."
)
Tools.Christmas.Tab:AddToggle({
	Name = "🎄 Auto Christmas Event",
	Description = "Runs the whole route below: Krampus > elves > gift boxes > chimneys > presents > shops",
	Default = Settings.ChristmasMaster,
	Flag = "Walver_ChristmasMaster",
	Callback = function(v)
		Settings.ChristmasMaster = v
		SetStatus(v and "🎄 Christmas automation ON - flying to the North Pole" or "🌙 Christmas automation off")
	end,
})
Bind("ChristmasMaster", "Walver_ChristmasMaster")
Tools.Christmas.Tab:AddButton({
	Name = "🧭 Teleport To North Pole",
	Description = "Flies to the island the hub found",
	Callback = function()
		task.spawn(function()
			if Tools.Christmas.GoToPole() then
				Notify("🎄 Christmas", "On the way to the North Pole.", 4)
			else
				Notify("🎄 Christmas", "North Pole not found. If you are standing on it, press 'Mark North Pole Here'.", 7)
			end
		end)
	end,
})
Tools.Christmas.Tab:AddButton({
	Name = "📌 Mark North Pole Here",
	Description = "Use this once if the hub cannot find the island: stand on it, then press",
	Callback = function()
		local root = GetRoot()
		if root then
			Tools.Christmas.Marked = root.Position
			Tools.Christmas.PoleCache = { at = tick(), pos = root.Position }
			Notify("🎄 Christmas", "North Pole pinned to your current position.", 4)
		else
			Notify("🎄 Christmas", "Character not ready yet.", 4)
		end
	end,
})
Tools.Christmas.Tab:AddButton({
	Name = "🧹 Clear North Pole Mark",
	Callback = function()
		Tools.Christmas.Marked = nil
		Tools.Christmas.PoleCache = { at = 0, pos = nil }
		Notify("🎄 Christmas", "Mark cleared - the hub will auto-detect again.", 4)
	end,
})
Tools.Christmas.Tab:AddButton({
	Name = "🎁 Collect Everything (one pass)",
	Description = "Runs a single Christmas pass with the toggles below",
	Callback = function()
		task.spawn(function()
			local ok, err = pcall(Tools.Christmas.Step)
			if not ok then
				RecordError("Christmas", err)
				Notify("🎄 Christmas", "Pass failed: " .. tostring(err), 6)
			else
				Notify("🎄 Christmas", "One pass done - see the status above.", 4)
			end
		end)
	end,
})
Tools.Christmas.Para = Tools.Christmas.Tab:AddParagraph("Christmas status", "Turn on Auto Christmas Event to start.")

Tools.Christmas.Tab:AddSection("🎁 Gifts, Elves & Candy")
Tools.Christmas.Tab:AddToggle({
	Name = "🎁 Auto Collect All Gifts (one switch)",
	Description = "Turns on the Christmas route + free-fruit presents + gift boxes + drop pickups together. Candy-spending options stay OFF",
	Default = false,
	Flag = "Walver_ChristmasGiftsAll",
	Callback = function(v)
		Settings.ChristmasMaster = v
		Settings.ChristmasPresents = v
		Settings.ChristmasGiftBoxes = v
		Settings.ChristmasPickups = v
		-- Keep the individual switches visually in sync with the master.
		pcall(function()
			local flags = Window and Window.Flags
			if not flags then
				return
			end
			for _, name in ipairs({ "Walver_ChristmasMaster", "Walver_ChristmasPresents", "Walver_ChristmasGiftBoxes", "Walver_ChristmasPickups" }) do
				local element = flags[name]
				if element and element.SetValue then
					element:SetValue(v)
				end
			end
		end)
		SetStatus(v and "🎄 Collecting every gift (presents + boxes + drops)" or "🌙 Gift collector off")
	end,
})
Tools.Christmas.Tab:AddToggle({
	Name = "🎁 Free Fruit Presents",
	Description = "Holds the present circle at the big tree and opens any present that spawns",
	Default = Settings.ChristmasPresents,
	Flag = "Walver_ChristmasPresents",
	Callback = function(v)
		Settings.ChristmasPresents = v
	end,
})
Bind("ChristmasPresents", "Walver_ChristmasPresents")
Tools.Christmas.Tab:AddToggle({
	Name = "📦 Break Gift Boxes",
	Description = "Fights the gift boxes scattered around the island (Candy / Ornaments / Stockings / thieves)",
	Default = Settings.ChristmasGiftBoxes,
	Flag = "Walver_ChristmasGiftBoxes",
	Callback = function(v)
		Settings.ChristmasGiftBoxes = v
	end,
})
Bind("ChristmasGiftBoxes", "Walver_ChristmasGiftBoxes")
Tools.Christmas.Tab:AddToggle({
	Name = "🧝 Farm Elves (Candy)",
	Description = "Farms every enemy whose name matches the list below - Elves drop Candy",
	Default = Settings.ChristmasElves,
	Flag = "Walver_ChristmasElves",
	Callback = function(v)
		Settings.ChristmasElves = v
	end,
})
Bind("ChristmasElves", "Walver_ChristmasElves")
Tools.Christmas.Tab:AddTextBox({
	Name = "🧝 Elf Name Parts",
	Description = "Comma separated. Add names here if the event renames its mobs",
	Default = Settings.ChristmasElfNames,
	Placeholder = "Elf, Thief, Festive",
	Flag = "Walver_ChristmasElfNames",
	Callback = function(v)
		Settings.ChristmasElfNames = v
	end,
})
Bind("ChristmasElfNames", "Walver_ChristmasElfNames")
Tools.Christmas.Tab:AddToggle({
	Name = "👹 Fight Krampus",
	Description = "Krampus needs 10 Stockings + 30 Ornaments - the hub fights it whenever it is up",
	Default = Settings.ChristmasKrampus,
	Flag = "Walver_ChristmasKrampus",
	Callback = function(v)
		Settings.ChristmasKrampus = v
	end,
})
Bind("ChristmasKrampus", "Walver_ChristmasKrampus")
Tools.Christmas.Tab:AddToggle({
	Name = "🧺 Pick Up Drops",
	Description = "Walks over Ornaments, Stockings and Candy drops",
	Default = Settings.ChristmasPickups,
	Flag = "Walver_ChristmasPickups",
	Callback = function(v)
		Settings.ChristmasPickups = v
	end,
})
Bind("ChristmasPickups", "Walver_ChristmasPickups")
Tools.Christmas.Tab:AddToggle({
	Name = "🏠 Santa Chimney Deliveries",
	Description = "Tries the chimney route on the island houses (10-70 Candy each). Off by default because the route is timing sensitive",
	Default = Settings.ChristmasChimneys,
	Flag = "Walver_ChristmasChimneys",
	Callback = function(v)
		Settings.ChristmasChimneys = v
	end,
})
Bind("ChristmasChimneys", "Walver_ChristmasChimneys")
Tools.Christmas.Tab:AddTextBox({
	Name = "📦 Gift Box Name Parts",
	Description = "Comma separated names of the breakable boxes",
	Default = Settings.ChristmasBoxNames,
	Placeholder = "Gift Box, Crate",
	Flag = "Walver_ChristmasBoxNames",
	Callback = function(v)
		Settings.ChristmasBoxNames = v
	end,
})
Bind("ChristmasBoxNames", "Walver_ChristmasBoxNames")
Tools.Christmas.Tab:AddSlider({
	Name = "🛫 Christmas Hover Height",
	Description = "How high above elves / boxes / presents the hub hovers",
	Min = 5,
	Max = 60,
	Increment = 1,
	Default = Settings.ChristmasHeight,
	Flag = "Walver_ChristmasHeight",
	Callback = function(v)
		Settings.ChristmasHeight = v
	end,
})
Bind("ChristmasHeight", "Walver_ChristmasHeight")

Tools.Christmas.Tab:AddSection("🛒 Shops & Gacha (spends your candy)")
Tools.Christmas.Tab:AddParagraph(
	"Heads up",
	"These options SPEND Candy: Magic Elf 2x EXP (50), Greedy Elf fragments (50/100), Santa Claws Elf Hat (250) / Santa Hat (500) / Sleigh (1,000), Winter Gacha (250 per roll, 1 hour cooldown). They are OFF by default so nothing is spent unless you ask for it."
)
Tools.Christmas.Tab:AddToggle({
	Name = "🛒 Auto Buy From Candy Shops",
	Description = "Walks to Magic Elf / Greedy Elf / Santa Claws and buys the items ticked below",
	Default = Settings.ChristmasShops,
	Flag = "Walver_ChristmasShops",
	Callback = function(v)
		Settings.ChristmasShops = v
	end,
})
Bind("ChristmasShops", "Walver_ChristmasShops")
Tools.Christmas.Tab:AddToggle({
	Name = "⚡ Buy 2x EXP (50 Candy)",
	Default = Settings.ChristmasShopExp,
	Flag = "Walver_ChristmasShopExp",
	Callback = function(v)
		Settings.ChristmasShopExp = v
	end,
})
Bind("ChristmasShopExp", "Walver_ChristmasShopExp")
Tools.Christmas.Tab:AddToggle({
	Name = "💎 Buy Fragments (50/100 Candy)",
	Default = Settings.ChristmasShopFragments,
	Flag = "Walver_ChristmasShopFragments",
	Callback = function(v)
		Settings.ChristmasShopFragments = v
	end,
})
Bind("ChristmasShopFragments", "Walver_ChristmasShopFragments")
Tools.Christmas.Tab:AddToggle({
	Name = "🎩 Buy Elf / Santa Hat & Sleigh",
	Description = "250 / 500 / 1,000 Candy",
	Default = Settings.ChristmasShopHats,
	Flag = "Walver_ChristmasShopHats",
	Callback = function(v)
		Settings.ChristmasShopHats = v
	end,
})
Bind("ChristmasShopHats", "Walver_ChristmasShopHats")
Tools.Christmas.Tab:AddToggle({
	Name = "🎰 Roll Winter Gacha",
	Description = "Spends 250 Candy per roll. The machine allows one roll per hour",
	Default = Settings.ChristmasGacha,
	Flag = "Walver_ChristmasGacha",
	Callback = function(v)
		Settings.ChristmasGacha = v
	end,
})
Bind("ChristmasGacha", "Walver_ChristmasGacha")

--// ---- 💥 COMBAT TAB ----
Tools.Boot.Mark("tab 💥 Combat")
local CombatTab = Window:MakeTab({ Name = "💥 Combat", Icon = "crosshair" })

CombatTab:AddSection("⚡ v3.12 Combat Kit — Fast Attack · Auto Ken · Aimbot")
CombatTab:AddDropdown({
	Name = "🔁 Kill Aura Preset",
	Description = "One tap sets range, tick, hover, teleport and miss chance together: Balanced / Redz Sphere / Void Aggressive / Legit / Rage",
	Options = { "Balanced", "Redz Sphere", "Void Aggressive", "Legit", "Rage" },
	Default = Settings.KillAuraPreset,
	Flag = "Walver_KillAuraPreset",
	Callback = function(v)
		if type(v) == "string" then
			Tools.Combat.ApplyPreset(v)
		end
	end,
})
Bind("KillAuraPreset", "Walver_KillAuraPreset")
CombatTab:AddToggle({
	Name = "⚡ Fast Attack",
	Description = "Swings your weapon faster than the game's own swing delay while a target is in aura range",
	Default = Settings.FastAttack,
	Flag = "Walver_FastAttack",
	Callback = function(v)
		Settings.FastAttack = v
		if v then
			Tools.Toast.Show("⚡ Fast Attack", "x" .. tostring(Settings.FastAttackRate) .. " · " .. tostring(Settings.FastAttackMode), 3)
		end
	end,
})
Bind("FastAttack", "Walver_FastAttack")
CombatTab:AddSlider({
	Name = "⚡ Fast Attack Rate",
	Description = "Swing multiplier (1 = normal, 10 = fastest). Higher is more detectable",
	Min = 1,
	Max = 10,
	Increment = 1,
	Default = Settings.FastAttackRate,
	Flag = "Walver_FastAttackRate",
	Callback = function(v)
		Settings.FastAttackRate = v
	end,
})
Bind("FastAttackRate", "Walver_FastAttackRate")
CombatTab:AddDropdown({
	Name = "⚡ Fast Attack Mode",
	Description = "Hybrid = Activate then remote · Redz = Activate only · Void = weapon remote only (use this if Activate does nothing)",
	Options = { "Hybrid", "Redz", "Void" },
	Default = Settings.FastAttackMode,
	Flag = "Walver_FastAttackMode",
	Callback = function(v)
		if type(v) == "string" then
			Settings.FastAttackMode = v
		end
	end,
})
Bind("FastAttackMode", "Walver_FastAttackMode")
CombatTab:AddToggle({
	Name = "👁️ Auto Ken (Observation)",
	Description = "Presses your Ken key when an enemy is close, so you do not have to watch for them",
	Default = Settings.AutoKen,
	Flag = "Walver_AutoKen",
	Callback = function(v)
		Settings.AutoKen = v
		if v then
			Tools.Toast.Show("👁️ Auto Ken", string.upper(string.sub(tostring(Settings.AutoKenKey or "K"), 1, 1)) .. " · " .. tostring(Settings.AutoKenMode), 3)
		end
	end,
})
Bind("AutoKen", "Walver_AutoKen")
CombatTab:AddSlider({
	Name = "👁️ Ken Range",
	Description = "Studs: an enemy this close triggers Ken",
	Min = 10,
	Max = 150,
	Increment = 5,
	Default = Settings.AutoKenRange,
	Flag = "Walver_AutoKenRange",
	Callback = function(v)
		Settings.AutoKenRange = v
	end,
})
Bind("AutoKenRange", "Walver_AutoKenRange")
CombatTab:AddDropdown({
	Name = "👁️ Ken Mode",
	Description = "Tap = quick press each cooldown · Hold = keep the key down while an enemy is near · Ken + Dodge = also dash away",
	Options = { "Tap", "Hold", "Ken + Dodge" },
	Default = Settings.AutoKenMode,
	Flag = "Walver_AutoKenMode",
	Callback = function(v)
		if type(v) == "string" then
			Settings.AutoKenMode = v
		end
	end,
})
Bind("AutoKenMode", "Walver_AutoKenMode")
CombatTab:AddTextBox({
	Name = "👁️ Ken Key",
	Description = "The keyboard key your Ken is bound to in Blox Fruits (one letter, default K)",
	Default = Settings.AutoKenKey,
	Placeholder = "K",
	Flag = "Walver_AutoKenKey",
	Callback = function(v)
		local key = string.upper(string.sub(tostring(v or "K"), 1, 1))
		Settings.AutoKenKey = (key ~= "") and key or "K"
	end,
})
Bind("AutoKenKey", "Walver_AutoKenKey", function(v)
	local key = string.upper(string.sub(tostring(v or "K"), 1, 1))
	Settings.AutoKenKey = (key ~= "") and key or "K"
end)
CombatTab:AddSlider({
	Name = "👁️ Ken Cooldown",
	Description = "Seconds between Ken presses (too low just wastes the skill)",
	Min = 0.2,
	Max = 5,
	Increment = 0.2,
	Default = Settings.AutoKenCooldown,
	Flag = "Walver_AutoKenCooldown",
	Callback = function(v)
		Settings.AutoKenCooldown = v
	end,
})
Bind("AutoKenCooldown", "Walver_AutoKenCooldown")

CombatTab:AddSection("🎯 Aimbot v2 (FOV · prediction · camera lock)")
CombatTab:AddToggle({
	Name = "🎯 Aimbot v2",
	Description = "Keeps the camera on the best enemy inside the FOV circle, with velocity lead",
	Default = Settings.Aimbot,
	Flag = "Walver_Aimbot",
	Callback = function(v)
		Settings.Aimbot = v
	end,
})
Bind("Aimbot", "Walver_Aimbot")
CombatTab:AddSlider({
	Name = "🎯 Aimbot FOV (pixels)",
	Description = "Radius of the aim circle from the middle of the screen. 250 is a phone-friendly default",
	Min = 50,
	Max = 800,
	Increment = 25,
	Default = Settings.AimbotFov,
	Flag = "Walver_AimbotFov",
	Callback = function(v)
		Settings.AimbotFov = v
	end,
})
Bind("AimbotFov", "Walver_AimbotFov")
CombatTab:AddSlider({
	Name = "🎯 Prediction",
	Description = "How far ahead of the target's movement to aim (0 = at them, 1 = far ahead)",
	Min = 0,
	Max = 1,
	Increment = 0.05,
	Default = Settings.AimbotPrediction,
	Flag = "Walver_AimbotPrediction",
	Callback = function(v)
		Settings.AimbotPrediction = v
	end,
})
Bind("AimbotPrediction", "Walver_AimbotPrediction")
CombatTab:AddSlider({
	Name = "🎯 Smoothness",
	Description = "0 = snap instantly, 0.9 = glide slowly (smoother looks less robotic)",
	Min = 0,
	Max = 0.9,
	Increment = 0.05,
	Default = Settings.AimbotSmooth,
	Flag = "Walver_AimbotSmooth",
	Callback = function(v)
		Settings.AimbotSmooth = v
	end,
})
Bind("AimbotSmooth", "Walver_AimbotSmooth")
CombatTab:AddDropdown({
	Name = "🎯 Target Part",
	Description = "Head hits hardest · Torso is steadier · Nearest is whatever is closest to the camera",
	Options = { "Head", "Torso", "Nearest" },
	Default = Settings.AimbotPart,
	Flag = "Walver_AimbotPart",
	Callback = function(v)
		if type(v) == "string" then
			Settings.AimbotPart = v
		end
	end,
})
Bind("AimbotPart", "Walver_AimbotPart")
CombatTab:AddToggle({
	Name = "🔒 Camera Lock",
	Description = "Stays on the same target until it dies or leaves the aura range instead of jumping to the nearest",
	Default = Settings.AimbotLock,
	Flag = "Walver_AimbotLock",
	Callback = function(v)
		Settings.AimbotLock = v
		if not v then
			Tools.Combat.Locked = nil
		end
	end,
})
Bind("AimbotLock", "Walver_AimbotLock")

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

CombatTab:AddSection("🛰️ Hover Engine (RedzHub hover-and-kill)")
CombatTab:AddToggle({
	Name = "🛰️ Auto Hover",
	Description = "Keeps you floating at the hover height while Kill Aura / farm runs - attacks land straight down",
	Default = Settings.AutoHover,
	Flag = "Walver_AutoHover",
	Callback = function(v)
		Settings.AutoHover = v
		if not v then
			Tools.Hover.Disable()
		end
	end,
})
Bind("AutoHover", "Walver_AutoHover")
CombatTab:AddDropdown({
	Name = "🛰️ Hover Style",
	Options = { "velocity lock", "cframe lock", "platform" },
	Default = Settings.HoverStyle,
	Flag = "Walver_HoverStyle",
	Callback = function(v)
		Settings.HoverStyle = v
		if Tools.Hover.On then
			Tools.Hover.Disable()
			Tools.Hover.Enable(Settings.HoverHeight)
		end
	end,
})
Bind("HoverStyle", "Walver_HoverStyle")
CombatTab:AddSlider({
	Name = "🛰️ Hover Height",
	Description = "Global hover height above the ground",
	Min = 0,
	Max = 100,
	Increment = 1,
	Default = Settings.HoverHeight,
	Flag = "Walver_HoverHeight",
	Callback = function(v)
		Settings.HoverHeight = v
		Tools.Hover.Height = v
	end,
})
Bind("HoverHeight", "Walver_HoverHeight")
CombatTab:AddSlider({
	Name = "🧲 Anti-Fall Strength",
	Description = "How hard the hover corrects when you get knocked down",
	Min = 0,
	Max = 100,
	Increment = 5,
	Default = Settings.AntiFallStrength,
	Flag = "Walver_AntiFallStrength",
	Callback = function(v)
		Settings.AntiFallStrength = v
	end,
})
Bind("AntiFallStrength", "Walver_AntiFallStrength")
CombatTab:AddDropdown({
	Name = "🚧 Ceiling Handling",
	Options = { "clamp", "teleport above", "ignore" },
	Default = Settings.CeilingHandling,
	Flag = "Walver_CeilingHandling",
	Callback = function(v)
		Settings.CeilingHandling = v
	end,
})
Bind("CeilingHandling", "Walver_CeilingHandling")
CombatTab:AddToggle({
	Name = "↔️ Smooth XZ Follow",
	Description = "Bleeds horizontal drift while hovering so knockback and moving platforms can't slide you off the spot",
	Default = Settings.SmoothXZ,
	Flag = "Walver_SmoothXZ",
	Callback = function(v)
		Settings.SmoothXZ = v
	end,
})
Bind("SmoothXZ", "Walver_SmoothXZ")

CombatTab:AddSection("💥 Kill Aura v2 (sphere + silent hit)")
CombatTab:AddToggle({
	Name = "🎯 Teleport To Target",
	Description = "RedzHub look: float directly above each target before hitting it",
	Default = Settings.AuraTeleportToTarget,
	Flag = "Walver_AuraTeleportToTarget",
	Callback = function(v)
		Settings.AuraTeleportToTarget = v
	end,
})
Bind("AuraTeleportToTarget", "Walver_AuraTeleportToTarget")
CombatTab:AddSlider({
	Name = "⏱️ Per-Enemy Hit Cooldown",
	Description = "Seconds before the same enemy can be hit again",
	Min = 0.2,
	Max = 2,
	Increment = 0.05,
	Default = Settings.AuraPerEnemyCooldown,
	Flag = "Walver_AuraPerEnemyCooldown",
	Callback = function(v)
		Settings.AuraPerEnemyCooldown = v
	end,
})
Bind("AuraPerEnemyCooldown", "Walver_AuraPerEnemyCooldown")
CombatTab:AddSlider({
	Name = "🚀 Hits Per Second Cap",
	Description = "Global cap so the aura never becomes a packet cannon",
	Min = 5,
	Max = 50,
	Increment = 1,
	Default = Settings.AuraHitsPerSecond,
	Flag = "Walver_AuraHitsPerSecond",
	Callback = function(v)
		Settings.AuraHitsPerSecond = v
	end,
})
Bind("AuraHitsPerSecond", "Walver_AuraHitsPerSecond")
CombatTab:AddSlider({
	Name = "🔁 Aura Tick",
	Description = "Seconds between aura scans",
	Min = 0.05,
	Max = 0.5,
	Increment = 0.05,
	Default = Settings.AuraTick,
	Flag = "Walver_AuraTick",
	Callback = function(v)
		Settings.AuraTick = v
	end,
})
Bind("AuraTick", "Walver_AuraTick")
CombatTab:AddToggle({
	Name = "👤 Aura Hits Players",
	Description = "Include other players in the aura sphere (whitelist/friends still respected)",
	Default = Settings.AuraPlayers,
	Flag = "Walver_AuraPlayers",
	Callback = function(v)
		Settings.AuraPlayers = v
	end,
})
Bind("AuraPlayers", "Walver_AuraPlayers")
CombatTab:AddToggle({
	Name = "🛡️ Ignore Same Team",
	Description = "Never hit players on your own team even when Aura Hits Players is on",
	Default = Settings.AuraIgnoreTeam,
	Flag = "Walver_AuraIgnoreTeam",
	Callback = function(v)
		Settings.AuraIgnoreTeam = v
	end,
})
Bind("AuraIgnoreTeam", "Walver_AuraIgnoreTeam")
CombatTab:AddToggle({
	Name = "⚡ Hit Through Combat Remotes",
	Description = "Opt in to silent remote hits. Only enable if your executor's remote list matches this game version - otherwise leaves damage to the equipped weapon",
	Default = Settings.SilentHitRemote,
	Flag = "Walver_SilentHitRemote",
	Callback = function(v)
		Settings.SilentHitRemote = v
		Tools.Hit.Scan()
		Tools.Toast.Show("⚡ Silent Hit", "Hit mode: " .. tostring(Tools.Hit.Mode), 4)
	end,
})
Bind("SilentHitRemote", "Walver_SilentHitRemote")

CombatTab:AddSection("🎯 Aim & Dodge")
CombatTab:AddToggle({
	Name = "🎯 Auto Aim",
	Description = "Aims the camera at the target with velocity lead",
	Default = Settings.AimEnabled,
	Flag = "Walver_AimEnabled",
	Callback = function(v)
		Settings.AimEnabled = v
	end,
})
Bind("AimEnabled", "Walver_AimEnabled")
CombatTab:AddSlider({
	Name = "🎯 Aim Lead",
	Description = "How far ahead of the target's velocity to aim",
	Min = 0,
	Max = 2,
	Increment = 0.1,
	Default = Settings.AimLead,
	Flag = "Walver_AimLead",
	Callback = function(v)
		Settings.AimLead = v
	end,
})
Bind("AimLead", "Walver_AimLead")
CombatTab:AddSlider({
	Name = "🎲 Aim Miss Chance %",
	Description = "Deliberately miss this often so aim does not look robotic",
	Min = 0,
	Max = 30,
	Increment = 1,
	Default = Settings.AimMissChance,
	Flag = "Walver_AimMissChance",
	Callback = function(v)
		Settings.AimMissChance = v
	end,
})
Bind("AimMissChance", "Walver_AimMissChance")
CombatTab:AddToggle({
	Name = "💨 Auto Dodge",
	Description = "When you take damage, dash sideways to break the combo",
	Default = Settings.DodgeEnabled,
	Flag = "Walver_DodgeEnabled",
	Callback = function(v)
		Settings.DodgeEnabled = v
	end,
})
Bind("DodgeEnabled", "Walver_DodgeEnabled")
CombatTab:AddSlider({
	Name = "💨 Dodge Distance",
	Min = 5,
	Max = 60,
	Increment = 5,
	Default = Settings.DodgeDistance,
	Flag = "Walver_DodgeDistance",
	Callback = function(v)
		Settings.DodgeDistance = v
	end,
})
Bind("DodgeDistance", "Walver_DodgeDistance")
CombatTab:AddSlider({
	Name = "⏱️ Dodge Cooldown",
	Min = 0.5,
	Max = 5,
	Increment = 0.5,
	Default = Settings.DodgeCooldown,
	Flag = "Walver_DodgeCooldown",
	Callback = function(v)
		Settings.DodgeCooldown = v
	end,
})
Bind("DodgeCooldown", "Walver_DodgeCooldown")

--// ---- 💀 BOSS TAB ----
Tools.Boot.Mark("tab 💀 Boss")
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
	Description = "Any mob / boss name - partial names work (Band, Sea Sold). Searched in Enemies first, then across the map, so event mobs and bosses that spawn elsewhere work too",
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


BossTab:AddSection("🐋 Leviathan Hunt (Third Sea)")
BossTab:AddParagraph(
	"What the hub does",
	"Leviathan needs: Third Sea, a group of 5+ players, Sea Danger Level 6, then either a Spy bribe (6,000 Fragments over two payments) or a Frozen Dimension sea event.\n"
		.. "Inside the dimension the Frozen Watcher summons it. Break the tails/segments first (the head cannot be hurt before them), then harpoon the Heart that spawns and deliver it to Tiki Outpost within about a minute."
)
BossTab:AddToggle({
	Name = "🐋 Auto Leviathan Hunt",
	Description = "Runs the whole chain: heart > segments > head > watcher > dimension > spy",
	Default = Settings.LeviathanAuto,
	Flag = "Walver_LeviathanAuto",
	Callback = function(v)
		Settings.LeviathanAuto = v
		SetStatus(v and "🐋 Leviathan hunt ON" or "🌙 Leviathan hunt off")
	end,
})
Bind("LeviathanAuto", "Walver_LeviathanAuto")
BossTab:AddToggle({
	Name = "🕵️ Bribe The Spy (Fragments)",
	Description = "Pays the Spy when you have at least the fragment cap below. Never spends below it",
	Default = Settings.LeviathanBribeSpy,
	Flag = "Walver_LeviathanBribeSpy",
	Callback = function(v)
		Settings.LeviathanBribeSpy = v
	end,
})
Bind("LeviathanBribeSpy", "Walver_LeviathanBribeSpy")
BossTab:AddSlider({
	Name = "💎 Fragment Cap For Bribe",
	Description = "Only bribe when you have this many Fragments (two payments total about 6,000)",
	Min = 2000,
	Max = 20000,
	Increment = 500,
	Default = Settings.LeviathanFragmentCap,
	Flag = "Walver_LeviathanFragmentCap",
	Callback = function(v)
		Settings.LeviathanFragmentCap = v
	end,
})
Bind("LeviathanFragmentCap", "Walver_LeviathanFragmentCap")
BossTab:AddToggle({
	Name = "🚚 Auto Deliver The Heart",
	Description = "Harpoons the Heart and flies it to Tiki Outpost (needs a Beast Hunter harpoon)",
	Default = Settings.LeviathanDeliver,
	Flag = "Walver_LeviathanDeliver",
	Callback = function(v)
		Settings.LeviathanDeliver = v
	end,
})
Bind("LeviathanDeliver", "Walver_LeviathanDeliver")
BossTab:AddSlider({
	Name = "🛫 Leviathan Hover Height",
	Description = "How high above a segment / head the hub hovers",
	Min = 10,
	Max = 80,
	Increment = 5,
	Default = Settings.LeviathanHeight,
	Flag = "Walver_LeviathanHeight",
	Callback = function(v)
		Settings.LeviathanHeight = v
	end,
})
Bind("LeviathanHeight", "Walver_LeviathanHeight")
BossTab:AddSlider({
	Name = "⏱️ Leviathan Max Fight (s)",
	Description = "Give up on one segment / head after this long and re-plan",
	Min = 60,
	Max = 1200,
	Increment = 60,
	Default = Settings.LeviathanFightLimit,
	Flag = "Walver_LeviathanFightLimit",
	Callback = function(v)
		Settings.LeviathanFightLimit = v
	end,
})
Bind("LeviathanFightLimit", "Walver_LeviathanFightLimit")
BossTab:AddButton({
	Name = "📊 Check Leviathan Readiness",
	Description = "Shows sea, fragments, players and danger level",
	Callback = function()
		Notify("🐋 Leviathan", Tools.Leviathan.StatusText(), 10)
	end,
})
BossTab:AddButton({
	Name = "🧭 Go To Frozen Dimension",
	Description = "Flies to the dimension if it is up",
	Callback = function()
		task.spawn(function()
			local dimension, part = Tools.FindNearest({ "frozen dimension" }, { maxDepth = 3, maxDist = 8000, maxNodes = 4000 })
			if dimension and part then
				Tools.Safe.Go(part.Position + Vector3.new(0, 10, 0))
				Tools.Interact(dimension)
			else
				Notify("🐋 Leviathan", "No Frozen Dimension right now. Bribe the Spy or keep sailing at Danger 6.", 7)
			end
		end)
	end,
})
BossTab:AddButton({
	Name = "📍 Go To Tiki Outpost",
	Description = "Flies to Tiki Outpost (heart delivery spot)",
	Callback = function()
		task.spawn(function()
			local pos = Tools.Leviathan.TikiPos()
			if pos then
				Tools.Safe.Go(pos + Vector3.new(0, 10, 0))
			else
				Notify("🐋 Leviathan", "Tiki Outpost not found in this server.", 6)
			end
		end)
	end,
})
BossTab:AddButton({
	Name = "⚔️ Attack Leviathan Now",
	Description = "One manual pass: tails/segments first, then the head",
	Callback = function()
		task.spawn(function()
			local segment, segPart = Tools.Leviathan.Segment()
			if segment then
				Tools.Engage(segment, segPart, "Leviathan segment", Settings.LeviathanHeight, Settings.LeviathanFightLimit)
				return
			end
			local head, headPart = Tools.Leviathan.Head()
			if head then
				Tools.Engage(head, headPart, "Leviathan head", Settings.LeviathanHeight, Settings.LeviathanFightLimit)
				return
			end
			Notify("🐋 Leviathan", "No Leviathan in range. Summon it first.", 6)
		end)
	end,
})
Tools.Leviathan.Para = BossTab:AddParagraph("Leviathan status", "Turn on Auto Leviathan Hunt to start.")

--// ---- 🏃 PLAYER TAB ----
Tools.Boot.Mark("tab 🏃 Player")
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
Tools.Boot.Mark("tab 👁️ ESP")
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
	Description = "Highlights every island with its name + distance. Finds island models, and falls back to the game's own location markers so it always works",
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
ESPTab:AddSection("📏 Range & Labels")
ESPTab:AddSlider({
	Name = "📏 ESP Render Distance",
	Description = "Objects farther than this are skipped. Lower = more FPS, higher = more information",
	Min = 300,
	Max = 5000,
	Increment = 100,
	Default = Settings.ESP_MaxDistance,
	Flag = "Walver_ESP_MaxDistance",
	Callback = function(v)
		Settings.ESP_MaxDistance = v
	end,
})
Bind("ESP_MaxDistance", "Walver_ESP_MaxDistance")
ESPTab:AddToggle({
	Name = "📐 Distance In Labels",
	Description = "Shows the distance to every ESP label (e.g. Bandit [42] · 118m)",
	Default = Settings.ESP_ShowDistance,
	Flag = "Walver_ESP_ShowDistance",
	Callback = function(v)
		Settings.ESP_ShowDistance = v
	end,
})
Bind("ESP_ShowDistance", "Walver_ESP_ShowDistance")
ESPTab:AddToggle({
	Name = "⭐ Rare Fruit Alert",
	Description = "Notifies you when a rare fruit (Dragon, Kitsune, Leopard, Dough, Spirit...) spawns in the server",
	Default = Settings.RareFruitAlert,
	Flag = "Walver_RareFruitAlert",
	Callback = function(v)
		Settings.RareFruitAlert = v
	end,
})
Bind("RareFruitAlert", "Walver_RareFruitAlert")
ESPTab:AddButton({
	Name = "🧹 Clear All ESP",
	Callback = function()
		ClearAllESP()
	end,
})

--// ---- 🍒 FRUIT TAB ----
Tools.Boot.Mark("tab 🍒 Fruit")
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
FruitTab:AddSlider({
	Name = "📏 Auto Collect Range",
	Description = "Only fruit/chests within this distance are picked up (keeps the grind on track)",
	Min = 100,
	Max = 5000,
	Increment = 100,
	Default = Settings.CollectRange,
	Flag = "Walver_CollectRange",
	Callback = function(v)
		Settings.CollectRange = v
	end,
})
Bind("CollectRange", "Walver_CollectRange")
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
FruitTab:AddParagraph("💡 Tip", "Enable 🟢 Fruit ESP + 🍒 Auto Collect Fruit and the hub handles the rest. While a farm mode is running the farmer picks fruit/chests up itself (a fruit becomes the top-priority target), so you never get two loops fighting over your character. Picked-up fruits go to your inventory; eat/store them from the normal game menu.")

--// ---- 🍒 SNIPER TAB ----
Tools.Boot.Mark("tab 🍒 Sniper")
Tools.Sniper.Tab = Window:MakeTab({ Name = "🍒 Sniper", Icon = "target" })

Tools.Sniper.Tab:AddSection("📊 Live spawns (Tools.Scan)")
Tools.UI.SniperList = Tools.Sniper.Tab:AddParagraph("Spawns on the ground", "Walking the game surface…")
Tools.Sniper.Tab:AddButton({
	Name = "🔄 Rescan Spawns",
	Description = "Asks the detector for a fresh walk instead of waiting for the timer",
	Callback = function()
		task.spawn(function()
			Tools.Scan.Refresh("sniper button")
			Tools.Sniper.RefreshStock()
			pcall(function()
				Tools.UI.SniperList.DESCRIPTION_LABEL.Text = Tools.Sniper.ListText()
			end)
			Notify("Walver Hub", string.format("Detector: %d fruit spawn(s) in range.", #Tools.Sniper.Candidates()), 4)
		end)
	end,
})

Tools.Sniper.Tab:AddSection("🎯 Snipe")
Tools.Sniper.Tab:AddToggle({
	Name = "🎯 Auto Snipe",
	Description = "Flies to the best spawn in range and fires its prompt (respects the cooldown)",
	Default = Settings.AutoSnipe,
	Flag = "Walver_AutoSnipe",
	Callback = function(v)
		Settings.AutoSnipe = v
	end,
})
Bind("AutoSnipe", "Walver_AutoSnipe")
Tools.Sniper.Tab:AddSlider({
	Name = "📏 Snipe Range",
	Description = "Ignore spawns further away than this",
	Min = 100,
	Max = 5000,
	Increment = 100,
	Default = Settings.SnipeRange,
	Flag = "Walver_SnipeRange",
	Callback = function(v)
		Settings.SnipeRange = v
	end,
})
Bind("SnipeRange", "Walver_SnipeRange")
Tools.Sniper.Tab:AddDropdown({
	Name = "🥇 Minimum Tier",
	Description = "Only snipe this rarity or better",
	Options = { "Any", "Rare", "Legendary", "Mythical" },
	Default = Settings.SnipeTier,
	Flag = "Walver_SnipeTier",
	Callback = function(v)
		Settings.SnipeTier = v
	end,
})
Bind("SnipeTier", "Walver_SnipeTier")
Tools.Sniper.Tab:AddSlider({
	Name = "⏱️ Snipe Cooldown (s)",
	Description = "Minimum gap between two snipes — keeps you from teleport-spamming",
	Min = 1,
	Max = 15,
	Increment = 1,
	Default = Settings.SnipeCooldown,
	Flag = "Walver_SnipeCooldown",
	Callback = function(v)
		Settings.SnipeCooldown = v
	end,
})
Bind("SnipeCooldown", "Walver_SnipeCooldown")
Tools.Sniper.Tab:AddButton({
	Name = "🎯 Snipe Nearest Now",
	Description = "One snipe, right now, regardless of the cooldown",
	Callback = function()
		task.spawn(function()
			if not Tools.Sniper.DetectorUp("fruitModels") then
				Notify("Walver Hub", "detector offline — retry", 5)
				return
			end
			local ok = Tools.Sniper.Snatch()
			Notify("Walver Hub", ok and ("Sniper: " .. tostring(Tools.Sniper.Last)) or tostring(Tools.Sniper.Last), 4)
		end)
	end,
})
Tools.UI.SniperStatus = Tools.Sniper.Tab:AddParagraph("Status", "Sniper: idle")

Tools.Sniper.Tab:AddSection("🏪 Dealer stock")
Tools.UI.StockPara = Tools.Sniper.Tab:AddParagraph("Stock list", "Press 🔄 Refresh Stock with the dealer open.")
Tools.Sniper.Tab:AddButton({
	Name = "🔄 Refresh Stock",
	Description = "Re-reads the stock list from whatever shop GUI is open",
	Callback = function()
		task.spawn(function()
			local list = Tools.Sniper.RefreshStock()
			pcall(function()
				Tools.UI.StockPara.DESCRIPTION_LABEL.Text = Tools.Sniper.StockText()
			end)
			Notify("Walver Hub", string.format("Stock: %d entries (%s).", #list, tostring(Tools.Sniper.StockSource)), 4)
		end)
	end,
})
Tools.Sniper.Tab:AddToggle({
	Name = "🏪 Walk To Dealer When Tier Matches",
	Description = "When the stock has a fruit at or above your tier, go to the dealer and open its prompt",
	Default = Settings.SnipeDealer,
	Flag = "Walver_SnipeDealer",
	Callback = function(v)
		Settings.SnipeDealer = v
	end,
})
Bind("SnipeDealer", "Walver_SnipeDealer")
Tools.Sniper.Tab:AddToggle({
	Name = "🛒 Auto Buy From Dealer",
	Description = "Fires the discovered shop remote for the best stock entry at or above your tier",
	Default = Settings.SnipeBuy,
	Flag = "Walver_SnipeBuy",
	Callback = function(v)
		Settings.SnipeBuy = v
	end,
})
Bind("SnipeBuy", "Walver_SnipeBuy")
Tools.Sniper.Tab:AddDropdown({
	Name = "🧾 Purchase Payload",
	Description = "A remote's name is discoverable, its arguments are not — pick the shape this build expects",
	Options = { "Name", "Name + 1", "Invoke Name" },
	Default = Settings.SnipeBuyPayload,
	Flag = "Walver_SnipeBuyPayload",
	Callback = function(v)
		Settings.SnipeBuyPayload = v
	end,
})
Bind("SnipeBuyPayload", "Walver_SnipeBuyPayload")
Tools.Sniper.Tab:AddSlider({
	Name = "⏱️ Buy Cooldown (s)",
	Description = "Minimum gap between two purchase attempts",
	Min = 2,
	Max = 30,
	Increment = 1,
	Default = Settings.SnipeBuyCooldown,
	Flag = "Walver_SnipeBuyCooldown",
	Callback = function(v)
		Settings.SnipeBuyCooldown = v
	end,
})
Bind("SnipeBuyCooldown", "Walver_SnipeBuyCooldown")
Tools.Sniper.Tab:AddButton({
	Name = "🛒 Buy Best Stock Now",
	Description = "One purchase attempt, then re-reads the stock to verify it worked",
	Callback = function()
		task.spawn(function()
			local target = Tools.Sniper.BuyTarget()
			if not target then
				Notify("Walver Hub", "No stock entry at or above " .. tostring(Settings.SnipeTier or "Any") .. ".", 4)
				return
			end
			local ok = Tools.Sniper.Buy(target.Name)
			Notify("Walver Hub", (ok and "Bought " or "Not bought: ") .. tostring(Tools.Sniper.LastBuy), 5)
		end)
	end,
})
Tools.UI.BuyPara = Tools.Sniper.Tab:AddParagraph("Buy status", "Buy: off")
Tools.Sniper.Tab:AddParagraph("🟥 EXPERIMENTAL — purchase payload", "🟥 The shop remote is **discovered**, but its **arguments** are a guess: the client cannot read a remote's expected payload. So the payload is an explicit dropdown, every attempt is pcall'd and rate-limited, and the result is verified against a fresh stock read — a wrong shape reports *stock unchanged*, it never silently reports success.")

Tools.Sniper.Tab:AddSection("⚠️ Test status")
Tools.Sniper.Tab:AddParagraph("🟢 read / call / write (mock)", "🟢 mock-tested: the spawn list, tier filter, cooldown, prompt firing and stock parsing are covered by the recorded suite in `Tests/v3.2.0-Sniper.md` (read → call → write, plus the detector-offline path). Live behaviour — whether a real spawn answers the prompt — is unverified: no Roblox client in the build environment.")

--// ---- 🌋 WORLD EVENTS TAB ----
Tools.Boot.Mark("tab 🌋 Events")
Tools.Events.Tab = Window:MakeTab({ Name = "🌋 Events", Icon = "globe" })

Tools.Events.Tab:AddSection("🌋 Live events (Tools.Scan)")
Tools.UI.EventList = Tools.Events.Tab:AddParagraph("Events in the world", "Walking the game surface…")
Tools.UI.LightPara = Tools.Events.Tab:AddParagraph("Lighting", "Lighting: reading…")
Tools.Events.Tab:AddButton({
	Name = "🔄 Rescan Events",
	Description = "Forces a detector walk and re-reads the lighting state",
	Callback = function()
		task.spawn(function()
			Tools.Scan.Refresh("events button")
			pcall(function()
				Tools.UI.EventList.DESCRIPTION_LABEL.Text = Tools.Events.ListText()
				Tools.UI.LightPara.DESCRIPTION_LABEL.Text = Tools.Events.LightText()
			end)
			Notify("Walver Hub", string.format("Events: %d live.", #Tools.Events.Live()), 4)
		end)
	end,
})
Tools.Events.Tab:AddButton({
	Name = "🏃 Go To Nearest Event",
	Description = "Walks to the closest detected event model (lighting-only events cannot be walked to)",
	Callback = function()
		task.spawn(function()
			if not Tools.Events.DetectorUp() then
				Notify("Walver Hub", "detector offline — retry", 5)
				return
			end
			local ok = Tools.Events.GoNearest()
			Notify("Walver Hub", (ok and "Went to: " or "Not moved: ") .. tostring(Tools.Events.Last), 5)
		end)
	end,
})

Tools.Events.Tab:AddSection("🔔 Alerts & travel")
Tools.Events.Tab:AddToggle({
	Name = "🔔 Alert On Event Spawn",
	Description = "Toast + log the moment a Kitsune / Meteor / Chalice / Mirage spawn is discovered",
	Default = Settings.EventAlerts,
	Flag = "Walver_EventAlerts",
	Callback = function(v)
		Settings.EventAlerts = v
	end,
})
Bind("EventAlerts", "Walver_EventAlerts")
Tools.Events.Tab:AddDropdown({
	Name = "🕯️ Event Filter",
	Description = "Which events the list and alerts care about",
	Options = { "All", "Kitsune", "Full Moon", "Meteor", "Chalice", "Mirage" },
	Default = Settings.EventFilter,
	Flag = "Walver_EventFilter",
	Callback = function(v)
		Settings.EventFilter = v
	end,
})
Bind("EventFilter", "Walver_EventFilter")
Tools.Events.Tab:AddSlider({
	Name = "📏 Alert Range",
	Description = "Ignore events further away than this",
	Min = 100,
	Max = 5000,
	Increment = 100,
	Default = Settings.EventRange,
	Flag = "Walver_EventRange",
	Callback = function(v)
		Settings.EventRange = v
	end,
})
Bind("EventRange", "Walver_EventRange")
Tools.Events.Tab:AddToggle({
	Name = "🏃 Walk To Events",
	Description = "Keeps walking to the nearest event while one is in range",
	Default = Settings.EventTravel,
	Flag = "Walver_EventTravel",
	Callback = function(v)
		Settings.EventTravel = v
	end,
})
Bind("EventTravel", "Walver_EventTravel")
Tools.Events.Tab:AddSlider({
	Name = "⏱️ Travel Cooldown (s)",
	Description = "Minimum gap between two automatic walks",
	Min = 5,
	Max = 60,
	Increment = 5,
	Default = Settings.EventTravelCooldown,
	Flag = "Walver_EventTravelCooldown",
	Callback = function(v)
		Settings.EventTravelCooldown = v
	end,
})
Bind("EventTravelCooldown", "Walver_EventTravelCooldown")
Tools.UI.EventStatus = Tools.Events.Tab:AddParagraph("Status", "Events: idle")

Tools.Events.Tab:AddSection("⚠️ Test status")
Tools.Events.Tab:AddParagraph("🟢 detect → attempt → verify (mock)", "🟢 mock-tested: event models classified from `Tools.Scan`, filter/range applied, spawn alerts fired through `WatchEvent`, walk-to-property and the offline gate. Lighting: the moon branch is read through `GetLightingState()`; the mock's services are plain tables, so it is proven with an injected `Lighting` child (`Tests/v3.3.0-WorldEvents.md`). Nothing here fires a remote.")

--// ---- 📦 STORAGE TAB ----
Tools.Boot.Mark("tab 📦 Storage")
Tools.Storage.Tab = Window:MakeTab({ Name = "📦 Storage", Icon = "archive" })

Tools.Storage.Tab:AddSection("📦 Bag & dock (Tools.Scan)")
Tools.UI.StorageList = Tools.Storage.Tab:AddParagraph("Fruit in bag", "Reading the backpack…")
Tools.Storage.Tab:AddButton({
	Name = "🔄 Rescan Storage",
	Description = "Re-reads the backpack and looks for the dock/storage again",
	Callback = function()
		task.spawn(function()
			Tools.Scan.Invalidate()
			Tools.Scan.InvalidateState()
			Tools.Scan.Refresh("storage button")
			Tools.Storage.Refresh()
			pcall(function()
				Tools.UI.StorageList.DESCRIPTION_LABEL.Text = Tools.Storage.StatusText()
			end)
			Notify("Walver Hub", string.format("Storage: %d fruit, %s.", #Tools.Storage.Fruits(), Tools.Storage.DetectorText()), 4)
		end)
	end,
})

Tools.Storage.Tab:AddSection("📤 Deposit")
Tools.Storage.Tab:AddToggle({
	Name = "📤 Auto Store Fruit",
	Description = "Keeps depositing until the bag is down to your Keep amount",
	Default = Settings.StorageAuto,
	Flag = "Walver_StorageAuto",
	Callback = function(v)
		Settings.StorageAuto = v
	end,
})
Bind("StorageAuto", "Walver_StorageAuto")
Tools.Storage.Tab:AddSlider({
	Name = "🎒 Keep Fruit In Bag",
	Description = "How many fruit stay in the backpack (lowest rarity is stored first)",
	Min = 0,
	Max = 20,
	Increment = 1,
	Default = Settings.StorageKeep,
	Flag = "Walver_StorageKeep",
	Callback = function(v)
		Settings.StorageKeep = v
	end,
})
Bind("StorageKeep", "Walver_StorageKeep")
Tools.Storage.Tab:AddSlider({
	Name = "⏱️ Store Cooldown (s)",
	Description = "Minimum gap between two deposits",
	Min = 1,
	Max = 15,
	Increment = 1,
	Default = Settings.StorageCooldown,
	Flag = "Walver_StorageCooldown",
	Callback = function(v)
		Settings.StorageCooldown = v
	end,
})
Bind("StorageCooldown", "Walver_StorageCooldown")
Tools.Storage.Tab:AddDropdown({
	Name = "🧾 Store Payload",
	Description = "The store remote is discovered; its arguments are not — pick the shape this build expects",
	Options = { "Name", "Name + 1", "Invoke Name" },
	Default = Settings.StoragePayload,
	Flag = "Walver_StoragePayload",
	Callback = function(v)
		Settings.StoragePayload = v
	end,
})
Bind("StoragePayload", "Walver_StoragePayload")
Tools.Storage.Tab:AddButton({
	Name = "📤 Store One Now",
	Description = "One deposit, then re-reads the bag to verify it worked",
	Callback = function()
		task.spawn(function()
			local fruits = Tools.Storage.Fruits()
			if #fruits == 0 then
				Notify("Walver Hub", "No fruit in the backpack.", 4)
				return
			end
			local ok = Tools.Storage.Store(fruits[1])
			Notify("Walver Hub", (ok and "Stored: " or "Not stored: ") .. tostring(Tools.Storage.Last), 5)
		end)
	end,
})
Tools.UI.StorageStatus = Tools.Storage.Tab:AddParagraph("Status", "Storage: idle")

Tools.Storage.Tab:AddSection("⚠️ Test status")
Tools.Storage.Tab:AddParagraph("🟥 EXPERIMENTAL — store payload", "🟥 The storage remote is **discovered** (`GetStorageState().storageRemote`), but its argument shape cannot be read from the client, so the payload is a dropdown. A wrong shape reports *bag unchanged* instead of pretending. The flow itself is mock-proven (detect → fire once → re-read → verify).")

--// ---- ⛵ BOAT / SAIL TAB ----
Tools.Boot.Mark("tab ⛵ Boat")
Tools.Boat.Tab = Window:MakeTab({ Name = "⛵ Boat", Icon = "navigation" })

Tools.Boat.Tab:AddSection("⛵ Boat & helm (Tools.Scan)")
Tools.UI.BoatPara = Tools.Boat.Tab:AddParagraph("Boat", "Reading the boat…")
Tools.Boat.Tab:AddButton({
	Name = "🔄 Rescan Boat",
	Description = "Re-reads the boat state and looks for the spawn remote again",
	Callback = function()
		task.spawn(function()
			Tools.Scan.Invalidate()
			Tools.Scan.InvalidateState()
			Tools.Scan.Refresh("boat button")
			pcall(function()
				Tools.UI.BoatPara.DESCRIPTION_LABEL.Text = Tools.Boat.StatusText()
			end)
			Notify("Walver Hub", Tools.Boat.StatusText(), 5)
		end)
	end,
})
Tools.Boat.Tab:AddButton({
	Name = "⛵ Spawn Boat Now",
	Description = "Fires the discovered spawn remote",
	Callback = function()
		task.spawn(function()
			local ok = Tools.Boat.Spawn()
			Notify("Walver Hub", (ok and "Spawn: " or "No spawn: ") .. tostring(Tools.Boat.Last), 5)
		end)
	end,
})
Tools.Boat.Tab:AddButton({
	Name = "🕹️ Take The Helm",
	Description = "Walks to the boat and fires its prompt / sits you in the seat",
	Callback = function()
		task.spawn(function()
			local ok = Tools.Boat.Helm()
			Notify("Walver Hub", (ok and "Helm: " or "Helm failed: ") .. tostring(Tools.Boat.Last), 5)
		end)
	end,
})

Tools.Boat.Tab:AddSection("🧭 Auto sail")
Tools.Boat.Tab:AddToggle({
	Name = "🧭 Auto Sail",
	Description = "Spawn → helm → steer to the nearest island → stop on arrival",
	Default = Settings.BoatAuto,
	Flag = "Walver_BoatAuto",
	Callback = function(v)
		Settings.BoatAuto = v
	end,
})
Bind("BoatAuto", "Walver_BoatAuto")
Tools.Boat.Tab:AddDropdown({
	Name = "🧾 Spawn Payload",
	Description = "The spawn remote is discovered; its arguments are not",
	Options = { "None", "Name", "Invoke None" },
	Default = Settings.BoatPayload,
	Flag = "Walver_BoatPayload",
	Callback = function(v)
		Settings.BoatPayload = v
	end,
})
Bind("BoatPayload", "Walver_BoatPayload")
Tools.Boat.Tab:AddSlider({
	Name = "📏 Arrive Distance",
	Description = "Stop and dismount when the island is this close",
	Min = 10,
	Max = 200,
	Increment = 10,
	Default = Settings.BoatArrive,
	Flag = "Walver_BoatArrive",
	Callback = function(v)
		Settings.BoatArrive = v
	end,
})
Bind("BoatArrive", "Walver_BoatArrive")
Tools.Boat.Tab:AddButton({
	Name = "🛑 Stop Sailing",
	Description = "Zeroes the throttle and steer",
	Callback = function()
		task.spawn(function()
			Tools.Boat.Stop()
			Notify("Walver Hub", "Boat stopped.", 4)
		end)
	end,
})

Tools.Boat.Tab:AddSection("⚠️ Test status")
Tools.Boat.Tab:AddParagraph("🟥 EXPERIMENTAL — helm & steer", "🟥 The spawn remote and the boat model are **discovered**, but a boat has no heading remote: it is driven through its `VehicleSeat`. The tab writes `ThrottleFloat`/`SteerFloat` (pcall'd) toward the nearest detected island. The flow is mock-proven; whether a live boat answers those seat properties is not — verify in Third Sea, and use 🛑 Stop Sailing if the boat drifts.")

--// ---- 📈 MASTERY TAB ---- (v3.7.0, tab 5 of the finalization brief)
Tools.Boot.Mark("tab 📈 Mastery")
Tools.Mastery.Tab = Window:MakeTab({ Name = "📈 Mastery", Icon = "award" })

Tools.Mastery.Tab:AddSection("📈 Weapon mastery (Tools.Scan)")
Tools.UI.MasteryPara = Tools.Mastery.Tab:AddParagraph("Mastery", "Reading the equipped weapon…")
Tools.Mastery.Tab:AddButton({
	Name = "🔄 Rescan Mastery",
	Description = "Re-reads the equipped weapon and its mastery attribute",
	Callback = function()
		task.spawn(function()
			Tools.Scan.Invalidate()
			Tools.Scan.InvalidateState()
			Tools.Scan.Refresh("mastery button")
			pcall(function()
				Tools.UI.MasteryPara.DESCRIPTION_LABEL.Text = Tools.Mastery.StatusText()
			end)
			Notify("Walver Hub", Tools.Mastery.StatusText(), 5)
		end)
	end,
})
Tools.Mastery.Tab:AddButton({
	Name = "📈 Start Mastery Farm",
	Description = "Hover-farms with Kill Aura + skills until the target mastery is reached",
	Callback = function()
		task.spawn(function()
			Tools.Mastery.Start()
			Notify("Walver Hub", "Mastery farm armed — target " .. tostring(Settings.MasteryTarget), 4)
		end)
	end,
})
Tools.Mastery.Tab:AddButton({
	Name = "🛑 Stop Mastery Farm",
	Description = "Stops the farm and turns off the Kill Aura it switched on",
	Callback = function()
		task.spawn(function()
			Tools.Mastery.Stop("stopped by button")
			Notify("Walver Hub", "Mastery farm stopped.", 4)
		end)
	end,
})

Tools.Mastery.Tab:AddSection("⚙️ Farm settings")
Tools.Mastery.Tab:AddToggle({
	Name = "📈 Auto Mastery",
	Description = "Keeps farming while the equipped weapon is under the target",
	Default = Settings.MasteryAuto,
	Flag = "Walver_MasteryAuto",
	Callback = function(v)
		Settings.MasteryAuto = v
		Tools.Mastery.Auto = v
	end,
})
Bind("MasteryAuto", "Walver_MasteryAuto")
Tools.Mastery.Tab:AddSlider({
	Name = "🎯 Target mastery",
	Description = "Stop once the equipped weapon reaches this mastery level",
	Min = 10,
	Max = 600,
	Increment = 10,
	Default = Settings.MasteryTarget,
	Flag = "Walver_MasteryTarget",
	Callback = function(v)
		Settings.MasteryTarget = v
	end,
})
Bind("MasteryTarget", "Walver_MasteryTarget")
Tools.Mastery.Tab:AddSlider({
	Name = "☁️ Mastery hover height",
	Description = "Studs above the ground while the mastery farm is running",
	Min = 5,
	Max = 80,
	Increment = 5,
	Default = Settings.MasteryHoverHeight,
	Flag = "Walver_MasteryHoverHeight",
	Callback = function(v)
		Settings.MasteryHoverHeight = v
	end,
})
Bind("MasteryHoverHeight", "Walver_MasteryHoverHeight")
Tools.Mastery.Tab:AddToggle({
	Name = "🌀 Use skills while farming",
	Description = "Fires the configured skill keys together with Kill Aura",
	Default = Settings.MasteryUseSkills,
	Flag = "Walver_MasteryUseSkills",
	Callback = function(v)
		Settings.MasteryUseSkills = v
	end,
})
Bind("MasteryUseSkills", "Walver_MasteryUseSkills")
Tools.Mastery.Tab:AddTextBox({
	Name = "🔤 Weapon name",
	Description = "Leave blank to use the equipped tool",
	Default = Settings.MasteryWeapon,
	Placeholder = "e.g. Dark Blade",
	Flag = "Walver_MasteryWeapon",
	Callback = function(v)
		Settings.MasteryWeapon = v
	end,
})
Bind("MasteryWeapon", "Walver_MasteryWeapon")

Tools.Mastery.Tab:AddSection("⚠️ Test status")
Tools.Mastery.Tab:AddParagraph("🟥 EXPERIMENTAL — the mastery number",
	"🟥 The equipped weapon is read through `Tools.Scan` and the farm (hover + Kill Aura + skills) is mock-proven, but Blox Fruits does not always expose a mastery attribute on the tool. When it does not, the tab says **detector offline — retry** and stops: it never guesses a number or fakes progress. Live-verify in Third Sea with a sword equipped; if the reading stays offline, raise it with the weapon's own mastery UI open.")

--// ---- 🎣 FISHING TAB ---- (v3.8.0, tab 6 of the finalization brief)
Tools.Boot.Mark("tab 🎣 Fishing")
Tools.Fishing.Tab = Window:MakeTab({ Name = "🎣 Fishing", Icon = "fish" })

Tools.Fishing.Tab:AddSection("🎣 Rod, cast & reel (Tools.Scan)")
Tools.UI.FishingPara = Tools.Fishing.Tab:AddParagraph("Fishing", "Reading the rod and the water…")
Tools.Fishing.Tab:AddButton({
	Name = "🔄 Rescan Fishing",
	Description = "Re-reads the rod, the fishing prompt and the cast/reel remotes",
	Callback = function()
		task.spawn(function()
			Tools.Scan.Invalidate()
			Tools.Scan.InvalidateState()
			Tools.Scan.Refresh("fishing button")
			pcall(function()
				Tools.UI.FishingPara.DESCRIPTION_LABEL.Text = Tools.Fishing.StatusText()
			end)
			Notify("Walver Hub", Tools.Fishing.StatusText(), 5)
		end)
	end,
})
Tools.Fishing.Tab:AddButton({
	Name = "🎣 Cast Once",
	Description = "Equips the rod and fires one cast through the discovered path",
	Callback = function()
		task.spawn(function()
			Tools.Fishing.EquipRod()
			local ok = Tools.Fishing.FireCast()
			Notify("Walver Hub", (ok and "Cast: " or "No cast: ") .. tostring(Tools.Fishing.Last), 5)
		end)
	end,
})
Tools.Fishing.Tab:AddButton({
	Name = "🛑 Stop Fishing",
	Description = "Returns the state machine to idle",
	Callback = function()
		task.spawn(function()
			Settings.FishingAuto = false
			pcall(function()
				Library.Flags["Walver_FishingAuto"] = false
			end)
			Tools.Fishing.SetPhase("idle", "stopped by button")
			Notify("Walver Hub", "Fishing stopped.", 4)
		end)
	end,
})

Tools.Fishing.Tab:AddSection("⚙️ Auto fishing")
Tools.Fishing.Tab:AddToggle({
	Name = "🎣 Auto Fish",
	Description = "Equip → cast → wait for the bite → minigame input → reel → repeat",
	Default = Settings.FishingAuto,
	Flag = "Walver_FishingAuto",
	Callback = function(v)
		Settings.FishingAuto = v
	end,
})
Bind("FishingAuto", "Walver_FishingAuto")
Tools.Fishing.Tab:AddDropdown({
	Name = "🪝 Cast Path",
	Description = "Which discovered path fires the cast (prompt/click detector vs remote)",
	Options = { "Auto", "Prompt", "Remote" },
	Default = Settings.FishingCastPath,
	Flag = "Walver_FishingCastPath",
	Callback = function(v)
		Settings.FishingCastPath = v
	end,
})
Bind("FishingCastPath", "Walver_FishingCastPath")
Tools.Fishing.Tab:AddDropdown({
	Name = "🕹️ Minigame Input",
	Description = "How the fishing minigame is played: screen click or the E key",
	Options = { "click", "key" },
	Default = Settings.FishingMinigame,
	Flag = "Walver_FishingMinigame",
	Callback = function(v)
		Settings.FishingMinigame = v
	end,
})
Bind("FishingMinigame", "Walver_FishingMinigame")
Tools.Fishing.Tab:AddSlider({
	Name = "⏱️ Cast Timeout",
	Description = "Seconds without a bite before the cast is counted and repeated",
	Min = 3,
	Max = 30,
	Increment = 1,
	Default = Settings.FishingCastTimeout,
	Flag = "Walver_FishingCastTimeout",
	Callback = function(v)
		Settings.FishingCastTimeout = v
	end,
})
Bind("FishingCastTimeout", "Walver_FishingCastTimeout")
Tools.Fishing.Tab:AddSlider({
	Name = "🔁 Cast Repeat Delay",
	Description = "Pause after a reel before the next cast",
	Min = 0.5,
	Max = 6,
	Increment = 0.5,
	Default = Settings.FishingRepeatDelay,
	Flag = "Walver_FishingRepeatDelay",
	Callback = function(v)
		Settings.FishingRepeatDelay = v
	end,
})
Bind("FishingRepeatDelay", "Walver_FishingRepeatDelay")
Tools.Fishing.Tab:AddTextBox({
	Name = "🔤 Rod name",
	Description = "Leave blank to use whatever rod the detector finds",
	Default = Settings.FishingRod,
	Placeholder = "e.g. Fishing Rod",
	Flag = "Walver_FishingRod",
	Callback = function(v)
		Settings.FishingRod = v
	end,
})
Bind("FishingRod", "Walver_FishingRod")

Tools.Fishing.Tab:AddSection("⚠️ Test status")
Tools.Fishing.Tab:AddParagraph("🟥 EXPERIMENTAL — the bite signal",
	"🟥 Cast and reel go through discovered remotes/prompts, but a bite and the minigame are read from the fishing UI's node names (`bite`, `minigame`, `fishbar`). The phase machine is mock-proven end to end; whether a live Blox Fruits bite exposes one of those names is not. If the status sits on `waiting` and the counter `timeouts` climbs, the bite node is named differently — use 🔄 Rescan and the timeout keeps the loop honest instead of silently idling.")

--// ---- 🤝 TRADING TAB ---- (v3.9.0, tab 7 of the finalization brief)
Tools.Boot.Mark("tab 🤝 Trading")
Tools.Trading.Tab = Window:MakeTab({ Name = "🤝 Trading", Icon = "handshake" })

Tools.Trading.Tab:AddSection("🤝 Requests & security (Tools.Scan)")
Tools.UI.TradingPara = Tools.Trading.Tab:AddParagraph("Trading", "Reading the trade window…")
Tools.Trading.Tab:AddButton({
	Name = "🔄 Rescan Trading",
	Description = "Re-reads the trade window and the accept/decline/send remotes",
	Callback = function()
		task.spawn(function()
			Tools.Scan.Invalidate()
			Tools.Scan.InvalidateState()
			Tools.Scan.Refresh("trading button")
			pcall(function()
				Tools.UI.TradingPara.DESCRIPTION_LABEL.Text = Tools.Trading.StatusText()
			end)
			Notify("Walver Hub", Tools.Trading.StatusText(), 5)
		end)
	end,
})
Tools.Trading.Tab:AddButton({
	Name = "✅ Accept Now",
	Description = "Fires the accept remote for the request on screen (no whitelist check)",
	Callback = function()
		task.spawn(function()
			local state = Tools.Trading.State()
			local ok = Tools.Trading.Accept(state and state.sender or nil)
			Notify("Walver Hub", (ok and "Accepted: " or "No accept: ") .. tostring(Tools.Trading.Last), 5)
		end)
	end,
})
Tools.Trading.Tab:AddButton({
	Name = "⛔ Decline Now",
	Description = "Fires the decline remote for the request on screen",
	Callback = function()
		task.spawn(function()
			local state = Tools.Trading.State()
			local ok = Tools.Trading.Decline(state and state.sender or nil, "manual")
			Notify("Walver Hub", (ok and "Declined: " or "No decline: ") .. tostring(Tools.Trading.Last), 5)
		end)
	end,
})

Tools.Trading.Tab:AddSection("⚙️ Auto trade decisions")
Tools.Trading.Tab:AddToggle({
	Name = "🤝 Auto Accept (whitelisted)",
	Description = "Accepts requests from whitelisted names only. Default OFF: trades move real items",
	Default = Settings.TradingAuto,
	Flag = "Walver_TradingAuto",
	Callback = function(v)
		Settings.TradingAuto = v
	end,
})
Bind("TradingAuto", "Walver_TradingAuto")
Tools.Trading.Tab:AddToggle({
	Name = "⛔ Auto Decline (strangers)",
	Description = "Declines requests from names that are not whitelisted",
	Default = Settings.TradingDecline,
	Flag = "Walver_TradingDecline",
	Callback = function(v)
		Settings.TradingDecline = v
	end,
})
Bind("TradingDecline", "Walver_TradingDecline")
Tools.Trading.Tab:AddDropdown({
	Name = "⚖️ Value Guard",
	Description = "off = whitelist only · equal = refuse a worse deal · profit = only take an upgrade",
	Options = { "off", "equal", "profit" },
	Default = Settings.TradingValueMode,
	Flag = "Walver_TradingValueMode",
	Callback = function(v)
		Settings.TradingValueMode = v
	end,
})
Bind("TradingValueMode", "Walver_TradingValueMode")
Tools.Trading.Tab:AddDropdown({
	Name = "🧾 Trade Payload",
	Description = "The accept/decline remote is discovered; its argument shape is not",
	Options = { "None", "Name", "Invoke None" },
	Default = Settings.TradingPayload,
	Flag = "Walver_TradingPayload",
	Callback = function(v)
		Settings.TradingPayload = v
	end,
})
Bind("TradingPayload", "Walver_TradingPayload")

Tools.Trading.Tab:AddSection("📨 Send a request")
Tools.Trading.Tab:AddTextBox({
	Name = "🎯 Target player",
	Description = "Username for the outgoing trade request",
	Default = Settings.TradingTarget,
	Placeholder = "e.g. SomePlayer",
	Flag = "Walver_TradingTarget",
	Callback = function(v)
		Settings.TradingTarget = v
	end,
})
Bind("TradingTarget", "Walver_TradingTarget")
Tools.Trading.Tab:AddButton({
	Name = "📨 Send Trade Request",
	Description = "Fires the discovered send-trade remote with the target name",
	Callback = function()
		task.spawn(function()
			local ok = Tools.Trading.Request()
			Notify("Walver Hub", (ok and "Sent: " or "Not sent: ") .. tostring(Tools.Trading.Last), 5)
		end)
	end,
})
Tools.Trading.Tab:AddTextBox({
	Name = "➕ Extra whitelist",
	Description = "Comma separated names that may trade with you beyond 🤝 Whitelisted Names",
	Default = Settings.TradingExtraWhitelist,
	Placeholder = "Friend1, Friend2",
	Flag = "Walver_TradingExtraWhitelist",
	Callback = function(v)
		Settings.TradingExtraWhitelist = v
	end,
})
Bind("TradingExtraWhitelist", "Walver_TradingExtraWhitelist")

Tools.Trading.Tab:AddSection("⚠️ Test status")
Tools.Trading.Tab:AddParagraph("🟥 EXPERIMENTAL — offer values",
	"🟥 The trade window, the sender and the accept/decline/send remotes are discovered, and the decision order (whitelist → value guard → fire) is mock-proven. The **value** side reads item names from the two offer panels by their node names (`offer`/`give`/`have` vs `want`/`request`/`receive`); if a live trade UI names them differently the guard sees 0 items and falls back to whitelist-only. Verify in Third Sea with a friend: open a trade and watch the `Offered:`/`requested:` counts in this paragraph.")

--// ---- 📜 QUESTS TAB ---- (v3.10.0, tab 8 of the finalization brief — 8 chains, one runner)
Tools.Boot.Mark("tab 📜 Quests")
Tools.Quests.Tab = Window:MakeTab({ Name = "📜 Quests", Icon = "scroll" })

Tools.Quests.Tab:AddSection("📜 Chain runner (Tools.Scan)")
Tools.UI.QuestsPara = Tools.Quests.Tab:AddParagraph("Quests", "Reading the quest tracker…")
Tools.Quests.Tab:AddButton({
	Name = "🔄 Rescan Quests",
	Description = "Re-reads the quest tracker, the bag and the turn-in remote",
	Callback = function()
		task.spawn(function()
			Tools.Scan.Invalidate()
			Tools.Scan.InvalidateState()
			Tools.Scan.Refresh("quests button")
			pcall(function()
				Tools.UI.QuestsPara.DESCRIPTION_LABEL.Text = Tools.Quests.StatusText()
			end)
			Notify("Walver Hub", Tools.Quests.StatusText(), 6)
		end)
	end,
})

Tools.Quests.Tab:AddSection("⚙️ Chain settings")
Tools.Quests.Tab:AddDropdown({
	Name = "📜 Chain",
	Description = "Yama · Tushita · CDK · Godhuman · Superhuman · Special styles · Race V4 · Awakened fruit",
	Options = { "None", "yama", "tushita", "cdk", "godhuman", "superhuman", "styles", "racev4", "awaken" },
	Default = Settings.QuestsChain,
	Flag = "Walver_QuestsChain",
	Callback = function(v)
		Settings.QuestsChain = v
		Tools.Quests.Last = "chain set to " .. tostring(v)
	end,
})
Bind("QuestsChain", "Walver_QuestsChain")
Tools.Quests.Tab:AddToggle({
	Name = "📜 Auto Quest Runner",
	Description = "Farm → turn in → next step for the selected chain. Never guesses an untracked quest",
	Default = Settings.QuestsAuto,
	Flag = "Walver_QuestsAuto",
	Callback = function(v)
		Settings.QuestsAuto = v
		if not v then
			Tools.Quests.StopFarming("auto turned off")
		end
	end,
})
Bind("QuestsAuto", "Walver_QuestsAuto")
Tools.Quests.Tab:AddDropdown({
	Name = "🧾 Turn-in Payload",
	Description = "The turn-in remote is discovered; its argument shape is not",
	Options = { "None", "Name", "Invoke Name" },
	Default = Settings.QuestsPayload,
	Flag = "Walver_QuestsPayload",
	Callback = function(v)
		Settings.QuestsPayload = v
	end,
})
Bind("QuestsPayload", "Walver_QuestsPayload")
Tools.Quests.Tab:AddSlider({
	Name = "☁️ Quest farm height",
	Description = "Hover height for the mob steps",
	Min = 5,
	Max = 80,
	Increment = 5,
	Default = Settings.QuestsFarmHeight,
	Flag = "Walver_QuestsFarmHeight",
	Callback = function(v)
		Settings.QuestsFarmHeight = v
	end,
})
Bind("QuestsFarmHeight", "Walver_QuestsFarmHeight")
Tools.Quests.Tab:AddSlider({
	Name = "⏱️ Retry delay",
	Description = "Seconds between turn-in / NPC attempts (never a spin loop)",
	Min = 1,
	Max = 15,
	Increment = 1,
	Default = Settings.QuestsRetryDelay,
	Flag = "Walver_QuestsRetryDelay",
	Callback = function(v)
		Settings.QuestsRetryDelay = v
	end,
})
Bind("QuestsRetryDelay", "Walver_QuestsRetryDelay")
Tools.Quests.Tab:AddTextBox({
	Name = "➕ Extra goal patterns",
	Description = "Comma separated bag names that finish the selected chain (e.g. your own weapon names)",
	Default = Settings.QuestsExtraGoals,
	Placeholder = "my sword, dark blade",
	Flag = "Walver_QuestsExtraGoals",
	Callback = function(v)
		Settings.QuestsExtraGoals = v
	end,
})
Bind("QuestsExtraGoals", "Walver_QuestsExtraGoals")
Tools.Quests.Tab:AddButton({
	Name = "🛑 Stop Quest Runner",
	Description = "Stops the runner and turns off the farm it switched on",
	Callback = function()
		task.spawn(function()
			Settings.QuestsAuto = false
			pcall(function()
				Library.Flags["Walver_QuestsAuto"] = false
			end)
			Tools.Quests.StopFarming("stopped by button")
			Notify("Walver Hub", "Quest runner stopped.", 4)
		end)
	end,
})

Tools.Quests.Tab:AddSection("⚠️ Test status")
Tools.Quests.Tab:AddParagraph("🟥 EXPERIMENTAL — the chain steps",
	"🟥 The eight chains are **goal descriptors** (the weapon/style/fruit that ends the chain) plus the NPC words that belong to it — the *steps* come from the live quest tracker (`Defeat <mob> n/m`), never from hardcoded internals. Farming, turn-in and boss-step switching are mock-proven; which NPC starts each chain is not, so with no tracked quest the runner says **no quest tracked — start the chain at its NPC, then this runner takes over** instead of guessing. Verify in Third Sea: accept the first quest of a chain by hand, then turn the runner on and watch the board flip ⏳ → ⚔️ → 📤 → ✅.")

--// ---- 🏴 RAIDS TAB ---- (v3.11.0, tab 9 of the finalization brief — last one)
Tools.Boot.Mark("tab 🏴 Raids")
Tools.Raids.Tab = Window:MakeTab({ Name = "🏴 Raids", Icon = "flag" })

Tools.Raids.Tab:AddSection("🏴 Raid runner (Tools.Scan)")
Tools.UI.RaidsPara = Tools.Raids.Tab:AddParagraph("Raids", "Reading the raid state…")
Tools.Raids.Tab:AddButton({
	Name = "🔄 Rescan Raids",
	Description = "Re-reads the raid model, the boss flag, the chips and the raid remotes",
	Callback = function()
		task.spawn(function()
			Tools.Scan.Invalidate()
			Tools.Scan.InvalidateState()
			Tools.Scan.Refresh("raids button")
			pcall(function()
				Tools.UI.RaidsPara.DESCRIPTION_LABEL.Text = Tools.Raids.StatusText()
			end)
			Notify("Walver Hub", Tools.Raids.StatusText(), 6)
		end)
	end,
})
Tools.Raids.Tab:AddButton({
	Name = "🏴 Enter Raid Now",
	Description = "Fires the discovered enter remote once",
	Callback = function()
		task.spawn(function()
			local ok = Tools.Raids.Fire("enter", Settings.RaidsEnterPayload)
			Notify("Walver Hub", (ok and "Enter: " or "No enter: ") .. tostring(Tools.Raids.Last), 5)
		end)
	end,
})
Tools.Raids.Tab:AddButton({
	Name = "🛑 Stop Raid Runner",
	Description = "Stops the runner and turns off the fight it switched on",
	Callback = function()
		task.spawn(function()
			Settings.RaidsAuto = false
			pcall(function()
				Library.Flags["Walver_RaidsAuto"] = false
			end)
			Tools.Raids.Stop("stopped by button")
			Notify("Walver Hub", "Raid runner stopped.", 4)
		end)
	end,
})

Tools.Raids.Tab:AddSection("⚙️ Auto raid")
Tools.Raids.Tab:AddToggle({
	Name = "🏴 Auto Raid",
	Description = "Buy (optional) → enter → clear waves → boss → reward → repeat",
	Default = Settings.RaidsAuto,
	Flag = "Walver_RaidsAuto",
	Callback = function(v)
		Settings.RaidsAuto = v
		if not v then
			Tools.Raids.Stop("auto turned off")
		end
	end,
})
Bind("RaidsAuto", "Walver_RaidsAuto")
Tools.Raids.Tab:AddDropdown({
	Name = "🏴 Raid Type",
	Description = "Law / Pirate — used for the payload and the status line",
	Options = { "Law", "Pirate" },
	Default = Settings.RaidsType,
	Flag = "Walver_RaidsType",
	Callback = function(v)
		Settings.RaidsType = v
	end,
})
Bind("RaidsType", "Walver_RaidsType")
Tools.Raids.Tab:AddToggle({
	Name = "🎟️ Auto Buy Chips",
	Description = "Fires the discovered chip/purchase remote when you have none",
	Default = Settings.RaidsBuyChips,
	Flag = "Walver_RaidsBuyChips",
	Callback = function(v)
		Settings.RaidsBuyChips = v
	end,
})
Bind("RaidsBuyChips", "Walver_RaidsBuyChips")
Tools.Raids.Tab:AddToggle({
	Name = "🔁 Repeat Raids",
	Description = "Keep going after a completion (off = stop after one)",
	Default = Settings.RaidsRepeat,
	Flag = "Walver_RaidsRepeat",
	Callback = function(v)
		Settings.RaidsRepeat = v
	end,
})
Bind("RaidsRepeat", "Walver_RaidsRepeat")
Tools.Raids.Tab:AddDropdown({
	Name = "🧾 Chip Payload",
	Description = "The chip remote is discovered; its argument shape is not",
	Options = { "None", "Type", "Invoke None" },
	Default = Settings.RaidsChipPayload,
	Flag = "Walver_RaidsChipPayload",
	Callback = function(v)
		Settings.RaidsChipPayload = v
	end,
})
Bind("RaidsChipPayload", "Walver_RaidsChipPayload")
Tools.Raids.Tab:AddDropdown({
	Name = "🧾 Enter Payload",
	Description = "Same for the enter remote",
	Options = { "None", "Type", "Invoke None" },
	Default = Settings.RaidsEnterPayload,
	Flag = "Walver_RaidsEnterPayload",
	Callback = function(v)
		Settings.RaidsEnterPayload = v
	end,
})
Bind("RaidsEnterPayload", "Walver_RaidsEnterPayload")
Tools.Raids.Tab:AddSlider({
	Name = "⏱️ Raid retry delay",
	Description = "Seconds between buy/enter attempts (never a spin loop)",
	Min = 1,
	Max = 20,
	Increment = 1,
	Default = Settings.RaidsRetryDelay,
	Flag = "Walver_RaidsRetryDelay",
	Callback = function(v)
		Settings.RaidsRetryDelay = v
	end,
})
Bind("RaidsRetryDelay", "Walver_RaidsRetryDelay")

Tools.Raids.Tab:AddSection("⚠️ Test status")
Tools.Raids.Tab:AddParagraph("🟥 EXPERIMENTAL — waves & reward",
	"🟥 Entry, the boss flag and the chip count are discovered, and the phase machine (buy → enter → waves → boss → completion → repeat) is mock-proven. Two things a client cannot read: **how many waves are cleared** and **the reward pickup**. The paragraph says so instead of inventing numbers — a raid counts as complete when the raid model disappears, and the toast then reminds you to grab the chest. Verify in Third Sea: enter a Law raid by hand with the runner on and watch phase flip `entering → waves → boss → idle`.")

--// ---- 🗺️ TELEPORT TAB ----
Tools.Boot.Mark("tab 🗺️ Teleport")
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
	Description = "Safe instant teleport: hops to the sky above the island, then drops onto its top surface (never inside it or in the sea)",
	Callback = function()
		task.spawn(function()
			local pos = GetLocationPos(selectedLocation)
			if not pos then
				Notify("Walver Hub", "Location not found in this sea.", 3)
				return
			end
			SetStatus("⚡ Teleporting to: " .. tostring(selectedLocation))
			Tools.Safe.Go(pos, { instant = true })
			Notify("Walver Hub", "Arrived at " .. tostring(selectedLocation), 3)
		end)
	end,
})
TeleportTab:AddButton({
	Name = "🕊️ Tween To Location",
	Description = "Same safe landing, but you watch the flight",
	Callback = function()
		task.spawn(function()
			SetStatus("✈️ Flying to: " .. tostring(selectedLocation))
			local pos = GetLocationPos(selectedLocation)
			if pos then
				Tools.Safe.Go(pos)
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
				MoveNear(root.Position + Vector3.new(0, 3, 5))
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

TeleportTab:AddSection("🛡️ Safe Travel")
TeleportTab:AddParagraph(
	"Never drown again",
	"Every teleport lands on the TOP surface below the marker (raycast), not at the marker itself - that is why you used to arrive inside the island or under it. Long trips jump to the sky above the destination first and drop straight down, so you never cross open water at sea level."
)
TeleportTab:AddToggle({
	Name = "🛡️ Safe Landing",
	Description = "Raycast onto real ground under every teleport / NPC move / fruit pickup. Turn off for the old raw CFrame behaviour",
	Default = Settings.SafeLanding,
	Flag = "Walver_SafeLanding",
	Callback = function(v)
		Settings.SafeLanding = v
	end,
})
Bind("SafeLanding", "Walver_SafeLanding")
TeleportTab:AddToggle({
	Name = "🌊 Water Guard",
	Description = "If you ever end up swimming or under the map, the hub lifts you back to the last solid ground you stood on",
	Default = Settings.WaterGuard,
	Flag = "Walver_WaterGuard",
	Callback = function(v)
		Settings.WaterGuard = v
	end,
})
Bind("WaterGuard", "Walver_WaterGuard")
TeleportTab:AddSlider({
	Name = "🛫 Sky-Hop Height",
	Description = "How high above the destination the hub jumps before dropping down",
	Min = 60,
	Max = 600,
	Increment = 20,
	Default = Settings.SkyHopHeight,
	Flag = "Walver_SkyHopHeight",
	Callback = function(v)
		Settings.SkyHopHeight = v
	end,
})
Bind("SkyHopHeight", "Walver_SkyHopHeight")
TeleportTab:AddSlider({
	Name = "📏 Sky-Hop Distance",
	Description = "Trips longer than this use the sky hop (shorter ones fly straight)",
	Min = 50,
	Max = 2000,
	Increment = 50,
	Default = Settings.SkyHopDistance,
	Flag = "Walver_SkyHopDistance",
	Callback = function(v)
		Settings.SkyHopDistance = v
	end,
})
Bind("SkyHopDistance", "Walver_SkyHopDistance")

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
				MoveNear(root.Position + Vector3.new(0, 3, 5))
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

TeleportTab:AddSection("📍 Waypoints")
TeleportTab:AddTextBox({
	Name = "📍 Waypoint Name",
	Description = "Type a name, stand where you want it, then Save",
	Placeholder = "home",
	Default = Settings.WaypointName,
	Flag = "Walver_WaypointName",
	Callback = function(v)
		Settings.WaypointName = v
	end,
})
Bind("WaypointName", "Walver_WaypointName")
Tools.UI.WaypointPick = TeleportTab:AddDropdown({
	Name = "📍 Saved Waypoints",
	Options = Tools.Waypoints.Names(),
	Default = Tools.Waypoints.Names()[1],
	Flag = "Walver_WaypointPick",
	Callback = function(v)
		Settings.WaypointName = v
	end,
})
Bind("WaypointPick", "Walver_WaypointPick")
TeleportTab:AddButton({
	Name = "💾 Save Waypoint Here",
	Description = "Stores your current position under the name above",
	Callback = function()
		Tools.Waypoints.Save(Settings.WaypointName)
	end,
})
TeleportTab:AddButton({
	Name = "📍 Teleport To Waypoint",
	Callback = function()
		Tools.Waypoints.Teleport(Settings.WaypointName)
	end,
})
TeleportTab:AddButton({
	Name = "🗑️ Delete Waypoint",
	Callback = function()
		Tools.Waypoints.Delete(Settings.WaypointName)
	end,
})

--// ---- 🛒 SHOP TAB ----
Tools.Boot.Mark("tab 🛒 Shop")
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
Tools.Boot.Mark("tab 🔧 Misc")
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
MiscTab:AddToggle({
	Name = "👥 Auto Hop Empty Servers",
	Description = "If the server stays at or below the player count below for 45 s, hops to a busier one",
	Default = Settings.AutoHopAlone,
	Flag = "Walver_AutoHopAlone",
	Callback = function(v)
		Settings.AutoHopAlone = v
	end,
})
Bind("AutoHopAlone", "Walver_AutoHopAlone")
MiscTab:AddSlider({
	Name = "👥 Min Players To Stay",
	Description = "Hop when the server has this many players or fewer",
	Min = 1,
	Max = 10,
	Increment = 1,
	Default = Settings.HopAlonePlayers,
	Flag = "Walver_HopAlonePlayers",
	Callback = function(v)
		Settings.HopAlonePlayers = v
	end,
})
Bind("HopAlonePlayers", "Walver_HopAlonePlayers")

--// ---- 🛡️ SAFETY TAB ----
Tools.Boot.Mark("tab 🛡️ Safety")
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

--// v3.1.1 Survival (always-on watchdog) — cannot be switched off by aura toggles.
SafetyTab:AddToggle({
	Name = "🛡️ Survival watchdog",
	Description = "Always on: HP watchdog, safe-zone snap, auto-heal, anti-death, respawn resume, item guard. Turning it off only sticks after the confirmation below.",
	Default = Settings.SurvivalOn,
	Flag = "Walver_SurvivalOn",
	Callback = function(v)
		if not v and not Settings.SurvivalOffConfirmed then
			Settings.SurvivalOn = true
			pcall(function()
				Library.Flags["Walver_SurvivalOn"] = true
			end)
			Notify("Walver Survival", "Survival stays ON. Power users: set SurvivalOffConfirmed in your config to disable it.", 7)
			return
		end
		Settings.SurvivalOn = v
	end,
})
Bind("SurvivalOn", "Walver_SurvivalOn")
SafetyTab:AddSlider({
	Name = "🛟 Survival escape at HP %",
	Description = "Survival snaps to the safe zone (or Y+offset) at this HP percentage",
	Min = 20,
	Max = 95,
	Increment = 5,
	Default = Settings.SurvivalLowHp,
	Flag = "Walver_SurvivalLowHp",
	Callback = function(v)
		Settings.SurvivalLowHp = v
	end,
})
Bind("SurvivalLowHp", "Walver_SurvivalLowHp")
SafetyTab:AddSlider({
	Name = "💚 Survival resume at HP %",
	Description = "Resume combat at this HP percentage (never below escape + 5)",
	Min = 50,
	Max = 100,
	Increment = 5,
	Default = Settings.SurvivalResumeHp,
	Flag = "Walver_SurvivalResumeHp",
	Callback = function(v)
		Settings.SurvivalResumeHp = v
	end,
})
Bind("SurvivalResumeHp", "Walver_SurvivalResumeHp")
SafetyTab:AddSlider({
	Name = "☁️ Survival escape offset",
	Description = "Studs above the character used when no safe zone is found",
	Min = 100,
	Max = 800,
	Increment = 25,
	Default = Settings.SurvivalEscapeOffset,
	Flag = "Walver_SurvivalEscapeOffset",
	Callback = function(v)
		Settings.SurvivalEscapeOffset = v
	end,
})
Bind("SurvivalEscapeOffset", "Walver_SurvivalEscapeOffset")
SafetyTab:AddToggle({
	Name = "🏠 Prefer safe zone on escape",
	Description = "Snap to the nearest detected safe zone instead of straight up",
	Default = Settings.SurvivalPreferSafe,
	Flag = "Walver_SurvivalPreferSafe",
	Callback = function(v)
		Settings.SurvivalPreferSafe = v
	end,
})
Bind("SurvivalPreferSafe", "Walver_SurvivalPreferSafe")
SafetyTab:AddToggle({
	Name = "💉 Auto-heal below 60%",
	Description = "Use any healing item/fruit in the bag when HP drops under 60%",
	Default = Settings.SurvivalAutoHeal,
	Flag = "Walver_SurvivalAutoHeal",
	Callback = function(v)
		Settings.SurvivalAutoHeal = v
	end,
})
Bind("SurvivalAutoHeal", "Walver_SurvivalAutoHeal")
SafetyTab:AddToggle({
	Name = "🚫 Anti-aggro (no fighting in safe zones)",
	Description = "Never start a fight inside a safe zone or while standing in one",
	Default = Settings.SurvivalAntiAggro,
	Flag = "Walver_SurvivalAntiAggro",
	Callback = function(v)
		Settings.SurvivalAntiAggro = v
	end,
})
Bind("SurvivalAntiAggro", "Walver_SurvivalAntiAggro")
SafetyTab:AddToggle({
	Name = "♻️ Resume automation after respawn",
	Description = "After a death, re-enable the features Survival paused",
	Default = Settings.SurvivalResumeOnDeath,
	Flag = "Walver_SurvivalResumeOnDeath",
	Callback = function(v)
		Settings.SurvivalResumeOnDeath = v
	end,
})
Bind("SurvivalResumeOnDeath", "Walver_SurvivalResumeOnDeath")

--// v3.1.1 Universal Hit Engine
SafetyTab:AddToggle({
	Name = "🧠 Auto-learn hit packet",
	Description = "Listen for 12s to the hit remote your own M1 sends, then replay it",
	Default = Settings.AutoLearn,
	Flag = "Walver_AutoLearn",
	Callback = function(v)
		Settings.AutoLearn = v
		if v then
			Tools.Hit.Learn(12)
		end
	end,
})
Bind("AutoLearn", "Walver_AutoLearn")
SafetyTab:AddButton({
	Name = "🎯 Learn hit packet now (tap M1 next)",
	Description = "Starts a 10s listen window; the first hit remote you fire is saved",
	Callback = function()
		local ok, reason = Tools.Hit.Learn(10)
		Notify("Walver Hit Engine", ok and "Listening — tap M1 once." or tostring(reason), 7)
	end,
})
SafetyTab:AddDropdown({
	Name = "🏝️ First Sea mode",
	Description = "auto = detect from place/level; on = force Sea 1 profile (hover 15-25, melee 6)",
	Options = { "auto", "on", "off" },
	Default = Settings.FirstSeaMode,
	Flag = "Walver_FirstSeaMode",
	Callback = function(v)
		Settings.FirstSeaMode = v
		Tools.Platform.Apply()
	end,
})
Bind("FirstSeaMode", "Walver_FirstSeaMode")
SafetyTab:AddSlider({
	Name = "🥊 Melee engage distance",
	Description = "Fallback step: stand this many studs from the target before clicking",
	Min = 3,
	Max = 15,
	Increment = 1,
	Default = Settings.MeleeEngageDistance,
	Flag = "Walver_MeleeEngageDistance",
	Callback = function(v)
		Settings.MeleeEngageDistance = v
	end,
})
Bind("MeleeEngageDistance", "Walver_MeleeEngageDistance")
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

SafetyTab:AddSection("🧠 Smart Guard (v2.4)")
SafetyTab:AddParagraph(
	"What it does",
	"Three small watchdogs that fix the most common \"the script stopped working\" moments:\n"
		.. "• Anti-Stuck notices when a farm/event loop is on but you have not moved for 2 minutes and re-plans the route.\n"
		.. "• Death Resume clears every stale target when you respawn, so the hub never keeps chasing a dead mob.\n"
		.. "• Lag Guard slows attacks and remote calls when ping is high, because dropped inputs are what really break a farm."
)
SafetyTab:AddToggle({
	Name = "🧠 Anti-Stuck Re-Planning",
	Description = "Cancels a frozen move and picks a fresh target instead of hovering forever",
	Default = Settings.AntiStuck,
	Flag = "Walver_AntiStuck",
	Callback = function(v)
		Settings.AntiStuck = v
	end,
})
Bind("AntiStuck", "Walver_AntiStuck")
SafetyTab:AddToggle({
	Name = "💀 Resume After Death",
	Description = "Pauses cleanly while dead, clears ignored targets and resumes when you respawn",
	Default = Settings.AutoRespawn,
	Flag = "Walver_AutoRespawn",
	Callback = function(v)
		Settings.AutoRespawn = v
	end,
})
Bind("AutoRespawn", "Walver_AutoRespawn")
SafetyTab:AddToggle({
	Name = "📶 Lag Guard",
	Description = "Slows attacks / remote calls when ping stays above the limit (fewer dropped inputs)",
	Default = Settings.LagGuard,
	Flag = "Walver_LagGuard",
	Callback = function(v)
		Settings.LagGuard = v
	end,
})
Bind("LagGuard", "Walver_LagGuard")
SafetyTab:AddSlider({
	Name = "📶 Ping Limit (ms)",
	Description = "Above this ping the hub slows down until the connection recovers",
	Min = 200,
	Max = 1500,
	Increment = 50,
	Default = Settings.PingLimit,
	Flag = "Walver_PingLimit",
	Callback = function(v)
		Settings.PingLimit = v
	end,
})
Bind("PingLimit", "Walver_PingLimit")

SafetyTab:AddParagraph("🛡️ Reminder", "No script is 100% undetectable. Play smart: use humanized attacks, moderate speeds, an alt account, and these safety toggles.")

SafetyTab:AddSection("🤝 Whitelist & Friends")
SafetyTab:AddParagraph(
	"Who is protected",
	"Everyone in this list is never attacked by Kill Aura, Bounty Hunter or the aura filters, and is skipped by Bring Mobs. Friends are included when the friends toggle is on."
)
SafetyTab:AddTextBox({
	Name = "🤝 Whitelisted Names",
	Description = "Comma separated player names",
	Placeholder = "friend1, friend2",
	Default = Settings.WhiteNames,
	Flag = "Walver_WhiteNames",
	Callback = function(v)
		Settings.WhiteNames = v
	end,
})
Bind("WhiteNames", "Walver_WhiteNames")
SafetyTab:AddTextBox({
	Name = "🆔 Whitelisted User IDs",
	Description = "Comma separated numeric IDs (works even after a rename)",
	Placeholder = "1234567, 7654321",
	Default = Settings.WhiteIds,
	Flag = "Walver_WhiteIds",
	Callback = function(v)
		Settings.WhiteIds = v
	end,
})
Bind("WhiteIds", "Walver_WhiteIds")
SafetyTab:AddToggle({
	Name = "🤝 Whitelist Roblox Friends",
	Description = "Anyone on your friends list is protected automatically",
	Default = Settings.WhiteFriends,
	Flag = "Walver_WhiteFriends",
	Callback = function(v)
		Settings.WhiteFriends = v
	end,
})
Bind("WhiteFriends", "Walver_WhiteFriends")

--// ---- ⚙️ SETTINGS TAB ----
Tools.Boot.Mark("tab ⚙️ Settings")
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

SettingsTab:AddSection("🎛️ Walver H7B (UI engine)")
SettingsTab:AddParagraph(
	"Framework",
	"Walver H7B is the built-in framework: glass panels, animated toggles, lazy tabs, status strip, command palette and mobile layout. Legacy keeps the old window if you prefer it or if H7B ever fails to download."
)
SettingsTab:AddTextBox({
	Name = "🖼️ Logo asset id",
	Description = "Paste an uploaded Roblox image id (rbxassetid://123456789) to use a real logo in the floating button. Empty = the built-in drawn W. Applies on the next execute.",
	Default = type(Settings.LogoAssetId) == "string" and Settings.LogoAssetId or "",
	Placeholder = "rbxassetid://0",
	Flag = "Walver_LogoAssetId",
	Callback = function(v)
		Settings.LogoAssetId = tostring(v or "")
	end,
})
Bind("LogoAssetId", "Walver_LogoAssetId", function(v)
	Settings.LogoAssetId = tostring(v or "")
end)
SettingsTab:AddDropdown({
	Name = "🧩 UI Framework",
	Description = "H7B (default) or the legacy window. Switching needs one re-execute to rebuild the UI",
	Options = { "H7B", "Legacy" },
	Default = Settings.UIEngine,
	Flag = "Walver_UIEngine",
	Callback = function(v)
		if type(v) ~= "string" then
			return
		end
		Settings.UIEngine = v
		Tools.Toast.Show("🧩 UI Engine", "Set to " .. v .. " — re-execute the hub to apply.", 5)
	end,
})
Bind("UIEngine", "Walver_UIEngine")
SettingsTab:AddDropdown({
	Name = "🎨 H7B Theme",
	Description = "Redz Violet (default), Walver Dark, Light, Void, Ocean, Blood, Meow, NoLag or Legacy palette",
	Options = { "Redz Violet", "Walver Dark", "Walver Light", "Walver Void", "Walver Ocean", "Walver Blood", "Walver Meow", "Walver NoLag", "Walver Legacy" },
	Default = Settings.H7BTheme,
	Flag = "Walver_H7BTheme",
	Callback = function(v)
		if type(v) ~= "string" then
			return
		end
		Settings.H7BTheme = v
		Settings.Theme = v
		pcall(function()
			Library:SetTheme(v)
		end)
	end,
})
Bind("H7BTheme", "Walver_H7BTheme")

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
		local presets = { ["Nebula Violet"] = "Walver Dark", ["Abyss Ocean"] = "Walver Ocean", ["Ember Gold"] = "Walver Blood", ["Darker"] = "Walver Legacy" }
		pcall(function()
			Library:SetTheme(Tools.UIEngine == "H7B" and (presets[v] or Settings.H7BTheme or "Walver Dark") or v)
		end)
	end,
})
Bind("Theme", "Walver_Theme")
SettingsTab:AddSlider({
	Name = "🔍 UI Scale (%)",
	Min = 60,
	Max = 160,
	Increment = 5,
	Default = Settings.UIScale,
	Flag = "Walver_UIScale",
	Callback = function(v)
		Settings.UIScale = v
		pcall(function()
			if type(Library.SetScale) == "function" then
				Library:SetScale(v)
			else
				Library:SetUIScale(v / 100)
			end
		end)
	end,
})
Bind("UIScale", "Walver_UIScale")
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



--// ---- v2.5 CONFIG / KEYBINDS / PALETTE (Settings tab)
SettingsTab:AddSection("🗂️ Config v3 (profiles + clipboard)")
SettingsTab:AddParagraph(
	"Schema v3",
	"Everything is saved to WalverHub/config_v3.json: auto-save on change, auto-load on join, named profiles, JSON export/import through the clipboard, and a ui block (engine, theme, scale, animations). A v2 file (config_v2.json) or the v1 flag file is read and migrated on first load - RenderDistance -> ESP_MaxDistance, CollectDistance -> CollectRange, AuraRange -> KillAuraRange, HoverHeightFarm -> FarmHeight."
)
SettingsTab:AddToggle({
	Name = "💾 Auto-Save Config",
	Description = "Writes config_v2.json whenever something changes (5s check)",
	Default = Settings.ConfigAutoSave,
	Flag = "Walver_ConfigAutoSave",
	Callback = function(v)
		Settings.ConfigAutoSave = v
	end,
})
Bind("ConfigAutoSave", "Walver_ConfigAutoSave")
SettingsTab:AddToggle({
	Name = "🔁 Auto-Load Config On Join",
	Description = "Reads config_v2.json (or the v1 file) at startup",
	Default = Settings.ConfigAutoLoad,
	Flag = "Walver_ConfigAutoLoad",
	Callback = function(v)
		Settings.ConfigAutoLoad = v
	end,
})
Bind("ConfigAutoLoad", "Walver_ConfigAutoLoad")
SettingsTab:AddTextBox({
	Name = "📛 Profile Name",
	Description = "Name used by Save / Load / Delete below",
	Placeholder = "default",
	Default = Settings.ConfigProfile,
	Flag = "Walver_ConfigProfile",
	Callback = function(v)
		Settings.ConfigProfile = v
	end,
})
Bind("ConfigProfile", "Walver_ConfigProfile")
SettingsTab:AddButton({
	Name = "💾 Save Profile",
	Description = "Snapshots every setting under the profile name",
	Callback = function()
		Tools.Config.SaveProfile(Settings.ConfigProfile)
	end,
})
SettingsTab:AddButton({
	Name = "📂 Load Profile",
	Callback = function()
		Tools.Config.LoadProfile(Settings.ConfigProfile)
	end,
})
SettingsTab:AddButton({
	Name = "🗑️ Delete Profile",
	Callback = function()
		Tools.Config.DeleteProfile(Settings.ConfigProfile)
	end,
})
SettingsTab:AddButton({
	Name = "📤 Export Config To Clipboard",
	Description = "JSON (schema 2) copied to clipboard - paste it anywhere to back it up",
	Callback = function()
		Tools.Config.Export()
	end,
})
SettingsTab:AddButton({
	Name = "📥 Import Config From Clipboard",
	Description = "Accepts schema 3, 2 and 1 JSON and migrates old keys; re-execute to apply everything",
	Callback = function()
		Tools.Config.Import()
	end,
})
SettingsTab:AddButton({
	Name = "♻️ Reset All Settings",
	Description = "Restores every shipped default and clears profiles, keybinds and waypoints",
	Callback = function()
		Tools.Config.ResetAll()
	end,
})

SettingsTab:AddSection("🔎 Feature detection (Tools.Scan)")
Tools.UI.ScanPara = SettingsTab:AddParagraph("Detector", "Walking the game surface…")
SettingsTab:AddSlider({
	Name = "⏱️ Scan Interval (s)",
	Description = "How often names are re-discovered. Lower = faster self-heal, more work",
	Min = 15,
	Max = 300,
	Increment = 5,
	Default = Settings.ScanInterval,
	Flag = "Walver_ScanInterval",
	Callback = function(v)
		Settings.ScanInterval = v
	end,
})
Bind("ScanInterval", "Walver_ScanInterval")
SettingsTab:AddButton({
	Name = "🔄 Rescan Now",
	Description = "Re-walks the game surface and refreshes every detector bucket",
	Callback = function()
		Tools.Scan.Refresh("manual")
		Tools.Hit.Scan()
		Tools.Toast.Show("🔎 Detector", Tools.Scan.StatusText(), 7)
	end,
})

SettingsTab:AddSection("⌨️ Keybinds")
SettingsTab:AddParagraph(
	"Rebindable",
	"Type a Roblox key name (P, K, F, E, H, RightControl, LeftAlt...). Leave a box empty to use the default. Keybinds are saved in config v2."
)
do
	for _, action in ipairs(Tools.Keys.Actions) do
		SettingsTab:AddTextBox({
			Name = "⌨️ " .. action.label,
			Description = "Default: " .. action.dflt,
			Placeholder = action.dflt,
			Default = Settings.Keybinds[action.id] or action.dflt,
			Callback = function(v)
				Tools.Keys.Set(action.id, v)
			end,
		})
	end
end
SettingsTab:AddButton({
	Name = "🔄 Reset Keybinds",
	Callback = function()
		Tools.Keys.Reset()
	end,
})

SettingsTab:AddSection("🔎 Command Palette")
SettingsTab:AddToggle({
	Name = "🔎 Command Palette Enabled",
	Description = "Search any control by name and run it from one box",
	Default = Settings.PaletteOpen,
	Flag = "Walver_PaletteOpen",
	Callback = function(v)
		Settings.PaletteOpen = v
	end,
})
Bind("PaletteOpen", "Walver_PaletteOpen")
SettingsTab:AddTextBox({
	Name = "🔎 Search Control",
	Description = "Type part of a control name (e.g. 'island esp', 'hover', 'gacha') and press Run",
	Placeholder = "island esp",
	Default = Settings.PaletteQuery,
	Flag = "Walver_PaletteQuery",
	Callback = function(v)
		Settings.PaletteQuery = v
	end,
})
Bind("PaletteQuery", "Walver_PaletteQuery")
SettingsTab:AddButton({
	Name = "▶️ Run Palette Search",
	Callback = function()
		Tools.Palette.Run(Settings.PaletteQuery)
	end,
})
SettingsTab:AddButton({
	Name = "🔍 List Palette Matches",
	Description = "Prints every control that matches the search",
	Callback = function()
		local matches = Tools.Palette.Find(Settings.PaletteQuery)
		local lines = {}
		for index, item in ipairs(matches) do
			if index > 12 then
				break
			end
			table.insert(lines, item.kind .. ": " .. item.name .. " (" .. item.tab .. ")")
		end
		Tools.Toast.Show("🔎 Palette", #lines > 0 and table.concat(lines, " | ") or ("Nothing matches '" .. tostring(Settings.PaletteQuery) .. "'"), 8)
	end,
})

--// [30] Config sync (saved flags -> Settings)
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

Tools.Boot.Mark("floating button")
--// [31] Floating toggle button (tap = open/close the UI, drag to move)
task.spawn(function()
	task.wait(0.3)
	if not Alive() then
		return
	end
	local logoAsset = nil
	if type(Settings.LogoAssetId) == "string" and Settings.LogoAssetId ~= "" then
		-- a real uploaded asset: renders on every executor, no custom-asset support needed
		logoAsset = Settings.LogoAssetId
	end
	if not logoAsset then
		-- cache only: the floating button must never make the boot thread wait on a download
		logoAsset = LoadImageAsset("Logo.png", "walver_logo.png")
	end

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

	-- The button itself is ALWAYS a visible TextButton: a custom asset that fails to load
	-- (getcustomasset path invalid, image rejected, slow disk) used to paint an ImageButton with a
	-- transparent background and a missing texture — an invisible logo, i.e. no way back into the UI.
	-- The floating button is the Walver mark itself: violet rounded square + white four-point star
	-- + two violet eyes (Assets/Logo.png). When the executor cannot render a custom asset, the same
	-- mark is DRAWN with frames, so the logo never degrades to a letter.
	local btn = Instance.new("TextButton")
	btn.Text = ""
	btn.Font = Enum.Font.GothamBlack
	btn.TextColor3 = Color3.fromRGB(255, 255, 255)
	btn.BackgroundColor3 = Color3.fromRGB(124, 92, 255)
	btn.BorderSizePixel = 0
	local markWhite = Color3.fromRGB(245, 244, 250)
	local markViolet = Color3.fromRGB(124, 92, 255)
	local function drawMark(parent, show)
		local function shape(name, scaleX, scaleY, posX, posY, color)
			local frame = Instance.new("Frame")
			frame.Name = name
			frame.Size = UDim2.new(scaleX, 0, scaleY, 0)
			frame.Position = UDim2.new(posX, 0, posY, 0)
			frame.BackgroundColor3 = color
			frame.BorderSizePixel = 0
			frame.Visible = show
			frame.Parent = parent
			local corner = Instance.new("UICorner")
			corner.CornerRadius = UDim.new(1, 0)
			corner.Parent = frame
			return frame
		end
		shape("MarkV", 0.30, 0.78, 0.35, 0.11, markWhite)
		shape("MarkH", 0.78, 0.30, 0.11, 0.35, markWhite)
		shape("EyeLeft", 0.075, 0.20, 0.413, 0.40, markViolet)
		shape("EyeRight", 0.075, 0.20, 0.512, 0.40, markViolet)
	end
	if logoAsset then
		-- The downloaded logo is an overlay: if it renders, it covers the W; if it does not, the
		-- letters stay visible and the button is still clickable.
		pcall(function()
			local image = Instance.new("ImageLabel")
			image.Name = "Logo"
			image.Image = logoAsset
			image.BackgroundTransparency = 1
			image.Size = UDim2.new(1, 0, 1, 0)
			image.ZIndex = 2
			image.Parent = btn
			local imageCorner = Instance.new("UICorner")
			imageCorner.CornerRadius = UDim.new(0, 12)
			imageCorner.Parent = image
			Gen.WalverToggleImage = image
		end)
	end
	-- Always draw the vector mark underneath: if the image asset fails to decode, the logo is still
	-- the right shape and colour instead of a blank button.
	pcall(function()
		drawMark(btn, true)
	end)
	if not logoAsset then
		-- no cached PNG yet: use the vector mark now and swap in the real one when (if) the
		-- background download lands. This is a worker thread, so a dead CDN can never stall us.
		Tools.Assets.Load("Logo.png", "walver_logo.png", function(asset)
			pcall(function()
				if Gen.WalverToggleImage and Gen.WalverToggleImage.Parent then
					Gen.WalverToggleImage.Image = asset
					return
				end
				local image = Instance.new("ImageLabel")
				image.Name = "Logo"
				image.Image = asset
				image.BackgroundTransparency = 1
				image.Size = UDim2.new(1, 0, 1, 0)
				image.ZIndex = 2
				image.Parent = btn
				local imageCorner = Instance.new("UICorner")
				imageCorner.CornerRadius = UDim.new(0, 12)
				imageCorner.Parent = image
				Gen.WalverToggleImage = image
			end)
		end)
	end
	pcall(function()
		local image = Gen.WalverToggleImage
		if image then
			-- hide the drawn marks once a real image is on top of them
			for _, name in ipairs({ "MarkV", "MarkH", "EyeLeft", "EyeRight" }) do
				local part = btn:FindFirstChild(name)
				if part then
					part.Visible = false
				end
			end
			image.Visible = true
		end
	end)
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
				pcall(UIFX.ToggleWindow)
			end
			dragging = false
		end
	end)

	-- Touch clients sometimes swallow InputEnded on a dragged GuiButton; these two give the logo a
	-- second and third way to toggle, and the debounce stops a double toggle.
	pcall(function()
		btn.MouseButton1Click:Connect(function()
			pcall(UIFX.ToggleWindow)
		end)
	end)
	pcall(function()
		btn.Activated:Connect(function()
			pcall(UIFX.ToggleWindow)
		end)
	end)
	-- fourth path: some touch stacks only deliver TouchTap on a GuiButton
	pcall(function()
		btn.TouchTap:Connect(function()
			pcall(UIFX.ToggleWindow)
		end)
	end)
	pcall(function()
		btn.InputEnded:Connect(function(input)
			if input and input.UserInputType == Enum.UserInputType.Touch then
				pcall(UIFX.ToggleWindow)
			end
		end)
	end)

	UIFX.ApplyFloating()
end)

--// [30b] Console handle
-- `getgenv().Walver` lets you (and the test harness) inspect and drive the hub from the executor
-- console: Walver.UI.Repair(), Walver.Scan.MissCount, Walver.Diag.Errors, …
pcall(function()
	local target = (getgenv and getgenv()) or _G
	if target then
		Tools.Settings = Settings
		Tools.Diag = Diag
		Tools.Version = VERSION
		-- the UI framework, so the boot trace / status strip can be read from the console
		Tools.Library = Library
		target.Walver = Tools
	end
end)

--// [31a] Emergency panel
-- If the main window cannot be shown (container refused, client wiped it, render failed), the player
-- must still get something usable instead of a dead logo. This panel is built with raw instances, in
-- its own ScreenGui, through the same container ladder — it cannot be broken by the UI framework.
Tools.UI = Tools.UI or {}
function Tools.UI.Emergency(reason)
	if Tools.UI.EmergencyGui and Tools.UI.EmergencyGui.Parent ~= nil then
		if Tools.UI.EmergencyText then
			pcall(function()
				Tools.UI.EmergencyText.Text = "Walver Hub — UI not visible\n" .. tostring(reason or "")
					.. "\n\nTap SHOW WINDOW. If nothing appears, Redraw, then Reload."
			end)
		end
		return Tools.UI.EmergencyGui
	end
	local gui, frame, text
	pcall(function()
		gui = Instance.new("ScreenGui")
		gui.Name = "WalverEmergency"
		gui.ResetOnSpawn = false
		gui.IgnoreGuiInset = true
		gui.DisplayOrder = 2147483647
		local parent = nil
		local function try(inst)
			if inst then
				pcall(function()
					gui.Parent = inst
				end)
				if gui.Parent ~= nil then
					parent = inst
				end
			end
			return parent ~= nil
		end
		do
			local hidden = nil
			pcall(function()
				hidden = gethui and gethui() or nil
			end)
			if not (try(hidden) or try(game:GetService("CoreGui"))
				or try(Player:FindFirstChildOfClass("PlayerGui"))) then
				return
			end
		end
		frame = Instance.new("Frame")
		frame.Name = "Panel"
		frame.Size = UDim2.new(0, 300, 0, 168)
		frame.Position = UDim2.new(0, 16, 0, 120)
		frame.BackgroundColor3 = Color3.fromRGB(12, 14, 20)
		frame.BorderSizePixel = 0
		frame.Parent = gui
		local corner = Instance.new("UICorner")
		corner.CornerRadius = UDim.new(0, 10)
		corner.Parent = frame
		text = Instance.new("TextLabel")
		text.Name = "Info"
		text.BackgroundTransparency = 1
		text.Size = UDim2.new(1, -16, 0, 84)
		text.Position = UDim2.new(0, 8, 0, 8)
		text.Font = Enum.Font.GothamMedium
		text.TextSize = 12
		text.TextWrapped = true
		text.TextXAlignment = Enum.TextXAlignment.Left
		text.TextYAlignment = Enum.TextYAlignment.Top
		text.TextColor3 = Color3.fromRGB(235, 240, 250)
		text.Text = "Walver Hub — UI not visible\n" .. tostring(reason or "")
		text.Parent = frame

		local function makeButton(label, x, onClick)
			local button = Instance.new("TextButton")
			button.Size = UDim2.new(0, 92, 0, 30)
			button.Position = UDim2.new(0, x, 1, -38)
			button.BackgroundColor3 = Color3.fromRGB(46, 52, 74)
			button.BorderSizePixel = 0
			button.Font = Enum.Font.GothamBold
			button.TextSize = 12
			button.TextColor3 = Color3.fromRGB(240, 244, 255)
			button.Text = label
			button.AutoButtonColor = true
			button.Parent = frame
			local c = Instance.new("UICorner")
			c.CornerRadius = UDim.new(0, 8)
			c.Parent = button
			pcall(function()
				button.Activated:Connect(onClick)
			end)
			pcall(function()
				button.MouseButton1Click:Connect(onClick)
			end)
			return button
		end

		makeButton("SHOW WINDOW", 8, function()
			pcall(function()
				local win = Tools.UI and Tools.UI.Window
				if win and win.Minimized then
					win:Minimize()
				end
				if win and win.Tabs and win.Tabs[1] then
					win:Select(win.Tabs[1], true)
				end
				if Library and Library.EnsureMount then
					pcall(Library.EnsureMount)
				end
			end)
		end)
		makeButton("REDRAW", 106, function()
			pcall(function()
				Tools.UI.Repair("emergency panel")
			end)
		end)
		makeButton("RELOAD", 204, function()
			pcall(function()
				Notify("Walver Hub", "Re-execute the loadstring to rebuild the UI from scratch.", 8)
			end)
		end)
	end)
	if gui and gui.Parent ~= nil then
		Tools.UI.EmergencyGui = gui
		Tools.UI.EmergencyText = text
		RecordError("emergency panel", tostring(reason or "UI not visible"))
		return gui
	end
	return nil
end

-- The panel is a last resort only: when the real window is on screen it is removed again.
function Tools.UI.EmergencyCheck()
	local win = Tools.UI and Tools.UI.Window
	local frame = win and (win.Main or win.Root)
	local healthy = frame ~= nil and frame.Parent ~= nil and frame.Visible == true
	if healthy then
		if Tools.UI.EmergencyGui then
			pcall(function()
				Tools.UI.EmergencyGui:Destroy()
			end)
			Tools.UI.EmergencyGui = nil
			Tools.UI.EmergencyText = nil
		end
		return false
	end
	if tick() - (Tools.UI.BootTick or 0) < 10 then
		return false -- still booting: give the normal path a chance first
	end
	local reason
	if not win then
		reason = "window object missing (UI framework failed to build)"
	elseif not frame then
		reason = "window frame missing"
	elseif frame.Parent == nil then
		reason = "window has no parent (container refused it)"
	else
		reason = "window is hidden by the client"
	end
	Tools.UI.Emergency(reason)
	return true
end

--// [31b] Low-HP escape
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

Tools.Boot.Mark("start loops")
--// [32] Start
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

-- Boot results live in a table, not new locals: the main chunk sits on Luau's 200-local ceiling.
Tools.Boot = Tools.Boot or {}
do
	Tools.Boot.Run = { pcall(function()
	-- capture the shipped defaults before anything (config load, flag bindings) can
	-- overwrite a value, so Reset All restores the real defaults.
	Tools.Config.SnapshotDefaults()
	if Settings.ConfigAutoLoad then
		Tools.Config.Load()
	end
	-- Detector first: every other subsystem reads names through it.
	Tools.Scan.Refresh("boot")
	Tools.Platform.Apply()
	Tools.Hit.Scan()
	-- spawned: hookmetamethod can hang or throw on some executors, and boot must reach the UI
	task.spawn(function()
		if not Settings.AutoLearn then
			return
		end
		local ok, reason = Tools.Hit.Learn(12)
		Notify("Walver Hit Engine", ok
			and "Tap M1 once to learn this game's hit packet."
			or ("Auto-learn: " .. tostring(reason)), 8)
	end)
	Tools.Keys.Start()
	Tools.Log.Add("INFO", "v3 core ready: H7B UI, scan detector, hover, config v3, palette, log")
	end) }
	-- A swallowed boot error used to leave the window open on an empty pane with no clue why.
	if not Tools.Boot.Run[1] then
		RecordError("boot", Tools.Boot.Run[2])
		pcall(function()
			Notify("Walver Hub", "Boot step failed: " .. string.sub(tostring(Tools.Boot.Run[2]), 1, 180), 15)
		end)
	end
	Tools.UI.BootError = (not Tools.Boot.Run[1]) and tostring(Tools.Boot.Run[2]) or nil
	Tools.UI.BootTick = tick()
	-- Open on the first tab: Tab:Render only ran from Window:Select, so nothing was ever drawn
	-- until the player clicked a tab by hand.
	Tools.Boot.Mark("render first page")
	Tools.Boot.Select = { pcall(function()
		Window:Select(Window.Tabs[1])
	end) }
	if not Tools.Boot.Select[1] then
		RecordError("select first tab", Tools.Boot.Select[2])
	end
end
task.spawn(Supervise, "Scan", Tools.Scan.Loop)
task.spawn(Supervise, "Sniper", Tools.Sniper.Loop)
task.spawn(Supervise, "Events", Tools.Events.Loop)
task.spawn(Supervise, "Storage", Tools.Storage.Loop)
task.spawn(Supervise, "Boat", Tools.Boat.Loop)
task.spawn(Supervise, "Mastery", Tools.Mastery.Loop)
task.spawn(Supervise, "Fishing", Tools.Fishing.Loop)
task.spawn(Supervise, "Trading", Tools.Trading.Loop)
task.spawn(Supervise, "Quests", Tools.Quests.Loop)
task.spawn(Supervise, "Raids", Tools.Raids.Loop)
task.spawn(Supervise, "Hover", Tools.Hover.Loop)
task.spawn(Supervise, "Bring", Tools.Bring.Loop)
task.spawn(Supervise, "Dodge", Tools.Dodge.Loop)
task.spawn(Supervise, "Fast Attack", Tools.Combat.FastAttackLoop)
task.spawn(Supervise, "Auto Ken", Tools.Combat.KenLoop)
task.spawn(Supervise, "Aimbot", Tools.Combat.AimbotLoop)
task.spawn(Supervise, "Config", Tools.Config.Loop)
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
task.spawn(Supervise, "Fast Level", Tools.FarmKit.FastLevelLoop)
task.spawn(Supervise, "Endless", Tools.FarmKit.EndlessLoop)
task.spawn(Supervise, "Auto Gacha", Tools.FarmKit.GachaLoop)
task.spawn(Supervise, "Farm graphics", Tools.FarmKit.GraphicsLoop)
task.spawn(Supervise, "Auto buy", Tools.Utility.BuyLoop)
task.spawn(Supervise, "Auto Saber", Tools.Utility.SaberLoop)
task.spawn(Supervise, "Race machine", Tools.Utility.RaceLoop)
task.spawn(Supervise, "Sea Lair", Tools.Lair.Loop)
task.spawn(Supervise, "Perf guard", Tools.Perf.Loop)
task.spawn(Supervise, "Staff watch", StaffWatchLoop)
task.spawn(Supervise, "Session refresh", SessionRefreshLoop)
task.spawn(Supervise, "FPS watch", FPSWatchLoop)
task.spawn(Supervise, "Low-HP escape", HealthGuardLoop)
task.spawn(Supervise, "Insurance", Diag.Insure.Loop)
task.spawn(Supervise, "Survival", Tools.Survival.Loop)

-- v2.4 engines. The hooks let the new loops see the farm modes without the
-- engines having to be declared after them (Lua locals are not hoisted).
--   Farming : the classic ⚔️ Main / 💀 Boss farm modes (used by Smart Guard).
--   Busy    : "is anything else already driving the character?" (event loops).
Tools.Hooks.Farming = function()
	return AnyFarmActive()
end
Tools.Hooks.Kills = function()
	return SessionStats.Kills
end
Tools.Hooks.Busy = function(tag)
	if AnyFarmActive() then
		return true
	end
	if tag == "🎄 Christmas" then
		return Settings.LeviathanAuto
	end
	if tag == "🐋 Leviathan" then
		return Settings.ChristmasMaster
	end
	return false
end
task.spawn(Supervise, "Christmas", Tools.Christmas.Loop)
task.spawn(Supervise, "Leviathan", Tools.Leviathan.Loop)
task.spawn(Supervise, "Smart guard", Tools.Guard.Loop)

-- Live Info tab updater (status / profile / server) — Void-hub style.
local lastDiagAt = 0
local lastUiCheck = 0
task.spawn(function()
	while Alive() do
		-- Idle watchdog
		if tick() - HubStatusTime > 3 then
			HubStatus = "🌙 Idle — turn on Auto Farm / Kill Aura / Collect in the tabs"
		end
		-- UI watchdog: a window can never sit on an empty or hidden page. If no tab is selected, or
		-- the selected page is invisible, the first tab is put back on screen.
		if tick() - (lastUiCheck or 0) >= 2 then
			lastUiCheck = tick()
			pcall(function()
				-- 0) the ScreenGui container itself (a client can rebuild/clear CoreGui)
				if Library and Library.EnsureMount then
					pcall(Library.EnsureMount)
				end
				local win = Tools.UI and Tools.UI.Window
				if not win then
					return
				end
				-- 1) the window frame must still be inside the container, and on screen
				local frame = win.Main or win.Root
				if frame then
					if frame.Parent == nil and Library and Library.Root then
						pcall(function()
							frame.Parent = Library.Root
						end)
					end
					if not win.Minimized and frame.Visible ~= true then
						pcall(function()
							frame.Visible = true
						end)
					end
				end
				-- 1b) last resort: if 10 s after boot the window still is not on screen, show the
				-- emergency panel so the player is never left with a dead logo.
				pcall(Tools.UI.EmergencyCheck)
				-- 2) a page must be visible
				if not win.Tabs or #win.Tabs == 0 then
					return
				end
				local selected = win.Selected
				if not selected then
					win:Select(win.Tabs[1], true)
				elseif not win.Minimized and selected.Page and selected.Page.Visible ~= true then
					win:Select(selected, true)
				end
			end)
		end

		-- Detector miss never disables a feature any more: it shows this chip and the hit chain
		-- keeps working (tool -> click -> melee -> skills).
		local chipText = Tools.StatusChips()
		pcall(function()
			statusPara.DESCRIPTION_LABEL.Text = HubStatus .. chipText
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
				"⏸ Automation: " .. (Settings.Paused and "⏸ PAUSED" or "▶️ running") .. "   👥 Empty-server hop: " .. onOff(Settings.AutoHopAlone),
			}
			protectPara.DESCRIPTION_LABEL.Text = table.concat(lines, "\n")
		end)

		pcall(function()
			if Tools.UI and Tools.UI.LogPara then
				Tools.UI.LogPara.DESCRIPTION_LABEL.Text = Tools.Log.Text(10)
			end
		end)
		pcall(function()
			if Tools.UI and Tools.UI.ScanPara and Tools.Scan and Tools.Scan.StatusText then
				Tools.UI.ScanPara.DESCRIPTION_LABEL.Text = Tools.Scan.StatusText()
			end
		end)
		pcall(function()
			if Tools.UI and Tools.UI.SniperList and Tools.Sniper and Tools.Sniper.ListText then
				Tools.UI.SniperList.DESCRIPTION_LABEL.Text = Tools.Sniper.ListText()
			end
		end)
		pcall(function()
			if Tools.UI and Tools.UI.SniperStatus and Tools.Sniper and Tools.Sniper.StatusText then
				Tools.UI.SniperStatus.DESCRIPTION_LABEL.Text = Tools.Sniper.StatusText()
			end
		end)
		pcall(function()
			if Tools.UI and Tools.UI.BuyPara and Tools.Sniper and Tools.Sniper.BuyText then
				Tools.UI.BuyPara.DESCRIPTION_LABEL.Text = Tools.Sniper.BuyText()
			end
		end)
		pcall(function()
			if Tools.UI and Tools.UI.EventList and Tools.Events and Tools.Events.ListText then
				Tools.UI.EventList.DESCRIPTION_LABEL.Text = Tools.Events.ListText()
				Tools.UI.LightPara.DESCRIPTION_LABEL.Text = Tools.Events.LightText()
				Tools.UI.EventStatus.DESCRIPTION_LABEL.Text = Tools.Events.StatusText()
			end
		end)
		pcall(function()
			if Tools.UI and Tools.UI.StorageList and Tools.Storage and Tools.Storage.StatusText then
				Tools.UI.StorageList.DESCRIPTION_LABEL.Text = Tools.Storage.StatusText()
				Tools.UI.StorageStatus.DESCRIPTION_LABEL.Text = Tools.Storage.StatusText()
			end
		end)
		pcall(function()
			if Tools.UI and Tools.UI.BoatPara and Tools.Boat and Tools.Boat.StatusText then
				Tools.UI.BoatPara.DESCRIPTION_LABEL.Text = Tools.Boat.StatusText()
			end
		end)
		pcall(function()
			if Tools.UI and Tools.UI.MasteryPara and Tools.Mastery and Tools.Mastery.StatusText then
				Tools.UI.MasteryPara.DESCRIPTION_LABEL.Text = Tools.Mastery.StatusText()
			end
		end)
		pcall(function()
			if Tools.UI and Tools.UI.FishingPara and Tools.Fishing and Tools.Fishing.StatusText then
				Tools.UI.FishingPara.DESCRIPTION_LABEL.Text = Tools.Fishing.StatusText()
			end
		end)
		pcall(function()
			if Tools.UI and Tools.UI.TradingPara and Tools.Trading and Tools.Trading.StatusText then
				Tools.UI.TradingPara.DESCRIPTION_LABEL.Text = Tools.Trading.StatusText()
			end
		end)
		pcall(function()
			if Tools.UI and Tools.UI.QuestsPara and Tools.Quests and Tools.Quests.StatusText then
				Tools.UI.QuestsPara.DESCRIPTION_LABEL.Text = Tools.Quests.StatusText()
			end
		end)
		pcall(function()
			if Tools.UI and Tools.UI.RaidsPara and Tools.Raids and Tools.Raids.StatusText then
				Tools.UI.RaidsPara.DESCRIPTION_LABEL.Text = Tools.Raids.StatusText()
			end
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

Tools.Boot.Finish()
SetStatus("🌙 Idle — turn on Auto Farm (⚔️ Main), the 🎄 Christmas route, or 🐋 Leviathan (" .. SeaNames[CurrentSea] .. ")")
Notify("Walver Hub", "Loaded " .. VERSION .. " in " .. SeaNames[CurrentSea] .. "! Tap the floating logo to open/close.", 6)
warn("[Walver Hub] Loaded " .. VERSION .. " for " .. Player.Name .. " via " .. HubInfo.Executor .. " | " .. SeaNames[CurrentSea])

return Settings
