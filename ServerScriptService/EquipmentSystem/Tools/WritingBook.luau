-- Server behavior for WritingBook.
local WritingBook = {}
WritingBook.__index = WritingBook

function WritingBook.new(item)
	return setmetatable({ Equipment = item }, WritingBook)
end

function WritingBook:Action(_, action)
	if action ~= "Use" then
		return false, "UnsupportedAction"
	end
	return true, self.Equipment.Written and "Written" or "Blank"
end
function WritingBook:GhostInteract(ghost)
	local item = self.Equipment
	if not item.Placed or item.Written or not ghost:HasEvidence("Ghost Writing") then
		return false
	end
	item.Written = true
	item:Publish()
	item.Dependencies.Evidence:Add("EMF", item:GetPosition(), 2, 20)
	return true
end

return WritingBook
