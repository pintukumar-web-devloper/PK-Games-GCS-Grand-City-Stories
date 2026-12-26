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
- Villa exterior, room-shell interior and pool/swing GLBs at repository root, with room and exterior wall colliders, a hinged collidable compound gate, walkable courtyard, pool terrace and open two-bay garage.
- A procedural road network, river corridor, bridges, mountain range, waterfall, coastal promenade, airport/rail hub, harbour, parks and street furniture.
- Sixteen named city-district map markers, architectural mid-rise/office/industrial/old-city mesh archetypes, detailed skyline landmarks, and district-chunk MultiMesh instancing with distance visibility ranges.
- The imported clothing boutique in the shopping district, with a walkable shop shell, fitting-room prompt and saved outfit-style selection.
- Procedural ambient traffic and pedestrians. The crowd scene is configured for 36 low-poly procedural pedestrians, 20 reused imported citizen-model instances and 24 lightweight tourist characters distributed across the central streets, coastal beach, riverbanks, lake shore, hill viewpoint and waterfront park. Tourist characters are code-built stylized 3D figures with simple walking motion and backpack/camera props; they are not photorealistic custom human meshes.

The city is a procedural architectural foundation, not a photorealistic or GTA V-quality asset set; it uses generated geometry and shared materials rather than authored photogrammetry/PBR texture sets. The boutique offers three persisted color styles for the hero's existing worksuit mesh; separate skinned wardrobe models are not present. Phone-spawned road cars and bikes have a lightweight arcade driving prototype with keyboard/touch input, collision, a speed readout, RPM-responsive synthesized engine tone, wheel dust, low-resolution live rear-side camera panels, and procedural eased enter/exit, seated-driving, window-arm and gear-shift poses. The physics and sounds are not calibrated to verified vehicle-specific data or authentic recordings; camera panels are not applied to model mirror meshes, and door animation only works when the asset exposes named door nodes. Ambient traffic remains visual-only on limited route loops without visible seated NPC drivers or full driving AI. General building interiors, missions and full gameplay systems remain future work.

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

Changed GDScript was parser-checked with the official Godot 4.3 binary. A headless attempt to run the generated city scene did not complete: the Dummy renderer emitted repeated `mesh_get_surface_count` errors during geometry setup, and the run timed out. The editor import cache was not available, and the city reported the boutique GLB as missing; therefore model-dependent scene loading, villa/world-root runtime behavior, imported-model alignment, collision feel and Android performance remain unverified. Protected 3D source assets were not modified.
