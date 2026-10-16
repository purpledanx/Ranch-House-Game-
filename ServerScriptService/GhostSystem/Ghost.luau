-- Owns an individual ghost and coordinates its behaviour and public actions.
local Config = require(script.Parent.Config)
local Definitions = require(script.Parent.GhostDefinitions)
local Movement = require(script.Parent.GhostMovement)
local Perception = require(script.Parent.GhostPerception)
local Hunt = require(script.Parent.GhostHunt)

local Ghost = {}
Ghost.__index = Ghost

function Ghost.new(model, identity, dependencies, random)
	local self = setmetatable({
		Model = model,
		Humanoid = model:FindFirstChildOfClass("Humanoid"),
		Identity = identity,
		Dependencies = dependencies,
		Random = random or Random.new(),
		State = "Dormant",
		Destroyed = false,
		Awake = false,
		NextDecision = 0,
		AgeStage = 0,
		AgeTime = 0,
		Aggression = 0,
		FlamesExtinguished = 0,
		TrappedUntil = 0,
		ProvokedUntil = 0,
		VoiceUntil = 0,
		Connections = {},
		Tracks = {},
	}, Ghost)
	assert(self.Humanoid and model.PrimaryPart, "Ghost model needs a Humanoid and PrimaryPart")
	self.Movement = Movement.new(model, dependencies.Rooms)
	self.Perception = Perception.new(self, dependencies.Rooms, dependencies.Players)
	self.Hunt = Hunt.new(self)
	self.CreatedAt = os.clock()
	self.NextParanormal = os.clock() + self.Random:NextNumber(80, 127)
	self.NextMimic = 0
	self.OriginalTransparency = {}
	for _, part in ipairs(model:GetDescendants()) do
		if part:IsA("BasePart") then
			self.OriginalTransparency[part] = part.Transparency
			part.Anchored = false
			part.CanCollide = part == model.PrimaryPart
			part.CollisionGroup = "InvestigationGhost"
			part.CanTouch = false
			pcall(function()
				part:SetNetworkOwner(nil)
			end)
		elseif part:IsA("Decal") or part:IsA("Texture") then
			self.OriginalTransparency[part] = part.Transparency
		end
	end
	self.Model:SetAttribute("IsGhost", true)
	self:SetState("Dormant")
	self:_SetupAnimations(dependencies.Animations)
	return self
end

function Ghost:_SetupAnimations(source)
	local animator = self.Humanoid:FindFirstChildOfClass("Animator")
		or Instance.new("Animator", self.Humanoid)
	for _, name in ipairs({ "Idle", "Walk" }) do
		local animation = (source and source:FindFirstChild(name))
			or self.Model:FindFirstChild(name, true)
		if animation and animation:IsA("Animation") then
			local ok, track = pcall(function()
				return animator:LoadAnimation(animation)
			end)
			if ok then
				track.Looped = true
				self.Tracks[name] = track
			end
		end
	end
	table.insert(
		self.Connections,
		self.Humanoid.Running:Connect(function(speed)
			for name, track in pairs(self.Tracks) do
				local active = (name == "Walk") == (speed > 0.1)
				if active and not track.IsPlaying then
					track:Play(0.15)
				elseif not active and track.IsPlaying then
					track:Stop(0.15)
				end
			end
		end)
	)
	if self.Tracks.Idle then
		self.Tracks.Idle:Play()
	end
	local sounds = {}
	for _, item in ipairs(self.Model:GetDescendants()) do
		if item:IsA("Sound") and string.find(item.Name, "Hunt") then
			table.insert(sounds, item)
		end
	end
	self.HuntSound = #sounds > 0 and sounds[self.Random:NextInteger(1, #sounds)] or nil
end

function Ghost:GetPosition()
	return self.Model:GetPivot().Position
end

function Ghost:PlaySound(name)
	local sound = self.Model:FindFirstChild(name, true)
	if sound and sound:IsA("Sound") then
		sound.RollOffMaxDistance = (
			self:GetDefinition().QuietHunt and self.Hunt.Active and 10 or 20
		) * Config.StudsPerMeter
		sound:Play()
	end
end

