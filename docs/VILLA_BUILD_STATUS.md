# Villa Build Status

## Current work

The villa is being assembled as separate Godot-ready modules rather than regenerated as one replacement house.

| Module | Reference image | 3D model | Godot integration |
|---|---|---|---|
| Double-height staircase foyer | Complete | GLB generated | Pending file import and scale/collision checks |
| Attached four-car garage | Complete | Generation submitted to Hyper3D Rodin V2.5 | Pending result and import |
| Existing exterior villa | Previously created outside this repository | Original GLB not present in the current repository | Cannot align or merge until the source model is available |
| Existing interior blockout | Previously created outside this repository | Original GLB not present in the current repository | Cannot align or merge until the source model is available |

## Integration rules

- Keep the foyer, garage, and other rooms as separate modules until their real dimensions and pivots are checked.
- Use `scripts/world/villa_asset_mount.gd` as the safe optional GLB mount point.
- Place generated GLBs under `assets/environment/villa/` using the target filenames in `ASSET_MANIFEST.md`.
- Add collision separately from visual geometry; do not assume the generated mesh has usable gameplay collision.
- Do not claim the house is complete until the original exterior/interior are present, all modules are aligned, doors and stairs are traversable, and the Godot scene is tested.

## Current limitation

The GitHub connection available for this workflow can create and update UTF-8 text files, but does not expose a binary GLB upload action. The generated foyer model exists as a GLB result, but it has not been committed into this repository. The old exterior and blockout models are also absent from the repository. This status is intentionally explicit so the project does not falsely show an integrated villa.
