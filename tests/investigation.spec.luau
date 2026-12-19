-- Exercises ghost rules, perception, equipment isolation, and inventory settlement without Studio.
local passed = 0

local function test(name, callback)
	local ok, message = pcall(callback)
	assert(ok, name .. ": " .. tostring(message))
	passed += 1
	print("PASS " .. name)
end

local function equal(actual, expected)
	assert(actual == expected, "Expected " .. tostring(expected) .. ", got " .. tostring(actual))
end

local Rules = import("HuntRules")
local ContractRules = import("ContractRules")
local Config = import("Config")
local Charges = import("Charges")
local Power = import("Power")
local Definitions = import("GhostDefinitions")
local SpiritBox = import("SpiritBox")
local Inventory = import("InventoryService")
local Perception = import("GhostPerception")
local Ghost = import("Ghost")
local Evidence = import("EvidenceService")
local Hunt = import("GhostHunt")
local Truck = import("TruckService")

test("Truck departure is manual and requires every living investigator", function()
	equal(ContractRules.Outcome({ Present = 1, Dead = 0, Aboard = 1 }, false), nil)
	equal(ContractRules.Outcome({ Present = 3, Dead = 1, Aboard = 1 }, true), nil)
	equal(ContractRules.Outcome({ Present = 3, Dead = 1, Aboard = 2 }, true), "Departed")
end)

test("A wipe is a failure, and an empty team abandons the contract", function()
	equal(ContractRules.Outcome({ Present = 2, Dead = 2, Aboard = 0 }, false), "TeamWipe")
	equal(ContractRules.Outcome({ Present = 0, Dead = 0, Aboard = 0 }, false), "Abandoned")
end)

local function huntContext()
	return {
		Awake = true,
		Busy = false,
		PlayerCount = 1,
		Now = 100,
		BlockedUntil = 0,
		CooldownUntil = 0,
		Sanity = 30,
		Threshold = 50,
	}
end

test("Normal hunts require low sanity", function()
	local c = huntContext()
	equal(Rules.Check(c), true)
	c.Sanity = 80
	local ok, reason = Rules.Check(c)
	equal(ok, false)
	equal(reason, "SanityTooHigh")
end)

test("Cursed requests bypass sanity only when explicit", function()
	local c = huntContext()
	c.Sanity = 100
	equal(Rules.Check(c, { Cursed = true }), false)
	equal(Rules.Check(c, { IgnoreSanity = true }), true)
	c.BlockedUntil = 101
	equal(Rules.Check(c, { IgnoreSanity = true }), false)
end)

for _, case in ipairs({
	{ "Awake", false, "Dormant" },
	{ "Busy", true, "Busy" },
	{ "PlayerCount", 0, "NoPlayersInside" },
	{ "CooldownUntil", 101, "Cooldown" },
	{ "SameRoomForbidden", true, "OccupiedRoom" },
}) do
	test("Hunt rejection: " .. case[3], function()
		local c = huntContext()
		c[case[1]] = case[2]
		local ok, reason = Rules.Check(c, { IgnoreSanity = true })
		equal(ok, false)
		equal(reason, case[3])
	end)
end

test("Charges cannot be duplicated or made negative", function()
	local a, b = Charges.new(2), Charges.new(2)
	equal(a:Consume(-1), false)
	equal(a:Consume(0.5), false)
	equal(a:Consume(2), true)
	equal(a:Consume(), false)
	equal(a.Remaining, 0)
	equal(b.Remaining, 2)
end)

test("Power and interference are independent per item", function()
	local a, b = Power.new(), Power.new()
	a:Toggle()
	equal(a:IsWorking(), true)
	equal(b:IsWorking(), false)
	a.Interfering = true
	equal(a:IsWorking(), false)
	equal(a.Enabled, true)
end)

