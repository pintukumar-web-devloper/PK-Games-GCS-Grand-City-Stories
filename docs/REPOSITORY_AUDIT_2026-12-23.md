# GCS Repository Audit — 2026-12-23

## Checked project structure

- Godot project configuration: `project.godot`
- Main opening flow: boot, intro loading, main menu, city loading.
- World assembly: `scenes/world/world_root.tscn`
- Hero scene/controller and animation asset paths.
- Villa scenes and procedural courtyard scripts.
- City roads, river/bridge, mountain/waterfall and downtown scenes/scripts.
- Existing car model locations under `assets/vehicles/cars/`.

## Fixes made in this pass

1. Rewrote `scenes/world/city_downtown.tscn` with real line breaks. Its stored text previously contained literal escaped newline sequences, which could prevent the scene from parsing correctly.
2. Added `scripts/world/city_suburbs.gd` and `scenes/world/city_suburbs.tscn` for a residential district, small retail row, fuel station exterior, feeder roads and neighbourhood park.
3. Connected `CitySuburbs` into `scenes/world/world_root.tscn`.
4. Added static collision to the main podium and body shells of downtown buildings.
5. Added static collision to suburban house/shop/fuel-station shells and to the bridge deck/approach slabs.
6. Updated the README to describe the actual current milestone and clearly separate implemented foundation from unfinished gameplay.

## Important limitations found

- The procedural architecture is a blockout/exterior foundation. It is not photorealistic GTA V quality yet.
- The four bridge approaches are currently flat slabs at stepped heights, not continuous sloped ramps; collision exists but smooth vehicle traversal still needs a proper ramp mesh and test.
- The city roads are visual over the world ground collision. Traffic, lane logic and road junction rules are not implemented.
- The river and waterfall are visual effects/meshes; swimming, buoyancy, current and water physics are not implemented.
- The Hero Punch GLB is present but not connected to an action yet.
- Existing car GLBs are preserved, but a vehicle controller, enter/exit flow and vehicle collision/seat system are not yet implemented.
- Only a few building shells have been added. Enterable interiors and interaction points remain future work.
- No Godot editor or Android runtime test was executed in this session.

## Next validation steps

1. Import the repository in Godot 4.3 and check the Import dock for GLB import errors.
2. Run the boot-to-menu-to-world flow.
3. Check Hero spawn location and animation retargeting.
4. Test collisions around the villa, downtown buildings and bridge approaches.
5. Inspect the new suburb placement and bridge height transitions.
6. Profile on Android before increasing environment density or shadow quality.


## Follow-up audit after the latest user asset upload

### New root-level uploads observed
- `68-transportation-001 (1).zip` — 4.67 MB source archive; contents not inspectable through the current GitHub text-file interface.
- `Gangster_0105_obj.zip` — 16.82 MB archive; not integrated.
- `Obj.zip` — 3.36 MB source archive; contents not inspectable here.
- `textures.rar` — 25.99 KB texture archive; contents not inspectable here.
- `thug_usd.zip` — 128.7 KB archive; not integrated.
- `Free+Brutalist+Automotive+3D+Scene+v01.obj` — 33.2 KB OBJ text file. It references a companion MTL filename that is not present at the repository root under that exact name, so material resolution is currently incomplete.
- `Fortuner.mtl` and `glk.mtl` — material definition files only. No matching Fortuner OBJ or glk OBJ file is present at the repository root, so these MTL files alone cannot create a vehicle.
- `r8.obj` — 17.49 MB OBJ; companion material/texture relationship has not yet been verified.

### Safe integration and cleanup decision
- No newly uploaded archive was deleted: archive contents and dependencies could not be inspected from the available GitHub interface, so deleting them would risk removing the only copy of useful source meshes or textures.
- No archive was converted to GLB in this pass. GitHub text-file access does not expose the binary archive contents needed for extraction and conversion, and no Blender/Godot conversion runtime was available in this GitHub operation.
- The five previously uploaded citizen GLBs remain referenced by `scripts/world/city_npc_crowd.gd`.
- Fixed a confirmed code issue: removed a duplicate call to `_process_model_citizens(delta)` in the NPC crowd update loop. This avoids advancing the imported citizen models twice per frame.
- The uploaded car GLBs remain present, but the current vehicle fleet still creates its traffic and catalogue vehicles procedurally. Their presence in the repository does not mean they are wired into driving gameplay.

### Validation status
- Repository tree and key scene/script references were inspected.
- Godot import, scene parsing, visual model scale/orientation, materials, animations, and Android runtime were not executed or verified. Do not treat this audit as a successful game build.
