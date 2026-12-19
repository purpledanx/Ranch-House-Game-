-- Builds and connects the investigation systems for one contract.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local Server = script.Parent.Parent
local Network = require(game.ReplicatedStorage.Modules.Util.Network)
local Config = require(script.Parent.Config)
local ContractRules = require(script.Parent.ContractRules)
local Definitions = require(script.Parent.GhostDefinitions)
local ToolRuntime = require(Server.EquipmentSystem.ToolRuntime)

local Runtime: { [string]: any } = {
	Started = false,
	Equipment = ToolRuntime.new({ Players = Players }),
	Connections = {},
	DeadUserIds = {},
	Guesses = {},
	Inventory = require(Server.PlayerSystem.InventoryService).new(),
}

local catalog = {}
for _, name in ipairs(Definitions.Names) do
	local definition = Definitions.All[name]
	local evidence = table.clone(definition.Evidence)
	if definition.FakeOrbs then
		table.insert(evidence, "Ghost Orbs")
	end
	table.insert(catalog, { Name = name, Evidence = evidence })
end

local function characterStatus(player: Player)
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if humanoid and humanoid.Health <= 0 then
		Runtime.DeadUserIds[player.UserId] = true
	end
	return Runtime.DeadUserIds[player.UserId] == true, humanoid and root
end

local function isAboard(root: Instance?): boolean
	if not root or not root:IsA("BasePart") then
		return false
	end
	local room = Runtime.Dependencies.Rooms:GetRoom(root.Position)
	return room ~= nil and room.Name == "TRUCK"
end

local function teamStatus(excluded: Player?): ContractRules.Team
	local team = { Present = 0, Dead = 0, Aboard = 0 }
	for _, player in ipairs(Players:GetPlayers()) do
		if player == excluded then
			continue
		end
		team.Present += 1
		local dead, root = characterStatus(player)
		if dead then
			team.Dead += 1
		elseif isAboard(root) then
			team.Aboard += 1
		end
	end
	return team
end

local function phase(): string
	if Runtime.StartError then
		return "Unavailable"
	elseif Runtime.Ended then
		return "Results"
	elseif Runtime.Finishing then
		return "Finishing"
	elseif Runtime.Started then
		return "Investigating"
	end
	return "Preparing"
end

local function journal(player: Player, notice: string?)
	local guess = Runtime.Guesses[player.UserId]
	local result = Runtime.Ended and Runtime.Result
	return {
		Phase = phase(),
		Guess = guess,
		Notice = notice,
		Outcome = result and result.Outcome or nil,
		Ghost = result and result.Ghost or nil,
	}
end

