-- Walver Hub · Universal Hit Engine helpers (pure, no game access)
-- Loaded by Games/BloxFruits.luau as Tools.HitLib. Everything here is a function of its arguments so
-- the same file can be unit-tested outside Roblox and reused by any game module.

local Hit = {}

Hit.Patterns = {
	"combat", "attack", "m1", "basic", "punch", "hit", "damage", "swing", "weapon", "melee", "slash",
}

-- Order the chain tries when nothing has been learned yet. Cheap and safe first.
Hit.Order = { "tool", "remote", "skills", "melee", "click" }
Hit.OrderLearned = { "learned", "tool", "remote", "skills", "melee", "click" }

function Hit.Matches(name, patterns)
	local lower = string.lower(tostring(name or ""))
	for _, pattern in ipairs(patterns or Hit.Patterns) do
		if string.find(lower, pattern, 1, true) then
			return true
		end
	end
	return false
end

-- Rebuild a learned packet's arguments against a new target: Instances become the target model,
-- CFrames/Vector3s become the target position, everything else is replayed verbatim.
-- `kinds` is optional; when absent `typeof` is consulted.
function Hit.Template(args, count, model, pos, kinds, typeofFn, CFrameNew, Vector3New)
	local out = {}
	local n = tonumber(count) or #args
	for index = 1, n do
		local value = args[index]
		local kind = kinds and kinds[index]
		if not kind then
			local ok, t = pcall(function()
				return typeofFn(value)
			end)
			kind = ok and t or type(value)
		end
		if kind == "Instance" then
			out[index] = model
		elseif kind == "CFrame" then
			out[index] = CFrameNew(pos)
		elseif kind == "Vector3" then
			out[index] = Vector3New(pos)
		else
			out[index] = value
		end
	end
	return out
end

-- Rate gate used by the chain: returns the trimmed window plus whether a hit is allowed.
function Hit.Window(recent, now, cap, seconds)
	local kept, count = {}, 0
	for _, at in ipairs(recent or {}) do
		if now - at < (seconds or 1) then
			kept[#kept + 1] = at
			count = count + 1
		end
	end
	return kept, count < (tonumber(cap) or 20)
end

-- Per-enemy cooldown with a bounded table (a session can see hundreds of mobs).
function Hit.CooldownReady(cooldowns, model, now, cooldown, limit)
	local last = cooldowns[model]
	if last and (now - last) < (tonumber(cooldown) or 0.35) then
		return false
	end
	cooldowns[model] = now
	local size = 0
	for key in pairs(cooldowns) do
		size = size + 1
		if size > (limit or 400) then
			for k in pairs(cooldowns) do
				cooldowns[k] = nil
			end
			cooldowns[model] = now
			break
		end
	end
	return true
end

return Hit
