# GCS Asset Manifest

Every external or user-created asset must be recorded here before it is integrated into a release build.

| Asset | Repository path / source URL | Creator/source | License/permission | Status | Integration notes |
|---|---|---|---|---|---|
| Hero model | `assets/characters/hero/HumanForge.glb` | User-provided HumanForge export | Confirm source/license before release | In repository and referenced by player scene; Godot import/device validation pending | Check scale, forward axis, skeleton, materials, textures, and animation compatibility |
| Clothing boutique | `clothing-boutique.glb` | “Clothing Boutique” by vinish.dev; source: https://vinish.dev/free-3d-models/ | CC BY 4.0; retain attribution | Present at repository root; active city generator runtime-imports and reuses it at ten locations; Godot runtime import not yet verified | GLB metadata: 48 nodes, 32 meshes, 60 embedded images; model includes neighbors, trees and road; inspect final scale, collision, frontage and Android draw cost |
| Villa exterior | `villa_exterior.glb` | User-provided/recovered GCS asset | Verify original source/license before release | Present at repository root; loaded by `scripts/world/villa_home_assembly.gd` | Script currently applies scale 10; verify scale, orientation and placement in Godot |
| Villa interior blockout | `villa_interior_blockout.glb` | User-provided/recovered GCS asset | Verify original source/license before release | Present at repository root; loaded by `scripts/world/villa_home_assembly.gd` | Script rotates source Z-up layout and adds broad floor collision; verify spawn and room alignment in Godot |
| Pool and swing area | `pool_and_swing_area.glb` | User-provided/recovered GCS asset | Verify original source/license before release | Present at repository root; detected by villa assembly script but not positioned | Do not place until orientation and alignment are visually checked |
| Villa staircase foyer | Intended path: `assets/environment/villa/foyer_staircase.glb` | Generated for GCS with fal Hyper3D Rodin V2.5 | Verify applicable service terms before release | Not present in repository | Binary transfer and alignment pending |
| Villa four-car garage | Intended path: `assets/environment/villa/four_car_garage.glb` | Generated for GCS with fal Hyper3D Rodin V2.5 | Verify applicable service terms before release | Not present in repository | Binary transfer and alignment pending |
| Villa living-room module | https://cdn.creativeclaw.co/u/4f0ee297/3d-models/8452e1b9-51f0-4dd4-961b-d6500d8160d4.glb | Generated with Creative Claw / Tripo H3.1 | Check service terms before release | Generated and stored in Creative Claw library; not in GitHub | Textured PBR module; scale, pivots, collision and alignment pending |
| Main menu background | https://cdn.creativeclaw.co/u/4f0ee297/images/0d24f9c4-551b-49aa-8905-9b9230a68407.png | Generated with Creative Claw / Nano Banana 3 | Check service terms before release | Generated and stored in Creative Claw library; not in GitHub | 16:9 Angel Valley sunrise key art; UI overlay not included |
| Inside-car loading background | https://cdn.creativeclaw.co/u/4f0ee297/images/819f2622-ea1b-43d8-b3bc-c6d96658f85c.png | Generated with Creative Claw / Nano Banana 3 | Check service terms before release | Generated and stored in Creative Claw library; not in GitHub | 16:9 cinematic SUV interior / Angel Valley sunrise key art; loading UI overlay not included |
| Mercedes-Benz GLS 580 | `Mercedes_Benz_GLS_580.glb` | User-uploaded model | Confirm original source/license before release | In repository; listed in phone Cars panel for model spawning; Godot import/device validation pending | Spawning model does not yet provide driving, seats or vehicle physics |
| Black Car | `assets/vehicles/cars/black-car.glb` | User-uploaded model | Confirm original source/license before release | In repository; listed in phone Cars panel for model spawning; Godot import/device validation pending | Spawning model does not yet provide driving, seats or vehicle physics |
| Luxury Limousine | `assets/vehicles/cars/luxury-limousine.glb` | User-uploaded model | Confirm original source/license before release | In repository; listed in phone Cars panel for model spawning; Godot import/device validation pending | Spawning model does not yet provide driving, seats or vehicle physics |
| GT Race Car | `gt-race-car.glb` | User-uploaded model | Confirm original source/license before release | In repository; listed in phone Cars panel for model spawning; Godot import/device validation pending | Spawning model does not yet provide driving, seats or vehicle physics |
| Supercar | `supercar.glb` | User-uploaded model | Confirm original source/license before release | In repository; listed in phone Cars panel for model spawning; Godot import/device validation pending | Spawning model does not yet provide driving, seats or vehicle physics |
| Range Rover source bundle | `68-transportation-001 (1).zip` | User-uploaded ZIP; includes OBJ/MTL/3DS/MAX and JPG texture files | Confirm original source/license before release | Archive present; not extracted or integrated | Contains source model and textures; needs extraction, inspection and conversion |
| Daven source bundle | `Obj.zip` | User-uploaded ZIP | Confirm original source/license before release | Archive present; contains OBJ/MTL source; not integrated | Needs extraction, inspection and conversion |
| Texture archive | `textures.rar` | User-uploaded RAR | Confirm source/license before release | Archive present; contents not fully inspected | Do not delete until contents and dependencies are verified |
| R8 source model | `r8.obj` + `r8.mtl` | User-uploaded OBJ; fallback MTL authored for GCS | Confirm original source/license before release | Source model and fallback material slots present | Original textures are missing; material colours are approximate; import and scale unverified |
| Free Brutalist automotive scene | `Free+Brutalist+Automotive+3D+Scene+v01.obj` + companion MTL | User-uploaded OBJ; fallback MTL authored for GCS | Confirm original source/license before release | Source environment scene present with companion MTL | Multi-object scene, not a single drivable car; import and placement unverified |
| Wildlife model pack | `wildlife.zip` | vinish.dev wildlife pack | CC BY 4.0; attribution required | Packed models present and loaded by `scripts/world/gcs_jungle_wildlife.gd` | Live instances include lion, elephant, giraffe, zebra, rhino, hippo and fox GLBs; archive declares Idle, Walk and Run clips. Runtime import, skeleton/bone compatibility and Android draw-cost verification remain pending |


