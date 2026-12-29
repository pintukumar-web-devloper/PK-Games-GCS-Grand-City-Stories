# Angel Valley City Master Plan and Asset Audit

**Project:** GCS — Grand City Stories
**World:** Angel Valley
**Audit date:** 2026-12-28
**Active world:** `scenes/world/world_root.tscn` → `scenes/world/angel_valley_rebuilt_city.tscn`

This is the implementation map for the existing connected world, not a claim that
the requested finished city or its art assets already exist. Coordinates are
Godot world metres `(x, y, z)`. The district anchors below map requested names
onto the current generated city footprint; detailed authored boundaries,
navigation data, and district streaming are not yet implemented.

## Existing world and preserved systems

`WorldRoot` keeps the player, villa and courtyard, procedural city, NPC crowd,
vehicle fleet, map, police response, military base, wildlife, ocean defence,
bodyguards, dispatch, dialogue, and visual-equipment systems in one scene.
The city generator builds its terrain, roads, bridges, districts, coast,
airport/rail hub, harbour, mountain fort, malls, boutique, and media screens.
The hero mansion and existing city-media manager remain connected.

The city is procedurally generated and stylized. Its generated meshes and shared
materials are not realistic imported building assets, photogrammetry, or proof
of GTA V-level visual quality. The project configuration targets Godot 4.x and
the Compatibility renderer; it declares feature version 4.3, not 4.8.

## District layout

The current map spans roughly 4.2 km across, with the player/villa near the
origin. These anchors give the requested districts clear identities while
retaining the existing world layout. Several are adjacent areas in the same
procedural city rather than separately streamed scenes.

| ID | District | Anchor `(x, z)` | Existing connected foundation | Status |
|---|---|---:|---|---|
| AV-D01 | Angel Valley Downtown | `(0, -350)` | Downtown towers, urban roads, central skyline | Generated, procedural |
| AV-D02 | Royal Heights | `(650, -300)` | Luxury residential neighborhood | Generated, procedural |
| AV-D03 | Grand Business District | `(180, 60)` | Commercial core and tower placements | Generated, procedural |
| AV-D04 | Shopping Capital | `(1220, -760)` | Shopping district and mall structures | Generated, procedural |
| AV-D05 | Marina Bay | `(-400, 820)` | Marine Drive and coast-facing roads | Generated, procedural |
| AV-D06 | Ocean Drive | `(300, 1050)` | Beach, coastal promenade and water | Generated, procedural |
| AV-D07 | Green Valley | `(-900, -450)` | Residential streets and green areas | Generated, procedural |
| AV-D08 | Old Angel Town | `(420, 820)` | Old-city architecture and market area | Generated, procedural |
| AV-D09 | Industrial Valley | `(1450, 500)` | Industrial district architecture | Generated, procedural |
| AV-D10 | Airport City | `(-1100, 260)` | Runway, taxiway and terminal foundation | Generated, procedural |
| AV-D11 | Railway Quarter | `(0, -900)` | Rail corridor and station foundation | Generated, procedural |
| AV-D12 | Forest Edge | `(1450, 900)` | Jungle, wildlife and outer forest | Generated; wildlife assets pending runtime validation |
| AV-D13 | Mountain Ridge | `(0, -1550)` | Mountain roads and ruined royal fort | Generated, procedural |
| AV-D14 | Harbour District | `(820, 1135)` | Docks, lighthouse and water frontage | Generated, procedural |
| AV-D15 | Military Zone | `(520, -420)` | Existing military-base scene anchor | Markers/AI scaffold; finished base art missing |

The generator already has a connected arterial/grid road foundation, perimeter
bypass, tunnel approaches, river crossings, coastal roads, lane markings,
signals, and street lighting. Continuous road connectivity, walk/drive
clearance, bridge traversal, and route/pathfinding still require in-engine
verification. Do not treat generated road strips as tested transport gameplay.

## Landmark placement plan

### Ten named mega malls

The active generator previously created twelve procedurally built mall
structures. The active set is now limited to these ten named placements. Each
has a visible name sign, forecourt, parking markings, and a distinct procedural
facade variation; none has a dedicated imported mall GLB or finished interior.

