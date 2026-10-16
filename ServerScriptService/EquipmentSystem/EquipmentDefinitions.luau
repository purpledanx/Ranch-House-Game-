-- Edit equipment settings here; physical Tool templates come from ServerStorage.Tools.
local all = {
	DOTS = {
		Price = 65,
		Limit = 2,
		Starter = true,
		Electronic = true,
		Placeable = true,
	},
	EMFReader = {
		Price = 45,
		Limit = 2,
		Starter = true,
		Electronic = true,
	},
	Flashlight = {
		Price = 30,
		Limit = 4,
		Starter = true,
		Electronic = true,
	},
	WritingBook = {
		Price = 40,
		Limit = 2,
		Starter = true,
		Placeable = true,
	},
	SpiritBox = {
		Price = 50,
		Limit = 2,
		Starter = true,
		Electronic = true,
		Cooldown = 3,
	},
	Thermometer = {
		Price = 30,
		Limit = 2,
		Starter = true,
	},
	UVLight = {
		Price = 35,
		Limit = 2,
		Starter = true,
		Electronic = true,
	},
	VideoCamera = {
		Price = 50,
		Limit = 4,
		Starter = true,
		Electronic = true,
		Placeable = true,
	},
	Crucifix = {
		Price = 30,
		Limit = 2,
		Starter = false,
		Placeable = true,
		Charges = 2,
		Consumable = true,
		Range = 10.5,
	},
	Firelight = {
		Price = 15,
		Limit = 4,
		Starter = false,
		Placeable = true,
		Charges = 1,
		ConsumableTiers = { true, true, false },
	},
	HeadGear = {
		Price = 60,
		Limit = 4,
		Starter = false,
		Electronic = true,
	},
	Igniter = {
		Price = 10,
		Limit = 4,
		Starter = false,
		Charges = 20,
		ConsumableTiers = { true, true, false },
	},
	Incense = {
		Price = 15,
		Limit = 4,
		Starter = false,
		Charges = 1,
		ConsumableTiers = { true, true, false },
		Range = 18,
	},
	MotionSensor = {
		Price = 100,
		Limit = 4,
		Starter = false,
		Electronic = true,
		Placeable = true,
		Range = 5,
	},
	ParabolicMicrophone = {
		Price = 50,
		Limit = 2,
		Starter = false,
		Electronic = true,
		Range = 70,
	},
	PhotoCamera = {
		Price = 40,
		Limit = 3,
		Starter = false,
		Electronic = true,
		Charges = 10,
		Range = 40,
	},
	Salt = {
		Price = 15,
		Limit = 3,
		Starter = false,
		Placeable = true,
		Charges = 3,
		Consumable = true,
	},
	SanityMedication = {
		Price = 20,
		Limit = 4,
		Starter = false,
		Charges = 1,
		Consumable = true,
	},
	SoundRecorder = {
		Price = 30,
		Limit = 2,
		Starter = false,
		Electronic = true,
		Charges = 3,
		Range = 20,
	},
	SoundSensor = {
		Price = 80,
		Limit = 4,
		Starter = false,
		Electronic = true,
		Placeable = true,
		Range = 30,
	},
	Tripod = {
		Price = 25,
		Limit = 4,
		Starter = false,
		Placeable = true,
	},
	CursedObject = {
		Price = 0,
		Limit = 1,
		Starter = false,
		Placeable = true,
		Charges = 1,
		Cooldown = 10,
	},
}

-- Apply shared defaults once without hiding individual settings in positional calls.
for id, definition in pairs(all) do
	definition.Id = id
	definition.Range = definition.Range or 12
	definition.Cooldown = definition.Cooldown or 1
	definition.Tiers = definition.Tiers
		or {
			{ Range = definition.Range },
			{ Range = definition.Range * 1.25 },
			{ Range = definition.Range * 1.5 },
		}
end

function all.Resolve(id, tier)
	local source = all[id]
	if type(source) ~= "table" then
		return nil
	end
	local d = table.clone(source)
	tier = math.clamp(math.floor(tonumber(tier) or 1), 1, 3)
	d.Tier = tier
	for key, value in pairs(source.Tiers[tier]) do
		d[key] = value
	end
	if source.ConsumableTiers then
		d.Consumable = source.ConsumableTiers[tier]
	end
	return d
end
return all
