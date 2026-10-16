-- Server behavior for DOTS.
local DOTS = {}
DOTS.__index = DOTS

function DOTS.new(item)
	return setmetatable({ Equipment = item }, DOTS)
end

function DOTS:Read()
	local item = self.Equipment
	local deps = item.Dependencies
	if item.Definition.Electronic and not item.Power:IsWorking() then
		return "NotWorking"
	end
	local ghost = deps.Ghost
	return ghost ~= nil
		and ghost.State == "DOTS"
		and (ghost:GetPosition() - item:GetPosition()).Magnitude <= item.Definition.Range
end

function DOTS:Action(_, action)
	if action ~= "Read" and action ~= "Use" then
		return false, "UnsupportedAction"
	end
	return true, self:Read()
end

function DOTS:Step()
	local item = self.Equipment
	if item.Placed and item.Power.Enabled and os.clock() >= (self.NextRead or 0) then
		self.NextRead = os.clock() + 0.5
		item.Instance:SetAttribute("Reading", self:Read())
	end
end
return DOTS
