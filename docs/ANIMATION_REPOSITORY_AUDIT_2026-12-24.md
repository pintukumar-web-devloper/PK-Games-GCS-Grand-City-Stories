# GCS Animation Inventory — 2026-12-24

## Binary structure checks performed

The repository's GLB files were fetched as base64 and their GLB headers and JSON chunks were parsed. The KinemIQ ZIP central directory was also read successfully.

| File | Result | Animation clips |
|---|---|---:|
| assets/animations/hero/Hero_Idle.glb | Valid GLB v2; 67 animation channels | 1 |
| assets/animations/hero/Hero_Walk.glb | Valid GLB v2; 67 animation channels | 1 |
| assets/animations/hero/Hero_Run.glb | Valid GLB v2; 67 animation channels | 1 |
| assets/animations/hero/Hero_Punch.glb | Valid GLB v2; 67 animation channels | 1 |
| mesh2motion-mannequin-animated.glb | Valid GLB v2; 23 clips, 23 channels each | 23 |
| KinemIQ_Free_Animations_CC0_FBX.zip | ZIP central directory readable; 37 entries | 35 FBX files + mannequin + README |

## Exact clip names in mesh2motion-mannequin-animated.glb

- Idle Shield Break
- Death D
- Hit Chest
- Driving
- Hit Knockback
- Idle Talking
- Lay To Idle
- Melee Hook
- Pistol Reload
- Pistol Idle
- Pistol Shoot
- Roll
- Punch Cross
- Swim Forward
- Swim Idle
- Death C
- Land Three Point
- Power Up
- Run Jump
- Turn Right 180
- Turn Left 180
- Turn Right 90
- Turn Left 90

For general GCS integration, the new reusable importer allow-lists non-weapon, non-combat utility clips: Driving, Idle Talking, Swim Forward, Swim Idle, Run Jump, Land Three Point, Lay To Idle, and four turn clips. Other clips remain in their original source file and are not wired into gameplay.

## KinemIQ ZIP inventory

The archive contains 35 FBX animation files:
- Action_dance, Action_interact, Action_pick_up_from_a_table, Action_sit_down, Action_stand_up_from_sitting
- Block_with_the_sword, Death_fall_backwards, Dodge_roll, Hit_knockback, Hit_to_the_chest, Hit_to_the_head
- Idle_arms_folded_waiting, Idle_crouching, Idle_relaxed, Idle_sitting, Idle_talking, Idle_with_a_sword, Idle_zombie
- Jump_in_the_air, Jump_landing, Jump_take_off, Move_climb_up_1_m, Move_get_up_from_the_ground
- Punch_cross_right_2, Punch_hook_right_2, Punch_jab_left_2, Run_jog_forwards, Run_sprint
- Strike_zombie_scratch, Sword_slash, Walk_carrying, Walk_crouched_forwards, Walk_formal, Walk_forwards, Walk_zombie_forwards

The archive's directory structure is readable, but this check did not decompress and import each FBX in Godot. Therefore individual FBX payload integrity and rig compatibility are not yet certified.

## Cleanup decision

No new file was deleted in this pass:
- All five checked GLBs have valid GLB v2 headers and parseable JSON animation metadata.
- The KinemIQ ZIP has a readable ZIP central directory and 37 listed entries.
- No new byte-identical duplicate was proven in this pass.
- Existing previously removed duplicate `race-sport-bike (1).glb` remains removed; its bytes matched `race-sport-bike.glb`.

## Integration note

The new `scripts/animation/gcs_animation_director.gd` is a reusable allow-list importer. It maps animation bone tracks to the target skeleton by exact or case-insensitive bone name. It must be attached/configured on a rigged character before the extra clips can play. A successful GLB parse is not the same as a verified in-engine animation preview; run the project in Godot 4.3 to confirm final motion and retarget quality.


## Additional animation-system code — 2026-12-24

The following reusable scripts were added:
- `scripts/animation/gcs_animation_director.gd`: imports allow-listed GLB clips and retargets bone tracks by matching bone names.
- `scripts/animation/gcs_vehicle_occupant.gd`: seat-marker based character attach/detach helper and driving-pose playback.
- `scripts/animation/gcs_police_patrol.gd`: non-combat patrol movement and radio-pause controller. It can use the existing Hero_Walk GLB as a walking source when the target police rig has compatible bone names.
- `scripts/animation/gcs_npc_animation_bridge.gd`: selects existing idle/walk/run clips on imported NPC models when those models contain an AnimationPlayer.
- `scripts/world/city_npc_crowd.gd`: attaches the optional NPC bridge to the 20 imported model citizen instances.

## Honest completion status

Code scaffolding and initial Hero/NPC integration are committed, but this animation task is **not certified complete**:
- No police-specific character model/rig is present in the inspected asset manifest, so the police controller is reusable code and is not attached to a final police character scene.
- No dedicated character enter/exit car or bike skeletal clips were found in the checked GLB clip inventory. The vehicle occupant helper moves a character to seat/exit markers and plays the available Driving pose; it does not create a cinematic enter/exit skeletal animation.
- The KinemIQ FBX archive directory was inventoried but its FBX files were not extracted/imported and tested in Godot.
- Imported NPC models may not contain compatible animation clips; the bridge gracefully does nothing if no matching AnimationPlayer/clip exists.
- No Godot executable/editor is available in this tool session, so GDScript parser, scene playback, rig compatibility, and Android device tests have not been run.

Do not mark this task release-ready until the missing police rig and vehicle transition clips are supplied or authored, the FBX files are imported, and the whole project is tested in Godot 4.3.