| ID | Mall | Anchor `(x, z)` | District |
|---|---|---:|---|
| AV-M01 | ANGEL GRAND MALL | `(-930, 60)` | Airport City |
| AV-M02 | ROYAL CROWN MALL | `(650, -300)` | Royal Heights |
| AV-M03 | SKYLINE GALLERIA | `(1080, -760)` | Shopping Capital |
| AV-M04 | OCEAN PEARL MALL | `(-400, 820)` | Marina Bay |
| AV-M05 | IMPERIAL PLAZA | `(420, 820)` | Old Angel Town |
| AV-M06 | CITY CENTRE MALL | `(300, -300)` | Angel Valley Downtown |
| AV-M07 | LUXURY AVENUE MALL | `(760, 0)` | Grand Business District |
| AV-M08 | GREEN VALLEY MALL | `(-900, -450)` | Green Valley |
| AV-M09 | DIAMOND SQUARE | `(-760, 0)` | Grand Business District |
| AV-M10 | GRAND METRO MALL | `(-500, -1050)` | Railway Quarter |

These are architectural blockouts assembled by the city-generation script, not
realistic imported models. No mall interiors, category-specific shop inventory,
pedestrian scheduling, or parking traffic are implemented by this placement
list.

### Twelve named landmark towers

The first twelve central skyline sites are assigned the requested names and
visible facade/roof signs. Existing additional generic towers remain as
background skyline structures.

| ID | Tower | Anchor `(x, z)` |
|---|---|---:|
| AV-T01 | ANGEL ONE TOWER | `(-620, -610)` |
| AV-T02 | PK GRAND TOWER | `(-300, -650)` |
| AV-T03 | SKYLINE INTERNATIONAL | `(40, -620)` |
| AV-T04 | ROYAL EMPIRE TOWER | `(380, -640)` |
| AV-T05 | DIAMOND BUSINESS TOWER | `(690, -560)` |
| AV-T06 | OCEAN VIEW TOWER | `(-700, -120)` |
| AV-T07 | IMPERIAL HEIGHTS | `(-350, -80)` |
| AV-T08 | GRAND CENTRAL TOWER | `(360, 80)` |
| AV-T09 | ANGEL FINANCIAL CENTRE | `(700, 130)` |
| AV-T10 | CRYSTAL SKY TOWER | `(-680, 540)` |
| AV-T11 | MARINA CROWN TOWER | `(-330, 610)` |
| AV-T12 | VALLEY INTERNATIONAL TOWER | `(80, 590)` |

These towers use generated architectural meshes/materials, not imported
high-detail building assets. Runtime sightline, road/plaza clearance, lighting,
and mobile performance are unverified.

### Ten boutique locations — implemented with the existing imported model

The active city generator now creates ten reusable instances of the actual
root-level `clothing-boutique.glb`, with unique IDs, district metadata, visible
signs, map markers, imported-model visibility ranges, and the existing fitting
room/shop interaction. The GLB metadata identifies “Clothing Boutique” by
vinish.dev under CC BY 4.0. Structural inspection found 48 nodes, 32 meshes,
60 embedded images, and a root translation of `(0, 0.6, 0)`; its raw position
accessor bounds are approximately `(-18, -0.6, -28.5)` to `(18, 10.2, 9.5)`.
The model also includes neighboring structures, street trees, and a road
segment, so placements are spaced apart. Godot import and collision alignment
still need runtime validation.

The shop UI now offers the three existing worksuit color styles: Streetwear
(starter), Coastal (250 coins), and Evening (500 coins). New profiles start
with 1,000 coins; purchases, balance, owned styles, and equipped style persist
in the existing player profile. Older profiles retain their previously
selected style. This is a working color-style shop foundation, **not** a
separate garment wardrobe or a verified in-game economy.

| ID | Store | District | Anchor `(x, z)` |
|---|---|---|---:|
| AV-S01 | PK FASHION HOUSE | Royal Heights | `(925, -300)` |
| AV-S02 | ROYAL STYLE | Shopping Capital | `(1400, -1000)` |
| AV-S03 | ANGEL FASHION | Angel Valley Downtown | `(-330, -200)` |
| AV-S04 | LUXURY CLOSET | Marina Bay | `(-650, 1000)` |
| AV-S05 | VALLEY COLLECTION | Green Valley | `(-1300, -400)` |
| AV-S06 | STREET STYLE | Old Angel Town | `(700, 1050)` |
| AV-S07 | IMPERIAL FASHION | Grand Business District | `(280, 300)` |
| AV-S08 | CITY TREND | Airport City | `(-1400, 90)` |
| AV-S09 | DIAMOND FASHION | Ocean Drive | `(800, 1500)` |
| AV-S10 | URBAN OUTFITS | Railway Quarter | `(500, -760)` |

