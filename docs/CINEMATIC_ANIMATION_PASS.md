# GCS Cinematic Animation Pass

## Protection rule
This pass is additive. Do not delete, replace, rename, or regenerate existing city, building, vehicle, character, environment, or user-provided asset files. Keep the existing main branch unchanged until the feature branch has been reviewed and the full project has passed the agreed final test.

## Integrated cinematic foundation
- `scripts/ui/gcs_screen.gd` now reveals screen content with staggered opacity/scale easing and gives menu buttons restrained hover/focus motion. It keeps the existing Play / Missions / Settings layout and does not add extra menu entries.
- `scripts/animation/gcs_cinematic_sequence_director.gd` provides reusable camera-rail shots, eased position/rotation/FOV changes, letterbox bars, a skip request and a completion signal. It is attached to the player scene for later intro/mission callers; a shot sequence still needs to be authored and invoked by the relevant scene flow.
- The player scene keeps the existing camera-polish component and adds the sequence director as a separate child node.

## First integrated change
- scripts/animation/gcs_cinematic_camera_polish.gd adds a lightweight speed-responsive FOV adjustment to the existing third-person player camera.
- The player scene attaches the component as a child without changing the existing controller, input, camera pivot, spring arm, or character assets.
- The component exposes a smooth cinematic-focus FOV transition and a gameplay-camera restore method.
- This is a first camera-polish layer, not a completed cinematic animation suite.

## Animation coverage to build and verify

### Player
- Idle breathing / subtle weight shift.
- Walk and run cycles with speed-matched playback.
- Start, stop, acceleration and deceleration transitions.
- Direction changes and 90/180-degree turns.
- Jump anticipation, airborne loop and grounded landing recovery.
- Swimming idle and forward swim.
- Natural head/torso look direction and interaction gestures.
- Vehicle enter, seated driving, gear-change pose and exit transitions.

### NPCs and crowd
- Retargeted walk cycles for imported citizens.
- Non-identical walk timing, pauses, turns and destination changes.
- Idle conversations, looking around, phone use, shopping and tourist photo poses.
- Avoid foot sliding and prevent pedestrians from snapping between route points.
- Keep stylized procedural pedestrians clearly marked as placeholders until replaced by approved detailed rigs.

### Vehicles
- Smooth acceleration, braking, steering lean and suspension response.
- Wheel rotation matched to actual travel.
- Door open/close only where the imported model has validated door nodes.
- Camera transitions between chase and alternate driving views.
- Mirror camera behavior must be verified against actual mirror meshes.
- Surface-aware dust/trail effects must remain within the mobile performance budget.

### Wildlife and environment
- Grounded walk/run/idle cycles for each available animal rig.
- Bird takeoff, flight loop and landing where matching rigs exist.
- Tree/foliage sway, water motion, flags and other restrained environmental motion.
- No animal animation should be claimed complete until its model rig and clip are present and checked.

### Cinematic sequences
- PK Games logo reveal and Angel Valley sunrise opening.
- City establishing flyover and district transition shots.
- Mansion arrival / player introduction.
- Mission start and end transitions.
- Sunset-to-night city transition.
- Camera movement must be eased, horizon-stable and skippable; gameplay control must be returned cleanly.

## Current verified limitations
- The repository has imported hero Idle, Walk and Run clips and an extra-animation importer, but the full clip set and retarget quality have not been validated in Godot on the target phone.
- The NPC crowd includes procedural stylized pedestrians and imported citizen instances; the README itself notes the procedural crowd is not photorealistic.
- Vehicle enter/exit and seated-driving poses exist in code, but their timing, skeleton alignment and imported-model compatibility remain unverified.
- A previous headless city run did not complete successfully. No Android device test has been performed for this pass.
- The camera polish and sequence-director scripts are connected but have not yet been parser-checked or runtime-tested in Godot.
- UI reveal and hover animations are implemented in the shared screen controller; cinematic 3D shot choreography is exposed as a reusable API but is not yet triggered by the boot/menu/world flow.

## Acceptance gates
1. Static resource-path and scene-reference audit.
2. Godot 4.3 parse/import check for all changed scripts and scenes.
3. One integrated Godot test after the city/game build is ready, following the project's no-incremental-testing preference.
4. Android performance and visual review on the target device.
5. Merge into main only after the checks pass; preserve all pre-existing assets and features.