function Ghost:SetMorph(enabled)
	if enabled and not self.MorphVisual then
		local candidates = {}
		for _, model in ipairs(self.Dependencies.Models:GetChildren()) do
			if
				model:IsA("Model")
				and model.PrimaryPart
				and model.Name ~= self.Model:GetAttribute("TemplateName")
			then
				table.insert(candidates, model)
			end
		end
		if #candidates == 0 then
			return
		end
		local visual = candidates[self.Random:NextInteger(1, #candidates)]:Clone()
		visual.Name = "MorphVisual"
		visual:PivotTo(self.Model:GetPivot())
		self.MorphTransparency = {}
		for _, child in ipairs(visual:GetDescendants()) do
			if child:IsA("BaseScript") or child:IsA("Humanoid") or child:IsA("Sound") then
				child:Destroy()
			elseif child:IsA("BasePart") then
				self.MorphTransparency[child] = child.Transparency
				child.Anchored = false
				child.CanCollide = false
				child.CanTouch = false
				child.CanQuery = false
				child.Massless = true
				local weld = Instance.new("WeldConstraint", child)
				weld.Part0 = self.Model.PrimaryPart
				weld.Part1 = child
			end
		end
		visual.Parent = self.Model
		self.MorphVisual = visual
	end
	self.Morphed = enabled
	for part, original in pairs(self.OriginalTransparency) do
		if part.Parent then
			part.Transparency = enabled and 1 or original
		end
	end
	for part, original in pairs(self.MorphTransparency or {}) do
		if part.Parent then
			part.Transparency = enabled and original or 1
		end
	end
end

function Ghost:GetFavouriteRoom()
	return self.Identity.Room
end

function Ghost:GetBehaviourName()
	return self.MimicName or self.Identity.Name
end

function Ghost:GetDefinition()
	return Definitions.All[self:GetBehaviourName()]
end

function Ghost:IsAwake()
	return self.Awake and not self.Destroyed
end

function Ghost:HasEvidence(evidence)
	return table.find(self.Identity.Evidence, evidence) ~= nil
end

function Ghost:GetPlayersInside()
	local result = {}
	for _, player in ipairs(self.Dependencies.Players:GetPlayers()) do
		if self.Perception:Root(player) then
			table.insert(result, player)
		end
	end
	return result
end

function Ghost:PlayersInRoom()
	local room = self.Dependencies.Rooms:GetRoom(self:GetPosition())
	local count = 0
	for _, player in ipairs(self:GetPlayersInside()) do
		if self.Dependencies.Rooms:GetRoom(self.Perception:Root(player).Position) == room then
			count += 1
		end
	end
	return count
end

function Ghost:Awaken()
	if self.Awake or self.Destroyed then
		return false
	end
	self.Awake = true
	self:SetState("Idle")
	return true
end

function Ghost:SetState(state)
	if self.Morphed then
		self:SetMorph(false)
	end
	self.State = state
	self.Model:SetAttribute("GhostState", state)
	self.StateUntil = os.clock() + (state == "Event" and 6 or Config.ActionTimeout)
	self.NextDecision = os.clock() + self.Random:NextNumber(Config.IdleMin, Config.IdleMax)
	local manifest = state == "Event" or state == "Hunt" or state == "HuntGrace"
	self.Model:SetAttribute("Manifesting", manifest)
	self.Model:SetAttribute(
		"InterferenceRange",
		(self:GetDefinition().InterferenceRange or 10) * Config.StudsPerMeter
	)
	self.Model:SetAttribute("VisibleFraction", self:GetDefinition().VisibleFraction or 0.5)
	self.Model:SetAttribute("CameraOnlyDots", self:GetDefinition().CameraDots == true)
	for part, original in pairs(self.OriginalTransparency or {}) do
		if part.Parent then
			part.Transparency = (manifest or state == "DOTS") and original or 1
		end
	end
	if self.HuntSound then
		self.HuntSound.RollOffMaxDistance = (self:GetDefinition().QuietHunt and 10 or 20)
			* Config.StudsPerMeter
		self.HuntSound.Looped = true
		if state == "Hunt" then
			self.HuntSound:Play()
		else
			self.HuntSound:Stop()
		end
	end
end

function Ghost:IsAggressiveObambo()
	return self:GetBehaviourName() == "Obambo"
		and math.floor((os.clock() - self.CreatedAt) / 60) % 2 == 1
end

function Ghost:GetHuntThreshold()
	local name = self:GetBehaviourName()
	local threshold = self:GetDefinition().Threshold
	if name == "Mare" then
		threshold = self.Dependencies.Rooms:IsLit(self:GetPosition()) and 40 or 60
	end
	if name == "Yokai" and os.clock() < self.VoiceUntil then
		threshold = 80
	end
	if name == "Thaye" then
		threshold = math.max(15, 75 - self.AgeStage * 6)
	end
	if name == "Obambo" then
		threshold = self:IsAggressiveObambo() and 65 or 35
	end
	if name == "Gallu" then
		threshold = threshold + self.Aggression * 10
	end
	if name == "Dayan" or name == "Kormos" then
		for _, p in ipairs(self:GetPlayersInside()) do
			local root = self.Perception:Root(p)
			if (root.Position - self:GetPosition()).Magnitude < 15 then
				local moving = root.AssemblyLinearVelocity.Magnitude > 2
				if name == "Dayan" then
					threshold = moving and 65 or 35
				elseif root.AssemblyLinearVelocity.Magnitude > 18 then
					threshold = 70
				end
			end
		end
	end
	return threshold
end

function Ghost:GetHuntSpeed(detected, distance, seenTime)
	local name = self:GetBehaviourName()
	local base = Config.BaseSpeed * (self:GetDefinition().BaseMultiplier or 1)
	if name == "Revenant" then
		return detected and base * 1.8 or base * 0.55
	end
	if name == "Deogen" then
		return distance < 10 and base * 0.25 or base * 1.8
	end
	if name == "Hantu" then
		return base
			* math.clamp(
				1.6 - self.Dependencies.Rooms:GetTemperature(self:GetPosition()) / 30,
				0.6,
				1.7
			)
	end
	if name == "Moroi" then
		return base
			* (1.8 - self.Dependencies.Sanity:Average(self.Dependencies.Players:GetPlayers()) / 100)
	end
	if name == "Thaye" then
		return base * math.max(0.6, 1.6 - self.AgeStage * 0.1)
	end
	if name == "Deildegast" then
		return base * math.max(0.6, 1.8 - self.Dependencies.Interactions.PropsMoved * 0.03)
	end
	if name == "Obambo" then
		return base * (self:IsAggressiveObambo() and 1.4 or 0.8)
	end
	if name == "Gallu" then
		base *= 1 + self.Aggression * 0.1
	end
	if name == "Dayan" then
		base *= self:GetHuntThreshold() > 50 and 1.4 or 0.6
	end
	if name == "The Twins" then
		base *= self.FastTwin and 1.1 or 0.9
	end
	if
		name == "Jinn"
		and distance > 10
		and detected
		and self.Dependencies.Rooms.House:GetAttribute("BreakerOn") ~= false
	then
		return base * 1.5
	end
	if
		name == "Raiju" and self.Dependencies.Equipment:HasElectronicsNear(self:GetPosition(), 20)
	then
		return base * 1.5
	end
	return base * (1 + math.min(0.65, seenTime * (self:GetDefinition().Acceleration or 0.04)))
end

function Ghost:CanTarget(player)
	if self:GetDefinition().SingleTarget then
		if not self.Target or not self.Perception:Root(self.Target) then
			local players = self:GetPlayersInside()
			self.Target = #players > 0 and players[self.Random:NextInteger(1, #players)] or nil
		end
		return player == self.Target
	end
	return true
end

function Ghost:CanKill(player)
	if not self:CanTarget(player) then
		return false
	end
	local root = self.Perception:Root(player)
	if not root or not self.Perception:CanSee(player) then
		return false
	end
	if self:GetDefinition().SafeHiding then
		for _, zone in ipairs(game:GetService("CollectionService"):GetTagged("HidingSpot")) do
			if zone:IsA("BasePart") then
				local p = zone.CFrame:PointToObjectSpace(root.Position)
				if
					math.abs(p.X) <= zone.Size.X / 2
					and math.abs(p.Y) <= zone.Size.Y / 2
					and math.abs(p.Z) <= zone.Size.Z / 2
				then
					return false
				end
			end
		end
	end
	return true
end

function Ghost:RequestHunt(options)
	if self.Destroyed then
		return false, "Destroyed"
	end
	local result, reason = self.Hunt:Request(options)
	return result, reason
end

function Ghost:RequestEvent(options)
	if not self:IsAwake() then
		return false, "Dormant"
	end
	if self.Hunt.Active or self.State == "Event" then
		return false, "Busy"
	end
	if self.NextEvent and os.clock() < self.NextEvent then
		return false, "Cooldown"
	end
	self.NextEvent = os.clock() + 15
	self.Movement:Stop()
	self:SetState("Event")
	self:PlaySound(self:GetBehaviourName() == "Banshee" and "Singing" or "Event")
	self.Dependencies.Evidence:RecordActivity(7)
	self.Dependencies.Evidence:Add(
		"Sound",
		self:GetPosition(),
		self:GetBehaviourName() == "Banshee" and "Singing" or "Manifestation",
		6
	)
	self:DrainNearbySanity(5, 20)
	return true, "Started"
end

function Ghost:OnNearbyVoice(_player)
	self.VoiceUntil = os.clock() + 20
end

function Ghost:Provoke(player)
	local root = self.Perception:Root(player)
	if not self:IsAwake() or not root or (root.Position - self:GetPosition()).Magnitude > 20 then
		return false, "OutOfRange"
	end
	if self.NextProvocation and os.clock() < self.NextProvocation then
		return false, "Cooldown"
	end
	self.NextProvocation = os.clock() + 10
	self.ProvokedUntil = os.clock() + 20
	return true, "Provoked"
end

function Ghost:RespondToSpiritBox(player, question)
	if not self:IsAwake() or self.Hunt.Active or not self:HasEvidence("Spirit Box") then
		return nil
	end
	if self.Identity.AloneOnly and self:PlayersInRoom() ~= 1 then
		return nil
	end
	if self.Random:NextNumber() > (os.clock() < self.ProvokedUntil and 0.7 or 0.6) then
		return nil
	end
	if self:GetBehaviourName() == "Moroi" then
		self.Dependencies.Sanity.Curses[player] = true
	end
	if question == "Age" then
		return self.Identity.Age < 50 and "Young" or "Old"
	end
	return question == "Location" and "Here" or "Yes"
end

function Ghost:ApplyIncense()
	self.Hunt.BlockedUntil = os.clock() + (self:GetDefinition().SmudgeDuration or 90)
	self.Perception:Blind(5 * (self:GetDefinition().BlindMultiplier or 1))
	if self:GetBehaviourName() == "Yurei" then
		self.TrappedUntil = os.clock() + 90
	end
	if self:GetBehaviourName() == "Gallu" then
		self.Aggression = math.min(3, self.Aggression + 1)
	end
end

function Ghost:DrainNearbySanity(amount, range)
	for _, player in ipairs(self:GetPlayersInside()) do
		if (self.Perception:Root(player).Position - self:GetPosition()).Magnitude <= range then
			self.Dependencies.Sanity:Change(player, -amount)
		end
	end
end

function Ghost:Photograph()
	if self:GetBehaviourName() == "Phantom" and self.State == "Event" then
		self:SetState("Idle")
	end
end

function Ghost:Roam(favourite)
	local rooms = self.Dependencies.Rooms
	local name = self.Identity.Room
	if not favourite and not self:GetDefinition().ShortRoam and os.clock() > self.TrappedUntil then
		local names = rooms:GetNames()
		name = names[self.Random:NextInteger(1, #names)]
	end
	self.Movement:GoTo(rooms:RandomPoint(name, self.Random))
end

function Ghost:_Ability()
	local name = self:GetBehaviourName()
	local players = self:GetPlayersInside()
	if (name == "Wraith" or name == "Phantom" or name == "Banshee") and #players > 0 then
		local player = players[self.Random:NextInteger(1, #players)]
		if name == "Banshee" then
			self:CanTarget(player)
			player = self.Target or player
		end
		local p = self.Perception:Root(player).Position
		if name == "Wraith" then
			self.Movement:Stop()
			self.Model:PivotTo(CFrame.new(p + Vector3.new(2, 0, 0)))
		else
			self.Movement:GoTo(p)
		end
	elseif name == "Poltergeist" then
		self.Dependencies.Interactions:Interact(self, true)
	elseif name == "Demon" then
		self:RequestHunt({ Source = "DemonAbility", IgnoreSanity = true })
	elseif name == "Jinn" and self.Dependencies.Rooms.House:GetAttribute("BreakerOn") ~= false then
		self:DrainNearbySanity(20, 12)
	elseif name == "Yurei" then
		self.Dependencies.Interactions.Doors.SlamNearest(self:GetPosition(), 15)
		self:DrainNearbySanity(15, 15)
	elseif name == "The Twins" then
		self.Dependencies.Interactions:Interact(self, false)
		local names = self.Dependencies.Rooms:GetNames()
		local location = self.Dependencies.Rooms:RandomPoint(
			names[self.Random:NextInteger(1, #names)],
			self.Random
		)
		if self.Dependencies.Interactions:Interact(self, false, location) then
			self.TwinPosition = location
		end
	else
		local on = self.Dependencies.Rooms.House:GetAttribute("BreakerOn") ~= false
		if not (name == "Hantu" and not on) and not (name == "Jinn" and on) then
			self.Dependencies.Interactions:SetBreaker(not on)
		end
	end
end

function Ghost:Step(dt)
	if not self:IsAwake() then
		return
	end
	local now = os.clock()
	if not self.Dependencies.Rooms:IsInside(self:GetPosition()) then
		self.Movement:Stop()
		self.Model:PivotTo(CFrame.new(self.Dependencies.Rooms:GetSpawn(self.Identity.Room)))
	end
	if self.Identity.Name == "The Mimic" and not self.Hunt.Active and now > self.NextMimic then
		local names = Definitions.Names
		repeat
			self.MimicName = names[self.Random:NextInteger(1, #names)]
		until self.MimicName ~= "The Mimic"
		self.NextMimic = now + self.Random:NextNumber(30, 90)
	end
	if self:GetBehaviourName() == "Thaye" and self:PlayersInRoom() > 0 then
		self.AgeTime += dt
		if self.AgeTime > 60 then
			self.AgeTime = 0
			self.AgeStage = math.min(10, self.AgeStage + 1)
		end
	end
	if now >= self.NextParanormal then
		self.Dependencies.Evidence:Add(
			"Paranormal",
			self:GetPosition(),
			self:GetBehaviourName() == "Banshee" and "Wail" or "Whisper",
			5
		)
		self.NextParanormal = now
			+ self.Random:NextNumber(self:GetBehaviourName() == "Myling" and 64 or 80, 127)
	end
	if self.Hunt.Active then
		self.Hunt:Step(dt)
		if self:GetBehaviourName() == "Obake" and self.State == "Hunt" then
			if self.Morphed and now > (self.MorphUntil or 0) then
				self:SetMorph(false)
			elseif not self.Morphed and now > (self.NextMorph or 0) then
				self.NextMorph = now + self.Random:NextNumber(8, 15)
				self.MorphUntil = now + 0.35
				self:SetMorph(true)
			end
		end
		if self:GetBehaviourName() == "Hantu" then
			self.Model:SetAttribute(
				"FreezingBreath",
				self.Dependencies.Rooms.House:GetAttribute("BreakerOn") == false
			)
		end
		if self:GetBehaviourName() == "Phantom" then
			for _, player in ipairs(self:GetPlayersInside()) do
				local root = self.Perception:Root(player)
				local direction = self:GetPosition() - root.Position
				if
					direction.Magnitude < 35
					and direction.Magnitude > 0
					and root.CFrame.LookVector:Dot(direction.Unit) > 0.7
					and self.Perception:CanSee(player)
				then
					self.Dependencies.Sanity:Change(player, -dt * 0.5)
				end
			end
		end
		return
	end
	self.Humanoid.WalkSpeed = Config.BaseSpeed * 0.6
	if self.State == "Event" or self.State == "DOTS" then
		if now >= self.StateUntil then
			self:SetState("Idle")
		end
		return
	end
	if now < self.NextDecision then
		return
	end
	self.Movement:Stop()
	if self.Random:NextNumber() < 0.22 then
		local success = self:RequestHunt({ Source = "Autonomous" })
		if success then
			return
		end
	end
	local choice = self.Random:NextNumber()
	local activity = self:GetDefinition().Activity + (now < self.ProvokedUntil and 0.4 or 0)
	if self:GetBehaviourName() == "Oni" and self:PlayersInRoom() > 0 then
		activity += 0.5
	end
	if choice < 0.3 * activity then
		self:SetState("Interaction")
		if self:GetBehaviourName() ~= "Shade" or self:PlayersInRoom() == 0 then
			self.Dependencies.Interactions:Interact(self, false)
		end
	elseif
		choice < 0.42
		and self:HasEvidence("D.O.T.S")
		and (not self:GetDefinition().CameraDots or self:PlayersInRoom() == 0)
	then
		self:SetState("DOTS")
		self.StateUntil = now + 5
		self:Roam(true)
	elseif choice < 0.52 then
		self:RequestEvent({ Source = "Autonomous" })
	elseif choice < 0.62 then
		self:SetState("Ability")
		self:_Ability()
	else
		self:SetState("Roaming")
		self:Roam(choice > 0.85)
	end
	if self.State ~= "Event" and self.State ~= "DOTS" and not self.Hunt.Active then
		self.NextDecision = now + self.Random:NextNumber(Config.IdleMin, Config.IdleMax)
	end
end

function Ghost:Destroy()
	if self.Destroyed then
		return
	end
	self.Hunt:Finish()
	self.Destroyed = true
	self.Awake = false
	self.Movement:Destroy()
	for _, connection in ipairs(self.Connections) do
		connection:Disconnect()
	end
	for _, track in pairs(self.Tracks) do
		track:Stop()
		track:Destroy()
	end
	self.Model:Destroy()
end

return Ghost
