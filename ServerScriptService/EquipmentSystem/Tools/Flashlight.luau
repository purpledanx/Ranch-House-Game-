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
	return self.Equipment:TogglePower()
end
return Flashlight
