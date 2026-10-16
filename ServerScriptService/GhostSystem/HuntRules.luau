-- Pure rules, shared by autonomous decisions and external server requests.
local HuntRules = {}

function HuntRules.Check(context, options)
	options = options or {}

	if not context.Awake then
		return false, "Dormant"
	end

	if context.Busy then
		return false, "Busy"
	end

	if context.PlayerCount == 0 then
		return false, "NoPlayersInside"
	end

	if context.Now < context.BlockedUntil then
		return false, "Incense"
	end

	if context.Now < context.CooldownUntil then
		return false, "Cooldown"
	end

	if context.SameRoomForbidden then
		return false, "OccupiedRoom"
	end

	if not options.IgnoreSanity and context.Sanity > context.Threshold then
		return false, "SanityTooHigh"
	end

	return true
end

return table.freeze(HuntRules)
