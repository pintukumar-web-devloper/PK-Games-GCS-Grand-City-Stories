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
- Fifteen named districts in the expanded city map, with downtown/office/industrial/old-city architectural archetypes and district-chunk MultiMesh visibility ranges.
- Ten distributed named mall sites with differentiated generated facade profiles, entrance forecourts, signs and parking markings; these remain procedural architecture, not imported mall assets.
- Twelve named skyline towers with varied heights, procedural rooftop silhouettes and visible facade signs; dedicated realistic tower GLBs are not present.
- Ten named boutique placements reuse the uploaded root-level `clothing-boutique.glb`, with store signs, shop interaction prompts, and an outfit-style purchase/equip flow backed by saved game currency and inventory. The model contains authored shop displays and materials; separate wearable outfit meshes are not present.
- The original eight GCS City Media IDs remain available, with eight additional campaign-managed LED placements across downtown, business, shopping, highway, industrial and waterfront areas.
- Procedural ambient traffic and pedestrians. The crowd scene is configured for 36 low-poly procedural pedestrians, 20 reused imported citizen-model instances and 24 lightweight tourist characters distributed across the central streets, coastal beach, riverbanks, lake shore, hill viewpoint and waterfront park. Tourist characters are code-built stylized 3D figures with simple walking motion and backpack/camera props; they are not photorealistic custom human meshes.

The city is a procedural architectural foundation, not a photorealistic or GTA V-quality asset set; it uses generated geometry and shared materials rather than authored photogrammetry/PBR city-building texture sets. Boutique purchases currently apply three persisted color styles to the hero's existing worksuit; separate skinned wardrobe models and gameplay coin rewards are not present. Phone-spawned road cars and bikes have a lightweight arcade driving prototype with keyboard/touch input, collision, a speed readout, RPM-responsive synthesized engine tone, wheel dust, low-resolution live rear-side camera panels, and procedural eased enter/exit, seated-driving, window-arm and gear-shift poses. The physics and sounds are not calibrated to verified vehicle-specific data or authentic recordings; camera panels are not applied to model mirror meshes, and door animation only works when the asset exposes named door nodes. Ambient traffic remains visual-only on limited route loops without visible seated NPC drivers or full driving AI. General building interiors, missions and full gameplay systems remain future work.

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

Targeted GDScript lint passed for the game-state, boutique interaction and city-media manager scripts. Static checks passed for the district, mall, tower, boutique and media-ID counts and for existing scene resource paths. The boutique GLB was structurally inspected, but Godot model import and scene startup could not be run because no Godot executable is available in this environment. A prior logged headless run timed out; its boutique-missing report predates the current source inspection, which confirms the GLB exists at the project root. Godot 4.8 compatibility, final visuals, collisions, world startup, and Android performance remain unverified.
