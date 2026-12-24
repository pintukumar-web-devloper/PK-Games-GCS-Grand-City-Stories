# GCS Naval Interception — Integration Plan

## Approved design
- Preserve Angel Valley's existing city footprint. The sea and naval activity belong outside the established city boundary.
- Use `Missouri2.fbx` as the large Navy ship.
- Place `f104starfighterexport.fbx` on the upper runway/deck of that ship, not below deck.
- The ship contains a separate interior detention room for the player.
- The F-104 is a visual/gameplay aircraft asset. Aircraft patrol and interception are fictional, non-graphic game sequences.
- A normal player boat has three seats total: player plus two bodyguards. A police boat also has three seats.
- The Navy ship has Navy crew and an officer. A ship detention sequence is followed by a City Police transfer.
- The player and captured bodyguards are moved to the shared City Police lockup. The lockup has station-specific officer dialogue and a short game-time stay; no visible countdown UI.
- The player profile name is collected at first launch and used in Navy/Police radio dialogue.

## Implementation order
1. Asset import audit: verify both FBX files open in Godot 4.3; inspect scale, forward axis, mesh/material completeness and collision needs.
2. Ship assembly: place Missouri offshore, inspect its real upper deck, then set the F-104 mount transform on the runway. Do not guess the deck coordinates from the source filenames.
3. Interior: inspect the ship model for a usable interior. If none exists, add a separate authored detention-room module inside the ship scene.
4. Water boundary: add sea outside the unchanged city boundary and define boat navigation/patrol areas.
5. Boat gameplay: connect the existing small boat model to a three-seat boat controller and water movement.
6. Navy story flow: warning dialogue using saved profile name, ship interception, ship detention and Navy-to-Police radio handoff.
7. Police transfer: police boat to shore, police vehicles/officers on shore, shared lockup scene and short release flow.
8. Aircraft sequence: park the F-104 on the upper deck; add a fictional patrol/interception state and non-graphic cinematic effects.
9. Validation: run the main scene in Godot 4.3, inspect both FBX imports, check resource paths and test performance on Android before calling this complete.

## Current code status
- `scripts/world/gcs_navy_interception_director.gd` is a newly added story-state coordinator. It emits state and radio-dialogue signals for the planned sequence.
- The director is not yet connected to the player boat, wanted system, police transfer scenes or aircraft movement.
- Both FBX files are in the repository root, but their Godot import and exact relative transforms have not been visually validated.
- No claim is made that the ship, runway aircraft, sea, detention room or transfer sequence is playable yet.


## Army, Navy and Police expansion
- Audit every repository archive (ZIP/RAR/7Z) for hidden commando, soldier, helicopter and equipment assets before requesting duplicate downloads. Preserve unverified archives until their contents are inspected.
- The currently named `privage+military+contractor.fbx` is a candidate military character asset; do not label it a finished commando until its appearance, rig and animations are visually checked.
- Police helicopter: add a dedicated search/patrol helicopter role that can locate and follow the wanted player using a visible searchlight, map marker and radio callouts. It is a fictional game-search system, not a real-world tactical simulation.
- Army, Navy and Police characters may carry appropriate fictional weapon props as visual loadout items. Each character needs a checked hand attachment point, correct prop scale/orientation, and non-graphic idle/ready/holster animation. No character should be shown holding a weapon until the model and attachment are validated.
- Keep each force visually distinct: Army/Commando, Navy crew, and City Police use separate uniforms, roles and dialogue.
- Helicopter model and all hand-held prop assets are currently **not confirmed by filename** in the repository tree scan. Search archive contents before concluding they are absent.

## Added scope — pending implementation
1. Inspect all archives and list their actual contents.
2. Verify the military contractor model and any commando/soldier models.
3. Locate a suitable helicopter model; assign Police helicopter search/patrol role.
4. Locate and validate weapon prop models; create per-character hand sockets and visual loadouts.
5. Add role-specific animation sets and radio dialogue.
6. Connect the police helicopter to wanted-state search and the existing player profile name.
7. Import and runtime-test all scenes in Godot 4.3; do not mark these features complete before validation.
