-- Defines ghost evidence, traits, and randomized round identities.
local definitions = {}

local function add(name, evidence, traits)
	local definition = traits or {}
	definition.Name = name
	definition.Evidence = table.freeze(evidence)
	definition.Threshold = definition.Threshold or 50
	definition.Activity = definition.Activity or 1
	definitions[name] = table.freeze(definition)
end

local E, O, B, F, U, W, D =
	"EMF Level 5",
	"Ghost Orbs",
	"Spirit Box",
	"Freezing Temperatures",
	"Ultraviolet",
	"Ghost Writing",
	"D.O.T.S"

add("Aswang", { F, W, D }, { BaseMultiplier = 0.8, Acceleration = 0.2, SafeHiding = true })
add("Banshee", { O, U, D }, { SingleTarget = true, Female = true })
add("Dayan", { E, O, B }, { Female = true })
add("Deildegast", { E, W, D })
add("Demon", { F, U, W }, { Threshold = 70, SmudgeDuration = 60, CrucifixMultiplier = 1.5 })
add("Deogen", { B, W, D }, { Threshold = 40, Omniscient = true })
add("Gallu", { E, B, U })
add("Goryo", { E, U, D }, { ShortRoam = true, CameraDots = true })
add("Hantu", { O, F, U })
add("Jinn", { E, F, U })
add("Kormos", { O, B, U }, { SightMultiplier = 0.08 })
add("Mare", { O, B, W })
add("Moroi", { B, F, W }, { BlindMultiplier = 1.5 })
add("Myling", { E, U, W }, { QuietHunt = true })
add("Obake", { E, O, U })
add("Obambo", { U, W, D })
add("Oni", { E, F, D }, { Activity = 1.5, VisibleFraction = 0.8 })
add("Onryo", { O, B, F }, { Threshold = 60 })
add("Phantom", { B, U, D }, { VisibleFraction = 0.2 })
add("Poltergeist", { B, U, W })
add("Raiju", { E, O, D }, { InterferenceRange = 15 })
add("Revenant", { O, F, W })
add("Shade", { E, F, W }, { Threshold = 35, Activity = 0.45 })
add("Spirit", { E, B, W }, { SmudgeDuration = 180 })
add("Thaye", { O, W, D }, { Threshold = 75 })
add("The Mimic", { B, F, U }, { FakeOrbs = true })
add("The Twins", { E, B, F })
add("Wraith", { E, B, D }, { NoSalt = true })
add("Yokai", { O, B, D })
add("Yurei", { O, F, D })

local names = {}
for name in pairs(definitions) do
	table.insert(names, name)
end
table.sort(names)

local maleNames = { "Daniel", "Thomas", "Alex", "George", "James", "Robert" }
local femaleNames = { "Mary", "Sarah", "Alex", "Rose", "Emily", "Jane" }
local surnames = { "Brown", "Walker", "Hill", "Smith", "Wilson", "White" }

local Definitions = { All = table.freeze(definitions), Names = table.freeze(names) }

function Definitions.Create(random, rooms, requestedType, requestedRoom)
	assert(#rooms > 0, "No indoor ghost spawn rooms found")
	local name = requestedType or names[random:NextInteger(1, #names)]
	local definition = assert(definitions[name], "Unknown ghost type: " .. tostring(name))
	local female = definition.Female or random:NextInteger(1, 2) == 1
	local firstNames = female and femaleNames or maleNames
	local age = random:NextInteger(10, 90)
	return {
		Name = name,
		Evidence = table.clone(definition.Evidence),
		PersonalName = firstNames[random:NextInteger(1, #firstNames)]
			.. " "
			.. surnames[random:NextInteger(1, #surnames)],
		Gender = female and "Female" or "Male",
		Age = age,
		YearsSinceDeath = random:NextInteger(math.max(50, age), 1000) - age,
		AloneOnly = random:NextInteger(1, 2) == 1,
		Room = requestedRoom or rooms[random:NextInteger(1, #rooms)],
	}
end

return table.freeze(Definitions)
