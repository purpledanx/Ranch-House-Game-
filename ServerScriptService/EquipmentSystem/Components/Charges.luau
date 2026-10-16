-- Tracks finite equipment uses without sharing state between items.
local Charges = {}
Charges.__index = Charges

function Charges.new(capacity)
	return setmetatable({ Remaining = capacity, Used = 0 }, Charges)
end

function Charges:Consume(amount)
	amount = amount or 1
	if amount <= 0 or amount % 1 ~= 0 or self.Remaining < amount then
		return false
	end
	self.Remaining -= amount
	self.Used += amount
	return true
end
return Charges
