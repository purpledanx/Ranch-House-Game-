-- Server behavior for SoundRecorder.
local SoundRecorder = {}
SoundRecorder.__index = SoundRecorder

function SoundRecorder.new(item)
	return setmetatable({ Equipment = item, Records = {} }, SoundRecorder)
end

function SoundRecorder:Read()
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

function SoundRecorder:Action(_, action)
	if action ~= "Read" and action ~= "Use" then
		return false, "UnsupportedAction"
	end
	local reading = self:Read()
	if action == "Use" then
		if reading == "Silence" or reading == "NotWorking" then
			return false, reading
		end
		if not self.Equipment.Charges:Consume() then
			return false, "Full"
		end
		table.insert(self.Records, reading)
	end
	return true, reading
end

return SoundRecorder
