# WorldAndTruck

Part of [[Ranch House]]. Related: [[GhostSystem]], [[EquipmentSystem]], and [[ClientAndStudio]]. Defaults: [[BalanceValues]].

## House and evidence

- Workspace.House.RoomRegions contains named BasePart volumes. RoomService chooses the smallest containing volume on overlaps. Matching BaseParts in House.GhostSpawingPoints supply eligible spawn rooms; preserve the spelling. TRUCK and OUTSIDE are not indoor ghost rooms.
- RoomService reads a room's Floor attribute when both rooms have it, otherwise it uses a height comparison. Lighting uses House.BreakerOn and the room's LightsOn override, falling back to enabled lights in the room.
- InteractionService uses GhostInteractable with InteractionKind Throw or Light, and GhostLight for breaker-controlled fixtures. HidingSpot marks bounded hiding volumes used for Aswang's protection. DoorManager owns D8, door/closet interactions, and hunt locking.
- EvidenceService owns short-lived spatial readings and activity. ServerDataManager stores room temperature/freezing and ghost identity data on the server; equipment returns specific authorized readings. See [[NetworkContracts]].
- Authored UV surfaces are BaseParts with `Fingerprints = true` and a hidden `FingerprintDecal`. FP1/FP4 use 14208765655, FP3/FP5 use 14208440855, Fingerprint uses 14208294207. The originals are non-queryable; aim against their face planes and check obstacles separately. Never move them automatically. Server interactions are separate: door/light fingerprints and salt footprints retain their source part for projection. See [[EquipmentSystem]].

## Truck

- TruckService returns Sanity, Sensors, Cameras, Activity, Rooms, and SelectedCamera only when the requester is in the TRUCK room. Powered video cameras and tier-1 headgear can supply feeds.
- The keyboard binding looks for a BasePart named TouchSensor under TruckKeyboard.group1 (or directly under TruckKeyboard if group1 is absent). The open Studio place has group1.TouchSensor and a ClickDetector. The repo guide describes a more permissive keyboard shape than the current code.
- Camera selection is shared and ordered by camera ID. TruckController renders a replica on a SurfaceGui at TruckMonitor, not through the player's main camera. ScreenFace and optional CameraAttachment affect orientation; check the rendered feed in Studio.
- Journal departure also uses the server-resolved TRUCK room, not camera-feed proximity or the keyboard. All living investigators must be aboard. See [[ContractLoop]].

Source: ServerScriptService/WorldSystem, ServerScriptService/Modules/DoorManager.luau, and StarterPlayerScripts/Controllers/TruckController.luau.
