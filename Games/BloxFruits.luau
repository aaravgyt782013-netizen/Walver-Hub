--// ============================================================================
--//  WALVER HUB  |  BLOX FRUITS
--//  Standalone hub for Delta / any executor with HttpGet + loadstring.
--//  Loaded by main.luau, which passes: (fetcher, Settings)
--// ----------------------------------------------------------------------------
--//  Tabs: Main | Boss | Player | ESP | Fruit | Teleport | Shop | Settings
--// ============================================================================

--// [1] Bootstrap ----------------------------------------------------------------
local fetcher, LoaderSettings = ...
LoaderSettings = LoaderSettings or {}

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

--// [3] Session (re-executing stops the old loops) ------------------------------
local Gen = (getgenv or getrenv or getfenv)()
local Session = (Gen.WalverHubSession or 0) + 1
Gen.WalverHubSession = Session

local function Alive()
	return Gen.WalverHubSession == Session
end

--// [4] Settings ----------------------------------------------------------------
local Settings = {
	-- Farming
	AutoFarmLevel = false,
	AutoFarmNearest = false,
	AutoBoss = false,
	BossName = "None",
	AutoElite = false,
	AutoSeaBeast = false,
	AutoKillMob = false,
	KillMobName = "",
	AutoClick = true,
	BringMobs = false,
	BringDistance = 200,
	FarmHeight = 15,
	UseSkills = false,
	SkillKeys = { Z = true, X = true, C = true, V = true, F = true },
	Weapon = "None",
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
	-- Collect
	AutoCollectFruit = false,
	AutoCollectChest = false,
	-- Misc
	TweenSpeed = 350,
	AttackDelayTenths = 2,
	AntiAFK = true,
}

