-- Clones the original Tools and ToolModels; pickup never requires prior registration.
local ServerStorage = game:GetService("ServerStorage")
local Templates = require(script.Parent.TemplateFactory)
local Display = require(game.ReplicatedStorage.Shared.EquipmentDisplayData)
local Aliases = Display.Aliases
local Placement = require(script.Parent.Components.Placement)
local Pickup = {}

local function alive(player)
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local root = character and character:FindFirstChild("HumanoidRootPart")
	return humanoid and humanoid.Health > 0 and root, humanoid
end

local function worldItem(target)
	local current = target
	while current and current ~= workspace do
		local parent = current.Parent
		if
			parent
			and parent.Name == "Tools"
			and (
				parent.Parent == workspace
				or (
					parent.Parent
					and parent.Parent.Name == "Truck"
					and parent.Parent.Parent == workspace
				)
			)
		then
			return current
		end
		current = parent
	end
end

local function position(item)
	if item:IsA("BasePart") then
		return item.Position
	end
	local part = item:FindFirstChild("Handle", true)
		or item:FindFirstChildWhichIsA("BasePart", true)
	return part and part.Position
end

function Pickup.Pickup(player, target, controllers)
	if typeof(target) ~= "Instance" or not target:IsDescendantOf(workspace) then
		return false, "InvalidTarget"
	end
	local model = worldItem(target)
	if not model then
		return false, "InvalidTarget"
	end
	local tools = ServerStorage:FindFirstChild("Tools")
	local template = tools and tools:FindFirstChild(model.Name)
	if not template or not template:IsA("Tool") then
		template =
			Templates.Find(model:GetAttribute("EquipmentType") or Aliases[model.Name] or model.Name)
	end
	if not template or not template:IsA("Tool") then
		return false, "MissingTool"
	end
	local root, humanoid = alive(player)
	local backpack = player:FindFirstChildOfClass("Backpack")
	local itemPosition = position(model)
	if not root or not backpack or not itemPosition then
		return false, "PlayerUnavailable"
	end
	if (root.Position - itemPosition).Magnitude > Display.PickupRange then
		return false, "OutOfRange"
	end
	local count = 0
	for _, container in ipairs({ backpack, player.Character }) do
		for _, child in ipairs(container:GetChildren()) do
			if child:IsA("Tool") then
				count += 1
			end
		end
	end
	if count >= 4 then
		return false, "InventoryFull"
	end
	local clone = template:Clone()
	if not clone then
		return false, "MissingTool"
	end
	clone:SetAttribute("tool", nil)
	clone.CanBeDropped = false
	-- Keep the template's animation children, but not its second switch and remote listener.
	if (clone:GetAttribute("EquipmentType") or clone.Name) == "Flashlight" then
		for _, name in { "FlashlightClient", "FlashlightServer" } do
			local legacy = clone:FindFirstChild(name)
			if legacy and (legacy:IsA("LocalScript") or legacy:IsA("Script")) then
				legacy.Enabled = false
			end
		end
	end
	for _, part in ipairs(clone:GetDescendants()) do
		if part:IsA("BasePart") then
			part.Anchored = false
			part.CanCollide = false
			part.Massless = true
		end
	end
	clone.Parent = backpack
	if controllers then
		controllers:Transfer(model, clone, player, false)
	end
	humanoid:EquipTool(clone)
	model:Destroy()
	return true, "PickedUp"
end

function Pickup.Drop(player, tool, controllers, requestedPosition, placed)
	local root = alive(player)
	if
		typeof(tool) ~= "Instance"
		or not tool:IsA("Tool")
		or not root
		or tool.Parent ~= player.Character
	then
		return false, "NotHeld"
	end
	local object = controllers and controllers:Resolve(tool)
	if placed and (not object or not object.Definition.Placeable) then
		return false, "NotPlaceable"
	end
	local frame = root.CFrame * CFrame.new(0, 0, -2)
	if placed then
		local rooms = object.Dependencies.Rooms
		if not rooms then
			return false, "NotReady"
		end
		frame = Placement.Validate(player, requestedPosition, rooms)
		if not frame then
			return false, "InvalidPlacement"
		end
		if object.Behavior.Place then
			return object.Behavior:Place(player, frame)
		end
	end
	local models = ServerStorage:FindFirstChild("ToolModels")
	local template = models and models:FindFirstChild(tool.Name)
	if not template then
		return false, "MissingToolModel"
	end
	local clone = template:Clone()
	if not clone or not (clone:IsA("Model") or clone:IsA("BasePart")) then
		if clone then
			clone:Destroy()
		end
		return false, "InvalidToolModel"
	end
	clone:PivotTo(frame)
	clone:SetAttribute("tool", true)
	for _, part in ipairs(clone:GetDescendants()) do
		if part:IsA("BasePart") then
			part.Anchored = true
		end
	end
	if clone:IsA("BasePart") then
		clone.Anchored = true
	end
	local folder = workspace:FindFirstChild("Tools") or Instance.new("Folder", workspace)
	folder.Name = "Tools"
	if controllers then
		controllers:Transfer(tool, clone, nil, placed == true)
	end
	clone.Parent = folder
	tool:Destroy()
	return true, placed and "Placed" or "Dropped"
end

return Pickup
