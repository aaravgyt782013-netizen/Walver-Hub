-- Minimal Roblox-environment stub: enough to boot H7B + the Walver hub headless and click controls.
local M = {}
local G = _G

--// ---- scheduler -------------------------------------------------------------
local clock = 0
local threads = {}      -- { co = coroutine, at = wakeTime }
local deferred = {}

function M.now() return clock end
function M.advance(dt)
	clock = clock + (dt or 0)
	-- resume everything whose wake time has passed
	local ready = {}
	for i = #threads, 1, -1 do
		if threads[i].at <= clock then
			table.insert(ready, table.remove(threads, i))
		end
	end
	for _, t in ipairs(ready) do
		if coroutine.status(t.co) == "suspended" then
			local ok, why, arg = coroutine.resume(t.co)
			if not ok then
				M.scriptErrors[#M.scriptErrors + 1] = tostring(why)
			elseif why == "wait" then
				table.insert(threads, { co = t.co, at = clock + (tonumber(arg) or 0) })
			end
		end
	end
end
M.scriptErrors = {}

--// ---- signals ---------------------------------------------------------------
local Signal = {}
Signal.__index = Signal
function M.newSignal(name)
	return setmetatable({ name = name, handlers = {} }, Signal)
end
function Signal:Connect(fn)
	local h = { fn = fn, connected = true }
	table.insert(self.handlers, h)
	return {
		Connected = true,
		Disconnect = function(s)
			h.connected = false
			s.Connected = false
		end,
	}
end
function Signal:Once(fn) return self:Connect(fn) end
function Signal:Wait() coroutine.yield("wait", 0) end
function Signal:Fire(...)
	for _, h in ipairs({ table.unpack(self.handlers) }) do
		if h.connected then
			local ok, err = pcall(h.fn, ...)
			if not ok then
				M.scriptErrors[#M.scriptErrors + 1] = tostring(err)
			end
		end
	end
end

--// ---- tokens ----------------------------------------------------------------
local function tok(tbl, ...)
	return setmetatable({ ... }, tbl)
end
local UDim = { __index = { __tostring = function() return "UDim" end } }
local UDim2 = { __index = { __tostring = function() return "UDim2" end } }
local function vecOps(mt, class)
	local function num(n)
		if type(n) == "table" then return n.X or 0 end
		return n or 0
	end
	local function mk(x, y, z)
		x, y, z = num(x), num(y), num(z)
		local v = { X = x, Y = y, Z = z }
		v.Magnitude = math.sqrt(x * x + y * y + (z or 0) * (z or 0))
		return setmetatable(v, mt)
	end
	local function num2(b)
		return b.X or 0, b.Y or 0, b.Z or 0
	end
	mt.__index = {
		__tostring = function() return class end,
		Dot = function(a, b)
			local bx, by, bz = num2(b)
			return a.X * bx + a.Y * by + (a.Z or 0) * bz
		end,
		Cross = function(a, b)
			local bx, by, bz = num2(b)
			local az = a.Z or 0
			return mk(a.Y * bz - az * by, az * bx - a.X * bz, a.X * by - a.Y * bx)
		end,
		Unit = function(a)
			local m = a.Magnitude
			if m == 0 then return mk(0, 0, 0) end
			return mk(a.X / m, a.Y / m, (a.Z or 0) / m)
		end,
		Lerp = function(a, b, alpha)
			local bx, by, bz = num2(b)
			return mk(a.X + (bx - a.X) * alpha, a.Y + (by - a.Y) * alpha, (a.Z or 0) + (bz - (a.Z or 0)) * alpha)
		end,
	}
	mt.__add = function(a, b)
		if type(a) == "number" then return mk(a + b.X, a + b.Y, a + (b.Z or 0)) end
		if type(b) == "number" then return mk(a.X + b, a.Y + b, (a.Z or 0) + b) end
		return mk(a.X + b.X, a.Y + b.Y, (a.Z or 0) + (b.Z or 0))
	end
	mt.__sub = function(a, b)
		if type(b) == "number" then return mk(a.X - b, a.Y - b, (a.Z or 0) - b) end
		return mk(a.X - b.X, a.Y - b.Y, (a.Z or 0) - (b.Z or 0))
	end
	mt.__mul = function(a, b)
		if type(b) == "number" then return mk(a.X * b, a.Y * b, (a.Z or 0) * b) end
		if type(a) == "number" then return mk(a * b.X, a * b.Y, a * (b.Z or 0)) end
		return mk(a.X * b.X, a.Y * b.Y, (a.Z or 0) * (b.Z or 0))
	end
	mt.__div = function(a, b) return mk(a.X / b, a.Y / b, (a.Z or 0) / b) end
	mt.__unm = function(a) return mk(-a.X, -a.Y, -(a.Z or 0)) end
	mt.__eq = function(a, b) return a.X == b.X and a.Y == b.Y and (a.Z or 0) == (b.Z or 0) end
	return mk
end
local Vector2 = {}
local Vector3 = {}
local mkV2 = vecOps(Vector2, "Vector2")
local mkV3 = vecOps(Vector3, "Vector3")
local CFrame = { __index = { __tostring = function() return "CFrame" end } }
local Color3 = { __index = { __tostring = function() return "Color3" end } }
G.UDim = {
	new = function(scale, offset)
		return setmetatable({ Scale = scale or 0, Offset = offset or 0 }, UDim)
	end,
}
G.UDim2 = {
	new = function(xs, xo, ys, yo)
		return setmetatable({
			X = { Scale = xs or 0, Offset = xo or 0 },
			Y = { Scale = ys or 0, Offset = yo or 0 },
			XScale = xs or 0, XOffset = xo or 0, YScale = ys or 0, YOffset = yo or 0,
			Width = { Scale = xs or 0, Offset = xo or 0 },
			Height = { Scale = ys or 0, Offset = yo or 0 },
		}, UDim2)
	end,
	fromScale = function(a, b)
		return G.UDim2.new(a, 0, b, 0)
	end,
	fromOffset = function(a, b)
		return G.UDim2.new(0, a, 0, b)
	end,
}
G.Vector2 = {
	new = function(x, y) return mkV2(x or 0, y or 0, 0) end,
}
G.Vector3 = {
	new = function(x, y, z) return mkV3(x or 0, y or 0, z or 0) end,
	FromNormalId = function() return mkV3(0, 1, 0) end,
}
G.CFrame = {
	new = function(x, y, z)
		if type(x) == "table" then
			x, y, z = x.X, x.Y, x.Z
		end
		return setmetatable({
			X = x or 0, Y = y or 0, Z = z or 0,
			Position = G.Vector3.new(x or 0, y or 0, z or 0),
			LookVector = G.Vector3.new(0, 0, -1),
			UpVector = G.Vector3.new(0, 1, 0),
			RightVector = G.Vector3.new(1, 0, 0),
			lerp = function(self, other, alpha)
				local p = self.Position
				local q = other.Position or other
				return G.CFrame.new(p.X + (q.X - p.X) * alpha, p.Y + (q.Y - p.Y) * alpha, p.Z + (q.Z - p.Z) * alpha)
			end,
			-- Roblox spells it Lerp; the hub uses whichever exists.
			Lerp = function(self, other, alpha)
				local p = self.Position
				local q = other.Position or other
				return G.CFrame.new(p.X + (q.X - p.X) * alpha, p.Y + (q.Y - p.Y) * alpha, p.Z + (q.Z - p.Z) * alpha)
			end,
		}, CFrame)
	end,
	Angles = function() return G.CFrame.new(0, 0, 0) end,
	fromEulerAnglesXYZ = function() return G.CFrame.new(0, 0, 0) end,
	fromMatrix = function(pos) return G.CFrame.new(pos and pos.X or 0, pos and pos.Y or 0, pos and pos.Z or 0) end,
	lookAt = function(at, lookAtPoint)
		local x = (at and at.X) or 0
		local y = (at and at.Y) or 0
		local z = (at and at.Z) or 0
		local cf = G.CFrame.new(x, y, z)
		if lookAtPoint then
			local lx = (lookAtPoint.X or 0) - x
			local ly = (lookAtPoint.Y or 0) - y
			local lz = (lookAtPoint.Z or 0) - z
			local m = math.sqrt(lx * lx + ly * ly + lz * lz)
			if m > 0 then cf.LookVector = G.Vector3.new(lx / m, ly / m, lz / m) end
		end
		return cf
	end,
}
if not math.clamp then
	math.clamp = function(v, lo, hi)
		if v < lo then return lo end
		if v > hi then return hi end
		return v
	end
end
G.Color3 = {
	new = function(r, g, b) return setmetatable({ R = r or 0, G = g or 0, B = b or 0 }, Color3) end,
	fromRGB = function(r, g, b) return G.Color3.new((r or 0) / 255, (g or 0) / 255, (b or 0) / 255) end,
	fromHSV = function() return G.Color3.new(0, 0, 0) end,
}

--// ---- enum ------------------------------------------------------------------
local EnumCache = {}
G.Enum = setmetatable({}, {
	__index = function(_, family)
		if not EnumCache[family] then
			EnumCache[family] = setmetatable({}, {
				__index = function(t, item)
					local e = { Name = item, Value = 0, EnumType = family }
					rawset(t, item, e)
					return e
				end,
			})
		end
		return EnumCache[family]
	end,
})

--// ---- instances -------------------------------------------------------------
local CLASS_PARENT = {
	TextLabel = "GuiObject", Frame = "GuiObject", TextButton = "GuiObject", ImageLabel = "GuiObject",
	ImageButton = "GuiObject", ScrollingFrame = "GuiObject", TextBox = "GuiObject", ViewportFrame = "GuiObject",
	GuiObject = "GuiBase2d", ScreenGui = "LayerCollector", LayerCollector = "GuiBase2d",
	UIListLayout = "UILayout", UICorner = "UIComponent", UIPadding = "UIComponent", UIStroke = "UIComponent",
	UIGradient = "UIComponent", UIScale = "UIComponent", UIAspectRatioConstraint = "UIConstraint",
	UISizeConstraint = "UIConstraint", UIGridLayout = "UILayout", UIPageLayout = "UILayout",
	Tool = "BackpackItem", BackpackItem = "Instance",
	RemoteEvent = "Instance", RemoteFunction = "Instance", UnreliableRemoteEvent = "Instance",
	Part = "BasePart", MeshPart = "BasePart", BasePart = "PVInstance", Model = "PVInstance",
	Folder = "Instance", Humanoid = "Instance", BillboardGui = "LayerCollector", SurfaceGui = "LayerCollector",
	NumberValue = "ValueBase", StringValue = "ValueBase", BoolValue = "ValueBase", IntValue = "ValueBase",
	ValueBase = "Instance", Attachment = "Instance", Camera = "Instance", Highlight = "Instance",
}

-- Real Roblox raises on (a) a property the class does not have and (b) assigning nil to a
-- property. H7B builds each row inside a single pcall, so ONE such error silently deletes the
-- whole control. Strict mode reproduces that so the harness fails the same way the client does.
local GUI_COMMON = {
	Name = true, Parent = true, Size = true, Position = true, AnchorPoint = true,
	BackgroundColor3 = true, BackgroundTransparency = true, BorderColor3 = true,
	BorderSizePixel = true, BorderMode = true, Visible = true, ZIndex = true, LayoutOrder = true,
	ClipsDescendants = true, AutomaticSize = true, SizeConstraint = true, Rotation = true,
	Active = true, Selectable = true, Interactable = true, Archivable = true,
	SelectionImageObject = true, NextSelectionUp = true, NextSelectionDown = true,
	NextSelectionLeft = true, NextSelectionRight = true, Draggable = true,
}
local function extend(base, ...)
	local out = {}
	for k in pairs(base) do out[k] = true end
	for _, t in ipairs({ ... }) do for k in pairs(t) do out[k] = true end end
	return out
end
local TEXT_PROPS = {
	Text = true, TextColor3 = true, TextSize = true, TextScaled = true, TextWrapped = true,
	TextXAlignment = true, TextYAlignment = true, TextTruncate = true, RichText = true,
	Font = true, FontFace = true, LineHeight = true, MaxVisibleGraphemes = true,
	TextStrokeColor3 = true, TextStrokeTransparency = true, TextTransparency = true,
	OpenTypeFeatures = true, TextEditable = true, ClearTextOnFocus = true,
	PlaceholderText = true, PlaceholderColor3 = true, MultiLine = true, CursorPosition = true,
	SelectionStart = true, ShowNativeInput = true, ReturnKeyType = true,
}
local IMAGE_PROPS = {
	Image = true, ImageColor3 = true, ImageTransparency = true, ImageRectOffset = true,
	ImageRectSize = true, ScaleType = true, SliceCenter = true, SliceScale = true,
	TileSize = true, ResampleMode = true, HoverImage = true, PressedImage = true,
}
local SCROLL_PROPS = {
	CanvasSize = true, CanvasPosition = true, ScrollBarThickness = true,
	ScrollBarImageColor3 = true, ScrollBarImageTransparency = true, ScrollingDirection = true,
	ScrollingEnabled = true, ElasticBehavior = true, AutomaticCanvasSize = true,
	VerticalScrollBarInset = true, HorizontalScrollBarInset = true, VerticalScrollBarPosition = true,
	ScrollBarThicknessMode = true,
}
local VALID = {
	Frame = extend(GUI_COMMON),
	TextLabel = extend(GUI_COMMON, TEXT_PROPS),
	TextButton = extend(GUI_COMMON, TEXT_PROPS, { AutoButtonColor = true, Modal = true }),
	ImageLabel = extend(GUI_COMMON, IMAGE_PROPS),
	ImageButton = extend(GUI_COMMON, IMAGE_PROPS, { AutoButtonColor = true }),
	TextBox = extend(GUI_COMMON, TEXT_PROPS),
	ScrollingFrame = extend(GUI_COMMON, SCROLL_PROPS),
	UICorner = { CornerRadius = true, Name = true, Parent = true },
	UIStroke = {
		Color = true, Thickness = true, Transparency = true, ApplyStrokeMode = true,
		LineJoinMode = true, Enabled = true, BorderOffset = true, Name = true, Parent = true,
	},
	UIPadding = {
		PaddingLeft = true, PaddingRight = true, PaddingTop = true, PaddingBottom = true,
		Name = true, Parent = true,
	},
	UIListLayout = {
		Padding = true, FillDirection = true, SortOrder = true, HorizontalAlignment = true,
		VerticalAlignment = true, HorizontalFlex = true, VerticalFlex = true, Wraps = true,
		ItemLineAlignment = true, Name = true, Parent = true,
	},
	UIGradient = {
		Color = true, Transparency = true, Rotation = true, Offset = true, Enabled = true,
		Name = true, Parent = true,
	},
	UIScale = { Scale = true, Name = true, Parent = true },
	ScreenGui = {
		DisplayOrder = true, IgnoreGuiInset = true, ResetOnSpawn = true, Enabled = true,
		ZIndexBehavior = true, OnTopOfCoreBlur = true, Name = true, Parent = true,
		ClipToDeviceSafeArea = true, SafeAreaCompatibility = true, ScreenInsets = true,
	},
}
M.strictViolations = {}
M.STRICT = true
local function strictCheck(class, key, value)
	if not M.STRICT then return end
	if M.FAIL_PROPS and M.FAIL_PROPS[key] then
		local msg = class .. "." .. key .. " rejected (injected fault)"
		M.strictViolations[#M.strictViolations + 1] = msg
		error(msg, 0)
	end
	local valid = VALID[class]
	if not valid or key == "Parent" then return end
	if not valid[key] then
		local msg = class .. "." .. key .. " is not a valid property"
		M.strictViolations[#M.strictViolations + 1] = msg
		error(msg, 0)
	end
	if value == nil then
		local msg = class .. "." .. key .. " assigned nil"
		M.strictViolations[#M.strictViolations + 1] = msg
		error(msg, 0)
	end
end

local GUI_EVENTS = {
	Activated = true, MouseButton1Click = true, MouseButton1Down = true, MouseButton1Up = true,
	MouseEnter = true, MouseLeave = true, MouseMoved = true, TouchTap = true, InputBegan = true,
	InputChanged = true, InputEnded = true, FocusLost = true, Focused = true, FocusGained = true,
	ChildAdded = true, ChildRemoved = true, DescendantAdded = true, AncestryChanged = true,
	Changed = true, Destroying = true, PlayerAdded = true, CharacterAdded = true,
	CharacterRemoving = true, Heartbeat = true, Stepped = true, RenderStepped = true,
	PlayerRemoving = true, Deactivated = true,
	JumpRequest = true, TouchTapInWorld = true, TouchPan = true, TouchSwipe = true,
	TouchLongPress = true, TouchStarted = true, TouchEnded = true, PointerAction = true,
	WindowFocused = true, WindowFocusReleased = true, GamepadConnected = true,
	TextBoxFocused = true, TextBoxFocusReleased = true, ToolEquipped = true,
	ToolUnequipped = true, Equipped = true, Unequipped = true, Died = true,
	HealthChanged = true, StateChanged = true, Running = true, Jumping = true,
	Seated = true, GetPropertyChangedSignal = true, MouseWheelForward = true,
	MouseWheelBackward = true, SelectionChanged = true, FocusedTextBox = true,
}

local methods = {}
local Instance = {}
Instance.__index = function(self, key)
	local raw = rawget(self, "_p")
	if raw[key] ~= nil then
		return raw[key]
	end
	if GUI_EVENTS[key] then
		local sig = M.newSignal(key)
		raw[key] = sig
		return sig
	end
	if methods[key] then
		return methods[key]
	end
	local mt
	if key == "Name" then return self._class end
	if key == "ClassName" then return self._class end
	return nil
end
Instance.__newindex = function(self, key, value)
	local raw = rawget(self, "_p")
	if key == "Parent" then
		if value ~= nil and M.DENY_PARENT and M.DENY_PARENT[value] then
			error("Attempt to set the Parent of " .. tostring(raw.Name) .. " to " .. tostring(value._p.Name)
				.. " (protected container)", 0)
		end
		local old = raw.Parent
		if old then
			for i, child in ipairs(old._p._children) do
				if child == self then
					table.remove(old._p._children, i)
					break
				end
			end
		end
		raw.Parent = value
		if value then
			table.insert(value._p._children, self)
		end
		local sig = raw.AncestryChanged
		if sig then sig:Fire(self, value) end
		return
	end
	strictCheck(self._class, key, value)
	if value == nil then
		raw[key] = nil
		return
	end
	raw[key] = value
end

local function newInstance(class)
	local self = setmetatable({ _p = { _children = {}, ClassName = class, Name = class }, _class = class }, Instance)
	return self
end

function methods:IsA(class)
	local cur = self._class
	while cur do
		if cur == class then return true end
		cur = CLASS_PARENT[cur]
	end
	return false
end
function methods:GetChildren()
	local out = {}
	for _, c in ipairs(self._p._children) do table.insert(out, c) end
	return out
end
function methods:GetDescendants()
	local out = {}
	local function walk(node)
		for _, c in ipairs(node._p._children) do
			table.insert(out, c)
			walk(c)
		end
	end
	walk(self)
	return out
end
function methods:FindFirstChild(name, recursive)
	for _, c in ipairs(self._p._children) do
		if c._p.Name == name then return c end
	end
	if recursive then
		for _, c in ipairs(self:GetDescendants()) do
			if c._p.Name == name then return c end
		end
	end
	return nil
end
function methods:FindFirstChildOfClass(class)
	for _, c in ipairs(self._p._children) do
		if c._class == class then return c end
	end
	return nil
end
function methods:FindFirstChildWhichIsA(class, recursive)
	for _, c in ipairs(self._p._children) do
		if c:IsA(class) then return c end
	end
	if recursive then
		for _, c in ipairs(self:GetDescendants()) do
			if c:IsA(class) then return c end
		end
	end
	return nil
end
function methods:WaitForChild(name)
	local found = self:FindFirstChild(name)
	if found then return found end
	-- never block forever in the harness
	for _ = 1, 3 do
		M.advance(0)
		found = self:FindFirstChild(name)
		if found then return found end
	end
	return nil
end
function methods:Destroy()
	self.Parent = nil
	self._p.Destroyed = true
end
function methods:Remove() self:Destroy() end
function methods:ClearAllChildren()
	for _, c in ipairs({ table.unpack(self._p._children) }) do c:Destroy() end
end
function methods:GetPropertyChangedSignal() return M.newSignal("Changed") end
function methods:Clone()
	local copy = newInstance(self._class)
	for k, v in pairs(self._p) do
		if k ~= "_children" and k ~= "Parent" then copy._p[k] = v end
	end
	return copy
end
function methods:IsDescendantOf(other)
	local p = self._p.Parent
	while p do
		if p == other then return true end
		p = p._p.Parent
	end
	return false
end
function methods:GetFullName() return self._p.Name end
function methods:GetNetworkPing() return 0.042 end
function methods:IsKeyDown(key) return (M.keysDown or {})[tostring(key)] == true end
function methods:IsMouseButtonPressed() return false end
function methods:GetFocusedTextBox() return nil end
M.keysDown = {}
function methods:GetPlayers() return M.players end
function methods:Kick() end
function methods:GetMouse() return M.mouse end
function methods:GetTextSize(text, size)
	return tok(Vector2, #tostring(text) * size * 0.5, size)
end
function methods:Create(inst, info, props)
	local tween = { Instance = inst, Completed = M.newSignal("Completed") }
	tween.Play = function()
		for k, v in pairs(props or {}) do pcall(function() inst[k] = v end) end
		tween.Completed:Fire("Completed")
	end
	tween.Cancel = function() end
	tween.Pause = function() end
	return tween
end
-- Every HTTP call is recorded: the boot path is only allowed to make zero of them (v3.15.2 —
-- a synchronous download during the tab build is what parked the window at "1 tab · 0 controls").
function methods:HttpGet(url)
	M.httpCalls = (M.httpCalls or 0) + 1
	if M.httpUrls then table.insert(M.httpUrls, tostring(url)) end
	return M.httpGet and M.httpGet(url) or ""
end
function methods:JSONDecode(s) return M.jsonDecode and M.jsonDecode(s) or {} end
function methods:JSONEncode(v) return M.jsonEncode and M.jsonEncode(v) or "{}" end
function methods:GenerateGUID() return "guid" end
function methods:GetService(name) return M.services[name] end
function methods:FireServer(...) M.remoteFires = M.remoteFires + 1; M.lastFire = { ... } end
function methods:InvokeServer(...)
	M.invokes = (M.invokes or 0) + 1
	M.lastInvoke = { ... }
	return nil
end
-- attributes live in a side table: instances reject unknown properties (as Roblox does)
M.attributes = setmetatable({}, { __mode = "k" })
function methods:GetAttribute(name)
	local bag = M.attributes[self]
	return bag and bag[tostring(name)] or nil
end
function methods:SetAttribute(name, value)
	local bag = M.attributes[self]
	if not bag then
		bag = {}
		M.attributes[self] = bag
	end
	bag[tostring(name)] = value
end
function methods:Teleport(...) M.teleports = M.teleports or {}; table.insert(M.teleports, { kind = "place", args = { ... } }) end
function methods:TeleportToPlaceInstance(...) M.teleports = M.teleports or {}; table.insert(M.teleports, { kind = "instance", args = { ... } }) end
for name, fn in pairs(methods) do
	Instance[name] = fn
end

G.Instance = { new = function(class) return newInstance(class) end }
G.typeof = function(v)
	if type(v) == "table" then
		if getmetatable(v) == Instance then return "Instance" end
		if getmetatable(v) == Color3 then return "Color3" end
		return "table"
	end
	return type(v)
end

--// ---- task ------------------------------------------------------------------
M.threads = threads
G.task = {
	spawn = function(fn, ...)
		local co = coroutine.create(fn)
		local ok, why, arg = coroutine.resume(co, ...)
		if not ok then
			M.scriptErrors[#M.scriptErrors + 1] = tostring(why)
		elseif why == "wait" then
			table.insert(threads, { co = co, at = clock + (tonumber(arg) or 0) })
		end
		return co
	end,
	defer = function(fn, ...) table.insert(deferred, { fn = fn, args = { ... } }) end,
	delay = function(t, fn, ...)
		local co = coroutine.create(fn)
		table.insert(threads, { co = co, at = clock + (tonumber(t) or 0) })
		return co
	end,
	wait = function(t) coroutine.yield("wait", t or 0) end,
	cancel = function() end,
}
G.wait = function(t) coroutine.yield("wait", t or 0) end
G.spawn = G.task.spawn
G.delay = G.task.delay
G.tick = function() return clock + 1 end
G.time = function() return clock end
G.os.clock = function() return clock end
G.warn = function(...)
	local parts = {}
	for i = 1, select("#", ...) do parts[i] = tostring((select(i, ...))) end
	M.warnings = M.warnings or {}
	table.insert(M.warnings, table.concat(parts, " "))
end
M.warnings = {}

--// ---- services / world -------------------------------------------------------
local function folder(name, parent)
	local f = newInstance("Folder")
	f.Name = name
	f.Parent = parent
	return f
end

local game_ = newInstance("Instance")
game_.ClassName = "DataModel"
game_._p.Name = "Game"
game_._p.PlaceId = 2753915549
game_._p.GameId = 994732206
game_._p.JobId = "harness-job"
game_._p.CreatorId = 1
M.services = {}
function game_:GetService(name)
	if not M.services[name] then
		local svc = newInstance("Instance")
		svc.Name = name
		svc._class = name
		M.services[name] = svc
	end
	return M.services[name]
end
game_:GetService("Players")
G.game = game_

local workspace_ = newInstance("Instance")
workspace_._class = "Workspace"
workspace_._p.Name = "Workspace"
G.workspace = workspace_
workspace_.CurrentCamera = newInstance("Camera")
workspace_.CurrentCamera.Name = "Camera"
workspace_.CurrentCamera._p.CFrame = G.CFrame.new(0, 10, 0)
workspace_.CurrentCamera._p.ViewportSize = G.Vector2.new(1920, 1080)
-- Projection so aimbot FOV code is exercised instead of silently taking the angle fallback.
function workspace_.CurrentCamera:WorldToViewportPoint(pos)
	local cf = self._p.CFrame or G.CFrame.new(0, 0, 0)
	local origin = cf.Position
	local look = cf.LookVector or G.Vector3.new(0, 0, -1)
	local rel = G.Vector3.new(pos.X - origin.X, pos.Y - origin.Y, pos.Z - origin.Z)
	local forward = rel:Dot(look)
	local vp = self._p.ViewportSize or G.Vector2.new(1920, 1080)
	if forward <= 0 then
		return G.Vector3.new(0, 0, forward), false
	end
	local x = vp.X / 2 + rel:Dot(G.Vector3.new(1, 0, 0)) * (vp.X / 2) / forward
	local y = vp.Y / 2 - rel:Dot(G.Vector3.new(0, 1, 0)) * (vp.Y / 2) / forward
	return G.Vector3.new(x, y, forward), true
end

-- VirtualInputManager: records synthetic input, so a test can prove a key or click was sent.
M.keyEvents = {}
M.mouseEvents = {}
M.clicks = 0
local vim = newInstance("Instance")
vim._class = "VirtualInputManager"
vim._p.Name = "VirtualInputManager"
function vim:SendKeyEvent(down, keyCode, repeatKey, sender)
	table.insert(M.keyEvents, { down = down and true or false, key = tostring(keyCode and keyCode.Name or keyCode) })
end
function vim:SendMouseButtonEvent(x, y, button, down, sender, order)
	table.insert(M.mouseEvents, { x = x, y = y, down = down and true or false })
end
M.services.VirtualInputManager = vim

local vuser = newInstance("Instance")
vuser._class = "VirtualUser"
vuser._p.Name = "VirtualUser"
function vuser:CaptureController() end
function vuser:ClickButton2() end
M.services.VirtualUser = vuser

G.mouse1click = function()
	M.clicks = M.clicks + 1
end

local rs = newInstance("Instance")
rs._class = "ReplicatedStorage"
rs._p.Name = "ReplicatedStorage"
M.services.ReplicatedStorage = rs
G.ReplicatedStorage = rs

-- character
local char = newInstance("Model")
char.Name = "Player1"
char.Parent = workspace_
local root = newInstance("Part")
root.Name = "HumanoidRootPart"
root.Parent = char
root._p.Position = G.Vector3.new(0, 5, 0)
local head = newInstance("Part")
head.Name = "Head"
head.Parent = char
local hum = newInstance("Humanoid")
hum.Name = "Humanoid"
hum.Parent = char
hum._p.Health = 100
hum._p.MaxHealth = 100
hum._p.WalkSpeed = 16
hum._p.JumpPower = 50
hum._p.MoveDirection = G.Vector3.new(0, 0, 0)
function hum:MoveTo() end
function hum:ChangeState() end
function hum:GetState() return Enum.HumanoidStateType.Running end
function hum:LoadAnimation()
	return { Play = function() end, Stop = function() end, AdjustSpeed = function() end }
end

local tool = newInstance("Tool")
tool.Name = "Sword"
tool.Parent = char

local hiddenGui = newInstance("Folder")
hiddenGui.Name = "HiddenGui"
M.hiddenGui = hiddenGui

local plr = newInstance("Instance")
plr._class = "Player"
plr._p.Name = "Tester"
plr._p.DisplayName = "Tester"
plr._p.UserId = 1
plr._p.Character = char
plr._p.Backpack = (function()
	local bp = newInstance("Backpack"); bp.Name = "Backpack"; bp.Parent = plr; return bp
end)()
local dataFolder = folder("DataFolder", plr)
local function valueObj(class, name, value)
	local v = newInstance(class); v.Name = name; v._p.Value = value; v.Parent = dataFolder; return v
end
valueObj("IntValue", "Level", 1500)
valueObj("IntValue", "Beli", 100000)
valueObj("IntValue", "Fragments", 500)
valueObj("StringValue", "Race", "Human")
valueObj("IntValue", "Bounty", 0)
local players = M.services.Players
local playerGui = newInstance("Instance")
playerGui._class = "PlayerGui"
playerGui._p.Name = "PlayerGui"
playerGui.Parent = plr
M.playerGui = playerGui
players.LocalPlayer = plr
M.players = { plr }
M.players.NumPlayers = 1
players._p.NumPlayers = 1

M.mouse = { X = 0, Y = 0, Hit = nil, Target = nil, Button1Down = M.newSignal("Button1Down") }

-- remotes: plausible Blox Fruits-ish tree
local remotesFolder = folder("Remotes", rs)
local commF = newInstance("RemoteEvent"); commF.Name = "CommF_"; commF.Parent = remotesFolder
for _, n in ipairs({ "CommE", "AttackEvent", "FruitSpawner", "ChestSpawner" }) do
	local e = newInstance("RemoteEvent"); e.Name = n; e.Parent = remotesFolder
end
local enemies = folder("Enemies", workspace_)
for i = 1, 3 do
	local m = newInstance("Model"); m.Name = "Bandit" .. i; m.Parent = enemies
	local r = newInstance("Part"); r.Name = "HumanoidRootPart"; r.Parent = m
	r._p.Position = G.Vector3.new(i * 5, 5, 0)
	local h = newInstance("Part"); h.Name = "Head"; h.Parent = m
	local hh = newInstance("Humanoid"); hh.Name = "Humanoid"; hh.Parent = m
	hh._p.Health = 100; hh._p.MaxHealth = 100
end
folder("Chests", workspace_)
folder("Fruits", workspace_)

--// ---- executor globals -------------------------------------------------------
G.TweenInfo = { new = function(a, b, c, d, e, f)
	return { Time = a, EasingStyle = b, EasingDirection = c, RepeatCount = d, Reverses = e, DelayTime = f }
end }
G.loadstring = G.loadstring or function(src, name) return load(src, name or "chunk") end
G.unpack = G.unpack or table.unpack
G.gethui = function() return M.hiddenGui end
M.DENY_PARENT = {}   -- e.g. { [CoreGui] = true } makes parenting there fail like a protected CoreGui
G.getgenv = function() return G end
G.identifyexecutor = function() return "HarnessMock", "1.0" end
G.setclipboard = function() end
G.writefile = function() end
G.getcustomasset = function(path) return "rbxasset://" .. tostring(path) end
G.isfile = function() return true end
G.writefile = function() end
G.readfile = function() return "" end
G.getfpscap = function() return 60 end
G.setfpscap = function() end
G.getconnections = function() return {} end
G.setthreadidentity = function() end
G.getthreadidentity = function() return 7 end
G.request = function() return { Body = "{}", StatusCode = 200 } end
M.remoteFires = 0
M.httpGet = function(url) return "" end
M.httpCalls = 0
M.httpUrls = {}

-- the UI can be mounted in any of these (gethui > CoreGui > PlayerGui)
function M.containers()
	local list = {}
	if M.hiddenGui then table.insert(list, M.hiddenGui) end
	pcall(function() table.insert(list, game_:GetService("CoreGui")) end)
	if M.playerGui then table.insert(list, M.playerGui) end
	return list
end
function M.findGui(name)
	for _, container in ipairs(M.containers()) do
		for _, child in ipairs(container:GetChildren()) do
			if child._p.Name == name then
				return child, container
			end
		end
	end
	return nil
end

-- expose helpers to the runner
M.game = game_
M.rs = rs
M.workspace = workspace_
M.player = plr
M.Instance = newInstance
M.classOf = function(inst) return inst._class end
G.__HARNESS = M
return M
