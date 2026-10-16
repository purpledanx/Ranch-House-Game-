-- Server behavior for MotionSensor.
local MotionSensor = {}
MotionSensor.__index = MotionSensor

function MotionSensor.new(item)
	return setmetatable({ Equipment = item }, MotionSensor)
end

function MotionSensor:Read()
	local item = self.Equipment
	local deps = item.Dependencies
	if item.Definition.Electronic and not item.Power:IsWorking() then
		return "NotWorking"
	end
	local position = item:GetPosition()
	if deps.Ghost and (deps.Ghost:GetPosition() - position).Magnitude <= item.Definition.Range then
		return true
	end
	for _, player in ipairs(deps.Players:GetPlayers()) do
		local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
		if root and (root.Position - position).Magnitude <= item.Definition.Range then
			return true
		end
	end
	return false
end

function MotionSensor:Action(_, action)
	if action ~= "Read" and action ~= "Use" then
		return false, "UnsupportedAction"
	end
	return true, self:Read()
end

function MotionSensor:Step()
	local item = self.Equipment
	if item.Placed and item.Power.Enabled and os.clock() >= (self.NextRead or 0) then
		self.NextRead = os.clock() + 0.5
		item.Instance:SetAttribute("Reading", self:Read())
	end
end
return MotionSensor
