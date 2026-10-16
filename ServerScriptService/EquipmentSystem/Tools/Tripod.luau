-- Server behavior for Tripod.
local Tripod = {}
Tripod.__index = Tripod

function Tripod.new(item)
	return setmetatable({ Equipment = item }, Tripod)
end

function Tripod:Action(player, action)
	local item = self.Equipment
	if action ~= "Use" then
		return false, "UnsupportedAction"
	end
	if not item.Placed then
		return false, "PlaceTripodFirst"
	end
	local tools = item.Dependencies.Equipment
	for _, camera in pairs(tools.Objects) do
		if camera.Definition.Id == "VideoCamera" and camera.Holder == player then
			local ok, reason = tools:Drop(player, camera, item:GetPosition(), true)
			if ok then
				camera.Instance:PivotTo(CFrame.new(item:GetPosition() + Vector3.new(0, 2, 0)))
				camera.Instance:SetAttribute("Mounted", true)
			end
			return ok, reason
		end
	end
	return false, "NeedsCamera"
end
return Tripod
