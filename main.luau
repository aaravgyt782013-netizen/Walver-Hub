--// Walver Hub loader (Blox Fruits only)
--// Usage:
--//   loadstring(game:HttpGet("https://walver-hub.vercel.app/api/lua?file=main.luau"))()
--//   local Settings = { JoinTeam = "Pirates" }
--//   loadstring(game:HttpGet("https://walver-hub.vercel.app/api/lua?file=main.luau"))(Settings)
--//
--// The website URL always serves the LATEST version (it proxies GitHub main),
--// and every file fetch falls back to GitHub automatically if the site is down.

local _ENV = (getgenv or getrenv or getfenv)()

local Scripts = {
	{
		GameId = 994732206, -- Blox Fruits
		UrlPath = "BloxFruits.luau"
	}
}

local fetcher, urls = {}, {}

do
	local last_exec = _ENV.walver_execute_debounce

	if last_exec and (tick() - last_exec) <= 5 then
		return nil
	end

	_ENV.walver_execute_debounce = tick()
end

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
		_ENV.walver_error_message:Destroy()
	end

	local identifyexecutor = identifyexecutor or (function() return "Unknown" end)

	local function CreateMessageError(Text)
		_ENV.loadedFarm = nil
		_ENV.OnFarm = false

		local Message = Instance.new("Message", workspace)
		Message.Text = string.gsub(Text, urls.Owner, "")
		_ENV.walver_error_message = Message

		error(Text, 2)
	end

	local function formatUrl(Url)
		for key, path in urls do
			if Url:find("{" .. key .. "}") then
				return Url:gsub("{" .. key .. "}", path)
			end
		end

		return Url
	end

	-- A timestamp query defeats CDN caches, so each execute gets the newest files.
	local function RawGet(Url)
		local separator = Url:find("?", 1, true) and "&" or "?"
		local busted = Url .. separator .. "t=" .. tostring(math.floor(tick() * 1000))
		local success, response = pcall(function()
			return game:HttpGet(busted)
		end)
		return success, response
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

		local success, response = RawGet(primary)

		if success then
			return response
		end

		if secondary then
			local success2, response2 = RawGet(secondary)
			if success2 then
				return response2
			end
			response = response2
		end

		CreateMessageError(`[1] [{ identifyexecutor() }] failed to get http/url/raw: { Url }\n>>{ response }<<`)
	end

	function fetcher.load(Url: string, concat: string?)
		local raw = fetcher.get(Url) .. (if concat then concat else "")
		local runFunction, errorText = loadstring(raw)

		if type(runFunction) ~= "function" then
			CreateMessageError(`[2] [{ identifyexecutor() }] sintax error: { Url }\n>>{ errorText }<<`)
		else
			return runFunction
		end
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

for _, Script in Scripts do
	if IsPlace(Script) then
		return fetcher.load("{Repository}Games/" .. Script.UrlPath)(fetcher, ...)
	end
end
