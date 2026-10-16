-- Starts the investigation once when the green entrance door opens.
local ServerStorage = game:GetService("ServerStorage")
local Runtime = require(script.Parent.GhostSystem.Runtime)
Runtime.BindNetwork()

local events = ServerStorage:FindFirstChild("BindableEvents") or Instance.new("Folder")
events.Name = "BindableEvents"
events.Parent = ServerStorage

local doorOpen = events:FindFirstChild("DoorOpen") or Instance.new("BindableEvent")
doorOpen.Name = "DoorOpen"
doorOpen.Parent = events

local starting = false
local connection

connection = doorOpen.Event:Connect(function()
	if starting or Runtime.Started then
		return
	end

	starting = true
	local success, message = pcall(Runtime.Start)

	if success then
		connection:Disconnect()
	else
		warn("Investigation startup failed: " .. tostring(message))
	end
end)

require(script.Parent.Modules.DoorManager)
