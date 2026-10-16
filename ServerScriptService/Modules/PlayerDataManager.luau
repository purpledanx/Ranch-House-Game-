local PlayerDataManager = {}

-- All player data is stored here as plain Lua tables, not Instances.
-- Structure per player:
-- {
--   Inventory = {},
--   PlayerXP = 0,
--   isPartyLeader = false,
--   BeingHunted = false,
--   isHiding = false,
--   CurrentPartyId = "",
--   Sanity = 100,
-- }
local playerData = {}

local DEFAULT_DATA = {
	Inventory = {},
	PlayerXP = 0,
	isPartyLeader = false,
	BeingHunted = false,
	isHiding = false,
	CurrentPartyId = "",
	Sanity = 100,
}

--- Creates a data table for the given player.
--- @param player Player
function PlayerDataManager.CreatePlayerValues(player: Player)
	if playerData[player] then
		return
	end

	local data = table.clone(DEFAULT_DATA)
	data.Inventory = {}
	playerData[player] = data
end

--- Removes the data table for a player (call on PlayerRemoving).
--- @param player Player
function PlayerDataManager.CleanupPlayerValues(player: Player)
	playerData[player] = nil
end

--- Returns the full data table for a player.
--- @param player Player
--- @return table?
function PlayerDataManager.GetData(player: Player)
	return playerData[player]
end

--- Gets a specific value from a player's data.
--- @param player Player
--- @param key string
--- @return any
function PlayerDataManager.GetValue(player: Player, key: string)
	local data = playerData[player]
	if data then
		return data[key]
	end
	return nil
end

--- Sets a specific value on a player's data.
--- @param player Player
--- @param key string
--- @param value any
function PlayerDataManager.SetValue(player: Player, key: string, value)
	local data = playerData[player]
	if data then
		data[key] = value
	end
end

return PlayerDataManager
