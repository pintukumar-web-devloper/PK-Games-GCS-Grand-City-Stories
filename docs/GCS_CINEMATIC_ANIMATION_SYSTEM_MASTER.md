# GCS — Cinematic Animation System Master Plan and Integration Map

Updated: 2026-12-26

## Player animation layers

The player controller creates and owns these animation layers:
- Imported hero locomotion: `Hero_Idle.glb`, `Hero_Walk.glb`, `Hero_Run.glb`.
- Extra imported animation clips: `gcs_animation_director.gd` loads the allow-listed clips from `mesh2motion-mannequin-animated.glb`.
- Procedural cinematic activity clips: `gcs_cinematic_activity_animator.gd`.
- Police/action pose rig: `gcs_police_animation_rig.gd`.
- Vehicle arm/hand pose layer: `gcs_vehicle_character_animator.gd`.
- Weapon recoil and grip pose: `gcs_animation_director.gd`.
- Camera movement polish: `gcs_cinematic_camera_director.gd`.

The player controller now explicitly stops competing animation layers before starting an action, extra clip or cinematic activity. Locomotion also stops the cinematic/action layers before returning to the imported idle/walk/run clips. This prevents two AnimationPlayers from continuously writing conflicting rotations to the same skeleton.

## Cinematic activity clip names

`play_cinematic_activity(name)` can request:
- Idle_Breathing, Walk_Cinematic, Run_Cinematic
- Talk_Gesture, Salute, Lookout
- Helm_Operate, Pilot_Operate, Deck_Work, Cabin_Crew
- Swim_Cinematic, Climb_Cinematic
- Hit_React, Knockdown_Recovery, Rescue_Assist
- March_Ceremonial, Guard_Stand, Radio_Communicate, Signal_Flag
- Crouch_Idle, Stand_From_Crouch, Sit_Down, Stand_Up, Pick_Up
- Jump_Takeoff, Jump_Land, Turn_Left, Turn_Right
- Start_Walk, Stop_Walk, Interact_Object, Point_Direction, Inspect_Object

Example:
```gdscript
play_cinematic_activity("Talk_Gesture")
play_cinematic_activity("Salute")
play_cinematic_activity("Pick_Up")
play_cinematic_activity("Stand_Up")
stop_cinematic_activity()
```

## Existing police and NPC support

- Police rig builds Idle, Walk, Run, Talking, traffic stop/go/left/right signals, Salute, Radio Call, Write Ticket, Guide Pedestrian, Point Direction and Clipboard Check for a compatible Bip01 rig.
- NPC bridge uses imported idle/walk/run clips where available and can generate skeletal locomotion when a Skeleton3D exists. It now also exposes `play_cinematic_activity(name)` and `stop_cinematic_activity()` for the shared daily-activity library.
- Crowd scene still contains visual-only procedural pedestrians as well as imported model citizens; not every pedestrian is a fully rigged, individually animated character.
- Imported wildlife now automatically plays a compatible embedded idle/walk/breath clip when the GLB contains an AnimationPlayer. Existing breathing and alert motion remains as fallback polish.

## Vehicle support

- Player controller already contains door-open, approach, seat transition, driving-pose and exit transition flows.
- Vehicle character animator adds steering/gear-shift arm poses.
- Vehicle fleet contains wheel, traffic, aircraft and helicopter movement helpers.
- Existing catalogue entries are not all unique realistic vehicle assets; the current procedural catalogue must not be described as a finished high-detail vehicle animation library.

## Scope boundary and important limitation

This batch covers non-weapon, non-fighting character activity, public-service gestures, NPC daily life, imported wildlife clips and existing vehicle/camera motion helpers. Weapon handling, firing/reload choreography and fight choreography are deliberately left for the user to implement separately.

The procedural clips are first-pass skeleton pose animation, not studio motion capture. A rig with different bone names or bone axes may need retarget adjustments. No Godot editor/runtime playback or Android performance test was run during this commit. The 35-file KinemIQ FBX archive is inventoried but not yet fully extracted, retargeted and wired into all character scenes.

The rig mapper now recognizes additional common naming patterns (including Mixamo-style and Bip01-style prefixes) and exposes `get_rig_diagnostics()` on the animator. The hero controller and NPC animation bridge expose `get_cinematic_rig_diagnostics()`, reporting skeleton presence, bone count, mapped role counts and missing roles. This makes incompatible rigs identifiable before the consolidated playback test; it does not automatically correct different bone axes or guarantee a good-looking pose.


## Final acceptance checklist (single consolidated Godot test)

1. Import project in the target Godot 4.x version; resolve parser/import errors.
2. Verify final hero skeleton, imported Idle/Walk/Run/Punch, cinematic clips and weapon attachment.
3. Verify each NPC and police skeleton separately; test idle/walk/run/talk/turn/interaction clips.
4. Verify enter/drive/gear shift/exit sequence for each supported vehicle class.
5. Verify aircraft, helicopter, ship crew, salute, radio and flag signals on their actual rigs.
6. Verify animation transitions do not leave a frozen pose or fight over the same bones.
7. Test cutscenes and gameplay camera on a low-memory Android device; tune animation count, update frequency and LOD.
8. Only after these checks should the animation system be marked production-ready.

## Latest code commit

- Procedural cinematic activities expanded: `723ebaf1261c1af168e48ea7dd57de81d2e71ff7`
- Animation layer coordination: `1f5c10b87ba9d6ac333736a286d6f24df96a6ecb`
- Civilian/service animation expansion: `e6b38b0e6592ab06fdad08de28588ebc12f0942c`
- NPC cinematic activity integration: `8e573c01163874bf84e3f5a7ccf3764eee82025a`
- Police public-service gesture expansion: `0276378a8aaafd9c143add5f064df97bc8b83b2f`
- Imported wildlife clip playback: `ba01d579ebae72484f49f01c69fabe3179ddac69`
- Rig-name compatibility and diagnostics: `784809d2d20cbf2f83dd0e05ed6e3b66c7c8edf6`
- Limb-side detection refinement: `82a83225b7f096f669e0b108e3380a78a341d643`
- NPC rig diagnostics API: `a209122647bc7fa3d6f46efcba6d96d7ef3b30e9`
- Hero rig diagnostics API: `7109744e65c35b21891c5112cfd75a4ea6c93524`