--// [5] Game data ---------------------------------------------------------------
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
				if type(entry.Task) == "table" then
					for _, count in pairs(entry.Task) do
						taskCount = taskCount + (tonumber(count) or 0)
					end
				end
				table.insert(QuestList, {
					Quest = questName,
					Name = entry.Name,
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

-- Bosses the hub knows about. "Refresh Bosses" adds whatever spawns in-server.
local BossList = {
	"Diamond", "Jeremy", "Fajita", "Deandre", "Diablo", "Darkbeard", "Core",
	"Cake Prince", "Dough King", "Tide Keeper", "Flamingo", "Phoenix",
	"Vice Admiral", "Greybeard", "Captain Elephant", "Saber Expert",
	"Marine Lieutenant", "Elite Skeleton", "Elite Pirate", "Elite Marine",
}
local BossSet = {}
for _, name in ipairs(BossList) do
	BossSet[name] = true
end

--// [6] Core helpers ------------------------------------------------------------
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

--// [7] Map helpers -------------------------------------------------------------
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

--// [8] Remotes -----------------------------------------------------------------
local function InvokeCommF(...)
	if not CommF_ then
		return nil
	end
	local args = { ... }
	local ok, res = pcall(function()
		return CommF_:InvokeServer(table.unpack(args))
	end)
	if ok then
		return res
	end
	return nil
end

--// [9] NPCs --------------------------------------------------------------------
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

--// [10] Movement: smooth tween -------------------------------------------------
local function TweenTo(pos, speed, timeout)
	speed = speed or Settings.TweenSpeed
	timeout = timeout or 15
	local startTick = tick()
	while Alive() do
		local char = GetCharacter()
		local hrp = GetRoot(char)
		local hum = GetHumanoid(char)
		if not char or not hrp or not hum or hum.Health <= 0 then
			return false
		end
		local delta = pos - hrp.Position
		local dist = delta.Magnitude
		if dist <= 4 then
			return true
		end
		if tick() - startTick > timeout then
			return false
		end
		local dt = RunService.Heartbeat:Wait()
		if not dt or dt == 0 then
			dt = 1 / 60
		end
		local step = math.min(dist, speed * dt)
		hrp.CFrame = CFrame.lookAt(hrp.Position + (delta / dist) * step, pos)
	end
	return false
end

--// [11] Quest logic ------------------------------------------------------------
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
	InvokeCommF("AbandonQuest")
	local npcName = NPCByQuest[quest.Quest]
	local npc = npcName and FindNPCByName(npcName)
	if npc then
		local root = EnemyRoot(npc)
		if root then
			TweenTo(root.Position + Vector3.new(0, 3, 5), Settings.TweenSpeed, 30)
		end
	end
	task.wait(0.25)
	InvokeCommF("StartQuest", quest.Quest, quest.Name)
	currentQuestKey = key
	questKillCount = 0
	questKillKey = key
	return true
end

--// [12] Enemies / bosses / sea beasts ------------------------------------------
local function GetEnemiesFolder()
	return workspace:FindFirstChild("Enemies")
end

local function GetSeaBeastsFolder()
	return workspace:FindFirstChild("SeaBeasts")
end

local function FindEnemy(name)
	local folder = GetEnemiesFolder()
	if not folder then
		return nil
	end
	local model = folder:FindFirstChild(name)
	if model and TargetAlive(model) then
		return model
	end
	for _, child in ipairs(folder:GetChildren()) do
		if child.Name == name and TargetAlive(child) then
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
		if TargetAlive(model) then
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
		if TargetAlive(model) and set[model.Name] then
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
			if TargetAlive(model) and IsEliteName(model.Name) then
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

local function FindNearestSeaBeast()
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
			if TargetAlive(model) then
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
	local best = scan(GetSeaBeastsFolder())
	if best then
		return best
	end
	-- Fallback: sea beasts sometimes sit directly in workspace.
	best = scan(workspace:FindFirstChild("SeaBeast"))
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
		if model ~= targetModel and model.Name == targetModel.Name and TargetAlive(model) then
			local root = EnemyRoot(model)
			if root and (root.Position - targetRoot.Position).Magnitude <= Settings.BringDistance then
				index = index + 1
				local offset = Vector3.new((index % 3 - 1) * 4, 0, (math.floor(index / 3) % 3 - 1) * 4)
				root.CFrame = CFrame.new(targetRoot.Position + offset)
			end
		end
	end
end

--// [13] Combat -----------------------------------------------------------------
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
	if not Settings.UseSkills then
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

local function AttackOnce()
	local didClick = false
	if mouse1click then
		local ok = pcall(mouse1click)
		didClick = ok
	end
	if not didClick and VirtualInputManager then
		local cam = workspace.CurrentCamera
		if cam then
			local center = cam.ViewportSize / 2
			local ok = pcall(function()
				VirtualInputManager:SendMouseButtonEvent(center.X, center.Y, true, game, 0)
				VirtualInputManager:SendMouseButtonEvent(center.X, center.Y, false, game, 0)
			end)
			didClick = ok
		end
	end
	if not didClick then
		local tool = GetEquippedTool()
		if tool then
			pcall(function()
				tool:Activate()
			end)
		end
	end
end

--// [14] Farm loop --------------------------------------------------------------
local lastEquipTry = 0

-- kind: "kill" | "boss" | "elite" | "seabeast" | "quest" | "nearest"
local function ModeActive(kind)
	if kind == "kill" then
		return Settings.AutoKillMob and Settings.KillMobName ~= ""
	elseif kind == "boss" then
		return Settings.AutoBoss
	elseif kind == "elite" then
		return Settings.AutoElite
	elseif kind == "seabeast" then
		return Settings.AutoSeaBeast
	elseif kind == "quest" then
		return Settings.AutoFarmLevel
	elseif kind == "nearest" then
		return Settings.AutoFarmNearest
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
	if Settings.AutoBoss then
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
			local enemy = FindNearestFromSet(BossSet)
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
	-- 4) Sea beast
	if Settings.AutoSeaBeast then
		local enemy = FindNearestSeaBeast()
		if enemy then
			return enemy, enemy.Name, "seabeast"
		end
	end
	-- 5) Quest
	if Settings.AutoFarmLevel then
		local quest = PickQuestForLevel(GetLevel())
		if quest then
			local enemy = FindEnemy(quest.Name)
			if enemy then
				return enemy, quest.Name, "quest", quest
			end
			if GetSpawnPos(quest.Name) then
				return nil, quest.Name, "quest", quest
			end
		end
	end
	-- 6) Nearest
	if Settings.AutoFarmNearest then
		local enemy = FindNearestEnemy()
		if enemy then
			return enemy, enemy.Name, "nearest"
		end
	end
	return nil
end

