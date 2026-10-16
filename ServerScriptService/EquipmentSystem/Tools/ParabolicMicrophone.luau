-- Server behavior for ParabolicMicrophone.
local ParabolicMicrophone = {}
ParabolicMicrophone.__index = ParabolicMicrophone

function ParabolicMicrophone.new(item)
	return setmetatable({ Equipment = item }, ParabolicMicrophone)
end

function ParabolicMicrophone:Read()
	local item = self.Equipment
	local deps = item.Dependencies
	if item.Definition.Electronic and not item.Power:IsWorking() then
		return "NotWorking"
	end
	if not deps.Evidence then
		return "Silence"
	end
	local position = item:GetPosition()
	local part = item.Instance:FindFirstChild("Handle", true)
		or item.Instance:FindFirstChildWhichIsA("BasePart", true)
	for _, signal in ipairs(deps.Evidence:Read("Paranormal", position, item.Definition.Range)) do
		local direction = signal.Position - position
		if
			not part
			or direction.Magnitude < 1
			or part.CFrame.LookVector:Dot(direction.Unit) > 0.65
		then
			return signal.Value
		end
	end
	return "Silence"
end

function ParabolicMicrophone:Action(_, action)
	if action ~= "Read" and action ~= "Use" then
		return false, "UnsupportedAction"
	end
	return true, self:Read()
end

return ParabolicMicrophone
