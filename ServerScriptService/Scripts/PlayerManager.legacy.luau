-- Updates player cold breath from authoritative room conditions.
local DataStoreService = game:GetService("DataStoreService")
local DataStore = DataStoreService:GetDataStore("Main")
local RunService = game:GetService("RunService")
local TeleportService = game:GetService("TeleportService")

local ServerScriptService = game.ServerScriptService
local ReplicatedStorage = game.ReplicatedStorage
local ServerStorage = game.ServerStorage

local DoorModule = require(ServerScriptService.Modules.DoorManager)

local Network = require(ReplicatedStorage.Modules.Util.Network)
local ServerDataManager = require(ServerScriptService.Modules.ServerDataManager)

local PlayerColdBreathLoops = {}

local function ColdBreath(player: Player, lastRoomName, roomName)
	local runtime = require(ServerScriptService.GhostSystem.Runtime)
	if not runtime.Started or runtime.Ended then
		return
	end
	local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
	local region = root and runtime.Dependencies.Rooms:GetRoom(root.Position)
	if not region then
		return
	end
	roomName = region.Name

	local character = player.Character or player.CharacterAdded:Wait()
	local breathPart = character:WaitForChild("Head"):WaitForChild("BreathPart")
	local freezingPath = { "RoomValues", roomName, "Freezing" }

	if PlayerColdBreathLoops[player] then
		task.cancel(PlayerColdBreathLoops[player])
		PlayerColdBreathLoops[player] = nil
	end

	if ServerDataManager.GetValue(freezingPath) then
		breathPart.Breath.Enabled = true

		PlayerColdBreathLoops[player] = task.spawn(function()
			while task.wait() and ServerDataManager.GetValue(freezingPath) do
				breathPart.Breath.Enabled = true
				task.wait(0.5)
				breathPart.Breath.Enabled = false
				task.wait(Random.new():NextInteger(200, 400) / 100)
			end

			breathPart.Breath.Enabled = false
		end)
	else
		breathPart.Breath.Enabled = false
	end
end

Network:BindEvents({
	ColdBreath = {
		MatchParams = {},
		function(player, lastRoomName, roomName)
			ColdBreath(player, lastRoomName, roomName)
		end,
	},
})
