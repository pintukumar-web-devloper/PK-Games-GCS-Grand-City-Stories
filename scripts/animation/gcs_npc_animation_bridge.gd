extends Node
class_name GCSNPCAnimationBridge
## Animation bridge for imported NPCs. Supports plain and AnimationLibrary-prefixed clip names.

@export var visual_path: NodePath = NodePath("../Character_Model")
@export var idle_candidates: PackedStringArray = PackedStringArray(["Idle", "idle", "Idle_Relaxed", "Idle_relaxed", "Idle Talking", "Idle_Talking"])
@export var walk_candidates: PackedStringArray = PackedStringArray(["Walk", "walk", "Walk_Forwards", "Walk_forwards", "Walk_Formal", "Walk_formal", "Walk_Carrying", "Walk_carrying"])
@export var run_candidates: PackedStringArray = PackedStringArray(["Run", "run", "Run_Sprint", "Run_sprint", "Run_Jog_Forwards", "Run_jog_forwards"])
@export var blend_time := 0.2

var _player: AnimationPlayer
var _skeleton: Skeleton3D
var _visual: Node
var _active := ""
var _locomotion := "idle"
var _weapon_type := ""
var _resolved: Dictionary = {}
var _weapon_variants: Dictionary = {}
var _weapon_library: AnimationLibrary
var _activity_animator: Node

func _ready() -> void:
	var visual := get_node_or_null(visual_path)
	if visual == null:
		push_warning("GCSNPCAnimationBridge: visual node not found: " + str(visual_path))
		return
	_visual = visual
	_player = _find_player(visual)
	_skeleton = _find_skeleton(visual)
	if _player == null and _skeleton != null:
		_create_procedural_locomotion()
	if _skeleton != null:
		_setup_cinematic_activities()
	if _player == null:
		push_warning("GCSNPCAnimationBridge: model has no AnimationPlayer; procedural movement remains active.")

func _setup_cinematic_activities() -> void:
	var animator_script := load("res://scripts/animation/gcs_cinematic_activity_animator.gd") as Script
	if animator_script == null:
		push_warning("GCSNPCAnimationBridge: cinematic activity animator script missing.")
		return
	_activity_animator = Node.new()
	_activity_animator.name = "GCSCinematicActivityAnimator"
	_activity_animator.set_script(animator_script)
	add_child(_activity_animator)
	_activity_animator.set("visual_path", _activity_animator.get_path_to(_visual))

func play_cinematic_activity(activity_name: String, blend: float = 0.22) -> bool:
	if _activity_animator == null:
		return false
	if _player != null:
		_player.stop()
	return bool(_activity_animator.call("play_activity", activity_name, blend))

func stop_cinematic_activity() -> void:
	if _activity_animator != null:
		_activity_animator.call("stop_activity")
	_play_locomotion()

func get_cinematic_rig_diagnostics() -> Dictionary:
	if _activity_animator == null:
		return {"animator_found": false, "skeleton_found": _skeleton != null}
	return _activity_animator.call("get_rig_diagnostics")

func set_locomotion(speed: float) -> void:
	if speed > 4.0:
		_locomotion = "run"
	elif speed > 0.15:
		_locomotion = "walk"
	else:
		_locomotion = "idle"
	_play_locomotion()

func set_weapon_type(weapon_type: String) -> void:
	_weapon_type = weapon_type.to_lower()
	_play_locomotion()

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

func _play_locomotion() -> void:
	if _player == null:
		return
	var candidates := idle_candidates
	if _locomotion == "walk":
		candidates = walk_candidates
	elif _locomotion == "run":
		candidates = run_candidates
	for candidate in candidates:
		var base_name := _resolve_clip(candidate)
		if base_name.is_empty():
			continue
		var animation_name := base_name
		if not _weapon_type.is_empty():
			var variant := _build_weapon_variant(base_name)
			if not variant.is_empty():
				animation_name = "gcs_weapon/" + variant
		if _active != animation_name:
			_active = animation_name
			_player.play(animation_name, blend_time)
		return

func _resolve_clip(candidate: String) -> String:
	if _resolved.has(candidate):
		return str(_resolved[candidate])
	for clip_name in _player.get_animation_list():
		if clip_name == candidate or clip_name.get_file() == candidate:
			_resolved[candidate] = clip_name
			return clip_name
	_resolved[candidate] = ""
	return ""

