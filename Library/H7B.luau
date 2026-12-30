--[[
    Walver H7B  ·  custom UI framework for Walver Hub
    ---------------------------------------------------------------
    A single-file, dependency-free window framework built for this hub.
    It speaks the exact API the hub already calls (MakeWindow / MakeTab /
    AddToggle / AddSlider / AddDropdown / AddTextBox / AddButton /
    AddSection / AddParagraph / Notify / NewMinimizer / Flags / SetTheme),
    so every control defined in Games/BloxFruits.luau renders here without
    changing a single control definition.

    Design rules:
      * one ScreenGui, layered containers, 8 px spacing grid
      * every visual is created inside pcall: a missing API degrades, never kills the UI
      * lazy tab rendering: controls are specs until their tab is opened
      * one animator (H7B.Animator) - AnimationSpeed + on/off respected
      * pooled toasts + palette rows, 30 Hz batched refresh
      * mobile: bottom tab bar, 44 px targets, drag anywhere

    Components: WalverWindow, WalverTabRail, WalverSection, WalverToggle,
    WalverSlider, WalverDropdown, WalverTextBox, WalverButton,
    WalverKeybindChip, WalverToast, WalverModal, WalverColorPicker,
    WalverCommandPalette, WalverTooltip, WalverProgressBar, WalverLogPanel,
    WalverProfileChip.
]]

local H7B = {}
H7B.__index = H7B
H7B.Version = "1.0.0"
-- Live toggle accounting for the status strip: the hub never wired ModuleCount, so the strip
-- always read "0 modules" even with features on. The framework now counts its own toggles.
H7B.ToggleStates = {}
function H7B.CountToggles()
	local on = 0
	for _, state in pairs(H7B.ToggleStates) do
		if state then
			on = on + 1
		end
	end
	return on
end
H7B.ModuleCount = H7B.CountToggles
-- Transient text appended to the status strip (hub boot trace / stall warning). nil = nothing.
H7B.StatusNote = nil
-- Render failures are recorded, never swallowed: a tab used to go blank with no clue when one spec
-- threw (Window:Select wrapped the whole page in pcall).
H7B.Errors = H7B.Errors or {}
function H7B.RecordError(scope, err)
	local entry = string.format("%s: %s", tostring(scope), tostring(err))
	table.insert(H7B.Errors, 1, entry)
	while #H7B.Errors > 12 do
		table.remove(H7B.Errors)
	end
	warn("[Walver H7B] " .. entry)
	return entry
end

function H7B.ErrorRows()
	return H7B.Errors
end
H7B.Name = "Walver H7B"

--// services (all optional) ---------------------------------------------------
local function service(name)
	local ok, svc = pcall(function()
		return game:GetService(name)
	end)
	if ok then
		return svc
	end
	return nil
end

local Players = service("Players")
local RunService = service("RunService")
local TweenService = service("TweenService")
local UserInputService = service("UserInputService")
local TextService = service("TextService")
local CoreGui = service("CoreGui")
local H7BStarted = tick()

local player = nil
pcall(function()
	player = Players.LocalPlayer
end)

--// tokens --------------------------------------------------------------------
local function rgb(r, g, b)
	local ok, c = pcall(function()
		return Color3.fromRGB(r, g, b)
	end)
	if ok then
		return c
	end
	return r
end

H7B.Scale = 1
H7B.AnimSpeed = 1
H7B.Animations = true
H7B.Mobile = nil
H7B.Flags = {}
H7B.Controls = {}

local PAD = 8

local function clamp(n, low, high)
	if n < low then
		return low
	end
	if n > high then
		return high
	end
	return n
end
H7B.Clamp = clamp

local function px(n)
	return math.floor((n or 0) * H7B.Scale + 0.5)
end

--// themes --------------------------------------------------------------------
H7B.Themes = {
	["Walver Dark"] = {
		bg = rgb(10, 14, 24),
		panel = rgb(18, 24, 38),
		raised = rgb(26, 34, 52),
		accent = rgb(64, 214, 255),
		text = rgb(238, 245, 255),
		muted = rgb(138, 154, 180),
		danger = rgb(255, 92, 112),
		stroke = rgb(42, 56, 82),
	},
	["Walver Light"] = {
		bg = rgb(244, 246, 251),
		panel = rgb(255, 255, 255),
		raised = rgb(236, 240, 248),
		accent = rgb(255, 106, 92),
		text = rgb(24, 30, 44),
		muted = rgb(104, 116, 138),
		danger = rgb(214, 48, 72),
		stroke = rgb(214, 221, 234),
	},
	["Walver Void"] = {
		bg = rgb(6, 4, 10),
		panel = rgb(14, 10, 20),
		raised = rgb(22, 16, 32),
		accent = rgb(158, 96, 255),
		text = rgb(240, 236, 250),
		muted = rgb(140, 126, 166),
		danger = rgb(255, 70, 120),
		stroke = rgb(44, 32, 62),
	},
	["Walver Ocean"] = {
		bg = rgb(6, 20, 34),
		panel = rgb(10, 32, 50),
		raised = rgb(14, 44, 66),
		accent = rgb(64, 232, 214),
		text = rgb(232, 250, 252),
		muted = rgb(120, 160, 180),
		danger = rgb(255, 120, 100),
		stroke = rgb(24, 64, 92),
	},
	["Walver Blood"] = {
		bg = rgb(16, 10, 12),
		panel = rgb(26, 14, 18),
		raised = rgb(38, 18, 24),
		accent = rgb(238, 64, 84),
		text = rgb(250, 236, 238),
		muted = rgb(176, 128, 136),
		danger = rgb(255, 60, 60),
		stroke = rgb(64, 26, 34),
	},
	["Walver Meow"] = {
		bg = rgb(30, 22, 34),
		panel = rgb(42, 30, 48),
		raised = rgb(56, 40, 64),
		accent = rgb(255, 138, 200),
		text = rgb(252, 240, 250),
		muted = rgb(190, 158, 186),
		danger = rgb(255, 110, 150),
		stroke = rgb(78, 52, 88),
	},
	["Walver NoLag"] = {
		bg = rgb(18, 20, 20),
		panel = rgb(26, 30, 30),
		raised = rgb(36, 42, 42),
		accent = rgb(84, 220, 130),
		text = rgb(234, 242, 236),
		muted = rgb(140, 156, 146),
		danger = rgb(240, 96, 96),
		stroke = rgb(50, 58, 58),
	},
	-- Redz-style palette: near-black glass, vivid violet accent, high-contrast white text.
	["Redz Violet"] = {
		bg = rgb(6, 6, 12),
		panel = rgb(14, 12, 24),
		raised = rgb(24, 20, 40),
		accent = rgb(150, 96, 255),
		text = rgb(244, 242, 255),
		muted = rgb(150, 142, 176),
		danger = rgb(255, 84, 112),
		stroke = rgb(52, 42, 84),
	},
	["Walver Legacy"] = {
		bg = rgb(20, 20, 24),
		panel = rgb(30, 30, 36),
		raised = rgb(42, 42, 50),
		accent = rgb(120, 170, 255),
		text = rgb(236, 236, 240),
		muted = rgb(150, 150, 160),
		danger = rgb(255, 90, 90),
		stroke = rgb(52, 52, 60),
	},
}

H7B.Custom = {
	bg = rgb(10, 14, 24),
	panel = rgb(18, 24, 38),
	raised = rgb(26, 34, 52),
	accent = rgb(64, 214, 255),
	text = rgb(238, 245, 255),
	muted = rgb(138, 154, 180),
	danger = rgb(255, 92, 112),
	stroke = rgb(42, 56, 82),
}

H7B.ThemeName = "Walver Dark"
H7B.Theme = H7B.Themes["Walver Dark"]

function H7B:SetTheme(name)
	name = tostring(name or "Walver Dark")
	if name == "Custom" or name == "Walver Custom" then
		H7B.ThemeName = "Custom"
		H7B.Theme = H7B.Custom
	else
		local theme = H7B.Themes[name]
		if not theme then
			for presetName, preset in pairs(H7B.Themes) do
				if string.find(string.lower(presetName), string.lower(name), 1, true) then
					theme = preset
					name = presetName
					break
				end
			end
		end
		H7B.ThemeName = name
		H7B.Theme = theme or H7B.Themes["Walver Dark"]
	end
	H7B:Repaint()
	return true
end

function H7B:SetCustomColors(colors)
	for key, value in pairs(colors or {}) do
		H7B.Custom[key] = value
	end
	if H7B.ThemeName == "Custom" then
		H7B.Theme = H7B.Custom
		H7B:Repaint()
	end
end

H7B.Painters = {}
function H7B:OnPaint(fn)
	if type(fn) == "function" then
		table.insert(H7B.Painters, fn)
	end
end

function H7B:Repaint()
	for _, fn in ipairs(H7B.Painters) do
		pcall(fn, H7B.Theme)
	end
end

--// animator ------------------------------------------------------------------
H7B.Animator = {}

local function tweenInfo(ms)
	local duration = math.max(0, (ms or 150) / 1000) / math.max(0.05, H7B.AnimSpeed)
	local ok, info = pcall(function()
		return TweenInfo.new(duration, Enum.EasingStyle.Quint, Enum.EasingDirection.Out)
	end)
	return ok and info or nil
end

function H7B.Animator.Tween(instance, props, ms, style)
	if not instance or not props or not TweenService or not H7B.Animations then
		if instance then
			for key, value in pairs(props or {}) do
				pcall(function()
					instance[key] = value
				end)
			end
		end
		return nil
	end
	local ok, tween = pcall(function()
		local info = tweenInfo(ms)
		local tw = TweenService:Create(instance, info, props)
		tw:Play()
		return tw
	end)
	if not ok then
		for key, value in pairs(props) do
			pcall(function()
				instance[key] = value
			end)
		end
		return nil
	end
	return tween
end

function H7B.Animator.Fade(instance, target, ms)
	if not instance then
		return
	end
	H7B.Animator.Tween(instance, { BackgroundTransparency = target }, ms or 150)
end

--// canvas fit (v3.15.3) ---------------------------------------------------------
-- AutomaticCanvasSize is not honoured on every client/executor build. When it is ignored the page
-- scrolls nowhere and every control past the first screen is unreachable — which reads as "the
-- panel is blank, the toggles never appeared". If the client is not sizing the canvas itself, size
-- it from the measured content once the page is rendered.
function H7B.FitCanvas(page)
	if not page or not page.CanvasSize then
		return false
	end
	local applied = false
	pcall(function()
		local automatic = page.AutomaticCanvasSize
		if automatic ~= nil and automatic ~= Enum.AutomaticSize.None then
			return -- the client sizes the canvas; do not fight it
		end
		local size = page.AbsoluteContentSize
		local height = size and tonumber(size.Y) or nil
		if height and height > 0 then
			page.CanvasSize = UDim2.new(0, 0, 0, math.ceil(height) + px(12))
			applied = true
		end
	end)
	return applied
end

--// instance helpers ----------------------------------------------------------
local function make(class, props, parent)
	local ok, inst = pcall(function()
		local object = Instance.new(class)
		for key, value in pairs(props or {}) do
			object[key] = value
		end
		return object
	end)
	if not ok or not inst then
		return nil
	end
	if parent then
		pcall(function()
			inst.Parent = parent
		end)
	end
	return inst
end

