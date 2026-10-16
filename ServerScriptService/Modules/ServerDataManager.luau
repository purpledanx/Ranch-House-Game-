-- Shared state for this game server. Player-specific data stays in PlayerDataManager.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
assert(RunService:IsServer(), "ServerDataManager can only be required on the server")
local Network = require(ReplicatedStorage.Modules.Util.Network)

local ServerDataManager = {}

-- Defaults imported from servervalues.rbxm.
local DEFAULT_DATA = {
	GameStarted = false,
	DataLoaded = false,
	RoomValues = {},
	GhostValues = {
		PlayerBeingHaunted = nil, -- Optional Instance; nil means no current target.
		CurrentRoom = "",
		Evidence = {
			Evidence1 = "",
			Evidence2 = "",
			Evidence3 = "",
			StartingRoom = "",
		},
	},
	PartyValues = {
		PartyLeader = nil, -- Optional Instance; assigned when a leader is known.
		NumberOfPlayers = 0,
		PartyID = "",
	},
}

for _, roomName in ipairs({
	"BEDROOM 1",
	"BEDROOM 2",
	"GARAGE",
	"MASTER BEDROOM",
	"KITCHEN",
	"GUEST ROOM",
	"TRUCK",
	"OUTSIDE",
	"LIVING ROOM",
	"DEN",
	"HALLWAY",
	"BASEMENT",
	"BATHROOM",
}) do
	DEFAULT_DATA.RoomValues[roomName] = { Temperature = 22, Freezing = false }
end

local function copy(value)
	if type(value) ~= "table" then
		return value
	end
	local result = {}
	for key, child in pairs(value) do
		result[key] = copy(child)
	end
	return result
end

local data = copy(DEFAULT_DATA)
local fieldTypes = {
	["GhostValues.PlayerBeingHaunted"] = "Instance?",
	["PartyValues.PartyLeader"] = "Instance?",
}

local function recordFieldTypes(branch, prefix)
	for key, value in pairs(branch) do
		local path = prefix == "" and key or prefix .. "." .. key
		if type(value) == "table" then
			recordFieldTypes(value, path)
		else
			fieldTypes[path] = type(value)
		end
	end
end
recordFieldTypes(DEFAULT_DATA, "")

local function getPath(path)
	if type(path) == "string" then
		path = string.split(path, ".")
	end
	assert(type(path) == "table" and #path > 0, "Expected a field path string or array")
	local result = {}
	for index, key in ipairs(path) do
		assert(
			type(key) == "string" and key ~= "" and not string.find(key, ".", 1, true),
			"Invalid field path segment"
		)
		result[index] = key
	end
	return result
end

local function read(path)
	local value = data
	for _, key in ipairs(path) do
		if type(value) ~= "table" then
			return nil
		end
		value = value[key]
	end
	return value
end

-- GetData/GetValue return copies of tables. Always write through SetValue.
function ServerDataManager.GetData()
	return copy(data)
end

function ServerDataManager.GetValue(path)
	return copy(read(getPath(path)))
end

-- Explicit public fields: never send ghost evidence/targets or room temperatures.
function ServerDataManager.GetPublicData()
	return {
		GameStarted = data.GameStarted,
		DataLoaded = data.DataLoaded,
		PartyValues = copy(data.PartyValues),
	}
end

local changed = Instance.new("BindableEvent")
ServerDataManager.Changed = changed.Event -- (pathString, newValue, oldValue)
local publicRevision = 0

-- Read-only request. Clients cannot choose a private path or write server state.
Network:BindFunctions({
	GetServerData = {
		MatchParams = {},
		function(_player)
			return ServerDataManager.GetPublicData(), publicRevision
		end,
	},
})

function ServerDataManager.SetValue(path, value)
	local keys = getPath(path)
	local pathString = table.concat(keys, ".")
	local expectedType = fieldTypes[pathString]
	assert(expectedType, "Unknown server data field: " .. pathString)
	if expectedType == "Instance?" then
		assert(
			value == nil or typeof(value) == "Instance",
			pathString .. " expects an Instance or nil"
		)
	else
		assert(type(value) == expectedType, pathString .. " expects " .. expectedType)
		if expectedType == "number" then
			assert(
				value == value and math.abs(value) < math.huge,
				pathString .. " expects a finite number"
			)
		end
	end

	local parent = data
	for index = 1, #keys - 1 do
		parent = parent[keys[index]]
	end
	local key = keys[#keys]
	local oldValue = parent[key]
	if oldValue == value then
		return false
	end
	parent[key] = value

	if keys[1] == "GameStarted" or keys[1] == "DataLoaded" or keys[1] == "PartyValues" then
		publicRevision = publicRevision + 1
		Network:FireAllClients(
			"ServerDataChanged",
			ServerDataManager.GetPublicData(),
			publicRevision
		)
	end
	changed:Fire(pathString, value, oldValue)
	return true
end

return ServerDataManager