func _create_procedural_locomotion() -> void:
	_player = AnimationPlayer.new()
	_player.name = "GCSProceduralNPCAnimationPlayer"
	_player.root_node = NodePath("..")
	_visual.add_child(_player)
	var library := AnimationLibrary.new()
	var idle := _make_locomotion_clip("GCS_Procedural_Idle", 2.4, false)
	var walk := _make_locomotion_clip("GCS_Procedural_Walk", 1.0, true)
	var run := _make_locomotion_clip("GCS_Procedural_Run", 0.68, true)
	if library.add_animation("GCS_Procedural_Idle", idle) != OK:
		push_warning("GCSNPCAnimationBridge: could not create procedural idle clip.")
	if library.add_animation("GCS_Procedural_Walk", walk) != OK:
		push_warning("GCSNPCAnimationBridge: could not create procedural walk clip.")
	if library.add_animation("GCS_Procedural_Run", run) != OK:
		push_warning("GCSNPCAnimationBridge: could not create procedural run clip.")
	if _player.add_animation_library("gcs_procedural", library) != OK:
		push_warning("GCSNPCAnimationBridge: could not register procedural locomotion clips.")
		_player.queue_free()
		_player = null
		return
	idle_candidates.append("GCS_Procedural_Idle")
	walk_candidates.append("GCS_Procedural_Walk")
	run_candidates.append("GCS_Procedural_Run")

func _make_locomotion_clip(clip_name: String, duration: float, moving: bool) -> Animation:
	var clip := Animation.new()
	clip.resource_name = clip_name
	clip.length = duration
	clip.loop_mode = Animation.LOOP_LINEAR
	for bone_index in range(_skeleton.get_bone_count()):
		var normalized := _normalize_bone_name(_skeleton.get_bone_name(bone_index))
		var amplitude := 0.0
		var axis := Vector3.RIGHT
		if normalized.contains("left") or normalized.begins_with("l"):
			if normalized.contains("thigh") or normalized.contains("upleg"):
				amplitude = 0.0 if not moving else (0.55 if clip_name.ends_with("Walk") else 0.8)
			elif normalized.contains("upperarm") or normalized.ends_with("leftarm"):
				amplitude = 0.0 if not moving else (-0.62 if clip_name.ends_with("Walk") else -0.85)
		elif normalized.contains("right") or normalized.begins_with("r"):
			if normalized.contains("thigh") or normalized.contains("upleg"):
				amplitude = 0.0 if not moving else (-0.55 if clip_name.ends_with("Walk") else -0.8)
			elif normalized.contains("upperarm") or normalized.ends_with("rightarm"):
				amplitude = 0.0 if not moving else (0.62 if clip_name.ends_with("Walk") else 0.85)
		if amplitude == 0.0 and (normalized.contains("thigh") or normalized.contains("upleg") or normalized.contains("upperarm") or normalized.ends_with("leftarm") or normalized.ends_with("rightarm")):
			if not moving:
				_add_locomotion_track(clip, bone_index, axis, 0.0)
			continue
		if amplitude != 0.0:
			_add_locomotion_track(clip, bone_index, axis, amplitude)
	return clip

func _add_locomotion_track(clip: Animation, bone_index: int, axis: Vector3, amplitude: float) -> void:
	var bone_name := _skeleton.get_bone_name(bone_index)
	var rest := _skeleton.get_bone_rest(bone_index).basis.get_rotation_quaternion()
	var track := clip.add_track(Animation.TYPE_ROTATION_3D)
	clip.track_set_path(track, NodePath(str(_visual.get_path_to(_skeleton)) + ":" + bone_name))
	var times := [0.0, clip.length * 0.25, clip.length * 0.5, clip.length * 0.75, clip.length]
	var angles := [0.0, amplitude, 0.0, -amplitude, 0.0]
	for index in range(times.size()):
		clip.track_insert_key(track, times[index], rest * Quaternion(axis, angles[index]))

func _normalize_bone_name(bone_name: String) -> String:
	return bone_name.to_lower().replace("mixamorig:", "").replace("_", "").replace(".", "").replace(" ", "")

