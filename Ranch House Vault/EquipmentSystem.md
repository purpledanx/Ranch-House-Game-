# EquipmentSystem

Part of [[Ranch House]]. See [[BalanceValues]], [[NetworkContracts]], and [[PlayerAndServerData]].

- EquipmentDefinitions owns gameplay settings and tier resolution. ReplicatedStorage/Shared/EquipmentDisplayData holds shared display metadata and aliases, not authoritative prices or behavior.
- TemplateFactory indexes Tools beneath ServerStorage.Tools. Prefer EquipmentType on the template; recognized names/aliases are also supported. The same EquipmentType identifies what tool logic to load. The optional Tier attribute selects its definition.
- Pickup accepts a target within Workspace.Tools or Workspace.Truck.Tools, resolves its world item and template, checks range and capacity, then clones/equips the Tool and removes the world item. It does not require an already registered equipment object.
- Drop normally clones the same-named model from ServerStorage.ToolModels back into Workspace.Tools. Missing drop assets leave the held Tool intact. Placement has separate validation; a tool-specific Place method may handle it instead.
- ToolRuntime indexes per-item objects and checks a Tool is actually held by a living player before use. Equipment owns per-copy state (power, charges, holder, contributor, and current Instance). Transfer keeps that state when an item changes representation. ToolInteractions bridges live equipment to [[GhostSystem]] for prevention and ghost interactions.
- Tools/SpiritBox accepts Location, Age, or Presence questions, checks power, darkness, range and room, then asks the current ghost. Held-tool buttons send those same question tokens without requiring microphone permissions. Other tool behavior lives under EquipmentSystem/Tools; there is no generated placeholder gear.

## Approved truck repair

- Seven pickup names: Flashlight, EMF, Spirit Box, UV Light, Thermometer, OpenedBook (WritingBook), Orbs (VideoCamera). Use copies of the stored assets, including the existing Orbs model's ball Handle and an OpenedBook drop copy. Keep the originals; do not generate substitutes for missing gear.
- F toggles electronics. Click uses the held item; on the flashlight and Spirit Box it operates the same switch. Location, Age and Presence remain separate questions. R places supported equipment; G drops. All four carried items must be selectable by number or tap. See [[ClientAndStudio]].
- Power survives transfers. Only a confirmed change should play a switch sound and transition the pose. Equip restores the current pose silently. Interference changes the light, not the switch. Never print On/Off as a reading. Passive reads must not block manual input. Preserve [[BalanceValues]].
- Approved UV fallback: copy the four matching animation IDs from the working Flashlight onto the active UV Light template. The original UV clips are not permitted in this experience. Align the active UV grip to the flashlight's aim using the existing lamp geometry, not new aim offsets or animation assets. Keep the originals in ServerStorage.NotWorkingTools unchanged.

## UV reveal

- The creator superseded proximity readings: never say whether UV marks are nearby. Only the working, held UV lamp reveals prints. A regular flashlight does not. Evidence still has to be marked manually in [[ContractLoop]].
- All existing Workspace print surfaces can glow when hit. Discover `Fingerprints = true` with a `FingerprintDecal` dynamically, including additions and removals. Do not limit them to a fixed name list, a ghost type or D8. Keep the original placements, decals and assets. These authored prints are not proof of a ghost's evidence type.
- Use the actual SurfaceLight face and cone, tool range and an unobstructed path. Illuminate the covered portion most strongly, with faint violet spill elsewhere on a hit print. Fade smoothly when aim moves away or power cuts out. The creator delegated the falloff model; this is an approximation, not a measured physical material. See [[BalanceValues]] and [[ContractWorkLog]].
- Preserve server-generated, expiring marks in [[WorldAndTruck]] separately. Never display a nearby marker just because the server returned its location.

Source: ServerScriptService/EquipmentSystem and ReplicatedStorage/Shared.
