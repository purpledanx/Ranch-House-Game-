-- Displays ghost manifestations, hunt flicker, and equipment effects.
local RunService = game:GetService("RunService")
local Players = game:GetService("Players")
local setLights = require(game.ReplicatedStorage.Shared.EquipmentLights)
local GhostEffectsController = {}
GhostEffectsController.__index = GhostEffectsController

function GhostEffectsController.new()
	local self =
		setmetatable({ Ghosts = {}, Connections = {}, NextScan = 0 }, GhostEffectsController)
	table.insert(
		self.Connections,
		RunService.RenderStepped:Connect(function()
			self:Step()
		end)
	)
	return self
end

function GhostEffectsController:Step()
	local now = os.clock()
	if now > self.NextScan then
		self.NextScan = now + 1
		self.Ghosts = {}
		for _, model in ipairs(workspace:GetChildren()) do
			if model:IsA("Model") and model:GetAttribute("IsGhost") then
				table.insert(self.Ghosts, model)
			end
		end
	end
	local player = Players.LocalPlayer
	local char = player.Character
	local root = char and char:FindFirstChild("HumanoidRootPart")
	local tool = char and char:FindFirstChildOfClass("Tool")
	local cameraViewing = player:GetAttribute("ViewingCamera") == true
		or (
			tool
			and tool:GetAttribute("EquipmentType") == "VideoCamera"
			and tool:GetAttribute("Powered")
		)
	local heartbeat = false
	for _, model in ipairs(self.Ghosts) do
		local state = model:GetAttribute("GhostState")
		local visible = model:GetAttribute("Manifesting")
		if state == "Hunt" then
			visible = (now % 0.8) / 0.8 < (model:GetAttribute("VisibleFraction") or 0.5)
		end
		if state == "DOTS" then
			visible = false
			local folder = workspace:FindFirstChild("Tools")
			for _, item in ipairs(folder and folder:GetChildren() or {}) do
				if
					item:GetAttribute("EquipmentType") == "DOTS"
					and item:GetAttribute("Reading") == true
				then
					visible = true
					break
				end
			end
			if model:GetAttribute("CameraOnlyDots") and not cameraViewing then
				visible = false
			end
		end
		for _, part in ipairs(model:GetDescendants()) do
			if part:IsA("BasePart") then
				part.LocalTransparencyModifier = visible and 0 or 1
			end
		end
		if
			root
			and model:GetAttribute("Manifesting")
			and (root.Position - model:GetPivot().Position).Magnitude < 35
		then
			heartbeat = true
		end
	end
	player:SetAttribute("GhostHeartbeat", heartbeat)
	local disrupted = tool and tool:GetAttribute("EquipmentId") and tool:GetAttribute("Interfering")
	local flickering = disrupted and tool:GetAttribute("Powered") and tool or nil
	if self.Flickering ~= flickering then
		self:RestoreLights()
		self.Flickering = flickering
	end
	if flickering then
		local pulse = math.floor(now * 12) % 2 == 0
		if self.Pulse ~= pulse then
			self.Pulse = pulse
			setLights(flickering, pulse)
		end
	elseif tool and tool:GetAttribute("EquipmentId") and tool:GetAttribute("Lit") ~= nil then
		setLights(tool, tool:GetAttribute("Lit"))
	end
end

function GhostEffectsController:RestoreLights()
	local tool = self.Flickering
	if tool and tool.Parent then
		setLights(
			tool,
			tool:GetAttribute("Powered") == true and not tool:GetAttribute("Interfering")
		)
	end
	self.Flickering = nil
	self.Pulse = nil
end

function GhostEffectsController:Destroy()
	self:RestoreLights()
	for _, connection in ipairs(self.Connections) do
		connection:Disconnect()
	end
	for _, model in ipairs(self.Ghosts) do
		for _, part in ipairs(model:GetDescendants()) do
			if part:IsA("BasePart") then
				part.LocalTransparencyModifier = 0
			end
		end
	end
end
return GhostEffectsController
