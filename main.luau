--// Walver Hub loader (Blox Fruits only) — v3.15.6
--// Usage:
--//   loadstring(game:HttpGet("https://walver-hub.vercel.app/api/lua?file=main.luau"))()
--//   local Settings = { JoinTeam = "Pirates" }
--//   loadstring(game:HttpGet("https://walver-hub.vercel.app/api/lua?file=main.luau"))(Settings)
--//
--// The website URL always serves the LATEST version (it proxies GitHub main),
--// and every file fetch falls back to GitHub automatically if the site is down.
--//
--// v3.15.6 — "nothing happens" can no longer be silent:
--//   * a boot card is drawn with raw instances BEFORE the first fetch, and it names the current step
--//     ("website", "GitHub", "compiling", "starting the hub");
--//   * an error page / proxy comment / empty body is REJECTED instead of being compiled into an empty
--//     chunk (that is what made the script do literally nothing);
--//   * every failure is painted on that card with the reason and the response head, so one
--//     screenshot tells us what happened — plus the same text goes to warn().

local _ENV = (getgenv or getrenv or getfenv)()

local Scripts = {
	{
		GameId = 994732206, -- Blox Fruits
		PlaceIds = { 2753915549, 4442272183, 7449423635 }, -- First / Second / Third Sea
		UrlPath = "BloxFruits.luau"
	}
}

local fetcher, urls = {}, {}
local LoaderArg = ...  -- optional settings table passed by the loadstring

--// ---- boot card (raw instances only: no library, no theme, nothing to fail) -------------------
local Boot = { Gui = nil, Label = nil, Hidden = false, Step = "starting" }

local ACCENT = Color3.fromRGB(124, 92, 255)
local DANGER = Color3.fromRGB(255, 84, 112)
local TEXT = Color3.fromRGB(244, 242, 255)

function Boot.Mount()
	if Boot.Hidden then
		return false
	end
	if Boot.Gui and Boot.Gui.Parent then
		return true
	end
	local ok = pcall(function()
		local gui = Instance.new("ScreenGui")
		gui.Name = "WalverBoot"
		gui.ResetOnSpawn = false
		gui.IgnoreGuiInset = true
		gui.DisplayOrder = 2147483647

		local targets = {}
		pcall(function()
			if gethui then
				table.insert(targets, gethui())
			end
		end)
		pcall(function()
			table.insert(targets, game:GetService("CoreGui"))
		end)
		pcall(function()
			table.insert(targets, game:GetService("Players").LocalPlayer:FindFirstChildOfClass("PlayerGui"))
		end)
		for _, target in ipairs(targets) do
			if target then
				pcall(function()
					gui.Parent = target
				end)
				if gui.Parent then
					break
				end
			end
		end
		if not gui.Parent then
			return
		end

		local frame = Instance.new("Frame")
		frame.Name = "Card"
		frame.BackgroundColor3 = Color3.fromRGB(14, 12, 24)
		frame.BackgroundTransparency = 0.08
		frame.BorderSizePixel = 0
		frame.Size = UDim2.new(0, 340, 0, 64)
		frame.Position = UDim2.new(0, 16, 1, -96)
		frame.Parent = gui
		local corner = Instance.new("UICorner")
		corner.CornerRadius = UDim.new(0, 12)
		corner.Parent = frame
		local stroke = Instance.new("UIStroke")
		stroke.Color = ACCENT
		stroke.Transparency = 0.2
		stroke.Parent = frame

		local title = Instance.new("TextLabel")
		title.Name = "Title"
		title.BackgroundTransparency = 1
		title.Font = Enum.Font.GothamBold
		title.TextSize = 13
		title.TextColor3 = ACCENT
		title.TextXAlignment = Enum.TextXAlignment.Left
		title.Text = "Walver Hub"
		title.Size = UDim2.new(1, -16, 0, 18)
		title.Position = UDim2.new(0, 10, 0, 6)
		title.Parent = frame

		local label = Instance.new("TextLabel")
		label.Name = "Status"
		label.BackgroundTransparency = 1
		label.Font = Enum.Font.Gotham
		label.TextSize = 12
		label.TextColor3 = TEXT
		label.TextWrapped = true
		label.TextXAlignment = Enum.TextXAlignment.Left
		label.TextYAlignment = Enum.TextYAlignment.Top
		label.Text = "loading…"
		label.Size = UDim2.new(1, -16, 1, -26)
		label.Position = UDim2.new(0, 10, 0, 24)
		label.Parent = frame

		Boot.Gui, Boot.Label = gui, label
	end)
	return ok and Boot.Gui ~= nil
