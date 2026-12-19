--!strict

local Players = game:GetService("Players")
local input = game:GetService("UserInputService")
local Network = require(game.ReplicatedStorage.Modules.Util.Network)
local bind = require(script.Parent.InvestigationInput)

type Candidate = { Name: string, Evidence: { string } }
type Snapshot = { Phase: string, Guess: string?, Notice: string?, Outcome: string?, Ghost: string? }

local JournalController = {}
local ink = Color3.fromRGB(32, 43, 40)
local paper = Color3.fromRGB(244, 243, 233)
local leaf = Color3.fromRGB(229, 230, 219)
local accent = Color3.fromRGB(22, 87, 73)
local marked = Color3.fromRGB(200, 222, 207)
local muted = Color3.fromRGB(83, 93, 87)

local function frame(parent: Instance, name: string, color: Color3): Frame
	local item = Instance.new("Frame")
	item.Name = name
	item.BorderSizePixel = 0
	item.BackgroundColor3 = color
	item.Size = UDim2.fromScale(1, 1)
	item.Parent = parent
	return item
end

local function label(parent: Instance, name: string, text: string, size: number): TextLabel
	local item = Instance.new("TextLabel")
	item.Name = name
	item.Text = text
	item.TextSize = size
	item.Font = Enum.Font.BuilderSansMedium
	item.TextColor3 = ink
	item.TextXAlignment = Enum.TextXAlignment.Left
	item.BackgroundTransparency = 1
	item.Size = UDim2.fromScale(1, 1)
	item.Parent = parent
	return item
end

local function button(parent: Instance, name: string, text: string): TextButton
	local item = Instance.new("TextButton")
	item.Name = name
	item.Text = text
	item.TextSize = 16
	item.Font = Enum.Font.BuilderSansMedium
	item.TextColor3 = ink
	item.BorderSizePixel = 0
	item.BackgroundColor3 = paper
	item.Parent = parent
	return item
end

local function page(parent: Frame, name: string, color: Color3)
	local sheet = frame(parent, name, color)
	local title = label(sheet, "Heading", name, 22)
	title.Font = Enum.Font.Garamond
	title.Position = UDim2.fromOffset(14, 0)
	local list = Instance.new("ScrollingFrame", sheet)
	list.Name = "Entries"
	list.BackgroundTransparency = 1
	list.BorderSizePixel = 0
	list.ScrollBarThickness = 4
	list.ScrollBarImageColor3 = muted
	list.ScrollingDirection = Enum.ScrollingDirection.Y
	list.CanvasSize = UDim2.fromOffset(0, 0)
	local grid = Instance.new("UIGridLayout", list)
	grid.SortOrder = Enum.SortOrder.LayoutOrder
	grid.CellPadding = UDim2.fromOffset(2, 1)
	grid:GetPropertyChangedSignal("AbsoluteContentSize"):Connect(function()
		list.CanvasSize = UDim2.fromOffset(0, grid.AbsoluteContentSize.Y)
	end)
	return sheet, title, list, grid
end

