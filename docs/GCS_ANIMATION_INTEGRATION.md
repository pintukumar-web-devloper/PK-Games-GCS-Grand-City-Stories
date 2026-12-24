# GCS Animation Integration

Updated: 2026-12-24

## Connected controls

- Hero idle, walk and run: imported from the three existing hero GLBs by `player_controller.gd`.
- Hero jump: keyboard default `ui_accept` and the new mobile JUMP touch button.
- Hero swim: exposed through `set_swimming(true/false)`; a water-volume script still needs to call this when the hero enters or leaves water.
- Extra hero clips: `GCSAnimationDirector` imports only allow-listed clips from `mesh2motion-mannequin-animated.glb`. The director retargets matching bone names only.
- Imported NPCs: `GCSNPCAnimationBridge` now resolves both plain clip names and AnimationLibrary-prefixed names, and supports more idle/walk/run naming variants.
- Procedural crowd and tourists: their existing lightweight limb-swing walk cycles remain active.
- Vehicle occupant helper: `GCSVehiclesOccupant` provides seat attachment, exit marker placement and a driving pose. It is a transition helper, not a captured skeletal enter/exit animation.

## Available extra GLB clips

The inspected mannequin GLB contains: Idle Shield Break, Death D, Hit Chest, Driving, Hit Knockback, Idle Talking, Lay To Idle, Melee Hook, Pistol Reload, Pistol Idle, Pistol Shoot, Roll, Punch Cross, Swim Forward, Swim Idle, Death C, Land Three Point, Power Up, Run Jump, Turn Right 180, Turn Left 180, Turn Right 90 and Turn Left 90.

Only safe general-purpose clips are allow-listed by the GCS director. Combat-specific clips are not wired into this activity system.

## Still required before calling the animation system finished

1. Import and test the KinemIQ FBX archive in Godot 4.3; the archive directory was inspected, but FBX payloads have not been imported or retargeted.
2. Provide a dedicated police officer character model/rig and attach the patrol controller to a real police scene. The current repository has a patrol controller, but no verified police character asset.
3. Provide compatible skeletal enter/exit clips for cars and bikes; the current vehicle helper only moves the character between markers and applies a driving pose.
4. Connect a water-area trigger to the hero's `set_swimming` method.
5. Verify every animation against the actual hero/NPC rigs in Godot 4.3, then run on Android. No Godot editor/runtime test has been performed in this work session.

## Safety and performance notes

The crowd's procedural characters are intentionally lightweight and non-colliding. Imported NPC clips are used only when their model already contains a compatible AnimationPlayer and matching clip. Bone-name matching alone is not a guarantee of visually correct retargeting; rig proportions and rest poses still require in-engine review.
