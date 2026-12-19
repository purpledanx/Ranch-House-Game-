--!strict

local player = game:GetService("Players").LocalPlayer
local input = game:GetService("UserInputService")
local mouse = player:GetMouse()
local params = RaycastParams.new()
params.FilterType = Enum.RaycastFilterType.Exclude

-- Mouse.UnitRay can be below the reticle when the cursor is locked and GUI insets are scaled.
return function(range: number, placing: boolean): RaycastResult?
	local camera = workspace.CurrentCamera
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if not camera or not character or not root or not root:IsA("BasePart") then
		return nil
	end
	local ray = mouse.UnitRay
	if
		not player:GetAttribute("FreeMouse")
		or input.PreferredInput == Enum.PreferredInput.Touch
	then
		local center = camera.ViewportSize / 2
		ray = camera:ViewportPointToRay(center.X, center.Y)
	end
	local house = workspace:FindFirstChild("House")
	local exclude: { Instance } = { character }
	if house then
		for _, name in { "RoomRegions", "GhostSpawingPoints" } do
			local folder = house:FindFirstChild(name)
			if folder then
				table.insert(exclude, folder)
			end
		end
	end
	params.FilterDescendantsInstances = exclude
	params.RespectCanCollide = placing
	return workspace:Raycast(
		ray.Origin,
		ray.Direction * (range + (ray.Origin - root.Position).Magnitude),
		params
	)
end
