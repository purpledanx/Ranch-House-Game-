-- Returns an independent copy of the active ghost identity for older server scripts.
local module = {}

function module.GetGhostData()
	local runtime = require(script.Parent.Parent.GhostSystem.Runtime)
	if not runtime.Started or runtime.Ended then
		return nil
	end
	local copy = table.clone(runtime.Ghost.Identity)
	copy.Evidence = table.clone(copy.Evidence)
	return copy
end

return module
