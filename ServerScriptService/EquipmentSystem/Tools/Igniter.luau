-- Server behavior for Igniter.
local Igniter = {}
Igniter.__index = Igniter

function Igniter.new(item)
	return setmetatable({ Equipment = item }, Igniter)
end

function Igniter:Action(_, action)
	local item = self.Equipment
	if action ~= "Use" then
		return false, "UnsupportedAction"
	end
	if not item.Lit and not item.Charges:Consume() then
		return false, "Empty"
	end
	item.Lit = not item.Lit
	item.Instance:SetAttribute("Lit", item.Lit)
	return true, item.Lit and "Lit" or "Extinguished"
end
return Igniter
