-- Server behavior for Crucifix.
local Crucifix = {}
Crucifix.__index = Crucifix

function Crucifix.new(item)
	return setmetatable({ Equipment = item }, Crucifix)
end

function Crucifix:Action()
	return false, "PassiveEquipment"
end

function Crucifix:Prevent(ghost, cursed, origin)
	local item = self.Equipment
	if cursed and item.Definition.Tier < 3 then
		return false
	end
	local range = item.Definition.Range * (ghost:GetDefinition().CrucifixMultiplier or 1)
	if ((origin or ghost:GetPosition()) - item:GetPosition()).Magnitude > range then
		return false
	end
	local consumed = item.Charges:Consume(cursed and 2 or 1)
	if consumed then
		if ghost:GetBehaviourName() == "Gallu" then
			ghost.Aggression = math.min(3, ghost.Aggression + 1)
		end
		item:Publish()
	end
	return consumed
end

return Crucifix
