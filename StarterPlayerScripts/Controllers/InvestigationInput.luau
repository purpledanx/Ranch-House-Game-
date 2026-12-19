--!strict

local UserInputService = game:GetService("UserInputService")

return function(
	context: InputContext,
	name: string,
	key: Enum.KeyCode,
	callback: () -> (),
	button: GuiButton?
)
	local action = Instance.new("InputAction")
	action.Name = name
	action.Type = Enum.InputActionType.Bool
	local keyboard = Instance.new("InputBinding")
	keyboard.KeyCode = key
	keyboard.Parent = action
	if button then
		local touch = Instance.new("InputBinding")
		touch.UIButton = button
		touch.Parent = action
	end
	action.Pressed:Connect(function()
		if not UserInputService:GetFocusedTextBox() then
			callback()
		end
	end)
	action.Parent = context
	return action
end
