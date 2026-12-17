# GCS 3D Asset Handoff Guide

This document is the checklist for 3D assets created for Angel Valley. It is a preparation guide, not a request to create every asset immediately.

## General export target
- Preferred interchange: glTF Binary (.glb).
- Use metres as the scene unit.
- Keep the model origin/pivot intentional and documented.
- Apply transforms before export.
- Use PBR materials and pack/keep texture references correctly.
- Use clear, stable file names with lowercase letters and underscores.
- Avoid embedding unnecessary cameras, lights, hidden meshes, or unused objects.
- Keep source project files separately when possible.

## Environment assets
Create modular pieces that can be reused:
- Road straight, road corner, T-junction, four-way intersection.
- Sidewalk straight and corner, curb, crosswalk.
- Streetlight, traffic signal, road sign, bench, trash bin, fence.
- Building modules grouped by district style.
- Park trees, shrubs, grass patches, rocks and planters.
- Landmark buildings as separate optimized assets.

## District identity
- Downtown: taller commercial towers, dense street frontage, signage.
- Residential: homes/apartments, local roads, small parks.
- Commercial: shops, showrooms, markets and parking.
- Industrial: warehouses, yards, service roads and utility structures.

## Quality tiers
Prepare a high-quality source asset, but keep the in-game version mobile-ready:
- Prefer efficient topology and clean UVs.
- Use texture atlases/material reuse where practical.
- Avoid excessive 4K textures on small props.
- Provide LOD variants for large or frequently repeated assets when appropriate.
- Keep collision meshes simple and separate from detailed visuals.

## File naming examples
- `road_straight_01.glb`
- `road_intersection_4way_01.glb`
- `building_residential_01.glb`
- `building_downtown_01.glb`
- `streetlight_modern_01.glb`
- `park_tree_01.glb`

## Before asking for a model
The project lead will specify the exact first asset, target dimensions, pivot, intended in-game use, and repository folder. Do not create a large batch of unrelated models before the first integration test.
