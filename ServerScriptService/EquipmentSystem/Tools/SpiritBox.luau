-- Validates Spirit Box questions and requests responses from a ghost instance.
local SpiritBox = {}
SpiritBox.__index = SpiritBox
local questions = { Location = true, Age = true, Presence = true }

function SpiritBox.new(equipment)
	return setmetatable({ Equipment = equipment }, SpiritBox)
end

function SpiritBox:Action(player, action, question)
	local item = self.Equipment
	if action == "Use" then
		return item:TogglePower()
	end
	if action ~= "Ask" or not questions[question] then
		return false, "InvalidQuestion"
	end
	if not item.Power:IsWorking() then
		return false, "NotWorking"
	end
	local ghost = item.Dependencies.Ghost
	if not ghost then
		return true, "NoResponse"
	end
	local rooms = item.Dependencies.Rooms
	local position = item:GetPosition()
	if
		(ghost:GetPosition() - position).Magnitude > item.Definition.Range or rooms:IsLit(position)
	then
		return true, "NoResponse"
	end
	if rooms:GetRoom(position) ~= rooms:GetRoom(ghost:GetPosition()) then
		return true, "NoResponse"
	end
	return true, ghost:RespondToSpiritBox(player, question) or "NoResponse"
end
return SpiritBox
