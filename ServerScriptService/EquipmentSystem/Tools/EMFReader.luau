-- Server behavior for EMFReader.
local EMFReader = {}
EMFReader.__index = EMFReader

function EMFReader.new(item)
	return setmetatable({ Equipment = item }, EMFReader)
end

function EMFReader:Read()
	local item = self.Equipment
	local deps = item.Dependencies
	if item.Definition.Electronic and not item.Power:IsWorking() then
		return "NotWorking"
	end
	if not deps.Evidence then
		return 1
	end
	local level = 1
	for _, signal in ipairs(deps.Evidence:Read("EMF", item:GetPosition(), item.Definition.Range)) do
		level = math.max(level, signal.Value)
	end
	return level
end

function EMFReader:Action(_, action)
	if action ~= "Read" and action ~= "Use" then
		return false, "UnsupportedAction"
	end
	return true, self:Read()
end

return EMFReader
