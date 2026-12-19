-- Owns one equipment instance and its reusable components.
local Charges = require(script.Parent.Components.Charges)
local Power = require(script.Parent.Components.Power)
local setLights = require(game.ReplicatedStorage.Shared.EquipmentLights)
local Equipment = {}
Equipment.__index = Equipment

function Equipment.new(instance, definition, dependencies, contributor)
	local self = setmetatable({
		Instance = instance,
		Definition = definition,
		Dependencies = dependencies,
		ContributorUserId = contributor or 0,
		Holder = nil,
		Placed = false,
		NextUse = 0,
		NextRead = 0,
		Destroyed = false,
		Power = Power.new(),
		Charges = definition.Charges and Charges.new(definition.Charges) or nil,
	}, Equipment)
	local class = require(script.Parent.Tools[definition.Id])
	self.Behavior = class.new(self)
	return self
end

function Equipment:GetPosition()
	if self.Instance:IsA("BasePart") then
		return self.Instance.Position
	end
	if self.Instance:IsA("Model") then
		return self.Instance:GetPivot().Position
	end
	local part = self.Instance:FindFirstChild("Handle")
		or self.Instance:FindFirstChildWhichIsA("BasePart", true)
	return part and part.Position or Vector3.zero
end

function Equipment:Attach(instance)
	self.Instance = instance
	self:Publish()
end

function Equipment:Publish()
	local item = self.Instance
	item:SetAttribute("EquipmentId", self.Id)
	item:SetAttribute("EquipmentType", self.Definition.Id)
	item:SetAttribute("Tier", self.Definition.Tier)
	item:SetAttribute("Electronic", self.Definition.Electronic == true)
	item:SetAttribute("Placeable", self.Definition.Placeable == true)
	if self.Definition.Id == "UVLight" then
		item:SetAttribute("UVRange", self.Definition.Range)
	end
	item:SetAttribute("Powered", self.Power.Enabled)
	if self.Definition.Electronic then
		local working = self.Power:IsWorking()
		if self.LightInstance ~= item or self.LightOutput ~= working then
			setLights(item, working)
			self.LightInstance = item
			self.LightOutput = working
		end
	end
	item:SetAttribute("Interfering", self.Power.Interfering)
	item:SetAttribute("Placed", self.Placed)
	item:SetAttribute("Written", self.Written == true)
	if self.Written then
		for _, visual in ipairs(item:GetDescendants()) do
			if visual:IsA("Decal") and string.match(visual.Name, "^W%d$") then
				visual.Transparency = visual.Name == "W1" and 0 or 1
			elseif visual:IsA("TextLabel") and self.Definition.Id == "WritingBook" then
				visual.Text = "LEAVE THIS HOUSE"
			end
		end
	end
	item:SetAttribute("Charges", self.Charges and self.Charges.Remaining or -1)
end

function Equipment:TogglePower()
	if not self.Definition.Electronic then
		return false, "NoPowerSwitch"
	end
	local on = self.Power:Toggle()
	local handle = self.Instance:FindFirstChild("Handle")
	local sound = handle and handle:FindFirstChild(on and "ON" or "OFF")
	if sound and sound:IsA("Sound") then
		sound:Play()
	end
	return true, on and "On" or "Off"
end

function Equipment:Action(player, action, payload)
	if self.Destroyed then
		return false, "Destroyed"
	end
	local now = os.clock()
	local reading = action == "Read"
	if now < (reading and self.NextRead or self.NextUse) then
		return false, "Cooldown"
	end
	local ok, result
	if action == "Toggle" then
		ok, result = self:TogglePower()
	else
		ok, result = self.Behavior:Action(player, action, payload)
	end
	if ok then
		if reading then
			self.NextRead = now + 0.4
		else
			self.NextUse = now + self.Definition.Cooldown
		end
		self:Publish()
	end
	return ok, result
end

function Equipment:Step(dt)
	local ghost = self.Dependencies.Ghost
	self.Power.Interfering = self.Definition.Electronic == true
		and ghost ~= nil
		and ghost.Model:GetAttribute("Manifesting") == true
		and (ghost:GetPosition() - self:GetPosition()).Magnitude
			<= (ghost.Model:GetAttribute("InterferenceRange") or 35)
	if self.Behavior.Step then
		self.Behavior:Step(dt)
	end
	self:Publish()
end

function Equipment:Destroy()
	if self.Destroyed then
		return
	end
	self.Destroyed = true
	if self.Behavior.Destroy then
		self.Behavior:Destroy()
	end
end
return Equipment
