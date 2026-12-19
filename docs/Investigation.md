# Investigation implementation

The green entrance (`House.Doors.D8`) fires `ServerStorage.BindableEvents.DoorOpen`. `Bootstrap` listens once and calls `Runtime.Start()`. Tool modules and pickup are available immediately, but requiring Runtime does not start the investigation. Reopening D8 does not create another ghost.

Open **Journal** to mark clues and select a personal guess. Evidence only filters public candidates; the journal does not confirm evidence or reveal the selected ghost before results. **Depart from truck** succeeds only when every living investigator is in the `TRUCK` room. A team wipe ends the contract as failed, and an empty server abandons it. Results lock guesses and show the ghost and the player's own verdict. The server handles one contract; a new contract needs a fresh server.

## Organization and ownership

- `GhostSystem/Ghost` owns one ghost's state and public methods. `GhostManager` creates and destroys instances.
- Movement, perception, and hunt objects belong to each ghost. Perception remembers positions rather than following undetected players.
- `EquipmentSystem/Equipment` owns one item's power, charges, contributor, holder, and physical instance. Its behavior object is independent of other copies of the same item.
- `EquipmentSystem/Tools/SpiritBox` validates equipment conditions and calls the ghost instance. It never asks `GhostManager` to answer questions.
- `WorldSystem` owns room conditions, evidence signals, interactions, and truck readings.
- `PlayerSystem` owns sanity, inventory settlement, and voice/radio validation.
- Client controllers handle controls, readings, audio routing, and presentation. They cannot select the ghost, set sanity, grant evidence, or directly force a hunt.

Server gameplay classes live under `ServerScriptService`. Physical Tool templates are indexed exclusively from `ServerStorage.Tools` (including category folders). Set `EquipmentType` to an ID in the `EquipmentDefinitions` settings table, or use the ID or a supported display alias as the Tool name. Duplicate IDs are rejected. Pickup first matches the world model name directly to a Tool in `ServerStorage.Tools`, with aliases as a fallback. No registered equipment object is required. Dropping clones the matching model from `ServerStorage.ToolModels`. Missing assets leave the original item intact. Shared display data lives in `ReplicatedStorage.Shared`. The existing `Network` module transports requests; no second networking framework is introduced.

## Studio installation

Sync the changed files using your existing source workflow, or build/import the source patch:

```powershell
node --preserve-symlinks --preserve-symlinks-main tools/package-investigation.cjs
```

Insert `artifacts/InvestigationPatch.rbxmx` into `ServerStorage` while **not playing**, then run this in Studio's Command Bar:

```lua
require(game.ServerStorage.InvestigationPatch.Apply)()
```

The patch updates script sources in place, preserving animation, breath, and other asset children. It backs up replaced sources under `ServerStorage.InvestigationBackup_<timestamp>`. It also disables the old `StarterPlayerScripts.GhostMover` if present. The retired `MainController` scripts remain as empty containers so their Studio children survive migration. Data managers use their current location under `ServerScriptService.Modules`.

Existing place requirements:

| Instance | Requirement |
| --- | --- |
| `Workspace.House.RoomRegions` | BasePart volumes named for rooms; `OUTSIDE` and `TRUCK` are excluded from ghost navigation. |
| `Workspace.House.GhostSpawingPoints` | BaseParts matching room names. The existing spelling is retained. |
| `ServerStorage.Assets.GhostModels` | Models with a Humanoid and PrimaryPart; optional `Gender` attribute. |
| `Workspace.House.Doors.D8` | The green entrance, registered by the existing door manager. |
| `Workspace.Truck.TruckMonitor` | The monitor BasePart, or a model containing `Screen`, `Display`, `MonitorScreen`, or a screen SurfaceGui. |
| `Workspace.Truck.TruckKeyboard.group1.TouchSensor` | BasePart with a server-side ClickDetector; if `group1` is absent, put `TouchSensor` directly under `TruckKeyboard`. |

`TruckController` renders a ViewportFrame on a SurfaceGui adorning the monitor. Clicking the physical keyboard cycles a shared server-selected camera. The player keeps their normal camera. There is no truck spectate ScreenGui. If the monitor faces the wrong direction, set the screen part's `ScreenFace` string attribute to `Front`, `Back`, `Left`, `Right`, `Top`, or `Bottom`. A camera can supply a `CameraAttachment` for its lens orientation.

The monitor clones visible house geometry into a client viewport and updates moving parts. It is a rendered replica, so Roblox Terrain and viewport-unsupported effects will not look identical to the main world.

For world interactions, tag movable props or light fixtures `GhostInteractable`. Set `InteractionKind` to `Throw` or `Light`; throwables must be physically separable. Tag house Light instances `GhostLight` for breaker control. Room `LightsOn` attributes can integrate existing switches; otherwise room illumination is inferred from enabled light instances. Set a room's `Floor` attribute where rooms on different floors overlap vertically. Tag bounded BaseParts `HidingSpot` for Aswang's protected hiding areas.

Equipment uses existing templates and placed models. The runtime does not generate placeholder tools or spawn starter gear in the truck. Model sound slots are optional: `Hunt...` sounds, `Event`, `Singing`, `Interaction`, and `Footstep`. Existing `Idle` and `Walk` animations under the legacy ghost manager or the model are reused.

## Tool server modules

