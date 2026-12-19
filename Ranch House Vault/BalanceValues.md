# BalanceValues

**Observed code defaults, not approved balance targets.** See [[Ranch House]] and [[GhostSystem]].

## Ghost defaults

Source: ServerScriptService/GhostSystem/Config.luau and its call sites.

| Keys | Value | Observed use |
| --- | --- | --- |
| StudsPerMeter | 5.9 | Conversion used by voice and some ghost distances; not all ranges are in meters. |
| Tick | 0.2 s | Runtime step interval. |
| IdleMin / IdleMax | 2 / 6 s | Random decision delay. |
| ActionTimeout | 30 s | Default state timer; Event has a separate 6 s timer in Ghost. |
| HuntDuration / HuntGrace / HuntCooldown | 30 / 3 / 25 s | Baseline hunt values; GhostHunt applies overrides. |
| BaseSpeed | 6 studs/s | Base hunt speed before ghost modifiers. |
| KillRange / SightRange | 3 / 80 studs | Sight can be scaled by the ghost definition. |
| VoiceRange / YokaiVoiceRange | 9 / 2.5 m | Converted by StudsPerMeter in GhostPerception. |
| SoundMemory / VoiceReportInterval | 5 / 0.2 s | Memory duration and nominal reported-voice cadence. |
| SanityDrain | 0.12 points/s | Base rate in darkness; curse doubles it and bypasses the lighting condition. |
| InteractionRange / SpiritBoxRange | 12 / 12 | Declared but no consumers were found. Spirit Box uses its resolved equipment range instead. |

Per-ghost thresholds and traits live in GhostDefinitions, with behavior-specific overrides in Ghost and GhostHunt. Confirm their intended values before editing them.

## Other tuning owners

- [[EquipmentSystem]]: Pickup checks 5 studs and a four-Tool carry cap. Placement checks 10 studs. The client aim ray and server validations use the same existing ranges in EquipmentDisplayData; the server still checks position and geometry. EquipmentDefinitions owns item prices, mission limits, charges, and overrides. Default item range and cooldown are 12 studs and 1 s; generated tier ranges are 1x, 1.25x, and 1.5x the base when no tier table is supplied.
- Equipment timing retained from the existing code: Spirit Box cooldown 3 s, server Read interval 0.4 s independent of manual actions, client polling 1 s. The legacy flashlight template uses 0.8 for illuminated cone textures, 1 when dark, and ±40° aim pitch; held interference alternates at the existing 12 steps/s. Do not apply the old second client debounce.
- UV presentation, delegated by the creator: use the active SurfaceLight face, color, angle (currently 18° full spread) and range (45 studs), limited by the existing resolved equipment range (12/15/18 studs). No extra detection radius. Use the proposed 1 s visual fade with a nonlinear decay and at most 15% reflected brightness on an illuminated print. These are visual approximations, not changes to signal lifetimes. Existing server fingerprints last 90 s (Obake 40 s); salt footprints last 30 s. See [[EquipmentSystem]].
- [[WorldAndTruck]]: RoomService uses a baseline of 22 and favorite-room targets of -5 (freezing evidence) or 3 (otherwise); temperatures move toward target at 0.15 per second. TruckService sets a 10-stud keyboard range and a 0.25 s click cooldown.
- [[PlayerAndServerData]]: Sanity starts at 100 and is clamped to 0–100. Read the owning module when altering any value not recorded here.
