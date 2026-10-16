-- Requests a cursed hunt through the ghost instance.
local CursedObject = {}
CursedObject.__index = CursedObject

function CursedObject.new(equipment)
	return setmetatable({ Equipment = equipment }, CursedObject)
end

function CursedObject:Action(_player, action)
	local item = self.Equipment
	if action ~= "Use" or item.Charges.Remaining <= 0 then
		return false, "Unavailable"
	end
	local ghost = item.Dependencies.Ghost
	if not ghost then
		return false, "NoGhost"
	end
	local ok, reason =
		ghost:RequestHunt({ Source = "CursedObject", Cursed = true, IgnoreSanity = true })
	if ok then
		item.Charges:Consume()
	end
	return ok, reason
end
return CursedObject