local function corner(frame, radius)
	if not frame then
		return nil
	end
	return make("UICorner", { CornerRadius = UDim.new(0, px(radius or 8)) }, frame)
end

local function stroke(frame, color, thickness, transparency)
	if not frame then
		return nil
	end
	return make("UIStroke", {
		Color = color or H7B.Theme.stroke,
		Thickness = thickness or 1,
		Transparency = transparency or 0.15,
		ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
	}, frame)
end

local function padding(frame, amount, top, bottom)
	if not frame then
		return nil
	end
	local topPad = top or amount
	local bottomPad = bottom or amount
	return make("UIPadding", {
		PaddingLeft = UDim.new(0, px(amount)),
		PaddingRight = UDim.new(0, px(amount)),
		PaddingTop = UDim.new(0, px(topPad)),
		PaddingBottom = UDim.new(0, px(bottomPad)),
	}, frame)
end

local function listLayout(frame, direction, gap)
	if not frame then
		return nil
	end
	return make("UIListLayout", {
		FillDirection = direction or Enum.FillDirection.Vertical,
		Padding = UDim.new(0, px(gap or PAD)),
		SortOrder = Enum.SortOrder.LayoutOrder,
	}, frame)
end

local function label(parent, text, size, color, bold)
	return make("TextLabel", {
		Text = tostring(text or ""),
		BackgroundTransparency = 1,
		Font = bold and Enum.Font.GothamBold or Enum.Font.Gotham,
		TextSize = px(size or 13),
		TextColor3 = color or H7B.Theme.text,
		TextXAlignment = Enum.TextXAlignment.Left,
		TextYAlignment = Enum.TextYAlignment.Center,
		RichText = true,
		Parent = parent,
	})
end

local function button(parent, text, size)
	local btn = make("TextButton", {
		Text = "",
		AutoButtonColor = false,
		BackgroundTransparency = 1,
		Size = UDim2.new(0, px(size or 26), 0, px(size or 26)),
		TextSize = px(13),
		Parent = parent,
	})
	if btn then
		btn:SetAttribute("Caption", tostring(text or ""))
	end
	return btn
end

--// flags persistence ---------------------------------------------------------
local FlagsPath = "WalverHub/H7BFlags.json"
do
	local ok, data = pcall(function()
		if isfile and isfile(FlagsPath) then
			return readfile(FlagsPath)
		end
		return nil
	end)
	if ok and type(data) == "string" then
		local decoded = nil
		pcall(function()
			decoded = game:GetService("HttpService"):JSONDecode(data)
		end)
		if type(decoded) == "table" then
			for key, value in pairs(decoded) do
				H7B.Flags[key] = value
			end
		end
	end
end

function H7B:SaveFlags()
	pcall(function()
		local encoded = game:GetService("HttpService"):JSONEncode(H7B.Flags)
		if writefile and (not isfolder or isfolder("WalverHub") or makefolder) then
			pcall(function()
				makefolder("WalverHub")
			end)
			writefile(FlagsPath, encoded)
		end
	end)
end

--// toast (WalverToast) --------------------------------------------------------
H7B.Toasts = {}
local toastGui = nil
local toastStack = nil
H7B.ToastPool = {}

local function ensureToastLayer(parent)
	if toastStack then
		return toastStack
	end
	toastStack = make("Frame", {
		Name = "H7B_Toasts",
		BackgroundTransparency = 1,
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, -px(14), 0, px(54)),
		Size = UDim2.new(0, px(300), 0, px(420)),
		ZIndex = 40,
	}, parent)
	if toastStack then
		listLayout(toastStack, Enum.FillDirection.Vertical, 6)
	end
	return toastStack
end

local ToastColors = {
	INFO = "accent",
	SUCCESS = "accent",
	WARN = "danger",
	ERROR = "danger",
}

