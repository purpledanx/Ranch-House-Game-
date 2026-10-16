-- Handles microphone modes, voice routing, radio input, and spoken questions.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local ContextActionService = game:GetService("ContextActionService")
local UserInputService = game:GetService("UserInputService")
local Network = require(game.ReplicatedStorage.Modules.Util.Network)
local VoiceController = {}
VoiceController.__index = VoiceController

local function wire(source, target, parent)
	local w = Instance.new("Wire")
	w.SourceInstance = source
	w.TargetInstance = target
	w.Parent = parent
	return w
end

function VoiceController.new()
	local self = setmetatable({
		Player = Players.LocalPlayer,
		Mode = "PushToTalk",
		Held = false,
		Toggled = false,
		Radio = false,
		Accumulator = 0,
		LoudFor = 0,
		QuietFor = 0,
		Speaking = false,
		Connections = {},
		Routes = {},
	}, VoiceController)
	self.Folder = Instance.new("Folder", game:GetService("SoundService"))
	self.Folder.Name = "InvestigationVoice"
	self.Output = Instance.new("AudioDeviceOutput", self.Folder)
	self.Output.Player = self.Player

	local function input(_name, state)
		if UserInputService:GetFocusedTextBox() then
			return Enum.ContextActionResult.Pass
		end
		if state == Enum.UserInputState.Begin then
			self.Held = true
			if self.Mode == "Toggle" then
				self.Toggled = not self.Toggled
			end
		elseif state == Enum.UserInputState.End or state == Enum.UserInputState.Cancel then
			self.Held = false
		end
		return Enum.ContextActionResult.Sink
	end
	ContextActionService:BindAction("InvestigationLocalVoice", input, true, Enum.KeyCode.V)
	ContextActionService:SetTitle("InvestigationLocalVoice", "Talk")
	ContextActionService:BindAction("InvestigationRadio", function(_, state)
		self.Radio = state == Enum.UserInputState.Begin
		return Enum.ContextActionResult.Sink
	end, true, Enum.KeyCode.B)
	ContextActionService:SetTitle("InvestigationRadio", "Radio")
	table.insert(
		self.Connections,
		UserInputService.WindowFocusReleased:Connect(function()
			self.Held = false
			self.Radio = false
			self.Toggled = false
		end)
	)
	table.insert(
		self.Connections,
		RunService.Heartbeat:Connect(function(dt)
			self:Step(dt)
		end)
	)
	return self
end

function VoiceController:SetMode(mode)
	if mode ~= "PushToTalk" and mode ~= "Toggle" and mode ~= "VoiceActivation" then
		return
	end
	self.Mode = mode
	self.Held = false
	self.Toggled = false
end

function VoiceController:_Attach(input)
	if self.Input == input then
		return
	end
	if self.MicFolder then
		self.MicFolder:Destroy()
	end
	self.Input = input
	self.MicFolder = Instance.new("Folder", self.Folder)
	self.Analyzer = Instance.new("AudioAnalyzer", self.MicFolder)
	self.Analyzer.SpectrumEnabled = false
	wire(input, self.Analyzer, self.MicFolder)

	local ok, recognizer = pcall(Instance.new, "AudioSpeechToText")
	if ok then
		self.Recognizer = recognizer
		recognizer.Enabled = false
		recognizer.Parent = self.MicFolder
		wire(input, recognizer, self.MicFolder)
		if self.SpeechConnection then
			self.SpeechConnection:Disconnect()
		end
		self.SpeechConnection = recognizer:GetPropertyChangedSignal("Text"):Connect(function()
			local text = string.lower(recognizer.Text):gsub("[%p]", "")
			local intent
			if string.find(text, "where are you", 1, true) then
				intent = "Location"
			elseif string.find(text, "how old", 1, true) then
				intent = "Age"
			elseif
				string.find(text, "are you here", 1, true)
				or string.find(text, "are you friendly", 1, true)
			then
				intent = "Presence"
			end
			local tool = self.Player.Character
				and self.Player.Character:FindFirstChildOfClass("Tool")
			if intent and tool and tool:GetAttribute("EquipmentType") == "SpiritBox" then
				Network:FireServer("EquipmentAction", tool, "Ask", intent)
			elseif
				string.find(text, "give us a sign", 1, true)
				or string.find(text, "show yourself", 1, true)
			then
				Network:FireServer("GhostPhrase", "Provoke")
			end
		end)
	end
end

function VoiceController:ListenForQuestion()
	self.QuestionUntil = os.clock() + 8
end

local function roomAt(position)
	local house = workspace:FindFirstChild("House")
	local regions = house and house:FindFirstChild("RoomRegions")
	local best, volume
	for _, room in ipairs(regions and regions:GetChildren() or {}) do
		if room:IsA("BasePart") then
			local p = room.CFrame:PointToObjectSpace(position)
			local h = room.Size / 2
			if math.abs(p.X) <= h.X and math.abs(p.Y) <= h.Y and math.abs(p.Z) <= h.Z then
				local v = room.Size.X * room.Size.Y * room.Size.Z
				if not volume or v < volume then
					best, volume = room, v
				end
			end
		end
	end
	return best
