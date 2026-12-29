--// Walver Hub | Blox Fruits (Delta Executor friendly)
--// Main game script. Loaded by main.luau (loader passes: fetcher, Settings)
--// Also works when executed directly via HttpGet from the Walver-Hub repo.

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
			return nil
		end
		local err = nil
		chunk, err = loadstring(src)
		if type(chunk) ~= "function" then
			warn("[Walver Hub] Failed to load " .. path .. ": " .. tostring(err))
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

--// Services
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local TeleportService = game:GetService("TeleportService")
local HttpService = game:GetService("HttpService")
local VirtualInputManager = nil
pcall(function()
	VirtualInputManager = game:GetService("VirtualInputManager")
end)

local Player = Players.LocalPlayer
local Remotes = ReplicatedStorage:WaitForChild("Remotes", 15)
local CommF_ = Remotes and Remotes:FindFirstChild("CommF_")

--// Session (so re-executing stops the old loops/connections)
local Gen = (getgenv or getrenv or getfenv)()
local Session = (Gen.WalverHubSession or 0) + 1
Gen.WalverHubSession = Session
local function Alive()
	return Gen.WalverHubSession == Session
end

--// Settings (mirrored by the UI toggles/sliders below)
local Settings = {
	AutoFarmLevel = false,
	AutoFarmNearest = false,
	AutoClick = true,
	BringMobs = false,
	BringDistance = 200,
	FarmHeight = 15,
	UseSkills = false,
	SkillKeys = { Z = true, X = true, C = true, V = true, F = true },
	Weapon = "None",

	StatType = "Melee",
	StatPoints = 50,
	AutoAddPoints = false,

	WalkSpeedOn = false,
	WalkSpeedValue = 50,
	JumpPowerOn = false,
	JumpPowerValue = 100,
	Fly = false,
	FlySpeed = 75,
	Noclip = false,
	InfiniteJump = false,

	PlayerESP = false,
	EnemyESP = false,
	FruitESP = false,
	ChestESP = false,

	AutoCollectFruit = false,
	AutoCollectChest = false,

	TweenSpeed = 350,
	AttackDelayTenths = 2,
	AntiAFK = true,
}

--// Data files shipped in this repo
local QuestsData = LoadLua("Utils/BloxFruits/GameModules/Quests.lua") or {}
local GuideData = LoadLua("Utils/BloxFruits/GameModules/GuideModule.lua") or {}
local NPCByQuest = {}
if type(GuideData) == "table" and type(GuideData.Data) == "table" and type(GuideData.Data.NPCs) == "table" then
	NPCByQuest = GuideData.Data.NPCs
end

-- Flat, level-sorted quest list: {Quest, Name(enemy), LevelReq}
local QuestList = {}
local ExcludedQuests = { BartiloQuest = true, CitizenQuest = true }
for questName, entries in pairs(QuestsData) do
	if type(entries) == "table" and not ExcludedQuests[questName] then
		for _, entry in ipairs(entries) do
			if type(entry) == "table" and entry.LevelReq and entry.Name then
				table.insert(QuestList, {
					Quest = questName,
					Name = entry.Name,
					LevelReq = entry.LevelReq,
				})
			end
		end
	end
end
table.sort(QuestList, function(a, b)
	return a.LevelReq < b.LevelReq
end)

--// Helpers: character / data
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

local function GetToolAnywhere(name)
	if not name then
		return nil
	end
	local char = GetCharacter()
	if char then
		local t = char:FindFirstChild(name)
		if t and t:IsA("Tool") then
			return t
		end
	end
	local backpack = Player:FindFirstChild("Backpack")
	if backpack then
		local t = backpack:FindFirstChild(name)
		if t and t:IsA("Tool") then
			return t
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
	if Settings.Weapon and Settings.Weapon ~= "None" then
		if equipped and equipped.Name == Settings.Weapon then
			return
		end
	end
	local tool = nil
	if Settings.Weapon and Settings.Weapon ~= "None" then
		tool = GetToolAnywhere(Settings.Weapon)
	end
	if not tool then
		local backpack = Player:FindFirstChild("Backpack")
		if backpack then
			for _, t in ipairs(backpack:GetChildren()) do
				if t:IsA("Tool") then
					tool = t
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
		for _, t in ipairs(container:GetChildren()) do
			if t:IsA("Tool") and not seen[t.Name] then
				seen[t.Name] = true
				table.insert(opts, t.Name)
			end
		end
	end
	addFrom(Player:FindFirstChild("Backpack"))
	addFrom(GetCharacter())
	return opts
