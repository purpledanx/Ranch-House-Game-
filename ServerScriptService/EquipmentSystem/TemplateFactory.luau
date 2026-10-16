-- Indexes the existing Tool assets in ServerStorage.Tools by equipment ID.
local Aliases = require(game.ReplicatedStorage.Shared.EquipmentDisplayData).Aliases
local Definitions = require(script.Parent.EquipmentDefinitions)
local Factory = {}
local indexedFolder = nil
local byId = {}
local connections = {}
local dirty = true

function Factory.Reindex()
	for _, connection in ipairs(connections) do
		connection:Disconnect()
	end
	table.clear(connections)
	table.clear(byId)
	local duplicates = {}
	indexedFolder = game.ServerStorage:FindFirstChild("Tools")
	dirty = false
	if not indexedFolder then
		warn("[Equipment] Missing ServerStorage.Tools")
		return
	end

	local function invalidate()
		dirty = true
	end
	table.insert(connections, indexedFolder.DescendantAdded:Connect(invalidate))
	table.insert(connections, indexedFolder.DescendantRemoving:Connect(invalidate))
	for _, item in ipairs(indexedFolder:GetDescendants()) do
		if item:IsA("Tool") then
			table.insert(connections, item:GetPropertyChangedSignal("Name"):Connect(invalidate))
			table.insert(
				connections,
				item:GetAttributeChangedSignal("EquipmentType"):Connect(invalidate)
			)
			local id = item:GetAttribute("EquipmentType") or Aliases[item.Name] or item.Name
			if type(Definitions[id]) == "table" then
				if byId[id] or duplicates[id] then
					byId[id] = nil
					duplicates[id] = true
					warn("[Equipment] Duplicate Tool template for " .. id)
				else
					byId[id] = item
				end
			else
				warn("[Equipment] No EquipmentDefinitions settings for " .. item:GetFullName())
			end
		end
	end
end

function Factory.Find(id)
	if dirty or indexedFolder ~= game.ServerStorage:FindFirstChild("Tools") then
		Factory.Reindex()
	end
	return byId[id]
end

return Factory
