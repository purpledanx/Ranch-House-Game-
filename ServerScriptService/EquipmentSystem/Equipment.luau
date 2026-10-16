-- Owns one equipment instance and its reusable components.
local Charges = require(script.Parent.Components.Charges)
local Power = require(script.Parent.Components.Power)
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
	item:SetAttribute("Powered", self.Power.Enabled)
	if self.Definition.Electronic then
		for _, light in ipairs(item:GetDescendants()) do
			if light:IsA("Light") or light:IsA("Beam") then
				light.Enabled = self.Power:IsWorking()
			end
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

function Equipment:Action(player, action, payload)
	if self.Destroyed then
		return false, "Destroyed"
	end
	if os.clock() < self.NextUse then
		return false, "Cooldown"
	end
	self.NextUse = os.clock() + (action == "Read" and 0.4 or self.Definition.Cooldown)
	if action == "Toggle" then
		if not self.Definition.Electronic then
			return false, "NoPowerSwitch"
		end
		self.Power:Toggle()
		self:Publish()
		return true, self.Power.Enabled and "On" or "Off"
	end
	local ok, result = self.Behavior:Action(player, action, payload)
	self:Publish()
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