| USS Missouri battleship | `Missouri2.fbx`, `converted_assets/Missouri2.glb` | User-uploaded FBX | Confirm original source/license before release | Converted GLB now used by the Ocean Defence system; runtime scale, materials, collision and deck alignment remain pending | Intended as offshore Navy vessel. Deck/runway coordinates, scale, orientation, materials, collision and interior/detention layout must be inspected before positioning gameplay objects. |
| F-104 Starfighter | `f104starfighterexport.fbx`, `converted_assets/f104starfighterexport.glb` | User-uploaded FBX | Confirm original source/license before release | Converted GLB now used by the Ocean Defence system; runtime scale, materials and deck mount remain pending | Intended to be parked on the upper deck/runway of the Missouri ship. Exact deck mount transform, scale, textures and animation are pending visual import validation. |

## Required checks for every 3D model

1. Confirm creator/source and permission to use it in the game.
2. Confirm real-world scale and origin/pivot.
3. Confirm forward direction and coordinate orientation.
4. Inspect mesh count, materials, texture references, and texture resolution.
5. Inspect skeleton and animation clips where applicable.
6. Create appropriate collision separately from visual meshes.
7. Check polygon/texture budgets for Android and create LODs when needed.
8. Import into the integrated Godot project and verify on the target device before marking complete.

Do not mark an asset as release-ready until its source/license and import checks are recorded.

## Repository audit — 2026-12-24

- Repository tree contains 136 entries at the time of inspection.
- The five direct vehicle GLBs are already referenced by `scripts/player/mobile_hud.gd`; no duplicate phone entries were added.
- The three villa GLBs are present at repository root and are loaded/detected by `scripts/world/villa_home_assembly.gd`. They are not located under `assets/environment/villa/`.
- `scripts/world/villa_asset_audit.gd` now checks the actual root-level locations for the three uploaded villa GLBs and also reports pending modules as missing.
- `68-transportation-001 (1).zip` and `Obj.zip` have readable ZIP central directories; source contents remain archive-contained and are not yet imported into Godot. `textures.rar` and other archives remain unverified.
- `r8.mtl` and `Free Brutalist Automotive 3D Scene v01.mtl` are companion fallback material files; original source textures and Godot import remain unverified.
- Removed `Gangster_0105_obj.zip` and `thug_usd.zip` from the current repository because gangster/thug character content is deferred and is not part of the approved everyday-citizen NPC set. Other unverified source archives were preserved.
- Static source review does not replace Godot editor import, scene launch, Android build or on-device performance tests.