end

--// Movement: smooth tween (CFrame lerp) used for travel + farming position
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
		local newPos = hrp.Position + (delta / dist) * step
		hrp.CFrame = CFrame.lookAt(newPos, pos)
	end
	return false
end

--// NPC lookup (quest givers)
local npcCache = {}
local npcCacheTime = 0
local function RefreshNPCCache()
	npcCache = {}
	npcCacheTime = tick()
	local containers = {}
	local c1 = workspace:FindFirstChild("NPCs")
	if c1 then
		table.insert(containers, c1)
	end
	local c2 = ReplicatedStorage:FindFirstChild("NPCs")
	if c2 then
		table.insert(containers, c2)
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

--// Enemies
local function GetEnemiesFolder()
	return workspace:FindFirstChild("Enemies")
end

local function EnemyRoot(model)
	if not model then
		return nil
	end
	return model:FindFirstChild("HumanoidRootPart") or model.PrimaryPart
end

local function EnemyAlive(model)
	local hum = model and model:FindFirstChildOfClass("Humanoid")
	return hum ~= nil and hum.Health > 0
end

local function FindEnemy(name)
	local folder = GetEnemiesFolder()
	if not folder then
		return nil
	end
	local e = folder:FindFirstChild(name)
	if e and EnemyAlive(e) then
		return e
	end
	for _, model in ipairs(folder:GetChildren()) do
		if model.Name == name and EnemyAlive(model) then
			return model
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
		if EnemyAlive(model) then
			local root = EnemyRoot(model)
			if root then
				local d = (root.Position - hrp.Position).Magnitude
				if d < bestDist then
					best, bestDist = model, d
				end
			end
		end
	end
	return best
end

local function GetSpawnPos(enemyName)
	local wo = workspace:FindFirstChild("_WorldOrigin")
	local spawns = wo and wo:FindFirstChild("EnemySpawns")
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
	local i = 0
	for _, model in ipairs(folder:GetChildren()) do
		if model ~= targetModel and model.Name == targetModel.Name and EnemyAlive(model) then
			local root = EnemyRoot(model)
			if root and (root.Position - targetRoot.Position).Magnitude <= Settings.BringDistance then
				i = i + 1
				local offset = Vector3.new((i % 3 - 1) * 4, 0, (math.floor(i / 3) % 3 - 1) * 4)
				root.CFrame = CFrame.new(targetRoot.Position + offset)
			end
		end
	end
end

--// Combat: click attack + skills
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
	local tool = GetEquippedTool()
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
	if not didClick and tool then
		pcall(function()
			tool:Activate()
		end)
	end
end

--// Quest / farm state machine
local currentQuestKey = nil
local questKillCount = 0
local questKillKey = nil
local lastEquipTry = 0

local function InvokeCommF(...)
	if not CommF_ then
		return nil
	end
	local args = { ... }
	local ok, res = pcall(function()
		return CommF_:InvokeServer(unpack(args))
	end)
	if ok then
		return res
	end
	return nil
end

local function PickQuestForLevel(level)
	-- Highest quest whose LevelReq <= level, walking down until the NPC exists in this sea.
	for idx = #QuestList, 1, -1 do
		local q = QuestList[idx]
		if q.LevelReq <= level then
			local npcName = NPCByQuest[q.Quest]
			if npcName and FindNPCByName(npcName) then
				return q
			end
		end
	end
	-- Fallback: highest qualifying quest even if NPC was not found yet (cache may refresh).
	for idx = #QuestList, 1, -1 do
		if QuestList[idx].LevelReq <= level then
			return QuestList[idx]
		end
	end
	return nil
