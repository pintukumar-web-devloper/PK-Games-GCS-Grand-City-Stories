extends Node
class_name GCSPoliceAnimationRig
## Runtime non-combat animation set for the two rigged police GLBs.
## Builds Idle, Walk, Run and Talking clips from the model's Bip01 skeleton.
## No clips are embedded in the uploaded GLBs, so these are generated at runtime.

@export var character_root_path: NodePath = NodePath("..")
@export var initial_animation := "Idle"
@export var blend_time := 0.18

var animation_player: AnimationPlayer
var _root: Node3D
var _skeleton: Skeleton3D
var _library := AnimationLibrary.new()

func _ready() -> void:
	_root = get_node_or_null(character_root_path) as Node3D
	if _root == null:
		_root = get_parent() as Node3D
	if _root == null:
		push_warning("GCSPoliceAnimationRig: character root not found.")
		return
	_skeleton = _find_skeleton(_root)
	if _skeleton == null:
		push_warning("GCSPoliceAnimationRig: no Skeleton3D found in police model.")
		return
	animation_player = AnimationPlayer.new()
	animation_player.name = "GCSProceduralPoliceAnimationPlayer"
	animation_player.root_node = NodePath("..")
	_root.add_child(animation_player)
	_build_idle()
	_build_walk()
	_build_run()
	_build_talking()
	_build_action_poses()
	var err := animation_player.add_animation_library("police", _library)
	if err != OK:
		push_warning("GCSPoliceAnimationRig: animation library registration failed: %s" % err)
		return
	play(initial_animation)

func play(animation_name: String, custom_blend: float = -1.0) -> bool:
	if animation_player == null or not animation_player.has_animation("police/" + animation_name):
		return false
	animation_player.play("police/" + animation_name, blend_time if custom_blend < 0.0 else custom_blend)
	return true

func _build_idle() -> void:
	var anim := _new_loop("Idle", 2.4)
	_add_swing(anim, ["Spine2", "Spine1"], Vector3(0.012, 0.0, 0.0), 0.035)
	_add_swing(anim, ["Neck"], Vector3(0.0, 0.012, 0.0), 0.025)
	_library.add_animation("Idle", anim)

func _build_walk() -> void:
	var anim := _new_loop("Walk", 1.0)
	_add_swing(anim, ["L Thigh"], Vector3(0.55, 0.0, 0.0), 0.75)
	_add_swing(anim, ["R Thigh"], Vector3(0.55, 0.0, 0.0), -0.75)
	_add_swing(anim, ["L UpperArm"], Vector3(0.62, 0.0, 0.0), -0.62)
	_add_swing(anim, ["R UpperArm"], Vector3(0.62, 0.0, 0.0), 0.62)
	_add_swing(anim, ["L Forearm"], Vector3(0.18, 0.0, 0.0), 0.15)
	_add_swing(anim, ["R Forearm"], Vector3(0.18, 0.0, 0.0), 0.15)
	_add_swing(anim, ["Spine"], Vector3(0.0, 0.0, 0.0), 0.035)
	_library.add_animation("Walk", anim)

func _build_run() -> void:
	var anim := _new_loop("Run", 0.68)
	_add_swing(anim, ["L Thigh"], Vector3(0.8, 0.0, 0.0), 1.0)
	_add_swing(anim, ["R Thigh"], Vector3(0.8, 0.0, 0.0), -1.0)
	_add_swing(anim, ["L UpperArm"], Vector3(0.8, 0.0, 0.0), -0.85)
	_add_swing(anim, ["R UpperArm"], Vector3(0.8, 0.0, 0.0), 0.85)
	_add_swing(anim, ["Spine"], Vector3(0.08, 0.0, 0.0), 0.06)
	_library.add_animation("Run", anim)

