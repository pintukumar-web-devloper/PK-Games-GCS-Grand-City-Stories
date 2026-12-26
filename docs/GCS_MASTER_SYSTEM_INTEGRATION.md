# GCS Master Systems & Animation Integration

Branch: `feature/gcs-cinematic-animation-pass`

This is the current integration map. It is not a claim that the complete game or every animation is finished.

## Connected world systems

- `scenes/world/world_root.tscn` loads the rebuilt city, villa, NPC crowd, vehicle fleet, police response, military base, wildlife, ocean/naval/air-force environment, navy director, department dispatch and arrest flow.
- `scenes/world/angel_valley_military_base.tscn` contains 28 squad spawn markers and five patrol markers. The soldier PackedScene is assigned in the scene.
- `scripts/world/gcs_military_presence_director.gd` activates the squad near the player, sleeps it at a distance, adds the uniform star and NPC animation bridge, and advances the patrol route while active.
- `scripts/world/angel_valley_ocean_defence.gd` builds the outer ocean, naval station, display vessels, Missouri flight-deck ships and air-force station/aircraft visuals. These are procedural scene visuals, not a validated high-detail military simulation.
- `scripts/world/gcs_navy_interception_director.gd` provides the fictional waterway warning, interception, ship custody, police transfer and release state sequence.
- `scripts/world/gcs_department_dispatch.gd` coordinates wanted-level decay, police tiers, military alert state, navy warning requests and arrest-flow calls.
- `scripts/world/gcs_police_response.gd` creates the constable/inspector response group and exposes the officer animation call.
- `scripts/world/gcs_arrest_flow.gd` adds a non-graphic story flow: officers dispatched → arrest confirmed → station transfer → custody timer → release. It is a state/dialogue system; it does not implement physical restraint or combat.

## Copy-ready GDScript API

Call these methods from mission triggers or interaction code after retrieving the node from the world scene:

```gdscript
var dispatch := get_tree().current_scene.get_node_or_null("GCSDepartmentDispatch")
if dispatch != null:
    dispatch.report_city_incident(1) # wanted level increases
    dispatch.request_arrest("Player") # starts the fictional custody flow

    # These are separate story checkpoints, called by the mission/interaction flow:
    dispatch.confirm_arrest()
    dispatch.begin_station_transfer()
    dispatch.confirm_station_arrival()
    # release_from_station() may be called manually; otherwise the custody timer releases.
```

For a waterway mission:

```gdscript
var dispatch := get_tree().current_scene.get_node_or_null("GCSDepartmentDispatch")
if dispatch != null:
    dispatch.request_water_interception("Player")
    dispatch.confirm_water_interception()
```

## Animation status — honest audit

### Existing code already present
- Hero imported Idle/Walk/Run clips and a separate extra-animation importer.
- Hero vehicle enter/exit and seated-driving animation helper.
- NPC bridge with imported clip lookup and procedural Idle/Walk/Run fallback.
- Police procedural Idle/Walk/Run/Talking and a few one-shot poses.
- Vehicle visual movement/equipment scripts and wildlife idle/breathing motion.
- New cinematic camera FOV polish, reusable camera-rail sequence director, menu reveal and hover motion.

### Still incomplete / not runtime-verified
- Hero start/stop acceleration blends, directional turn transitions, consistent jump/landing/swimming retargeting and activity coverage.
- Unique NPC activity scheduling (conversation, shopping, tourist photos, phone use), varied gait timing and foot-slide review.
- Police/army animation integration and non-conflicting animation ownership across rigs.
- Vehicle wheel rotation/suspension/steering and door-node compatibility across every model.
- Full animal locomotion, bird flight/takeoff/landing and per-species rig validation. Current wildlife code mainly adds subtle idle motion.
- PK logo cinematic flyover, city district reveals and mission cutscene callers. The camera director exists, but the sequences still need to be authored and invoked.
- Android performance and all imported skeleton/clip compatibility.

## Test gate

No Godot parser/import test or Android test has been run for this branch update. Per project workflow, do not run incremental Godot tests during this build; perform one consolidated Godot 4.3 test after the planned systems and animations are complete. Do not merge this branch into `main` until source review and the final agreed test pass.
