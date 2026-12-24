extends Node3D
class_name GCSPolicePatrol
## Non-combat police patrol behaviour for a rigged officer character.
## Assign a rigged visual and patrol points in the Inspector.

@export var visual_path: NodePath = NodePath("CharacterVisual")
@export var patrol_points: Array[Vector3] = [Vector3(-8,0,0), Vector3(8,0,0)]
@export var patrol_speed := 1.35
@export var pause_at_point := 2.0
@export var radio_pause_interval := 14.0
@export var radio_pause_duration := 2.2
@export var animation_director_path: NodePath = NodePath("GCSExtraAnimationDirector")

var _visual: Node3D
var _director: Node
var _target_index := 0
var _pause_left := 0.0
var _radio_timer := 0.0
var _radio_left := 0.0
var _moving := false
var _owned_director := false

func _ready() -> void:
	_visual = get_node_or_null(visual_path) as Node3D
	_director = get_node_or_null(animation_director_path)
	if _visual != null and _director == null:
		var director_script := load("res://scripts/animation/gcs_animation_director.gd") as Script
		if director_script != null:
			var director := Node.new()
			director.name = "GCSExtraAnimationDirector"
			director.set_script(director_script)
			director.set("target_visual_path", NodePath("../" + str(visual_path)))
			director.set("source_glb_path", "res://assets/animations/hero/Hero_Walk.glb")
			director.set("allowed_animation_names", PackedStringArray(["Walks_forward_like_a_ninja"]))
			add_child(director)
			_director = director
			_owned_director = true
	if _visual == null:
		push_warning("GCSPolicePatrol: assign a rigged CharacterVisual.")
		return
	if patrol_points.is_empty():
		push_warning("GCSPolicePatrol: add at least two patrol points.")
		return
	_play("Idle Talking")

func _process(delta: float) -> void:
	if _visual == null or patrol_points.is_empty():
		return
	_radio_timer += delta
	if _radio_left > 0.0:
		_radio_left -= delta
		if _radio_left <= 0.0:
			_play("Idle Talking")
		return
	if _radio_timer >= radio_pause_interval and not _moving:
		_radio_timer = 0.0
		_radio_left = radio_pause_duration
		_play("Idle Talking")
		return
	if _pause_left > 0.0:
		_pause_left -= delta
		return
	var target := patrol_points[_target_index]
	var offset := target - global_position
	offset.y = 0.0
	if offset.length() <= 0.25:
		_target_index = (_target_index + 1) % patrol_points.size()
		_pause_left = pause_at_point
		_moving = false
		_play("Idle Talking")
		return
	var direction := offset.normalized()
	global_position += direction * patrol_speed * delta
	rotation.y = lerp_angle(rotation.y, atan2(direction.x, direction.z), delta * 5.0)
	if not _moving:
		_moving = true
		_play("Walks_forward_like_a_ninja")

func _play(clip_name: String) -> void:
	if _director != null and _director.has_method("play_animation"):
		_director.call("play_animation", clip_name)