## Vehicle file integrity check — 2026-12-24

- Checked the GLB binary container, version, declared file length, JSON/BIN chunk lengths, mesh/node/primitive counts, and internal accessor/material references for all five car GLBs listed above. All five containers are structurally valid GLB 2.0 files and all tested internal references resolve.
- A one-mesh GLB is not automatically incomplete: `black-car.glb`, `gt-race-car.glb` and `supercar.glb` each contain a valid mesh primitive and binary buffer.
- `r8.obj` contains 169,840 vertices, 169,840 UV coordinates, 169,840 normals and 72,202 faces. Its companion `r8.mtl` supplies fallback materials but no original texture maps; retain as a source model, not a verified final textured car.
- Removed the orphan `Fortuner.mtl` and `glk.mtl` files because neither had a matching standalone OBJ/GLB in the repository root and neither file is a vehicle model by itself. The ZIP archives were not unpacked in this check, so their internal contents remain unverified.
- Structural file validation does not prove that a car looks complete in-game. Godot import, visual inspection, scale, wheel placement and Android rendering still require runtime testing.


## Police vehicle integration — 2026-12-24

| Asset | Source | Confirmed contents | Status | Remaining work |
|---|---|---|---|---|
| Constable — Ford Crown Victoria Police Interceptor | Chat attachment: `Ford+Crown+Victoria+Police+Interceptor.blend` (12 MB, Blender 2.79) plus previously supplied texture archive | Blend data contains Crown Victoria body/interior and named wheel, steering, brake and suspension rig elements | Inspected locally in chat; **not yet in GitHub** and not exported to Godot format | Add the source asset to the repository, export/convert to GLB or a Godot-supported scene, inspect materials and pivots, create collision and wheel/driving setup |
| Inspector — Police Car 8 | `Police_Car_8.zip` (already in repository root) | ZIP contains FBX (82.8 MB), OBJ (2.4 MB), MTL and six BMP textures. OBJ has 20,462 vertices, 23,607 faces and groups for Body, Steer, four doors and four wheels | Source archive present; **not yet extracted/imported as a Godot vehicle scene** | Extract/import source, connect the correct texture maps, inspect green inspector livery, create collision and wheel/driving setup |

### Police vehicle wiring status

- Intended assignment: Crown Victoria = Constable patrol car; Police Car 8 = Inspector patrol car.
- Existing `scripts/world/gcs_police_response.gd` calls `CityVehicleFleet.create_car()`, but a matching `CityVehicleFleet` implementation was not found in the current repository tree inspection.
- Do not mark either police vehicle as integrated or game-ready until both vehicle scenes exist, the fleet implementation instantiates them by role, and Godot import/runtime checks pass.
- No Godot editor/runtime test has been run as part of this audit.


## Police patrol / wanted response coordinator — 2026-12-24

- Added `scripts/world/gcs_police_patrol_director.gd` (`GCSPolicePatrolDirector`).
- Defines a city patrol route for the assigned constable vehicle scene, crime-event reporting, a capped wanted level with decay, and staged response thresholds.
- Stage design: wanted level 1 = one constable patrol car; levels 2–3 = higher constable response stage; levels 4–5 = inspector stage.
- **Integration is not complete:** the two police vehicle scenes are not yet imported and assigned; route waypoint NodePaths and crime-event connections must be configured in the main world scene. The higher-stage response currently exposes stage changes and assignment warnings; it does not yet spawn additional cars or connect to the existing fleet. No Godot runtime test has been run.

## Bodyguard escort system — 2026-12-24

