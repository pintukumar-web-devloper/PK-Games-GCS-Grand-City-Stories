# GCS Cinematic Character Animation Pack

Updated: 2026-12-26  
Script: `scripts/animation/gcs_cinematic_activity_animator.gd`

## Runtime-generated clip set

The cinematic activity animator now builds the following clips at runtime on a compatible humanoid Skeleton3D:

- Locomotion / presentation: Idle_Breathing, Walk_Cinematic, Run_Cinematic, Start_Walk, Stop_Walk, Turn_Left, Turn_Right, March_Ceremonial, Guard_Stand, Lookout
- Everyday interactions: Talk_Gesture, Interact_Object, Point_Direction, Inspect_Object, Pick_Up, Sit_Down, Stand_Up, Crouch_Idle, Stand_From_Crouch
- Traversal / recovery: Jump_Takeoff, Jump_Land, Swim_Cinematic, Climb_Cinematic, Hit_React, Knockdown_Recovery, Rescue_Assist
- Service / crew: Salute, Helm_Operate, Pilot_Operate, Deck_Work, Radio_Communicate, Signal_Flag, Cabin_Crew

## Calling from gameplay

The player controller already exposes:

```gdscript
play_cinematic_activity("Idle_Breathing")
play_cinematic_activity("Talk_Gesture")
play_cinematic_activity("Pick_Up")
play_cinematic_activity("Sit_Down")
play_cinematic_activity("Stand_Up")
play_cinematic_activity("Crouch_Idle")
play_cinematic_activity("Point_Direction")
```

The animation player is created at runtime by the existing player setup and targets `HeroVisual`. The animator can also be attached to another rigged character by setting `visual_path` to that character's visual node.

## Technical limits / validation

- These newly added activities are procedural bone-pose clips, not motion-capture recordings. They provide a usable first pass and depend on compatible bone naming (Mixamo-style names are supported by the role mapper).
- Imported Hero Idle/Walk/Run/Punch GLBs and the 23-clip mannequin GLB remain separate source assets.
- The KinemIQ FBX archive has been inventoried but its 35 FBX payloads are not yet extracted, retargeted or integrated.
- No Godot editor/runtime test has been performed in this session. Validate the final hero rig and each NPC rig in the single consolidated Godot test before calling the pack production-ready.
