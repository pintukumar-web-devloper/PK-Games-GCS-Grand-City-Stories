extends Node
class_name GCSAnimationDirector
## Reusable safe-activity animation importer for GCS characters.
## Attach this node beneath a character controller and set target_visual_path.
## Only explicitly allow-listed clips are imported from the source GLB.

@export var target_visual_path: NodePath = NodePath("../HeroVisual")
@export_file("*.glb") var source_glb_path: String = "res://mesh2motion-mannequin-animated.glb"
@export var allowed_animation_names: PackedStringArray = PackedStringArray([
	"Driving",
	"Idle Talking",
	"Swim Forward",
	"Swim Idle",
	"Run Jump",
	"Land Three Point",
	"Lay To Idle",
	"Turn Right 180",
	"Turn Left 180",
	"Turn Right 90",
	"Turn Left 90"
])
@export var library_name: String = "gcs_extra"
@export_range(0.0, 1.0, 0.01) var default_blend: float = 0.18

var animation_player: AnimationPlayer
var loaded_clips: PackedStringArray = []
var _target_visual: Node3D
var _skeleton: Skeleton3D
var _recoil_player: AnimationPlayer
var _recoil_library := AnimationLibrary.new()
var _recoil_clips: Dictionary = {}

func _ready() -> void:
	_target_visual = get_node_or_null(target_visual_path) as Node3D
	if _target_visual == null:
		push_warning("GCSAnimationDirector: target visual was not found: " + str(target_visual_path))
		return
	_skeleton = _find_skeleton(_target_visual)
	if _skeleton == null:
		push_warning("GCSAnimationDirector: target visual has no Skeleton3D.")
		return
	_build_recoil_player()
	_build_library()

func play_animation(clip_name: String, blend: float = -1.0, custom_speed: float = 1.0) -> bool:
	if animation_player == null or not animation_player.has_animation(library_name + "/" + clip_name):
		return false
	var fade := default_blend if blend < 0.0 else blend
	animation_player.play(library_name + "/" + clip_name, fade, custom_speed)
	return true

func stop_animation() -> void:
	if animation_player != null:
		animation_player.stop()

func has_animation(clip_name: String) -> bool:
	return animation_player != null and animation_player.has_animation(library_name + "/" + clip_name)

func get_loaded_clips() -> PackedStringArray:
	return loaded_clips.duplicate()

func play_weapon_recoil(weapon_type: String) -> bool:
	if _recoil_player == null:
		return false
	var clip_name := "recoil_" + weapon_type.to_lower()
	if not _recoil_clips.has(clip_name):
		var clip := _make_recoil_clip(weapon_type.to_lower())
		if clip == null:
			return false
		var error := _recoil_library.add_animation(clip_name, clip)
		if error != OK:
			push_warning("GCSAnimationDirector: could not add weapon recoil animation: %s" % error)
			return false
		_recoil_clips[clip_name] = true
	_recoil_player.play("gcs_weapon_action/" + clip_name, 0.025)
	return true

func _build_recoil_player() -> void:
	_recoil_player = AnimationPlayer.new()
	_recoil_player.name = "GCSWeaponRecoilPlayer"
	_recoil_player.root_node = NodePath("..")
	_target_visual.add_child(_recoil_player)
	var error := _recoil_player.add_animation_library("gcs_weapon_action", _recoil_library)
	if error != OK:
		push_warning("GCSAnimationDirector: could not register weapon recoil library: %s" % error)
		_recoil_player.queue_free()
		_recoil_player = null

func _make_recoil_clip(weapon_type: String) -> Animation:
	var clip := Animation.new()
	clip.resource_name = "recoil_" + weapon_type
	clip.length = 0.18
	clip.loop_mode = Animation.LOOP_NONE
	var skeleton_path := _target_visual.get_path_to(_skeleton)
	for bone_index in range(_skeleton.get_bone_count()):
		var bone_name := _skeleton.get_bone_name(bone_index)
		var normalized := bone_name.to_lower().replace("mixamorig:", "").replace("_", "").replace(".", "").replace(" ", "")
		var is_right_arm := normalized.ends_with("rightarm") or normalized.contains("rightupperarm")
		var is_right_forearm := normalized.contains("rightforearm")
		var is_right_hand := normalized.ends_with("righthand")
		if not is_right_arm and not is_right_forearm and not is_right_hand:
			continue
		var pose := _weapon_pose_offset(normalized, weapon_type)
		var rest := _skeleton.get_bone_rest(bone_index).basis.get_rotation_quaternion()
		var held_rotation := rest * Quaternion(pose.normalized(), pose.length()) if pose.length_squared() > 0.0001 else rest
		var kick_strength := 0.12 if is_right_forearm else (0.075 if is_right_arm else 0.035)
		var kick_rotation := held_rotation * Quaternion(Vector3.RIGHT, -kick_strength)
		var track := clip.add_track(Animation.TYPE_ROTATION_3D)
		clip.track_set_path(track, NodePath(str(skeleton_path) + ":" + bone_name))
		clip.track_insert_key(track, 0.0, held_rotation)
		clip.track_insert_key(track, 0.045, kick_rotation)
		clip.track_insert_key(track, clip.length, held_rotation)
	if clip.get_track_count() == 0:
		return null
	return clip

