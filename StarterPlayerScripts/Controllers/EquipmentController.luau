--!strict

local Players = game:GetService("Players")
local UserInputService = game:GetService("UserInputService")
local RunService = game:GetService("RunService")
local Network = require(game.ReplicatedStorage.Modules.Util.Network)
local display = require(game.ReplicatedStorage.Shared.EquipmentDisplayData)
local aim = require(script.Parent.EquipmentAim)
local bind = require(script.Parent.InvestigationInput)
local lampPose = require(script.Parent.LampPose)
local EquipmentController = {}

local readers: { [string]: boolean } = {
	EMFReader = true,
	Thermometer = true,
	UVLight = true,
	VideoCamera = true,
	ParabolicMicrophone = true,
}

local function readingText(id: string, result: any): string
	if result == "On" or result == "Off" then
		return ""
	elseif type(result) == "number" then
		return (id == "EMFReader" and "EMF " or "Temperature: ") .. tostring(result)
	elseif type(result) == "string" then
		return (result:gsub("(%l)(%u)", "%1 %2"))
	elseif type(result) == "table" and result.Marks then
		return #result.Marks > 0 and "UV marks nearby" or "No UV marks nearby"
	elseif type(result) == "table" and result.Orbs ~= nil then
		return result.Orbs and "Orbs visible" or "No orbs visible"
	end
	return ""
end

local function instrument(tool: Tool, text: string, result: any)
	local kind = tool:GetAttribute("EquipmentType")
	if kind == "EMFReader" then
		local lights = tool:FindFirstChild("Notifiers")
		local level = if type(result) == "number" then result else 0
		if lights then
			for _, led in lights:GetChildren() do
				local n = tonumber(led.Name)
				if n and led:IsA("BasePart") then
					led.Material = if n <= level
						then Enum.Material.Neon
						else Enum.Material.SmoothPlastic
				end
			end
		end
	elseif kind == "Thermometer" or kind == "SpiritBox" then
		local label =
			tool:FindFirstChild(if kind == "Thermometer" then "Degree" else "Message", true)
		if label and label:IsA("TextLabel") then
			label.Text = if type(result) == "number" then tostring(result) else text
		end
	end
end

local function showMarks(marks: { { Position: Vector3 } }): Folder
	local folder = Instance.new("Folder", workspace)
	for _, mark in marks do
		local part = Instance.new("Part", folder)
		part.Shape = Enum.PartType.Ball
		part.Size = Vector3.new(0.3, 0.3, 0.3)
		part.Anchored = true
		part.CanCollide = false
		part.CanQuery = false
		part.Material = Enum.Material.Neon
		part.Color = Color3.fromRGB(145, 75, 255)
		part.Position = mark.Position
	end
	game:GetService("Debris"):AddItem(folder, 1.1)
	return folder
end

