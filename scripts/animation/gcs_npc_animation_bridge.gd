extends Node
class_name GCSNPCAnimationBridge
## Animation bridge for imported NPCs. Supports plain and AnimationLibrary-prefixed clip names.

@export var visual_path: NodePath = NodePath("../Character_Model")
@export var idle_candidates: PackedStringArray = PackedStringArray(["Idle", "idle", "Idle_Relaxed", "Idle_relaxed", "Idle Talking", "Idle_Talking"])
@export var walk_candidates: PackedStringArray = PackedStringArray(["Walk", "walk", "Walk_Forwards", "Walk_forwards", "Walk_Formal", "Walk_formal", "Walk_Carrying", "Walk_carrying"])
@export var run_candidates: PackedStringArray = PackedStringArray(["Run", "run", "Run_Sprint", "Run_sprint", "Run_Jog_Forwards", "Run_jog_forwards"])
@export var blend_time := 0.2

var _player: AnimationPlayer
var _active := ""
var _resolved: Dictionary = {}

func _ready() -> void:
	var visual := get_node_or_null(visual_path)
	if visual == null:
		push_warning("GCSNPCAnimationBridge: visual node not found: " + str(visual_path))
		return
	_player = _find_player(visual)
	if _player == null:
		push_warning("GCSNPCAnimationBridge: model has no AnimationPlayer; procedural movement remains active.")

func set_locomotion(speed: float) -> void:
	if speed > 4.0:
		play_first_available(run_candidates)
	elif speed > 0.15:
		play_first_available(walk_candidates)
	else:
		play_first_available(idle_candidates)

func play_activity(candidates: PackedStringArray) -> bool:
	return play_first_available(candidates)

func play_first_available(candidates: PackedStringArray) -> bool:
	if _player == null:
		return false
	for candidate in candidates:
		var resolved_name := _resolve_clip(candidate)
		if resolved_name.is_empty():
			continue
		if _active != resolved_name:
			_active = resolved_name
			_player.play(resolved_name, blend_time)
		return true
	return false

func has_activity(candidates: PackedStringArray) -> bool:
	if _player == null:
		return false
	for candidate in candidates:
		if not _resolve_clip(candidate).is_empty():
			return true
	return false

func _resolve_clip(candidate: String) -> String:
	if _resolved.has(candidate):
		return str(_resolved[candidate])
	for clip_name in _player.get_animation_list():
		if clip_name == candidate or clip_name.get_file() == candidate:
			_resolved[candidate] = clip_name
			return clip_name
	_resolved[candidate] = ""
	return ""

func _find_player(node: Node) -> AnimationPlayer:
	if node is AnimationPlayer:
		return node as AnimationPlayer
	for child in node.get_children():
		var found := _find_player(child)
		if found != null:
			return found
	return null
