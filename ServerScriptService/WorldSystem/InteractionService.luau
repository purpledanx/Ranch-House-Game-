-- Performs ghost interactions and leaves matching evidence.
local CollectionService = game:GetService("CollectionService")
local InteractionService = {}
InteractionService.__index = InteractionService

function InteractionService.new(rooms, evidence, doors)
	return setmetatable(
		{ Rooms = rooms, Evidence = evidence, Doors = doors, PropsMoved = 0 },
		InteractionService
	)
end

function InteractionService:SetHuntLocked(locked)
	self.Doors.SetHuntLocked(locked)
end

function InteractionService:SetBreaker(on)
	self.Rooms.House:SetAttribute("BreakerOn", on)
	for _, light in ipairs(CollectionService:GetTagged("GhostLight")) do
		if light:IsA("Light") then
			light.Enabled = on and light:GetAttribute("SwitchedOn") ~= false
		end
	end
end

function InteractionService:Interact(ghost, multiple, remotePosition)
	local position = remotePosition or ghost:GetPosition()
	local candidates = {}
	for _, item in ipairs(CollectionService:GetTagged("GhostInteractable")) do
		local part = item:IsA("BasePart") and item or item:IsA("Model") and item.PrimaryPart
		if part and (part.Position - position).Magnitude <= 12 then
			table.insert(candidates, { Item = item, Part = part })
		end
	end
	if not remotePosition and ghost.Dependencies.Equipment:TryGhostInteraction(ghost) then
		return true
	end
	local interacted = false
	for i = 1, math.min(multiple and 5 or 1, #candidates) do
		local entry = table.remove(candidates, ghost.Random:NextInteger(1, #candidates))
		local item, part = entry.Item, entry.Part
		local kind = item:GetAttribute("InteractionKind") or "Throw"
		if kind == "Light" then
			local room = self.Rooms:GetRoom(part.Position)
			local on = room and room:GetAttribute("LightsOn") ~= true
			if ghost:GetBehaviourName() == "Mare" then
				on = false
			end
			if room then
				self.Rooms:SetLights(room, on)
			end
			for _, light in ipairs(item:GetDescendants()) do
				if light:IsA("Light") then
					light.Enabled = on
				end
			end
		else
			part.Anchored = false
			pcall(function()
				part:SetNetworkOwner(nil)
			end)
			part:ApplyImpulse(
				Vector3.new(ghost.Random:NextNumber(-1, 1), 0.5, ghost.Random:NextNumber(-1, 1))
					* part.AssemblyMass
					* (multiple and 30 or 12)
			)
			self.PropsMoved += 1
		end
		self:LeaveEvidence(ghost, part.Position, kind, part)
		interacted = true
	end
	if not interacted and not multiple then
		local door, panel = self.Doors.InteractNearest(position, 12)
		if door then
			self:LeaveEvidence(ghost, door, "Door", panel)
			interacted = true
		end
	end
	if interacted and multiple then
		ghost:DrainNearbySanity(10, 12)
	end
	return interacted
end

function InteractionService:LeaveEvidence(ghost, position, kind, surface)
	local level = ghost:HasEvidence("EMF Level 5") and ghost.Random:NextNumber() < 0.3 and 5
		or (kind == "Throw" and 3 or 2)
	self.Evidence:Add("EMF", position, level, 20)
	self.Evidence:RecordActivity(level)
	self.Evidence:Add("Sound", position, "Interaction", 3)
	ghost:PlaySound("Interaction")
	if (kind == "Door" or kind == "Light") and ghost:HasEvidence("Ultraviolet") then
		local obake = ghost:GetBehaviourName() == "Obake"
		if not obake or ghost.Random:NextNumber() > 0.25 then
			self.Evidence:Add(
				"UV",
				position,
				obake and ghost.Random:NextNumber() < 0.2 and "SixFingers" or "Fingerprint",
				obake and 40 or 90,
				surface
			)
		end
	end
end
return InteractionService
