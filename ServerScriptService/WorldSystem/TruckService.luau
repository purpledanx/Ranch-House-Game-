-- Provides truck equipment with authorized investigation readings.
local TruckService = {}
TruckService.__index = TruckService

function TruckService.new(dependencies)
	local self = setmetatable(
		{ Dependencies = dependencies, Connections = {}, ClickTimes = {} },
		TruckService
	)
	local truck = workspace:FindFirstChild("Truck")
	local keyboard = truck and truck:FindFirstChild("TruckKeyboard")
	local group = keyboard and (keyboard:FindFirstChild("group1") or keyboard)
	local part = group and group:FindFirstChild("TouchSensor")

	if part and part:IsA("BasePart") then
		local click = part:FindFirstChildOfClass("ClickDetector")
			or Instance.new("ClickDetector", part)
		click.MaxActivationDistance = 10
		self.KeyboardPart = part
		table.insert(
			self.Connections,
			click.MouseClick:Connect(function(player)
				print("click")
				self:CycleCamera(player)
			end)
		)
	else
		warn("TruckKeyboard.group1 needs a BasePart for camera switching")
	end

	return self
end

function TruckService:CycleCamera(player)
	local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
	local humanoid = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
	if not root or not humanoid or humanoid.Health <= 0 or not self.KeyboardPart then
		return false
	end
	if (root.Position - self.KeyboardPart.Position).Magnitude > 10 then
		return false
	end
	if os.clock() < (self.ClickTimes[player] or 0) then
		return false
	end

	self.ClickTimes[player] = os.clock() + 0.25
	local data = self:Read(player)
	if not data then
		return false
	end

	local ids = {}
	for id in pairs(data.Cameras) do
		table.insert(ids, id)
	end
	table.sort(ids)
	if #ids == 0 then
		self.SelectedCamera = nil
		return false
	end

	local index = self.SelectedCamera and table.find(ids, self.SelectedCamera) or 0
	self.SelectedCamera = ids[(index or 0) % #ids + 1]

	local Network = require(game.ReplicatedStorage.Modules.Util.Network)
	for _, viewer in ipairs(self.Dependencies.Players:GetPlayers()) do
		local snapshot = self:Read(viewer)
		if snapshot then
			Network:FireClient(viewer, "TruckReadings", snapshot)
		end
	end

	return true
end

function TruckService:Read(player)
	local deps = self.Dependencies
	local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
	local room = root and deps.Rooms:GetRoom(root.Position)
	if not room or room.Name ~= "TRUCK" then
		return nil
	end
	local data = {
		Sanity = {},
		Sensors = {},
		Cameras = {},
		Activity = deps.Evidence:GetActivity(),
		Rooms = deps.Rooms:GetNames(),
	}
	for _, p in ipairs(deps.Players:GetPlayers()) do
		data.Sanity[tostring(p.UserId)] = deps.Sanity:Get(p)
	end
	for id, item in pairs(deps.Equipment.Objects) do
		if item.Power.Enabled then
			if item.Definition.Id == "SoundSensor" or item.Definition.Id == "MotionSensor" then
				data.Sensors[id] = {
					Position = item:GetPosition(),
					Reading = item.Instance:GetAttribute("Reading"),
				}
			elseif
				item.Definition.Id == "VideoCamera"
				or (item.Definition.Id == "HeadGear" and item.Definition.Tier == 1)
			then
				data.Cameras[id] = { Instance = item.Instance, Reading = item.Behavior:Read() }
			end
		end
	end
	if not self.SelectedCamera or not data.Cameras[self.SelectedCamera] then
		local ids = {}
		for id in pairs(data.Cameras) do
			table.insert(ids, id)
		end
		table.sort(ids)
		self.SelectedCamera = ids[1]
	end
	data.SelectedCamera = self.SelectedCamera
	return data
end

function TruckService:Destroy()
	for _, connection in ipairs(self.Connections) do
		connection:Disconnect()
	end
	table.clear(self.ClickTimes)
end

return TruckService
