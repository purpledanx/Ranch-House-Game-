-- Tracks equipment power and electronic interference.
local Power = {}
Power.__index = Power

function Power.new()
	return setmetatable({ Enabled = false, Interfering = false }, Power)
end

function Power:Toggle()
	self.Enabled = not self.Enabled
	return self.Enabled
end

function Power:IsWorking()
	return self.Enabled and not self.Interfering
end
return Power