end

local function StartQuest(q)
	if not q then
		return false
	end
	local key = q.Quest .. "|" .. q.Name
	if currentQuestKey == key then
		return true
	end
	InvokeCommF("AbandonQuest")
	local npcName = NPCByQuest[q.Quest]
	local npc = npcName and FindNPCByName(npcName)
	if npc then
		local root = EnemyRoot(npc)
		if root then
			TweenTo(root.Position + Vector3.new(0, 3, 5), Settings.TweenSpeed, 30)
		end
	end
	task.wait(0.25)
	InvokeCommF("StartQuest", q.Quest, q.Name)
	currentQuestKey = key
	return true
end

local function FarmStep()
	if not (Settings.AutoFarmLevel or Settings.AutoFarmNearest) then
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

	local targetName = nil
	local quest = nil
	if Settings.AutoFarmLevel then
		quest = PickQuestForLevel(GetLevel())
		if quest then
			targetName = quest.Name
		end
	end
	if not targetName then
		local nearest = FindNearestEnemy()
		if nearest then
			targetName = nearest.Name
		end
	end
	if not targetName then
		task.wait(0.5)
		return
	end

	if quest then
		StartQuest(quest)
		if not Alive() then
			return
		end
	end

	local enemy = FindEnemy(targetName)
	if not enemy then
		local spawnPos = GetSpawnPos(targetName)
		if spawnPos then
			TweenTo(spawnPos + Vector3.new(0, 5, 0), Settings.TweenSpeed, 10)
		end
		task.wait(0.5)
		return
	end

	local enemyRoot = EnemyRoot(enemy)
	if not enemyRoot then
		task.wait(0.25)
		return
	end

	if (enemyRoot.Position - hrp.Position).Magnitude > Settings.FarmHeight + 8 then
		TweenTo(enemyRoot.Position + Vector3.new(0, Settings.FarmHeight, 0), Settings.TweenSpeed, 10)
	end

	-- Stay hovering over the enemy and attack until it dies.
	while Alive() and (Settings.AutoFarmLevel or Settings.AutoFarmNearest) do
		if not enemy or not enemy.Parent or not EnemyAlive(enemy) then
			break
		end
		local myHrp = GetRoot()
		local myHum = GetHumanoid()
		local eRoot = EnemyRoot(enemy)
		if not myHrp or not myHum or myHum.Health <= 0 or not eRoot then
			break
		end
		enemyRoot = eRoot
		BringMobsNear(enemy)
		local hover = eRoot.Position + Vector3.new(0, Settings.FarmHeight, 0)
		myHrp.CFrame = CFrame.lookAt(hover, eRoot.Position)
		if Settings.AutoClick then
			AttackOnce()
		end
		UseSkills()
		task.wait(math.max(0.05, Settings.AttackDelayTenths / 10))
	end

	-- Counted a kill: when the quest task is done, force re-accepting next round.
	if quest and enemy and not EnemyAlive(enemy) then
		questKillCount = questKillCount + 1
		if quest.TaskCount and quest.TaskCount > 0 and questKillCount >= quest.TaskCount then
			currentQuestKey = nil
			questKillCount = 0
		end
	end
end

local function FarmLoop()
	local lastWarn = 0
	while Alive() do
		if Settings.AutoFarmLevel or Settings.AutoFarmNearest then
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

--// Fruits & chests
local fruitCache = {}
local fruitCacheTime = 0
local function ModelPart(model)
	if not model then
		return nil
	end
	if model:IsA("BasePart") then
		return model
	end
	return model:FindFirstChild("HumanoidRootPart") or model.PrimaryPart or model:FindFirstChildWhichIsA("BasePart", true)
end

local function IsFruitModel(model)
	if not model or not model:IsA("Model") then
		return false
	end
	if not string.find(string.lower(model.Name), "fruit", 1, true) then
		return false
	end
	local p = model.Parent
	while p do
		if p.Name == "Characters" or p.Name == "Backpack" then
			return false
		end
		p = p.Parent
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
	-- Deeper scan (throttled above): catches nested fruit models.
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

