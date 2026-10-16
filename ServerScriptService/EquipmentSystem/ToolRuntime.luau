-- Attaches one server behavior module per tool and routes validated tool actions.
local HttpService = game:GetService("HttpService")
local RunService = game:GetService("RunService")
local Definitions = require(script.Parent.EquipmentDefinitions)
local State = require(script.Parent.Equipment)
local Pickup = require(script.Parent.Pickup)
local Interactions = require(script.Parent.ToolInteractions)
local Aliases = require(game.ReplicatedStorage.Shared.EquipmentDisplayData).Aliases
local ToolRuntime = {}
ToolRuntime.__index = ToolRuntime

function ToolRuntime.new(dependencies)
	local self = setmetatable(
		{ Dependencies = dependencies, Objects = {}, ByInstance = {}, Connections = {} },
		ToolRuntime
	)
	dependencies.Equipment = self
	return self
end

function ToolRuntime:Configure(dependencies)
	for key, value in pairs(dependencies) do
		self.Dependencies[key] = value
	end
end

function ToolRuntime:Resolve(instance)
	local current = instance
	while current and current ~= workspace do
		if self.ByInstance[current] then
			return self.ByInstance[current]
		end
		current = current.Parent
	end
end

function ToolRuntime:Register(instance, contributor)
	if self.ByInstance[instance] then
		return self.ByInstance[instance]
	end
	local id = instance:GetAttribute("EquipmentType") or Aliases[instance.Name] or instance.Name
	local definition = Definitions.Resolve(id, instance:GetAttribute("Tier"))
	if not definition then
		return nil
	end
	local object = State.new(instance, definition, self.Dependencies, contributor)
	object.Id = HttpService:GenerateGUID(false)
	self.Objects[object.Id] = object
	self.ByInstance[instance] = object
	object:Publish()
	return object
end

function ToolRuntime:Transfer(previous, instance, holder, placed)
	local object = self:Resolve(previous)
	if object then
		self.ByInstance[previous] = nil
		object.Holder = holder
		object.Placed = placed
		object:Attach(instance)
		self.ByInstance[instance] = object
	else
		object = self:Register(instance)
		if object then
			object.Holder = holder
			object.Placed = placed
			object:Publish()
		end
	end
	return object
end

function ToolRuntime:Drop(player, object, position, placed)
	return Pickup.Drop(player, object.Instance, self, position, placed)
end

function ToolRuntime:Handle(player, tool, action, payload)
	if typeof(tool) ~= "Instance" or not tool:IsA("Tool") or type(action) ~= "string" then
		return false, "InvalidRequest"
	end
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if tool.Parent ~= character or not humanoid or humanoid.Health <= 0 then
		return false, "NotHeld"
	end
	if action == "Drop" then
		return Pickup.Drop(player, tool, self)
	end
	local object = self:Resolve(tool) or self:Register(tool)
	if not object then
		return false, "UnsupportedTool"
	end
	object.Holder = player
	if action == "Place" then
		return Pickup.Drop(player, tool, self, payload, true)
	end
	return object:Action(player, action, payload)
end

function ToolRuntime:Start()
	if self.Started then
		return
	end
	self.Started = true
	self.WorldFolder = workspace:FindFirstChild("Tools") or Instance.new("Folder", workspace)
	self.WorldFolder.Name = "Tools"
	local watched = {}

	local function watch(folder)
		if watched[folder] then
			return
		end
		watched[folder] = true
		table.insert(
			self.Connections,
			folder.ChildAdded:Connect(function(item)
				self:Register(item)
			end)
		)
		for _, item in ipairs(folder:GetChildren()) do
			self:Register(item)
		end
	end

	watch(self.WorldFolder)
	local truck = workspace:FindFirstChild("Truck")
	local tools = truck and truck:FindFirstChild("Tools")
	if tools then
		watch(tools)
	end
	table.insert(
		self.Connections,
		workspace.DescendantAdded:Connect(function(item)
			local parent = item.Parent
			if
				item.Name == "Tools"
				and (
					parent == workspace
					or (parent and parent.Name == "Truck" and parent.Parent == workspace)
				)
			then
				watch(item)
			end
		end)
	)
	local elapsed = 0
	table.insert(
		self.Connections,
		RunService.Heartbeat:Connect(function(dt)
			elapsed += dt
			if elapsed < 0.1 then
				return
			end
			local step = elapsed
			elapsed = 0
			for id, item in pairs(self.Objects) do
				if not item.Instance:IsDescendantOf(game) then
					self.ByInstance[item.Instance] = nil
					self.Objects[id] = nil
					item:Destroy()
				else
					item:Step(step)
					local ghost = self.Dependencies.Ghost
					if
						ghost
						and item.Definition.Electronic
						and item.Power.Enabled
						and item.Holder
						and item.Instance.Parent == item.Holder.Character
					then
						ghost.Perception:Hear(item.Holder, "Electronics")
					end
				end
			end
		end)
	)
end

function ToolRuntime:Destroy()
	for _, connection in ipairs(self.Connections) do
		connection:Disconnect()
	end
	for _, item in pairs(self.Objects) do
		item:Destroy()
	end
	table.clear(self.Objects)
	table.clear(self.ByInstance)
	table.clear(self.Connections)
end

ToolRuntime.HasLitIgniter = Interactions.HasLitIgniter
ToolRuntime.HasElectronicsNear = Interactions.HasElectronicsNear
ToolRuntime.TryPreventHunt = Interactions.TryPreventHunt
ToolRuntime.TryGhostInteraction = Interactions.TryGhostInteraction
return ToolRuntime
