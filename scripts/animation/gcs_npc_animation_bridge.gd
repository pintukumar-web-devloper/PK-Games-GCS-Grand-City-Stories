extends Node
class_name GCSNPCAnimationBridge
## Optional bridge for imported NPC models. Uses a model's own AnimationPlayer
## when available; otherwise leaves movement to the crowd's procedural rig.

@export var visual_path: NodePath = NodePath("../Character_Model")
@export var idle_candidates: PackedStringArray = PackedStringArray(["Idle", "idle", "Idle_Relaxed", "Idle Talking"])
@export var walk_candidates: PackedStringArray = PackedStringArray(["Walk", "walk", "Walk_Forwards", "Walk_forwards"])
@export var run_candidates: PackedStringArray = PackedStringArray(["Run", "run", "Run_Sprint", "Run_sprint"])

var _player: AnimationPlayer
var _active := ""

func _ready() -> void:
	var visual := get_node_or_null(visual_path)
	if visual == null:
		return
	_player = _find_player(visual)

func set_locomotion(speed: float) -> void:
	if _player == null:
		return
	var candidates := idle_candidates
	if speed > 4.0:
		candidates = run_candidates
	elif speed > 0.15:
		candidates = walk_candidates
	for clip_name in candidates:
		if _player.has_animation(clip_name):
			if _active != clip_name:
				_active = clip_name
				_player.play(clip_name, 0.2)
			return

func play_activity(candidates: PackedStringArray) -> bool:
	if _player == null:
		return false
	for clip_name in candidates:
		if _player.has_animation(clip_name):
			_active = clip_name
			_player.play(clip_name, 0.2)
			return true
	return false

func _find_player(node: Node) -> AnimationPlayer:
	if node is AnimationPlayer:
		return node as AnimationPlayer
	for child in node.get_children():
		var found := _find_player(child)
		if found != null:
			return found
	return null
