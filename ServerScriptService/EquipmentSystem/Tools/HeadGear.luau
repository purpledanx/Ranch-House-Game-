-- Server behavior for HeadGear.
local HeadGear = {}
HeadGear.__index = HeadGear

function HeadGear.new(item)
	return setmetatable({ Equipment = item }, HeadGear)
end

function HeadGear:Read()
	local item = self.Equipment
	local deps = item.Dependencies
	if item.Definition.Electronic and not item.Power:IsWorking() then
		return "NotWorking"
	end
	if item.Definition.Tier ~= 1 then
		return "Ready"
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

function HeadGear:Action(_, action)
	if action ~= "Read" and action ~= "Use" then
		return false, "UnsupportedAction"
	end
	return true, self:Read()
end

return HeadGear
