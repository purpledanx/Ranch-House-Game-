-- Server behavior for Flashlight.
local Flashlight = {}
Flashlight.__index = Flashlight

function Flashlight.new(item)
	return setmetatable({ Equipment = item }, Flashlight)
end

function Flashlight:Action(_, action)
	if action ~= "Use" then
		return false, "UnsupportedAction"
	end
	local on = self.Equipment.Power:Toggle()
	return true, on and "On" or "Off"
end
return Flashlight
