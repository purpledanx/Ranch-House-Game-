-- Tracks sanity changes, darkness drain, and curses.
local PlayerData = require(script.Parent.Parent.Modules.PlayerDataManager)
local SanityService = {}
SanityService.__index = SanityService

function SanityService.new(rooms)
	return setmetatable({ Rooms = rooms, Curses = {} }, SanityService)
end

function SanityService:Get(player)
	return PlayerData.GetValue(player, "Sanity") or 100
end

function SanityService:Change(player, amount)
	PlayerData.CreatePlayerValues(player)
	local value = math.clamp(self:Get(player) + amount, 0, 100)
	PlayerData.SetValue(player, "Sanity", value)
	return value
end

function SanityService:Average(players)
	local sum, count = 0, 0
	for _, player in ipairs(players) do
		local char = player.Character
		local hum = char and char:FindFirstChildOfClass("Humanoid")
		if hum and hum.Health > 0 then
			sum += self:Get(player)
			count += 1
		end
	end
	return count > 0 and sum / count or 100
end

function SanityService:Step(dt, players, rate)
	for _, player in ipairs(players) do
		local char = player.Character
		local root = char and char:FindFirstChild("HumanoidRootPart")
		local hum = char and char:FindFirstChildOfClass("Humanoid")
		if root and hum and hum.Health > 0 and self.Rooms:IsInside(root.Position) then
			if self.Curses[player] or not self.Rooms:IsLit(root.Position) then
				self:Change(player, -dt * rate * (self.Curses[player] and 2 or 1))
			end
		end
	end
end
return SanityService
