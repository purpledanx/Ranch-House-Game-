-- Runs hunt eligibility, grace periods, pursuit, and recovery.
local Config = require(script.Parent.Config)
local HuntRules = require(script.Parent.HuntRules)

local GhostHunt = {}
GhostHunt.__index = GhostHunt

function GhostHunt.new(ghost)
	return setmetatable({
		Ghost = ghost,
		Active = false,
		BlockedUntil = 0,
		CooldownUntil = 0,
		LastPosition = nil,
		SeenTime = 0,
	}, GhostHunt)
end

function GhostHunt:Request(options)
	options = options or {}
	local ghost = self.Ghost

	local allowed, reason = HuntRules.Check({
		Awake = ghost:IsAwake(),
		Busy = self.Active or ghost.State == "Event",
		PlayerCount = #ghost:GetPlayersInside(),
		Now = os.clock(),
		BlockedUntil = self.BlockedUntil,
		CooldownUntil = self.CooldownUntil,
		SameRoomForbidden = ghost:GetBehaviourName() == "Shade" and ghost:PlayersInRoom() > 0,
		Sanity = ghost.Dependencies.Sanity:Average(ghost.Dependencies.Players:GetPlayers()),
		Threshold = ghost:GetHuntThreshold(),
	}, options)

	if not allowed then
		return false, reason
	end

	local twinOrigin
	if ghost:GetBehaviourName() == "The Twins" then
		ghost.FastTwin = ghost.TwinPosition ~= nil and ghost.Random:NextNumber() < 0.5
		twinOrigin = ghost.FastTwin and ghost.TwinPosition or nil
	end
	if not options.BypassProtection and ghost.Dependencies.Equipment then
		if
			ghost.Dependencies.Equipment:TryPreventHunt(ghost, options.Cursed == true, twinOrigin)
		then
			self.CooldownUntil = os.clock() + 5
			return false, "Protected"
		end
	end

	self.Active = true
	self.LastPosition = nil
	ghost.Perception.Heard = nil
	self.SeenTime = 0
	ghost.Movement:Stop()
	if twinOrigin then
		ghost.Model:PivotTo(CFrame.new(twinOrigin))
	end

	local grace = options.Cursed and 1 or Config.HuntGrace
	if ghost:GetBehaviourName() == "Aswang" and ghost.Random:NextNumber() < 0.15 then
		grace = 0
	end

	self.GraceUntil = os.clock() + grace
	self.EndAt = self.GraceUntil + Config.HuntDuration * (ghost:IsAggressiveObambo() and 0.7 or 1)

	ghost:SetState("HuntGrace")
	ghost.Dependencies.Interactions:SetHuntLocked(true)
	ghost.Dependencies.Evidence:RecordActivity(10)

	return true, "Started"
end

function GhostHunt:Step(dt)
	if not self.Active then
		return
	end

	local ghost = self.Ghost

	if os.clock() >= self.EndAt or #ghost:GetPlayersInside() == 0 then
		self:Finish()
		return
	end

	if os.clock() < self.GraceUntil then
		return
	end

	if ghost.State ~= "Hunt" then
		ghost:SetState("Hunt")
	end
	if ghost.Humanoid.MoveDirection.Magnitude > 0.1 and os.clock() > (self.NextFootstep or 0) then
		self.NextFootstep = os.clock() + 0.5
		ghost:PlaySound("Footstep")
		ghost.Dependencies.Evidence:Add("Sound", ghost:GetPosition(), "Footsteps", 0.6)
	end

	local player, position, visible = ghost.Perception:Detect()

	if position then
		self.LastPosition = position
		self.MemoryUntil = os.clock() + Config.SoundMemory
		if visible then
			self.SeenTime += dt
		else
			self.SeenTime = 0
		end
	else
		self.SeenTime = 0
	end

	if not position and os.clock() > (self.MemoryUntil or 0) then
		self.LastPosition = nil
	end

	local distance = position and (position - ghost:GetPosition()).Magnitude or math.huge
	ghost.Humanoid.WalkSpeed = ghost:GetHuntSpeed(player ~= nil, distance, self.SeenTime)

	if self.LastPosition then
		ghost.Movement:GoTo(self.LastPosition)
		if (self.LastPosition - ghost:GetPosition()).Magnitude < 3 and not position then
			self.LastPosition = nil
		end
	else
		if not self.SearchAt or os.clock() > self.SearchAt then
			self.SearchAt = os.clock() + 3
			ghost:Roam(false)
		end
	end

	if player and visible and distance <= Config.KillRange and ghost:CanKill(player) then
		local hum = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
		if hum then
			hum.Health = 0
		end
	end
end

function GhostHunt:Finish()
	if not self.Active then
		return
	end

	self.Active = false
	self.CooldownUntil = os.clock() + Config.HuntCooldown
	self.Ghost.Perception.Heard = nil
	self.Ghost.Movement:Stop()
	self.Ghost.Dependencies.Interactions:SetHuntLocked(false)
	self.Ghost.Aggression = math.max(0, self.Ghost.Aggression - 1)
	self.Ghost:SetState("Idle")
end

return GhostHunt
