# GCS Vehicle Realism Research

Updated: 2026-12-25

This inventory distinguishes real, identifiable vehicles from generic or fictional assets. A filename or visual resemblance is not enough to establish a vehicle's exact year, trim, engine, performance, or sound.

## Identifiable road vehicles

| In-game / asset name | What can be identified | Verified reference data | Game integration status |
| --- | --- | --- | --- |
| Range Rover Sport 2018 | Asset and manifest identify a 2018 Range Rover Sport; exact trim is not confirmed by the repository. | Car and Driver's 2018 SE V6 Supercharged reference lists a 3.0 L supercharged V6, 340 hp, 332 lb-ft, and 8-speed automatic. These figures describe that trim, not every 2018 Sport. | GLB is in `converted_assets/`; phone Cars panel and ambient traffic point to its actual filename. Phone-spawned vehicle is drivable with prototype settings. |
| Mercedes-Benz GLS 580 | The model name is identifiable, but its model year and trim configuration are not recorded. | Mercedes-Benz's current GLS 580 reference lists 530 hp, 553 lb-ft, and 0-60 mph in 4.6 seconds. Do not apply these as the uploaded model's exact values until its model year is confirmed. Car and Driver's 2025 reference differs (510 hp, 538 lb-ft), illustrating why year/market/trim matter. | Model is listed in the phone Cars panel and ambient traffic. Phone-spawned vehicle is drivable with prototype settings. |
| Ford Crown Victoria Police Interceptor | The converted asset is named for this police vehicle; model year and powertrain variant are not recorded. | No exact year-specific performance values are assigned in this research. Police Interceptor calibration and model year must be identified before setting speed, torque, gearing, or sound. | Converted GLB exists, but the police response currently uses procedural cars; full Crown Victoria vehicle integration is pending. |
| Police Car 8 | Asset is identified only by the source-pack name, not a confirmed real make/model. | Real-world specs cannot be assigned from the current evidence. | Converted assets exist; not confirmed as an in-game drivable police car. |

## Generic, fictional, or not-yet-identified vehicles

- `black-car.glb`, `luxury-limousine.glb`, `gt-race-car.glb`, and `supercar.glb` are generic asset labels. They do not establish a real make/model or exact powertrain.
- `race-sport-bike.glb` is a generic sport-bike asset; its make, displacement, year, and engine layout are unconfirmed.
- `V-07_Armored_Vehicle` is a fictional/asset-specific armored-vehicle name, not a verified production vehicle.
- `r8.glb` suggests an Audi R8 but the asset's provenance/model year and current gameplay use are not confirmed. Do not attach exact R8 specifications until the model is inspected and its source verified.
- `city_vehicle_fleet.gd` generates 60 procedural car labels and 20 procedural bike labels. These are visual archetypes, not 80 separate real-world models; assigning each a real manufacturer's specifications would be misleading.
- The repository contains additional boats and aircraft. They are outside the road-car list and need their own asset identification before realistic performance/audio profiles are assigned.

## Sound and handling requirements

No vehicle engine, tire, transmission, or road-surface recordings are currently assigned to the listed cars. A car's real sound changes with engine type, RPM/load, exhaust, microphone position, and cabin/exterior perspective. A single loop cannot accurately represent all of those states.

For a vehicle that has a verified model and licensed recordings, implement layered engine audio driven by RPM/throttle, plus gear-change, tire/road, braking, and pass-by layers. Each vehicle should have its own sound profile. Use recordings made for the project or assets with explicit redistribution/game-use rights; a public video or manufacturer promo is not automatically licensed for a game.

Handling should likewise be calibrated from a confirmed year/trim: mass, power/torque curve, gear ratios, drivetrain, tire grip, suspension, steering response, and braking. Published 0-60 figures and top speed are reference points, not substitutes for a complete in-game torque curve. Do not invent exact speed or engine sound for generic cars.

## Current prototype implementation

- Phone-spawned road cars and bikes now use `scripts/world/gcs_drivable_vehicle.gd`, with keyboard (WASD/E/Space) and touch joystick/RUN/BRAKE/ENTER/EXIT controls, collision, a speed readout, synthesized RPM-responsive engine tone, and wheel dust while moving.
- Driving mode displays two live rear-side camera views as left/right HUD mirror panels. The feed resolution is 224×126 and updates periodically to limit mobile rendering cost. They are camera feeds, not textures applied to the individual vehicle mirror meshes; imported models do not share a verified mirror mesh/material convention.
- HUD mirror panels are larger and placed at the upper-left and upper-right edges for a more cinematic cockpit-style layout.
- Rear-wheel particles emit brown dust on unpaved/off-road surfaces. A separate grey tire-smoke plume is emitted on paved surfaces only during the game's high-speed drift state.
- Speed limits and cylinder counts chosen for the prototype are gameplay tuning presets, not verified real-vehicle performance or recorded engine sounds. The current audio is procedural synthesis, not a licensed recording; suspension travel, gear-specific torque curves, and tire audio are not implemented.
- The prototype does not change ambient traffic or police-response cars into player-drivable vehicles.
- The controller remains a simplified `CharacterBody3D` arcade controller. The new lateral slide is an authored game effect, not physically validated tire dynamics; suspension travel, differential/drivetrain simulation, and calibrated per-gear torque curves are still not implemented. Real-world speed figures remain unverified for generic assets.
- Added a stylized high-speed arcade drift state for cars only: the game requires at least 18 m/s (64.8 km/h), steering input, and handbrake input (keyboard Shift or the mobile BRAKE / DRIFT control while steering). It adds lateral slide, a controlled yaw boost, and grey tire smoke on paved surfaces. This is a fictional game mechanic, not a real-world driving guide or a validated vehicle dynamics simulation.

## Sources

- [Car and Driver — 2018 Land Rover Range Rover Sport SE V6 Supercharged specs](https://www.caranddriver.com/land-rover/range-rover-sport/specs/2018/land-rover_range-rover-sport_land-rover-range-rover-sport_2018)
- [Mercedes-Benz USA — GLS SUV models and current GLS 580 figures](https://www.mbusa.com/en/vehicles/class/gls/suv)
- [Car and Driver — 2025 Mercedes-Benz GLS 580 specs](https://www.caranddriver.com/mercedes-benz/gls-class/specs/2025/mercedes-benz_gls-class_mercedes-benz-gls580_2025)
- Repository asset inventory: `ASSET_MANIFEST.md`, `converted_assets/conversion_inventory.json`, `scripts/world/city_vehicle_fleet.gd`, and `scripts/player/mobile_hud.gd`.

## Limitations

The repository does not document the uploaded GLS year, Crown Victoria year/trim, Police Car 8 real identity, generic car/bike provenance, or licensed vehicle audio. Treat the new driving and synthesized-audio code as an arcade prototype, not a claim of validated real-world handling or authentic vehicle recordings.