function JournalController.new()
	local player = Players.LocalPlayer
	local gui = Instance.new("ScreenGui")
	gui.Name = "InvestigationJournal"
	gui.ResetOnSpawn = false
	gui.DisplayOrder = 10
	gui.ScreenInsets = Enum.ScreenInsets.CoreUISafeInsets
	gui.Parent = player:WaitForChild("PlayerGui")

	local toggle = button(gui, "Open", "Journal")
	toggle.AnchorPoint = Vector2.new(1, 0)
	toggle.Position = UDim2.new(1, -10, 0, 8)
	toggle.Size = UDim2.fromOffset(108, 44)
	toggle.BackgroundColor3 = ink
	toggle.TextColor3 = paper
	local shade = frame(gui, "Backdrop", Color3.new(0, 0, 0))
	shade.BackgroundTransparency = 0.28
	shade.Visible = false
	shade.Active = true
	local panel = frame(shade, "Notebook", ink)
	panel.AnchorPoint = Vector2.new(0.5, 0.5)
	panel.Position = UDim2.fromScale(0.5, 0.5)
	panel.Size = UDim2.new(1, -24, 1, -12)
	local limit = Instance.new("UISizeConstraint", panel)
	limit.MaxSize = Vector2.new(980, 604)
	local title = label(panel, "Title", "Ranch House", 25)
	title.Font = Enum.Font.Garamond
	title.TextColor3 = paper
	title.Position = UDim2.fromOffset(16, 0)
	local status = label(panel, "Status", "Loading contract...", 14)
	status.TextColor3 = paper
	status.TextWrapped = true
	local close = button(panel, "Close", "Close")
	close.BackgroundColor3 = ink
	close.TextColor3 = paper
	close.Modal = true
	close.AnchorPoint = Vector2.new(1, 0)
	close.Position = UDim2.fromScale(1, 0)

	local spread = frame(panel, "Pages", leaf)
	local left, evidence, cluesList, clueGrid = page(spread, "Evidence", leaf)
	local right, suspects, namesList, nameGrid = page(spread, "Suspects", paper)
	local clear = button(left, "Clear", "Clear")
	clear.BackgroundColor3 = leaf
	clear.TextColor3 = accent
	clear.AnchorPoint = Vector2.new(1, 0)
	clear.Position = UDim2.new(1, -6, 0, 0)
	clear.Visible = false
	local remaining = label(right, "Remaining", "", 15)
	remaining.TextXAlignment = Enum.TextXAlignment.Right
	remaining.TextColor3 = muted
	local empty =
		label(right, "NoMatches", "No matching ghosts. Check the evidence or clear your marks.", 16)
	empty.TextWrapped = true
	empty.Visible = false
	local footer = frame(panel, "Decision", ink)
	footer.AnchorPoint = Vector2.new(0, 1)
	footer.Position = UDim2.fromScale(0, 1)
	local guessLabel = label(footer, "MyGuess", "", 16)
	guessLabel.Position = UDim2.fromOffset(16, 0)
	guessLabel.TextColor3 = paper
	guessLabel.TextWrapped = true
	local depart = button(footer, "Depart", "Depart from truck")
	depart.Visible = false
	local results = frame(panel, "Results", paper)
	results.Visible = false
	local identity = label(results, "Ghost", "", 32)
	identity.Font = Enum.Font.Garamond
	identity.Size = UDim2.new(1, -32, 0, 40)
	identity.Position = UDim2.new(0, 16, 0.5, -44)
	identity.TextXAlignment = Enum.TextXAlignment.Center
	local verdict = label(results, "Verdict", "", 18)
	verdict.TextWrapped = true
	verdict.Size = UDim2.new(1, -32, 0, 52)
	verdict.Position = UDim2.new(0, 16, 0.5, -4)
	verdict.TextXAlignment = Enum.TextXAlignment.Center

	local snapshot: Snapshot? = nil
	local selected: { [string]: boolean } = {}
	local evidenceButtons: { [string]: { Button: TextButton, Mark: TextLabel } } = {}
	local candidates: { { Row: Candidate, Button: TextButton } } = {}
	local busy, refresh, destroyed, populated = false, false, false, false
	local request: (string, string?) -> ()

	local function layout()
		local width, height = panel.AbsoluteSize.X, panel.AbsoluteSize.Y
		if width <= 0 or height <= 0 then
			return
		end
		local compact = height < 380
		local stacked = width < 510
		local keys = input.PreferredInput == Enum.PreferredInput.KeyboardAndMouse
		local touch = input.PreferredInput == Enum.PreferredInput.Touch
		local bar = if compact and not touch then 36 else 48
		local top = if stacked then bar + 34 else bar
		local bottom = if stacked and depart.Visible then 88 else bar + 4
		local body = height - top - bottom
		local heading = if compact and not touch then 27 else 44
		local minRow = if touch then 45 elseif compact then 22 else 32
		toggle.Text = if keys then "Journal   J" else "Journal"
		close.Text = if keys then "Close   J" else "Close"
		title.Size = UDim2.fromOffset(136, bar)
		close.Size = UDim2.fromOffset(94, bar)
		status.Position = if stacked
			then UDim2.fromOffset(16, bar - 4)
			else UDim2.fromOffset(160, 0)
		status.Size = if stacked then UDim2.new(1, -32, 0, 34) else UDim2.new(1, -258, 0, bar)
		spread.Position = UDim2.fromOffset(4, top)
		spread.Size = UDim2.new(1, -8, 0, body)
		results.Position = spread.Position
		results.Size = UDim2.new(1, -8, 1, -top - 4)
		footer.Size = UDim2.new(1, 0, 0, bottom)
		guessLabel.Size = UDim2.new(
			1,
			if stacked or not depart.Visible then -32 else -204,
			0,
			if stacked and depart.Visible then 40 else bottom
		)
		depart.Position = if stacked then UDim2.new(0, 8, 1, -48) else UDim2.new(1, -178, 0, 4)
		depart.Size = if stacked
			then UDim2.new(1, -16, 0, 44)
			else UDim2.fromOffset(170, bottom - 8)

		local leftWidth = if stacked then width - 8 else math.max(230, math.floor(width * 0.3))
		local leftHeight = if stacked then math.floor(body / 2) else body
		local rightWidth = if stacked then leftWidth else width - leftWidth - 8
		local rightHeight = if stacked then body - leftHeight else body
		left.Size = UDim2.fromOffset(leftWidth, leftHeight)
		right.Position = if stacked
			then UDim2.fromOffset(0, leftHeight)
			else UDim2.fromOffset(leftWidth, 0)
		right.Size = UDim2.fromOffset(rightWidth, rightHeight)
		for _, header in { evidence, suspects } do
			header.Size = UDim2.new(1, -100, 0, heading)
		end
		clear.Size = UDim2.fromOffset(62, heading)
		remaining.Size = UDim2.new(1, -16, 0, heading)
		empty.Position = UDim2.fromOffset(16, heading)
		empty.Size = UDim2.new(1, -32, 1, -heading)
		for _, list in { cluesList, namesList } do
			list.Position = UDim2.fromOffset(8, heading)
			list.Size = UDim2.new(1, -16, 1, -heading - 5)
		end
		local columns = math.clamp(math.floor((rightWidth - 20) / 104), 1, 5)
		local rows = math.max(1, math.ceil(#candidates / columns))
		local clueRows = math.max(1, #cluesList:GetChildren() - 1)
		local function cellHeight(space: number, count: number): number
			return math.clamp(math.floor((space - heading - 5) / count), minRow, 58) - 1
		end
		clueGrid.CellSize = UDim2.fromOffset(leftWidth - 22, cellHeight(leftHeight, clueRows))
		nameGrid.FillDirectionMaxCells = columns
		nameGrid.CellSize = UDim2.fromOffset(
			math.floor((rightWidth - 22) / columns) - 2,
			cellHeight(rightHeight, rows)
		)
	end

	local function render()
		local state = snapshot
		if not state then
			return
		end
		local active = state.Phase == "Investigating"
		local finished = state.Phase == "Results"
		depart.Visible = active
		depart.Interactable = active and not busy
		spread.Visible = not finished
		footer.Visible = not finished
		results.Visible = finished
		layout()
		if finished then
			status.Text = if state.Outcome == "TeamWipe"
				then "Team wiped"
				elseif state.Outcome == "Abandoned" then "Abandoned"
				else "Departed"
			identity.Text = "Ghost: " .. (state.Ghost or "Unknown")
			verdict.Text = if state.Guess
				then "Your guess: " .. state.Guess .. (if state.Guess == state.Ghost
					then " · Correct"
					else " · Incorrect")
				else "No guess recorded"
			return
		end
		local count, filteredGuess = 0, false
		clear.Visible = next(selected) ~= nil
		for name, entry in evidenceButtons do
			local checked = selected[name] == true
			entry.Mark.Text = if checked then "✓" else ""
			entry.Mark.BackgroundColor3 = if checked then accent else paper
			entry.Button.BackgroundColor3 = if checked then marked else leaf
		end
		for _, entry in candidates do
			local matches = true
			for clue in selected do
				if not table.find(entry.Row.Evidence, clue) then
					matches = false
					break
				end
			end
			local chosen = state.Guess == entry.Row.Name
			if matches then
				count += 1
			elseif chosen then
				filteredGuess = true
			end
			entry.Button.Visible = matches
			entry.Button.Interactable = active and not busy
			entry.Button.BackgroundColor3 = if chosen then accent else paper
			entry.Button.TextColor3 = if chosen then paper elseif active then ink else muted
		end
		remaining.Text = string.format("%d of %d", count, #candidates)
		empty.Visible = count == 0
		guessLabel.Text = "My guess: "
			.. (state.Guess or "None")
			.. (if filteredGuess then "  ·  Outside current clues" else "")
		if state.Notice then
			status.Text = state.Notice
		elseif active then
			status.Text = if busy
				then "Updating journal..."
				else "Mark evidence and choose a suspect."
		elseif state.Phase == "Unavailable" then
			status.Text = "The investigation could not start."
		elseif state.Phase == "Finishing" then
			status.Text = "Finalizing the contract..."
		else
			status.Text = "Take gear and open the green front door."
			guessLabel.Text = "Choose a suspect once the investigation starts."
		end
	end

	local function updateFilter()
		namesList.CanvasPosition = Vector2.zero
		if snapshot then
			snapshot.Notice = nil
		end
		render()
	end
	clear.Activated:Connect(function()
		table.clear(selected)
		updateFilter()
	end)

	local function populate(catalog: { Candidate })
		local clues: { string } = {}
		for _, candidate in ipairs(catalog) do
			for _, clue in ipairs(candidate.Evidence) do
				if not table.find(clues, clue) then
					table.insert(clues, clue)
				end
			end
		end
		table.sort(clues)
		for index, clue in ipairs(clues) do
			local entry = button(cluesList, clue, "")
			entry.LayoutOrder = index
			local mark = label(entry, "Mark", "", 16)
			mark.AnchorPoint = Vector2.new(0, 0.5)
			mark.Position = UDim2.new(0, 6, 0.5, 0)
			mark.Size = UDim2.fromOffset(18, 18)
			mark.BackgroundTransparency = 0
			mark.BorderSizePixel = 0
			mark.TextColor3 = paper
			mark.TextXAlignment = Enum.TextXAlignment.Center
			local text = label(entry, "Clue", clue, 16)
			text.Position = UDim2.fromOffset(32, 0)
			text.Size = UDim2.new(1, -32, 1, 0)
			evidenceButtons[clue] = { Button = entry, Mark = mark }
			entry.Activated:Connect(function()
				selected[clue] = if selected[clue] then nil else true
				updateFilter()
			end)
		end
		for index, candidate in ipairs(catalog) do
			local entry = button(namesList, candidate.Name, candidate.Name)
			entry.LayoutOrder = index
			table.insert(candidates, { Row = candidate, Button = entry })
			entry.Activated:Connect(function()
				if snapshot and snapshot.Phase == "Investigating" then
					request("Guess", candidate.Name)
				end
			end)
		end
		populated = true
	end

	request = function(action: string, guess: string?)
		if destroyed then
			return
		end
		if busy then
			refresh = refresh or action == "Read"
			return
		end
		busy = true
		render()
		local ok, state, catalog = pcall(function()
			return Network:InvokeServer("ContractJournal", action, guess)
		end)
		busy = false
		if destroyed then
			return
		end
		if ok and state then
			snapshot = state
			if catalog and not populated then
				populate(catalog)
			end
			render()
		else
			warn("[Journal] Contract request failed: " .. tostring(state))
			render()
			status.Text = "Could not reach the contract. Reopen the journal to retry."
		end
		if refresh then
			refresh = false
			task.defer(request, "Read", nil)
		end
	end

	local function setOpen(open: boolean)
		player:SetAttribute("JournalOpen", open)
		shade.Visible = open
		toggle.Visible = not open
		if open then
			layout()
			request("Read", nil)
		end
	end
	local context = Instance.new("InputContext")
	context.Name = "InvestigationUI"
	context.Parent = game.ReplicatedStorage
	local function lockCursor()
		player:SetAttribute("FreeMouse", false)
	end
	lockCursor()
	local cursor = bind(context, "FreeCursor", Enum.KeyCode.LeftAlt, function()
		player:SetAttribute("FreeMouse", true)
	end, nil)
	cursor.Released:Connect(lockCursor)
	local focusLost = input.WindowFocusReleased:Connect(lockCursor)
	bind(context, "Journal", Enum.KeyCode.J, function()
		setOpen(not shade.Visible)
	end, nil)
	toggle.Activated:Connect(function()
		setOpen(true)
	end)
	close.Activated:Connect(function()
		setOpen(false)
	end)
	depart.Activated:Connect(function()
		request("Depart", nil)
	end)
	local function phaseChanged()
		if workspace:GetAttribute("ContractPhase") == "Results" then
			setOpen(true)
		elseif shade.Visible then
			request("Read", nil)
		end
	end
	local changed = workspace:GetAttributeChangedSignal("ContractPhase"):Connect(phaseChanged)
	local resized = panel:GetPropertyChangedSignal("AbsoluteSize"):Connect(layout)
	local preferred = input:GetPropertyChangedSignal("PreferredInput"):Connect(layout)
	layout()
	phaseChanged()
	return {
		Destroy = function()
			destroyed = true
			changed:Disconnect()
			resized:Disconnect()
			preferred:Disconnect()
			focusLost:Disconnect()
			context:Destroy()
			player:SetAttribute("FreeMouse", nil)
			player:SetAttribute("JournalOpen", nil)
			gui:Destroy()
		end,
	}
end

return JournalController