local function FarmStep()
	local target, name, kind, quest = FindTarget()
	if not name then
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
		local spawnPos = GetSpawnPos(name)
		if spawnPos then
			TweenTo(spawnPos + Vector3.new(0, 5, 0), Settings.TweenSpeed, 10)
		end
		return
	end

	local enemyRoot = EnemyRoot(enemy) or ModelPart(enemy)
	if not enemyRoot then
		return
	end

	if (enemyRoot.Position - hrp.Position).Magnitude > Settings.FarmHeight + 8 then
		TweenTo(enemyRoot.Position + Vector3.new(0, Settings.FarmHeight, 0), Settings.TweenSpeed, 10)
	end

	local height = kind == "seabeast" and math.max(Settings.FarmHeight, 25) or Settings.FarmHeight

	while Alive() and ModeActive(kind) do
		if not enemy or not enemy.Parent or not TargetAlive(enemy) then
			break
		end
		local myHrp = GetRoot()
		local myHum = GetHumanoid()
		local eRoot = EnemyRoot(enemy) or ModelPart(enemy)
		if not myHrp or not myHum or myHum.Health <= 0 or not eRoot then
			break
		end
		BringMobsNear(enemy)
		myHrp.CFrame = CFrame.lookAt(eRoot.Position + Vector3.new(0, height, 0), eRoot.Position)
		if Settings.AutoClick then
			AttackOnce()
		end
		UseSkills()
		task.wait(math.max(0.05, Settings.AttackDelayTenths / 10))
	end

	-- Quest kill counting: once the task is done, re-accept the next round.
	if quest and enemy and not TargetAlive(enemy) then
		questKillCount = questKillCount + 1
		if quest.TaskCount and quest.TaskCount > 0 and questKillCount >= quest.TaskCount then
			currentQuestKey = nil
			questKillCount = 0
			questKillKey = nil
		end
	end
end

local function FarmLoop()
	local lastWarn = 0
	while Alive() do
		if ModeActive("kill") or ModeActive("boss") or ModeActive("elite") or ModeActive("seabeast")
			or ModeActive("quest") or ModeActive("nearest") then
			local ok, err = pcall(FarmStep)
			if not ok and tick() - lastWarn > 5 then
				lastWarn = tick()
				warn("[Walver Hub] Farm error: " .. tostring(err))
			end
		else
			task.wait(0.25)
		end
	end
end

--// [15] Fruits & chests --------------------------------------------------------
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
	for _, model in ipairs(workspace:GetChildren()) do
		if IsFruitModel(model) then
			table.insert(fruitCache, model)
		end
	end
	for _, model in ipairs(workspace:GetDescendants()) do
		if IsFruitModel(model) and not table.find(fruitCache, model) then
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
	local folder = GetSeaBeastsFolder()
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
		if Settings.AutoCollectFruit then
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
				if best and GoToModel(best) then
					FirePrompts(best)
					task.wait(0.5)
					GoToModel(best)
					FirePrompts(best)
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
				if best and GoToModel(best) then
					FirePrompts(best)
					task.wait(0.5)
				end
			end
		end
		if not acted then
			task.wait(1)
		end
	end
end

--// [16] ESP --------------------------------------------------------------------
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
			or Settings.ChestESP or Settings.IslandESP or Settings.SeaBeastESP
		if not anyOn then
			task.wait(1)
		else
			local seen = {}
			if Settings.PlayerESP then
				for _, plr in ipairs(Players:GetPlayers()) do
					if plr ~= Player and plr.Character then
						local stats = plr:FindFirstChild("leaderstats")
						local bounty = stats and stats:FindFirstChild("Bounty/Honor")
						local suffix = bounty and (" | " .. tostring(bounty.Value)) or ""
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
			for model in pairs(ESPObjects) do
				if not seen[model] or not model.Parent then
					RemoveESP(model)
				end
			end
			task.wait(2)
		end
	end
end

--// [17] Player mods ------------------------------------------------------------
local lastWalkSpeed = nil
local lastJumpPower = nil

local function PlayerModsLoop()
	while Alive() do
		local hum = GetHumanoid()
		if hum and hum.Health > 0 then
			if Settings.WalkSpeedOn then
				hum.WalkSpeed = Settings.WalkSpeedValue
				lastWalkSpeed = Settings.WalkSpeedValue
			elseif lastWalkSpeed ~= nil then
				hum.WalkSpeed = 16
				lastWalkSpeed = nil
			end
			if Settings.JumpPowerOn then
				hum.UseJumpPower = true
				hum.JumpPower = Settings.JumpPowerValue
				lastJumpPower = Settings.JumpPowerValue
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
			flyVel.Velocity = move * Settings.FlySpeed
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

