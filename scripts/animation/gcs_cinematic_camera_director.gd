extends Node
class_name GCSCinematicCameraDirector
## Lightweight cinematic camera polish for mobile gameplay. Adds restrained lens,
## movement sway and impact response without replacing the player's camera controls.

@export var sprint_fov_boost := 3.0
@export var speed_fov_boost := 2.0
@export var lean_degrees := 1.8
@export var walk_bob_amount := 0.018
@export var run_bob_amount := 0.035
@export var response_speed := 5.5

var _body: CharacterBody3D
var _camera: Camera3D
var _base_fov := 70.0
var _base_camera_position := Vector3.ZERO
var _impact_strength := 0.0
var _phase := 0.0
var _smoothed_fov := 70.0
var _smoothed_roll := 0.0

func _ready() -> void:
	_body = get_parent() as CharacterBody3D
	_camera = _find_camera(_body)
	if _camera == null:
		push_warning("GCSCinematicCameraDirector: no Camera3D found; cinematic lens effects are disabled.")
		return
	_base_fov = _camera.fov
	_smoothed_fov = _base_fov
	_base_camera_position = _camera.position

func play_landing_impact(strength: float = 1.0) -> void:
	_impact_strength = maxf(_impact_strength, clampf(strength, 0.0, 1.0))

func _process(delta: float) -> void:
	if _camera == null or not is_instance_valid(_camera) or _body == null:
		return
	var horizontal_speed := Vector2(_body.velocity.x, _body.velocity.z).length()
	var normalized_speed := clampf(horizontal_speed / 7.0, 0.0, 1.0)
	var running := bool(_body.get("mobile_run")) or Input.is_key_pressed(KEY_SHIFT)
	var target_fov := _base_fov + normalized_speed * speed_fov_boost
	if running and horizontal_speed > 1.0:
		target_fov += sprint_fov_boost
	_smoothed_fov = lerpf(_smoothed_fov, target_fov, 1.0 - exp(-response_speed * delta))
	_camera.fov = _smoothed_fov

	var input_value: Variant = _body.get("mobile_input")
	var steer := 0.0
	if input_value is Vector2:
		steer = clampf(input_value.x, -1.0, 1.0)
	var target_roll := deg_to_rad(-steer * lean_degrees * normalized_speed)
	_smoothed_roll = lerpf(_smoothed_roll, target_roll, 1.0 - exp(-response_speed * delta))
	_camera.rotation.z = lerpf(_camera.rotation.z, _smoothed_roll, 1.0 - exp(-response_speed * delta))

	var moving := horizontal_speed > 0.35 and _body.is_on_floor()
	if moving:
		_phase += delta * (10.5 if running else 7.0) * clampf(normalized_speed, 0.35, 1.0)
	var bob_amount := run_bob_amount if running else walk_bob_amount
	var bob := Vector3(0.0, sin(_phase * 2.0) * bob_amount if moving else 0.0, 0.0)
	_impact_strength = move_toward(_impact_strength, 0.0, delta * 3.8)
	var impact := Vector3(0.0, -_impact_strength * 0.045, _impact_strength * 0.025)
	_camera.position = _base_camera_position + bob + impact

func _find_camera(node: Node) -> Camera3D:
	if node == null:
		return null
	if node is Camera3D:
		return node as Camera3D
	for child in node.get_children():
		var found := _find_camera(child)
		if found != null:
			return found
	return null