end

-- step: short name for the card, shown while working; error: paint red and keep it on screen
function Boot.Say(step, message, isError)
	Boot.Step = tostring(step or Boot.Step)
	Boot.Mount()
	if Boot.Label then
		pcall(function()
			Boot.Label.Text = tostring(message)
			Boot.Label.TextColor3 = isError and DANGER or TEXT
			local card = Boot.Label.Parent
			if card then
				local stroke = card:FindFirstChildOfClass("UIStroke")
				if stroke then
					stroke.Color = isError and DANGER or ACCENT
				end
			end
		end)
	end
	pcall(function()
		warn("[Walver Hub] " .. Boot.Step .. ": " .. tostring(message))
	end)
	return message
end

function Boot.Hide()
	Boot.Hidden = true
	pcall(function()
		if Boot.Gui then
			Boot.Gui:Destroy()
		end
	end)
	Boot.Gui, Boot.Label = nil, nil
end

-- the card is a loading notice, not part of the UI: once the hub is up, it goes away
task.spawn(function()
	for _ = 1, 120 do
		task.wait(0.5)
		local handle = _ENV.Walver
		if handle and handle.UI and handle.UI.Window then
			Boot.Hide()
			return
		end
	end
	Boot.Hide()
end)

do
	local last_exec = _ENV.walver_execute_debounce

	if last_exec and (tick() - last_exec) <= 5 then
		-- used to `return nil` and look like a dead loadstring
		Boot.Say("debounce", "Just executed a moment ago — wait 5 seconds and run it again.", true)
		return nil
	end

	_ENV.walver_execute_debounce = tick()
end

Boot.Say("boot", "Starting… asking the website for the newest build.")

urls.Owner = "https://raw.githubusercontent.com/aaravgyt782013-netizen/";
urls.Repository = urls.Owner .. "Walver-Hub/refs/heads/main/";
urls.Site = "https://walver-hub.vercel.app/api/lua?file="; -- mirrors {Repository} files
urls.Translator = urls.Repository .. "Translator/";
urls.Utils = urls.Repository .. "Utils/";

do
	local executor = syn or fluxus
	local queueteleport = queue_on_teleport or (executor and executor.queue_on_teleport)

	if not _ENV.walver_added_teleport_queue and type(queueteleport) == "function" then
		local ScriptSettings = {...}
		local SettingsCode = ""

		_ENV.walver_added_teleport_queue = true

		local Success, EncodedSettings = pcall(function()
			return game:GetService("HttpService"):JSONEncode(ScriptSettings)
		end)

		if Success and EncodedSettings then
			SettingsCode = "unpack(game:GetService('HttpService'):JSONDecode('" .. EncodedSettings .. "'))"
		end

		local SourceCode = ("loadstring(game:HttpGet('%s'))(%s)"):format(urls.Site .. "main.luau", SettingsCode)

		pcall(queueteleport, SourceCode)
	end
end

