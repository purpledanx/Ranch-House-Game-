-- Handles equipment input and readings on the client.
local Players = game:GetService("Players")
local UserInputService = game:GetService("UserInputService")
local RunService = game:GetService("RunService")
local Network = require(game.ReplicatedStorage.Modules.Util.Network)
local EquipmentController = {}
EquipmentController.__index = EquipmentController

function EquipmentController.new(voice)
	local self = setmetatable({
		Player = Players.LocalPlayer,
		Voice = voice,
		Connections = {},
		LastTool = nil,
		NextRead = 0,
	}, EquipmentController)
	self.Mouse = self.Player:GetMouse()
	table.insert(
		self.Connections,
		UserInputService.InputBegan:Connect(function(input, processed)
			if processed then
				return
			end
			if input.KeyCode == Enum.KeyCode.F then
				self:Send("Toggle")
			elseif input.KeyCode == Enum.KeyCode.R then
				self:Send("Place", self.Mouse.Hit.Position)
			elseif input.KeyCode == Enum.KeyCode.G then
				self:Send("Drop")
			end
		end)
	)
	Network:BindEvents({

		EquipmentResult = function(id, ok, result)
			if self.LastTool and self.LastTool:GetAttribute("EquipmentId") == id then
				self.LastResult = { Success = ok, Reading = result }
				if type(result) == "table" and result.Marks then
					self:ShowMarks(result.Marks)
				end
			end
		end,
	})
	table.insert(
		self.Connections,
		RunService.Heartbeat:Connect(function()
			local tool = self.Player.Character
				and self.Player.Character:FindFirstChildOfClass("Tool")
			if tool and not tool:GetAttribute("EquipmentId") then
				tool = nil
			end
			if tool ~= self.LastTool then
				if self.Activated then
					self.Activated:Disconnect()
				end
				self.LastTool = tool
				if tool then
					self.Activated = tool.Activated:Connect(function()
						self:Send("Use")
					end)
				end
			end
			if tool then
				local id = tool:GetAttribute("EquipmentType")
				if
					os.clock() > self.NextRead
					and (
						id == "EMFReader"
						or id == "Thermometer"
						or id == "UVLight"
						or id == "VideoCamera"
						or id == "ParabolicMicrophone"
					)
				then
					self.NextRead = os.clock() + 1
					self:Send("Read")
				end
			end
		end)
	)
	return self
end

function EquipmentController:Send(action, payload)
	if self.LastTool then
		Network:FireServer("EquipmentAction", self.LastTool, action, payload)
	end
end

function EquipmentController:ShowMarks(marks)
	if self.Marks then
		self.Marks:Destroy()
	end
	self.Marks = Instance.new("Folder", workspace)
	for _, mark in ipairs(marks) do
		local part = Instance.new("Part", self.Marks)
		part.Shape = Enum.PartType.Ball
		part.Size = Vector3.new(0.3, 0.3, 0.3)
		part.Anchored = true
		part.CanCollide = false
		part.CanQuery = false
		part.Material = Enum.Material.Neon
		part.Color = Color3.fromRGB(145, 75, 255)
		part.Position = mark.Position
	end
	game:GetService("Debris"):AddItem(self.Marks, 1.1)
end

function EquipmentController:Destroy()
	for _, connection in ipairs(self.Connections) do
		connection:Disconnect()
	end
	if self.Activated then
		self.Activated:Disconnect()
	end
	if self.Marks then
		self.Marks:Destroy()
	end
end
return EquipmentController
