# Villa Build Status

## Generated modules

| Module | Reference image | 3D model | Godot integration |
|---|---|---|---|
| Double-height staircase foyer | Complete | GLB generated | Pending repository import, scale and collision checks |
| Attached four-car garage | Complete | GLB generated | Pending repository import, scale and collision checks |
| Existing exterior villa | Previously created outside this repository | Original GLB not present in the current repository | Cannot align or merge until the source model is available |
| Existing interior blockout | Previously created outside this repository | Original GLB not present in the current repository | Cannot align or merge until the source model is available |

## Integration rules

- Keep foyer and garage as separate modules until their real dimensions and pivots are checked.
- Use `scripts/world/villa_asset_mount.gd` as the safe optional GLB mount point.
- Put generated GLBs under `assets/environment/villa/` using the target filenames in `ASSET_MANIFEST.md`.
- Add collision separately from visual geometry; do not assume generated meshes have usable gameplay collision.
- Do not mark the house complete until the original exterior/interior are present, all modules are aligned, doors and stairs are traversable, and the Godot scene is tested.

## Current limitation

Both new GLB models have been generated, but neither has been committed into this repository yet. The connected GitHub actions available in this workflow can create and update UTF-8 text files, but do not expose a binary GLB upload action. The old exterior and blockout models are also absent from the repository. The generated models therefore remain separate assets until they can be imported and aligned in the project.
