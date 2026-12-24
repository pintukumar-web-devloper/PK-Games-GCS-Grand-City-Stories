# GCS Asset Manifest

Every external or user-created asset must be recorded here before it is integrated into a release build.

| Asset | Repository path / source URL | Creator/source | License/permission | Status | Integration notes |
|---|---|---|---|---|---|
| Hero model | `assets/characters/hero/HumanForge.glb` | User-provided HumanForge export | Confirm source/license before release | Imported into repository; Godot import/device validation pending | Check scale, forward axis, skeleton, materials, textures, and animation availability in Godot |
| Villa exterior | `assets/environment/villa/villa_exterior.glb` | Previously created GCS exterior model, recovered from file library | Verify original source/license before release | Source GLB recovered and present in the current upload workspace; GitHub binary upload still pending | Existing house exterior; source bounds are about 1.885 x 0.977 x 1.604 units; scale must be checked against a known measurement |
| Villa interior blockout | `assets/environment/villa/villa_interior_blockout.glb` | Previously created GCS interior blockout, recovered from file library | Verify original source/license before release | Source GLB recovered and present in the current upload workspace; GitHub binary upload still pending | Basic room/layout blockout, not a finished realistic interior; bounds about 20 x 15.05 x 6.74 units |
| Pool and swing area | `assets/environment/villa/pool_and_swing_area.glb` | Previously generated GCS pool/swing asset, recovered from file library | Verify source/license before release | Source GLB recovered; local asset bundle prepared; GitHub binary upload pending | Includes pool terrace, basin/water and swing-area meshes; bounds about 20 x 3.635 x 15 units |
| Villa staircase foyer | `assets/environment/villa/foyer_staircase.glb` | Generated for GCS with fal Hyper3D Rodin V2.5 from a Magnific reference image | Verify applicable service terms before release | 3D GLB generated outside repository; binary transfer pending | Modular double-height foyer/staircase; alignment pending |
| Villa four-car garage | `assets/environment/villa/four_car_garage.glb` | Generated for GCS with fal Hyper3D Rodin V2.5 from a Magnific reference image | Verify applicable service terms before release | Separate garage module generated outside repository; binary transfer pending | [Creative Claw living-room model is separate] |
| Villa living-room module | https://cdn.creativeclaw.co/u/4f0ee297/3d-models/8452e1b9-51f0-4dd4-961b-d6500d8160d4.glb | Generated with Creative Claw / Tripo H3.1 from a purpose-made room reference | Check service terms before release | GLB generated and stored in Creative Claw library; not yet in GitHub | Textured PBR module; scale, pivots, collision and alignment with villa still pending |
| Main menu background | https://cdn.creativeclaw.co/u/4f0ee297/images/0d24f9c4-551b-49aa-8905-9b9230a68407.png | Generated with Creative Claw / Nano Banana 3 | Check service terms before release | Generated and stored in Creative Claw library; not yet in GitHub | 16:9 Angel Valley sunrise city key art; UI overlay not included |
| Inside-car loading background | https://cdn.creativeclaw.co/u/4f0ee297/images/819f2622-ea1b-43d8-b3bc-c6d96658f85c.png | Generated with Creative Claw / Nano Banana 3 | Check service terms before release | Generated and stored in Creative Claw library; not yet in GitHub | 16:9 cinematic SUV interior / Angel Valley sunrise key art; loading UI overlay not included |

