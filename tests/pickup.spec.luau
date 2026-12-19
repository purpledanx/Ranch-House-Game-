-- Exercises real pickup/module code using a small instance tree instead of Studio.
local vectorMeta = {}
local Vector3 = {}

function Vector3.new(x, y, z)
	return setmetatable({ X = x, Y = y, Z = z }, vectorMeta)
end

vectorMeta.__sub = function(a, b)
	return Vector3.new(a.X - b.X, a.Y - b.Y, a.Z - b.Z)
end
vectorMeta.__index = function(v, key)
	if key == "Magnitude" then
		return math.sqrt(v.X * v.X + v.Y * v.Y + v.Z * v.Z)
	end
end
Vector3.zero = Vector3.new(0, 0, 0)
local frameMeta = {
	__mul = function(a)
		return a
	end,
}
local CFrame = {
	new = function()
		return setmetatable({ Position = Vector3.zero }, frameMeta)
	end,
}
local nodes = {}
local methods = {}
local nodeMeta = { __index = methods }

local function node(class, name, parent)
	local result = setmetatable({
		ClassName = class,
		Name = name,
		Parent = parent,
		Attributes = {},
		ChildAdded = signal(),
		DescendantAdded = signal(),
		DescendantRemoving = signal(),
	}, nodeMeta)
	table.insert(nodes, result)
	return result
end

function methods:IsA(class)
	return self.ClassName == class
		or class == "Instance"
		or (class == "BasePart" and self.ClassName == "Part")
		or (class == "Light" and self.ClassName == "SpotLight")
end

function methods:GetChildren()
	local result = {}
	for _, child in ipairs(nodes) do
		if child.Parent == self then
			table.insert(result, child)
		end
	end
	return result
end

function methods:GetDescendants()
	local result = {}
	for _, child in ipairs(self:GetChildren()) do
		table.insert(result, child)
		for _, descendant in ipairs(child:GetDescendants()) do
			table.insert(result, descendant)
		end
	end
	return result
end

function methods:FindFirstChild(name, recursive)
	for _, child in ipairs(recursive and self:GetDescendants() or self:GetChildren()) do
		if child.Name == name then
			return child
		end
	end
end

function methods:FindFirstChildWhichIsA(class, recursive)
	for _, child in ipairs(recursive and self:GetDescendants() or self:GetChildren()) do
		if child:IsA(class) then
			return child
		end
	end
end
methods.FindFirstChildOfClass = methods.FindFirstChildWhichIsA

function methods:GetAttribute(key)
	return self.Attributes[key]
end

function methods:SetAttribute(key, value)
	self.Attributes[key] = value
end

function methods:GetAttributeChangedSignal()
	return signal()
end

function methods:GetPropertyChangedSignal()
	return signal()
end

function methods:GetFullName()
	return self.Name
end

function methods:IsDescendantOf(parent)
	local current = self.Parent
	while current do
		if current == parent then
			return true
		end
		current = current.Parent
	end
	return false
end

function methods:Clone()
	local copy = node(self.ClassName, self.Name)
	copy.Attributes = table.clone(self.Attributes)
	copy.Position = self.Position
	copy.CFrame = self.CFrame
	copy.Anchored = self.Anchored
	copy.Enabled = self.Enabled
	for _, child in ipairs(self:GetChildren()) do
		child:Clone().Parent = copy
	end
	return copy
end

function methods:Destroy()
	self.Parent = nil
	self.Destroyed = true
end

function methods:GetPivot()
	return self.CFrame or CFrame.new()
end

function methods:PivotTo(frame)
	self.CFrame = frame
end

function methods:EquipTool(tool)
	for _, child in ipairs(self.Parent:GetChildren()) do
		if child:IsA("Tool") then
			child.Parent = self.Backpack
		end
	end
	tool.Parent = self.Parent
end

local function typeof(value)
	return getmetatable(value) == nodeMeta and "Instance" or type(value)
end

game.ServerStorage = node("ServerStorage", "ServerStorage", game)
local guid = 0
local heartbeat = signal()

function game:GetService(name)
	if name == "ServerStorage" then
		return self.ServerStorage
	end
	if name == "RunService" then
		return { Heartbeat = heartbeat }
	end
	if name == "HttpService" then
		return {
			GenerateGUID = function()
				guid += 1
				return tostring(guid)
			end,
		}
	end
end

local workspace = node("Workspace", "Workspace", game)
local drops = node("Folder", "Tools", workspace)
local truck = node("Model", "Truck", workspace)
local truckTools = node("Folder", "Tools", truck)
local templates = node("Folder", "Tools", game.ServerStorage)
local models = node("Folder", "ToolModels", game.ServerStorage)
local flashlightTemplate = node("Tool", "Flashlight", templates)
local templateHandle = node("Part", "Handle", flashlightTemplate)
templateHandle.Position = Vector3.zero
templateHandle.Anchored = true
node("SpotLight", "Light", templateHandle)
local originalScript = node("Script", "ExistingScript", flashlightTemplate)
originalScript.Enabled = true
node("LocalScript", "FlashlightClient", flashlightTemplate).Enabled = true
node("Script", "FlashlightServer", flashlightTemplate).Enabled = true
node("Beam", "Beam", templateHandle)
node("Sound", "ON", templateHandle)
node("Sound", "OFF", templateHandle)

function methods:Play()
	self.Plays = (self.Plays or 0) + 1
end

local dropTemplate = node("Model", "Flashlight", models)
node("Part", "Handle", dropTemplate).Position = Vector3.zero
local player = node("Player", "Player", game)
player.Character = node("Model", "Character", workspace)
local backpack = node("Backpack", "Backpack", player)
local humanoid = node("Humanoid", "Humanoid", player.Character)
humanoid.Health = 100
humanoid.Backpack = backpack
local root = node("Part", "HumanoidRootPart", player.Character)
root.Position = Vector3.zero
root.CFrame = CFrame.new()

