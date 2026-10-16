-- Read-only client mirror of public server state; no Value objects are needed.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
assert(RunService:IsClient(), "Use ServerDataManager from server scripts")
local Network = require(ReplicatedStorage.Modules.Util.Network)

local ServerDataClient = {}
local data = {}
local revision = -1
local changed = Instance.new("BindableEvent")
ServerDataClient.Changed = changed.Event -- (readOnlySnapshot, revision)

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

local function freeze(branch)
	for _, value in pairs(branch) do
		if type(value) == "table" then
			freeze(value)
		end
	end
	return table.freeze(branch)
end

local function applySnapshot(snapshot, snapshotRevision)
	-- A live update may arrive while the initial snapshot request is in flight.
	if snapshotRevision <= revision then
		return
	end
	data = freeze(snapshot)
	revision = snapshotRevision
	changed:Fire(data, revision)
end

function ServerDataClient.GetData()
	return copy(data)
end

function ServerDataClient.GetValue(path)
	if type(path) == "string" then
		path = string.split(path, ".")
	end
	assert(type(path) == "table" and #path > 0, "Expected a field path string or array")
	local value = data
	for _, key in ipairs(path) do
		if type(value) ~= "table" then
			return nil
		end
		value = value[key]
	end
	return copy(value)
end

Network:BindEvents({
	ServerDataChanged = {
		MatchParams = { "table", "number" },
		function(snapshot, snapshotRevision)
			applySnapshot(snapshot, snapshotRevision)
		end,
	},
})
applySnapshot(Network:InvokeServer("GetServerData"))

return ServerDataClient
