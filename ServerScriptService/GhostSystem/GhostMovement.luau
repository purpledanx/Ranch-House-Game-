-- Moves a ghost along indoor paths and cancels obsolete movement.
local PathfindingService = game:GetService("PathfindingService")

local GhostMovement = {}
GhostMovement.__index = GhostMovement

function GhostMovement.new(model, rooms)
	local self = setmetatable({
		Model = model,
		Humanoid = model:FindFirstChildOfClass("Humanoid"),
		Rooms = rooms,
		Generation = 0,
		NextCompute = 0,
		Destination = nil,
		Busy = false,
		Waypoints = {},
		Index = 0,
	}, GhostMovement)
	self.Connection = self.Humanoid.MoveToFinished:Connect(function(reached)
		if reached then
			self.Index += 1
			self:_Advance()
		else
			self.Waypoints = {}
		end
	end)
	return self
end

function GhostMovement:_Advance()
	local waypoint = self.Waypoints[self.Index]
	if waypoint then
		self.Humanoid:MoveTo(waypoint.Position)
	end
end

function GhostMovement:GoTo(position)
	if
		self.Destroyed
		or not self.Rooms:IsInside(position)
		or self.Busy
		or os.clock() < self.NextCompute
	then
		return false
	end
	if
		self.Destination
		and (position - self.Destination).Magnitude < 3
		and self.Waypoints[self.Index]
	then
		return true
	end
	self.Destination = position
	self.NextCompute = os.clock() + 0.7
	self.Busy = true
	local generation = self.Generation
	task.spawn(function()
		local path = PathfindingService:CreatePath({
			AgentRadius = 2,
			AgentHeight = 6,
			AgentCanJump = false,
			AgentCanClimb = false,
			WaypointSpacing = 3,
		})
		local ok = pcall(function()
			path:ComputeAsync(self.Model:GetPivot().Position, position)
		end)
		if self.Destroyed or generation ~= self.Generation then
			path:Destroy()
			self.Busy = false
			return
		end
		self.Busy = false
		if ok and path.Status == Enum.PathStatus.Success then
			local points = path:GetWaypoints()

			for _, point in ipairs(points) do
				if not self.Rooms:IsInside(point.Position + Vector3.new(0, 2, 0)) then
					path:Destroy()
					return
				end
			end
			self.Waypoints = points
			self.Index = math.min(2, #points)
			self:_Advance()
		end
		path:Destroy()
	end)
	return true
end

function GhostMovement:Stop()
	self.Generation += 1
	self.Waypoints = {}
	self.Destination = nil
	self.Humanoid:MoveTo(self.Model:GetPivot().Position)
end

function GhostMovement:Destroy()
	self:Stop()
	self.Destroyed = true
	self.Connection:Disconnect()
end

return GhostMovement
