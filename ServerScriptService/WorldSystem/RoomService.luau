-- Resolves indoor rooms, lighting, temperatures, and navigation points.
local RoomService = {}
RoomService.__index = RoomService

local function contains(part, position)
	local p = part.CFrame:PointToObjectSpace(position)
	local h = part.Size / 2
	return math.abs(p.X) <= h.X and math.abs(p.Y) <= h.Y and math.abs(p.Z) <= h.Z
end

function RoomService.new(house)
	return setmetatable({
		House = house,
		Regions = house:WaitForChild("RoomRegions"),
		Spawns = house:WaitForChild("GhostSpawingPoints"),
		Temperatures = {},
	}, RoomService)
end

function RoomService:GetRoom(position)
	local best, size
	for _, region in ipairs(self.Regions:GetChildren()) do
		if region:IsA("BasePart") and contains(region, position) then
			local volume = region.Size.X * region.Size.Y * region.Size.Z
			if not size or volume < size then
				best, size = region, volume
			end
		end
	end
	return best
end

function RoomService:IsInside(position)
	local room = self:GetRoom(position)
	return room ~= nil and room.Name ~= "OUTSIDE" and room.Name ~= "TRUCK"
end

function RoomService:GetNames()
	local names = {}
	for _, spawn in ipairs(self.Spawns:GetChildren()) do
		if
			spawn:IsA("BasePart")
			and self.Regions:FindFirstChild(spawn.Name)
			and spawn.Name ~= "OUTSIDE"
			and spawn.Name ~= "TRUCK"
		then
			table.insert(names, spawn.Name)
		end
	end
	table.sort(names)
	return names
end

function RoomService:GetSpawn(name)
	local spawn = self.Spawns:FindFirstChild(name)
	assert(spawn and spawn:IsA("BasePart"), "Missing ghost spawn: " .. tostring(name))
	return spawn.Position + Vector3.new(0, 2, 0)
end

function RoomService:RandomPoint(name, random)
	local region = self.Regions:FindFirstChild(name)
	if not region or not region:IsA("BasePart") then
		return self:GetSpawn(name)
	end
	local spawn = self:GetSpawn(name)
	local p = region.CFrame:PointToWorldSpace(
		Vector3.new(
			random:NextNumber(-0.35, 0.35) * region.Size.X,
			0,
			random:NextNumber(-0.35, 0.35) * region.Size.Z
		)
	)
	return Vector3.new(p.X, spawn.Y, p.Z)
end

function RoomService:SameFloor(a, b)
	local ra, rb = self:GetRoom(a), self:GetRoom(b)
	if not ra or not rb then
		return false
	end
	local fa, fb = ra:GetAttribute("Floor"), rb:GetAttribute("Floor")
	if fa ~= nil and fb ~= nil then
		return fa == fb
	end
	return math.abs(a.Y - b.Y) < 7
end

function RoomService:IsLit(position)
	local room = self:GetRoom(position)
	if not room or self.House:GetAttribute("BreakerOn") == false then
		return false
	end
	local configured = room:GetAttribute("LightsOn")
	if configured ~= nil then
		return configured == true
	end
	for _, light in ipairs(self.House:GetDescendants()) do
		if light:IsA("Light") and light.Enabled then
			local part = light:FindFirstAncestorWhichIsA("BasePart")
			if part and self:GetRoom(part.Position) == room then
				return true
			end
		end
	end
	return false
end

function RoomService:SetLights(room, on)
	room:SetAttribute("LightsOn", on)
	for _, light in ipairs(self.House:GetDescendants()) do
		if light:IsA("Light") then
			local part = light:FindFirstAncestorWhichIsA("BasePart")
			if part and self:GetRoom(part.Position) == room then
				light.Enabled = on
			end
		end
	end
end

function RoomService:GetTemperature(position)
	local room = self:GetRoom(position)
	return room and (self.Temperatures[room.Name] or 22) or 22
end

function RoomService:Step(dt, ghost)
	for _, name in ipairs(self:GetNames()) do
		local target = 22
		if ghost and ghost:IsAwake() and ghost:GetFavouriteRoom() == name then
			target = ghost:HasEvidence("Freezing Temperatures") and -5 or 3
		end
		local current = self.Temperatures[name] or 22
		self.Temperatures[name] = current + math.clamp(target - current, -dt * 0.15, dt * 0.15)
	end
end
return RoomService
