# NetworkContracts

Part of [[Ranch House]]. Messages use the existing ReplicatedStorage.Modules.Util.Network module. In signatures below, Network adds the sending Player to server handlers; it is not part of the client payload.

| Message | Direction and payload | Binding owner / boundary |
| --- | --- | --- |
| EquipmentAction | Client → server: tool, action, payload | Runtime → ToolRuntime; living holder check. Place passes a world position; Ask passes a question token. |
| EquipmentResult | Server → requester: equipmentId, ok, result | Runtime; no reply for RateLimited. Switch replies On/Off remain compatible but are never readings. UV returns Marks with Position, Kind and optional Source (the affected BasePart); this is not a HUD discovery. |
| PickupItem / DroppedTool | Client → server: target / tool | ServerManager → Pickup; pickup uses server position and allowed folders. |
| VoiceActivity | Client → server: level, localEnabled, radio | Runtime → RadioService; validates report shape/cadence and uses server-side position and life state for gameplay. The level itself is client-reported. |
| GhostPhrase | Client → server: intent | Runtime accepts Provoke while the investigation is active, with throttling. |
| TruckRead / TruckReadings | Client → server: no payload / server → eligible client: snapshot | Runtime and TruckService restrict snapshot generation to TRUCK; camera cycling can also send a snapshot. |
| GetServerData / ServerDataChanged | Client function request: no payload; return and server update: publicSnapshot, revision | ServerDataManager; read-only public fields, with client revision checks. |
| ContractJournal | Client function request: action, optional ghost name. Read returns state and public candidate catalog; Guess and Depart return state. | Runtime derives life, truck presence, and phase on the server. State includes the caller's Guess and optional Notice; Outcome and Ghost are present only in Results. Evidence marks are local. |
| ColdBreath / SendPartyId | Client → server: lastRoomName, roomName / id, leader | PlayerManager derives the actual room for breath. ServerManager records party fields. |
| Look | Client → server: neck, waist, position; relay to clients adds player first | ServerManager checks CFrame types; waist may be nil. |

DoorOpen is a server-side BindableEvent, not a Network message. Client rendering attributes (such as GhostState, Manifesting, EquipmentId, and Powered) are a separate contract. See [[GhostSystem]], [[WorldAndTruck]], [[EquipmentSystem]], and [[PlayerAndServerData]].

Workspace.ContractPhase lets the journal refresh after phase changes: Preparing, Investigating, Finishing, Results, or Unavailable. It does not include identity or a guess. See [[ContractLoop]].

- Server equipment attributes: EquipmentId, EquipmentType, Tier, Electronic, Placeable, Powered, Interfering, Placed, Written, Charges. UVRange is the resolved UV tool range for client rendering. Capabilities come from EquipmentDefinitions, never client input. Pickup/drop requests stop during finalization and after results.
- Client-only LocalPlayer flags: JournalOpen isolates notebook input; FreeMouse tracks held Left Alt. Neither grants authority. UV visual effects use local SurfaceGuis; no new remote or automatic journal entry. See [[ClientAndStudio]].