func _build_talking() -> void:
	var anim := _new_loop("Talking", 2.0)
	_add_swing(anim, ["Neck"], Vector3(0.0, 0.0, 0.08), 0.12)
	_add_swing(anim, ["Spine2"], Vector3(0.0, 0.0, 0.06), 0.045)
	_add_swing(anim, ["L UpperArm"], Vector3(0.12, 0.0, 0.0), -0.12)
	_library.add_animation("Talking", anim)

func _build_action_poses() -> void:
	_add_pose("Alert", 0.7, [["Spine2", Vector3(0.12, 0.0, 0.0)], ["Neck", Vector3(-0.08, 0.0, 0.0)], ["L UpperArm", Vector3(-0.25, 0.0, 0.0)], ["R UpperArm", Vector3(-0.25, 0.0, 0.0)]])
	_add_pose("DodgeLeft", 0.55, [["Spine", Vector3(0.0, 0.0, 0.28)], ["L Thigh", Vector3(0.0, 0.0, -0.2)], ["R Thigh", Vector3(0.0, 0.0, -0.12)]])
	_add_pose("DodgeRight", 0.55, [["Spine", Vector3(0.0, 0.0, -0.28)], ["L Thigh", Vector3(0.0, 0.0, 0.12)], ["R Thigh", Vector3(0.0, 0.0, 0.2)]])
	_add_pose("HitReact", 0.65, [["Spine2", Vector3(-0.22, 0.0, 0.0)], ["Neck", Vector3(0.12, 0.0, 0.0)], ["L UpperArm", Vector3(-0.3, 0.0, 0.0)], ["R UpperArm", Vector3(-0.3, 0.0, 0.0)]])
	_add_pose("Fall", 0.9, [["Spine", Vector3(-0.55, 0.0, 0.0)], ["L Thigh", Vector3(0.45, 0.0, 0.0)], ["R Thigh", Vector3(0.45, 0.0, 0.0)]])
	_add_pose("Recover", 0.85, [["Spine", Vector3(0.35, 0.0, 0.0)], ["L Thigh", Vector3(-0.25, 0.0, 0.0)], ["R Thigh", Vector3(-0.25, 0.0, 0.0)]])
	_add_pose("ArrestPose", 0.7, [["L UpperArm", Vector3(-0.65, 0.0, 0.0)], ["R UpperArm", Vector3(-0.65, 0.0, 0.0)], ["L Forearm", Vector3(-0.45, 0.0, 0.0)], ["R Forearm", Vector3(-0.45, 0.0, 0.0)]])
	_add_pose("Traffic_Stop_Signal", 0.65, [["R UpperArm", Vector3(-0.95, 0.0, 0.0)], ["R Forearm", Vector3(-0.22, 0.0, 0.0)], ["Spine2", Vector3(0.04, 0.0, 0.0)]])
	_add_pose("Traffic_Go_Signal", 0.65, [["R UpperArm", Vector3(-0.45, 0.0, 0.0)], ["R Forearm", Vector3(0.0, 0.0, 0.35)]])
	_add_pose("Traffic_Direct_Left", 0.65, [["L UpperArm", Vector3(-0.85, 0.0, 0.0)], ["L Forearm", Vector3(0.0, 0.0, 0.25)]])
	_add_pose("Traffic_Direct_Right", 0.65, [["R UpperArm", Vector3(-0.85, 0.0, 0.0)], ["R Forearm", Vector3(0.0, 0.0, -0.25)]])
	_add_pose("Salute", 0.8, [["R UpperArm", Vector3(-0.75, 0.0, 0.0)], ["R Forearm", Vector3(-0.65, 0.0, 0.0)], ["Neck", Vector3(0.0, 0.0, 0.04)]])
	_add_pose("Radio_Call", 0.75, [["R UpperArm", Vector3(-0.55, 0.0, 0.0)], ["R Forearm", Vector3(-0.55, 0.0, 0.0)], ["Neck", Vector3(0.0, 0.0, 0.08)]])
	_add_pose("Write_Ticket", 0.9, [["L UpperArm", Vector3(-0.32, 0.0, 0.0)], ["R UpperArm", Vector3(-0.40, 0.0, 0.0)], ["R Forearm", Vector3(-0.25, 0.0, 0.0)], ["Neck", Vector3(0.12, 0.0, 0.0)]])
	_add_pose("Guide_Pedestrian", 0.8, [["R UpperArm", Vector3(-0.85, 0.0, 0.0)], ["R Forearm", Vector3(0.0, 0.0, 0.18)], ["Neck", Vector3(0.0, 0.0, 0.05)]])
	_add_pose("Point_Direction", 0.7, [["R UpperArm", Vector3(-0.95, 0.0, 0.0)], ["R Forearm", Vector3(-0.12, 0.0, 0.0)]])
	_add_pose("Clipboard_Check", 0.9, [["L UpperArm", Vector3(-0.30, 0.0, 0.0)], ["R UpperArm", Vector3(-0.38, 0.0, 0.0)], ["R Forearm", Vector3(0.25, 0.0, 0.0)], ["Neck", Vector3(0.14, 0.0, 0.0)]])