test("All 30 ghost definitions have three distinct evidences", function()
	equal(#Definitions.Names, 30)
	for _, name in ipairs(Definitions.Names) do
		local evidence = Definitions.All[name].Evidence
		equal(#evidence, 3)
		assert(
			evidence[1] ~= evidence[2] and evidence[2] ~= evidence[3] and evidence[1] ~= evidence[3]
		)
	end
end)

test("Round identities never mutate their shared definition", function()
	local random = {

		NextInteger = function(_, a)
			return a
		end,
	}
	local a = Definitions.Create(random, { "ROOM" }, "Spirit")
	local b = Definitions.Create(random, { "ROOM" }, "Spirit")
	a.Evidence[1] = "Changed"
	equal(b.Evidence[1], "EMF Level 5")
	equal(Definitions.All.Spirit.Evidence[1], "EMF Level 5")
	equal(Definitions.Create(random, { "ROOM" }, "Banshee").Gender, "Female")
end)

local room = {}
local origin = Vector3.new(0, 0, 0)

local function boxFixture()
	local calls = 0
	local item = {
		Power = Power.new(),
		Definition = { Range = 12 },

		GetPosition = function()
			return origin
		end,
		Dependencies = {
			Rooms = {

				IsLit = function()
					return false
				end,

				GetRoom = function()
					return room
				end,
			},
			Ghost = {

				GetPosition = function()
					return origin
				end,

				RespondToSpiritBox = function()
					calls += 1
					return "Here"
				end,
			},
		},
	}
	item.Power:Toggle()
	return SpiritBox.new(item), item, function()
		return calls
	end
end

test("Spirit Box calls its ghost instance, without a manager", function()
	local box, _, calls = boxFixture()
	local ok, result = box:Action({}, "Ask", "Location")
	equal(ok, true)
	equal(result, "Here")
	equal(calls(), 1)
end)

test("Spirit Box rejects invalid phrases before ghost access", function()
	local box, _, calls = boxFixture()
	equal(box:Action({}, "Ask", "ForceHunt"), false)
	equal(calls(), 0)
end)

test("Spirit Box respects power, interference, distance and lights", function()
	local box, item, calls = boxFixture()
	item.Power.Interfering = true
	equal(box:Action({}, "Ask", "Age"), false)
	item.Power.Interfering = false

	item.Dependencies.Rooms.IsLit = function()
		return true
	end
	local _, result = box:Action({}, "Ask", "Age")
	equal(result, "NoResponse")

	item.Dependencies.Rooms.IsLit = function()
		return false
	end

	item.Dependencies.Ghost.GetPosition = function()
		return Vector3.new(100, 0, 0)
	end
	_, result = box:Action({}, "Ask", "Age")
	equal(result, "NoResponse")
	equal(calls(), 0)
end)

test("Evidence readings expire and are range-limited", function()
	local clock = 0
	local evidence = Evidence.new(function()
		return clock
	end)
	evidence:Add("EMF", origin, 5, 20)
	equal(#evidence:Read("EMF", Vector3.new(100, 0, 0), 5), 0)
	equal(#evidence:Read("EMF", origin, 5), 1)
	clock = 21
	equal(#evidence:Read("EMF", origin, 5), 0)
	evidence:Step()
	equal(#evidence._signals, 0)
end)

local function perceptionFixture(name)
	local root = { Position = Vector3.new(5, 0, 0) }
	local player = {
		Character = {

			FindFirstChildOfClass = function()
				return { Health = 100 }
			end,

			FindFirstChild = function()
				return root
			end,
		},
	}
	local ghost = {

		GetPosition = function()
			return origin
		end,

		GetBehaviourName = function()
			return name or "Spirit"
		end,

		GetDefinition = function()
			return {}
		end,

		CanTarget = function()
			return true
		end,

		OnNearbyVoice = function() end,
	}
	local rooms = {

		IsInside = function()
			return true
		end,

		SameFloor = function()
			return true
		end,
	}
	local perception = Perception.new(ghost, rooms, {

		GetPlayers = function()
			return { player }
		end,
	})

	perception.CanSee = function()
		return false
	end
	return perception, player, root, rooms
end

test("Hearing remembers a snapshot, not the moving player", function()
	local perception, player, root = perceptionFixture()
	equal(perception:Hear(player, "Voice"), true)
	root.Position = Vector3.new(20, 0, 0)
	local _, position, visible = perception:Detect()
	equal(position.X, 5)
	equal(visible, false)
end)

test("Yokai has reduced hearing and floors block voice", function()
	local perception, player, root, rooms = perceptionFixture("Yokai")
	root.Position = Vector3.new(Config.YokaiVoiceRange * Config.StudsPerMeter + 1, 0, 0)
	equal(perception:Hear(player, "Voice"), false)
	root.Position = Vector3.new(5, 0, 0)

	rooms.SameFloor = function()
		return false
	end
	equal(perception:Hear(player, "Voice"), false)
end)

test("Incense blindness clears remembered targets", function()
	local perception, player = perceptionFixture()
	perception:Hear(player, "Voice")
	perception:Blind(5)
	equal(perception.Heard, nil)
	equal(perception:Detect(), nil)
	equal(perception:Hear(player, "Radio"), false)
end)

test("Outside and dead players cannot become hearing targets", function()
	local perception, player, _, rooms = perceptionFixture()

	rooms.IsInside = function()
		return false
	end
	equal(perception:Hear(player, "Voice"), false)

	rooms.IsInside = function()
		return true
	end

	player.Character.FindFirstChildOfClass = function()
		return { Health = 0 }
	end
	equal(perception:Hear(player, "Voice"), false)
end)

test("Revenant and Deogen use distinct chase speeds", function()
	local ghost = setmetatable({ Identity = { Name = "Revenant" } }, Ghost)
	assert(ghost:GetHuntSpeed(true, 20, 0) > ghost:GetHuntSpeed(false, 20, 0))
	ghost.Identity.Name = "Deogen"
	assert(ghost:GetHuntSpeed(true, 20, 0) > ghost:GetHuntSpeed(true, 5, 0))
end)

test("Inventory purchase validation cannot credit negative quantities", function()
	local inventory = Inventory.new()
	local player = { UserId = 1 }
	local profile = inventory:Load(player, { Money = 100, Items = {} })
	equal(inventory:Buy(player, "Salt", -1), false)
	equal(profile.Money, 100)
	equal(inventory:Buy(player, "Salt", 2), true)
	equal(profile.Money, 70)
	equal(profile.Items.Salt, 2)
end)

test("Settlement follows contributor, not holder, and happens once", function()
	local inventory = Inventory.new()
	local profile = inventory:Load({ UserId = 1 }, {})
	local item = { Definition = { Consumable = false }, Holder = { UserId = 2 } }
	inventory.Contributions[item] = { UserId = 1, Id = "EMFReader" }
	equal(inventory:Settle({ [2] = true }), true)
	equal(profile.Items.EMFReader, 1)
	equal(inventory:Settle({}), false)
	equal(profile.Items.EMFReader, 1)
end)

test("Death and consumed charges remove contributed equipment", function()
	local inventory = Inventory.new()
	local profile = inventory:Load({ UserId = 1 }, {})
	local salt = { Definition = { Consumable = true }, Charges = Charges.new(3) }
	salt.Charges:Consume()
	inventory.Contributions[salt] = { UserId = 1, Id = "Salt" }
	inventory:Settle({})
	equal(profile.Items.Salt, nil)
	local second = Inventory.new()
	local dead = second:Load({ UserId = 3 }, {})
	second.Contributions[{ Definition = {} }] = { UserId = 3, Id = "Flashlight" }
	second:Settle({ [3] = true })
	equal(dead.Items.Flashlight, nil)
end)

test("Protected hunts do not enter grace or lock the entrance", function()
	local ghost = {
		State = "Idle",

		IsAwake = function()
			return true
		end,

		GetPlayersInside = function()
			return { {} }
		end,

		GetBehaviourName = function()
			return "Spirit"
		end,

		GetHuntThreshold = function()
			return 50
		end,
		Dependencies = {
			Sanity = {

				Average = function()
					return 10
				end,
			},
			Players = {

				GetPlayers = function()
					return {}
				end,
			},
			Equipment = {

				TryPreventHunt = function()
					return true
				end,
			},
		},
	}
	local hunt = Hunt.new(ghost)
	local ok, reason = hunt:Request({ Source = "Tool" })
	equal(ok, false)
	equal(reason, "Protected")
	equal(hunt.Active, false)
	equal(ghost.State, "Idle")
end)

test("Hunts start in grace, forget old noise, and unlock on completion", function()
	local locked = false
	local ghost = {
		State = "Idle",
		Aggression = 1,

		IsAwake = function()
			return true
		end,

		GetPlayersInside = function()
			return { {} }
		end,

		GetBehaviourName = function()
			return "Spirit"
		end,

		GetHuntThreshold = function()
			return 50
		end,

		IsAggressiveObambo = function()
			return false
		end,

		SetState = function(self, state)
			self.State = state
		end,
		Movement = { Stop = function() end },
		Perception = { Heard = {} },
		Dependencies = {
			Sanity = {

				Average = function()
					return 10
				end,
			},
			Players = {

				GetPlayers = function()
					return {}
				end,
			},
			Equipment = {

				TryPreventHunt = function()
					return false
				end,
			},
			Interactions = {

				SetHuntLocked = function(_, value)
					locked = value
				end,
			},
			Evidence = { RecordActivity = function() end },
		},
	}
	local hunt = Hunt.new(ghost)
	equal(hunt:Request(), true)
	equal(ghost.State, "HuntGrace")
	equal(ghost.Perception.Heard, nil)
	equal(locked, true)
	equal(hunt:Request(), false)
	hunt.EndAt = -1
	hunt:Step(0.2)
	equal(hunt.Active, false)
	equal(locked, false)
	equal(ghost.State, "Idle")
	equal(hunt:Request(), false)
end)

test("Keyboard switches shared cameras and rejects distant clicks", function()
	local root = { Position = origin }
	local player = {
		Character = {

			FindFirstChild = function()
				return root
			end,

			FindFirstChildOfClass = function()
				return { Health = 100 }
			end,
		},
	}

	local function camera()
		return {
			Power = { Enabled = true },
			Definition = { Id = "VideoCamera" },
			Instance = {},
			Behavior = {

				Read = function()
					return { Orbs = false }
				end,
			},
		}
	end
	local truck = setmetatable({
		KeyboardPart = { Position = origin },
		ClickTimes = {},
		Dependencies = {
			Rooms = {

				GetRoom = function()
					return { Name = "TRUCK" }
				end,

				GetNames = function()
					return {}
				end,
			},
			Evidence = {

				GetActivity = function()
					return {}
				end,
			},
			Sanity = {

				Get = function()
					return 100
				end,
			},
			Players = {

				GetPlayers = function()
					return {}
				end,
			},
			Equipment = { Objects = { A = camera(), B = camera() } },
		},
	}, Truck)
	equal(truck:Read(player).SelectedCamera, "A")
	equal(truck:CycleCamera(player), true)
	equal(truck.SelectedCamera, "B")
	equal(truck:CycleCamera(player), false)
	root.Position = Vector3.new(100, 0, 0)
	truck.ClickTimes[player] = 0
	equal(truck:CycleCamera(player), false)
	equal(truck.SelectedCamera, "B")
end)

print(string.format("%d investigation regression tests passed", passed))
