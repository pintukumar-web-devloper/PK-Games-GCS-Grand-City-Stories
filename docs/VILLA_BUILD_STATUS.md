# Villa Build Status

## Recovered source assets

The following original GLBs have been recovered from the ChatGPT file library and copied into a local handoff bundle. They are **not yet stored as binary files in this GitHub repository**.

| Source model | Intended repository path | Verified condition |
|---|---|---|
| Existing exterior villa | `assets/environment/villa/villa_exterior.glb` | GLB exists; bounds about 1.885 x 0.977 x 1.604 units |
| Existing interior blockout | `assets/environment/villa/villa_interior_blockout.glb` | GLB exists; 136 mesh objects; bounds about 20 x 15.05 x 6.74 units; basic blockout only |
| Pool and swing area | `assets/environment/villa/pool_and_swing_area.glb` | GLB exists; 124 mesh objects; bounds about 20 x 3.635 x 15 units |

A local handoff archive named `GCS_Angel_Valley_Villa_Assets_Pack.zip` contains these three original GLBs and this status note. It preserves the source models without guessing any placement transforms.

## Generated modules

| Module | Reference image | 3D model | Godot integration |
|---|---|---|---|
| Double-height staircase foyer | Complete | GLB generated on fal | Binary transfer, scale and collision checks pending |
| Attached four-car garage | Complete | GLB generated on fal | Binary transfer, scale and collision checks pending |

## Integration rules

- Preserve the existing exterior and interior source models; do not rebuild the house from scratch.
- Keep foyer and garage as separate modules until their real dimensions and pivots are checked.
- Do not assume the three recovered models share a common scale: the exterior is normalized to a much smaller bounding box than the interior and pool modules.
- Do not guess alignment transforms. A known real-world dimension or verified model scale is required before placing the interior, foyer, garage and pool around the exterior.
- Use `scripts/world/villa_asset_mount.gd` as the safe optional GLB mount point.
- Store the modules under `assets/environment/villa/` using the target filenames above and in `ASSET_MANIFEST.md`.
- Add collision separately from visual geometry; do not assume generated meshes have usable gameplay collision.
- Do not claim the modules are merged or the house is complete until the files are in the repository, dimensions and pivots are aligned, doors and stairs are traversable, and the Godot scene is tested.

## Current limitation

The GitHub connection available in this workflow can create and update text files and Git objects, but it does not provide a direct local-file-to-repository binary transfer. Therefore the GLB files have **not** been uploaded or merged into the GitHub scene yet. The local ZIP is a handoff package, not a GitHub upload or a finished assembled villa.
