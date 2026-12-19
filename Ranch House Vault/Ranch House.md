# Ranch House

Architecture index for the Ranch House investigation place in Obscurity. This initial pass records **as-built behavior**, not approved gameplay requirements. It is based on the local Luau sources, the repository's Investigation and ServerData docs, and read-only checks of the open Studio place. No game code or place assets were changed.

| Area | Note |
| --- | --- |
| Approved first contract and implementation journal | [[ContractLoop]], [[ContractWorkLog]] |
| Contract startup, ghost behavior, and hunts | [[GhostSystem]] |
| Observed timers, ranges, and owners | [[BalanceValues]] |
| Equipment templates, pickup, and tool behavior | [[EquipmentSystem]] |
| Room volumes, evidence signals, doors, and truck | [[WorldAndTruck]] |
| Sanity, profiles, and session state | [[PlayerAndServerData]] |
| Named Network messages and replication | [[NetworkContracts]] |
| Client controllers, Studio assets, and source workflow | [[ClientAndStudio]] |

## Decisions to confirm before changing code

- **Round start and end:** Rules are approved in [[ContractLoop]]. Track implementation evidence separately in [[ContractWorkLog]].
- **Tuning:** [[BalanceValues]] is a baseline from the implementation, not a new balance spec. Confirm intent before changing a value or choosing between overlapping settings.

Update the owning note and [[NetworkContracts]] when a feature changes a public message or data shape. Preserve the distinction between observed behavior and approved design.
