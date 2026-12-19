-- Validates nearby equipment placement against world geometry.
local Display = require(game.ReplicatedStorage.Shared.EquipmentDisplayData)
local Placement = {}

function Placement.Validate(player, position, rooms)
	if typeof(position) ~= "Vector3" then
		return nil
	end
	if
		position.X ~= position.X
		or position.Y ~= position.Y
		or position.Z ~= position.Z
		or position.Magnitude > 1e6
	then
		return nil
	end
	local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
	if not root or (root.Position - position).Magnitude > Display.PlacementRange then
		return nil
	end
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = { player.Character, rooms.Regions, rooms.Spawns }
	params.RespectCanCollide = true
	local obstruction = workspace:Raycast(root.Position, position - root.Position, params)
	if obstruction and (obstruction.Position - position).Magnitude > 2 then
		return nil
	end
	local ground = workspace:Raycast(position + Vector3.new(0, 2, 0), Vector3.new(0, -7, 0), params)
	if not ground or ground.Normal.Y < 0.5 then
		return nil
	end
	return CFrame.new(ground.Position + Vector3.new(0, 0.3, 0))
end
return Placement
