-- Creates and cleans up ghost instances.
local Ghost = require(script.Parent.Ghost)
local Definitions = require(script.Parent.GhostDefinitions)

local GhostManager = {}
GhostManager.__index = GhostManager

function GhostManager.new(dependencies)
	return setmetatable({ Dependencies = dependencies, Ghosts = {} }, GhostManager)
end

function GhostManager:Create(options)
	options = options or {}
	local random = Random.new()
	local identity =
		Definitions.Create(random, self.Dependencies.Rooms:GetNames(), options.Type, options.Room)
	local models = self.Dependencies.Models
	local candidates = {}
	for _, model in ipairs(models:GetChildren()) do
		if model:IsA("Model") and model:FindFirstChildOfClass("Humanoid") and model.PrimaryPart then
			local gender = model:GetAttribute("Gender")
			if gender == nil or gender == identity.Gender then
				table.insert(candidates, model)
			end
		end
	end
	assert(#candidates > 0, "No compatible rig in ServerStorage.Assets.GhostModels")

	local template = options.ModelName and models:FindFirstChild(options.ModelName)
		or candidates[random:NextInteger(1, #candidates)]
	assert(template, "Unknown ghost model")

	local model = template:Clone()
	model:SetAttribute("TemplateName", template.Name)
	model.Name = "Ghost"
	model:PivotTo(CFrame.new(self.Dependencies.Rooms:GetSpawn(identity.Room)))
	model.Parent = workspace

	local object = Ghost.new(model, identity, self.Dependencies, random)
	table.insert(self.Ghosts, object)
	return object
end

function GhostManager:Remove(ghost)
	local index = table.find(self.Ghosts, ghost)
	if index then
		table.remove(self.Ghosts, index)
		ghost:Destroy()
	end
end

function GhostManager:Destroy()
	for _, ghost in ipairs(self.Ghosts) do
		ghost:Destroy()
	end
	table.clear(self.Ghosts)
end

return GhostManager
