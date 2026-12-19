# ContractWorkLog

Implementation journal for [[ContractLoop]].

## Baseline

- Tried reading the design with Obsidian MCP. It reported NOTE_NOT_FOUND because the configured vault root no longer matches the vault opened in Obsidian. Reading the moved vault directly worked; no duplicate vault was created.
- Checked existing notes and Luau ownership. The D8 hook was already present; deferred module startup was a competing trigger. Round cleanup and equipment settlement existed but had no contract outcome caller. Reuse these rather than replacing the ghost runtime.
- The first scope is contract completion, not an audio rewrite or broad cleanup. Existing edits to occlusion and local player logic are outside this change.
- The creator approved D8-only startup, truck departure with all living investigators aboard, failure on a wipe, abandonment on disconnect, and guess locking on finish.

## Built

- Removed deferred ghost startup while keeping equipment available during preparation. Reused the authoritative room lookup and existing cleanup/settlement; published a phase without disclosing the selected identity.
- Added manual clue filtering, a personal guess, truck departure, and a final verdict. The public catalog includes the Mimic's possible false orb clue so filtering does not wrongly remove it.
- Exposed held-tool readings and the existing Spirit Box question actions through buttons. No new tuning, rewards, or audio changes.

## Verification and unsuccessful attempts

- GitHub CLI could not query the Luau release without login. The public releases API and official Windows archive worked; the Luau compiler accepted all six changed gameplay scripts.
- All 28 investigation regression cases and the equipment runner passed. New regression cases cover a manual departure, a living teammate outside, departed with a dead teammate, team wipe, and empty-team abandonment.
- The first Studio D8 check watched a Runtime instance loaded by the command environment; that instance did not observe the running script's state, and the assertion timed out. Watching the replicated contract phase and Workspace ghost instead verified preparation, D8 startup, and exactly one ghost after reopening D8.
- A direct Network invoke from command context timed out. The actual journal UI worked: selecting D.O.T.S narrowed the list from 30 to 13, departure outside was rejected, an Aswang guess was stored, and from the truck the UI reported the actual Yurei and an incorrect guess. The ghost was removed and InvestigationStarted cleared.
- A separate solo Studio session verified that the investigator dying produces Team wiped and cleans up the ghost. Studio was returned to Edit mode after testing.
- Equipped a real Spirit Box template in Studio before D8. Clicking Location returned Not Working with the tool off, then No Response after powering it on. This verified the no-microphone request and visible reply without requiring a ghost to answer.
- The initial formatter check found wrapping differences in Runtime and both controllers. Formatted only those files and reran the check successfully. Verified links across all ten Markdown notes.
- Studio reported existing DataStore API access and audio asset warnings. Studio persistence and live voice were not validated; no permissions or assets were changed.

## Equipment and field notebook repair

- Reproduced two switches fighting: F lit the two SpotLights and Beam, but not the lens or raised idle. Click then ran the opening animation while server power switched off. Passive reads also consumed the manual cooldown. The regression originally failed with `Legacy switches must not run on pickup`. Disable both legacy scripts on pickup copies, keep animations, give the server one power transition, separate successful read/manual cooldowns, and suppress On/Off replies in the HUD. Do not change the unrelated sound system.
- Only three templates were active. Copied four stored Tools, disabled copied scripts, used the real ball Handle for Orbs and copied the missing OpenedBook drop model. Matched four carried Tools to four hotbar slots, preserving icons with captions for other items. Camera cleanup previously deleted book decals. The legacy mouse ray pointed about 0.32 down when center aim was level. Use the center except when explicitly freeing the mouse. V conflicted with voice; the creator chose held Left Alt. See [[ClientAndStudio]].
- Solo Studio: staged real items and the investigator in the running test only. F and rapid clicks gave one accepted sound, matching lens, beams and pose, no switch text. Repickup preserved power and ID. A local interference simulation gave 25 lit and 15 dark samples, no mixed states, then steady light. Duplicate probe listeners on re-equip made an early sound trace unreliable. A fresh per-Tool listener confirmed one ON and one OFF for one cycle. EMF 1 lit the first LED. Thermometer went from Not Ready to 22 after D8. Spirit Box click powered it; buttons returned No Response and cooldown. The book read Blank and placed with W1 intact. Orbs read No orbs visible and placed with power intact. No physical D.O.T.S. projector found.
- Previous journal showed barely two rows. The new notebook fit all seven clues and 30 names in the constrained desktop view. Checked 820×290, 665×260, 390×600 and 320×480 layouts for text fit and scrolling. EMF Level 5 + Ghost Orbs left Dayan, Obake and Raiju. Adding Ghost Writing kept the excluded Dayan guess. Four incompatible clues gave zero results; Clear restored 30. Aswang survived reopening. Departure outside failed; from the truck, Goryo vs Aswang reported Incorrect, cleared the ghost and ended the investigation. See [[ContractLoop]].
- UV first powered both SurfaceLights and Beam, but Roblox rejected clips 14376011599, 14376053972, 14375981355 and 14375983906. The approved Flashlight clips played, but the UV lamp pointed at the ceiling (light/aim dot 0.072 versus Flashlight 0.994). Matching the local p1 lens position and face direction on the active copy fixed aim: 0.994 for both lights and 0.984 for the Beam. Confirmed lowered/raised idles, opening, closing and track cleanup. Stored originals untouched. V stayed centered, Alt freed the cursor, releasing Alt inside J left the journal usable, and closing J restored E pickup without V. One interrupted Studio session required reconnecting to the same place.
- The initial UV HUD and violet proximity balls were rejected. Found five pre-existing `Fingerprints` parts with hidden Top decals: FP1, FP3, FP4, FP5 and Fingerprint. The last is outside and its center is partly underground. The source had no active consumer. Previewed the original art in a temporary client GUI and removed the preview. The creator wants every print to react dynamically to UV, including partial illumination, reflection and gradual decay. Track the current behavior in [[EquipmentSystem]] and [[WorldAndTruck]].

## Still to playtest

- A real co-op contract, full evidence collection from equipped tools, a successful correct guess, and published voice/radio behavior. Get feedback on event versus hunt cues and sound localization before changing occlusion or hunt balance. The current tests verify the lifecycle and journal, not the full pacing or polish gate.
