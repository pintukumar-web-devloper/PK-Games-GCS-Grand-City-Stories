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
- Existing villa exterior/interior assets and procedural courtyard.
- Procedural road network, river corridor, bridges, mountain range and waterfall.
- Downtown exterior buildings and a new outer residential/commercial district.
- Collision for major downtown building shells, suburban building shells and bridge decks/approaches.

The procedural city buildings are a **visual blockout foundation**, not GTA V-level photorealistic assets. Higher-quality building meshes, PBR textures, terrain materials, traffic, NPCs, enterable interiors and gameplay systems remain future work. Existing car GLBs are preserved in `assets/vehicles/cars/`; they are not yet integrated into a vehicle driving system.

## Open in Godot

1. Download the repository ZIP from GitHub.
2. Extract it.
3. Open the folder containing `project.godot` in Godot 4.3.
4. Let Godot import the GLB assets, then run the project.

## Project structure

- `assets/characters/hero/` — current Hero model.
- `assets/animations/hero/` — Hero animation GLBs.
- `assets/vehicles/cars/` — existing car GLBs.
- `assets/ui/` — opening-flow backgrounds and PK Games logo.
- `scenes/` — boot, loading, menu, player and world scenes.
- `scripts/` — autoloads, UI, player and procedural world systems.
- `docs/` — architecture, roadmap, asset handoff and audit notes.
- `ASSET_MANIFEST.md` — asset provenance and license tracking.

## Verification status

Repository paths and scene assembly have been reviewed and the malformed Downtown scene text file was corrected. This work has **not** been run through the Godot editor or on an Android device in this session, so runtime/import correctness and performance still need a Godot validation pass.