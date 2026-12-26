# GCS Vehicle & Cinematic Animation Audit — 2026-12-26

Repository: PK-Games-GCS-Grand-City-Stories  
Branch inspected: main  
Audited HEAD: 2557fded914b91cf8ea0a645fe2fa9cc8826c849

## Verified vehicle systems present

- `scripts/world/gcs_drivable_vehicle.gd`: arcade driving controller with acceleration, braking, reverse, steering, drift/lateral grip, gear state, engine audio hooks, door-node tweening, dust emitters and a cinematic visual-motion component.
- `scripts/world/city_vehicle_fleet.gd`: ambient traffic paths, wheel rotation, parked/garage display generation, aircraft and helicopter motion, plus a catalogue API (60 car labels, 20 bike labels, 3 aircraft and 3 helicopters).
- `scripts/animation/gcs_cinematic_vehicle_motion.gd`: visual body pitch/roll/bob for cars, bikes, aircraft and ships.
- Available vehicle assets include Mercedes-Benz GLS 580 GLB, Range Rover Sports 2018 converted GLB, GT race car, supercar, black car, limousine, police interceptor conversion, police car archive conversion, boat FBX and ORCA jet FBX.
- `scenes/world/city_vehicle_fleet.tscn` currently sets 8 ambient cars, 8 ambient bikes, 2 aircraft and 2 helicopters.

## Verified animation systems present

- Hero idle/walk/run/punch GLBs in `assets/animations/hero/`.
- `mesh2motion-mannequin-animated.glb` inventory previously audited with 23 clips. The reusable importer only allow-lists general-purpose clips such as Driving, Idle Talking, Swim, Run Jump, Land Three Point and turns.
- `KinemIQ_Free_Animations_CC0_FBX.zip` has 35 FBX animation entries, but the archive payloads have not been imported and tested in Godot.
- `gcs_cinematic_camera_director.gd`: movement FOV, camera lean/bob and landing impact; this is gameplay camera polish, not a complete cutscene camera system.
- `gcs_cinematic_activity_animator.gd`: procedural activity/pose support; bone compatibility must be verified on the final hero rig.
- `gcs_npc_animation_bridge.gd`: selects imported NPC clips or generates procedural idle/walk/run if a skeleton exists.
- `gcs_police_animation_rig.gd`: procedural Idle/Walk/Run/Talking clips for the two police GLBs, which have skeletons but no embedded animation clips.
- `gcs_vehicle_character_animator.gd` and `gcs_vehicle_occupant.gd`: driving pose and eased seat/exit transitions. These are not authored cinematic enter/exit motion-capture clips.
- `gcs_navy_ship_crew.gd`, `gcs_navy_interception_director.gd` and military/world scripts provide some role/activity scaffolding.

## Important gaps — do not mark complete yet

1. `city_vehicle_fleet.gd` explicitly describes its 60 car/20 bike catalogue as procedural low-poly meshes. This is not the required realistic final fleet. Only a small number of imported vehicle models are currently listed for ambient traffic.
2. Catalogue labels do not prove that 60 unique, detailed car models and 20 unique bike models exist. The current generated catalogue must not be advertised as 60 finished realistic vehicles.
3. Real wheel/suspension rigs, steering-wheel rotation, brake/reverse lights, indicator logic, vehicle-specific door pivots, collision tuning and interior/seat alignment need per-asset validation.
4. Police response scene currently spawns officers as children positioned at approximate seat offsets; final seating, entry/exit animation and dispatch trigger wiring need verification.
5. Naval and aircraft motion helpers exist, but actual vehicle controls, scene bindings and animation playback need end-to-end checks.
6. KinemIQ FBX files are inventoried, not imported/retargeted. Police procedural clips and hero procedural clips are not equivalent to high-quality authored motion capture.
7. No Godot executable/editor test or Android device performance test was run in this audit. GDScript parse validity, animation track compatibility, camera framing, physics, and mobile frame rate remain unverified.

## Movie-style animation completion plan

### Hero
- Import and retarget compatible KinemIQ clips; validate bone mapping and rest-pose offsets.
- Add authored transitions for idle-to-walk/run, start/stop, turns, jump/landing, swimming, sitting, vehicle entry/exit and interaction.
- Preserve weapon-specific locomotion layers without conflicting AnimationPlayers.
- Add cinematic camera shots only for authored mission/cutscene moments; normal gameplay camera must remain controllable.

### Vehicles
- Replace procedural low-poly catalogue visuals with validated imported high-detail assets; keep the low-cost meshes only as explicitly labelled temporary traffic fallbacks until replacements exist.
- Build per-vehicle wheel nodes, steering, suspension, lights, doors, seats and camera anchors.
- Validate driver/passenger placement and enter/exit animation for each vehicle class.
- Keep aircraft, boat and ship handling/motion separate from road vehicle physics.
- Add short camera transitions for vehicle start, acceleration, drift, jump/landing and mission arrival, with a skip/return-to-gameplay path.

### NPC, police, army and navy
- Retarget authored walk/run/idle/talk/gesture clips per rig.
- Add non-combat patrol, radio, salute, crowd/vendor/tourist and crew activity loops.
- Verify police response group seating and connect it to wanted/mission dispatch.
- Add naval crew and military guard activity only after model/rig compatibility checks.

## Release gate

The animation/vehicle task is not complete until all changed scripts parse in Godot 4.x, the scenes load without missing resources, each target rig plays its intended clips, each vehicle's wheels/doors/seats/cameras are checked, and a full Android performance pass is completed. The user prefers one consolidated final Godot test rather than repeated partial tests.