func _build_weapon_variant(base_name: String) -> String:
	if _skeleton == null:
		return ""
	var cache_key := base_name + "|" + _weapon_type
	if _weapon_variants.has(cache_key):
		return str(_weapon_variants[cache_key])
	var source := _player.get_animation(base_name)
	if source == null:
		return ""
	var variant_name := "pose_%s_%s" % [_locomotion, _weapon_type]
	if _weapon_library == null:
		_weapon_library = AnimationLibrary.new()
		var error := _player.add_animation_library("gcs_weapon", _weapon_library)
		if error != OK:
			push_warning("GCSNPCAnimationBridge: could not register weapon animation library: %s" % error)
			_weapon_library = null
			return ""
	var clip := source.duplicate(true) as Animation
	if clip == null:
		return ""
	var posed_bones: Dictionary = {}
	for track_index in range(clip.get_track_count()):
		if clip.track_get_type(track_index) != Animation.TYPE_ROTATION_3D:
			continue
		var path := clip.track_get_path(track_index)
		if path.get_subname_count() == 0:
			continue
		var bone_name := str(path.get_subname(path.get_subname_count() - 1))
		var offset := _weapon_bone_offset(bone_name)
		if offset == Vector3.ZERO:
			continue
		var bone_index := _skeleton.find_bone(bone_name)
		if bone_index < 0:
			continue
		var target := _skeleton.get_bone_rest(bone_index).basis.get_rotation_quaternion() * Quaternion(offset.normalized(), offset.length())
		for key_index in range(clip.track_get_key_count(track_index)):
			clip.track_set_key_value(track_index, key_index, target)
		posed_bones[bone_name] = true
	for bone_index in range(_skeleton.get_bone_count()):
		var bone_name := _skeleton.get_bone_name(bone_index)
		var offset := _weapon_bone_offset(bone_name)
		if offset == Vector3.ZERO or posed_bones.has(bone_name):
			continue
		var target := _skeleton.get_bone_rest(bone_index).basis.get_rotation_quaternion() * Quaternion(offset.normalized(), offset.length())
		var track := clip.add_track(Animation.TYPE_ROTATION_3D)
		var animation_root := _player.get_node_or_null(_player.root_node)
		if animation_root == null:
			animation_root = _player.get_parent()
		if animation_root == null:
			animation_root = _skeleton.get_parent()
		clip.track_set_path(track, NodePath(str(animation_root.get_path_to(_skeleton)) + ":" + bone_name))
		clip.track_insert_key(track, 0.0, target)
		clip.track_insert_key(track, clip.length, target)
	if _weapon_library.add_animation(variant_name, clip) != OK:
		return ""
	_weapon_variants[cache_key] = variant_name
	return variant_name

func _weapon_bone_offset(bone_name: String) -> Vector3:
	var normalized := bone_name.to_lower().replace("mixamorig:", "").replace("_", "").replace(".", "").replace(" ", "")
	var right_side := normalized.contains("right") or normalized.begins_with("r")
	var left_side := normalized.contains("left") or normalized.begins_with("l")
	if not right_side and not left_side:
		return Vector3.ZERO
	var is_shoulder := normalized.contains("shoulder")
	var is_forearm := normalized.contains("forearm")
	var is_hand := normalized.ends_with("righthand") or normalized.ends_with("lefthand") or normalized == "handr" or normalized == "handl"
	var is_upper_arm := normalized.ends_with("rightarm") or normalized.ends_with("leftarm") or normalized.contains("upperarm")
	if not is_shoulder and not is_forearm and not is_hand and not is_upper_arm:
		return Vector3.ZERO
	match _weapon_type:
		"glock17":
			if is_shoulder:
				return Vector3(0.0, 0.0, 0.08) if right_side else Vector3.ZERO
			if is_upper_arm and right_side:
				return Vector3(-0.56, 0.0, 0.0)
			if is_forearm and right_side:
				return Vector3(-0.62, 0.0, 0.0)
			if is_hand and right_side:
				return Vector3(0.12, 0.0, 0.0)
		"ak47", "m4":
			if is_shoulder:
				return Vector3(0.04, 0.0, 0.12) if right_side else Vector3(-0.04, 0.0, -0.10)
			if is_upper_arm:
				return Vector3(-0.64, 0.0, 0.08) if right_side else Vector3(-0.92, 0.0, -0.12)
			if is_forearm:
				return Vector3(-0.68, 0.0, 0.0) if right_side else Vector3(-0.82, 0.0, 0.0)
			if is_hand:
				return Vector3(0.08, 0.0, 0.0)
		"rpg7":
			if is_shoulder:
				return Vector3(0.02, 0.0, 0.18) if right_side else Vector3(-0.02, 0.0, -0.20)
			if is_upper_arm:
				return Vector3(-0.80, 0.0, 0.10) if right_side else Vector3(-1.00, 0.0, -0.08)
			if is_forearm:
				return Vector3(-0.78, 0.0, 0.0) if right_side else Vector3(-0.88, 0.0, 0.0)
			if is_hand:
				return Vector3(0.10, 0.0, 0.0)
		"grenade":
			if is_upper_arm and right_side:
				return Vector3(-0.42, 0.0, 0.0)
			if is_forearm and right_side:
				return Vector3(-0.48, 0.0, 0.0)
	return Vector3.ZERO

func _find_skeleton(node: Node) -> Skeleton3D:
	if node is Skeleton3D:
		return node as Skeleton3D
	for child in node.get_children():
		var found := _find_skeleton(child)
		if found != null:
			return found
	return null

func _find_player(node: Node) -> AnimationPlayer:
	if node is AnimationPlayer:
		return node as AnimationPlayer
	for child in node.get_children():
		var found := _find_player(child)
		if found != null:
			return found
	return null