- `scenes/world/player_bodyguard_escort.tscn` is already instanced by `scenes/world/world_root.tscn` as `PlayerBodyguardEscort`.
- `scripts/world/player_bodyguard_escort.gd` now exposes six progression tiers (6, 8, 10, 12, 16 and 20 guards), follow enable/disable commands, formation spacing and catch-up handling.
- Guard visuals are still lightweight procedural block-style placeholders created at runtime. No dedicated high-detail bodyguard GLB models, wardrobe variants, vehicle seating, collision/navigation avoidance or advanced skeletal animation have been integrated.
- The script locates the scene's `PlayerCharacter` node at runtime and uses lightweight transform following. Godot editor import and on-device runtime testing remain pending; do not treat this as a finished visual bodyguard asset pack.


## Force character weapon visuals — 2026-12-24

| Asset / system | Repository path | Status | Remaining validation |
|---|---|---|---|
| AK47 visual prop source | `AK47.blend` | Present in repository; referenced by `scripts/animation/gcs_force_weapon_attachment.gd` as the preferred visual prop source | Godot/Blender import must produce a PackedScene; inspect scale, orientation, materials and hand alignment |
| Glock17 source archive | `Glock17.rar` | Present in repository; archive not extracted or inspected | Extract and convert the model to a Godot-supported scene before use |
| Combat animation archive | `Motifect_combat_complete_v1_0.zip` | Present in repository; archive not inspected for rig compatibility | Inspect clips and retarget only compatible non-graphic character animations |
| Force weapon attachment manager | `scripts/animation/gcs_force_weapon_attachment.gd` | Added and connected as a child of WorldRoot; scans force-role character skeletons and attaches the AK47 scene to a matching right-hand bone | Runtime scan, imported model loading, actual force character coverage and hand alignment are not yet tested |

**Important:** The attachment manager is a visual integration scaffold, not proof that every Police, Army, Navy or Commando character currently has a visible gun. Navy/Army/Commando character scenes are not all present or verified in the current world scene. Do not mark this feature complete until the models are imported, attached in Godot, visually inspected and tested.


## Weapon HUD catalogue and Navy ship equipment request — 2026-12-24

- Updated `scripts/player/mobile_hud.gd` with named inventory wheel entries: FIST, AK47, GLOCK17 and GRENADE. Selecting the GRENADE slot routes the HUD action to a separate `grenade_pressed` signal; the game-side grenade inventory/effect handler is still pending.
- Added a Navy ship equipment catalogue label for RPG-7 in the HUD script as a design identifier only. No RPG-7 model file was found in the current repository tree scan, so no ship-mounted RPG-7 visual has been integrated.
- `AK47.blend` exists as a source file, but it is not confirmed to import as a Godot PackedScene. `Glock17.rar` exists as an archive, not an imported pistol scene.
- The current weapon attachment manager attempts to use the AK47 source as a generic visual prop for matching force-role skeletons. It does not yet provide distinct per-role AK47/pistol assignments, and character coverage is not verified.
- Army/Navy character scene files are not currently confirmed in the world scene. Police GLBs and the bodyguard escort scene exist, but their exact hand-bone compatibility is untested.
- Do not treat the weapon wheel labels, grenade signal or RPG-7 catalogue entry as a functioning inventory, grenade mechanic or mounted ship weapon until the corresponding models, handlers and Godot runtime checks are completed.


## Mobile weapon HUD — 2026-12-24

- Expanded `scripts/player/mobile_hud.gd` weapon wheel from four generic quadrants to five named slots: Fist, Pistol, AK-47, RPG-7 and Grenade.
- Added a query method for the selected weapon name and a setter for per-slot availability. Unverified models are shown as unavailable until their import/attachment is validated.
- Current default availability is Fist only. Pistol, AK-47, RPG-7 and Grenade remain listed but locked because the Glock archive has not been extracted, AK47.blend is not yet a verified Godot PackedScene, and separate RPG-7 / grenade model files have not been found in the current repository tree.
- The weapon wheel emits the existing `weapon_selected(slot)` signal. This does not yet connect to a complete weapon inventory, character hand props, grenade action, projectile visuals, or Navy ship equipment.
- The current player mobile HUD is not a separate Navy crew HUD. Navy ship visual equipment and crew loadouts still need their own scenes and verified source models.
- No Godot runtime or Android HUD test has been run for this change.


## Expanded force and aircraft visual loadouts — 2026-12-24

