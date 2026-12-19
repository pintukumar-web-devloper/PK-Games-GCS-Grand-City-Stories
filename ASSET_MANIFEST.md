# GCS Asset Manifest

Every external or user-created asset must be recorded here before it is integrated into a release build.

| Asset | Repository path | Creator/source | License/permission | Status | Integration notes |
|---|---|---|---|---|---|
| Hero model | `assets/characters/hero/HumanForge.glb` | User-provided HumanForge export | Confirm source/license before release | Imported into repository; Godot import/device validation pending | Check scale, forward axis, skeleton, materials, textures, and animation availability in Godot |
| Villa staircase foyer | `assets/environment/villa/foyer_staircase.glb` (target path; file not uploaded yet) | Generated for GCS with fal Hyper3D Rodin V2.5 from a Magnific reference image | Generated output; verify applicable service terms before release | 3D GLB generated; repository import, scale, collision, and device validation pending | Modular double-height foyer/staircase. Do not mark integrated until the GLB is physically present at the target path and checked in Godot |
| Villa four-car garage | `assets/environment/villa/four_car_garage.glb` (target path; file not uploaded yet) | In progress: Magnific reference image created; fal Hyper3D Rodin V2.5 job submitted | Pending final output and terms check | 3D generation pending | Keep as a separate module until dimensions and attachment alignment are verified |

## Required checks for every 3D model
1. Confirm the creator/source and permission to use it in the game.
2. Confirm real-world scale and origin/pivot.
3. Confirm forward direction and coordinate orientation.
4. Inspect mesh count, materials, texture references, and texture resolution.
5. Inspect skeleton and animation clips where applicable.
6. Create appropriate collision separately from visual meshes.
7. Check polygon/texture budgets for Android and create LODs when needed.
8. Import into the integrated Godot project and verify on the target device before marking complete.

Do not mark an asset as release-ready until its source/license and import checks are recorded.
