-- Renders camera feeds on the truck computer without taking over the player's camera.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local Network = require(game.ReplicatedStorage.Modules.Util.Network)

local TruckController = {}
TruckController.__index = TruckController

local function screenPart(monitor)
	if monitor:IsA("BasePart") then
		return monitor
	end

	for _, name in ipairs({ "Screen", "Display", "MonitorScreen" }) do
		local part = monitor:FindFirstChild(name, true)
		if part and part:IsA("BasePart") then
			return part
		end
	end

	local surface = monitor:FindFirstChildWhichIsA("SurfaceGui", true)
	if surface and surface.Parent:IsA("BasePart") then
		return surface.Parent
	end

	return monitor:FindFirstChildWhichIsA("BasePart", true)
end

function TruckController.new()
	local self = setmetatable({
		Player = Players.LocalPlayer,
		Connections = {},
		Parts = {},
		NextRead = 0,
		NextSync = 0,
		NextScan = 0,
	}, TruckController)

	local truck = workspace:WaitForChild("Truck", 20)
	local monitor = truck and truck:WaitForChild("TruckMonitor", 20)
	local screen = monitor and screenPart(monitor)

	if not screen then
		warn("TruckMonitor needs a screen BasePart")
		return self
	end

	self.Screen = screen
	self.Gui = Instance.new("SurfaceGui")
	self.Gui.Name = "InvestigationMonitor"
	self.Gui.Adornee = screen
	self.Gui.CanvasSize = Vector2.new(1024, 640)
	self.Gui.LightInfluence = 0
	self.Gui.AlwaysOnTop = false

	local previous = monitor:FindFirstChildWhichIsA("SurfaceGui", true)
	if previous then
		self.PreviousGui = previous
		self.PreviousGuiEnabled = previous.Enabled
		previous.Enabled = false
	end
	local faceName = screen:GetAttribute("ScreenFace")
	self.Gui.Face = type(faceName) == "string" and Enum.NormalId[faceName]
		or previous and previous.Face
		or Enum.NormalId.Front
	self.Gui.Parent = self.Player:WaitForChild("PlayerGui")

	local viewport = Instance.new("ViewportFrame", self.Gui)
	viewport.Size = UDim2.fromScale(1, 1)
	viewport.BackgroundColor3 = Color3.fromRGB(3, 7, 6)
	viewport.Ambient = Color3.fromRGB(110, 130, 115)
	viewport.LightColor = Color3.fromRGB(170, 190, 175)
	viewport.ImageColor3 = Color3.fromRGB(160, 220, 180)
	self.Viewport = viewport
	self.World = Instance.new("WorldModel", viewport)
	self.Camera = Instance.new("Camera", viewport)
	self.Camera.FieldOfView = 70
	viewport.CurrentCamera = self.Camera

	self.Title = Instance.new("TextLabel", self.Gui)
	self.Title.Size = UDim2.new(1, 0, 0, 55)
	self.Title.BackgroundColor3 = Color3.fromRGB(10, 18, 15)
	self.Title.BackgroundTransparency = 0.2
	self.Title.TextColor3 = Color3.fromRGB(180, 255, 200)
	self.Title.TextSize = 28
	self.Title.Text = "CAMERA SYSTEM ? WAITING FOR INVESTIGATION"

	self.Footer = self.Title:Clone()
	self.Footer.Position = UDim2.new(0, 0, 1, -55)
	self.Footer.Text = "Click the keyboard to switch cameras"
	self.Footer.Parent = self.Gui

	self.Orb = Instance.new("Part", self.World)
	self.Orb.Shape = Enum.PartType.Ball
	self.Orb.Size = Vector3.new(0.07, 0.07, 0.07)
	self.Orb.Anchored = true
	self.Orb.CanCollide = false
	self.Orb.Material = Enum.Material.Neon
	self.Orb.Color = Color3.new(1, 1, 1)
	self.Orb.Transparency = 1

	Network:BindEvents({

		TruckReadings = function(data)
			self.Data = data
		end,
	})

	table.insert(
		self.Connections,
		RunService.Heartbeat:Connect(function()
			self:Step()
		end)
	)

	return self
end

