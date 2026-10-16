-- Detects players through sight and temporary sound memories.
local Config = require(script.Parent.Config)

local GhostPerception = {}
GhostPerception.__index = GhostPerception

function GhostPerception.new(ghost, rooms, players)
	return setmetatable(
		{ Ghost = ghost, Rooms = rooms, Players = players, Heard = nil, BlindUntil = 0 },
		GhostPerception
	)
end

function GhostPerception:Root(player)
	local char = player.Character
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	local root = char and char:FindFirstChild("HumanoidRootPart")
	if root and hum and hum.Health > 0 and self.Rooms:IsInside(root.Position) then
		return root
	end
	return nil
end

function GhostPerception:CanSee(player)
	local root = self:Root(player)
	if not root or os.clock() < self.BlindUntil then
		return false
	end
	local from = self.Ghost:GetPosition()
	if
		(root.Position - from).Magnitude
		> Config.SightRange * (self.Ghost:GetDefinition().SightMultiplier or 1)
	then
		return false
	end
	local params = RaycastParams.new()
	params.FilterDescendantsInstances = { self.Ghost.Model, self.Rooms.Regions, self.Rooms.Spawns }
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.RespectCanCollide = true
	local hit = workspace:Raycast(from, root.Position - from, params)
	return not hit or hit.Instance:IsDescendantOf(player.Character)
end

function GhostPerception:Hear(player, kind)
	local root = self:Root(player)
	if not root or os.clock() < self.BlindUntil then
		return false
	end
	local from = self.Ghost:GetPosition()
	local name = self.Ghost:GetBehaviourName()
	local range = (name == "Yokai" and Config.YokaiVoiceRange or Config.VoiceRange)
		* Config.StudsPerMeter
	if kind == "Footstep" then
		range = name == "Kormos" and 60 or 0
	end
	if
		(root.Position - from).Magnitude > range or not self.Rooms:SameFloor(from, root.Position)
	then
		return false
	end

	self.Heard = {
		Player = player,
		Position = root.Position,
		Expires = os.clock() + Config.SoundMemory,
	}
	if kind == "Voice" then
		self.Ghost:OnNearbyVoice(player)
	end
	return true
end

function GhostPerception:Detect()
	if os.clock() < self.BlindUntil then
		return nil
	end
	local nearest, distance
	for _, player in ipairs(self.Players:GetPlayers()) do
		local root = self:Root(player)
		if
			root
			and self.Ghost:CanTarget(player)
			and (self.Ghost:GetDefinition().Omniscient or self:CanSee(player))
		then
			local d = (root.Position - self.Ghost:GetPosition()).Magnitude
			if not distance or d < distance then
				nearest, distance = player, d
			end
		end
	end
	if nearest then
		return nearest, self:Root(nearest).Position, true
	end
	local heard = self.Heard
	if
		heard
		and heard.Expires > os.clock()
		and self:Root(heard.Player)
		and self.Ghost:CanTarget(heard.Player)
	then
		return heard.Player, heard.Position, false
	end
	return nil
end

function GhostPerception:Blind(seconds)
	self.BlindUntil = math.max(self.BlindUntil, os.clock() + seconds)
	self.Heard = nil
end

return GhostPerception