| Mercedes-Benz GLS 580 | `Mercedes_Benz_GLS_580.glb` | User-uploaded model | Confirm original source/license before release | In repository; phone Cars app entry added; Godot import/device validation pending | Spawned from the in-game phone; driving/seat interaction is not yet implemented |
| Black Car | `assets/vehicles/cars/black-car.glb` | User-uploaded model | Confirm original source/license before release | In repository; phone Cars app entry added; Godot import/device validation pending | Spawned from the in-game phone; driving/seat interaction is not yet implemented |
| Luxury Limousine | `assets/vehicles/cars/luxury-limousine.glb` | User-uploaded model | Confirm original source/license before release | In repository; phone Cars app entry added; Godot import/device validation pending | Spawned from the in-game phone; driving/seat interaction is not yet implemented |
| GT Race Car | `gt-race-car.glb` | User-uploaded model | Confirm original source/license before release | In repository; phone Cars app entry added; Godot import/device validation pending | Spawned from the in-game phone; driving/seat interaction is not yet implemented |
| Supercar | `supercar.glb` | User-uploaded model | Confirm original source/license before release | In repository; phone Cars app entry added; Godot import/device validation pending | Spawned from the in-game phone; driving/seat interaction is not yet implemented |
| Range Rover source bundle | `68-transportation-001 (1).zip` | User-uploaded ZIP; OBJ/MTL/3DS/MAX and JPG textures | Confirm original source/license before release | Source bundle in repository; conversion pending | Contains an OBJ model and texture files; not yet a Godot-ready GLB asset |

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


## Latest vehicle source checks — 2026-12-23

| Asset | Current finding | Action |
|---|---|---|
| `r8.obj` + `r8.mtl` | The OBJ declares `mtllib r8.mtl`; that companion file was missing. | Added a fallback `r8.mtl` with neutral material-slot definitions. Original textures are still missing, so appearance is approximate. OBJ import and scale remain unverified. |
| `Free+Brutalist+Automotive+3D+Scene+v01.obj` | This is a multi-object environment/automotive scene OBJ, not a single drivable car. It declares a companion MTL filename that is not present. | Kept as source-only; not added to the Cars phone menu. |
| `Fortuner.mtl` | Material file only; no matching Fortuner OBJ is present at repository root. | Kept; cannot create a vehicle by itself. |
| `glk.mtl` | Material file only; no matching GLK OBJ is present at repository root. | Kept; cannot create a vehicle by itself. |
| `Mercedes_Benz_GLS_580.glb`, `black-car.glb`, `luxury-limousine.glb`, `gt-race-car.glb`, `supercar.glb` | All five direct GLB uploads are already listed in `scripts/player/mobile_hud.gd` under `IMPORTED_CARS`. | No duplicate entries added. They are spawnable from the phone menu, subject to Godot import and device testing. |

The archive uploads (`68-transportation-001 (1).zip`, `Obj.zip`, `textures.rar`) remain source-only because their binary contents could not be extracted/inspected in this GitHub text operation. Gangster/thug-labelled archives were not opened or integrated. Nothing was deleted because the contents and dependencies of the archives have not been verified.


## Follow-up audit — 2026-12-24

- Fixed mobile orientation in `project.godot`: handheld orientation is now landscape (`0`), not portrait (`1`).
- Enabled balanced ambient road traffic in `scenes/world/city_vehicle_fleet.tscn`: 8 procedural cars and 8 bikes. The previous scene override disabled all traffic cars.
- Verified the two accessible ZIP central directories without modifying their contents:
  - `68-transportation-001 (1).zip`: 18 entries, including `Models/1.obj`, `Models/1.mtl`, a 3DS/MAX source and multiple JPG texture files. These remain archive-contained and are not yet mounted into Godot.
  - `Obj.zip`: contains `Obj/Daven.obj` and `Obj/Daven.mtl`; no extracted Godot-ready asset has been created.
- ZIP/RAR binary payloads are not fully extractable through the connected GitHub file interface. `textures.rar` and the gangster/thug-labelled archives were not extracted or integrated. No archive was deleted because its full contents and dependencies have not been verified.
- The two root-level `Fortuner.mtl` and `glk.mtl` files remain unpaired with matching root-level OBJ files; they are source material files, not standalone models.
- No Godot editor import, Android build, or on-device runtime test was performed in this audit. GLB import validity, material appearance, rig compatibility and scene performance remain to be tested in Godot.
- Checked all 19 tracked GLB files at the binary-container header level: each has the glTF magic, version 2, and a declared byte length matching the actual file size. This does not replace Godot importer or visual/animation testing.
