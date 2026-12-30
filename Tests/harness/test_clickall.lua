-- Tap every interactive control on every tab and report anything that throws.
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

local function allDesc(inst)
	local out = {}
	for _, c in ipairs(inst:GetDescendants()) do table.insert(out, c) end
	return out
end
local core = M.services.CoreGui
local gui
for _, g in ipairs(core:GetChildren()) do if g._p.Name == "WalverH7B" then gui = g end end

local function caption(inst)
	local best
	for _, c in ipairs(inst:GetChildren()) do
		if type(c._p.Text) == "string" and #c._p.Text > 0 then
			if not best or #c._p.Text > #best then best = c._p.Text end
		end
	end
	return best or tostring(inst._p.Name)
end

local tabs = {}
for _, d in ipairs(allDesc(gui)) do
	if tostring(d._p.Name):match("^Tab_%d+$") then tabs[#tabs + 1] = d end
end
table.sort(tabs, function(a, b)
	return (tonumber(tostring(a._p.Name):match("%d+")) or 0) < (tonumber(tostring(b._p.Name):match("%d+")) or 0)
end)

local totalRows, taps, failures = 0, 0, {}
for _, btn in ipairs(tabs) do
	local tabName = caption(btn)
	if btn.TouchTap then btn.TouchTap:Fire() end
	for _ = 1, 4 do M.advance(0.1) end
	local idx = tostring(btn._p.Name):match("%d+")
	local page
	for _, d in ipairs(allDesc(gui)) do if d._p.Name == "Page_" .. idx then page = d break end end
	if not page then
		failures[#failures + 1] = tabName .. ": page missing"
	else
		local rows = page:GetChildren()
		totalRows = totalRows + #rows
		for _, row in ipairs(rows) do
			if row._class == "TextButton" or row._p.Name == "H7B_Toggle" then
				-- skip the section collapse header + dropdown option labels
				local label = (row._p.Name == "H7B_Toggle") and ("toggle " .. caption(row)) or caption(row)
				local before = #M.scriptErrors
				if row.TouchTap then row.TouchTap:Fire() end
				taps = taps + 1
				for _ = 1, 2 do M.advance(0.05) end
				-- close any dropdown panel the tap may have opened
				for _, d in ipairs(allDesc(gui)) do
					if d._p.Name == "H7B_DropdownPanel" then d:Destroy() end
				end
				if #M.scriptErrors > before then
					failures[#failures + 1] = tabName .. " / " .. label .. " -> " .. tostring(M.scriptErrors[#M.scriptErrors])
				end
			end
		end
	end
end

print(string.format("\n== tapped %d controls across %d tabs, rows total %d", taps, #tabs, totalRows))
print(string.format("== failures: %d", #failures))
for _, f in ipairs(failures) do print("  " .. f) end
