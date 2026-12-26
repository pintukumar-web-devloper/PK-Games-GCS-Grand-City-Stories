extends Node
class_name GCSVehicleCharacterAnimator
## Procedural arm gestures layered over the imported seated-driving clip.

@export var visual_path: NodePath = NodePath("../HeroVisual")

enum Action { NONE, ENTERING, DRIVING, EXITING }

var _skeleton: Skeleton3D
var _director: Node
var _action := Action.NONE
var _shift_elapsed := 1.0
var _pose_elapsed := 0.0

func _ready() -> void:
	process_priority = 100
	var visual := get_node_or_null(visual_path)
	if visual == null:
		push_warning("GCS vehicle animation: character visual was not found.")
		return
	_skeleton = _find_skeleton(visual)
	if _skeleton == null:
		push_warning("GCS vehicle animation: character skeleton was not found.")
		return
	_director = get_parent().get_node_or_null("GCSExtraAnimationDirector")

func begin_enter() -> void:
	_action = Action.ENTERING
	_pose_elapsed = 0.0
	if _director != null:
		_director.call("stop_animation")

func begin_driving() -> void:
	_action = Action.DRIVING
	_pose_elapsed = 0.0
	if _director != null and _director.has_method("play_animation"):
		_director.call("play_animation", "Driving", 0.32)

func play_gear_shift() -> void:
	if _action == Action.DRIVING:
		_shift_elapsed = 0.0

func begin_exit() -> void:
	_action = Action.EXITING
	_pose_elapsed = 0.0
	if _director != null:
		_director.call("stop_animation")

func finish_vehicle_action() -> void:
	_action = Action.NONE
	if _skeleton != null:
		for bone_index in range(_skeleton.get_bone_count()):
			_skeleton.reset_bone_pose(bone_index)

func _process(delta: float) -> void:
	if _skeleton == null or _action == Action.NONE:
		return
	_pose_elapsed += delta
	_shift_elapsed = minf(1.0, _shift_elapsed + delta / 0.62)
	var shift_blend := sin(clampf(_shift_elapsed, 0.0, 1.0) * PI)
	for bone_index in range(_skeleton.get_bone_count()):
		var role := _bone_role(_skeleton.get_bone_name(bone_index))
		if role.is_empty():
			continue
		var pose := _pose_for_role(role, shift_blend)
		var rest_rotation := _skeleton.get_bone_rest(bone_index).basis.get_rotation_quaternion()
		_skeleton.set_bone_pose_rotation(bone_index, rest_rotation * pose)

func _pose_for_role(role: String, shift_blend: float) -> Quaternion:
	var angle := 0.0
	var axis := Vector3.RIGHT
	match _action:
		Action.ENTERING:
			if role == "right_upper":
				angle = -0.62
			elif role == "right_forearm":
				angle = -0.88
			elif role == "right_hand":
				angle = 0.12
		Action.DRIVING:
			if role == "left_upper":
				axis = Vector3.FORWARD
				angle = 0.62
			elif role == "left_forearm":
				angle = -0.96
			elif role == "left_hand":
				angle = 0.12
			elif role == "right_upper":
				angle = -0.30 - 0.22 * shift_blend
			elif role == "right_forearm":
				angle = -0.72 + 0.92 * shift_blend
			elif role == "right_hand":
				angle = 0.10 + 0.22 * shift_blend
		Action.EXITING:
			if role == "right_upper":
				angle = -0.54
			elif role == "right_forearm":
				angle = -0.40
	return Quaternion(axis, angle)

func _bone_role(bone_name: String) -> String:
	var normalized := bone_name.to_lower().replace("mixamorig:", "").replace("_", "").replace(".", "").replace(" ", "")
	var is_left := normalized.contains("left") or normalized.begins_with("l")
	var is_right := normalized.contains("right") or normalized.begins_with("r")
	if not is_left and not is_right:
		return ""
	var side := "left" if is_left else "right"
	if normalized.contains("forearm") or normalized.contains("lowerarm"):
		return side + "_forearm"
	if normalized.ends_with("hand") or normalized.contains("hand"):
		return side + "_hand"
	if normalized.contains("upperarm") or normalized.ends_with("arm") or normalized.contains("shoulder"):
		return side + "_upper"
	return ""

func _find_skeleton(node: Node) -> Skeleton3D:
	if node is Skeleton3D:
		return node as Skeleton3D
	for child in node.get_children():
		var found := _find_skeleton(child)
		if found != null:
			return found
	return null