do
	if _ENV.walver_error_message then
		pcall(function()
			_ENV.walver_error_message:Destroy()
		end)
		_ENV.walver_error_message = nil
	end

	local identifyexecutor = identifyexecutor or (function() return "Unknown" end)

	-- Visible failure: the card stays on screen with the reason, and the executor console gets the
	-- same text. Never a silent `return nil` again.
	function Boot.Fail(where, detail, body)
		_ENV.loadedFarm = nil
		_ENV.OnFarm = false

		local head = ""
		if type(body) == "string" and #body > 0 then
			head = "\n>>" .. body:sub(1, 240):gsub("%s+", " ") .. "<<"
		end
		local text = string.format("[%s] %s: %s%s", identifyexecutor(), tostring(where), tostring(detail), head)

		Boot.Say(where, "⚠️ " .. tostring(where) .. " failed — " .. tostring(detail)
			.. "\nRun it again in a few seconds. If it keeps failing, the website is down: wait, then retry.",
			true)

		pcall(function()
			local message = Instance.new("Message", workspace)
			message.Text = "Walver Hub " .. tostring(where) .. " failed: " .. tostring(detail)
			_ENV.walver_error_message = message
			task.delay(20, function()
				pcall(function()
					message:Destroy()
				end)
			end)
		end)

		error(text, 2)
	end

	local function formatUrl(Url)
		for key, path in pairs(urls) do
			if Url:find("{" .. key .. "}") then
				return Url:gsub("{" .. key .. "}", path)
			end
		end

		return Url
	end

	-- A body is only a script if it is not empty and not one of the things a broken proxy returns.
	-- This is the specific bug behind "nothing happens": `loadstring("-- upstream error")()` compiles
	-- an EMPTY chunk and runs happily, so the hub simply never started and nothing was printed.
	local function Reject(body)
		if type(body) ~= "string" then
			return "no response"
		end
		if #body == 0 then
			return "empty response"
		end
		local head = body:sub(1, 400)
		local lower = head:lower()
		if lower:find("<!doctype", 1, true) or lower:find("<html", 1, true) then
			return "HTML page instead of Lua (site error page)"
		end
		if #body < 800 then
			if lower:find("upstream", 1, true) and lower:find("walver hub", 1, true) then
				return "proxy could not reach GitHub"
			end
			if lower:find("proxy error", 1, true) then
				return "proxy error"
			end
			if lower:find("unknown file", 1, true) or lower:find("not found", 1, true) then
				return "file is not on the server"
			end
		end
		return nil
	end

	-- A timestamp query defeats CDN caches, so each execute gets the newest files.
	local function RawGet(Url)
		local separator = Url:find("?", 1, true) and "&" or "?"
		local busted = Url .. separator .. "t=" .. tostring(math.floor(tick() * 1000))
		local success, response = pcall(function()
			return game:HttpGet(busted)
		end)
		if not success then
			return false, tostring(response)
		end
		local bad = Reject(response)
		if bad then
			return false, bad, response
		end
		return true, response
	end

	--// Tries the website first (auto-updating mirror), then GitHub raw.
	function fetcher.get(Url)
		local formatted = formatUrl(Url)
		local primary, secondary = formatted, nil

		if urls.Site and formatted:sub(1, #urls.Repository) == urls.Repository then
			primary = urls.Site .. formatted:sub(#urls.Repository + 1)
			secondary = formatted
		elseif urls.Site and formatted:sub(1, #urls.Site) == urls.Site then
			secondary = urls.Repository .. formatted:sub(#urls.Site + 1)
		end

		Boot.Say("website", "Loading " .. tostring(formatted:match("[^/]+$") or formatted) .. " from the website…")
		local ok, response, body = RawGet(primary)
		if ok then
			return response
		end

		if secondary then
			Boot.Say("github", "Website said: " .. tostring(response) .. " — trying GitHub directly…")
			local ok2, response2, body2 = RawGet(secondary)
			if ok2 then
				return response2
			end
			Boot.Fail("download", tostring(response2 or response), body2 or body)
		end

		Boot.Fail("download", tostring(response), body)
	end

	function fetcher.load(Url, concat)
		local raw = fetcher.get(Url) .. (concat or "")
		Boot.Say("compile", "Compiling " .. tostring(Url:match("[^/]+$") or Url) .. "…")
		local runFunction, errorText = loadstring(raw)

		if type(runFunction) ~= "function" then
			Boot.Fail("compile", tostring(errorText), raw)
		end
		return runFunction
	end
end

local function IsPlace(Script)
	if Script.PlacesIds and table.find(Script.PlacesIds, game.PlaceId) then
		return true
	elseif Script.GameId and Script.GameId == game.GameId then
		return true
	end
	return false
end

for _, Script in ipairs(Scripts) do
	if IsPlace(Script) then
		Boot.Say("hub", "Starting the hub (Blox Fruits)…")
		local entry = fetcher.load("{Repository}Games/" .. Script.UrlPath)
		local ok, result = pcall(entry, fetcher, LoaderArg)
		if not ok then
			-- the hub itself threw: say it here instead of letting the executor swallow it
			Boot.Fail("hub", tostring(result), nil)
		end
		if result == nil and not (_ENV.Walver and _ENV.Walver.UI) then
			-- the hub compiled and ran, but bailed before the UI existed
			Boot.Fail("hub", "the hub stopped before the UI was built (see the warning above)", nil)
		end
		return result
	end
end

Boot.Say("game", "⚠️ Walver Hub is for Blox Fruits only — this server reports GameId "
	.. tostring(game.GameId) .. ". Nothing was changed in your game.", true)
error("[Walver Hub] not Blox Fruits (GameId " .. tostring(game.GameId) .. ")", 0)