local function pickupModel(name, distance)
	local model = node("Model", name or "Flashlight", truckTools)
	local part = node("Part", "Handle", model)
	part.Position = Vector3.new(distance or 2, 0, 0)
	return model, part
end

-- MODULES

local controllers = ToolRuntime.new({})
local model, clickedPart = pickupModel()
assert(controllers:Resolve(model) == nil)
local ok, reason = Pickup.Pickup(player, clickedPart, controllers)
assert(ok, reason)
assert(model.Destroyed, "Original world model must be removed")
local held = player.Character:FindFirstChildOfClass("Tool")
assert(held and held.Name == "Flashlight" and held ~= flashlightTemplate)
assert(held:FindFirstChild("ExistingScript").Enabled, "Pickup must preserve the template scripts")
assert(not held:FindFirstChild("Handle").Anchored)
assert(
	not Pickup.Pickup(player, clickedPart, controllers),
	"Repeated clicks must not duplicate tools"
)
assert(controllers:Handle(player, held, "Use"))
assert(held:GetAttribute("Powered") == true)
assert(
	held:FindFirstChild("Light", true).Enabled == true,
	"Flashlight module must operate its light"
)

for _, name in { "FlashlightClient", "FlashlightServer" } do
	assert(not held:FindFirstChild(name).Enabled, "Legacy switches must not run on pickup")
	assert(flashlightTemplate:FindFirstChild(name).Enabled, "Do not modify stored scripts")
end
local lamp = controllers:Resolve(held)
local click = held:FindFirstChild("ON", true)
local beam = held:FindFirstChild("Beam", true)
assert(beam.Enabled and click.Plays == 1)
assert(not controllers:Handle(player, held, "Toggle"), "F and click share a cooldown")
lamp:Publish()
assert(click.Plays == 1 and not held:FindFirstChild("OFF", true).Plays)
lamp.Power.Interfering = true
lamp:Publish()
assert(not beam.Enabled and not held:FindFirstChild("Light", true).Enabled)
assert(held:GetAttribute("Powered") and click.Plays == 1)
lamp.Power.Interfering = false
lamp:Publish()
assert(beam.Enabled and click.Plays == 1)

ok, reason = Pickup.Drop(player, held, controllers)
assert(ok, reason)
assert(held.Destroyed)
local dropped = drops:FindFirstChild("Flashlight")
assert(dropped and controllers:Resolve(dropped).Power.Enabled, "Drop must preserve module state")
assert(Pickup.Pickup(player, dropped, controllers))
held = player.Character:FindFirstChildOfClass("Tool")
assert(held:GetAttribute("Powered"), "Repickup must preserve power and controller state")

assert(not held:FindFirstChild("ON", true).Plays, "Repickup is not a switch action")
lamp.NextUse = 0
assert(controllers:Handle(player, held, "Toggle"))
assert(
	not held:FindFirstChild("Beam", true).Enabled and held:FindFirstChild("OFF", true).Plays == 1
)

local function register(name)
	local item = pickupModel(name)
	return controllers:Register(item)
end
local reader = register("EMF")
assert(reader:Action(player, "Read"))
assert(reader:Action(player, "Toggle"), "Passive polling must not block a switch")
assert(not reader:Action(player, "Read"), "Read must still be rate limited")
reader.NextRead = 0
local readOK, level = reader:Action(player, "Read")
assert(readOK and level == 1, "The next poll must see the new power state")
assert(not reader:Action(player, "Toggle"), "A read must not shorten the manual cooldown")
local box = register("Spirit Box")
assert(not box:Action(player, "Ask", "Invalid"))
assert(box:Action(player, "Use") and box.Power.Enabled, "A rejected question must not block power")
assert(not box:Action(player, "Toggle"), "Spirit Box click and F operate the same switch")
local book = register("OpenedBook")
assert(not book:Action(player, "Toggle"))
local bookOK, writing = book:Action(player, "Use")
assert(bookOK and writing == "Blank", "An unsupported switch must not block checking the book")
local camera = register("Orbs")
assert(camera:Action(player, "Toggle"))
local cameraOK, reading = camera:Action(player, "Read")
assert(
	cameraOK and reading.Orbs == false,
	"Camera should read without giving false evidence before D8"
)
print(
	"PASS flashlight feedback, cooldown separation, rejected actions, Spirit Box and truck aliases"
)

local far = pickupModel("Flashlight", 30)
assert(not Pickup.Pickup(player, far, controllers) and not far.Destroyed)
local missing = pickupModel("MissingTool")
assert(not Pickup.Pickup(player, missing, controllers) and not missing.Destroyed)
local other = node("Player", "Other", game)
other.Character = node("Model", "OtherCharacter", workspace)
node("Humanoid", "Humanoid", other.Character).Health = 100
assert(not Pickup.Drop(other, held, controllers), "Other players cannot drop this tool")
assert(not controllers:Handle(other, held, "Use"), "Other players cannot use this module")
for _ = 1, 3 do
	node("Tool", "OtherItem", backpack)
end
local full = pickupModel()
local accepted, failure = Pickup.Pickup(player, full, controllers)
assert(not accepted and failure == "InventoryFull" and not full.Destroyed)
assert(
	not Pickup.Pickup(player, flashlightTemplate, controllers),
	"ServerStorage is not a pickup target"
)

for id, definition in pairs(definitions) do
	if type(definition) == "table" then
		assert(
			toolModules[id] and type(toolModules[id].new) == "function",
			id .. " needs a server module"
		)
	end
end
print(
	"PASS unregistered pickup, module activation, drop/repickup state, range, capacity, ownership, and all tool modules"
)