## Connected city systems and honest status

| System | Repository evidence | Status / missing work |
|---|---|---|
| City media | `scripts/world/gcs_city_media_manager.gd`; all eight existing IDs preserved; eight new IDs added; generator attaches four update terminals and twelve roadside LED screens | Sixteen campaign-managed screen IDs; server payments/revenue are not implemented |
| NPC population | `scripts/world/city_npc_crowd.gd`, imported citizen models and procedural figures | Existing mixed crowd system; density, animations and runtime cost unverified |
| Vehicles | `scripts/world/city_vehicle_fleet.gd`; imported vehicle GLBs in repository | Existing fleet/gameplay foundation; traffic and Android behavior unverified |
| Airport and rail | `_build_airport_and_rail_hub()` in the active city generator | Procedural visual foundations; no verified passenger/aircraft/train simulation |
| Harbour and coast | `_build_harbour_and_lighthouse()`, coast and animated water shader | Procedural visual foundation; water interaction and navigation unverified |
| Jungle and fort | forest, wildlife and ruined-fort generation; `wildlife.zip` | Procedural environment plus bundled wildlife candidates; actual runtime import/performance not verified |
| Boutique | ten generated instances of the root-level `clothing-boutique.glb`; `clothing_boutique_interaction.gd`; persisted GameState currency/owned-style data | Shop/color-style loop implemented; actual garment models, full wardrobe and runtime collision/device verification remain missing |
| Streaming / LOD | MultiMesh chunks and visibility ranges exist in the city generator | No district-based scene streaming; occlusion and Android memory/frame-rate tests remain |

## Asset inventory and missing-asset list

Repository scan found **34 GLB files under `assets/` and `converted_assets/`**.
That count includes characters, animations, weapons, vehicles, aircraft, and
other non-city content; it is not a count of realistic city assets. The
repository also contains root-level GLB files, FBX/OBJ/BLEND sources, and
archives; file presence alone does not establish Godot import success, source
license, or visual quality.

| Asset category | Present | Missing / unverified |
|---|---|---|
| Hero and animation GLBs | Hero plus Idle/Walk/Run/Punch | Godot import and rig/runtime/device validation |
| City buildings | One clothing boutique GLB; villa exterior/interior and pool assets are present | Dedicated realistic mall, tower, apartment, office, school, hospital, police/fire station, hotel, restaurant, bank, gym, warehouse, airport terminal/control tower, station, lighthouse, port, and fort models |
| Roads and city props | Procedural road/lighting/utility geometry | Authored road modules, traffic signage/props, drainage, and validated collision/clearance |
| Vehicles and people | Multiple GLBs and source archives | Runtime/model validation, complete traffic AI, visible traffic drivers, and target-device population budget |
| Clothes | Current hero worksuit recoloring | Separate clothing meshes, game-currency wallet, purchasable inventory/equip/save flow |
| Nature | Bundled wildlife archive and generated vegetation | Godot runtime model validation; detailed authored vegetation, wind/weather/audio, and tested animal animation |
| Water and weather | Procedural animated water shader and configured sky/fog | Verified rain/wet roads/puddles/reflections, water interactions, coordinated day/weather runtime, audio |
| Advertising | Existing eight IDs plus eight added campaign-managed local screens | Secure server, payment-provider integration and genuine revenue records; no income should be invented |
| Android optimization | Compatibility renderer, MultiMesh and visibility ranges | Godot 4.8 project validation, LOD/streaming completion, 4 GB RAM and device performance checks |

## Validation state

- Worktree was clean at audit start; no branch changes or commits were made.
- `project.godot` currently advertises feature version `4.3`, not `4.8`.
- No `godot`/`godot4` executable was found on `PATH` or in the checked binary
  directories. This pass cannot honestly report Godot import, startup, test,
  Android build, memory, or frame-rate success.
- Existing `README.md` documents a prior headless attempt that timed out and
  reports a missing boutique GLB in that attempt; re-test after installing or
  supplying a supported Godot 4.x executable and running editor imports.
- Final scene startup, resource-reference audit, collisions, city connectivity,
  storefront interactions, and performance profiling remain required gates.
