# ContractLoop

Design approved for the first playable Ranch House contract. Start at [[Ranch House]].

- Gear is available in the truck before the round. Opening D8 is the only investigation start trigger; requiring a module must not start a ghost.
- Players record evidence manually and choose individual ghost guesses. Evidence filters the journal but does not prove a guess or automatically record discoveries. A guess can be changed until the contract ends.
- The field notebook opens/closes with J or the journal button. Separate evidence and suspects, show the remaining count, keep the saved guess visible even when filtered out, and separate truck departure from guessing. Reading the notebook releases the cursor and blocks gear input.
- A living investigator can request manual departure from the truck only when every living investigator is in the TRUCK room. A team wipe fails the contract. If everyone disconnects, the contract is abandoned. Death is permanent for contract eligibility even if Roblox respawns the character.
- The server locks guesses, determines the result, settles equipment once, and then reveals the ghost. This milestone does not add payouts, new difficulty modes, or a new contract in the same server.
- The existing sound systems and tuning stay intact. Targeted cue changes require playtest evidence. Spirit Box questions must have a no-microphone option.

Owners: [[GhostSystem]], [[WorldAndTruck]], [[EquipmentSystem]], [[PlayerAndServerData]], [[NetworkContracts]], [[ClientAndStudio]]. Tuning baseline: [[BalanceValues]].

## Playtest gate

Run solo and with multiple players. Check pre-D8 gear, both correct and incorrect guesses, early departure while a living teammate is outside, concurrent departure, team wipe, and departure after a player dies. Check that an event can be distinguished from a hunt using in-world sound, interference, and door behavior. Verify evidence tools on a few existing ghosts before balancing the full roster. Record results in [[ContractWorkLog]].
