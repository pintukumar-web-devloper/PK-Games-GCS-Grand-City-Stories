# GCS — Grand City Stories

**PK Games** · Created by Pintu Kumar  
**City:** Angel Valley  
**Tagline:** The City Never Sleeps

GCS is an original Android open-world game project built with Godot 4.x. The project targets landscape 16:9 and uses the Compatibility renderer as its initial mobile baseline.

## Current milestone: opening flow

The repository now contains the connected first-screen flow:
1. PK Games opening splash.
2. Angel Valley sunrise intro loading screen.
3. Angel Valley city-view main menu.
4. Four mission preview entries.
5. Settings for movement joystick style, vehicle steering style, and graphics preset.
6. Separate in-car city loading presentation after Play.
7. A clearly marked temporary world presentation screen.

The loading bars in this milestone are presentation progress indicators. They do not represent streamed 3D city assets yet. The mission entries are previews, not playable missions. The world screen is a placeholder until the Angel Valley 3D environment is built.

## Open in Godot

1. Download the repository ZIP from GitHub.
2. Extract it.
3. In Godot, import the folder containing `project.godot`.
4. Run the project.

## Project structure

- `assets/characters/hero/` — current user-provided hero model.
- `assets/ui/backgrounds/` — original SVG backgrounds for sunrise, city menu, and in-car loading.
- `assets/ui/branding/` — PK Games logo artwork.
- `scenes/` — boot, loading, menu, player, and world scenes.
- `scripts/` — autoloads, UI flow, player, and world scripts.
- `docs/` — architecture, roadmap, and 3D asset handoff notes.
- `ASSET_MANIFEST.md` — asset provenance and license tracking.

## Honest status

This milestone is a visual/navigation foundation, not the finished game. The 3D city, player gameplay, traffic, NPCs, vehicles, and playable missions are future milestones. Android device testing is still required before calling this milestone verified on hardware.