local function FirePrompts(model)
	if not model then
		return
	end
	for _, d in ipairs(model:GetDescendants()) do
		if d:IsA("ProximityPrompt") and fireproximityprompt then
			pcall(fireproximityprompt, d)
		elseif d:IsA("ClickDetector") and fireclickdetector then
			pcall(fireclickdetector, d)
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
				local best, bestDist = fruits[1], math.huge
				for _, f in ipairs(fruits) do
					local part = ModelPart(f)
					if part and hrp then
						local d = (part.Position - hrp.Position).Magnitude
						if d < bestDist then
							best, bestDist = f, d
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
				local best, bestDist = chests[1], math.huge
				for _, c in ipairs(chests) do
					local part = ModelPart(c)
					if part and hrp then
						local d = (part.Position - hrp.Position).Magnitude
						if d < bestDist then
							best, bestDist = c, d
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

--// ESP
local ESPObjects = {} -- model -> {Highlight, BillboardGui}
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
		local adorneeOk, adornee = pcall(function()
			return part
		end)
		local billboard = Instance.new("BillboardGui")
		billboard.Size = UDim2.new(0, 140, 0, 35)
		billboard.AlwaysOnTop = true
		billboard.StudsOffset = Vector3.new(0, 3.5, 0)
		if adorneeOk and adornee then
			billboard.Adornee = adornee
		end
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
		local anyOn = Settings.PlayerESP or Settings.EnemyESP or Settings.FruitESP or Settings.ChestESP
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
						if EnemyAlive(model) then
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
			for model in pairs(ESPObjects) do
				if not seen[model] or not model.Parent then
					RemoveESP(model)
				end
			end
			task.wait(2)
		end
	end
end

--// Player mods loops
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

