extends Node
class_name GCSCinematicCameraPolish
## Lightweight, mobile-friendly camera polish for gameplay.
## Keeps the existing third-person camera and controls intact.

@export var camera_path: NodePath = NodePath("../CameraPivot/SpringArm3D/Camera3D")
@export_range(1.0, 20.0, 0.5) var response_speed := 5.5
@export_range(0.0, 15.0, 0.5) var maximum_speed_fov_boost := 5.0
@export_range(30.0, 90.0, 1.0) var cinematic_fov := 62.0

var _camera: Camera3D
var _base_fov := 70.0
var _cinematic_active := false
var _fov_tween: Tween

func _ready() -> void:
	_camera = get_node_or_null(camera_path) as Camera3D
	if _camera == null:
		push_warning("GCS cinematic camera polish: camera path not found: " + str(camera_path))
		return
	_base_fov = _camera.fov

func _process(delta: float) -> void:
	if _camera == null or _cinematic_active:
		return
	var actor := get_parent() as CharacterBody3D
	if actor == null:
		return
	var horizontal_speed := Vector2(actor.velocity.x, actor.velocity.z).length()
	var speed_ratio := clampf(horizontal_speed / 9.0, 0.0, 1.0)
	var target_fov := _base_fov + maximum_speed_fov_boost * speed_ratio
	_camera.fov = lerpf(_camera.fov, target_fov, 1.0 - exp(-response_speed * delta))

func set_cinematic_focus(active: bool, blend_seconds: float = 0.8) -> void:
	if _camera == null:
		return
	_cinematic_active = active
	if is_instance_valid(_fov_tween):
		_fov_tween.kill()
	_fov_tween = create_tween()
	_fov_tween.set_trans(Tween.TRANS_SINE)
	_fov_tween.set_ease(Tween.EASE_IN_OUT)
	var target := cinematic_fov if active else _base_fov
	_fov_tween.tween_property(_camera, "fov", target, maxf(blend_seconds, 0.05))

func restore_gameplay_camera(blend_seconds: float = 0.8) -> void:
	set_cinematic_focus(false, blend_seconds)