function H7B:Toast(title, content, duration, kind)
	local parent = toastStack or ensureToastLayer(H7B.Root)
	if not parent then
		return nil
	end
	local accent = H7B.Theme[ToastColors[string.upper(tostring(kind or "INFO"))] or "accent"]
	local card = table.remove(H7B.ToastPool) or make("Frame", {
		BackgroundColor3 = H7B.Theme.panel,
		BackgroundTransparency = 0.05,
		BorderSizePixel = 0,
		Size = UDim2.new(1, 0, 0, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		Visible = true,
		ClipsDescendants = true,
	}, parent)
	if not card then
		return nil
	end
	card.Parent = parent
	card.Visible = true
	card.BackgroundColor3 = H7B.Theme.panel
	card.Position = UDim2.new(1, px(320), 0, 0)
	corner(card, 12)
	stroke(card, accent, 1, 0.35)
	padding(card, 10, 10, 10)

	local bar = make("Frame", {
		BackgroundColor3 = accent,
		BorderSizePixel = 0,
		Size = UDim2.new(0, px(3), 1, 0),
		Position = UDim2.new(0, -px(6), 0, 0),
		Parent = card,
	})
	if bar then
		corner(bar, 2)
	end

	local titleLabel = label(card, title or "Walver", 13, H7B.Theme.text, true)
	if titleLabel then
		titleLabel.Size = UDim2.new(1, -px(18), 0, px(16))
		titleLabel.Position = UDim2.new(0, px(10), 0, 0)
		titleLabel.TextTruncate = Enum.TextTruncate.AtEnd
	end
	local bodyLabel = label(card, content or "", 12, H7B.Theme.muted)
	if bodyLabel then
		bodyLabel.TextWrapped = true
		bodyLabel.TextYAlignment = Enum.TextYAlignment.Top
		bodyLabel.Size = UDim2.new(1, -px(18), 0, px(14))
		bodyLabel.Position = UDim2.new(0, px(10), 0, px(18))
		bodyLabel.AutomaticSize = Enum.AutomaticSize.Y
	end

	H7B.Animator.Tween(card, { Position = UDim2.new(0, 0, 0, 0) }, 200)

	local entry = {
		card = card,
		title = title,
		content = content,
		expiresAt = tick() + (tonumber(duration) or 5),
	}
	table.insert(H7B.Toasts, entry)

	task.delay(tonumber(duration) or 5, function()
		pcall(function()
			if card and card.Parent then
				H7B.Animator.Tween(card, { Position = UDim2.new(1, px(320), 0, 0) }, 160)
				task.wait(0.18)
				card.Visible = false
				card.Parent = nil
				table.insert(H7B.ToastPool, card)
			end
		end)
		for index, item in ipairs(H7B.Toasts) do
			if item.card == card then
				table.remove(H7B.Toasts, index)
				break
			end
		end
	end)

	return card
end

--// tooltip (WalverTooltip) ----------------------------------------------------
local tooltipFrame = nil
function H7B:Tooltip(text, parent)
	if tooltipFrame then
		pcall(function()
			tooltipFrame.Visible = false
		end)
	end
	if not text or text == "" then
		return nil
	end
	tooltipFrame = tooltipFrame or make("TextLabel", {
		Name = "H7B_Tooltip",
		BackgroundColor3 = H7B.Theme.raised,
		BackgroundTransparency = 0.02,
		BorderSizePixel = 0,
		TextWrapped = true,
		Font = Enum.Font.Gotham,
		TextSize = px(12),
		TextColor3 = H7B.Theme.text,
		TextXAlignment = Enum.TextXAlignment.Left,
		AutomaticSize = Enum.AutomaticSize.XY,
		Size = UDim2.new(0, px(220), 0, 0),
		ZIndex = 60,
		Visible = false,
	}, H7B.Root)
	if not tooltipFrame then
		return nil
	end
	corner(tooltipFrame, 8)
	padding(tooltipFrame, 8)
	tooltipFrame.Text = tostring(text)
	tooltipFrame.Position = UDim2.new(0.5, 0, 0.5, px(120))
	tooltipFrame.Visible = true
	task.delay(4, function()
		pcall(function()
			tooltipFrame.Visible = false
		end)
	end)
	return tooltipFrame
end

--// root / window --------------------------------------------------------------
-- Candidate containers, best first. Executors differ wildly: `gethui()` is the only one that works
-- on clients that protect CoreGui, and PlayerGui always works. Parent writing is verified, because a
-- refused write used to leave the whole window parented to nil — a live "logo visible, window
-- invisible, nothing responds" state.
local function guiCandidates()
	local list = {}
	local function add(inst)
		if inst ~= nil then
			for _, existing in ipairs(list) do
				if existing == inst then
					return
				end
			end
			table.insert(list, inst)
		end
	end
	pcall(function()
		if gethui then
			add(gethui())
		end
	end)
	add(CoreGui)
	pcall(function()
		add(game:GetService("CoreGui"))
	end)
	pcall(function()
		if player then
			add(player:FindFirstChildOfClass("PlayerGui"))
		end
	end)
	pcall(function()
		if player then
			add(player:WaitForChild("PlayerGui", 2))
		end
	end)
	return list
end
H7B.GuiCandidates = guiCandidates

local function mountInto(gui)
	for _, target in ipairs(guiCandidates()) do
		local ok = pcall(function()
			gui.Parent = target
		end)
		if ok and gui.Parent ~= nil then
			return target
		end
	end
	return nil
end

function H7B:Mount()
	if H7B.Root and H7B.Root.Parent ~= nil then
		return H7B.Root
	end
	if H7B.Root and H7B.Root.Parent == nil then
		-- the ScreenGui was orphaned (parent removed / respawn): put it back instead of rebuilding
		local again = mountInto(H7B.Root)
		if again then
			return H7B.Root
		end
	end
	local ok, gui = pcall(function()
		local guiObject = Instance.new("ScreenGui")
		guiObject.Name = "WalverH7B"
		guiObject.ResetOnSpawn = false
		guiObject.IgnoreGuiInset = true
		guiObject.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
		guiObject.DisplayOrder = 10
		return guiObject
	end)
	if not ok or not gui then
		H7B.RecordError("mount", "ScreenGui could not be created")
		return nil
	end
	if not mountInto(gui) then
		H7B.RecordError("mount", "no container accepted the ScreenGui (gethui / CoreGui / PlayerGui)")
		return nil
	end
	H7B.Root = gui
	H7B:ToastLayer()
	return H7B.Root
end

-- Called by the hub watchdog: keeps the UI on screen even if the container is rebuilt by the client.
function H7B:EnsureMount()
	if H7B.Root and H7B.Root.Parent ~= nil then
		pcall(function()
			H7B.Root.Enabled = true
		end)
		return true
	end
	return self:Mount() ~= nil
end

function H7B:ToastLayer()
	return ensureToastLayer(H7B.Root)
end

local Viewport = Vector2.new(1280, 720)
pcall(function()
	Viewport = workspace.CurrentCamera.ViewportSize
end)

function H7B:IsMobile()
	if H7B.Mobile ~= nil then
		return H7B.Mobile
	end
	local touch = false
	pcall(function()
		touch = UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled
	end)
	if touch then
		return true
	end
	return Viewport.X < 900 or Viewport.Y < 520
end

function H7B:Unload()
	for _, tab in pairs(H7B.Windows or {}) do
		pcall(function()
			tab:Destroy()
		end)
	end
	if H7B.Root then
		pcall(function()
			H7B.Root:Destroy()
		end)
	end
	H7B.Root = nil
	toastStack = nil
	H7B.MyWindow = nil
end

function H7B:SetAnimation(cfg)
	cfg = cfg or {}
	H7B.Animations = cfg.Style ~= "Off" and cfg.Elements ~= false
	local speed = tonumber(cfg.Speed) or 1
	if speed > 3 then
		speed = speed / 100
	end
	H7B.AnimSpeed = math.max(0.05, speed)
end

function H7B:SetScale(percent)
	local pct = tonumber(percent) or 100
	H7B.Scale = clamp(pct / 100, 0.6, 1.6)
	if H7B.MyWindow then
		pcall(function()
			H7B.MyWindow:Relayout()
		end)
	end
end


--// signal helpers (every connection is optional: no event = no crash) --------
local function on(instance, event, fn)
	if not instance or type(fn) ~= "function" then
		return nil
	end
	local ok, signal = pcall(function()
		return instance[event]
	end)
	if ok and signal and type(signal.Connect) == "function" then
		local connected, connection = pcall(function()
			return signal:Connect(fn)
		end)
		if connected then
			return connection
		end
	end
	return nil
end

-- Multi-input activation. Live mobile reports showed taps that never reached a GuiButton
-- (Activated swallowed by the ScrollingFrame drag, or not fired at all on some executors), which
-- made the whole UI look dead. Every interactive row now fires on Activated *and* on a pointer /
-- touch release, with a 250 ms debounce so one tap can never toggle twice.
local lastTap = setmetatable({}, { __mode = "k" })
local function bindTap(instance, fn)
	if not instance or type(fn) ~= "function" then
		return nil
	end
	local function fire()
		local now = tick()
		local previous = lastTap[instance]
		if previous and (now - previous) < 0.25 then
			return
		end
		lastTap[instance] = now
		local ok, err = pcall(fn)
		if not ok then
			H7B.RecordError("tap " .. tostring(instance.Name or "control"), err)
		end
	end
	on(instance, "Activated", fire)
	on(instance, "MouseButton1Click", fire)
	on(instance, "TouchTap", fire)
	on(instance, "InputEnded", function(input)
		local kind = input and input.UserInputType
		if kind == Enum.UserInputType.MouseButton1 or kind == Enum.UserInputType.Touch then
			fire()
		end
	end)
	return fire
end
H7B.BindTap = bindTap

local function onChanged(instance, property, fn)
	if not instance or type(fn) ~= "function" then
		return nil
	end
	local ok, signal = pcall(function()
		return instance:GetPropertyChangedSignal(property)
	end)
	if ok and signal then
		return on({ Changed = signal }, "Changed", fn)
	end
	return nil
end

--// element proxies -----------------------------------------------------------
local Element = {}
Element.__index = Element

local function descProxy(element)
	local store = { Text = "" }
	return setmetatable({}, {
		__index = function(_, key)
			return store[key]
		end,
		__newindex = function(_, key, value)
			store[key] = value
			if key == "Text" and element.Label then
				pcall(function()
					element.Label.Text = tostring(value)
				end)
			end
		end,
	})
end

local function newElement(kind, spec, tab)
	local element = setmetatable({
		Kind = kind,
		Spec = spec,
		Tab = tab,
		Label = nil,
		Value = spec.default,
	}, Element)
	element.DESCRIPTION_LABEL = descProxy(element)
	element.DESCRIPTION_LABEL.Text = spec.desc or ""
	if spec.flag then
		if H7B.Flags[spec.flag] == nil then
			H7B.Flags[spec.flag] = spec.default
		end
		element.Value = H7B.Flags[spec.flag]
		spec.default = element.Value
	end
	-- Sections and paragraphs are not actionable, so they stay out of the
	-- palette index (only toggles / buttons / sliders / dropdowns / boxes go in).
	if spec.name and kind ~= "Section" and kind ~= "Paragraph" then
		table.insert(H7B.Controls, {
			tab = tab.Name,
			kind = kind,
			name = tostring(spec.name),
			spec = spec,
			element = element,
		})
	end
	return element
end

function Element:SetValue(value)
	self.Value = value
	self.Spec.default = value
	if self.Spec.flag then
		H7B.Flags[self.Spec.flag] = value
	end
	if self.Refresh then
		pcall(self.Refresh, value)
	end
end

function Element:GetValue()
	return self.Value
end

function Element:SetEnabled(options)
	if self.Spec.kind == "Dropdown" and type(options) == "table" then
		self.Spec.options = options
		if self.RefreshOptions then
			pcall(self.RefreshOptions, options)
		end
	end
	return true
end

function Element:SetVisible(visible)
	if self.Row then
		pcall(function()
			self.Row.Visible = visible
		end)
	end
end

function Element:Fire()
	if type(self.Spec.callback) == "function" then
		pcall(self.Spec.callback, self.Value)
	end
end

--// control renderers ---------------------------------------------------------
local Render = {}

function Render.Section(spec, parent, tab)
	local row = make("TextButton", {
		Name = "H7B_Section",
		Text = "",
		AutoButtonColor = false,
		BackgroundTransparency = 1,
		Size = UDim2.new(1, 0, 0, px(30)),
		LayoutOrder = spec.order,
		Parent = parent,
	})
	if not row then
		return nil
	end
	local text = label(row, spec.name, 13, H7B.Theme.text, true)
	if text then
		text.Size = UDim2.new(1, -px(24), 1, 0)
		text.Position = UDim2.new(0, px(6), 0, 0)
		H7B:OnPaint(function(theme)
			text.TextColor3 = theme.text
		end)
	end
	local chevron = label(row, "▾", 14, H7B.Theme.muted)
	if chevron then
		chevron.Size = UDim2.new(0, px(16), 1, 0)
		chevron.Position = UDim2.new(1, -px(20), 0, 0)
	end
	local divider = make("Frame", {
		BackgroundColor3 = H7B.Theme.stroke,
		BackgroundTransparency = 0.4,
		BorderSizePixel = 0,
		Size = UDim2.new(1, 0, 0, 1),
		Position = UDim2.new(0, 0, 1, -1),
		Parent = row,
	})
	local collapsed = false
	bindTap(row, function()
		collapsed = not collapsed
		if chevron then
			chevron.Text = collapsed and "▸" or "▾"
		end
		for _, child in ipairs(spec.children or {}) do
			if child.Row then
				child.Row.Visible = not collapsed
			end
		end
		if divider then
			divider.Visible = true
		end
	end)
	return row
end

function Render.Paragraph(spec, parent)
	local holder = make("Frame", {
		Name = "H7B_Paragraph",
		BackgroundTransparency = 1,
		Size = UDim2.new(1, 0, 0, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		LayoutOrder = spec.order,
		Parent = parent,
	})
	if not holder then
		return nil
	end
	local title = label(holder, spec.name, 12, H7B.Theme.accent, true)
	if title then
		title.Size = UDim2.new(1, 0, 0, px(16))
		title.Position = UDim2.new(0, px(6), 0, 0)
	end
	local body = make("TextLabel", {
		Text = tostring(spec.desc or ""),
		BackgroundTransparency = 1,
		Font = Enum.Font.Gotham,
		TextSize = px(12),
		TextColor3 = H7B.Theme.muted,
		TextXAlignment = Enum.TextXAlignment.Left,
		TextYAlignment = Enum.TextYAlignment.Top,
		TextWrapped = true,
		RichText = true,
		Size = UDim2.new(1, -px(12), 0, 0),
		Position = UDim2.new(0, px(6), 0, px(18)),
		AutomaticSize = Enum.AutomaticSize.Y,
		Parent = holder,
	})
	H7B:OnPaint(function(theme)
		if body then
			body.TextColor3 = theme.muted
		end
	end)
	return holder, body
end

function Render.Toggle(spec, parent, element)
	local row = make("TextButton", {
		Name = "H7B_Toggle",
		Text = "",
		AutoButtonColor = false,
		BackgroundTransparency = 1,
		Size = UDim2.new(1, 0, 0, px(38)),
		LayoutOrder = spec.order,
		Parent = parent,
	})
	if not row then
		return nil
	end
	local title = label(row, spec.name, 12.5, H7B.Theme.text)
	if title then
		title.Size = UDim2.new(1, -px(64), 0, px(18))
		title.Position = UDim2.new(0, px(6), 0, px(4))
		title.TextTruncate = Enum.TextTruncate.AtEnd
	end
	local sub = label(row, spec.desc or "", 11, H7B.Theme.muted)
	if sub then
		sub.Size = UDim2.new(1, -px(70), 0, px(14))
		sub.Position = UDim2.new(0, px(6), 0, px(20))
		sub.TextTruncate = Enum.TextTruncate.AtEnd
	end

	local track = make("Frame", {
		BackgroundColor3 = H7B.Theme.raised,
		BorderSizePixel = 0,
		Size = UDim2.new(0, px(38), 0, px(20)),
		AnchorPoint = Vector2.new(1, 0.5),
		Position = UDim2.new(1, -px(6), 0.5, 0),
		Parent = row,
	})
	local knob = nil
	local knobStroke = nil
	if track then
		corner(track, 10)
		knob = make("Frame", {
			BackgroundColor3 = H7B.Theme.muted,
			BorderSizePixel = 0,
			Size = UDim2.new(0, px(16), 0, px(16)),
			Position = UDim2.new(0, px(2), 0.5, -px(8)),
			Parent = track,
		})
		if knob then
			corner(knob, 8)
			knobStroke = stroke(knob, H7B.Theme.stroke, 1, 0.5)
		end
	end

	local value = element.Value
	if value == nil then
		value = spec.default == true
	end

	local function paint(on)
		if track then
			track.BackgroundColor3 = on and H7B.Theme.accent or H7B.Theme.raised
			track.BackgroundTransparency = on and 0.15 or 0
		end
		if knob then
			H7B.Animator.Tween(knob, {
				Position = on and UDim2.new(1, -px(18), 0.5, -px(8)) or UDim2.new(0, px(2), 0.5, -px(8)),
				BackgroundColor3 = on and rgb(255, 255, 255) or H7B.Theme.muted,
			}, 100)
		end
	end
	paint(value == true)
	H7B.ToggleStates[element] = value == true

	H7B:OnPaint(function()
		if sub then
			sub.TextColor3 = H7B.Theme.muted
		end
		if knobStroke then
			knobStroke.Color = H7B.Theme.stroke
		end
		paint(value == true)
	end)

	bindTap(row, function()
		value = not value
		element.Value = value
		element.Spec.default = value
		if spec.flag then
			H7B.Flags[spec.flag] = value
			H7B:SaveFlags()
		end
		paint(value == true)
		H7B.ToggleStates[element] = value == true
		if type(spec.callback) == "function" then
			pcall(spec.callback, value)
		end
	end)

	element.Refresh = function(newValue)
		value = newValue == true
		paint(value)
		H7B.ToggleStates[element] = value
	end
	return row
end

function Render.Button(spec, parent)
	local btn = make("TextButton", {
		Name = "H7B_Button",
		Text = "",
		AutoButtonColor = false,
		BackgroundColor3 = H7B.Theme.raised,
		BorderSizePixel = 0,
		Size = UDim2.new(1, 0, 0, px(32)),
		LayoutOrder = spec.order,
		Parent = parent,
	})
	if not btn then
		return nil
	end
	corner(btn, 8)
	local btnStroke = stroke(btn, H7B.Theme.stroke, 1, 0.5)
	local text = label(btn, spec.name, 12.5, H7B.Theme.text)
	if text then
		text.Size = UDim2.new(1, -px(16), 1, 0)
		text.Position = UDim2.new(0, px(8), 0, 0)
	end
	H7B:OnPaint(function(theme)
		btn.BackgroundColor3 = theme.raised
		if btnStroke then
			btnStroke.Color = theme.stroke
		end
		if text then
			text.TextColor3 = theme.text
		end
	end)
	on(btn, "MouseEnter", function()
		H7B.Animator.Tween(btn, { BackgroundColor3 = H7B.Theme.panel }, 120)
		if spec.desc and spec.desc ~= "" then
			H7B:Tooltip(spec.desc)
		end
	end)
	on(btn, "MouseLeave", function()
		H7B.Animator.Tween(btn, { BackgroundColor3 = H7B.Theme.raised }, 120)
	end)
	bindTap(btn, function()
		H7B.Animator.Tween(btn, { BackgroundColor3 = H7B.Theme.accent }, 60)
		task.delay(0.09, function()
			pcall(function()
				H7B.Animator.Tween(btn, { BackgroundColor3 = H7B.Theme.raised }, 120)
			end)
		end)
		if type(spec.callback) == "function" then
			pcall(spec.callback)
		end
	end)
	return btn
end

function Render.Slider(spec, parent, element)
	local row = make("Frame", {
		Name = "H7B_Slider",
		BackgroundTransparency = 1,
		Size = UDim2.new(1, 0, 0, px(44)),
		LayoutOrder = spec.order,
		Parent = parent,
	})
	if not row then
		return nil
	end
	local minValue = tonumber(spec.min) or 0
	local maxValue = tonumber(spec.max) or 100
	local step = tonumber(spec.increment) or tonumber(spec.step) or 1
	local value = tonumber(element.Value) or tonumber(spec.default) or minValue

	local title = label(row, spec.name, 12.5, H7B.Theme.text)
	if title then
		title.Size = UDim2.new(1, -px(80), 0, px(18))
		title.Position = UDim2.new(0, px(6), 0, px(2))
	end
	local bubble = label(row, tostring(value), 12, H7B.Theme.accent, true)
	if bubble then
		bubble.Size = UDim2.new(0, px(70), 0, px(18))
		bubble.Position = UDim2.new(1, -px(76), 0, px(2))
		bubble.TextXAlignment = Enum.TextXAlignment.Right
	end
	local track = make("TextButton", {
		Name = "Track",
		Text = "",
		AutoButtonColor = false,
		BackgroundColor3 = H7B.Theme.raised,
		BorderSizePixel = 0,
		Size = UDim2.new(1, -px(12), 0, px(8)),
		Position = UDim2.new(0, px(6), 0, px(28)),
		Parent = row,
	})
	local fill, knob
	if track then
		corner(track, 4)
		fill = make("Frame", {
			BackgroundColor3 = H7B.Theme.accent,
			BorderSizePixel = 0,
			Size = UDim2.new(0, 0, 1, 0),
			Parent = track,
		})
		if fill then
			corner(fill, 4)
		end
		knob = make("Frame", {
			BackgroundColor3 = rgb(255, 255, 255),
			BorderSizePixel = 0,
			Size = UDim2.new(0, px(12), 0, px(12)),
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.new(0, 0, 0.5, 0),
			Parent = track,
		})
		if knob then
			corner(knob, 6)
		end
	end

	local function apply(newValue, fire)
		newValue = clamp(tonumber(newValue) or minValue, minValue, maxValue)
		if step > 0 then
			newValue = minValue + math.floor((newValue - minValue) / step + 0.5) * step
			newValue = clamp(newValue, minValue, maxValue)
		end
		value = newValue
		element.Value = value
		element.Spec.default = value
		if spec.flag then
			H7B.Flags[spec.flag] = value
			H7B:SaveFlags()
		end
		local ratio = (maxValue > minValue) and ((value - minValue) / (maxValue - minValue)) or 0
		if fill then
			fill.Size = UDim2.new(ratio, 0, 1, 0)
		end
		if knob then
			knob.Position = UDim2.new(ratio, 0, 0.5, 0)
		end
		if bubble then
			local shown = value
			if shown == math.floor(shown) then
				bubble.Text = tostring(math.floor(shown))
			else
				bubble.Text = string.format("%.2f", shown)
			end
		end
		if fire and type(spec.callback) == "function" then
			pcall(spec.callback, value)
		end
	end

	apply(value, false)

	element.Refresh = function(newValue)
		apply(newValue, false)
	end

	if track then
		local dragging = false
		local function fromX(x)
			local width = track.AbsoluteSize.X
			if width <= 0 then
				return
			end
			local ratio = clamp((x - track.AbsolutePosition.X) / width, 0, 1)
			apply(minValue + ratio * (maxValue - minValue), true)
		end
		on(track, "InputBegan", function(input)
			if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
				dragging = true
				fromX(input.Position.X)
			end
		end)
		on(track, "InputEnded", function()
			dragging = false
		end)
		if UserInputService then
			on(UserInputService, "InputChanged", function(input)
				if dragging and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
					fromX(input.Position.X)
				end
			end)
			on(UserInputService, "InputEnded", function(input)
				if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
					dragging = false
				end
			end)
		end
	end

	H7B:OnPaint(function(theme)
		if track then
			track.BackgroundColor3 = theme.raised
		end
		if fill then
			fill.BackgroundColor3 = theme.accent
		end
		if bubble then
			bubble.TextColor3 = theme.accent
		end
	end)
	return row
end

local OpenDropdown = nil

function Render.Dropdown(spec, parent, element)
	-- A dropdown used to show only its current value, so a row read "Balanced" with nothing saying
	-- what it set. Named dropdowns are now two-line: title (muted) + value.
	local hasTitle = type(spec.name) == "string" and spec.name ~= ""
	local row = make("TextButton", {
		Name = "H7B_Dropdown",
		Text = "",
		AutoButtonColor = false,
		BackgroundColor3 = H7B.Theme.raised,
		BorderSizePixel = 0,
		Size = UDim2.new(1, 0, 0, px(hasTitle and 46 or 34)),
		LayoutOrder = spec.order,
		Parent = parent,
	})
	if not row then
		return nil
	end
	corner(row, 8)
	local rowStroke = stroke(row, H7B.Theme.stroke, 1, 0.6)
	if hasTitle then
		local title = label(row, spec.name, 11.5, H7B.Theme.muted)
		if title then
			title.Name = "H7B_DropdownTitle"
			title.Size = UDim2.new(1, -px(34), 0, px(16))
			title.Position = UDim2.new(0, px(8), 0, px(5))
			title.TextXAlignment = Enum.TextXAlignment.Left
			title.TextTruncate = Enum.TextTruncate.AtEnd
		end
	end
	local text = label(row, tostring(element.Value or spec.default or "Select"), 12.5, H7B.Theme.text)
	if text then
		text.Size = UDim2.new(1, -px(34), hasTitle and UDim2.new(0, px(20)) or UDim2.new(1, 0))
		text.Position = UDim2.new(0, px(8), 0, hasTitle and px(21) or 0)
		text.TextXAlignment = hasTitle and Enum.TextXAlignment.Left or Enum.TextXAlignment.Left
		text.TextTruncate = Enum.TextTruncate.AtEnd
	end
	local chevron = label(row, "▾", 13, H7B.Theme.muted)
	if chevron then
		chevron.Size = UDim2.new(0, px(20), 1, 0)
		chevron.Position = UDim2.new(1, -px(24), 0, 0)
	end

	local function displayValue(value)
		if type(value) == "table" then
			local parts = {}
			for _, item in ipairs(value) do
				table.insert(parts, tostring(item))
			end
			if #parts == 0 then
				return "Select"
			end
			return table.concat(parts, ", ")
		end
		return tostring(value or "Select")
	end

	if text then
		text.Text = displayValue(element.Value)
	end

	local function setValue(newValue, fire)
		element.Value = newValue
		element.Spec.default = newValue
		if spec.flag then
			H7B.Flags[spec.flag] = newValue
			H7B:SaveFlags()
		end
		if text then
			text.Text = displayValue(newValue)
		end
		if fire and type(spec.callback) == "function" then
			pcall(spec.callback, newValue)
		end
	end
	element.Refresh = function(newValue)
		setValue(newValue, false)
	end

	bindTap(row, function()
		if OpenDropdown then
			pcall(function()
				OpenDropdown:Destroy()
			end)
			OpenDropdown = nil
		end
		local options = spec.options or {}
		local height = math.min(#options, 8) * px(28) + px(48)
		local panel = make("Frame", {
			BackgroundColor3 = H7B.Theme.panel,
			BorderSizePixel = 0,
			Size = UDim2.new(0, math.max(px(180), row.AbsoluteSize.X), 0, height),
			Position = UDim2.new(0, row.AbsolutePosition.X, 0, row.AbsolutePosition.Y + row.AbsoluteSize.Y + px(4)),
			ZIndex = 55,
			Parent = H7B.Root,
		})
		if not panel then
			return
		end
		corner(panel, 10)
		stroke(panel, H7B.Theme.accent, 1, 0.5)
		padding(panel, 6, 6, 6)
		local search = nil
		if #options > 8 then
			search = make("TextBox", {
				Text = "",
				PlaceholderText = "Search…",
				PlaceholderColor3 = H7B.Theme.muted,
				BackgroundColor3 = H7B.Theme.raised,
				BorderSizePixel = 0,
				Font = Enum.Font.Gotham,
				TextSize = px(12),
				TextColor3 = H7B.Theme.text,
				ClearTextOnFocus = false,
				Size = UDim2.new(1, 0, 0, px(26)),
				Parent = panel,
			})
			if search then
				corner(search, 6)
			end
		end
		local list = make("ScrollingFrame", {
			BackgroundTransparency = 1,
			BorderSizePixel = 0,
			Size = UDim2.new(1, 0, 1, search and -px(30) or 0),
			Position = UDim2.new(0, 0, 0, search and px(30) or 0),
			ScrollBarThickness = px(3),
			CanvasSize = UDim2.new(0, 0, 0, 0),
			AutomaticCanvasSize = Enum.AutomaticSize.Y,
			Parent = panel,
		})
		if list then
			listLayout(list, Enum.FillDirection.Vertical, 2)
		end
		local function buildOptions(filter)
			if not list then
				return
			end
			for _, child in ipairs(list:GetChildren()) do
				if child:IsA("TextButton") then
					child:Destroy()
				end
			end
			local lower = string.lower(tostring(filter or ""))
			for index, option in ipairs(options) do
				local name = tostring(option)
				if lower == "" or string.find(string.lower(name), lower, 1, true) then
					local optionButton = make("TextButton", {
						Text = "",
						AutoButtonColor = false,
						BackgroundColor3 = H7B.Theme.raised,
						BackgroundTransparency = 0.4,
						BorderSizePixel = 0,
						Size = UDim2.new(1, 0, 0, px(24)),
						LayoutOrder = index,
						Parent = list,
					})
					if optionButton then
						corner(optionButton, 6)
						local optionText = label(optionButton, name, 12, H7B.Theme.text)
						if optionText then
							optionText.Size = UDim2.new(1, -px(12), 1, 0)
							optionText.Position = UDim2.new(0, px(6), 0, 0)
							optionText.TextTruncate = Enum.TextTruncate.AtEnd
						end
						bindTap(optionButton, function()
							setValue(option, true)
							pcall(function()
								panel:Destroy()
							end)
							OpenDropdown = nil
						end)
					end
				end
			end
		end
		buildOptions("")
		if search then
			onChanged(search, "Text", function()
				buildOptions(search.Text)
			end)
		end
		OpenDropdown = panel
		task.delay(8, function()
			pcall(function()
				if panel and panel.Parent then
					panel:Destroy()
				end
			end)
		end)
	end)

	element.RefreshOptions = function(options)
		spec.options = options
		if text then
			text.Text = displayValue(element.Value)
		end
	end

	H7B:OnPaint(function(theme)
		row.BackgroundColor3 = theme.raised
		if rowStroke then
			rowStroke.Color = theme.stroke
		end
		if text then
			text.TextColor3 = theme.text
		end
		if chevron then
			chevron.TextColor3 = theme.muted
		end
	end)
	return row
end

function Render.TextBox(spec, parent, element)
	local row = make("Frame", {
		Name = "H7B_TextBox",
		BackgroundTransparency = 1,
		Size = UDim2.new(1, 0, 0, px(38)),
		LayoutOrder = spec.order,
		Parent = parent,
	})
	if not row then
		return nil
	end
	local title = label(row, spec.name, 12, H7B.Theme.muted)
	if title then
		title.Size = UDim2.new(1, -px(12), 0, px(14))
		title.Position = UDim2.new(0, px(6), 0, 0)
		title.TextTruncate = Enum.TextTruncate.AtEnd
	end
	local box = make("TextBox", {
		Text = tostring(element.Value or spec.default or ""),
		PlaceholderText = tostring(spec.placeholder or ""),
		PlaceholderColor3 = H7B.Theme.muted,
		BackgroundColor3 = H7B.Theme.raised,
		BorderSizePixel = 0,
		Font = Enum.Font.Gotham,
		TextSize = px(12),
		TextColor3 = H7B.Theme.text,
		TextXAlignment = Enum.TextXAlignment.Left,
		ClearTextOnFocus = false,
		Size = UDim2.new(1, -px(12), 0, px(20)),
		Position = UDim2.new(0, px(6), 0, px(16)),
		Parent = row,
	})
	if box then
		corner(box, 6)
		make("UIPadding", {
			PaddingLeft = UDim.new(0, px(6)),
			PaddingRight = UDim.new(0, px(6)),
		}, box)
		on(box, "FocusLost", function()
			local value = tostring(box.Text or "")
			element.Value = value
			element.Spec.default = value
			if spec.flag then
				H7B.Flags[spec.flag] = value
				H7B:SaveFlags()
			end
			if type(spec.callback) == "function" then
				pcall(spec.callback, value)
			end
		end)
	end
	element.Refresh = function(newValue)
		if box then
			box.Text = tostring(newValue or "")
		end
	end
	H7B:OnPaint(function(theme)
		if box then
			box.BackgroundColor3 = theme.raised
			box.TextColor3 = theme.text
			box.PlaceholderColor3 = theme.muted
		end
		if title then
			title.TextColor3 = theme.muted
		end
	end)
	return row
end

function Render.Keybind(spec, parent, element)
	local chip = make("TextButton", {
		Name = "H7B_Keybind",
		Text = "",
		AutoButtonColor = false,
		BackgroundColor3 = H7B.Theme.raised,
		BorderSizePixel = 0,
		Size = UDim2.new(0, px(72), 0, px(24)),
		LayoutOrder = spec.order,
		Parent = parent,
	})
	if not chip then
		return nil
	end
	corner(chip, 6)
	local text = label(chip, tostring(spec.default or "None"), 11, H7B.Theme.accent, true)
	if text then
		text.Size = UDim2.new(1, 0, 1, 0)
		text.TextXAlignment = Enum.TextXAlignment.Center
	end
	local capturing = false
	bindTap(chip, function()
		capturing = true
		if text then
			text.Text = "press…"
		end
	end)
	if UserInputService then
		on(UserInputService, "InputBegan", function(input)
			if not capturing then
				return
			end
			capturing = false
			local name = tostring(input.KeyCode)
			name = string.gsub(name, "Enum.KeyCode.", "")
			if text then
				text.Text = name
			end
			element.Value = name
			element.Spec.default = name
			if type(spec.callback) == "function" then
				pcall(spec.callback, name)
			end
		end)
	end
	return chip
end

function Render.Progress(spec, parent, element)
	local row = make("Frame", {
		Name = "H7B_Progress",
		BackgroundTransparency = 1,
		Size = UDim2.new(1, 0, 0, px(26)),
		LayoutOrder = spec.order,
		Parent = parent,
	})
	if not row then
		return nil
	end
	local title = label(row, spec.name, 11.5, H7B.Theme.muted)
	if title then
		title.Size = UDim2.new(1, -px(12), 0, px(12))
		title.Position = UDim2.new(0, px(6), 0, 0)
	end
	local track = make("Frame", {
		BackgroundColor3 = H7B.Theme.raised,
		BorderSizePixel = 0,
		Size = UDim2.new(1, -px(12), 0, px(6)),
		Position = UDim2.new(0, px(6), 0, px(16)),
		Parent = row,
	})
	local fill
	if track then
		corner(track, 3)
		fill = make("Frame", {
			BackgroundColor3 = H7B.Theme.accent,
			BorderSizePixel = 0,
			Size = UDim2.new(0, 0, 1, 0),
			Parent = track,
		})
		if fill then
			corner(fill, 3)
		end
	end
	element.SetProgress = function(current, total)
		local ratio = (tonumber(total) or 0) > 0 and (tonumber(current) or 0) / tonumber(total) or 0
		if fill then
			H7B.Animator.Tween(fill, { Size = UDim2.new(clamp(ratio, 0, 1), 0, 1, 0) }, 120)
		end
	end
	return row
end

--// tab -----------------------------------------------------------------------
local Tab = {}
Tab.__index = Tab

local function newTab(window, config, index)
	local tab = setmetatable({
		Window = window,
		Name = (config and config.Name) or ("Tab " .. tostring(index)),
		Icon = (config and config.Icon) or "",
		Specs = {},
		Order = index,
		Built = false,
	}, Tab)
	tab.Button = make("TextButton", {
		Name = "Tab_" .. tostring(index),
		Text = "",
		AutoButtonColor = false,
		BackgroundColor3 = H7B.Theme.panel,
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		Size = UDim2.new(1, 0, 0, px(30)),
		LayoutOrder = index,
		Parent = window.Rail or window.Main or window.Root,
	})
	if tab.Button then
		corner(tab.Button, 8)
		local tabText = label(tab.Button, tab.Name, 12, H7B.Theme.muted)
		if tabText then
			tabText.Name = "Caption"
			tabText.Size = UDim2.new(1, -px(12), 1, 0)
			tabText.Position = UDim2.new(0, px(8), 0, 0)
			tabText.TextTruncate = Enum.TextTruncate.AtEnd
		end
		bindTap(tab.Button, function()
			window:Select(tab)
		end)
	end
	-- A page must exist even if a scrolling-specific property is rejected by the client: without a
	-- page Tab:Render returns early and the tab silently stays blank forever.
	local pageProps = {
		Name = "Page_" .. tostring(index),
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		Size = UDim2.new(1, 0, 1, 0),
		ScrollBarThickness = px(4),
		CanvasSize = UDim2.new(0, 0, 0, 0),
		AutomaticCanvasSize = Enum.AutomaticSize.Y,
		Visible = false,
		Parent = window.ContentHolder,
	}
	tab.Page = make("ScrollingFrame", pageProps)
	if not tab.Page then
		pageProps.AutomaticCanvasSize = nil
		pageProps.CanvasSize = nil
		pageProps.ScrollBarThickness = nil
		tab.Page = make("Frame", pageProps)
		H7B.RecordError("page " .. tostring(index), "ScrollingFrame rejected — fell back to a Frame")
	end
	if not tab.Page then
		tab.Page = make("Frame", { Name = "Page_" .. tostring(index), BackgroundTransparency = 1, Size = UDim2.new(1, 0, 1, 0), Visible = false, Parent = window.ContentHolder })
		H7B.RecordError("page " .. tostring(index), "both ScrollingFrame and Frame failed")
	end
	if tab.Page then
		listLayout(tab.Page, Enum.FillDirection.Vertical, 4)
		padding(tab.Page, 10, 10, 16)
	end
	table.insert(window.Tabs, tab)
	return tab
end

local function nextOrder(tab)
	tab.Counter = (tab.Counter or 0) + 1
	return tab.Counter
end

function Tab:AddSection(config)
	config = type(config) == "table" and config or { Name = tostring(config) }
	local spec = { kind = "Section", name = config.Name, order = nextOrder(self), children = {} }
	table.insert(self.Specs, spec)
	self.CurrentSection = spec
	return newElement("Section", spec, self)
end

function Tab:AddParagraph(name, description)
	local spec = { kind = "Paragraph", name = name, desc = description, order = nextOrder(self) }
	table.insert(self.Specs, spec)
	return newElement("Paragraph", spec, self)
end

function Tab:AddToggle(config)
	config = config or {}
	local spec = {
		kind = "Toggle",
		name = config.Name,
		desc = config.Description,
		default = config.Default,
		flag = config.Flag,
		callback = config.Callback,
		order = nextOrder(self),
	}
	table.insert(self.Specs, spec)
	if self.CurrentSection then
		table.insert(self.CurrentSection.children, { spec = spec, Row = nil })
		spec.sectionEntry = self.CurrentSection.children[#self.CurrentSection.children]
	end
	return newElement("Toggle", spec, self)
end

function Tab:AddButton(config)
	config = config or {}
	local spec = { kind = "Button", name = config.Name, desc = config.Description, callback = config.Callback, order = nextOrder(self) }
	table.insert(self.Specs, spec)
	return newElement("Button", spec, self)
end

function Tab:AddSlider(config)
	config = config or {}
	local spec = {
		kind = "Slider",
		name = config.Name,
		desc = config.Description,
		min = config.Min,
		max = config.Max,
		increment = config.Increment,
		default = config.Default,
		flag = config.Flag,
		callback = config.Callback,
		order = nextOrder(self),
	}
	table.insert(self.Specs, spec)
	return newElement("Slider", spec, self)
end

function Tab:AddDropdown(config)
	config = config or {}
	local spec = {
		kind = "Dropdown",
		name = config.Name,
		desc = config.Description,
		options = config.Options or {},
		default = config.Default,
		flag = config.Flag,
		multi = config.MultiSelect,
		callback = config.Callback,
		order = nextOrder(self),
	}
	table.insert(self.Specs, spec)
	return newElement("Dropdown", spec, self)
end

function Tab:AddTextBox(config)
	config = config or {}
	local spec = {
		kind = "TextBox",
		name = config.Name,
		desc = config.Description,
		placeholder = config.Placeholder,
		default = config.Default,
		flag = config.Flag,
		callback = config.Callback,
		order = nextOrder(self),
	}
	table.insert(self.Specs, spec)
	return newElement("TextBox", spec, self)
end

function Tab:AddDiscordInvite()
	-- Passive element: it exists for API parity with the legacy library but is not a
	-- control, so it stays out of the palette index.
	return newElement("Button", { kind = "Button", order = nextOrder(self) }, self)
end

function Tab:Render()
	if self.Built or not self.Page then
		return
	end
	self.Built = true
	-- A rail entry created ahead of its body (Window:Prebuild) that never received a single control
	-- is a section of the build that died. Say so on the page instead of showing an empty pane.
	if #self.Specs == 0 then
		local okNotice = pcall(function()
			local holder = make("Frame", {
				Name = "H7B_Unfinished",
				BackgroundColor3 = Color3.fromRGB(60, 18, 26),
				BackgroundTransparency = 0.1,
				BorderSizePixel = 0,
				Size = UDim2.new(1, 0, 0, px(72)),
				LayoutOrder = 1,
				Parent = self.Page,
			})
			if holder then
				corner(holder, 8)
				local text = label(holder, "⚠️ This tab did not finish building. Open ⭐ Info → 🩺 Diagnostics, press 🔧 Repair UI, or send 📋 Copy Diagnostics Report — your settings are untouched.", 11.5, Color3.fromRGB(255, 138, 138))
				if text then
					text.Size = UDim2.new(1, -px(16), 1, 0)
					text.Position = UDim2.new(0, px(8), 0, 0)
					text.TextWrapped = true
				end
			end
		end)
		pcall(function()
			H7B.RecordError("tab " .. tostring(self.Name), "no controls were registered (build did not reach this tab)")
		end)
		if not okNotice then
			H7B.RecordError("tab " .. tostring(self.Name), "could not draw the unfinished notice")
		end
	end
	for _, spec in ipairs(self.Specs) do
		local row = nil
		local element = spec.element
		local ok = true
		local err = nil
		ok, err = pcall(function()
			if spec.kind == "Section" then
				row = Render.Section(spec, self.Page, self)
			elseif spec.kind == "Paragraph" then
				local holder, body = Render.Paragraph(spec, self.Page)
				row = holder
				if body and spec.element then
					spec.element.Label = body
					pcall(function()
						body.Text = tostring(spec.element.DESCRIPTION_LABEL.Text or "")
					end)
				end
			elseif spec.kind == "Toggle" then
				row = Render.Toggle(spec, self.Page, spec.element or { Spec = spec, Value = spec.default })
			elseif spec.kind == "Button" then
				row = Render.Button(spec, self.Page)
			elseif spec.kind == "Slider" then
				row = Render.Slider(spec, self.Page, spec.element or { Spec = spec, Value = spec.default })
			elseif spec.kind == "Dropdown" then
				row = Render.Dropdown(spec, self.Page, spec.element or { Spec = spec, Value = spec.default })
			elseif spec.kind == "TextBox" then
				row = Render.TextBox(spec, self.Page, spec.element or { Spec = spec, Value = spec.default })
			end
		end)
		if not ok then
			-- one bad control must never blank a whole tab: draw the failure in place and keep going.
			local message = H7B.RecordError(tostring(self.Name) .. " / " .. tostring(spec.kind) .. " " .. tostring(spec.name or "?"), err)
			pcall(function()
				local rowFrame = make("Frame", {
					Name = "H7B_RenderError",
					BackgroundColor3 = Color3.fromRGB(60, 18, 26),
					BackgroundTransparency = 0.1,
					BorderSizePixel = 0,
					Size = UDim2.new(1, 0, 0, px(30)),
					LayoutOrder = spec.order,
					Parent = self.Page,
				})
				if rowFrame then
					corner(rowFrame, 6)
					local text = label(rowFrame, "⚠️ " .. message, 11.5, Color3.fromRGB(255, 138, 138))
					if text then
						text.Size = UDim2.new(1, -px(12), 1, 0)
						text.Position = UDim2.new(0, px(6), 0, 0)
						text.TextTruncate = Enum.TextTruncate.AtEnd
					end
					row = rowFrame
				end
			end)
		end
		if row and spec.element then
			spec.element.Row = row
		end
		if spec.sectionEntry then
			spec.sectionEntry.Row = row
		end
	end
	pcall(H7B.FitCanvas, self.Page)
end

--// window --------------------------------------------------------------------
-- Every page's Visible flag, set without any tween or colour logic in the way.
local function tabsFlushVisibility(win, selected)
	if not win or not win.Tabs then
		return
	end
	for _, other in ipairs(win.Tabs) do
		if other.Page then
			pcall(function()
				other.Page.Visible = (other == selected)
			end)
		end
	end
end

local Window = {}
Window.__index = Window

function Window:Select(tab, force)
	if not tab then
		tab = self.Tabs and self.Tabs[1]
	end
	if not tab then
		return
	end
	if self.Selected == tab and not force then
		-- already open: still make sure the page is really on screen
		pcall(function()
			tabsFlushVisibility(self, tab)
		end)
		return
	end
	self.Selected = tab
	-- 1) make the page visible first (a throwing tween used to abort this loop and leave every
	--    page hidden -> an empty pane that ignored clicks)
	pcall(tabsFlushVisibility, self, tab)
	-- 2) render the page
	if not tab.Built then
		local ok, err = pcall(function()
			tab:Render()
		end)
		if not ok then
			H7B.RecordError("select " .. tostring(tab.Name), err)
		end
		pcall(tabsFlushVisibility, self, tab)
	end
	pcall(H7B.FitCanvas, tab.Page)
	-- 3) cosmetics last, each one isolated: a dead tween must never cost a page
	for _, other in ipairs(self.Tabs) do
		local selected = other == tab
		pcall(function()
			local buttonText = other.Button and other.Button:FindFirstChild("Caption")
			if buttonText then
				buttonText.TextColor3 = selected and H7B.Theme.accent or H7B.Theme.muted
			end
			if other.Button then
				other.Button.BackgroundTransparency = selected and 0.82 or 1
			end
		end)
	end
end

-- Find a tab by title. Rail entries can exist before their body runs (see Window:Prebuild).
function Window:FindTab(name)
	if name == nil then
		return nil
	end
	for _, tab in ipairs(self.Tabs or {}) do
		if tostring(tab.Name) == tostring(name) then
			return tab
		end
	end
	return nil
end

function Window:MakeTab(config)
	config = config or {}
	local existing = self:FindTab(config.Name)
	if existing then
		-- Already on the rail: fill this one in instead of adding a second button with the same
		-- title. This is what keeps all 22 tabs visible even when one section of the build dies.
		existing.Prebuilt = nil
		if config.Icon and config.Icon ~= "" then
			existing.Icon = config.Icon
		end
		return existing
	end
	return newTab(self, config, #self.Tabs + 1)
end

-- Create the rail buttons + pages for tabs whose bodies come later. Nothing else changes: MakeTab
-- returns these tabs by name, so the existing build code fills them exactly as before.
function Window:Prebuild(list)
	local built = {}
	for _, entry in ipairs(list or {}) do
		local name = type(entry) == "table" and entry[1] or entry
		local icon = type(entry) == "table" and entry[2] or ""
		if name and not self:FindTab(name) then
			local tab = newTab(self, { Name = name, Icon = icon }, #self.Tabs + 1)
			if tab then
				tab.Prebuilt = true
				table.insert(built, tab)
			end
		end
	end
	return built
end

function Window:Notify(config)
	config = config or {}
	return H7B:Toast(config.Title or "Walver", config.Content or "", config.Duration or 5, config.Type or "INFO")
end

function Window:SetAnimation(cfg)
	H7B:SetAnimation(cfg)
end

function Window:Relayout()
	if not self.Main then
		return
	end
	local width = self.Width or 760
	local height = self.Height or 480
	pcall(function()
		self.Main.Size = UDim2.new(0, px(width), 0, px(height))
		self.Rail.Size = UDim2.new(0, px(150), 1, -px(80))
		self.TitleBar.Size = UDim2.new(1, 0, 0, px(44))
		self.Status.Size = UDim2.new(1, 0, 0, px(22))
	end)
end

function Window:Minimize()
	self.Minimized = not self.Minimized
	local target = self.Main or self.Root
	if target then
		pcall(function()
			target.Visible = not self.Minimized
		end)
	end
	if self.Minimizer and self.Minimizer.Button then
		pcall(function()
			self.Minimizer.Button.Visible = self.Minimized
		end)
	end
	return self.Minimized
end

function Window:Destroy()
	for _, tab in ipairs(self.Tabs) do
		pcall(function()
			if tab.Page then
				tab.Page:Destroy()
			end
			if tab.Button then
				tab.Button:Destroy()
			end
		end)
	end
	if self.Minimizer and self.Minimizer.Button then
		pcall(function()
			self.Minimizer.Button:Destroy()
		end)
	end
	if self.Root then
		pcall(function()
			self.Root:Destroy()
		end)
	end
	H7B.Root = nil
	toastStack = nil
	H7B.MyWindow = nil
	H7B.Gui = nil
end

function Window:NewMinimizer(key)
	if self.Minimizer then
		return self.Minimizer
	end
	local holder = make("Frame", {
		Name = "H7B_Minimizer",
		BackgroundTransparency = 1,
		Size = UDim2.new(0, px(46), 0, px(46)),
		Position = UDim2.new(0, px(20), 0, px(150)),
		Visible = false,
		Parent = H7B.Root,
	})
	if not holder then
		return nil
	end
	local buttonObj = make("TextButton", {
		Text = "W",
		AutoButtonColor = false,
		BackgroundColor3 = H7B.Theme.accent,
		BorderSizePixel = 0,
		Font = Enum.Font.GothamBold,
		TextSize = px(18),
		TextColor3 = rgb(255, 255, 255),
		Size = UDim2.new(1, 0, 1, 0),
		Parent = holder,
	})
	if not buttonObj then
		return nil
	end
	corner(buttonObj, 12)
	local buttonStroke = stroke(buttonObj, H7B.Theme.accent, 1, 0.2)
	H7B:OnPaint(function(theme)
		buttonObj.BackgroundColor3 = theme.accent
		if buttonStroke then
			buttonStroke.Color = theme.accent
		end
	end)

	-- drag
	local dragging, startPos, startInput = false, nil, nil
	on(buttonObj, "InputBegan", function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			dragging = true
			startPos = holder.Position
			startInput = input.Position
		end
	end)
	on(buttonObj, "InputEnded", function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			if dragging and startInput then
				local moved = (input.Position - startInput).Magnitude
				if moved < px(6) then
					self:Minimize()
				end
			end
			dragging = false
		end
	end)
	if UserInputService then
		on(UserInputService, "InputChanged", function(input)
			if dragging and startInput and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
				local delta = input.Position - startInput
				pcall(function()
					holder.Position = UDim2.new(startPos.X.Scale, startPos.X.Offset + delta.X, startPos.Y.Scale, startPos.Y.Offset + delta.Y)
				end)
			end
		end)
	end

	self.Minimizer = { Holder = holder, Button = buttonObj }
	if key and UserInputService then
		on(UserInputService, "InputBegan", function(input)
			if tostring(input.KeyCode) == tostring(key) then
				self:Minimize()
			end
		end)
	end
	return self.Minimizer
end

function Window:SetStatus(text)
	if self.StatusLabel then
		self.StatusLabel.Text = tostring(text)
	end
end

function Window:Modal(config)
	config = config or {}
	local backdrop = make("Frame", {
		Name = "H7B_Modal",
		BackgroundColor3 = rgb(0, 0, 0),
		BackgroundTransparency = 0.45,
		BorderSizePixel = 0,
		Size = UDim2.new(1, 0, 1, 0),
		ZIndex = 70,
		Parent = H7B.Root,
	})
	if not backdrop then
		return nil
	end
	local card = make("Frame", {
		BackgroundColor3 = H7B.Theme.panel,
		BorderSizePixel = 0,
		Size = UDim2.new(0, px(360), 0, px(180)),
		Position = UDim2.new(0.5, -px(180), 0.5, -px(90)),
		ZIndex = 71,
		Parent = backdrop,
	})
	if not card then
		return nil
	end
	corner(card, 14)
	stroke(card, H7B.Theme.stroke, 1, 0.4)
	padding(card, 14)
	local title = label(card, config.Title or "Walver", 15, H7B.Theme.text, true)
	if title then
		title.Size = UDim2.new(1, 0, 0, px(20))
	end
	local body = make("TextLabel", {
		Text = tostring(config.Content or ""),
		BackgroundTransparency = 1,
		Font = Enum.Font.Gotham,
		TextSize = px(12.5),
		TextColor3 = H7B.Theme.muted,
		TextWrapped = true,
		TextXAlignment = Enum.TextXAlignment.Left,
		TextYAlignment = Enum.TextYAlignment.Top,
		Size = UDim2.new(1, 0, 0, px(80)),
		Position = UDim2.new(0, 0, 0, px(28)),
		Parent = card,
	})
	local close = make("TextButton", {
		Text = "Close",
		AutoButtonColor = false,
		BackgroundColor3 = H7B.Theme.accent,
		BorderSizePixel = 0,
		Font = Enum.Font.GothamBold,
		TextSize = px(12),
		TextColor3 = rgb(255, 255, 255),
		Size = UDim2.new(0, px(88), 0, px(28)),
		Position = UDim2.new(1, -px(88), 1, -px(28)),
		Parent = card,
	})
	if close then
		corner(close, 8)
		bindTap(close, function()
			pcall(function()
				backdrop:Destroy()
			end)
		end)
	end
	H7B.Animator.Tween(card, { Size = UDim2.new(0, px(360), 0, px(180)) }, 160)
	return { Frame = backdrop, Card = card, Body = body, Close = close }
end

function Window:ColorPicker(initial, onChange)
	local picker = { R = 255, G = 255, B = 255 }
	if type(initial) == "table" then
		picker.R = math.floor((initial.R or 1) * 255)
		picker.G = math.floor((initial.G or 1) * 255)
		picker.B = math.floor((initial.B or 1) * 255)
	end
	local modal = self:Modal({ Title = "Colour", Content = "Drag the three channels. The swatch updates live." })
	if not modal then
		return nil
	end
	local swatch = make("Frame", {
		BackgroundColor3 = rgb(picker.R, picker.G, picker.B),
		BorderSizePixel = 0,
		Size = UDim2.new(1, 0, 0, px(28)),
		Position = UDim2.new(0, 0, 0, px(96)),
		Parent = modal.Card,
	})
	if swatch then
		corner(swatch, 8)
	end
	local function emit()
		local color = rgb(picker.R, picker.G, picker.B)
		if swatch then
			swatch.BackgroundColor3 = color
		end
		if type(onChange) == "function" then
			pcall(onChange, color, picker)
		end
	end
	local channels = { { key = "R", name = "Red" }, { key = "G", name = "Green" }, { key = "B", name = "Blue" } }
	for index, channel in ipairs(channels) do
		local holder = make("Frame", {
			BackgroundTransparency = 1,
			Size = UDim2.new(1, 0, 0, px(20)),
			Position = UDim2.new(0, 0, 0, px(132) + (index - 1) * px(22)),
			Parent = modal.Card,
		})
		if holder then
			local name = label(holder, channel.name, 11, H7B.Theme.muted)
			if name then
				name.Size = UDim2.new(0, px(44), 1, 0)
			end
			local valueLabel = label(holder, tostring(picker[channel.key]), 11, H7B.Theme.accent, true)
			if valueLabel then
				valueLabel.Size = UDim2.new(0, px(34), 1, 0)
				valueLabel.Position = UDim2.new(1, -px(34), 0, 0)
				valueLabel.TextXAlignment = Enum.TextXAlignment.Right
			end
			local track = make("TextButton", {
				Text = "",
				AutoButtonColor = false,
				BackgroundColor3 = H7B.Theme.raised,
				BorderSizePixel = 0,
				Size = UDim2.new(1, -px(86), 0, px(6)),
				Position = UDim2.new(0, px(48), 0.5, -px(3)),
				Parent = holder,
			})
			if track then
				corner(track, 3)
				bindTap(track, function()
					picker[channel.key] = (picker[channel.key] + 32) % 256
					valueLabel.Text = tostring(picker[channel.key])
					emit()
				end)
			end
		end
	end
	return modal
end

function Window:LogPanel(lines)
	local modal = self:Modal({ Title = "Log", Content = "" })
	if not modal then
		return nil
	end
	local scroll = make("ScrollingFrame", {
		BackgroundColor3 = H7B.Theme.raised,
		BorderSizePixel = 0,
		Size = UDim2.new(1, 0, 0, px(120)),
		Position = UDim2.new(0, 0, 0, px(26)),
		ScrollBarThickness = px(3),
		CanvasSize = UDim2.new(0, 0, 0, 0),
		AutomaticCanvasSize = Enum.AutomaticSize.Y,
		Parent = modal.Card,
	})
	local body = make("TextLabel", {
		Text = tostring(lines or ""),
		BackgroundTransparency = 1,
		Font = Enum.Font.Code,
		TextSize = px(11),
		TextColor3 = H7B.Theme.text,
		TextWrapped = true,
		TextXAlignment = Enum.TextXAlignment.Left,
		TextYAlignment = Enum.TextYAlignment.Top,
		Size = UDim2.new(1, -px(8), 0, 0),
		Position = UDim2.new(0, px(4), 0, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		Parent = scroll,
	})
	return modal, body
end

--// command palette -----------------------------------------------------------
function Window:Palette()
	if self.PaletteGui then
		local visible = self.PaletteGui.Visible
		self.PaletteGui.Visible = not visible
		if not visible and self.PaletteBox then
			pcall(function()
				self.PaletteBox:CaptureFocus()
			end)
		end
		return
	end
	local overlay = make("Frame", {
		Name = "H7B_Palette",
		BackgroundColor3 = rgb(0, 0, 0),
		BackgroundTransparency = 0.5,
		BorderSizePixel = 0,
		Size = UDim2.new(1, 0, 1, 0),
		ZIndex = 80,
		Visible = false,
		Parent = H7B.Root,
	})
	if not overlay then
		return nil
	end
	local box = make("Frame", {
		BackgroundColor3 = H7B.Theme.panel,
		BorderSizePixel = 0,
		Size = UDim2.new(0, px(420), 0, px(46)),
		Position = UDim2.new(0.5, -px(210), 0, px(140)),
		ZIndex = 81,
		Parent = overlay,
	})
	if not box then
		return nil
	end
	corner(box, 12)
	stroke(box, H7B.Theme.accent, 1, 0.4)
	local input = make("TextBox", {
		Text = "",
		PlaceholderText = "Search any control…",
		PlaceholderColor3 = H7B.Theme.muted,
		BackgroundTransparency = 1,
		Font = Enum.Font.Gotham,
		TextSize = px(14),
		TextColor3 = H7B.Theme.text,
		TextXAlignment = Enum.TextXAlignment.Left,
		ClearTextOnFocus = false,
		Size = UDim2.new(1, -px(24), 1, 0),
		Position = UDim2.new(0, px(12), 0, 0),
		Parent = box,
	})
	local results = make("ScrollingFrame", {
		BackgroundColor3 = H7B.Theme.panel,
		BorderSizePixel = 0,
		Size = UDim2.new(0, px(420), 0, px(220)),
		Position = UDim2.new(0.5, -px(210), 0, px(190)),
		ScrollBarThickness = px(3),
		CanvasSize = UDim2.new(0, 0, 0, 0),
		AutomaticCanvasSize = Enum.AutomaticSize.Y,
		ZIndex = 81,
		Parent = overlay,
	})
	if results then
		corner(results, 12)
		padding(results, 6)
		listLayout(results, Enum.FillDirection.Vertical, 2)
	end

	local function runMatch(control)
		if not control then
			return
		end
		local spec = control.spec
		if control.kind == "Toggle" and control.element then
			control.element:SetValue(not control.element.Value)
			control.element:Fire()
			self:Notify({ Title = "Palette", Content = control.name, Duration = 3 })
		elseif type(spec.callback) == "function" then
			pcall(spec.callback)
			self:Notify({ Title = "Palette", Content = control.name, Duration = 3 })
		else
			self:Notify({ Title = "Palette", Content = control.name .. " has no direct action", Duration = 3 })
		end
		overlay.Visible = false
	end

	local current = {}
	local function refresh(filter)
		if not results then
			return
		end
		for _, child in ipairs(results:GetChildren()) do
			if child:IsA("TextButton") then
				child:Destroy()
			end
		end
		current = {}
		local lower = string.lower(tostring(filter or ""))
		for _, control in ipairs(H7B.Controls) do
			if lower == "" or string.find(string.lower(control.name), lower, 1, true) then
				table.insert(current, control)
				if #current >= 40 then
					break
				end
			end
		end
		for index, control in ipairs(current) do
			local row = make("TextButton", {
				Text = "",
				AutoButtonColor = false,
				BackgroundColor3 = H7B.Theme.raised,
				BackgroundTransparency = 0.45,
				BorderSizePixel = 0,
				Size = UDim2.new(1, 0, 0, px(26)),
				LayoutOrder = index,
				Parent = results,
			})
			if row then
				corner(row, 6)
				local rowText = label(row, control.name .. "  ·  " .. tostring(control.tab), 12, H7B.Theme.text)
				if rowText then
					rowText.Size = UDim2.new(1, -px(12), 1, 0)
					rowText.Position = UDim2.new(0, px(6), 0, 0)
					rowText.TextTruncate = Enum.TextTruncate.AtEnd
				end
				bindTap(row, function()
					runMatch(control)
				end)
			end
		end
	end

	if input then
		onChanged(input, "Text", function()
			refresh(input.Text)
		end)
		on(input, "FocusLost", function(enter)
			if enter then
				runMatch(current[1])
			end
		end)
	end
	on(overlay, "InputBegan", function(inputObject)
		if inputObject.UserInputType == Enum.UserInputType.MouseButton1 then
			overlay.Visible = false
		end
	end)
	refresh("")
	self.PaletteGui = overlay
	self.PaletteBox = input
	if UserInputService then
		on(UserInputService, "InputBegan", function(inputObject, processed)
			if processed then
				return
			end
			if tostring(inputObject.KeyCode) == "Enum.KeyCode.RightControl" then
				overlay.Visible = not overlay.Visible
				if overlay.Visible and input then
					pcall(function()
						input:CaptureFocus()
					end)
				end
			end
		end)
	end
	overlay.Visible = true
	return overlay
end

--// window construction -------------------------------------------------------
function H7B:MakeWindow(config)
	config = config or {}
	if not self:Mount() then
		H7B.RecordError("window", "no GUI container — window not created")
		return nil
	end
	if not H7B.Root then
		return nil
	end
	local width = H7B:IsMobile() and math.min(560, Viewport.X - 24) or 780
	local height = H7B:IsMobile() and math.min(620, Viewport.Y - 40) or 500

	local win = setmetatable({
		Config = config,
		Tabs = {},
		Flags = H7B.Flags,
		Width = width,
		Height = height,
		Minimized = false,
	}, Window)

	local root = make("Frame", {
		Name = "H7B_Window",
		BackgroundColor3 = H7B.Theme.bg,
		BackgroundTransparency = 0.02,
		BorderSizePixel = 0,
		Size = UDim2.new(0, px(width), 0, px(height)),
		Position = UDim2.new(0.5, -px(width) / 2, 0.5, -px(height) / 2),
		Visible = true,
		Parent = H7B.Root,
	})
	if not root then
		return nil
	end
	if root.Parent == nil then
		-- never hand back an orphaned window: it is invisible and every tap on the logo is a no-op
		pcall(function()
			root.Parent = H7B.Root
		end)
		if root.Parent == nil then
			local remounted = self:EnsureMount()
			pcall(function()
				root.Parent = H7B.Root
			end)
			H7B.RecordError("window", remounted and "window re-parented after a lost container"
				or "window could not be parented")
		end
	end
	win.Root = root
	-- `Minimize()` / `Relayout()` act on `self.Main`; it was never assigned, so hiding the window
	-- (logo tap, close button, keybind) silently did nothing. Root *is* the window frame.
	win.Main = root
	win.Frame = root
	corner(root, 16)
	local rootStroke = stroke(root, H7B.Theme.stroke, 1, 0.25)

	local titleBar = make("Frame", {
		Name = "TitleBar",
		BackgroundColor3 = H7B.Theme.panel,
		BackgroundTransparency = 0.15,
		BorderSizePixel = 0,
		Size = UDim2.new(1, 0, 0, px(44)),
		Parent = root,
	})
	win.TitleBar = titleBar
	if titleBar then
		corner(titleBar, 16)
	end

	local logo = make("Frame", {
		BackgroundColor3 = H7B.Theme.accent,
		BorderSizePixel = 0,
		Size = UDim2.new(0, px(24), 0, px(24)),
		Position = UDim2.new(0, px(12), 0.5, -px(12)),
		Parent = titleBar,
	})
	if logo then
		corner(logo, 6)
		local logoText = label(logo, "W", 14, rgb(255, 255, 255), true)
		if logoText then
			logoText.Size = UDim2.new(1, 0, 1, 0)
			logoText.TextXAlignment = Enum.TextXAlignment.Center
		end
	end

	local title = label(titleBar, config.Title or "Walver Hub", 14, H7B.Theme.text, true)
	if title then
		title.Size = UDim2.new(0, px(220), 1, 0)
		title.Position = UDim2.new(0, px(46), 0, 0)
	end
	local subtitle = label(titleBar, config.SubTitle or "", 11, H7B.Theme.muted)
	if subtitle then
		subtitle.Size = UDim2.new(0, px(340), 1, 0)
		subtitle.Position = UDim2.new(0, px(46 + 92), 0, px(13))
		subtitle.TextTruncate = Enum.TextTruncate.AtEnd
	end

	-- profile chip
	local chip = make("Frame", {
		Name = "ProfileChip",
		BackgroundColor3 = H7B.Theme.raised,
		BackgroundTransparency = 0.2,
		BorderSizePixel = 0,
		Size = UDim2.new(0, px(128), 0, px(24)),
		Position = UDim2.new(1, -px(230), 0.5, -px(12)),
		Parent = titleBar,
	})
	if chip then
		corner(chip, 12)
		local name = "Player"
		local level = "?"
		pcall(function()
			name = player.Name
			local stats = player:FindFirstChild("leaderstats")
			if stats then
				local lvl = stats:FindFirstChild("Level")
				if lvl then
					level = tostring(lvl.Value)
				end
			end
		end)
		local chipText = label(chip, name .. "  ·  Lv " .. level, 11, H7B.Theme.text)
		if chipText then
			chipText.Size = UDim2.new(1, -px(12), 1, 0)
			chipText.Position = UDim2.new(0, px(8), 0, 0)
			chipText.TextTruncate = Enum.TextTruncate.AtEnd
		end
	end

	-- title bar buttons
	local closeButton = button(titleBar, "✕", 24)
	if closeButton then
		closeButton.Position = UDim2.new(1, -px(32), 0.5, -px(12))
		local x = label(closeButton, "✕", 13, H7B.Theme.muted)
		if x then
			x.Size = UDim2.new(1, 0, 1, 0)
			x.TextXAlignment = Enum.TextXAlignment.Center
		end
		bindTap(closeButton, function()
			pcall(function()
				win:Destroy()
			end)
		end)
	end
	local minimizeButton = button(titleBar, "—", 24)
	if minimizeButton then
		minimizeButton.Position = UDim2.new(1, -px(60), 0.5, -px(12))
		local x = label(minimizeButton, "—", 13, H7B.Theme.muted)
		if x then
			x.Size = UDim2.new(1, 0, 1, 0)
			x.TextXAlignment = Enum.TextXAlignment.Center
		end
		bindTap(minimizeButton, function()
			win:Minimize()
		end)
	end
	local paletteButton = button(titleBar, "⌘", 24)
	if paletteButton then
		paletteButton.Position = UDim2.new(1, -px(88), 0.5, -px(12))
		local x = label(paletteButton, "⌘", 13, H7B.Theme.muted)
		if x then
			x.Size = UDim2.new(1, 0, 1, 0)
			x.TextXAlignment = Enum.TextXAlignment.Center
		end
		bindTap(paletteButton, function()
			win:Palette()
		end)
	end
	if closeButton then
		win.CloseButton = closeButton
	end

	-- drag the window by the title bar
	if titleBar then
		local dragging, startPos, startInput = false, nil, nil
		on(titleBar, "InputBegan", function(input)
			if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
				dragging = true
				startPos = root.Position
				startInput = input.Position
			end
		end)
		on(titleBar, "InputEnded", function()
			dragging = false
		end)
		if UserInputService then
			on(UserInputService, "InputChanged", function(input)
				if dragging and startInput and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
					local delta = input.Position - startInput
					pcall(function()
						root.Position = UDim2.new(startPos.X.Scale, startPos.X.Offset + delta.X, startPos.Y.Scale, startPos.Y.Offset + delta.Y)
					end)
				end
			end)
		end
	end

	-- tab rail
	-- The rail must exist on every client: if the scrolling properties are rejected, every tab
	-- button would be created with a nil parent and the whole rail would vanish (no tabs at all).
	local railProps = {
		Name = "TabRail",
		BackgroundColor3 = H7B.Theme.panel,
		BackgroundTransparency = 0.5,
		BorderSizePixel = 0,
		Size = UDim2.new(0, px(150), 1, -px(80)),
		Position = UDim2.new(0, px(10), 0, px(54)),
		ScrollBarThickness = px(2),
		CanvasSize = UDim2.new(0, 0, 0, 0),
		AutomaticCanvasSize = Enum.AutomaticSize.Y,
		Parent = root,
	}
	local rail = make("ScrollingFrame", railProps)
	if not rail then
		railProps.AutomaticCanvasSize = nil
		railProps.CanvasSize = nil
		railProps.ScrollBarThickness = nil
		rail = make("ScrollingFrame", railProps)
	end
	if not rail then
		rail = make("Frame", {
			Name = "TabRail",
			BackgroundColor3 = H7B.Theme.panel,
			BackgroundTransparency = 0.5,
			BorderSizePixel = 0,
			Size = UDim2.new(0, px(150), 1, -px(80)),
			Position = UDim2.new(0, px(10), 0, px(54)),
			Parent = root,
		})
	end
	if not rail then
		H7B.RecordError("rail", "no ScrollingFrame and no Frame — tabs will be attached to the window")
	end
	win.Rail = rail
	if rail then
		corner(rail, 12)
		padding(rail, 6, 6, 6)
		listLayout(rail, Enum.FillDirection.Vertical, 2)
	end

	local contentHolder = make("Frame", {
		Name = "Content",
		BackgroundTransparency = 1,
		Size = UDim2.new(1, -px(172), 1, -px(80)),
		Position = UDim2.new(0, px(162), 0, px(54)),
		Parent = root,
	})
	win.ContentHolder = contentHolder

	local status = make("Frame", {
		Name = "StatusStrip",
		BackgroundColor3 = H7B.Theme.panel,
		BackgroundTransparency = 0.35,
		BorderSizePixel = 0,
		Size = UDim2.new(1, 0, 0, px(22)),
		Position = UDim2.new(0, 0, 1, -px(22)),
		Parent = root,
	})
	win.Status = status
	local statusLabel = label(status, "v" .. H7B.Version .. "  ·  booting", 10.5, H7B.Theme.muted)
	if statusLabel then
		statusLabel.Size = UDim2.new(1, -px(16), 1, 0)
		statusLabel.Position = UDim2.new(0, px(10), 0, 0)
	end
	win.StatusLabel = statusLabel

	-- base paints (theme switch repaints everything registered)
	H7B:OnPaint(function(theme)
		root.BackgroundColor3 = theme.bg
		if titleBar then
			titleBar.BackgroundColor3 = theme.panel
		end
		if rail then
			rail.BackgroundColor3 = theme.panel
		end
		if status then
			status.BackgroundColor3 = theme.panel
		end
		if rootStroke then
			rootStroke.Color = theme.stroke
		end
		if statusLabel then
			statusLabel.TextColor3 = theme.muted
		end
		for _, tab in ipairs(win.Tabs) do
			if tab.Button then
				tab.Button.BackgroundColor3 = theme.panel
			end
		end
	end)

	-- One string builder for the strip, so a test can read exactly what the player sees.
	-- H7B.StatusNote is the hub's hook for transient state ("⏳ tab ⚔️ Main", "⚠️ boot stuck at …"):
	-- the boot trace needs somewhere visible to live, and this strip is the only chrome that exists
	-- from the very first frame.
	local function StatusText()
		local uptime = math.floor(tick() - H7BStarted)
		local ping = 0
		pcall(function()
			ping = math.floor(player:GetNetworkPing() * 1000)
		end)
		local modules = 0
		if H7B.ModuleCount then
			modules = H7B.ModuleCount()
		end
		local text = string.format(
			"Walver H7B v%s  ·  up %02d:%02d  ·  %d ms  ·  %d modules  ·  %d controls",
			H7B.Version,
			math.floor(uptime / 60),
			uptime % 60,
			ping,
			modules,
			#H7B.Controls
		)
		local note = H7B.StatusNote
		if type(note) == "function" then
			local ok, value = pcall(note)
			note = ok and value or nil
		end
		if type(note) == "string" and note ~= "" then
			text = text .. "  ·  " .. note
		end
		return text
	end
	H7B.StatusText = StatusText

	-- status strip heartbeat (1 Hz): uptime + ping + live module count
	task.spawn(function()
		while root and root.Parent do
			pcall(function()
				if statusLabel then
					statusLabel.Text = StatusText()
				end
			end)
			task.wait(1)
		end
	end)

	-- open animation
	if root then
		root.Size = UDim2.new(0, px(width) * 0.85, 0, px(height) * 0.85)
		H7B.Animator.Tween(root, { Size = UDim2.new(0, px(width), 0, px(height)) }, 180)
	end

	H7B.MyWindow = win
	H7B.Gui = root
	H7B.Windows = H7B.Windows or {}
	table.insert(H7B.Windows, win)
	return win
end

H7B.MakeWindow = H7B.MakeWindow
H7B.Gui = nil
H7B.Windows = {}

-- library-level compat
H7B.SetTheme = H7B.SetTheme
H7B.Unload = H7B.Unload
H7B.Mobile = nil

function H7B:SetModuleCount(fn)
	H7B.ModuleCount = fn
end

return H7B
