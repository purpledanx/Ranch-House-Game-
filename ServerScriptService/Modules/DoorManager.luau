local module = {}
local TweenService = game:GetService("TweenService")
local Debris = game:GetService("Debris")
local House = game.Workspace.House
local Doors = House.Doors
local DOOR_TWEEN = TweenInfo.new(0.7)
local HANDLE_TWEEN = TweenInfo.new(0.2)
local doorStates = {}

local function basePart(object)
	return object and object:IsA("BasePart") and object or nil
end

local function playSound(parent, opening)
	local sound = Instance.new("Sound")
	sound.SoundId = opening and "rbxassetid://14215966565" or "rbxassetid://14216042454"
	sound.Volume = 0.5
	sound.Parent = parent
	sound:Play()
	Debris:AddItem(sound, 2)
end

local function tween(part, info, target)
	local animation = TweenService:Create(part, info, {CFrame = target})
	animation:Play()
	animation.Completed:Wait()
end

local function animateHandle(handle, target)
	if not handle then return end
	local anchored = handle.part.Anchored
	handle.part.Anchored = true
	local ok, message = pcall(tween, handle.part, HANDLE_TWEEN, target)
	handle.part.Anchored = anchored
	if not ok then error(message) end
end

local function setOpen(state, opening)
	if state.busy or state.open == opening then return end
	state.busy = true
	state.prompt.Enabled = false
	local ok, message = pcall(function()
		playSound(state.prompt.Parent, opening)
		if opening then
			for _, handle in ipairs(state.handles) do
				animateHandle(handle, handle.part.CFrame * CFrame.Angles(math.rad(handle.angle), 0, 0))
			end
		end
		if state.leaves then
			local animations, targets = {}, {}
			for index, leaf in ipairs(state.leaves) do
				local target = opening and (leaf.openCFrame or leaf.origin * CFrame.Angles(0, math.rad(leaf.angle), 0)) or leaf.origin
				targets[index] = target
				animations[index] = TweenService:Create(leaf.hinge, DOOR_TWEEN, {CFrame = target})
			end
			-- Start both leaves together. They share a duration; wait once rather
			-- than subscribing late to the other tween's Completed event.
			for _, animation in ipairs(animations) do animation:Play() end
			animations[1].Completed:Wait()
			for index, leaf in ipairs(state.leaves) do leaf.hinge.CFrame = targets[index] end
		else
			tween(state.hinge, DOOR_TWEEN, opening
				and state.origin * CFrame.Angles(0, math.rad(state.openAngle), 0) or state.origin)
		end
		state.open = opening
		if not opening then
			for _, handle in ipairs(state.handles) do animateHandle(handle, handle.origin) end
		end
		if opening and state.isEntrance and not state.once then
			local events = game.ServerStorage:FindFirstChild("BindableEvents")
			local event = events and events:FindFirstChild("DoorOpen")
			if event then event:Fire() end
			state.once = true
		end
	end)
	state.busy = false
	state.prompt.ActionText = state.open and "Close" or "Open"
	state.prompt.Enabled = true
	if not ok then warn("[DoorManager] " .. state.rig:GetFullName() .. ": " .. tostring(message)) end
end

-- A rig is a container with Door plus Hinge, or Door with its own Hinge.
-- Handles are optional. Each leaf gets its own prompt and closed transform.
local function registerRig(owner, rig, states, seenHinges)
	local door = rig:FindFirstChild("Door")
	if not door then return end
	local hinge = basePart(rig:FindFirstChild("Hinge")) or basePart(door:FindFirstChild("Hinge"))
	if not hinge or seenHinges[hinge] then return end
	local anchor = door:FindFirstChild("Prompt") or door:FindFirstChild("FrontHandle") or basePart(door)
	if not anchor or not (anchor:IsA("BasePart") or anchor:IsA("Attachment")) then
		warn("[DoorManager] Missing Prompt or FrontHandle on " .. rig:GetFullName())
		return
	end
	seenHinges[hinge] = true
	local prompt = anchor:FindFirstChildOfClass("ProximityPrompt") or Instance.new("ProximityPrompt")
	prompt.RequiresLineOfSight = false
	prompt.ActionText = "Open"
	prompt.MaxActivationDistance = 4
	prompt.Parent = anchor
	local angle = rig:GetAttribute("OpenAngle") or owner:GetAttribute("OpenAngle") or 90
	if typeof(angle) ~= "number" or angle ~= angle then angle = 90 end
	local state = {
		rig = rig, hinge = hinge, origin = hinge.CFrame, prompt = prompt,
		openAngle = angle, handles = {}, open = false, busy = false,
		isEntrance = owner.Name == "D8", once = false,
	}
	local function addHandle(part, handleAngle)
		part = basePart(part)
		if part then table.insert(state.handles, {part = part, origin = part.CFrame, angle = handleAngle}) end
	end
	addHandle(rig:FindFirstChild("HandleHingeF"), -40)
	addHandle(rig:FindFirstChild("HandleHingeB"), 40)
	if #state.handles == 0 and state.isEntrance then
		local model = door:FindFirstChild("Model")
		addHandle(model and model:FindFirstChild("BackHandle"), -40)
	end
	table.insert(states, state)
	prompt.Triggered:Connect(function() setOpen(state, not state.open) end)
