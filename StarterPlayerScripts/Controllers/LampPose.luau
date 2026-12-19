--!strict

local RunService = game:GetService("RunService")

local function load(animator: Animator, tool: Tool, name: string, looped: boolean): AnimationTrack?
	local clip = tool:FindFirstChild(name, true)
	if not clip or not clip:IsA("Animation") then
		return nil
	end
	local track = animator:LoadAnimation(clip)
	track.Looped = looped
	track.Priority = if looped
		then Enum.AnimationPriority.Action
		else Enum.AnimationPriority.Action2
	return track
end

return function(tool: Tool, character: Model): (() -> ())?
	local animator = character:FindFirstChildWhichIsA("Animator", true)
	if not animator or not character:IsDescendantOf(workspace) then
		return nil
	end
	local raised = load(animator, tool, "flashlight idel ", true)
	local lowered = load(animator, tool, "flashlight idel close", true)
	local open = load(animator, tool, "flashlight open", false)
	local close = load(animator, tool, "flashlight close", false)
	local shoulder = character:FindFirstChild("RightShoulder", true)
	local powered = tool:GetAttribute("Powered") == true

	local function pose(transition: boolean)
		local idle = if powered then raised else lowered
		local move = if powered then open else close
		for _, track in { raised, lowered, open, close } do
			if track == idle or (transition and track == move) then
				track:Play()
			else
				track:Stop()
			end
		end
	end

	pose(false)
	local changed = tool:GetAttributeChangedSignal("Powered"):Connect(function()
		powered = tool:GetAttribute("Powered") == true
		pose(true)
	end)
	local aim = RunService.PreSimulation:Connect(function()
		local camera = workspace.CurrentCamera
		if
			not powered
			or not camera
			or not shoulder
			or (open and open.IsPlaying)
			or animator.EvaluationThrottled
		then
			return
		end
		local pitch = math.clamp(math.asin(camera.CFrame.LookVector.Y), math.rad(-40), math.rad(40))
		if shoulder:IsA("AnimationConstraint") or shoulder:IsA("Motor6D") then
			-- The original raised idle can be a single frame. Keep the beam aimed even then.
			shoulder.Transform = CFrame.Angles(math.pi / 2 + pitch, 0, 0)
		end
	end)
	return function()
		changed:Disconnect()
		aim:Disconnect()
		for _, track in { raised, lowered, open, close } do
			track:Stop(0)
			track:Destroy()
		end
	end
end