- Added `scripts/animation/gcs_vehicle_visual_equipment.gd` and registered it under `WorldRoot`. It looks for explicitly named equipment mount nodes under Missouri/ship and F-104/fighter roots, then attaches an assigned imported PackedScene as a static visual prop. It does not simulate firing, guidance or combat operation.
- Expanded `gcs_force_weapon_attachment.gd` to classify Player, Police, Army, Navy and Commando character rigs separately and use role-specific imported scene exports/candidate paths.
- Confirmed the repository includes `AK47.blend`, `Glock17.rar`, `Missouri2.fbx` and `f104starfighterexport.fbx`. The combat ZIP's central directory was inspected: it contains character animation FBX/BVH clips only, not weapon or missile models.
- No standalone RPG-7, grenade or fighter-jet missile model was found by repository filename audit. `Glock17.rar` remains unextracted, and `AK47.blend` is not a verified Godot PackedScene.
- **Not yet visually loaded in-game:** hand props, Missouri deck prop and F-104 external stores. The new managers need imported PackedScenes and correctly named hand/mount nodes in the source rigs. The Missouri and F-104 FBX files are source assets only; neither is yet instantiated in `world_root.tscn`.
- These are implementation hooks only, not a completed loadout. Full-game testing remains deferred until the project-wide integration pass.


## Angel Valley military base and AI presence — 2026-12-24

- Added `scenes/world/angel_valley_military_base.tscn` and instanced it in `scenes/world/world_root.tscn` at an outskirts location (`520, 0, -420`).
- The base scene currently contains squad spawn and patrol route markers only. **It does not yet contain finished barracks, hangars, watchtowers, gates, terrain dressing or military vehicles.** Those require actual environment assets; no placeholder building meshes were added.
- Added `scripts/world/gcs_military_presence_director.gd`. It supports a configurable six-soldier default squad, patrol waypoints, alert/reset state, and distance-based activation/deactivation so distant soldiers do not consume continuous processing.
- The repository also contains `privage+military+contractor.fbx`, a candidate military-character source. It has not yet been imported/rig-checked/exported as a Godot `PackedScene`, and is not assigned to the director. No verified army soldier scene is currently assigned, so soldiers will not visibly spawn yet. The script is an AI integration foundation, not a completed army.
- Patrol movement is simple waypoint movement. Navigation avoidance, combat animation, squad command behavior, vehicle boarding, base security props and army character visuals remain pending.
- Full Godot scene import, path validation, runtime testing and Android performance checks are deferred to the agreed full-game test pass.


## Angel Valley city rebuild (2026-12-24)

| Component | Repository path | Status | Notes |
|---|---|---|---|
| Replacement city generator | `scripts/world/angel_valley_rebuild.gd` | Added and connected to WorldRoot | Procedural terrain, road grid, waterway, bridge forms, round/tapered building masses, layered trees, distant hills and street furniture. Uses PlaneMesh, CylinderMesh and SphereMesh rather than BoxMesh. |
| Replacement city scene | `scenes/world/angel_valley_rebuilt_city.tscn` | Added and instanced | New city scene is now the active city environment in `scenes/world/world_root.tscn`. |
| Legacy city scenes/scripts | `city_roads`, `city_downtown`, `city_suburbs`, `city_outer_world`, `city_river_bridge`, `city_mountains_waterfall`, `city_signature_district`, `city_boutique_district` | Disconnected from WorldRoot; retained temporarily | Keep until the replacement is validated in Godot and all cross-references are checked. Do not delete before that validation. |
| Visual quality validation | Godot 4.3 runtime/device test | Pending | No runtime render, mobile performance test, water shader validation, or final GTA V-level quality claim has been made. Procedural geometry is a new foundation, not a substitute for detailed authored city assets. |


## Angel Valley rebuild progress — 2026-12-24