function EquipmentController.new()
	local player = Players.LocalPlayer
	local held: Tool? = nil
	local activated: RBXScriptConnection? = nil
	local stopPose: (() -> ())? = nil
	local marks: Folder? = nil
	local nextRead = 0
	local powered = false
	local interrupted = false
	local context = Instance.new("InputContext")
	context.Name = "EquipmentInput"
	context.Parent = game.ReplicatedStorage
	local gui = Instance.new("ScreenGui")
	gui.Name = "InvestigationEquipment"
	gui.ResetOnSpawn = false
	gui.Enabled = false
	gui.Parent = player:WaitForChild("PlayerGui")
	local panel = Instance.new("Frame", gui)
	panel.AnchorPoint = Vector2.new(0.5, 1)
	panel.Position = UDim2.new(0.5, 0, 1, -88)
	panel.Size = UDim2.new(1, -24, 0, 72)
	panel.BackgroundTransparency = 1
	local limit = Instance.new("UISizeConstraint", panel)
	limit.MaxSize = Vector2.new(384, 72)
	local reading = Instance.new("TextLabel", panel)
	reading.Name = "Reading"
	reading.Font = Enum.Font.GothamMedium
	reading.Size = UDim2.new(1, 0, 0, 28)
	reading.Position = UDim2.fromOffset(0, 44)
	reading.Text = ""
	reading.TextColor3 = Color3.new(1, 1, 1)
	reading.TextStrokeTransparency = 0.2
	reading.TextSize = 16
	reading.BackgroundTransparency = 1
	local questions = Instance.new("Frame", panel)
	questions.Name = "Questions"
	questions.Size = UDim2.new(1, 0, 0, 44)
	questions.BackgroundTransparency = 1
	local prompt = reading:Clone()
	prompt.Name = "CursorHint"
	prompt.Text = "Hold Left Alt to ask a question"
	prompt.Position = UDim2.fromOffset(0, 16)
	prompt.TextSize = 14
	prompt.Parent = panel

	local function send(action: string, payload: any?)
		local tool = held
		if not tool or tool.Parent ~= player.Character or player:GetAttribute("JournalOpen") then
			return
		end
		Network:FireServer("EquipmentAction", tool, action, payload)
	end

	local function button(parent: Instance, name: string): TextButton
		local item = Instance.new("TextButton")
		item.Name = name
		item.Text = name
		item.TextColor3 = Color3.new(1, 1, 1)
		item.Font = Enum.Font.GothamMedium
		item.TextSize = 14
		item.BorderSizePixel = 0
		item.BackgroundColor3 = Color3.fromRGB(37, 48, 45)
		item.Parent = parent
		return item
	end

	for index, question in { "Location", "Age", "Presence" } do
		local item = button(questions, question)
		item.Text = display.Questions[question]
		item.TextWrapped = true
		item.Size = UDim2.new(1 / 3, -4, 1, 0)
		item.Position = UDim2.fromScale((index - 1) / 3, 0)
		item.Activated:Connect(function()
			if held and held:GetAttribute("EquipmentType") == "SpiritBox" then
				send("Ask", question)
			end
		end)
	end

	local controls = Instance.new("Frame", gui)
	controls.Name = "TouchActions"
	controls.Position = UDim2.fromOffset(10, 8)
	controls.Size = UDim2.fromOffset(78, 140)
	controls.BackgroundTransparency = 1
	local stack = Instance.new("UIListLayout", controls)
	stack.Padding = UDim.new(0, 4)
	stack.SortOrder = Enum.SortOrder.LayoutOrder
	local power = button(controls, "Power")
	local place = button(controls, "Place")
	local drop = button(controls, "Drop")
	for i, item in { power, place, drop } do
		item.LayoutOrder = i
		item.Size = UDim2.fromOffset(78, 44)
	end
	bind(context, "Toggle", Enum.KeyCode.F, function()
		send("Toggle", nil)
	end, power)
	bind(context, "Place", Enum.KeyCode.R, function()
		local hit = aim(display.PlacementRange, true)
		if hit then
			send("Place", hit.Position)
		elseif held then
			reading.Text = "Aim at a nearby surface"
		end
	end, place)
	bind(context, "Drop", Enum.KeyCode.G, function()
		send("Drop", nil)
	end, drop)

	local function clearReading()
		if marks then
			marks:Destroy()
			marks = nil
		end
		reading.Text = ""
		nextRead = 0
	end

	Network:BindEvents({
		EquipmentResult = function(id: string, ok: boolean, result: any)
			local tool = held
			if
				not tool
				or tool.Parent ~= player.Character
				or tool:GetAttribute("EquipmentId") ~= id
			then
				return
			end
			local kind = tool:GetAttribute("EquipmentType")
			if result == "Cooldown" then
				if kind == "SpiritBox" then
					reading.Text = "Too soon. Try again."
				end
				return
			end
			reading.Text = readingText(kind, result)
			if ok then
				instrument(tool, reading.Text, result)
			end
			if
				type(result) == "table"
				and result.Marks
				and tool:GetAttribute("Powered")
				and not tool:GetAttribute("Interfering")
			then
				if marks then
					marks:Destroy()
				end
				marks = showMarks(result.Marks)
			end
		end,
	})

	local function release()
		if activated then
			activated:Disconnect()
			activated = nil
		end
		if stopPose then
			stopPose()
			stopPose = nil
		end
		held = nil
		clearReading()
	end

	local heartbeat = RunService.Heartbeat:Connect(function()
		local character = player.Character
		local tool = character and character:FindFirstChildOfClass("Tool")
		local humanoid = character and character:FindFirstChildOfClass("Humanoid")
		local phase = workspace:GetAttribute("ContractPhase")
		if
			not humanoid
			or humanoid.Health <= 0
			or phase == "Finishing"
			or phase == "Results"
			or (tool and not tool:GetAttribute("EquipmentId"))
		then
			tool = nil
		end
		local changed = tool ~= held
		if changed then
			release()
			held = tool
			if tool then
				activated = tool.Activated:Connect(function()
					if not player:GetAttribute("FreeMouse") then
						send("Use", nil)
					end
				end)
			end
		end
		local enabled = tool ~= nil and not player:GetAttribute("JournalOpen")
		context.Enabled = enabled
		gui.Enabled = enabled
		if not tool or not character then
			return
		end
		local kind = tool:GetAttribute("EquipmentType")
		if not stopPose and (kind == "Flashlight" or kind == "UVLight") then
			stopPose = lampPose(tool, character)
		end
		local on = tool:GetAttribute("Powered") == true
		local noise = tool:GetAttribute("Interfering") == true
		if changed or on ~= powered or interrupted ~= noise then
			powered, interrupted = on, noise
			clearReading()
			instrument(tool, "", nil)
			if on and noise then
				reading.Text = "Interference"
			end
		end
		local electronic = tool:GetAttribute("Electronic") == true
		local preferred = UserInputService.PreferredInput
		prompt.Visible = kind == "SpiritBox"
			and preferred == Enum.PreferredInput.KeyboardAndMouse
			and not player:GetAttribute("FreeMouse")
		questions.Visible = kind == "SpiritBox" and not prompt.Visible
		controls.Visible = preferred == Enum.PreferredInput.Touch
		power.Visible = electronic
		place.Visible = tool:GetAttribute("Placeable") == true
		if
			enabled
			and readers[kind]
			and (not electronic or (on and not noise))
			and os.clock() >= nextRead
		then
			nextRead = os.clock() + 1
			send("Read", nil)
		end
	end)
	return {
		Destroy = function()
			heartbeat:Disconnect()
			release()
			context:Destroy()
			gui:Destroy()
		end,
	}
end
return EquipmentController
