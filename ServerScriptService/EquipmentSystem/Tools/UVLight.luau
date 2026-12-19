-- Server behavior for UVLight.
local UVLight = {}
UVLight.__index = UVLight

function UVLight.new(item)
	return setmetatable({ Equipment = item }, UVLight)
end

function UVLight:Read()
	local item = self.Equipment
	local deps = item.Dependencies
	if item.Definition.Electronic and not item.Power:IsWorking() then
		return "NotWorking"
	end
	local marks = {}
	if deps.Evidence then
		for _, signal in ipairs(deps.Evidence:Read("UV", item:GetPosition(), item.Definition.Range)) do
			table.insert(marks, { Position = signal.Position, Kind = signal.Value, Source = signal.Source })
		end
	end
	return { Marks = marks }
end

function UVLight:Action(_, action)
	if action ~= "Read" and action ~= "Use" then
		return false, "UnsupportedAction"
	end
	return true, self:Read()
end

return UVLight
