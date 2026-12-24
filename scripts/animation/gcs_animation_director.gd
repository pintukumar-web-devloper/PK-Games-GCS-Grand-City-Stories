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

func _ready() -> void:
	_target_visual = get_node_or_null(target_visual_path) as Node3D
	if _target_visual == null:
		push_warning("GCSAnimationDirector: target visual was not found: " + str(target_visual_path))
		return
	_skeleton = _find_skeleton(_target_visual)
	if _skeleton == null:
		push_warning("GCSAnimationDirector: target visual has no Skeleton3D.")
		return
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
