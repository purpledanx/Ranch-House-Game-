-- Connects player data, party setup, and equipment interaction requests.
local Players = game:GetService("Players")
local DataStoreService = game:GetService("DataStoreService")
local ServerScriptService = game:GetService("ServerScriptService")
local DataStore = DataStoreService:GetDataStore("Main")

local Runtime = require(ServerScriptService.GhostSystem.Runtime)
local Pickup = require(ServerScriptService.EquipmentSystem.Pickup)
local Network = require(game.ReplicatedStorage.Modules.Util.Network)
local PlayerDataManager = require(ServerScriptService.Modules.PlayerDataManager)
local ServerDataManager = require(ServerScriptService.Modules.ServerDataManager)

local loadedProfiles = {}
local savingProfiles = {}

local function createBreathPart(character)
	local template = script:FindFirstChild("BreathPart")
	local head = character:WaitForChild("Head", 10)

	if not template or not head or head:FindFirstChild("BreathPart") then
		return
	end

	local breath = template:Clone()
	breath.CanCollide = false
	breath.CanQuery = false
	breath.CastShadow = false
	breath.Breath.Enabled = false
	breath.Parent = head

	local weld = Instance.new("Weld", breath)
	weld.Part0 = breath
	weld.Part1 = head
end

local function addPlayer(player)
	PlayerDataManager.CreatePlayerValues(player)
	player.CharacterAdded:Connect(createBreathPart)

	if player.Character then
		task.spawn(createBreathPart, player.Character)
	end

	local success, data = pcall(function()
		return DataStore:GetAsync(player.UserId)
	end)

	if not player.Parent then
		return
	end

	loadedProfiles[player] = success
	Runtime.Inventory:Load(
		player,
		success and type(data) == "table" and data.EquipmentInventory or nil
	)

	if success and type(data) == "table" then
		PlayerDataManager.SetValue(player, "PlayerXP", data.XP or 0)
	elseif not success then
		warn(
			"Player data could not be loaded; saving is disabled for this session: " .. player.Name
		)
	end
end

local function savePlayer(player)
	if not loadedProfiles[player] or savingProfiles[player] then
		return
	end

	savingProfiles[player] = true
	local runtime = Runtime
	runtime.Inventory:SettleContributor(player.UserId, runtime.DeadUserIds[player.UserId] == true)
	local xp = PlayerDataManager.GetValue(player, "PlayerXP") or 0
	local inventory = runtime.Inventory:Snapshot(player)

	local success, message = pcall(function()
		DataStore:UpdateAsync(player.UserId, function(previous)
			previous = type(previous) == "table" and previous or {}
			previous.XP = xp
			previous.EquipmentInventory = inventory
			return previous
		end)
	end)

	savingProfiles[player] = nil

	if not success then
		warn("Player data could not be saved: " .. tostring(message))
	end
end

Network:BindEvents({

	PickupItem = function(player, target)
		if Runtime.Finishing or Runtime.Ended then
			return
		end
		local ok, reason = Pickup.Pickup(player, target, Runtime.Equipment)
		if not ok then
			warn("[PickupItem] " .. tostring(reason))
		end
	end,

	DroppedTool = function(player, tool)
		if Runtime.Finishing or Runtime.Ended then
			return
		end
		local ok, reason = Pickup.Drop(player, tool, Runtime.Equipment)
		if not ok then
			warn("[DroppedTool] " .. tostring(reason))
		end
	end,

	SendPartyId = function(player, id, leader)
		if type(id) ~= "string" or #id > 100 then
			return
		end
		PlayerDataManager.SetValue(player, "CurrentPartyId", id)
		PlayerDataManager.SetValue(player, "isPartyLeader", leader == true)
		ServerDataManager.SetValue("PartyValues.PartyID", id)
		ServerDataManager.SetValue("DataLoaded", true)
	end,

	Look = function(player, neck, waist, position)
		if
			typeof(neck) == "CFrame"
			and (waist == nil or typeof(waist) == "CFrame")
			and typeof(position) == "CFrame"
		then
			Network:FireAllClients("Look", player, neck, waist, position)
		end
	end,
})

Players.PlayerAdded:Connect(addPlayer)

for _, player in ipairs(Players:GetPlayers()) do
	task.spawn(addPlayer, player)
end

Players.PlayerRemoving:Connect(function(player)
	savePlayer(player)
	loadedProfiles[player] = nil
	PlayerDataManager.CleanupPlayerValues(player)
end)

game:BindToClose(function()
	local pending = 0
	for _, player in ipairs(Players:GetPlayers()) do
		pending += 1
		task.spawn(function()
			savePlayer(player)
			pending -= 1
		end)
	end
	local deadline = os.clock() + 25
	while pending > 0 and os.clock() < deadline do
		task.wait(0.1)
	end
end)