local function initialize()
	local RoomService = require(Server.WorldSystem.RoomService)
	local EvidenceService = require(Server.WorldSystem.EvidenceService)
	local InteractionService = require(Server.WorldSystem.InteractionService)
	local SanityService = require(Server.PlayerSystem.SanityService)
	local RadioService = require(Server.PlayerSystem.RadioService)
	local GhostManager = require(script.Parent.GhostManager)
	local TruckService = require(Server.WorldSystem.TruckService)
	local ServerData = require(Server.Modules.ServerDataManager)
	local physics = game:GetService("PhysicsService")

	pcall(function()
		physics:RegisterCollisionGroup("InvestigationGhost")
	end)
	pcall(function()
		physics:RegisterCollisionGroup("InvestigationDoor")
	end)
	pcall(function()
		physics:RegisterCollisionGroup("InvestigationPlayer")
	end)

	physics:CollisionGroupSetCollidable("InvestigationGhost", "InvestigationDoor", false)
	physics:CollisionGroupSetCollidable("InvestigationGhost", "InvestigationGhost", false)
	physics:CollisionGroupSetCollidable("InvestigationGhost", "InvestigationPlayer", false)

	local doors = workspace:WaitForChild("House"):WaitForChild("Doors")
	for _, part in ipairs(doors:GetDescendants()) do
		if part:IsA("BasePart") then
			part.CollisionGroup = "InvestigationDoor"
			local modifier = part:FindFirstChildOfClass("PathfindingModifier")
				or Instance.new("PathfindingModifier", part)
			modifier.PassThrough = true
		end
	end

	local deps = {
		Players = Players,
		Rooms = RoomService.new(workspace:WaitForChild("House")),
		Evidence = EvidenceService.new(),
		Models = game.ServerStorage:WaitForChild("Assets"):WaitForChild("GhostModels"),
		Animations = Server.Modules:FindFirstChild("GhostManager"),
	}

	deps.Sanity = SanityService.new(deps.Rooms)
	deps.Equipment = Runtime.Equipment
	Runtime.Equipment:Configure(deps)
	deps.Interactions =
		InteractionService.new(deps.Rooms, deps.Evidence, require(Server.Modules.DoorManager))

	Runtime.Dependencies = deps
	Runtime.Equipment = deps.Equipment
	Runtime.Radio = RadioService.new(deps)
	Runtime.Manager = GhostManager.new(deps)
	Runtime.Truck = TruckService.new(deps)

	deps.Equipment:Start()

	Runtime.Ghost = Runtime.Manager:Create()
	deps.Ghost = Runtime.Ghost
	Runtime.Equipment:Configure(deps)

	for _, room in ipairs(deps.Rooms.Regions:GetChildren()) do
		table.insert(
			Runtime.Connections,
			room:GetAttributeChangedSignal("LightsOn"):Connect(function()
				local ghost = Runtime.Ghost
				if
					ghost:IsAwake()
					and ghost:GetBehaviourName() == "Mare"
					and room:GetAttribute("LightsOn") == true
					and deps.Rooms:GetRoom(ghost:GetPosition()) == room
					and ghost.Random:NextNumber() < 0.3
				then
					deps.Rooms:SetLights(room, false)
				end
			end)
		)
	end

	local identity = Runtime.Ghost.Identity
	for index, evidence in ipairs(identity.Evidence) do
		ServerData.SetValue({ "GhostValues", "Evidence", "Evidence" .. index }, evidence)
	end
	ServerData.SetValue("GhostValues.Evidence.StartingRoom", identity.Room)

	Runtime.Ghost:Awaken()
	ServerData.SetValue("GameStarted", true)
	workspace:SetAttribute("InvestigationStarted", true)

	local function addPlayer(player)
		require(Server.Modules.PlayerDataManager).CreatePlayerValues(player)
		Runtime.Radio:AddPlayer(player)

		local function characterAdded(character)
			task.spawn(function()
				local humanoid = character:WaitForChild("Humanoid", 10)
				if
					humanoid
					and humanoid:IsA("Humanoid")
					and not Runtime.Finishing
					and not Runtime.Ended
				then
					if humanoid.Health <= 0 then
						Runtime.DeadUserIds[player.UserId] = true
					end
					table.insert(
						Runtime.Connections,
						humanoid.Died:Connect(function()
							Runtime.DeadUserIds[player.UserId] = true
						end)
					)
				end
			end)

			for _, part in ipairs(character:GetDescendants()) do
				if part:IsA("BasePart") then
					part.CollisionGroup = "InvestigationPlayer"
				end
			end

			table.insert(
				Runtime.Connections,
				character.DescendantAdded:Connect(function(part)
					if part:IsA("BasePart") then
						part.CollisionGroup = "InvestigationPlayer"
					end
				end)
			)
		end

		table.insert(Runtime.Connections, player.CharacterAdded:Connect(characterAdded))
		if player.Character then
			characterAdded(player.Character)
		end
	end

	for _, player in ipairs(Players:GetPlayers()) do
		addPlayer(player)
	end

	table.insert(Runtime.Connections, Players.PlayerAdded:Connect(addPlayer))

	table.insert(
		Runtime.Connections,
		Players.PlayerRemoving:Connect(function(player)
			Runtime.Radio:RemovePlayer(player)
			deps.Sanity.Curses[player] = nil
			if Runtime.Started and not Runtime.Finishing and not Runtime.Ended then
				characterStatus(player)
				local outcome = ContractRules.Outcome(teamStatus(player), false)
				if outcome then
					Runtime.EndRound(outcome)
				end
			end
		end)
	)

	local elapsed, slow = 0, 0
	table.insert(
		Runtime.Connections,
		RunService.Heartbeat:Connect(function(dt)
			elapsed += dt
			slow += dt

			if elapsed < Config.Tick then
				return
			end
			if not Runtime.Started or Runtime.Finishing or Runtime.Ended then
				return
			end
			local outcome = ContractRules.Outcome(teamStatus(nil), false)
			if outcome then
				Runtime.EndRound(outcome)
				return
			end

			local step = math.min(elapsed, 1)
			elapsed = 0

			Runtime.Ghost:Step(step)
			deps.Rooms:Step(step, Runtime.Ghost)
			deps.Evidence:Step()

			if Runtime.Ghost:IsAwake() then
				deps.Sanity:Step(step, Players:GetPlayers(), Config.SanityDrain)
			end

			if slow >= 1 then
				slow = 0
				Runtime.Radio:Step()

				for _, player in ipairs(Players:GetPlayers()) do
					local root = Runtime.Ghost.Perception:Root(player)
					if root and root.AssemblyLinearVelocity.Magnitude > 2 then
						Runtime.Ghost.Perception:Hear(player, "Footstep")
					end
				end

				for name, temperature in pairs(deps.Rooms.Temperatures) do
					if ServerData.GetValue({ "RoomValues", name, "Temperature" }) ~= nil then
						ServerData.SetValue({ "RoomValues", name, "Temperature" }, temperature)
						ServerData.SetValue({ "RoomValues", name, "Freezing" }, temperature < 0)
					end
				end

				local room = deps.Rooms:GetRoom(Runtime.Ghost:GetPosition())
				ServerData.SetValue("GhostValues.CurrentRoom", room and room.Name or "")
			end
		end)
	)

	return Runtime
