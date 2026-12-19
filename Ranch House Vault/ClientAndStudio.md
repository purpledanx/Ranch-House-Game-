# ClientAndStudio

Part of [[Ranch House]]. Related: [[NetworkContracts]], [[EquipmentSystem]], and [[WorldAndTruck]].

## Client ownership

- StarterPlayerScripts/Investigation.local.luau constructs voice, equipment, ghost effects, journal, and truck controllers and tears them down when the script is destroyed. They handle input, replicated readings, audio routes and presentation; the server owns gameplay decisions.
- The [[ContractLoop]] field notebook opens and closes with J or the on-screen button. Mark evidence manually, clear marks, and choose a suspect during an investigation. A filtered-out guess remains saved. The server decides whether departure is allowed and reveals the result.
- Hold Left Alt to free the cursor for the hotbar and Spirit Box question buttons. Releasing it restores first-person aim unless the journal is open. V is reserved for local voice. This replaces the old shared V toggle. Touch players use the on-screen controls.
- EquipmentController handles F (toggle), R (place), G (drop registered gear), and Use on activation. LocalPlayerManager handles the existing pickup GUI/E and the legacy drop path for unregistered Tools. GhostEffectsController consumes ghost and item attributes for visibility and interference.
- VoiceController binds V (local talk) and B (radio). It supports three modes internally; a SetMode or ListenForQuestion call site was not found in this checkout. The repo guide mentions a mode button and also says it was removed. Confirm UI and question wiring before treating them as shipped controls.
- Outside Sound reads public session state. Realistic Sound System handles sound occlusion and Reverb System uses DynamicAudioV2. StarterCharacterScripts covers character animation, camera, and footsteps. These are separate from investigation voice routing.

## Source and place

- The Rojo-style service directories and sourcemap.json map code, not all place instances. The open Studio place has D8, the room and spawn folders, tool folders, GhostModels, the truck monitor, and its keyboard sensor. ServerStorage.ServerValues still exists in Studio; do not remove it until place-only consumers are checked.
- Use the existing sync flow or tools/package-investigation.cjs. It builds an importable patch from modified/untracked scripts; the installer applies sources in Edit mode while preserving asset children. See the repository's docs/Investigation.md for the documented import steps.
- The checkout has standalone investigation/equipment test runners under tools and Luau specs under tests. See [[ContractWorkLog]] for Studio results and remaining multiplayer, equipment, and voice checks.
