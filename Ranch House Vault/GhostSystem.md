# GhostSystem

Part of [[Ranch House]]. Defaults: [[BalanceValues]]. Dependencies: [[WorldAndTruck]], [[EquipmentSystem]], and [[PlayerAndServerData]].

## Round lifecycle

- Bootstrap.server.luau binds the investigation network and listens for ServerStorage.BindableEvents.DoorOpen. DoorManager fires that event when the D8 entrance opens normally.
- GhostSystem/Runtime.luau starts equipment immediately without starting the investigation. D8 triggers the guarded start; reopening the door does not create another ghost. See [[ContractLoop]].
- Runtime creates room, evidence, interaction, sanity, radio, truck, and ghost services. It writes the ghost's starting evidence and room to private shared state, awakens the ghost, and sets GameStarted and the workspace InvestigationStarted attribute.
- Runtime.EndRound settles contributions, destroys ghost/truck/equipment, disconnects runtime connections, and clears investigation flags before revealing results. Valid truck departure, a team wipe, or an empty team ends the contract. An additional contract in the same server is not wired up.

## Ownership and hunt flow

- GhostManager creates and removes ghosts; Ghost owns identity, state, abilities, and server actions. GhostDefinitions defines 30 ghost types and their evidence and traits. The older Modules/GhostManager is a compatibility wrapper and is consulted as an animation source, not a second investigation runtime.
- GhostMovement owns pathfinding. GhostPerception uses line of sight and same-floor sound, storing the last heard position rather than following an unseen player's live position.
- GhostHunt calls HuntRules before protection checks. Common rejection reasons include Dormant, Busy, NoPlayersInside, Incense, Cooldown, OccupiedRoom (Shade), and SanityTooHigh. Equipment protection can return Protected. A successful request enters HuntGrace and locks hunt doors before the active chase.
- Trusted server callers may pass IgnoreSanity, Cursed, or BypassProtection to RequestHunt; these options are separate. An ordinary Spirit Box question does not request a hunt.

Source: ServerScriptService/GhostSystem and ServerScriptService/Bootstrap.server.luau.
