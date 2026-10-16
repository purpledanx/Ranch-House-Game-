-- Server behavior for VideoCamera.
local VideoCamera = {}
VideoCamera.__index = VideoCamera

function VideoCamera.new(item)
	return setmetatable({ Equipment = item }, VideoCamera)
end

function VideoCamera:Read()
	local item = self.Equipment
	local deps = item.Dependencies
	if item.Definition.Electronic and not item.Power:IsWorking() then
		return "NotWorking"
	end
	local ghost = deps.Ghost
	local room = deps.Rooms and deps.Rooms:GetRoom(item:GetPosition())
	return {
		Orbs = ghost ~= nil
			and room ~= nil
			and room.Name == ghost:GetFavouriteRoom()
			and (ghost:HasEvidence("Ghost Orbs") or ghost.Identity.Name == "The Mimic"),
	}
end

function VideoCamera:Action(_, action)
	if action ~= "Read" and action ~= "Use" then
		return false, "UnsupportedAction"
	end
	return true, self:Read()
end

return VideoCamera