func _weapon_pose_offset(normalized_bone: String, weapon_type: String) -> Vector3:
	match weapon_type:
		"glock17":
			if normalized_bone.contains("forearm"):
				return Vector3(-0.62, 0.0, 0.0)
			if normalized_bone.ends_with("rightarm") or normalized_bone.contains("upperarm"):
				return Vector3(-0.56, 0.0, 0.0)
		"ak47", "m4":
			if normalized_bone.contains("forearm"):
				return Vector3(-0.68, 0.0, 0.0)
			if normalized_bone.ends_with("rightarm") or normalized_bone.contains("upperarm"):
				return Vector3(-0.64, 0.0, 0.08)
		"rpg7":
			if normalized_bone.contains("forearm"):
				return Vector3(-0.78, 0.0, 0.0)
			if normalized_bone.ends_with("rightarm") or normalized_bone.contains("upperarm"):
				return Vector3(-0.80, 0.0, 0.10)
		"grenade":
			if normalized_bone.contains("forearm"):
				return Vector3(-0.48, 0.0, 0.0)
			if normalized_bone.ends_with("rightarm") or normalized_bone.contains("upperarm"):
				return Vector3(-0.42, 0.0, 0.0)
	return Vector3.ZERO

func _build_library() -> void:
	if not ResourceLoader.exists(source_glb_path):
		push_warning("GCSAnimationDirector: source GLB missing: " + source_glb_path)
		return
	var packed := load(source_glb_path) as PackedScene
	if packed == null:
		push_warning("GCSAnimationDirector: source GLB did not import as PackedScene.")
		return
	var source_root := packed.instantiate()
	var source_player := _find_animation_player(source_root)
	if source_player == null:
		source_root.queue_free()
		push_warning("GCSAnimationDirector: source GLB has no AnimationPlayer.")
		return
	animation_player = AnimationPlayer.new()
	animation_player.name = "GCSExtraAnimationPlayer"
	animation_player.root_node = NodePath("..")
	_target_visual.add_child(animation_player)
	var library := AnimationLibrary.new()
	var source_names := source_player.get_animation_list()
	for requested_name in allowed_animation_names:
		if not source_names.has(requested_name):
			push_warning("GCSAnimationDirector: clip not found: " + requested_name)
			continue
		var source_animation := source_player.get_animation(requested_name)
		if source_animation == null:
			continue
		var clip := source_animation.duplicate(true) as Animation
		if _retarget_tracks(clip) > 0:
			var safe_name := requested_name
			if library.has_animation(safe_name):
				continue
			library.add_animation(safe_name, clip)
			loaded_clips.append(safe_name)
	source_root.queue_free()
	if loaded_clips.is_empty():
		animation_player.queue_free()
		animation_player = null
		push_warning("GCSAnimationDirector: no compatible allow-listed clips were imported.")
		return
	var error := animation_player.add_animation_library(library_name, library)
	if error != OK:
		push_warning("GCSAnimationDirector: could not register animation library: %s" % error)
		animation_player.queue_free()
		animation_player = null

func _retarget_tracks(clip: Animation) -> int:
	var compatible := 0
	var skeleton_path := _target_visual.get_path_to(_skeleton)
	for track_index in range(clip.get_track_count()):
		var track_type := clip.track_get_type(track_index)
		if track_type != Animation.TYPE_POSITION_3D and track_type != Animation.TYPE_ROTATION_3D and track_type != Animation.TYPE_SCALE_3D:
			continue
		var source_path := clip.track_get_path(track_index)
		if source_path.get_subname_count() < 1:
			continue
		var source_bone := source_path.get_subname(source_path.get_subname_count() - 1)
		var target_bone := _find_bone_name(source_bone)
		if target_bone.is_empty():
			continue
		clip.track_set_path(track_index, NodePath(str(skeleton_path) + ":" + target_bone))
		compatible += 1
	return compatible

func _find_bone_name(wanted: String) -> String:
	var exact := _skeleton.find_bone(wanted)
	if exact >= 0:
		return _skeleton.get_bone_name(exact)
	for index in range(_skeleton.get_bone_count()):
		var actual := _skeleton.get_bone_name(index)
		if actual.to_lower() == wanted.to_lower():
			return actual
	return ""

func _find_skeleton(node: Node) -> Skeleton3D:
	if node is Skeleton3D:
		return node as Skeleton3D
	for child in node.get_children():
		var found := _find_skeleton(child)
		if found != null:
			return found
	return null

func _find_animation_player(node: Node) -> AnimationPlayer:
	if node is AnimationPlayer:
		return node as AnimationPlayer
	for child in node.get_children():
		var found := _find_animation_player(child)
		if found != null:
			return found
	return null