--// [18] Fullbright -------------------------------------------------------------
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

--// [19] Character respawn / stats ----------------------------------------------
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

--// [20] Server / team / shop / codes -------------------------------------------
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

--// [21] UI ---------------------------------------------------------------------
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
				SubTitle = "Blox Fruits  |  v1.1",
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

--// ---- MAIN TAB ----
local MainTab = Window:MakeTab({ Name = "Main", Icon = "sword" })

MainTab:AddSection("Auto Farm")
MainTab:AddToggle({
	Name = "Auto Farm Level",
	Description = "Accepts the quest for your level and farms that enemy",
	Default = Settings.AutoFarmLevel,
	Flag = "Walver_AutoFarmLevel",
	Callback = function(v)
		Settings.AutoFarmLevel = v
	end,
})
MainTab:AddToggle({
	Name = "Auto Farm Nearest",
	Description = "Attacks the closest enemy (no quest needed)",
	Default = Settings.AutoFarmNearest,
	Flag = "Walver_AutoFarmNearest",
	Callback = function(v)
		Settings.AutoFarmNearest = v
	end,
})
MainTab:AddToggle({
	Name = "Auto Click",
	Description = "Repeatedly clicks to attack while farming",
	Default = Settings.AutoClick,
	Flag = "Walver_AutoClick",
	Callback = function(v)
		Settings.AutoClick = v
	end,
})
MainTab:AddToggle({
	Name = "Bring Mobs",
	Description = "Pulls same-name enemies to the one you are attacking",
	Default = Settings.BringMobs,
	Flag = "Walver_BringMobs",
	Callback = function(v)
		Settings.BringMobs = v
	end,
})
MainTab:AddSlider({
	Name = "Bring Distance",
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
MainTab:AddSlider({
	Name = "Farm Height",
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
MainTab:AddToggle({
	Name = "Use Skills",
	Description = "Presses the selected skill keys while farming",
	Default = Settings.UseSkills,
	Flag = "Walver_UseSkills",
	Callback = function(v)
		Settings.UseSkills = v
	end,
})
MainTab:AddDropdown({
	Name = "Skill Keys",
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
MainTab:AddButton({
	Name = "Teleport To Target Enemy",
	Description = "Instantly moves above the quest/nearest enemy",
	Callback = function()
		task.spawn(function()
			local target, name = FindTarget()
			local root = target and (EnemyRoot(target) or ModelPart(target))
			local hrp = GetRoot()
			if root and hrp then
				hrp.CFrame = CFrame.new(root.Position + Vector3.new(0, Settings.FarmHeight, 0))
				Notify("Walver Hub", "Teleported to " .. tostring(name), 3)
			else
				Notify("Walver Hub", "No enemy found right now.", 3)
			end
		end)
	end,
})

MainTab:AddSection("Weapons")
local weaponDropdown = MainTab:AddDropdown({
	Name = "Select Tool",
	Description = "Weapon used by Auto Farm / Auto Click",
	Options = GetWeaponOptions(),
	Default = "None",
	Flag = "Walver_Weapon",
	Callback = function(v)
		Settings.Weapon = v
		EquipSelected()
	end,
})
MainTab:AddButton({
	Name = "Refresh Weapons",
	Description = "Re-scan your backpack for tools",
	Callback = function()
		task.spawn(function()
			for _, name in ipairs(GetWeaponOptions()) do
				pcall(function()
					weaponDropdown.ADD_DROPDOWN_OPTION(name)
				end)
			end
			Notify("Walver Hub", "Weapons list refreshed.", 3)
		end)
	end,
})

MainTab:AddSection("Auto Stats")
MainTab:AddDropdown({
	Name = "Stat",
	Description = "Stat points are added to",
	Options = { "Melee", "Defense", "Sword", "Gun", "Demon Fruit" },
	Default = Settings.StatType,
	Flag = "Walver_StatType",
	Callback = function(v)
		Settings.StatType = v
	end,
})
MainTab:AddSlider({
	Name = "Points Per Click",
	Min = 10,
	Max = 1000,
	Increment = 10,
	Default = Settings.StatPoints,
	Flag = "Walver_StatPoints",
	Callback = function(v)
		Settings.StatPoints = v
	end,
})
MainTab:AddToggle({
	Name = "Auto Add Points",
	Description = "Repeatedly spends points on the selected stat",
	Default = Settings.AutoAddPoints,
	Flag = "Walver_AutoAddPoints",
	Callback = function(v)
		Settings.AutoAddPoints = v
	end,
})
MainTab:AddButton({
	Name = "Add Points Now",
	Callback = function()
		InvokeCommF("AddPoint", Settings.StatType, Settings.StatPoints)
		Notify("Walver Hub", "Added " .. tostring(Settings.StatPoints) .. " to " .. Settings.StatType, 4)
	end,
})

local infoPara = MainTab:AddParagraph("Status", "Loading...")

--// ---- BOSS TAB ----
local BossTab = Window:MakeTab({ Name = "Boss", Icon = "skull" })

BossTab:AddSection("Boss Farm")
local bossOptions = { "None" }
for _, name in ipairs(BossList) do
	table.insert(bossOptions, name)
end
local bossDropdown = BossTab:AddDropdown({
	Name = "Boss",
	Description = "Pick a boss, or None to attack any known boss nearby",
	Options = bossOptions,
	Default = Settings.BossName,
	Flag = "Walver_BossName",
	Callback = function(v)
		Settings.BossName = v
	end,
})
BossTab:AddToggle({
	Name = "Auto Boss Farm",
	Description = "Farms the selected boss (or any boss in the list)",
	Default = Settings.AutoBoss,
	Flag = "Walver_AutoBoss",
	Callback = function(v)
		Settings.AutoBoss = v
	end,
})
BossTab:AddButton({
	Name = "Refresh Bosses",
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
							bossDropdown.ADD_DROPDOWN_OPTION(model.Name)
						end)
						added = added + 1
					end
				end
			end
			Notify("Walver Hub", "Boss list refreshed. Added " .. tostring(added) .. ".", 3)
		end)
	end,
})

BossTab:AddSection("Elite / Sea Beast")
BossTab:AddToggle({
	Name = "Auto Elite",
	Description = "Farms elite enemies (name contains 'Elite')",
	Default = Settings.AutoElite,
	Flag = "Walver_AutoElite",
	Callback = function(v)
		Settings.AutoElite = v
	end,
})
BossTab:AddToggle({
	Name = "Auto Sea Beast",
	Description = "Farms the nearest sea beast",
	Default = Settings.AutoSeaBeast,
	Flag = "Walver_AutoSeaBeast",
	Callback = function(v)
		Settings.AutoSeaBeast = v
	end,
})

BossTab:AddSection("Kill Specific Mob")
BossTab:AddTextBox({
	Name = "Mob Name",
	Description = "Exact enemy name (e.g. Bandit, Sea Soldier)",
	Default = Settings.KillMobName,
	Placeholder = "Enemy name",
	Flag = "Walver_KillMobName",
	Callback = function(v)
		Settings.KillMobName = v
	end,
})
BossTab:AddToggle({
	Name = "Auto Kill Mob",
	Description = "Farms the mob named above",
	Default = Settings.AutoKillMob,
	Flag = "Walver_AutoKillMob",
	Callback = function(v)
		Settings.AutoKillMob = v
	end,
})

--// ---- PLAYER TAB ----
local PlayerTab = Window:MakeTab({ Name = "Player", Icon = "user" })

PlayerTab:AddSection("Movement")
PlayerTab:AddToggle({
	Name = "WalkSpeed",
	Default = Settings.WalkSpeedOn,
	Flag = "Walver_WalkSpeedOn",
	Callback = function(v)
		Settings.WalkSpeedOn = v
	end,
})
PlayerTab:AddSlider({
	Name = "WalkSpeed Value",
	Min = 16,
	Max = 500,
	Increment = 1,
	Default = Settings.WalkSpeedValue,
	Flag = "Walver_WalkSpeedValue",
	Callback = function(v)
		Settings.WalkSpeedValue = v
	end,
})
PlayerTab:AddToggle({
	Name = "JumpPower",
	Default = Settings.JumpPowerOn,
	Flag = "Walver_JumpPowerOn",
	Callback = function(v)
		Settings.JumpPowerOn = v
	end,
})
PlayerTab:AddSlider({
	Name = "JumpPower Value",
	Min = 50,
	Max = 500,
	Increment = 5,
	Default = Settings.JumpPowerValue,
	Flag = "Walver_JumpPowerValue",
	Callback = function(v)
		Settings.JumpPowerValue = v
	end,
})
PlayerTab:AddToggle({
	Name = "Fly",
	Description = "WASD + Space/Ctrl. Auto Farm tween also works on mobile",
	Default = Settings.Fly,
	Flag = "Walver_Fly",
	Callback = function(v)
		Settings.Fly = v
	end,
})
PlayerTab:AddSlider({
	Name = "Fly Speed",
	Min = 10,
	Max = 300,
	Increment = 5,
	Default = Settings.FlySpeed,
	Flag = "Walver_FlySpeed",
	Callback = function(v)
		Settings.FlySpeed = v
	end,
})
PlayerTab:AddToggle({
	Name = "Noclip",
	Description = "Walk through walls",
	Default = Settings.Noclip,
	Flag = "Walver_Noclip",
	Callback = function(v)
		Settings.Noclip = v
	end,
})
PlayerTab:AddToggle({
	Name = "Infinite Jump",
	Default = Settings.InfiniteJump,
	Flag = "Walver_InfiniteJump",
	Callback = function(v)
		Settings.InfiniteJump = v
	end,
})

PlayerTab:AddSection("Other")
PlayerTab:AddToggle({
	Name = "No Stun",
	Description = "Disables ragdoll / knockdown states",
	Default = Settings.NoStun,
	Flag = "Walver_NoStun",
	Callback = function(v)
		Settings.NoStun = v
	end,
})
PlayerTab:AddToggle({
	Name = "Anti AFK",
	Description = "Stops the 20 minute idle kick",
	Default = Settings.AntiAFK,
	Flag = "Walver_AntiAFK",
	Callback = function(v)
		Settings.AntiAFK = v
	end,
})
PlayerTab:AddButton({
	Name = "Reset Character",
	Description = "Respawn (stuck? use this)",
	Callback = function()
		local hum = GetHumanoid()
		if hum then
			hum.Health = 0
		end
	end,
})

--// ---- ESP TAB ----
local ESPTab = Window:MakeTab({ Name = "ESP", Icon = "eye" })

ESPTab:AddSection("Visuals")
ESPTab:AddToggle({
	Name = "Fullbright",
	Description = "Brightens the map and removes fog",
	Default = Settings.Fullbright,
	Flag = "Walver_Fullbright",
	Callback = function(v)
		Settings.Fullbright = v
		ApplyFullbright(v)
	end,
})

ESPTab:AddSection("ESP")
ESPTab:AddToggle({
	Name = "Player ESP",
	Description = "Highlights players and shows bounty",
	Default = Settings.PlayerESP,
	Flag = "Walver_PlayerESP",
	Callback = function(v)
		Settings.PlayerESP = v
	end,
})
ESPTab:AddToggle({
	Name = "Enemy ESP",
	Description = "Highlights enemies with remaining HP",
	Default = Settings.EnemyESP,
	Flag = "Walver_EnemyESP",
	Callback = function(v)
		Settings.EnemyESP = v
	end,
})
ESPTab:AddToggle({
	Name = "Fruit ESP",
	Description = "Highlights devil fruits on the ground",
	Default = Settings.FruitESP,
	Flag = "Walver_FruitESP",
	Callback = function(v)
		Settings.FruitESP = v
	end,
})
ESPTab:AddToggle({
	Name = "Chest ESP",
	Description = "Highlights chests",
	Default = Settings.ChestESP,
	Flag = "Walver_ChestESP",
	Callback = function(v)
		Settings.ChestESP = v
	end,
})
ESPTab:AddToggle({
	Name = "Island ESP",
	Description = "Highlights islands / locations",
	Default = Settings.IslandESP,
	Flag = "Walver_IslandESP",
	Callback = function(v)
		Settings.IslandESP = v
	end,
})
ESPTab:AddToggle({
	Name = "Sea Beast ESP",
	Description = "Highlights sea beasts",
	Default = Settings.SeaBeastESP,
	Flag = "Walver_SeaBeastESP",
	Callback = function(v)
		Settings.SeaBeastESP = v
	end,
})
ESPTab:AddButton({
	Name = "Clear All ESP",
	Callback = function()
		ClearAllESP()
	end,
})

--// ---- FRUIT TAB ----
local FruitTab = Window:MakeTab({ Name = "Fruit", Icon = "apple" })

FruitTab:AddSection("Collect")
FruitTab:AddToggle({
	Name = "Auto Collect Fruit",
	Description = "Flies to ground fruits and picks them up",
	Default = Settings.AutoCollectFruit,
	Flag = "Walver_AutoCollectFruit",
	Callback = function(v)
		Settings.AutoCollectFruit = v
	end,
})
FruitTab:AddToggle({
	Name = "Auto Collect Chest",
	Description = "Flies to chests and opens them",
	Default = Settings.AutoCollectChest,
	Flag = "Walver_AutoCollectChest",
	Callback = function(v)
		Settings.AutoCollectChest = v
	end,
})
FruitTab:AddButton({
	Name = "Collect Nearest Fruit Now",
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
FruitTab:AddParagraph("Tip", "Enable Fruit ESP + Auto Collect Fruit and the hub handles the rest. Picked-up fruits go to your inventory; eat/store them from the normal game menu.")

--// ---- TELEPORT TAB ----
local TeleportTab = Window:MakeTab({ Name = "Teleport", Icon = "map" })

local locationNames = GetLocationNames()
if #locationNames == 0 then
	locationNames = { "None" }
end
local selectedLocation = locationNames[1]

TeleportTab:AddSection("Locations")
TeleportTab:AddDropdown({
	Name = "Location",
	Description = "Islands / key locations in the current sea",
	Options = locationNames,
	Default = locationNames[1],
	Flag = "Walver_Location",
	Callback = function(v)
		selectedLocation = v
	end,
})
TeleportTab:AddButton({
	Name = "Teleport",
	Description = "Instant teleport to the selected location",
	Callback = function()
		local pos = GetLocationPos(selectedLocation)
		local hrp = GetRoot()
		if pos and hrp then
			hrp.CFrame = CFrame.new(pos + Vector3.new(0, 5, 0))
		else
			Notify("Walver Hub", "Location not found in this sea.", 3)
		end
	end,
})
TeleportTab:AddButton({
	Name = "Tween To Location",
	Description = "Flies smoothly to the selected location",
	Callback = function()
		task.spawn(function()
			local pos = GetLocationPos(selectedLocation)
			if pos then
				TweenTo(pos + Vector3.new(0, 5, 0), Settings.TweenSpeed, 60)
			else
				Notify("Walver Hub", "Location not found in this sea.", 3)
			end
		end)
	end,
})
TeleportTab:AddButton({
	Name = "Teleport To Quest NPC",
	Description = "Moves you to the NPC for your current level quest",
	Callback = function()
		task.spawn(function()
			local quest = PickQuestForLevel(GetLevel())
			local npcName = quest and NPCByQuest[quest.Quest]
			local npc = npcName and FindNPCByName(npcName)
			local root = npc and EnemyRoot(npc)
			local hrp = GetRoot()
			if root and hrp then
				hrp.CFrame = CFrame.new(root.Position + Vector3.new(0, 3, 5))
				Notify("Walver Hub", "Teleported to " .. tostring(npcName), 3)
			else
				Notify("Walver Hub", "Quest NPC not found in this sea.", 3)
			end
		end)
	end,
})

TeleportTab:AddSection("Team")
TeleportTab:AddButton({
	Name = "Join Pirates",
	Callback = function()
		JoinTeam("Pirates")
		Notify("Walver Hub", "Tried to join Pirates.", 3)
	end,
})
TeleportTab:AddButton({
	Name = "Join Marines",
	Callback = function()
		JoinTeam("Marines")
		Notify("Walver Hub", "Tried to join Marines.", 3)
	end,
})

--// ---- SHOP TAB ----
local ShopTab = Window:MakeTab({ Name = "Shop", Icon = "shoppingcart" })

local shopOptions = {}
for _, entry in ipairs(ShopItems) do
	table.insert(shopOptions, entry[1])
end
local selectedShopItem = shopOptions[1]

ShopTab:AddSection("Buy")
ShopTab:AddDropdown({
	Name = "Item",
	Description = "Swords, fighting styles and items",
	Options = shopOptions,
	Default = selectedShopItem,
	Flag = "Walver_ShopItem",
	Callback = function(v)
		selectedShopItem = v
	end,
})
ShopTab:AddButton({
	Name = "Buy Selected",
	Description = "Stand near the correct NPC, then click",
	Callback = function()
		if BuyShopItem(selectedShopItem) then
			Notify("Walver Hub", "Tried to buy: " .. tostring(selectedShopItem), 3)
		else
			Notify("Walver Hub", "Select an item first.", 3)
		end
	end,
})
ShopTab:AddParagraph("Note", "Purchases only work while standing near the matching NPC (sword dealer, fighting style teacher, item shop). The game rejects them otherwise.")

ShopTab:AddSection("Codes")
ShopTab:AddButton({
	Name = "Redeem All Codes",
	Description = "Redeems every code in Utils/BloxFruits/Codes.json",
	Callback = function()
		task.spawn(function()
			local count = RedeemAllCodes()
			Notify("Walver Hub", "Tried " .. tostring(count) .. " codes. (Expired ones are ignored by the game)", 6)
		end)
	end,
})

--// ---- SETTINGS TAB ----
local SettingsTab = Window:MakeTab({ Name = "Settings", Icon = "settings" })

SettingsTab:AddSection("Farm")
SettingsTab:AddSlider({
	Name = "Tween Speed",
	Description = "Studs/sec used when flying to NPCs / enemies / locations",
	Min = 50,
	Max = 1000,
	Increment = 10,
	Default = Settings.TweenSpeed,
	Flag = "Walver_TweenSpeed",
	Callback = function(v)
		Settings.TweenSpeed = v
	end,
})
SettingsTab:AddSlider({
	Name = "Attack Delay (x0.1s)",
	Description = "2 = click every 0.2s. Lower = faster (riskier)",
	Min = 1,
	Max = 20,
	Increment = 1,
	Default = Settings.AttackDelayTenths,
	Flag = "Walver_AttackDelay",
	Callback = function(v)
		Settings.AttackDelayTenths = v
	end,
})

SettingsTab:AddSection("Server")
SettingsTab:AddButton({
	Name = "Server Hop",
	Description = "Join a random public server",
	Callback = function()
		Notify("Walver Hub", "Server hopping...", 3)
		task.wait(0.5)
		ServerHop()
	end,
})
SettingsTab:AddButton({
	Name = "Rejoin",
	Callback = function()
		Rejoin()
	end,
})

SettingsTab:AddSection("UI")
SettingsTab:AddSlider({
	Name = "UI Scale (%)",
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
	Name = "Destroy UI",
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
	end,
})
SettingsTab:AddParagraph("About", "Walver Hub v1.1 - Blox Fruits only. Auto Farm, Boss, Elite, Sea Beast, ESP, Fruits, Teleport, Shop, Player mods. RightControl hides/shows the UI. Use at your own risk - exploits can get your account banned.")

--// [22] Start ------------------------------------------------------------------
task.spawn(FarmLoop)
task.spawn(CollectLoop)
task.spawn(ESPLoop)
task.spawn(PlayerModsLoop)
task.spawn(FlyLoop)
task.spawn(AutoStatsLoop)

task.spawn(function()
	while Alive() do
		local level = GetLevel()
		local quest = PickQuestForLevel(level)
		local questText = "None (enable Auto Farm Level)"
		if quest then
			questText = quest.Quest .. " -> " .. quest.Name .. " (Lv " .. tostring(quest.LevelReq) .. ")"
		end
		if infoPara and infoPara.DESCRIPTION_LABEL then
			pcall(function()
				infoPara.DESCRIPTION_LABEL.Text = "Level: " .. tostring(level) .. " | Quest: " .. questText
			end)
		end
		task.wait(5)
	end
end)

task.spawn(function()
	task.wait(2)
	for _, name in ipairs(GetWeaponOptions()) do
		pcall(function()
			weaponDropdown.ADD_DROPDOWN_OPTION(name)
		end)
	end
	if Settings.Weapon == "None" then
		local options = GetWeaponOptions()
		if #options > 1 then
			Settings.Weapon = options[2]
		end
	end
	EquipSelected()
end)

-- Loader setting: auto-join team (Settings table passed to the loadstring)
if LoaderSettings.JoinTeam == "Pirates" or LoaderSettings.JoinTeam == "Marines" then
	task.spawn(function()
		task.wait(3)
		JoinTeam(LoaderSettings.JoinTeam)
	end)
end

Notify("Walver Hub", "Loaded! Main tab -> Auto Farm Level.", 6)
warn("[Walver Hub] Loaded successfully for " .. Player.Name)

return Settings
