-- Checks template selection, cache invalidation, and independent tier settings.
local function signal()
	local callbacks = {}
	return {

		Connect = function(_, callback)
			local connection = { Connected = true }

			function connection:Disconnect()
				self.Connected = false
			end
			callbacks[connection] = callback
			return connection
		end,

		Fire = function(_, ...)
			for connection, callback in pairs(callbacks) do
				if connection.Connected then
					callback(...)
				end
			end
		end,
	}
end

local function template(name, id, class)
	local changed = signal()
	return {
		Name = name,
		Id = id,
		Changed = changed,

		IsA = function(_, requested)
			return requested == (class or "Tool")
		end,

		GetAttribute = function(self)
			return self.Id
		end,

		GetFullName = function(self)
			return self.Name
		end,

		GetPropertyChangedSignal = function()
			return changed
		end,

		GetAttributeChangedSignal = function()
			return changed
		end,
	}
end

local emf = template("EMF")
local custom = template("My camera", "VideoCamera")
local folder = {
	Items = { emf, custom, template("Flashlight", nil, "Model") },
	DescendantAdded = signal(),
	DescendantRemoving = signal(),

	GetDescendants = function(self)
		return self.Items
	end,
}
local currentFolder = folder
local game = {
	ServerStorage = {

		FindFirstChild = function(_, name)
			assert(name == "Tools", "Must only read ServerStorage.Tools")
			return currentFolder
		end,
	},
}
local warnings = 0

local function warn()
	warnings += 1
end

-- FACTORY

assert(factory.Find("EMFReader") == emf, "Display alias should resolve")
assert(factory.Find("VideoCamera") == custom, "EquipmentType should override the name")
assert(factory.Find("Flashlight") == nil, "Models must not become Tool templates")
assert(factory.Find("Unknown") == nil)

local flashlight = template("Flashlight")
table.insert(folder.Items, flashlight)
folder.DescendantAdded:Fire()
assert(factory.Find("Flashlight") == flashlight, "New assets should invalidate the index")
flashlight.Name = "Thermometer"
flashlight.Changed:Fire()
assert(factory.Find("Flashlight") == nil)
assert(factory.Find("Thermometer") == flashlight, "Renamed assets should reindex")

table.insert(folder.Items, template("EMFReader"))
folder.DescendantAdded:Fire()
assert(factory.Find("EMFReader") == nil, "Ambiguous templates must be rejected")
assert(warnings == 1)
table.remove(folder.Items)
folder.DescendantRemoving:Fire()
assert(factory.Find("EMFReader") == emf)

currentFolder = nil
assert(factory.Find("EMFReader") == nil, "Removed folder must clear cached assets")
currentFolder = folder
assert(factory.Find("EMFReader") == emf)

assert(definitions.Resolve("Unknown") == nil)
assert(definitions.Resolve("SpiritBox", 1).Cooldown == 3)
assert(definitions.Resolve("Crucifix", 3).Range == 15.75)
assert(definitions.Resolve("Igniter", 1).Consumable == true)
assert(definitions.Resolve("Igniter", 3).Consumable == false)
local resolved = definitions.Resolve("EMFReader", 2)
resolved.Range = 999
assert(definitions.Resolve("EMFReader", 2).Range == 15)
assert(definitions.EMFReader.Range == 12)
local count = 0
for _, definition in pairs(definitions) do
	if type(definition) == "table" then
		count += 1
	end
end
assert(count == 22, "All equipment settings should survive the table conversion")
print("PASS equipment template indexing, invalidation, duplicates, and tier settings")
