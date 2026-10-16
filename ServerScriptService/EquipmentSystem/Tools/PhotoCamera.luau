-- Server behavior for PhotoCamera.
local PhotoCamera = {}
PhotoCamera.__index = PhotoCamera

function PhotoCamera.new(item)
	return setmetatable({ Equipment = item, Records = {} }, PhotoCamera)
end

function PhotoCamera:Action(_, action)
	local item = self.Equipment
	if action ~= "Use" then
		return false, "UnsupportedAction"
	end
	if not item.Power:IsWorking() then
		return false, "NotWorking"
	end
	if not item.Charges:Consume() then
		return false, "Empty"
	end
	local ghost = item.Dependencies.Ghost
	local photographed = ghost
		and ghost.Model:GetAttribute("Manifesting")
		and (ghost:GetPosition() - item:GetPosition()).Magnitude <= item.Definition.Range
	if photographed then
		ghost:Photograph()
	end
	local result = photographed and "Ghost" or "Environment"
	table.insert(self.Records, result)
	return true, result
end
return PhotoCamera
