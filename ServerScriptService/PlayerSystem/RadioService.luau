-- Validates voice reports and controls radio and death permissions.
local VoiceChatService = game:GetService("VoiceChatService")
local Config = require(script.Parent.Parent.GhostSystem.Config)
local RadioService = {}
RadioService.__index = RadioService

function RadioService.new(dependencies)
	return setmetatable(
		{ Dependencies = dependencies, Reports = {}, Inputs = {}, Connections = {} },
		RadioService
	)
end

function RadioService:AddPlayer(player)
	task.spawn(function()
		local ok, eligible = pcall(function()
			return VoiceChatService:IsVoiceEnabledForUserIdAsync(player.UserId)
		end)
		if not ok or not eligible or not player.Parent then
			return
		end
		local input = player:FindFirstChildOfClass("AudioDeviceInput")
			or Instance.new("AudioDeviceInput")
		input.Name = "InvestigationMicrophone"
		input.Player = player
		input.Parent = player
		self.Inputs[player] = input
	end)
end

function RadioService:Report(player, level, localEnabled, radioEnabled)
	if
		type(level) ~= "number"
		or level ~= level
		or level < 0
		or level > 1
		or type(localEnabled) ~= "boolean"
		or type(radioEnabled) ~= "boolean"
	then
		return
	end
	local now = os.clock()
	local previous = self.Reports[player]
	if previous and now - previous.Time < Config.VoiceReportInterval * 0.8 then
		return
	end
	local char = player.Character
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	local alive = hum ~= nil and hum.Health > 0
	local ghost = self.Dependencies.Ghost
	radioEnabled = radioEnabled and alive and ghost ~= nil and ghost:IsAwake()
	self.Reports[player] = { Time = now, Level = level, Local = localEnabled, Radio = radioEnabled }
	player:SetAttribute("RadioTransmitting", radioEnabled)
	player:SetAttribute("LocalVoiceEnabled", localEnabled)
	if alive and ghost then
		if radioEnabled then
			ghost.Perception:Hear(player, "Radio")
		elseif localEnabled and level >= 0.015 and self.Inputs[player] then
			ghost.Perception:Hear(player, "Voice")
		end
	end
end

function RadioService:Step()
	local now = os.clock()
	local players = self.Dependencies.Players:GetPlayers()
	local ghost = self.Dependencies.Ghost
	local jammed = false
	for _, player in ipairs(players) do
		local report = self.Reports[player]
		if report and now - report.Time > 0.7 then
			self.Reports[player] = nil
			player:SetAttribute("RadioTransmitting", false)
			player:SetAttribute("LocalVoiceEnabled", false)
		end
		if report and report.Radio and ghost and ghost.Hunt.Active then
			local root = ghost.Perception:Root(player)
			if
				root
				and (root.Position - ghost:GetPosition()).Magnitude
					< Config.VoiceRange * Config.StudsPerMeter
			then
				jammed = true
			end
		end
		local input = self.Inputs[player]
		if input then
			local hum = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
			local dead = not hum or hum.Health <= 0
			local allowed = {}
			for _, listener in ipairs(players) do
				local lh = listener.Character
					and listener.Character:FindFirstChildOfClass("Humanoid")
				if not dead or (lh and lh.Health <= 0) then
					table.insert(allowed, listener.UserId)
				end
			end
			input.AccessType = Enum.AccessModifierType.Allow
			input:SetUserIdAccessList(allowed)
		end
	end
	workspace:SetAttribute("RadioJammed", jammed)
end

function RadioService:RemovePlayer(player)
	self.Reports[player] = nil
	self.Inputs[player] = nil
end
return RadioService
