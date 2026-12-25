# GCS — Grand City Stories

**PK Games** · Created by Pintu Kumar  
**City:** Angel Valley  
**Tagline:** The City Never Sleeps

GCS is an original Android open-world game project built with Godot 4.3. The target is landscape 16:9 with the Compatibility renderer as the mobile baseline.

## Connected project flow

1. PK Games opening splash.
2. Angel Valley sunrise intro/loading.
3. Main menu with Play, Missions and Settings.
4. City loading presentation.
5. `scenes/world/world_root.tscn` loads the current 3D world foundation.

## Current 3D world foundation

The world scene currently assembles:
- Hero character scene and mobile third-person controller.
- Imported Hero Idle, Walk, Run and Punch animation GLBs (Punch is stored but not yet wired to a gameplay action).
- Villa exterior and interior GLBs at repository root, plus a procedural courtyard. The interior spawn and model alignment still require visual validation.
- Procedural road network, river corridor, bridges, mountain range and waterfall.
- Downtown exterior buildings and a new outer residential/commercial district.
- Procedural ambient traffic and pedestrians. The crowd scene is configured for 36 low-poly procedural pedestrians, 20 reused imported citizen-model instances and 24 lightweight tourist characters distributed across the central streets, coastal beach, riverbanks, lake shore, hill viewpoint and waterfront park. Tourist characters are code-built stylized 3D figures with simple walking motion and backpack/camera props; they are not photorealistic custom human meshes.

The procedural city buildings and vehicles are a **visual foundation/blockout**, not GTA V-level photorealistic assets. Five uploaded car GLBs are listed in the in-game phone Cars panel for model spawning, but a complete drivable vehicle system, seat interaction, vehicle physics and enter/exit flow are not implemented. Traffic vehicles are procedural visual-only models moving along limited route loops; they do not yet have visible seated NPC drivers or full driving AI. Enterable building interiors, missions and full gameplay systems remain future work.

## Weapon presentation

The five visual-only weapon models are organized under `assets/weapons/`. The mobile HUD has a six-slot radial selector for Fist, Glock 17, AK-47, M4, RPG-7 and Grenade; selecting a slot equips its visual at the hero's right hand and requests the corresponding upper-body pose. Fire input only animates visual recoil and does not create bullets or damage. Police, military, Navy and a randomized share of city-citizen rigs receive role-based visual props. GLB import, rig alignment, animation quality and Android performance still require Godot 4.3/device validation.

## Open in Godot

1. Download the repository ZIP from GitHub.
2. Extract it.
3. Open the folder containing `project.godot` in Godot 4.3.
4. Let Godot import the GLB assets, then run the project.

## Project structure

- `assets/characters/hero/` — current Hero model.
- `assets/animations/hero/` — Hero animation GLBs.
- `assets/vehicles/cars/` — some imported car GLBs; additional vehicle GLBs are at repository root.
- `assets/ui/` — opening-flow backgrounds and PK Games logo.
- `scenes/` — boot, loading, menu, player and world scenes.
- `scripts/` — autoloads, UI, player and procedural world systems.
- `docs/` — architecture, roadmap, asset handoff and audit notes.
- `ASSET_MANIFEST.md` — asset provenance and license tracking.

## Verification status

Repository paths, key scene assembly and selected scripts have been statically reviewed. The GLB container headers were checked, but this is not the same as importing every asset in Godot. This work has **not** been run through the Godot editor or on an Android device in this session, so scene parsing, animation retargeting, model scale/materials, runtime correctness and performance still need a Godot validation pass.