- Active WorldRoot continues to instance scenes/world/angel_valley_rebuilt_city.tscn; player, villa, NPC, vehicle, police, bodyguard, map, navy, equipment and military-base scene references were preserved.
- scripts/world/angel_valley_rebuild.gd now includes a more detailed procedural residential facade pass (stone base, fascia, roof eaves, framed/inset windows, entrance portico, steps, chimney and garden posts).
- Added a coastal district foundation with bay water surface, sand strip, Marine Drive promenade and carriageway, sea wall, railings, palm rows, breakwater arms, plus park benches, walkway, lawn, lamps, roundabout islands and pedestrian-crossing markings.
- Removed the old duplicate flat GroundMesh from world_root.tscn so it no longer visually overlaps the replacement terrain surface. The existing ground collision remains.
- Static source inspection only. No Godot editor/runtime render, water shader validation, collision walk-through, Android import or frame-rate test has been run. Coast/water is currently a visual foundation, not a finished swimmable/boat-ready system. Procedural building forms still need substantial architectural refinement and performance optimization for 4 GB Android devices.


## Real 3D landmark preservation — 2026-12-24

- Historical correction: the current checkout does not contain `scenes/world/city_boutique_district.tscn`; the earlier note claiming it was reconnected and had seven placements was inaccurate for this repository state.
- Kept `VillaHomeAssembly` and `VillaCourtyard` active in `WorldRoot`; `villa_exterior.glb`, `villa_interior_blockout.glb` and `pool_and_swing_area.glb` were not removed or overwritten.
- The rebuilt procedural city remains an additional environment layer; it is not permission to delete authored 3D buildings or other uploaded models. Any future asset cleanup must first verify scene references and model contents.
- The active city generator now imports the root-level boutique GLB once and reuses its shared geometry/material resources in ten named placements. Each placement adds a separate shop interaction and sign; Godot loading, fit/collision, road clearance and Android rendering remain unverified.


## Angel Valley expansion pass — 2026-12-24

- Expanded `scripts/world/angel_valley_rebuild.gd` with outer-town road corridors, a separate rural village cluster with varied house dimensions and tile-roof silhouettes, cultivated field patches and tree belts.
- Added a western-outskirts airport foundation (runway, taxiway, centerline lights and terminal mass), a northern rail corridor with station platforms/concourse, and a coastal harbour with five piers and a lighthouse landmark.
- These are procedural scene elements generated by code, not imported authored GLB buildings. The previously connected hero villa and seven boutique GLB instances remain separate and untouched.
- This is still an in-progress world build. The airport, station, village and harbour need Godot visual inspection, collision/scale review, road connectivity, and Android performance testing. Procedural architecture is not equivalent to GTA V-level authored graphics.


## Angel Valley visual-quality pass — 2026-12-24

- Replaced the single flat terrain plane plus scattered hill blobs with a tessellated 72×72 valley terrain mesh. The central urban area remains comparatively level while the outskirts gain broad, subtle elevation variation.
- Added a lightweight animated spatial water shader for the river and waterfall pool surfaces, with moving wave displacement, colour variation and view-angle highlights.
- Added a vertical cascade mesh at Angel Falls and enlarged the plunge-pool footprint.
- Corrected terrain triangle winding so generated normals face upward.
- Existing villa, boutique GLB placements, character/vehicle systems and other imported assets were not removed or replaced.
- These changes are source-level only. Shader compilation, terrain appearance, water transparency, frame rate, collision alignment and Android rendering still require Godot/device validation. They are not proof of final high-end graphics or release readiness.


## Architectural replacement pass — 2026-12-24

- Reworked the active Angel Valley generator's downtown towers, residential houses and outer-village houses. Their main structures are now custom SurfaceTool architectural meshes with separate facade surfaces, framed window bays, glass panes, roof slopes, podiums/crowns and entrance details rather than the earlier round cylinder/sphere building silhouettes.
- The active city generator does not instantiate BoxMesh geometry. The new building shells are authored from custom mesh triangles; existing imported villa and boutique GLBs remain preserved and connected.
- The old `city_signature_district` and other legacy city scripts remain disconnected from WorldRoot; they are retained pending a reference audit rather than deleted blindly. Their presence in the repository does not mean they are part of the active rebuilt city.
- This is a procedural architecture pass, not a claim that every building is a unique hand-authored photorealistic asset. Detailed texture maps, authored GLB landmarks, LODs, collision/road clearance, Godot import/render validation and Android performance checks remain outstanding.


