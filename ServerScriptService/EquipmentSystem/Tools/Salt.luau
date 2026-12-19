-- Server behavior for Salt.
local Salt = {}
Salt.__index = Salt

function Salt.new(item)
	return setmetatable({ Equipment = item, Piles = {} }, Salt)
end

function Salt:Action()
	return false, "PlaceToUse"
end

function Salt:Place(_, frame)
	local item = self.Equipment
	if not item.Charges:Consume() then
		return false, "Empty"
	end
	local pile = Instance.new("Part")
	pile.Name = "SaltPile"
	pile.Size = Vector3.new(2, 0.1, 2)
	pile.Anchored = true
	pile.CanCollide = false
	pile.Color = Color3.fromRGB(235, 235, 225)
	pile.CFrame = frame
	pile.Parent = workspace
	table.insert(self.Piles, { Part = pile, Used = false })
	item:Publish()
	return true, "SaltPlaced"
end

function Salt:Step()
	local deps = self.Equipment.Dependencies
	local ghost = deps.Ghost
	if not ghost or not ghost:IsAwake() or ghost:GetDefinition().NoSalt then
		return
	end
	for _, pile in ipairs(self.Piles) do
		if
			pile.Part.Parent
			and not pile.Used
			and (pile.Part.Position - ghost:GetPosition()).Magnitude < 4
		then
			pile.Used = true
			pile.Part:SetAttribute("Disturbed", true)
			pile.Part.Color = Color3.fromRGB(160, 160, 150)
			deps.Evidence:Add("Sound", pile.Part.Position, "Footsteps", 5)
			if ghost:HasEvidence("Ultraviolet") then
				deps.Evidence:Add("UV", pile.Part.Position, "Footprint", 30, pile.Part)
			end
		end
	end
end

function Salt:Destroy()
	for _, pile in ipairs(self.Piles) do
		pile.Part:Destroy()
	end
end
return Salt
