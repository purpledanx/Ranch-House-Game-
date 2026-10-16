-- Handles equipment purchases, contributions, and contract settlement.
local Definitions = require(script.Parent.Parent.EquipmentSystem.EquipmentDefinitions)
local InventoryService = {}
InventoryService.__index = InventoryService

function InventoryService.new()
	return setmetatable({ Profiles = {}, Contributions = {}, Settled = false }, InventoryService)
end

function InventoryService:Load(player, saved)
	local profile = { Money = 0, Items = {} }
	if type(saved) == "table" then
		if type(saved.Money) == "number" and saved.Money == saved.Money then
			profile.Money = math.clamp(saved.Money, 0, 1e9)
		end
		for id, count in pairs(type(saved.Items) == "table" and saved.Items or {}) do
			if type(Definitions[id]) == "table" and type(count) == "number" and count == count then
				profile.Items[id] = math.clamp(math.floor(count), 0, 999)
			end
		end
	end
	self.Profiles[player.UserId] = profile
	return profile
end

function InventoryService:Buy(player, id, quantity)
	local profile = self.Profiles[player.UserId]
	local definition = Definitions[id]
	if
		not profile
		or type(definition) ~= "table"
		or type(quantity) ~= "number"
		or quantity % 1 ~= 0
		or quantity < 1
		or quantity > 999
	then
		return false, "InvalidPurchase"
	end
	local count = profile.Items[id] or 0
	if count + quantity > 999 then
		return false, "StorageFull"
	end
	local price = definition.Price * quantity
	if profile.Money < price then
		return false, "InsufficientFunds"
	end
	profile.Money -= price
	profile.Items[id] = count + quantity
	return true
end

function InventoryService:Sell(player, id, quantity)
	local profile = self.Profiles[player.UserId]
	local definition = Definitions[id]
	if
		not profile
		or type(definition) ~= "table"
		or type(quantity) ~= "number"
		or quantity % 1 ~= 0
		or quantity < 1
		or quantity > (profile.Items[id] or 0)
	then
		return false
	end
	profile.Items[id] -= quantity
	profile.Money += definition.Price * quantity
	return true
end

function InventoryService:Contribute(player, id, equipment)
	local profile = self.Profiles[player.UserId]
	local definition = Definitions[id]
	if not profile or type(definition) ~= "table" or (profile.Items[id] or 0) < 1 then
		return false, "NotOwned"
	end
	local count = 0
	for _, item in pairs(equipment.Objects) do
		if item.Definition.Id == id then
			count += 1
		end
	end
	if count >= definition.Limit then
		return false, "MissionLimit"
	end
	local template = require(script.Parent.Parent.EquipmentSystem.TemplateFactory).Find(id)
	if not template then
		return false, "MissingTemplate"
	end
	local models = game.ServerStorage:FindFirstChild("ToolModels")
	local model = models and models:FindFirstChild(template.Name)
	if not model then
		return false, "MissingToolModel"
	end
	local clone = model:Clone()
	clone:SetAttribute("tool", true)
	clone:SetAttribute("EquipmentType", id)
	local object = equipment:Register(clone, player.UserId)
	if not object then
		clone:Destroy()
		return false, "InvalidEquipment"
	end
	profile.Items[id] -= 1
	self.Contributions[object] = { UserId = player.UserId, Id = id }
	clone.Parent = equipment.WorldFolder
	return true, object
end

function InventoryService:Settle(deadUserIds)
	if self.Settled then
		return false
	end
	self.Settled = true
	for _, record in pairs(self.Contributions) do
		self:SettleContributor(record.UserId, deadUserIds[record.UserId] == true)
	end
	return true
end

function InventoryService:SettleContributor(userId, dead)
	for item, record in pairs(self.Contributions) do
		if record.UserId == userId and not record.Settled then
			record.Settled = true
			local profile = self.Profiles[userId]
			local consumed = item.Definition.Consumable and item.Charges and item.Charges.Used > 0
			if profile and not dead and not consumed then
				profile.Items[record.Id] = math.min(999, (profile.Items[record.Id] or 0) + 1)
			end
		end
	end
end

function InventoryService:Snapshot(player)
	local p = self.Profiles[player.UserId]
	return p and { Money = p.Money, Items = table.clone(p.Items) } or nil
end
return InventoryService