Each equipment type has its own server ModuleScript in `EquipmentSystem/Tools` (for example `Flashlight`, `EMFReader`, and `SpiritBox`). The module receives a separate state object for each copy and implements `Action`, with optional `Read`, `Step`, `Place`, and `Destroy` methods. Edit behavior in that tool's module and prices/ranges/charges in `EquipmentDefinitions`.

`Pickup` handles the original clone/equip/remove flow, checks the actual world position within 5 studs, and allows four carried Tools including the equipped Tool. It accepts a clicked part or its containing model under `Workspace.Tools` or `Workspace.Truck.Tools`. `ToolRuntime` attaches modules and validates actions against the actual equipped Tool; it does not authorize pickup. `ToolInteractions` connects live module state to ghost interactions. The old `EquipmentService` and shared behavior classes have been removed.

## Voice setup and controls

In Studio, enable microphone access in Experience Settings. Set `VoiceChatService.UseAudioApi = Enabled`, `VoiceChatService.EnableDefaultVoice = false`, and `SoundService.DefaultListenerLocation = Camera`. The source patch attempts the latter three editor settings; it cannot enable the experience's microphone permission.

- **V:** local push-to-talk, or toggle when toggle mode is selected.
- **B:** radio push-to-talk. During hunts, transmitting can reveal the sender even without speech.
- The voice controller has internal push-to-talk, toggle, and voice-activation modes; there is no mode selector in the current UI.
- The held-tool display shows supported readings. The Spirit Box offers **Location**, **Age**, and **Presence** buttons without a microphone.
- Click or press **E** to pick up with the existing pickup GUI. **F** toggles electronic power, clicking uses the held tool, **R** places, and **G** drops.

Microphone activity uses client-side `AudioAnalyzer.RmsLevel`; audio analysis does not run on the server. Reports expire and the server derives position, floor, life state, range, and ghost response. A modified client can still lie about its own microphone activity. Speech uses `AudioSpeechToText` only during an explicit question session; transcripts are not stored or broadcast. Custom tool controls can call the equipment action API for text questions or start a microphone question session.

The voice implementation follows the public [AudioAnalyzer API](https://create.roblox.com/docs/reference/engine/classes/AudioAnalyzer), [voice settings](https://create.roblox.com/docs/reference/engine/classes/VoiceChatService), and [speech-to-text setup](https://create.roblox.com/docs/audio/objects#speech-to-text). It needs a published, voice-enabled multiplayer test; local compilation cannot validate audio permissions or transmission.

## Server API

Other server scripts retrieve the existing runtime and pass its ghost to their own objects. Retrieving the module does not start it.

```lua
local runtime = require(game.ServerScriptService.GhostSystem.Runtime)

if runtime.Started and not runtime.Ended then
    local ghost = runtime.Ghost
    local accepted, reason = ghost:RequestHunt({ Source = "MyTool" })
    print(accepted, reason)
end
```

`RequestHunt` returns a boolean and a reason, such as `Started`, `Dormant`, `Busy`, `NoPlayersInside`, `Incense`, `Cooldown`, `OccupiedRoom`, `SanityTooHigh`, or `Protected`. Only trusted server callers can set `IgnoreSanity`, `Cursed`, or `BypassProtection`. A cursed request does not implicitly ignore every restriction.

Other public ghost methods include `RequestEvent`, `Provoke`, `RespondToSpiritBox`, `ApplyIncense`, `Photograph`, and `Destroy`. An ordinary Spirit Box question does not request a hunt. `CursedObject` demonstrates an explicit tool-triggered hunt.

`Runtime.Inventory` exists before the investigation for profile loading. `Buy`, `Sell`, and `Contribute` are server APIs for a future shop/loadout UI. Contributors and holders are separate. `Runtime.EndRound(outcome)` settles losses and cleans up the contract; surviving contributors recover unused items regardless of where those items were dropped. A server is currently one contract; a second contract uses a fresh server.

## Scope and tuning

All 30 reference types have evidence definitions and behavior settings/hooks. Speeds, probabilities, durations, hearing conversions, and tier ranges are game balance defaults, not a claim of exact Phasmophobia parity. Tune `GhostSystem.Config`, `GhostDefinitions`, and `EquipmentDefinitions` for this map. The configured `StudsPerMeter` value is preserved when tests run.

The current implementation includes roaming, interactions, ghost events, DOTS visibility, evidence readings, hunts, hearing, radio targeting, protection, consumables, camera feeds, and inventory APIs. Art/audio assets, a complete shop/journal/objective UI, exact tier unlock progression, and the full set of cursed-object variants are not supplied by the pasted overview. Existing equipment assets are required; placeholder templates are not generated. Fingerprint/footprint markers and ghost orbs are prototype visuals.

## Validation

```powershell
node --preserve-symlinks --preserve-symlinks-main tools/test-investigation.cjs
node --preserve-symlinks --preserve-symlinks-main tools/format-investigation.cjs
```

Regression tests cover hunt eligibility, protection, lifecycle cleanup, Spirit Box routing, sound memory, blindness, different hearing ranges, evidence expiration, independent charges/power, identity isolation, inventory losses, and validated keyboard camera switching. Formatting uses tabs (display width 4), blank lines before named functions, and preserves existing comments.

Before release, use Studio and a published multiplayer test to check: no ghost before D8 opens; exactly one ghost after repeated opening; equipment pickup/drop/placement; hunt pathfinding through interior doors and around hiding spots; monitor face and keyboard switching with two cameras; voice/radio detection with two players; death permissions; and end-of-round inventory saving. Those engine and live-voice checks cannot be established by standalone Luau tests.
