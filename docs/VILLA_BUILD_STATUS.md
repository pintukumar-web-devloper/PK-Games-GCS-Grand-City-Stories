# Villa Build Status

## Newly generated GCS assets

Creative Claw generated and stored these outputs in its asset library:

| Asset | Permanent Creative Claw URL | Status |
|---|---|---|
| Main menu Angel Valley sunrise background (16:9) | https://cdn.creativeclaw.co/u/4f0ee297/images/0d24f9c4-551b-49aa-8905-9b9230a68407.png | Generated and stored; not yet copied into GitHub |
| Inside-car loading background (16:9) | https://cdn.creativeclaw.co/u/4f0ee297/images/819f2622-ea1b-43d8-b3bc-c6d96658f85c.png | Generated and stored; not yet copied into GitHub |
| Villa living-room 3D module (Tripo H3.1, textured PBR) | https://cdn.creativeclaw.co/u/4f0ee297/3d-models/8452e1b9-51f0-4dd4-961b-d6500d8160d4.glb | GLB generated and stored; dimensions, pivot, collision and scene alignment pending |

The three assets above were generated with Creative Claw. The image-generation work used 24 credits in total and the living-room GLB used 60 credits. The latest reported balance after these jobs was 4 credits.

## Recovered source assets

The following original GLBs have been recovered from the ChatGPT file library and copied into a local handoff bundle. They are **not yet stored as binary files in this GitHub repository**.

| Source model | Intended repository path | Verified condition |
|---|---|---|
| Existing exterior villa | `assets/environment/villa/villa_exterior.glb` | GLB exists; bounds about 1.885 x 0.977 x 1.604 units |
| Existing interior blockout | `assets/environment/villa/villa_interior_blockout.glb` | GLB exists; 136 mesh objects; bounds about 20 x 15.05 x 6.74 units; basic blockout only |
| Pool and swing area | `assets/environment/villa/pool_and_swing_area.glb` | GLB exists; 124 mesh objects; bounds about 20 x 3.635 x 15 units |

A local handoff archive named `GCS_Angel_Valley_Villa_Assets_Pack.zip` contains these three original GLBs and the earlier status note. It preserves the source models without guessing any placement transforms.

## Previously generated modules

| Module | Reference image | 3D model | Godot integration |
|---|---|---|---|
| Double-height staircase foyer | Complete | GLB generated on fal | Binary transfer, scale and collision checks pending |
| Attached four-car garage | Complete | GLB generated on fal | Binary transfer, scale and collision checks pending |

## Integration rules

- Preserve the existing exterior and interior source models; do not rebuild the house from scratch.
- Keep foyer, garage and living-room modules separate until their real dimensions and pivots are checked.
- Do not assume the source models share a common scale: the exterior is normalized to a much smaller bounding box than the interior and pool modules.
- Do not guess alignment transforms. A known real-world dimension or verified model scale is required before placing the interior, foyer, garage and pool around the exterior.
- Use `scripts/world/villa_asset_mount.gd` as the safe optional GLB mount point.
- Store the modules under `assets/environment/villa/` using the target filenames above and in `ASSET_MANIFEST.md`.
- Add collision separately from visual geometry; do not assume generated meshes have usable gameplay collision.
- Do not claim the modules are merged or the house is complete until the files are in the repository, dimensions and pivots are aligned, doors and stairs are traversable, and the Godot scene is tested.

## Current limitation

The connected GitHub workflow can update repository text files, but no direct local-file-to-repository binary transfer action is available here. Therefore the GLB files and generated image files are **not yet committed as binary assets**. Creative Claw has permanent URLs for the newly generated outputs, but those URLs are references, not copies inside the GitHub repository. The local ZIP is a handoff package, not a GitHub upload or a finished assembled villa.


## Runway workspace check — 19 December 2026

The connected Runway workspace was checked before attempting any new paid 3D generation.

- Current workspace plan: Free.
- Current balance: 400 plan credits; 0 purchased credits.
- 3D generation availability: unavailable for this workspace (`feature_unavailable`).
- Available 3D model list: empty.
- Therefore no new Runway 3D generation was started and no credits were spent.
- Having 400 credits does not mean 3D generation is enabled; the workspace currently cannot use the mesh-generation feature.

## New repository tool

`scripts/world/villa_asset_audit.gd` was added. After the GLB files are copied to `assets/environment/villa/`, run this Godot EditorScript to print each imported model's actual mesh bounds. This is the required next technical check before placing the interior, foyer, garage, pool and living-room modules. It deliberately does not invent transforms or claim that the villa has been assembled.


