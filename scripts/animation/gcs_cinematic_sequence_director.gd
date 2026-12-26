extends Node
class_name GCSCinematicSequenceDirector
## Reusable camera-rail cutscenes with eased moves and mobile-safe letterboxing.
## Shots are supplied by callers so each intro, mission and district reveal can differ.

signal sequence_finished

@export var camera_path: NodePath = NodePath("../CameraPivot/SpringArm3D/Camera3D")
@export var pivot_path: NodePath = NodePath("../CameraPivot")
@export_range(0.0, 0.5, 0.01) var bar_fade_seconds := 0.22
@export_range(0.0, 0.2, 0.01) var bar_height_ratio := 0.075

var _camera: Camera3D
var _pivot: Node3D
var _overlay: CanvasLayer
var _top_bar: ColorRect
var _bottom_bar: ColorRect
var _active_tween: Tween
var _sequence_active := false
var _skip_requested := false
var _gameplay_fov := 70.0

func _ready() -> void:
	_camera = get_node_or_null(camera_path) as Camera3D
	_pivot = get_node_or_null(pivot_path) as Node3D
	if _camera == null or _pivot == null:
		push_warning("GCSCinematicSequenceDirector: camera or pivot path is invalid.")
		return
	_gameplay_fov = _camera.fov
	_build_letterbox()

func _build_letterbox() -> void:
	_overlay = CanvasLayer.new()
	_overlay.name = "GCSCinematicLetterbox"
	_overlay.layer = 20
	add_child(_overlay)
	var root := Control.new()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_overlay.add_child(root)
	_top_bar = ColorRect.new()
	_top_bar.color = Color.BLACK
	_top_bar.anchor_right = 1.0
	_top_bar.offset_bottom = 0.0
	_top_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(_top_bar)
	_bottom_bar = ColorRect.new()
	_bottom_bar.color = Color.BLACK
	_bottom_bar.anchor_top = 1.0
	_bottom_bar.anchor_right = 1.0
	_bottom_bar.offset_top = 0.0
	_bottom_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(_bottom_bar)
	_top_bar.modulate.a = 0.0
	_bottom_bar.modulate.a = 0.0

func play_sequence(shots: Array[Dictionary]) -> bool:
	if _camera == null or _pivot == null or shots.is_empty() or _sequence_active:
		return false
	_sequence_active = true
	_skip_requested = false
	await _set_letterbox(true)
	for shot in shots:
		if _skip_requested:
			break
		if not shot.has("position") or not shot.has("rotation"):
			push_warning("GCSCinematicSequenceDirector: each shot needs position and rotation.")
			continue
		var duration := maxf(float(shot.get("duration", 2.0)), 0.08)
		var target_position: Vector3 = shot["position"]
		var target_rotation: Vector3 = shot["rotation"]
		var target_fov := clampf(float(shot.get("fov", 58.0)), 35.0, 85.0)
		_active_tween = create_tween()
		_active_tween.set_parallel(true)
		_active_tween.set_trans(Tween.TRANS_SINE)
		_active_tween.set_ease(Tween.EASE_IN_OUT)
		_active_tween.tween_property(_pivot, "global_position", target_position, duration)
		_active_tween.tween_property(_pivot, "global_rotation", target_rotation, duration)
		_active_tween.tween_property(_camera, "fov", target_fov, duration)
		await _active_tween.finished
	_sequence_active = false
	_active_tween = null
	await _set_letterbox(false)
	_camera.fov = _gameplay_fov
	sequence_finished.emit()
	return true

func skip_sequence() -> void:
	if not _sequence_active:
		return
	_skip_requested = true
	if is_instance_valid(_active_tween):
		_active_tween.set_speed_scale(1000.0)

func _set_letterbox(active: bool) -> void:
	if _top_bar == null or _bottom_bar == null:
		return
	var viewport_size := get_viewport().get_visible_rect().size
	var height := viewport_size.y * bar_height_ratio if active else 0.0
	var tween := create_tween()
	tween.set_parallel(true)
	tween.set_trans(Tween.TRANS_SINE)
	tween.set_ease(Tween.EASE_IN_OUT)
	tween.tween_property(_top_bar, "offset_bottom", height, bar_fade_seconds)
	tween.tween_property(_bottom_bar, "offset_top", -height, bar_fade_seconds)
	tween.tween_property(_top_bar, "modulate:a", 1.0 if active else 0.0, bar_fade_seconds)
	tween.tween_property(_bottom_bar, "modulate:a", 1.0 if active else 0.0, bar_fade_seconds)
	await tween.finished
