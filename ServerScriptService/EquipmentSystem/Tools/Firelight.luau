-- Server behavior for Firelight.
local Firelight = {}
Firelight.__index = Firelight

function Firelight.new(item)
	return setmetatable({ Equipment = item }, Firelight)
end

function Firelight:Action(player, action)
	local item = self.Equipment
	if action ~= "Use" then
		return false, "UnsupportedAction"
	end
	if not item.Dependencies.Equipment:HasLitIgniter(player) then
		return false, "NeedsIgniter"
	end
	if item.Lit or not item.Charges:Consume() then
		return false, "Empty"
	end
	item.Lit = true
	self.BurnUntil = os.clock() + 180
	item.Instance:SetAttribute("Lit", true)
	return true, "Lit"
end

function Firelight:Step()
	local item = self.Equipment
	if item.Lit and self.BurnUntil and os.clock() > self.BurnUntil then
		item.Lit = false
		item.Instance:SetAttribute("Lit", false)
	end
end
function Firelight:Prevent(ghost)
	local item = self.Equipment
	if
		ghost:GetBehaviourName() ~= "Onryo"
		or not item.Lit
		or (item:GetPosition() - ghost:GetPosition()).Magnitude > 12
	then
		return false
	end
	item.Lit = false
	item.Instance:SetAttribute("Lit", false)
	return true
end

function Firelight:GhostInteract(ghost)
	local item = self.Equipment
	if not item.Lit then
		return false
	end
	item.Lit = false
	item.Instance:SetAttribute("Lit", false)
	ghost.FlamesExtinguished += 1
	if ghost:GetBehaviourName() == "Onryo" and ghost.FlamesExtinguished % 3 == 0 then
		ghost:RequestHunt({ Source = "Flames", IgnoreSanity = true })
	end
	return true
end

return Firelight