## Procedural outdoor courtyard added — 19 December 2026

Added a native Godot 4 procedural courtyard generator and scene:

- `scripts/world/villa_courtyard_generator.gd`
- `scenes/world/villa_courtyard.tscn`

The scene builds a rectangular swimming pool and water surface, stone deck and pool steps, three sun loungers, two parasols and side tables, outdoor sofa and coffee table, timber garden swing, planting beds, stylized palms and garden lights.

Important status:
- These elements are created procedurally from Godot primitive meshes; they are not newly generated high-detail standalone GLB assets.
- The courtyard is a separate scene and has not yet been positioned/connected to the villa exterior because the exterior's real scale and orientation still need verification.
- Visual review, collision setup, pool interaction and Android performance testing remain pending.
- Do not mark the full villa as complete until the courtyard and all interior modules are aligned and tested together.


## World-scene assembly update — 19 December 2026

Connected the courtyard scene to the existing world scene:

- `scenes/world/world_root.tscn` now instances `scenes/world/villa_courtyard.tscn`.
- The existing player scene is retained and placed at a courtyard-side spawn position.
- The player scene references `assets/characters/hero/HumanForge.glb`, which is present in the repository (7,508,096 bytes).

Remaining integration blockers:
- The villa exterior, interior blockout, pool/swing GLB, foyer GLB and garage GLB are not yet present in the repository's asset folders. They therefore cannot be instanced into the world scene yet.
- The courtyard's dimensions and player spawn are provisional; alignment against the actual villa GLB is pending.
- No Godot runtime/editor validation has been performed in this environment. Collision, camera clearance, navigation and Android performance remain unverified.

This is a partial scene connection, not a completed villa or finished character implementation.


## Compound boundary and gate assembly — 19 December 2026

Added to the procedural courtyard generator:

- Four-sided compound boundary wall layout.
- Main double-leaf entrance gate with pillars and vertical bars.
- Side pedestrian gate opening and gate leaf.
- Static collision bodies for the compound walls and gate leaves.
- Named marker nodes for the main gate and hero compound spawn.
- World scene player spawn moved inside the compound perimeter.

Still not complete:
- Gate leaves are currently static/closed visual geometry; opening/closing interaction is not implemented.
- The main villa exterior and interior GLB assets are not in the repository, so the player is inside the compound courtyard, not inside the actual house interior.
- The generated courtyard is not yet aligned against the exterior villa model.
- Garage/foyer/interior GLBs are not yet connected; actual doors/house gates cannot be fitted until those models are available.
- The project has not been run in Godot for validation. Treat this as assembled source, not a tested final build.


## Interactive main gate code added — 19 December 2026

Added a player-operated hinged entrance-gate animation:

- `scripts/world/villa_gate_controller.gd` toggles a gate leaf open/closed when the player presses **E** within range.
- `scripts/world/villa_courtyard_generator.gd` now creates two hinged leaves instead of fixed panels.
- `scenes/player/player_character.tscn` places the hero in the `player` group so the gate can find the player.

Validation note: this interaction is currently keyboard-based and has not been tested in Godot. The gate leaves are visual-only and do not yet block the player when closed. Android touch interaction and physical gate collision remain unfinished. This does not resolve the missing villa GLB binary transfer/integration blocker.


## Home assembly wiring update — 20 December 2026

Added `scenes/world/villa_home_assembly.tscn` and `scripts/world/villa_home_assembly.gd`, and connected the assembly scene to `scenes/world/world_root.tscn`. The assembly script loads the exterior and interior GLBs from `assets/environment/villa/` when those exact files exist. The interior's source Z-up layout is rotated into Godot's Y-up world; a hero spawn marker is placed in the living-room area, and a broad ground collision slab is added under the interior blockout. `world_root.gd` now prefers that interior marker and otherwise falls back to the courtyard spawn.

A GitHub check of `assets/environment/villa/` currently returns only `README.md`; the three GLB binaries are not present in that folder. The source files exist in the current working upload area, but have not been committed to GitHub. Therefore the new scene wiring is committed, but the game will still use the courtyard fallback until the GLB binaries are actually added. The interior spawn transform and exterior scale are provisional and still require Godot visual/runtime validation. The pool/swing GLB is detected but not placed because its alignment to the house has not been verified.

This is integration wiring, not a completed or tested in-house spawn yet.