local noclipConn = nil
noclipConn = RunService.Stepped:Connect(function()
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

local infJumpConn = nil
infJumpConn = UserInputService.JumpRequest:Connect(function()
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

local currentFlyChar = nil
Player.CharacterAdded:Connect(function(char)
	if not Alive() then
		return
	end
	currentQuestKey = nil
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

--// Auto stats loop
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

--// Teleport locations
local function GetLocationNames()
	local wo = workspace:FindFirstChild("_WorldOrigin")
	local locs = wo and wo:FindFirstChild("Locations")
	local names = {}
	if locs then
		for _, child in ipairs(locs:GetChildren()) do
			table.insert(names, child.Name)
		end
	end
	table.sort(names)
	return names
end

local function GetLocationPos(name)
	local wo = workspace:FindFirstChild("_WorldOrigin")
	local locs = wo and wo:FindFirstChild("Locations")
	local loc = locs and locs:FindFirstChild(name)
	if not loc then
		return nil
	end
	if loc:IsA("BasePart") then
		return loc.Position
	end
	local part = loc:FindFirstChildWhichIsA("BasePart", true)
	return part and part.Position or nil
end

--// Misc actions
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

--// Load UI library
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
				SubTitle = "Blox Fruits",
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

--// MAIN TAB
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
	Description = "Attacks the closest enemy (no quest)",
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
		if type(v) == "table" then
			Settings.SkillKeys = v
		end
	end,
})
MainTab:AddButton({
	Name = "Teleport To Target Enemy",
	Description = "Instantly moves above the quest/nearest enemy",
	Callback = function()
		task.spawn(function()
			local targetName = nil
			local q = PickQuestForLevel(GetLevel())
			if q then
				targetName = q.Name
			end
			local enemy = targetName and FindEnemy(targetName) or FindNearestEnemy()
			local root = enemy and EnemyRoot(enemy)
			local hrp = GetRoot()
			if root and hrp then
				hrp.CFrame = CFrame.new(root.Position + Vector3.new(0, Settings.FarmHeight, 0))
				Notify("Walver Hub", "Teleported to " .. enemy.Name, 3)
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

--// PLAYER TAB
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
	Description = "WASD + Space/Ctrl on PC. Auto Farm tween works on mobile too",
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

--// ESP TAB
local ESPTab = Window:MakeTab({ Name = "ESP", Icon = "eye" })
ESPTab:AddSection("Visuals")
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
ESPTab:AddButton({
	Name = "Clear All ESP",
	Callback = function()
		ClearAllESP()
	end,
})

--// FRUIT TAB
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
			for _, f in ipairs(fruits) do
				local part = ModelPart(f)
				if part and hrp and (part.Position - hrp.Position).Magnitude < bestDist then
					best, bestDist = f, (part.Position - hrp.Position).Magnitude
				end
			end
			if best and GoToModel(best) then
				FirePrompts(best)
				Notify("Walver Hub", "Went to: " .. best.Name, 3)
			end
		end)
	end,
})
FruitTab:AddParagraph("Tip", "Turn on Fruit ESP + Auto Collect Fruit, then the hub handles the rest. Picked-up fruits go to your inventory; eat/store them from the normal game menu.")

--// TELEPORT TAB
local TeleportTab = Window:MakeTab({ Name = "Teleport", Icon = "map" })
local locationNames = GetLocationNames()
if #locationNames == 0 then
	locationNames = { "None" }
end
local selectedLocation = locationNames[1]
TeleportTab:AddSection("Locations")
TeleportTab:AddDropdown({
	Name = "Location",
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

--// SETTINGS TAB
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
SettingsTab:AddToggle({
	Name = "Anti AFK",
	Description = "Stops the 20 minute idle kick",
	Default = Settings.AntiAFK,
	Flag = "Walver_AntiAFK",
	Callback = function(v)
		Settings.AntiAFK = v
	end,
})

SettingsTab:AddSection("Codes")
SettingsTab:AddButton({
	Name = "Redeem All Codes",
	Description = "Redeems every code in Utils/BloxFruits/Codes.json",
	Callback = function()
		task.spawn(function()
			local src = HttpGet("Utils/BloxFruits/Codes.json")
			if not src then
				Notify("Walver Hub", "Could not download codes list.", 4)
				return
			end
			local ok, codes = pcall(function()
				return HttpService:JSONDecode(src)
			end)
			if not ok or type(codes) ~= "table" then
				Notify("Walver Hub", "Codes list is invalid.", 4)
				return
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
				if not Alive() then
					return
				end
			end
			Notify("Walver Hub", "Tried " .. tostring(count) .. " codes. (Expired ones are ignored by the game)", 6)
		end)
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
	end,
})
SettingsTab:AddParagraph("About", "Walver Hub v1.0 - Blox Fruits only. Auto Farm, ESP, Fruits, Teleport, Player mods. RightControl hides/shows the UI. Use at your own risk - exploits can get your account banned.")

--// Start background loops
task.spawn(FarmLoop)
task.spawn(CollectLoop)
task.spawn(ESPLoop)
task.spawn(PlayerModsLoop)
task.spawn(FlyLoop)
task.spawn(AutoStatsLoop)

task.spawn(function()
	while Alive() do
		local level = GetLevel()
		local q = PickQuestForLevel(level)
		local questText = "None (enable Auto Farm Level)"
		if q then
			questText = q.Quest .. " -> " .. q.Name .. " (Lv " .. tostring(q.LevelReq) .. ")"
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
		if weaponDropdown then
			pcall(function()
				weaponDropdown.ADD_DROPDOWN_OPTION(name)
			end)
		end
	end
	if Settings.Weapon == "None" then
		local opts = GetWeaponOptions()
		if #opts > 1 then
			Settings.Weapon = opts[2]
		end
	end
	EquipSelected()
end)

--// Loader setting: auto-join team (Settings table passed to the loadstring)
if LoaderSettings.JoinTeam == "Pirates" or LoaderSettings.JoinTeam == "Marines" then
	task.spawn(function()
		task.wait(3)
		JoinTeam(LoaderSettings.JoinTeam)
	end)
end

Notify("Walver Hub", "Loaded! Open the Main tab and enable Auto Farm Level.", 6)
warn("[Walver Hub] Loaded successfully for " .. Player.Name)

return Settings
