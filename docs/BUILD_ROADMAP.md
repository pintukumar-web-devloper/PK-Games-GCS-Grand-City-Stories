# GCS — Grand City Stories: Build Roadmap

## Project identity
- Studio: PK Games
- Game: Grand City Stories (GCS)
- City: Angel Valley
- Credit: Created by Pintu Kumar
- Tagline: The City Never Sleeps
- Target: Android, landscape 16:9, Godot 4.x, Compatibility renderer.

## Build rule
Do not ask the player to download or test intermediate ZIPs. Build and review the integrated repository first. A milestone is ready for device testing only after its scenes, scripts, resources, and dependencies are connected and checked together.

## Milestone 0 — Project foundation
- Stable folder structure, project settings, autoloads, scene flow.
- Asset manifest and licensing/source records.
- Static checks for scene paths, script references, signal names, and resource paths.
- No claim of device validation until it is actually run on Android.

## Milestone 1 — Visual identity and menus
- PK Games opening logo over a cinematic Angel Valley sunrise.
- Loading presentation over a cinematic sunset.
- Main menu over a full Angel Valley city vista.
- Exactly three primary menu actions: Play, Missions, Settings.
- Play transition presentation: cinematic sunrise viewed from inside a car.
- All screens remain landscape 16:9.

Acceptance: every menu action works; no placeholder-only button; all backgrounds use approved original/licensed assets.

## Milestone 2 — Angel Valley world
- Districts: Downtown, Residential, Commercial, Industrial.
- Road network, intersections, sidewalks, parks, street furniture, lighting, landmarks.
- Modular environment streaming and level-of-detail strategy for mobile.
- Day/night cycle: sunrise, day, sunset, night.
- Integrate user-created 3D assets only after checking scale, origin, orientation, materials, collision, and license/source.

Acceptance: connected explorable world with clear routes and distinct districts; not a flat plane or cube-block placeholder.

## Milestone 3 — Player and mobile controls
- Original hero model and animation controller.
- Third-person follow camera; touch-drag camera control.
- Left virtual joystick and contextual action controls.
- Landscape-only UI safe areas and responsive scaling.

Acceptance: player can move, turn, jump/interact as designed, and camera remains controllable on touch.

## Milestone 4 — Vehicles
- Vehicle controller and enter/exit flow.
- Two vehicle camera views.
- Live rear-facing camera views rendered in car and motorcycle side mirrors.
- Moving vehicles (cars, bikes, trucks, tractors, and military vehicles) leave a visible trail behind their wheels; tune the effect to the vehicle speed and driving surface.
- Vehicle HUD, speedometer, garage, spawn/restore.
- Add vehicles in tested batches; prioritize the initial Fortuner and one bike before expanding the fleet.

Acceptance: stable driving, collision, camera, live side-mirror views, and touch controls on target Android hardware; wheel trails respond to motion and driving surface without excessive mobile rendering cost.

## Milestone 5 — Gameplay systems
- Missions and story progression.
- Save/load profile.
- NPC pedestrians and traffic with bounded mobile budgets.
- Police/wanted gameplay system.
- Phone UI, map/minimap, outfits, garage and settings.
- Bodyguard system only after core gameplay and performance are stable.

Acceptance: one complete playable mission loop, persistent progress, and no broken menu destinations.

## Quality and performance rules
- Target the OPPO K14x 5G as the initial performance reference, without assuming a guaranteed frame rate.
- Use LOD, occlusion, instancing, texture budgets, and district streaming where appropriate.
- Prefer original or properly licensed assets; record source and license in ASSET_MANIFEST.md.
- Do not promise GTA V visual fidelity. Aim for the best stable visual quality supported by the device.
- Every milestone must be integrated into the same project, not delivered as disconnected demos.

## Current honest status
The repository currently contains an early Godot prototype: basic boot/menu scenes, a simple world scene, player controller, and one hero GLB. It is not yet a complete city or a complete game. The next work is to build the connected foundation and then integrate city assets in the world milestone.