end

function Runtime.BindNetwork()
	if Runtime.NetworkBound then
		return
	end
	Runtime.NetworkBound = true
	workspace:SetAttribute("ContractPhase", phase())
	local requestRates = {}

	Network:BindFunctions({
		ContractJournal = function(player, action, guess)
			if action == "Read" then
				return journal(player), catalog
			end
			if not Runtime.Started or Runtime.Finishing or Runtime.Ended then
				return journal(player, "The contract is not accepting changes.")
			end
			local dead, root = characterStatus(player)
			if dead or not root then
				return journal(player, "You cannot change the contract right now.")
			end
			if action == "Guess" and type(guess) == "string" and Definitions.All[guess] then
				Runtime.Guesses[player.UserId] = guess
				return journal(player)
			elseif action == "Depart" then
				if
					not isAboard(root)
					or ContractRules.Outcome(teamStatus(nil), true) ~= "Departed"
				then
					return journal(player, "Every living investigator must be in the truck.")
				end
				Runtime.EndRound("Departed")
				return journal(player)
			end
			return journal(player, "Invalid journal request.")
		end,
	})

	Network:BindEvents({

		EquipmentResult = function() end,

		TruckReadings = function() end,

		EquipmentAction = function(player, tool, action, payload)
			if Runtime.Finishing or Runtime.Ended then
				return
			end
			local ok, result = Runtime.Equipment:Handle(player, tool, action, payload)
			local id = typeof(tool) == "Instance" and tool:GetAttribute("EquipmentId") or nil
			if result ~= "RateLimited" then
				Network:FireClient(player, "EquipmentResult", id, ok, result)
			end
		end,

		VoiceActivity = function(player, level, localEnabled, radio)
			if Runtime.Started and not Runtime.Ended then
				Runtime.Radio:Report(player, level, localEnabled, radio)
			end
		end,

		GhostPhrase = function(player, intent)
			if
				not Runtime.Started
				or Runtime.Ended
				or intent ~= "Provoke"
				or os.clock() < (requestRates[player] or 0)
			then
				return
			end
			requestRates[player] = os.clock() + 2
			Runtime.Ghost:Provoke(player)
		end,

		TruckRead = function(player)
			if not Runtime.Started or Runtime.Ended or os.clock() < (requestRates[player] or 0) then
				return
			end
			requestRates[player] = os.clock() + 0.5
			local data = Runtime.Truck:Read(player)
			if data then
				Network:FireClient(player, "TruckReadings", data)
			end
		end,
	})

	table.insert(
		Runtime.Connections,
		Players.PlayerRemoving:Connect(function(player)
			requestRates[player] = nil
		end)
	)
end

function Runtime.Start()
	while Runtime.Starting do
		task.wait()
	end

	if Runtime.Started then
		return Runtime
	end

	if Runtime.StartError then
		error(Runtime.StartError)
	end

	Runtime.Starting = true
	local ok, result = pcall(initialize)
	Runtime.Starting = false

	if not ok then
		Runtime.StartError = result
		workspace:SetAttribute("ContractPhase", phase())
		error(result)
	end

	Runtime.Started = true
	workspace:SetAttribute("ContractPhase", phase())
	return Runtime
end

function Runtime.EndRound(outcome: ContractRules.Outcome)
	if not Runtime.Started or Runtime.Finishing or Runtime.Ended then
		return
	end
	Runtime.Finishing = true
	workspace:SetAttribute("ContractPhase", phase())
	local ghostName = Runtime.Ghost.Identity.Name

	for _, player in ipairs(Players:GetPlayers()) do
		characterStatus(player)
	end

	Runtime.Inventory:Settle(Runtime.DeadUserIds)
	Runtime.Manager:Destroy()
	Runtime.Truck:Destroy()
	Runtime.Equipment:Destroy()

	for _, connection in ipairs(Runtime.Connections) do
		connection:Disconnect()
	end
	table.clear(Runtime.Connections)

	Runtime.Dependencies.Ghost = nil
	Runtime.Equipment.Dependencies.Ghost = nil
	workspace:SetAttribute("InvestigationStarted", false)

	require(Server.Modules.ServerDataManager).SetValue("GameStarted", false)
	Runtime.Result = { Outcome = outcome, Ghost = ghostName }
	Runtime.Ended = true
	Runtime.Finishing = false
	workspace:SetAttribute("ContractPhase", phase())
end

Runtime.Equipment:Start()

return Runtime
