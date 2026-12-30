# GCS Angel Valley — Test Version Scope

Target branch: `test/angel-valley-ocean-police-no-station`
Engine target: Godot 4.3
Primary target: Android / mobile renderer (GL Compatibility), landscape 16:9.

## Included in the current world scene wiring

- Angel Valley city scene and its existing city-generation script.
- Existing bay water and the outer-ocean/naval/air-force director.
- Imported Missouri ship model fleet, plus the existing smaller procedural service-vessel silhouettes.
- Four additional imported civilian/rescue boat instances using the repository's tracked `converted_assets/Boat.glb`, normalized from measured mesh bounds at runtime.
- Existing police response scene, police officer GLBs, wanted/dispatch systems and imported police-vehicle source assets.
- Existing villa assembly, courtyard/pool scene, player, NPC crowd and vehicle-fleet scenes.

## Explicit design rule

**Angel Valley has no police station.** Police presence is represented by patrol/response vehicles and officers only. Do not add a police-station building, police-station scene, or police-station marker to this test version.

## Important limits — not to be misrepresented

- The new civilian boats are imported GLB instances, but their placement, scale, waterline and visual orientation still require Godot runtime review.
- The outer-ocean panels and several service-vessel silhouettes are generated from Godot meshes; they are not high-detail imported ship models.
- Police response is present as a callable response system. The current scene does not prove a complete always-on patrol route or final police-car model/animation setup.
- The current city generator still contains procedural building/environment geometry. This branch does not claim that every building or prop has been replaced with high-detail scanned assets.
- The villa's preferred Building 04 GLB is still dependent on successful archive extraction; the existing-villa fallback remains in place.
- No final Godot 4.3 runtime or Android device test has yet been completed.

## Final test checklist

1. Import the project in Godot 4.3 and resolve all missing-resource, parse and import errors.
2. Confirm the player spawns inside the villa and can leave the compound.
3. Inspect ocean seams, boat scale/orientation/waterline and ship placement from shore and water.
4. Confirm police response works and verify that no police station appears anywhere in the world.
5. Check vehicle entry/exit, driving, audio, NPC animation, collisions, map and UI.
6. Run one consolidated Android landscape performance pass before calling the build a test-ready release.