function TruckController:_Scan()
	local roots = {}
	local house = workspace:FindFirstChild("House")
	local tools = workspace:FindFirstChild("Tools")

	if house then
		table.insert(roots, house)
	end
	if tools then
		table.insert(roots, tools)
	end

	for _, player in ipairs(Players:GetPlayers()) do
		if player.Character then
			table.insert(roots, player.Character)
		end
	end

	for _, model in ipairs(workspace:GetChildren()) do
		if model:IsA("Model") and model:GetAttribute("IsGhost") then
			table.insert(roots, model)
		end
	end

	for _, root in ipairs(roots) do
		for _, part in ipairs(root:GetDescendants()) do
			if part:IsA("BasePart") and not self.Parts[part] and part.Archivable then
				local clone = part:Clone()
				if clone then
					for _, child in ipairs(clone:GetChildren()) do
						if
							not child:IsA("DataModelMesh")
							and not child:IsA("Decal")
							and not child:IsA("SurfaceAppearance")
						then
							child:Destroy()
						end
					end
					clone.Anchored = true
					clone.CanCollide = false
					clone.LocalTransparencyModifier = 0
					clone.Parent = self.World
					self.Parts[part] =
						{ Clone = clone, Ghost = root:GetAttribute("IsGhost") and root or nil }
				end
			end
		end
	end
end

function TruckController:_GhostVisible(ghost)
	local state = ghost:GetAttribute("GhostState")
	if state == "Hunt" then
		return (os.clock() % 0.8) / 0.8 < (ghost:GetAttribute("VisibleFraction") or 0.5)
	end
	if ghost:GetAttribute("Manifesting") then
		return true
	end
	if state ~= "DOTS" then
		return false
	end

	local tools = workspace:FindFirstChild("Tools")
	for _, item in ipairs(tools and tools:GetChildren() or {}) do
		if
			item:GetAttribute("EquipmentType") == "DOTS"
			and item:GetAttribute("Reading") == true
		then
			local part = item:FindFirstChildWhichIsA("BasePart", true)
			if part and (part.Position - ghost:GetPivot().Position).Magnitude <= 18 then
				return true
			end
		end
	end
	return false
end

function TruckController:Step()
	if not self.Gui then
		return
	end

	local root = self.Player.Character and self.Player.Character:FindFirstChild("HumanoidRootPart")
	local nearby = root and (root.Position - self.Screen.Position).Magnitude <= 45
	self.Gui.Enabled = nearby == true

	if not nearby or not workspace:GetAttribute("InvestigationStarted") then
		return
	end

	local now = os.clock()
	if now >= self.NextRead then
		self.NextRead = now + 1
		Network:FireServer("TruckRead")
	end

	local data = self.Data
	local entry = data and data.SelectedCamera and data.Cameras[data.SelectedCamera]
	local instance = entry and entry.Instance
	local part = instance
		and (instance:FindFirstChild("Handle") or instance:FindFirstChildWhichIsA("BasePart", true))

	if not part then
		self.Title.Text = "NO ACTIVE CAMERAS"
		self.Viewport.Visible = false
		return
	end

	self.Viewport.Visible = true
	local attachment = instance:FindFirstChild("CameraAttachment", true)
	self.Camera.CFrame = attachment and attachment:IsA("Attachment") and attachment.WorldCFrame
		or part.CFrame * CFrame.new(0, 0, -0.8)
	self.Title.Text = "LIVE ? " .. instance.Name

	local interrupted = instance:GetAttribute("Interfering") == true
	self.Viewport.ImageTransparency = interrupted and (math.floor(now * 12) % 2 == 0 and 0.9 or 0.4)
		or 0
	self.Footer.Text = interrupted and "SIGNAL INTERFERENCE"
		or "Click the keyboard to switch cameras"

	if now >= self.NextScan then
		self.NextScan = now + 3
		self:_Scan()
	end

	if now >= self.NextSync then
		self.NextSync = now + 0.1
		for source, record in pairs(self.Parts) do
			if not source:IsDescendantOf(workspace) then
				record.Clone:Destroy()
				self.Parts[source] = nil
			else
				record.Clone.CFrame = source.CFrame
				record.Clone.Color = source.Color
				record.Clone.Transparency = record.Ghost
						and not self:_GhostVisible(record.Ghost)
						and 1
					or source.Transparency
			end
		end
	end

	local orbs = type(entry.Reading) == "table" and entry.Reading.Orbs == true
	self.Orb.Transparency = orbs and not interrupted and 0.15 or 1
	self.Orb.Position = self.Camera.CFrame:PointToWorldSpace(
		Vector3.new(math.sin(now * 0.3), math.cos(now * 0.2), -6)
	)
end

function TruckController:Destroy()
	for _, connection in ipairs(self.Connections) do
		connection:Disconnect()
	end
	if self.Gui then
		self.Gui:Destroy()
	end
	if self.PreviousGui and self.PreviousGui.Parent then
		self.PreviousGui.Enabled = self.PreviousGuiEnabled
	end
end

return TruckController
