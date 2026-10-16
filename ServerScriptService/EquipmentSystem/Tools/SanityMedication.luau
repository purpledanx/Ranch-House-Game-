-- Server behavior for SanityMedication.
local SanityMedication = {}
SanityMedication.__index = SanityMedication

function SanityMedication.new(item)
	return setmetatable({ Equipment = item }, SanityMedication)
end

function SanityMedication:Action(player, action)
	local item = self.Equipment
	if action ~= "Use" then
		return false, "UnsupportedAction"
	end
	local sanity = item.Dependencies.Sanity
	if not sanity then
		return false, "NotReady"
	end
	if not item.Charges:Consume() then
		return false, "Empty"
	end
	sanity.Curses[player] = nil
	sanity:Change(player, 30)
	return true, "SanityRestored"
end
return SanityMedication