end

for _, owner in ipairs(Doors:GetChildren()) do
	local states, seenHinges = {}, {}
	registerRig(owner, owner, states, seenHinges)
	for _, rig in ipairs(owner:GetDescendants()) do
		if rig:IsA("Model") or rig:IsA("Folder") then registerRig(owner, rig, states, seenHinges) end
	end
	if #states > 0 then
		doorStates[owner.Name] = states
	else
		warn("[DoorManager] No supported Door/Hinge rig found under " .. owner:GetFullName())
	end
end

-- Exported closet rig: C1/{Hinge1,Hinge2,Prompt/ProximityPrompt,Model}.
-- Door panels are already welded to the hinges; keep those welds intact.
local function registerCloset(closet)
	local first = basePart(closet:FindFirstChild("Hinge1"))
	local second = basePart(closet:FindFirstChild("Hinge2"))
	local anchor = basePart(closet:FindFirstChild("Prompt")) or basePart(closet:FindFirstChild("Prox"))
	local slide = closet:FindFirstChild("Slide")
	local slideHinge = slide and basePart(slide:FindFirstChild("Hinge"))
	if not anchor or (not slideHinge and (not first or not second)) then
		warn("[DoorManager] Closet needs paired hinges or Slide.Hinge, plus Prompt/Prox: " .. closet:GetFullName())
		return
	end
	local function angle(name, default)
		local value = closet:GetAttribute(name)
		return typeof(value) == "number" and value == value and value or default
	end
	local leaves
	if slideHinge then
		local frame = basePart(closet:FindFirstChild("DoorFrame"))
		local movingCenter, fixedCenter = Vector3.zero, Vector3.zero
		local movingCount, fixedCount = 0, 0
		for _, part in ipairs(slide:GetDescendants()) do
			if basePart(part) and part ~= slideHinge then
				movingCenter = movingCenter + part.Position
				movingCount = movingCount + 1
			end
		end
		for _, part in ipairs(closet:GetChildren()) do
			if basePart(part) and part ~= anchor and part ~= frame then
				fixedCenter = fixedCenter + part.Position
				fixedCount = fixedCount + 1
			end
		end
		local offset = closet:GetAttribute("SlideOffset")
		if typeof(offset) == "Vector3" then
			-- Optional override is expressed in the hinge's local coordinates.
			offset = slideHinge.CFrame:VectorToWorldSpace(offset)
		elseif frame and movingCount > 0 and fixedCount > 0 then
			local axis = frame.Size.X > frame.Size.Z and frame.CFrame.RightVector or frame.CFrame.LookVector
			local separation = fixedCenter / fixedCount - movingCenter / movingCount
			-- Translate along the frame only, retaining the two panel tracks'
			-- existing depth offset and the hinge's original rotation and height.
			offset = axis * separation:Dot(axis)
		else
			warn("[DoorManager] Cannot infer slide travel; set SlideOffset on " .. closet:GetFullName())
			return
		end
		leaves = {{hinge = slideHinge, origin = slideHinge.CFrame, openCFrame = slideHinge.CFrame + offset}}
	else
		leaves = {
			{hinge = first, origin = first.CFrame, angle = angle("OpenAngle1", 90)},
			{hinge = second, origin = second.CFrame, angle = angle("OpenAngle2", -90)},
		}
	end
	local prompt = anchor:FindFirstChildOfClass("ProximityPrompt")
	if not prompt then
		prompt = Instance.new("ProximityPrompt")
		prompt.MaxActivationDistance = 4
	end
	prompt.Parent = anchor
	prompt.ActionText = "Open"
	prompt.Enabled = true
	prompt.RequiresLineOfSight = false
	local state = {
		rig = closet, prompt = prompt, handles = {}, open = false, busy = false,
		leaves = leaves,
	}
	-- Prefix avoids collisions between door and closet names in the public API.
	doorStates["Closets/" .. closet.Name] = {state}
	prompt.Triggered:Connect(function() setOpen(state, not state.open) end)
end

local closets = House:FindFirstChild("Closets")
if closets then
	for _, closet in ipairs(closets:GetChildren()) do registerCloset(closet) end
end

local function setDoorGroup(doorName, opening)
	local states = doorStates[doorName]
	if not states then warn("[DoorManager] Door not registered: " .. tostring(doorName)); return end
	for _, state in ipairs(states) do setOpen(state, opening) end
end

function module.OpenDoor(doorName: string)
	setDoorGroup(doorName, true)
end

function module.CloseDoor(doorName: string)
	setDoorGroup(doorName, false)
end

return module
