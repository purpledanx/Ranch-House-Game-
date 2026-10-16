-- Server behavior for Incense.
local Incense = {}
Incense.__index = Incense

function Incense.new(item)
	return setmetatable({ Equipment = item }, Incense)
end

function Incense:Action(_player, action)
	local item = self.Equipment
	if action ~= "Use" then
		return false, "PassiveEquipment"
	end
	if not item.Dependencies.Equipment:HasLitIgniter(item.Holder) then
		return false, "NeedsIgniter"
	end
	if not item.Charges:Consume() then
		return false, "Empty"
	end
	self.BurningUntil = os.clock() + 6
	return true, "Burning"
end

function Incense:Step()
	local item = self.Equipment
	local ghost = item.Dependencies.Ghost
	if
		self.BurningUntil
		and os.clock() < self.BurningUntil
		and ghost
		and self.Affected ~= ghost
		and (ghost:GetPosition() - item:GetPosition()).Magnitude <= item.Definition.Range
	then
		ghost:ApplyIncense()
		self.Affected = ghost
	end
	item.Instance:SetAttribute(
		"Burning",
		self.BurningUntil ~= nil and os.clock() < self.BurningUntil
	)
end

return Incense
