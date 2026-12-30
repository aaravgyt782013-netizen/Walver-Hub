-- Walver Hub · Survival helpers (pure, no game access)
-- Loaded by Games/BloxFruits.luau as Tools.SurvivalLib. Keeps the always-on watchdog's math in one
-- testable place: HP percentages, safe-zone boxes, and the escape/resume state machine.

local Survival = {}

Survival.ZoneNames = { "safezone", "safe zone", "spawn", "barrier", "forcefield", "novice", "firstsea" }

function Survival.HpPct(health, maxHealth)
	local max = tonumber(maxHealth) or 0
	if max <= 0 then
		return 0
	end
	return ((tonumber(health) or 0) / max) * 100
end

function Survival.IsZoneName(name, patterns)
	local lower = string.lower(tostring(name or ""))
	for _, pattern in ipairs(patterns or Survival.ZoneNames) do
		if string.find(lower, pattern, 1, true) then
			return true
		end
	end
	return false
end

-- Box test in a part's object space. Padded on XZ so "just outside" still counts as protected.
function Survival.InBox(position, partPosition, partSize, padXZ, padY)
	local px, py, pz = position.X or 0, position.Y or 0, position.Z or 0
	local cx, cy, cz = partPosition.X or 0, partPosition.Y or 0, partPosition.Z or 0
	local sx, sy, sz = partSize.X or 0, partSize.Y or 0, partSize.Z or 0
	local pad1 = tonumber(padXZ) or 4
	local pad2 = tonumber(padY) or 12
	return math.abs(px - cx) <= sx / 2 + pad1
		and math.abs(py - cy) <= sy / 2 + pad2
		and math.abs(pz - cz) <= sz / 2 + pad1
end

-- resumeAt is always escape + 5 so the watchdog can never flap between states.
function Survival.Decide(pct, escaping, escapeAt, resumeAt)
	local low = tonumber(escapeAt) or 70
	local high = math.max(tonumber(resumeAt) or 95, low + 5)
	if not escaping and pct <= low then
		return "escape", high
	end
	if escaping then
		if pct >= high then
			return "resume", high
		end
		return "hold", high
	end
	return "watch", high
end

return Survival
