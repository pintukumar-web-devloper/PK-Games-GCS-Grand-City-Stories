# GCS — Grand City Stories
## Master Project Architecture

**Studio:** PK Games / PK Studio  
**Creator:** Pintu Kumar  
**City:** Angel Valley  
**Tagline:** The City Never Sleeps  
**Target:** Android, landscape 16:9, touch-first controls  
**Engine decision:** Godot 4.x with GDScript; begin with the Compatibility renderer for broad Android support.

> This is the architecture blueprint, not a claim that a playable game is already complete. Every milestone must be implemented, imported, launched and tested before being called complete.

## Product requirements

- Landscape-only gameplay and menus, 16:9 layout; no portrait screens and no rotate-phone overlay.
- Opening logo: PK Games / GCS, “Created by Pintu Kumar”, over cinematic Angel Valley sunrise.
- Initial loading scene: cinematic city sunset. Main menu: cinematic city background with exactly three primary buttons — Play, Missions, Settings.
- Play loading scene: sunrise viewed from inside a car. Never use plain black backgrounds for these presentation scenes.
- Automatic sunrise → day → sunset → night cycle.
- Original hero character, mix-and-match outfit slots, third-person touch camera; drag to orbit. Two vehicle camera views.
- Open-world districts, authored roads and intersections, sidewalks, varied buildings, landmarks, street props, traffic, pedestrians, police/wanted gameplay, missions, garage, map/minimap, in-game phone, save/load and bodyguard commands.
- Home spawn beside a garage; Fortuner is the initial owned vehicle and can be restored through the garage.
- Vehicle content target: expand toward 30–40 cars plus bikes in tested batches. Named targets include Fortuner, Thar, BMW, Audi, Rolls-Royce and Ninja ZX10R. Seating targets: car 4 total including driver; bike 3 total including rider; helicopter 3 total including pilot.
- Performance must be tuned on the target Android phone; do not load the entire city or all vehicles/NPCs at once.

## Repository layout

```text
project.godot
README.md
assets/
  characters/ vehicles/cars/ vehicles/bikes/ vehicles/aircraft/
  buildings/ city/roads/ city/props/ city/landmarks/
  animations/ audio/music/ audio/sfx/ materials/ ui/ fonts/
scenes/
  boot/ menus/ world/ player/ vehicles/ npcs/ missions/ ui/
scripts/
  autoload/ core/ world/ player/ camera/ input/ vehicles/
  ai/ missions/ police/ progression/ ui/ save/
data/
  vehicles/ districts/ missions/ outfits/ settings/
docs/
  PROJECT_ARCHITECTURE.md
  GAME_DESIGN.md
  ASSET_MANIFEST.md
  TEST_PLAN.md
```

## Runtime ownership

Autoload services:
- **GameState:** game mode, pause state, profile and global signals.
- **SceneFlow:** boot/menu/loading/gameplay transitions.
- **SaveService:** versioned save data and safe writes.
- **AudioService:** music, SFX and volume buses.
- **SettingsService:** graphics, controls, audio and accessibility settings.

Scene sequence: `BootLogo → InitialLoading → MainMenu → PlayLoading → World`. Missions and Settings open panels/submenus while preserving the three-button main menu.

## World systems

- **WorldRoot** owns the active world.
- **DistrictStreamer** loads/unloads authored district scenes around the player.
- **CityLayout** defines designed district, road and landmark placement.
- **RoadNetwork** stores connected road segments and junctions for navigation.
- **BuildingCatalog** maps building IDs to authored scenes/materials.
- **EnvironmentController** manages sky, sun, ambient light and time-of-day.
- **WorldInteraction** handles garage points, mission markers, doors and usable objects.

The city is not a random collection of cubes. Build it from reusable authored buildings, road pieces, sidewalks, props and landmarks placed according to a coherent district plan.

## Player, camera and input

- **PlayerCharacter:** character scene, skeleton, animation tree and interaction points.
- **PlayerInputController:** converts touch/joystick input into movement intent.
- **PlayerMotor:** movement and collision response.
- **PlayerAnimationController:** movement-to-animation state mapping.
- **OutfitService:** compatible clothing, hair and accessory slots.
- **ThirdPersonCamera:** follow, orbit, collision avoidance and pitch limits.
- Mobile HUD: left virtual joystick, right-side camera drag area and contextual action buttons. Respect screen safe areas and support configurable controls.

## Vehicles

- **VehicleRegistry:** vehicle definitions and scene loading.
- **VehicleController:** enter/exit, seats, driver/passenger state and camera mode.
- **VehiclePhysics:** steering, acceleration, braking and collision response.
- **GarageService:** ownership, selection, spawn and return rules.
- **VehicleHUD:** speed and contextual driving controls.

Keep vehicle data separate from UI. Load only the active vehicle and a bounded number of nearby traffic vehicles.

## Simulation and gameplay

- **TrafficDirector:** bounded local traffic following RoadNetwork.
- **PedestrianDirector:** bounded nearby pedestrian population.
- **PoliceDirector:** fictional wanted-state and pursuit behaviours.
- **MissionDirector:** data-driven mission objectives and checkpoints.
- **BodyguardDirector:** follow/hold/vehicle commands with a configurable cap.
- **MapService:** world markers and minimap data.
- **PhoneUI:** shortcuts to implemented in-game systems.
- **ProgressionService:** mission completion, unlocks and owned items.

## Android graphics and performance

Use scalable visual settings: Low / Balanced / High. Apply LOD, occlusion, distance-based visibility, instancing for repeated props, district streaming and texture budgets. Prefer baked lighting where appropriate and limit dynamic shadow-casting lights. Test frame rate, memory use and thermal behaviour on the target phone early.

“HD” quality depends on real 3D models, textures, animation, lighting and device performance; source code alone cannot create finished AAA art assets. Use original or properly licensed assets and record sources/licenses in `ASSET_MANIFEST.md`.

## Milestones and completion gates

**M0 Foundation:** Godot project settings, autoloads, scene flow, landscape settings, input/UI scaling.  
**M1 Presentation:** logo/menu/loading scenes, cinematic sky/time-of-day and first authored district assets.  
**M2 Player:** original character integration, movement, animation, touch camera and HUD.  
**M3 Vehicles:** first car and bike, enter/exit, two camera views, garage and vehicle HUD.  
**M4 City:** road network, authored buildings, landmarks, district streaming and minimap.  
**M5 Simulation:** bounded traffic, pedestrians, police and bodyguards.  
**M6 Gameplay:** missions, save/load, progression and settings.  
**M7 Expansion:** more vehicles, outfits, districts, audio, polish and Android optimization.

For every milestone: check resource paths, parse/import scripts, verify node references, launch the main scene, check landscape layout, then test on Android. Static review is not a substitute for a real device test. Do not call a milestone complete until its tests pass.

## Repository baseline

At the time of this architecture commit, the target repository contained no game project files. This document establishes the plan; it is not a playable build.
