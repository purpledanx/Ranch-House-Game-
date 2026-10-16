-- Server behavior for SoundSensor.
local SoundSensor = {}
SoundSensor.__index = SoundSensor

function SoundSensor.new(item)
	return setmetatable({ Equipment = item }, SoundSensor)
end

function SoundSensor:Read()
	local item = self.Equipment
	local deps = item.Dependencies
	if item.Definition.Electronic and not item.Power:IsWorking() then
		return "NotWorking"
	end
	if not deps.Evidence then
		return "Silence"
	end
	local signals = deps.Evidence:Read("Paranormal", item:GetPosition(), item.Definition.Range)
	for _, signal in ipairs(deps.Evidence:Read("Sound", item:GetPosition(), item.Definition.Range)) do
		table.insert(signals, signal)
	end
	return signals[1] and signals[1].Value or "Silence"
end

function SoundSensor:Action(_, action)
	if action ~= "Read" and action ~= "Use" then
		return false, "UnsupportedAction"
	end
	return true, self:Read()
end

function SoundSensor:Step()
	local item = self.Equipment
	if item.Placed and item.Power.Enabled and os.clock() >= (self.NextRead or 0) then
		self.NextRead = os.clock() + 0.5
		item.Instance:SetAttribute("Reading", self:Read())
	end
end
return SoundSensor
