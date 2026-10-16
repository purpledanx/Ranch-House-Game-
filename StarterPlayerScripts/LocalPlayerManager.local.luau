-- Handles the local HUD, room display, and legacy pickup input.
local player = game.Players.LocalPlayer
local mouse = player:GetMouse()
local _character = player.Character or player.CharacterAdded:Wait()

local TeleportService = game:GetService("TeleportService")
local TweenService = game:GetService("TweenService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local Network = require(ReplicatedStorage.Modules.Util.Network)

local GhostRoom = nil

local PlayerInsideGhostRoom = false

local Mouse = player:GetMouse()

local CUSTOM_ICON = "http://www.roblox.com/asset/?id=9947313248"

local MouseSetConnection = nil

if UserInputService:GetFocusedTextBox() == nil then
	Mouse.Icon = CUSTOM_ICON
end

MouseSetConnection = UserInputService.WindowFocused:Connect(function()
	Mouse.Icon = CUSTOM_ICON
	MouseSetConnection:Disconnect()
end)

UserInputService.WindowFocusReleased:Connect(function()
	Mouse.Icon = ""
end)

if TeleportService:GetLocalPlayerTeleportData() == nil then
	Network:FireServer("SendPartyId", "D7GHK6")
else
	local TeleportData = TeleportService:GetLocalPlayerTeleportData()
	if TeleportData[2] == true then
		Network:FireServer("SendPartyId", TeleportData[1], TeleportData[2])
	end
	print(TeleportService:GetLocalPlayerTeleportData())
end

local PlayerGui = player:WaitForChild("PlayerGui")
local ToolPickupGUI = ReplicatedStorage.Assets.UIs:WaitForChild("ToolPickupGUI"):Clone()
ToolPickupGUI.Enabled = false
ToolPickupGUI.Adornee = nil
ToolPickupGUI.ResetOnSpawn = false
ToolPickupGUI.Parent = PlayerGui
local pickupTarget = nil
local pickupButtonHovered = false
local zoneNameLabel = PlayerGui:WaitForChild("HUD").Location.TextLabel
local TI = TweenInfo.new(1, Enum.EasingStyle.Linear)
local lastRoomName = nil
local roomdb = false

local function updateZoneName(newZoneName)
	if newZoneName == "Outside" then
		game:GetService("SoundService").AmbientReverb = Enum.ReverbType.Plain
	elseif newZoneName == "Truck" then
		game:GetService("SoundService").AmbientReverb = Enum.ReverbType.Hallway
	else
		game:GetService("SoundService").AmbientReverb = Enum.ReverbType.LivingRoom
	end

	zoneNameLabel.Text = "" .. newZoneName
	zoneNameLabel.TextTransparency = 1

	local tween = TweenService:Create(zoneNameLabel, TI, { TextTransparency = 0.83 })
	tween:Play()
	tween.Completed:Wait()
end

local function ToolPickupGuiClicked()
	local target = pickupTarget
	if ToolPickupGUI.Enabled and target and target:IsDescendantOf(workspace) then
		Network:FireServer("PickupItem", target)
	end
end

local function RoomTouched(roomName)
	if lastRoomName ~= roomName and not roomdb then
		roomdb = true
		if GhostRoom == roomName then
			PlayerInsideGhostRoom = true
		else
			PlayerInsideGhostRoom = false
		end
		task.spawn(function()
			updateZoneName(roomName)
		end)

		Network:FireServer("ColdBreath", lastRoomName, roomName)

		lastRoomName = roomName
		roomdb = false
	end
end

local function findFirstAncestorWithToolAttribute(instance)
	if not instance then
		return nil
	end

	local current = instance
	while current and current ~= workspace do
		if current:GetAttribute("tool") or current:GetAttribute("EquipmentId") then
			return current
		end
		current = current.Parent
	end

	return nil
end

local function InputChanged()
	if pickupButtonHovered and pickupTarget and pickupTarget:IsDescendantOf(workspace) then
		return
	end
	local tool = findFirstAncestorWithToolAttribute(mouse.Target)
	if tool and player.Character and tool:IsDescendantOf(player.Character) then
		tool = nil
	end
	local adornee = tool
		and (
			tool:FindFirstChild("Hover", true)
			or (tool:IsA("BasePart") and tool)
			or tool:FindFirstChildWhichIsA("BasePart", true)
		)
	pickupTarget = adornee
	ToolPickupGUI.Adornee = adornee
	ToolPickupGUI.Enabled = pickupTarget ~= nil
end

local function InputEnded(input, isProcessed)
	if input.KeyCode == Enum.KeyCode.E and not isProcessed then
		InputChanged()
		ToolPickupGuiClicked()
	end

	if
		not isProcessed
		and input.KeyCode == Enum.KeyCode.G
		and player.Character:FindFirstChildOfClass("Tool")
		and not player.Character:FindFirstChildOfClass("Tool"):GetAttribute("EquipmentId")
	then
		Network:FireServer("DroppedTool", player.Character:FindFirstChildOfClass("Tool"))
	end
end

UserInputService.InputEnded:Connect(InputEnded)

UserInputService.InputChanged:Connect(InputChanged)

ToolPickupGUI.TextButton.MouseEnter:Connect(function()
	pickupButtonHovered = true
end)
ToolPickupGUI.TextButton.MouseLeave:Connect(function()
	pickupButtonHovered = false
	InputChanged()
end)
ToolPickupGUI.TextButton.Activated:Connect(ToolPickupGuiClicked)

local RoomRegions = game.Workspace.House.RoomRegions

local cachedRegions = {}
for _, region in ipairs(RoomRegions:GetChildren()) do
	table.insert(cachedRegions, {
		name = region.Name,
		cframe = region.CFrame,
		halfSize = region.Size / 2,
	})
end

local torso = nil

local function refreshTorso()
	local char = player.Character
	if not char then
		return
	end
	torso = char:FindFirstChild("UpperTorso") or char:FindFirstChild("Torso")
end
refreshTorso()
player.CharacterAdded:Connect(function()
	task.wait(0.5)
	refreshTorso()
end)

task.spawn(function()
	while task.wait(0.1) do
		if torso then
			local pos = torso.Position
			for _, region in ipairs(cachedRegions) do
				local localPos = region.cframe:PointToObjectSpace(pos)
				local half = region.halfSize
				if
					localPos.X > -half.X
					and localPos.X < half.X
					and localPos.Y > -half.Y
					and localPos.Y < half.Y
					and localPos.Z > -half.Z
					and localPos.Z < half.Z
				then
					RoomTouched(region.name)
					break
				end
			end
		end
	end
end)
