-- Server behavior for Thermometer.
local Thermometer = {}
Thermometer.__index = Thermometer

function Thermometer.new(item)
	return setmetatable({ Equipment = item }, Thermometer)
end

function Thermometer:Read()
	local item = self.Equipment
	local deps = item.Dependencies
	if item.Definition.Electronic and not item.Power:IsWorking() then
		return "NotWorking"
	end
	if not deps.Rooms then
		return "NotReady"
	end
	return math.floor(deps.Rooms:GetTemperature(item:GetPosition()) * 10) / 10
end

function Thermometer:Action(_, action)
	if action ~= "Read" and action ~= "Use" then
		return false, "UnsupportedAction"
	end
	return true, self:Read()
end

return Thermometer
