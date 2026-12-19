# Villa Build Status

## Available source assets

The following source models have been recovered from the ChatGPT file library and are available in the working session, but are **not yet stored in this GitHub repository**:

| Source model | Intended repository path | Current condition |
|---|---|---|
| Existing exterior villa | `assets/environment/villa/villa_exterior.glb` | Original GLB recovered; interior alignment and import checks pending |
| Existing interior blockout | `assets/environment/villa/villa_interior_blockout.glb` | Original GLB recovered; simple blockout, not a finished realistic interior |

## Generated modules

| Module | Reference image | 3D model | Godot integration |
|---|---|---|---|
| Double-height staircase foyer | Complete | GLB generated | Pending repository import, scale and collision checks |
| Attached four-car garage | Complete | GLB generated | Pending repository import, scale and collision checks |

## Integration rules

- Preserve the existing exterior and interior source models; do not rebuild the house from scratch.
- Keep foyer and garage as separate modules until their real dimensions and pivots are checked.
- Use `scripts/world/villa_asset_mount.gd` as the safe optional GLB mount point.
- Store the four modules under `assets/environment/villa/` using the target filenames above and in `ASSET_MANIFEST.md`.
- Add collision separately from visual geometry; do not assume generated meshes have usable gameplay collision.
- Do not claim the modules are merged or the house is complete until the files are in the repository, dimensions and pivots are aligned, doors and stairs are traversable, and the Godot scene is tested.

## Current limitation

The source GLBs and the two generated module GLBs are available outside the GitHub repository. The connected GitHub actions can create and update text files and Git objects, but the current workflow does not provide a direct local-file-to-repository binary transfer. Therefore the GLBs have **not** been uploaded or merged yet. The asset paths below are planned paths, not claims that the files already exist in GitHub.