end

function VoiceController:_Route(player)
	local input = player:FindFirstChildOfClass("AudioDeviceInput")
	local head = player.Character and player.Character:FindFirstChild("Head")
	local route = self.Routes[player]
	if route and (route.Input ~= input or route.Head ~= head) then
		route.Folder:Destroy()
		route.Emitter:Destroy()
		self.Routes[player] = nil
		route = nil
	end
	if route or not input or not head then
		return route
	end
	local folder = Instance.new("Folder", self.Folder)
	local localFader = Instance.new("AudioFader", folder)
	local equalizer = Instance.new("AudioEqualizer", folder)
	local emitter = Instance.new("AudioEmitter", head)
	emitter:SetDistanceAttenuation({ [0] = 1, [15] = 0.8, [35] = 0.4, [70] = 0 })
	wire(input, localFader, folder)
	wire(localFader, equalizer, folder)
	wire(equalizer, emitter, folder)
	local radioFader = Instance.new("AudioFader", folder)
	local radioEQ = Instance.new("AudioEqualizer", folder)
	radioEQ.LowGain = -20
	radioEQ.HighGain = -15
	wire(input, radioFader, folder)
	wire(radioFader, radioEQ, folder)
	wire(radioEQ, self.Output, folder)
	route = {
		Folder = folder,
		Emitter = emitter,
		Input = input,
		Head = head,
		Local = localFader,
		Radio = radioFader,
		EQ = equalizer,
	}
	self.Routes[player] = route
	return route
end

function VoiceController:Step(dt)
	self.Accumulator += dt
	if self.Accumulator < 0.2 then
		return
	end
	local elapsed = self.Accumulator
	self.Accumulator = 0
	local input = self.Player:FindFirstChildOfClass("AudioDeviceInput")
	if input then
		self:_Attach(input)
	end
	local enabled = self.Mode == "VoiceActivation"
		or (self.Mode == "Toggle" and self.Toggled)
		or (self.Mode == "PushToTalk" and self.Held)
	if input then
		input.Muted = not (enabled or self.Radio)
	end
	local level = input
			and input.Active
			and not input.Muted
			and self.Analyzer
			and self.Analyzer.RmsLevel
		or 0
	if level > 0.015 then
		self.LoudFor += elapsed
		self.QuietFor = 0
	else
		self.QuietFor += elapsed
		self.LoudFor = 0
	end
	if self.LoudFor >= 0.2 then
		self.Speaking = true
	elseif self.QuietFor >= 0.35 then
		self.Speaking = false
	end
	self.Player:SetAttribute("MicrophoneActivity", self.Speaking)
	if self.Recognizer then
		self.Recognizer.Enabled = input ~= nil
			and (enabled or self.Radio)
			and os.clock() < (self.QuestionUntil or 0)
	end
	if workspace:GetAttribute("InvestigationStarted") then
		Network:FireServer(
			"VoiceActivity",
			self.Speaking and math.clamp(level, 0.015, 1) or 0,
			enabled,
			self.Radio
		)
	end
	local char = self.Player.Character
	local root = char and char:FindFirstChild("HumanoidRootPart")
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	for _, player in ipairs(Players:GetPlayers()) do
		if player ~= self.Player then
			local route = self:_Route(player)
			if route then
				local otherHum = player.Character
					and player.Character:FindFirstChildOfClass("Humanoid")
				local allowed = hum and otherHum and (hum.Health <= 0 or otherHum.Health > 0)
				local transmitting = player:GetAttribute("RadioTransmitting") == true
				route.Radio.Volume = allowed
						and transmitting
						and not workspace:GetAttribute("RadioJammed")
						and 1
					or 0
				route.Local.Volume = allowed
						and not transmitting
						and player:GetAttribute("LocalVoiceEnabled") == true
						and 1
					or 0
				local a = root and roomAt(root.Position)
				local b = roomAt(route.Head.Position)
				local muffled = a
					and b
					and (
						(a.Name == "OUTSIDE") ~= (b.Name == "OUTSIDE")
						or math.abs(root.Position.Y - route.Head.Position.Y) > 7
					)
				route.EQ.HighGain = muffled and -20 or 0
			end
		end
	end
	for player, route in pairs(self.Routes) do
		if not player.Parent then
			route.Folder:Destroy()
			route.Emitter:Destroy()
			self.Routes[player] = nil
		end
	end
end

function VoiceController:Destroy()
	for _, connection in ipairs(self.Connections) do
		connection:Disconnect()
	end
	if self.SpeechConnection then
		self.SpeechConnection:Disconnect()
	end
	for _, route in pairs(self.Routes) do
		route.Emitter:Destroy()
	end
	ContextActionService:UnbindAction("InvestigationLocalVoice")
	ContextActionService:UnbindAction("InvestigationRadio")
	if workspace:GetAttribute("InvestigationStarted") then
		Network:FireServer("VoiceActivity", 0, false, false)
	end
	self.Folder:Destroy()
end
return VoiceController