func _add_pose(label: String, duration: float, poses: Array) -> void:
	var anim := Animation.new()
	anim.resource_name = label
	anim.length = duration
	anim.loop_mode = Animation.LOOP_NONE
	for pose in poses:
		var index := _find_bone(str(pose[0]))
		if index < 0:
			continue
		var bone_name := _skeleton.get_bone_name(index)
		var rest_rotation := _skeleton.get_bone_rest(index).basis.get_rotation_quaternion()
		var track := anim.add_track(Animation.TYPE_ROTATION_3D)
		anim.track_set_path(track, NodePath(str(_root.get_path_to(_skeleton)) + ":" + bone_name))
		var axis_angles: Vector3 = pose[1]
		var angle := axis_angles.length()
		var target := rest_rotation * (Quaternion(axis_angles.normalized(), angle) if angle > 0.0001 else Quaternion.IDENTITY)
		anim.track_insert_key(track, 0.0, rest_rotation)
		anim.track_insert_key(track, duration * 0.35, target)
		anim.track_insert_key(track, duration, rest_rotation)
	_library.add_animation(label, anim)

func _new_loop(label: String, duration: float) -> Animation:
	var anim := Animation.new()
	anim.resource_name = label
	anim.length = duration
	anim.loop_mode = Animation.LOOP_LINEAR
	return anim

func _add_swing(anim: Animation, bone_hints: Array, axis: Vector3, amplitude: float) -> void:
	for hint in bone_hints:
		var index := _find_bone(str(hint))
		if index < 0:
			continue
		var bone_name := _skeleton.get_bone_name(index)
		var rest_rotation := _skeleton.get_bone_rest(index).basis.get_rotation_quaternion()
		var track := anim.add_track(Animation.TYPE_ROTATION_3D)
		var skeleton_path := _root.get_path_to(_skeleton)
		anim.track_set_path(track, NodePath(str(skeleton_path) + ":" + bone_name))
		var times := [0.0, anim.length * 0.25, anim.length * 0.5, anim.length * 0.75, anim.length]
		var angles := [0.0, amplitude, 0.0, -amplitude, 0.0]
		for i in range(times.size()):
			var offset := Quaternion(axis.normalized(), angles[i]) if axis.length_squared() > 0.0001 else Quaternion.IDENTITY
			anim.track_insert_key(track, times[i], rest_rotation * offset)

func _find_bone(hint: String) -> int:
	var wanted := hint.to_lower()
	for i in range(_skeleton.get_bone_count()):
		var actual := _skeleton.get_bone_name(i).to_lower()
		if actual == ("bip01 " + wanted) or actual.ends_with(" " + wanted):
			return i
	return -1

func _find_skeleton(node: Node) -> Skeleton3D:
	if node is Skeleton3D:
		return node as Skeleton3D
	for child in node.get_children():
		var found := _find_skeleton(child)
		if found != null:
			return found
	return null
