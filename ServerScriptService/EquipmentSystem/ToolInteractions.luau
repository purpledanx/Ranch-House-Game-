-- Lets ghost behavior query the live tool modules.
local ToolInteractions = {}

function ToolInteractions:HasLitIgniter(player)
	for _, item in pairs(self.Objects) do
		if item.Definition.Id == "Igniter" and item.Holder == player and item.Lit then
			return true
		end
	end
	return false
end

function ToolInteractions:HasElectronicsNear(position, range)
	for _, item in pairs(self.Objects) do
		if
			item.Definition.Electronic
			and item.Power.Enabled
			and (not item.Holder or item.Instance.Parent == item.Holder.Character)
			and (item:GetPosition() - position).Magnitude <= range
		then
			return true
		end
	end
	return false
end

function ToolInteractions:TryPreventHunt(ghost, cursed, origin)
	for _, item in pairs(self.Objects) do
		if
			(not item.Holder or item.Instance.Parent == item.Holder.Character)
			and item.Behavior.Prevent
			and item.Behavior:Prevent(ghost, cursed, origin)
		then
			return true
		end
	end
	return false
end

function ToolInteractions:TryGhostInteraction(ghost)
	for _, item in pairs(self.Objects) do
		if
			not item.Holder
			and item.Behavior.GhostInteract
			and (item:GetPosition() - ghost:GetPosition()).Magnitude <= 12
			and item.Behavior:GhostInteract(ghost)
		then
			return true
		end
	end
	return false
end

return ToolInteractions
