# PlayerAndServerData

Part of [[Ranch House]]. Readers and messages: [[NetworkContracts]]. See also [[GhostSystem]] and [[EquipmentSystem]].

| Owner | State |
| --- | --- |
| PlayerDataManager | In-memory state keyed by Player: Inventory, PlayerXP, isPartyLeader, BeingHunted, isHiding, CurrentPartyId, and Sanity. |
| InventoryService | Equipment profile keyed by UserId; saved shape is Money and Items (counts by equipment ID). Contributor and current holder are separate. |
| ServerDataManager | Session-only GameStarted, DataLoaded, PartyValues, RoomValues, and GhostValues. Room Temperature/Freezing and ghost evidence/room/target are server-only. |

- ServerDataManager.GetData/GetValue return copies of table state. SetValue validates named field paths and publishes changes; paths can be dot-separated strings or arrays. Public snapshots contain only GameStarted, DataLoaded, and PartyValues and are revisioned.
- ServerManager loads XP and EquipmentInventory from the Main DataStore and saves them on departure or shutdown. A failed load disables saving for that player's session. The in-memory PlayerDataManager Inventory field is not the saved equipment profile.
- InventoryService exposes server-only Buy, Sell, and Contribute. Unused contributions are refunded to survivors on settlement; death or consuming a consumable loses the relevant contribution. The [[ContractLoop]] now drives round settlement; no shop UI or payouts were added.
- Runtime holds each player's current guess by UserId only for the contract, without persisting it. The server locks guesses and reports the player's own verdict after settlement.
- SanityService drains living players indoors in darkness or while cursed. Its hunt average considers living players, including living players outside the house, while hunt eligibility separately requires someone indoors.

Source: ServerScriptService/PlayerSystem, ServerScriptService/Modules/{PlayerDataManager,ServerDataManager}.luau, ServerScriptService/Scripts/ServerManager.legacy.luau, and docs/ServerData.md.