## Expanded cinematic wilderness and terrain pass — 2026-12-24

- Expanded the generated valley terrain footprint from 2.6 km square to 4.2 km square, increased terrain tessellation, and expanded the world ground-collision plane to match.
- Added a batched MultiMesh forest belt with 520 planned tree placements and a separate batched canopy/trunk mesh, plus woodland boulders. Batching avoids creating hundreds of independent tree nodes.
- Replaced the soft sphere-based distant mountain silhouette with custom faceted rock-peak meshes, layered ridgelines, eastern cliff peaks, a dark ravine around Angel Falls and stepped waterfall pools.
- Added subtle world fog and glow settings for a more cinematic atmospheric distance effect.
- The expanded wilderness is still procedural geometry and stylized material work. It is not scanned photogrammetry or a collection of unique authored mountain/forest GLBs. The 4 GB Android performance, fog/glow cost, terrain collision alignment and Godot shader/render result must be checked in the agreed final test pass.


## Maharaja hill-fortress ruin landmark — 2026-12-24

- Added `_build_royal_ruin_castle()` to the active Angel Valley city generator and called it after the mountain range pass.
- Created a remote northern summit landmark with a rocky crown, stone curtain walls, four round bastions, a layered royal keep, gatehouse, dark empty openings, broken battlements, a collapsed wall breach and scattered masonry.
- Added an old switchback stair approach and sparse cold-blue window/gate lights intended to create an eerie silhouette after dark.
- This is a new procedural landmark, not an imported historical fort asset or a photorealistic scanned monument. Its exact mountain/terrain fit, stair traversal, lighting at night, collision and mobile rendering still require Godot validation. Existing villa, boutique and uploaded 3D assets remain untouched.


## Angel Bay beach life and coastal pedestrian pass — 2026-12-24

- Added seven small beach-service kiosks, shaded umbrella clusters and sun-lounger areas along the existing sand strip. The additions sit beside the existing Marine Drive promenade, carriageway, sea wall, palms and bay.
- Re-routed the existing 36 tourist NPCs to the Angel Bay beach and Marine Drive promenade. The lightweight crowd includes an even male/female visual variation, with varied casual warm-weather clothing (shirts/shorts and longer summer tunic/dress silhouettes), plus some daypacks.
- Reused the existing crowd scene and animation loop; no separate 36-character imported model pack was created. These are procedural low-detail NPC visuals, not the previously uploaded high-detail GLB characters.
- Kept the existing 42 pedestrian crowd, 36 tourist count, hero villa, boutique GLBs and other uploaded assets intact.
- Static source changes only. Godot parser, NPC movement/foot placement, kiosk appearance, lighting and 4 GB Android performance have not been runtime-tested. The beach visitors are visual ambient citizens, not full conversational AI agents.


## Maharaja hill-fort redesign — 2026-12-24

- Expanded the existing hilltop ruin toward a jungle-ruin stone-fort aesthetic: layered hand-cut masonry courses, broken battlement teeth, a ruined royal arcade with stone pillars/capitals, exposed collapsed hall ribs, an outer ruined gate tower and cliff lookout remnants.
- Replaced the previous short stair sequence with a longer winding mountain approach (64 stone tread segments), irregular loose-rock accents and corresponding static collision shapes.
- Kept the fort as a weathered ruin rather than a restored palace. Existing castle summit, gatehouse, bastions, rubble, haunted window lights and surrounding mountain assets remain.
- Static source update only; Godot parser, path traversal, collision alignment, lighting and Android performance are not runtime-tested. Geometry remains procedural and is not a scanned or imported photorealistic asset.


## Fort + outer city expansion — 2026-12-24

- Added a second jungle-ruin detail pass around the existing Maharaja hill fort: three broken outer retaining-wall terraces, two old stone ravine spans, monumental gate fragments, hanging jungle vines, courtyard pillars/altar and an eerie green-blue ruin beacon.
- Retained the existing summit fortress, bastions, gatehouse, ruined palace, cliff stair route and haunted blue window lighting. The winding approach remains traversable in intent; actual player traversal and collision alignment still require Godot testing.
- Extended Angel Valley with two outer residential neighbourhood corridors, additional individually detailed houses, a six-bay old-town market arcade, a civic hall and a bus terminal.
- Existing imported villa, boutique and other landmark assets are untouched.
- Geometry is procedural scene generation; this is not a photorealistic imported castle/building pack. Static source edits only; Godot parse/runtime and Android performance have not been verified.

