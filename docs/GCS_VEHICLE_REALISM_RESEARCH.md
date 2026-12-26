# GCS Vehicle Realism Research

Updated: 2026-12-26

## Identifiable imported road vehicles

| In-game model | Reference facts | Current game tuning |
| --- | --- | --- |
| Range Rover Sport 2018 | The 2018 manufacturer brochure lists 130 mph (about 209 km/h) for the V6 Supercharged reference configuration and 0–60 mph in 6.8 s. The repository asset does not confirm the exact trim. | 210 km/h cap; 4.0 m/s² game acceleration estimate. |
| Mercedes-Benz GLS 580 | Mercedes-Benz Media lists a GLS 580 4MATIC reference with 3,982 cc V8, 380 kW / 517 hp, 730 Nm, 0–100 km/h in 4.9 s and 250 km/h top speed. The repository asset does not identify model year, so this is a reference tune, not an exact asset-year match. | 250 km/h cap; 5.7 m/s² game acceleration estimate. |

## What the controller currently simulates

- The player-driven controller remains a lightweight CharacterBody3D arcade model, not a complete drivetrain / tyre / suspension simulation.
- Acceleration now tapers as the vehicle approaches its configured top-speed cap. Per-model acceleration and braking estimates can be tuned from the phone vehicle spawner.
- Braking and coasting values are game-side tuning values, not measured stopping-distance matches.
- Engine audio is generated procedurally with AudioStreamGenerator; it is not a recorded Range Rover or Mercedes engine recording.
- The two side mirrors are live HUD camera views. Their camera positions are now derived from each imported model's mesh bounds, approximating left/right mirror placement. They are still not verified 3D mirror housings or mirror-surface cameras.
- The current generic / fictional models (Black Car, Luxury Limousine, GT Race Car, Supercar) do not have verified real-world trims or manufacturer performance data in the repository. Their caps are game balancing values, not real specifications.
- Ambient traffic includes procedural placeholder vehicles; those are visual traffic, not the player-driven physics model.

## Sources

- 2018 Range Rover Sport manufacturer brochure (performance table): https://s3.amazonaws.com/cdn.autoipacket.com/brochures/land%20rover/2018/2018-land_rover-range-rover-sport.pdf
- Mercedes-Benz Media, GLS model data (GLS 580 4MATIC): https://media.mercedes-benz.com/en/article/11c23fab-c5dd-4db3-b724-83bb096c5886
- Godot 4 VehicleBody3D documentation: https://docs.godotengine.org/en/stable/classes/class_vehiclebody3d.html. The built-in raycast vehicle system is documented, but Godot notes known issues and does not claim it is a fully realistic vehicle simulation.