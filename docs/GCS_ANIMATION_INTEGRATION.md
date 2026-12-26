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
- Phone-spawned drivable vehicles now animate the player approaching the driver side, moving into/out of the seat, and blend to the imported `Driving` clip. A procedural upper-body layer rests the left arm at the window and moves the right arm during automatic gear changes. Named driver-side door nodes are tweened when a vehicle asset exposes them; assets without separately named doors cannot show a real opening door.
- Entry/exit transitions use eased transforms and a camera-arm blend. These are runtime procedural transitions, not authored motion-capture or film-quality custom animation assets. Bone alignment and imported clip compatibility remain model-dependent.

## Available extra GLB clips

The inspected mannequin GLB contains: Idle Shield Break, Death D, Hit Chest, Driving, Hit Knockback, Idle Talking, Lay To Idle, Melee Hook, Pistol Reload, Pistol Idle, Pistol Shoot, Roll, Punch Cross, Swim Forward, Swim Idle, Death C, Land Three Point, Power Up, Run Jump, Turn Right 180, Turn Left 180, Turn Right 90 and Turn Left 90.

Only safe general-purpose clips are allow-listed by the GCS director. Combat-specific clips are not wired into this activity system.

## Police response integration (2026-12-24)

- Added `Police_Male_01.glb` as the Constable visual and `Police_Male_03.glb` as the Inspector visual. Both are present in the repository root and referenced by `gcs_police_response.gd`.
- Added `scenes/world/gcs_police_response.tscn` and instanced it in `world_root.tscn`.
- `request_constable_response()`: creates one police sedan and four Constable instances.
- `request_inspector_response()`: creates two response cars; the lead car has one Inspector plus three Constables, and the second car has four Constables (eight officers total).
- `clear_response()` removes the spawned group.
- The response scene exposes these methods but the existing wanted/mission trigger has not yet been connected to call them. Seat placement is provisional and must be checked against the final vehicle interior.
- Officer GLB animation names and visual fit have not yet been verified in Godot. If a model has an imported idle clip, the script tries common idle names; otherwise it remains in its bind pose.

## Weapon poses and visual loadouts (2026-12-25)

- Added organized GLB props at `assets/weapons/glock17.glb`, `ak47.glb`, `m4.glb`, `rpg7.glb` and `grenade.glb`; the grenade is a compact low-poly fallback mesh.
- The player HUD exposes six radial slots. A selection attaches the model to the right-hand bone, and locomotion animation variants preserve idle/walk/run while posing the upper body for the selected type.
- The animation director generates a brief, visual-only arm recoil; the player weapon mesh receives a matching smooth kickback and return. No bullets, projectiles or damage are implemented.
- NPC role tags select AK-47 regular base guards, seven RPG-7 special commandos at the military base, seven RPG-7 commandos per active Navy ship crew, alternating Navy M4/AK-47 props for other crew, and Glock 17 police responders. City pedestrians are selected randomly for a Glock visual at an approximately 20% rate.
- The military scene currently has no watchtower markers or watchtower geometry. Add/label a spawn marker with `Watchtower` or `Tower` in its name to assign that guard the RPG-7 loadout; the seven designated commandos receive RPG-7 regardless.
- The animation tracks and attachment transforms are generated at runtime. Godot 4.3 import, in-engine visual alignment and Android performance checks remain necessary.

### Police character animation set (2026-12-24)

- Both uploaded police GLBs were inspected: each contains an 80-joint skin but **zero embedded animation clips**.
- Added `scripts/animation/gcs_police_animation_rig.gd`. It creates four runtime clips on each police skeleton: `Idle`, `Walk`, `Run`, and `Talking`, using matching Bip01 bone names where present.
- The police response spawner attaches this rig to each spawned Constable and Inspector and starts `Idle`.
- The rig exposes `play("Walk")`, `play("Run")`, and `play("Talking")` for later patrol/interaction logic.
- This is a procedural starter set, not downloaded motion-capture animation. Exact bone matching, pose quality, seated pose, and playback must still be verified in Godot 4.3. Missing bone hints are skipped safely.

## Still required before calling the animation system finished

1. Import and test the KinemIQ FBX archive in Godot 4.3; the archive directory was inspected, but FBX payloads have not been imported or retargeted.
2. Provide a dedicated police officer character model/rig and attach the patrol controller to a real police scene. The current repository has a patrol controller, but no verified police character asset.
3. Provide compatible skeletal enter/exit clips for cars and bikes; the current vehicle helper only moves the character between markers and applies a driving pose.
4. Connect a water-area trigger to the hero's `set_swimming` method.
5. Verify every animation against the actual hero/NPC rigs in Godot 4.3, then run on Android. No Godot editor/runtime test has been performed in this work session.

## Safety and performance notes

The crowd's procedural characters are intentionally lightweight and non-colliding. Imported NPC clips are used only when their model already contains a compatible AnimationPlayer and matching clip. Bone-name matching alone is not a guarantee of visually correct retargeting; rig proportions and rest poses still require in-engine review.
