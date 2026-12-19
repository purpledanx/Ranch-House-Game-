--!strict

-- The server sets steady output. The holder uses the same visuals for interference pulses.
return function(item: Instance, enabled: boolean)
	local kind = item:GetAttribute("EquipmentType")
	local lamp = kind == "Flashlight" or kind == "UVLight"
	local lens = if lamp then item:FindFirstChild("Part") else nil
	if lens and lens:IsA("BasePart") then
		lens.Material = if enabled then Enum.Material.Neon else Enum.Material.SmoothPlastic
	end
	for _, child in item:GetDescendants() do
		if child:IsA("Light") or child:IsA("Beam") then
			child.Enabled = enabled
		elseif lamp and child:IsA("SurfaceGui") and child.Parent == lens then
			child.Enabled = enabled
		elseif lamp and child:IsA("Texture") and child.Parent and child.Parent.Name == "Cone" then
			child.Transparency = if enabled then 0.8 else 1
		end
	end
end