## Angel Valley terrain detail pass

- The generated valley floor now uses a 192 × 192 tessellated grid (up from 112 × 112) and an additional low-amplitude terrain variation layer to reduce broad faceting.
- This is a procedural terrain-detail improvement, not a replacement for authored rock/cliff meshes or imported landscape assets.
- Godot editor parsing, visual inspection, collision alignment, and Android performance still require runtime validation.

## New Angel Valley vehicle and visual asset batch — 2026-12-25

| Asset | Repository path | Status | Integration |
|---|---|---|---|
| ORCA fighter jet | `ORCA_4.5GEN_JET.fbx`, `converted_assets/ORCA_4.5GEN_JET.glb` | FBX source and converted GLB present | Phone and Ocean Defence references now use `converted_assets/ORCA_4.5GEN_JET.glb`; runtime scale, materials and flight behavior remain unverified |
| RPG-7 visual prop | `RPG-7_fbx.rar` | RAR archive present (3.4 MB); conversion requested to `converted_assets/RPG7_visual.glb` | Visual-only prop; no firing, aiming or projectile behaviour |
| V-07 armored utility vehicle | `V-07_Armored_Vehicle_obj.zip` | ZIP archive present (1.4 MB); conversion requested to `converted_assets/V07_Armored_Vehicle.glb` | Added to phone Aircraft/Special Vehicles list after conversion; display/spawn only until vehicle controls are implemented |
| Range Rover Sport 2018 | `Range+Rover+Sports+2018+(.FBX).zip` | ZIP archive present (23.9 MB); conversion requested to `converted_assets/Range_Rover_Sport_2018.glb` | Added to phone Cars list and ambient traffic rotation after conversion |
| M4 model | No matching M4 file found in the current GitHub tree | Missing / not verified | Do not substitute the existing `82-ar_15.rar`; that archive is named AR-15, not M4 |

The conversion workflow was extended to extract and convert the three archives and the ORCA FBX. Conversion, Godot import, visual appearance, vehicle physics, NPC occupancy and Android performance remain pending verification. Phone delivery currently instantiates a vehicle model; it does not by itself make the player vehicle drivable. Ambient traffic follows its existing scripted route system, but visible NPC driver seating is not yet confirmed.

## Weapon assets and presentation — 2026-12-25

| Asset | Repository path | Source / status | Integration |
|---|---|---|---|
| Glock 17 | `assets/weapons/glock17.glb` | Converted from `Glock17.rar`'s FBX payload; source/license and Godot visual import still need verification | Player, police and selected city-citizen visual prop |
| AK-47 | `assets/weapons/ak47.glb` | Converted GLB already present under `converted_assets/`; original `AK47.blend` retained | Army base guards and alternating Navy crew |
| M4 slot model | `assets/weapons/m4.glb` | Converted from `82-ar_15.rar`; source is an AR-15 model, used as the game's M4-slot visual | Special commandos and alternating Navy crew |
| RPG-7 | `assets/weapons/rpg7.glb` | Converted GLB already present under `converted_assets/` from `RPG-7_fbx.rar` | Player slot and army units tagged at watchtower spawn markers |
| Grenade fallback | `assets/weapons/grenade.glb` | Generated compact low-poly placeholder; replace with a verified sourced model if desired | Player slot, visual only |

The mobile radial selector now has six slots and connects to the player hand attachment and arm-pose system. Firing triggers a short visual-only arm/weapon recoil; no bullets, projectiles or damage are implemented. The force-attachment manager reads role metadata and falls back to simple meshes if an imported prop cannot load. City crowd weapon assignment is randomized at approximately 20%. The current military base scene has no watchtower geometry or named watchtower spawn markers, so the RPG-7 assignment is available to appropriately tagged future tower guards rather than a currently modeled tower post. Validate the GLBs, bone poses and weapon transforms in Godot 4.3 and on Android before release.
