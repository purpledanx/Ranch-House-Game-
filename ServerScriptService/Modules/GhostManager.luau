-- Creates and cleans up ghost instances.
local module = {}

function module.newGhostParms(number, room)
	return { GhostNumber = number, room = room }
end

function module.new(_parameters)
	local runtime = require(script.Parent.Parent.GhostSystem.Runtime)
	assert(
		runtime.Started and not runtime.Ended,
		"Open the entrance door before accessing the ghost"
	)
	return runtime.Ghost
end

return module
