extends Node
class_name GCSForceWeaponAttachment
## Visual-only weapon prop attachment for force character rigs.
## Uses the user-uploaded AK47.blend asset. No firing or weapon-operation logic.

@export var weapon_scene: PackedScene
@export var scan_interval := 1.0
@export var weapon_scale := Vector3.ONE
@export var hand_position_offset := Vector3.ZERO
@export var hand_rotation_degrees := Vector3.ZERO

const ROLE_HINTS := ["police", "navy", "army", "commando", "military", "constable", "inspector", "bodyguard", "escort"]
const HAND_HINTS := ["bip01 r hand", "r hand", "right hand", "hand_r", "hand.r", "mixamorig:righthand"]

var _scan_left := 0.0
var _attached_skeletons: Dictionary = {}

func _ready() -> void:
	if weapon_scene == null:
		var candidate := load("res://AK47.blend")
		if candidate is PackedScene:
			weapon_scene = candidate as PackedScene
		else:
			push_warning("GCSForceWeaponAttachment: AK47.blend did not import as a PackedScene. Import it in Godot with Blender available, then assign the imported scene.")
	_scan_world()

func _process(delta: float) -> void:
	_scan_left -= delta
	if _scan_left <= 0.0:
		_scan_left = scan_interval
		_scan_world()

func _scan_world() -> void:
	if weapon_scene == null or get_tree().current_scene == null:
		return
	_scan_node(get_tree().current_scene, false)

func _scan_node(node: Node, inherited_force_role: bool) -> void:
	var node_name := node.name.to_lower()
	var is_force_role := inherited_force_role
	for hint in ROLE_HINTS:
		if node_name.contains(hint):
			is_force_role = true
			break
	if is_force_role and node is Skeleton3D:
		_attach_to_skeleton(node as Skeleton3D)
	for child in node.get_children():
		_scan_node(child, is_force_role)

func _attach_to_skeleton(skeleton: Skeleton3D) -> void:
	var key := skeleton.get_instance_id()
	if _attached_skeletons.has(key):
		return
	var hand_index := _find_hand_bone(skeleton)
	if hand_index < 0:
		return
	var attachment := BoneAttachment3D.new()
	attachment.name = "GCSVisualWeaponAttachment"
	attachment.bone_name = skeleton.get_bone_name(hand_index)
	skeleton.add_child(attachment)
	var weapon := weapon_scene.instantiate()
	weapon.name = "GCSUploadedAK47Visual"
	attachment.add_child(weapon)
	if weapon is Node3D:
		var visual := weapon as Node3D
		visual.position = hand_position_offset
		visual.rotation_degrees = hand_rotation_degrees
		visual.scale = weapon_scale
	_attached_skeletons[key] = true

func _find_hand_bone(skeleton: Skeleton3D) -> int:
	for i in range(skeleton.get_bone_count()):
		var bone := skeleton.get_bone_name(i).to_lower()
		for hint in HAND_HINTS:
			if bone == hint or bone.ends_with(hint):
				return i
	return -1
