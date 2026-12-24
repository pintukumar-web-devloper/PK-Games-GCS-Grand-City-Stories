extends Node
class_name GCSForceWeaponAttachment
## Visual-only weapon prop manager for force-character rigs.
## Weapon scenes must be imported PackedScenes; source archives are not runtime scenes.

@export var police_weapon_scene: PackedScene
@export var army_weapon_scene: PackedScene
@export var navy_weapon_scene: PackedScene
@export var commando_weapon_scene: PackedScene
@export var generic_weapon_scene: PackedScene
@export var scan_interval := 1.0
@export var weapon_scale := Vector3.ONE
@export var hand_position_offset := Vector3.ZERO
@export var hand_rotation_degrees := Vector3.ZERO

const ROLE_HINTS := {
	"police": ["police", "constable", "inspector"],
	"army": ["army", "military"],
	"navy": ["navy", "sailor", "shipcrew"],
	"commando": ["commando", "bodyguard", "escort"]
}
const HAND_HINTS := [
	"bip01 r hand", "r hand", "right hand", "hand_r", "hand.r",
	"mixamorig:righthand", "mixamorig:right_hand", "righthand", "handright"
]

var _scan_left := 0.0
var _attached_skeletons: Dictionary = {}
var _warned_roles: Dictionary = {}

func _ready() -> void:
	if generic_weapon_scene == null:
		var candidate := load("res://AK47.blend")
		if candidate is PackedScene:
			generic_weapon_scene = candidate as PackedScene
	_scan_world()

func _process(delta: float) -> void:
	_scan_left -= delta
	if _scan_left <= 0.0:
		_scan_left = scan_interval
		_scan_world()

func _scan_world() -> void:
	if get_tree().current_scene != null:
		_scan_node(get_tree().current_scene, "")

func _scan_node(node: Node, inherited_role: String) -> void:
	var role := _role_from_name(node.name, inherited_role)
	if node is Skeleton3D and role != "":
		_attach_to_skeleton(node as Skeleton3D, role)
	for child in node.get_children():
		_scan_node(child, role)

func _role_from_name(node_name: String, inherited_role: String) -> String:
	var lowered := node_name.to_lower().replace("_", "").replace("-", "").replace(" ", "")
	for role in ROLE_HINTS.keys():
		for hint in ROLE_HINTS[role]:
			if lowered.contains(hint):
				return role
	return inherited_role

func _weapon_for_role(role: String) -> PackedScene:
	match role:
		"police":
			if police_weapon_scene != null:
				return police_weapon_scene
		"army":
			if army_weapon_scene != null:
				return army_weapon_scene
		"navy":
			if navy_weapon_scene != null:
				return navy_weapon_scene
		"commando":
			if commando_weapon_scene != null:
				return commando_weapon_scene
	return generic_weapon_scene

func _attach_to_skeleton(skeleton: Skeleton3D, role: String) -> void:
	var key := skeleton.get_instance_id()
	if _attached_skeletons.has(key):
		return
	var scene := _weapon_for_role(role)
	if scene == null:
		if not _warned_roles.has(role):
			_warned_roles[role] = true
			push_warning("GCSForceWeaponAttachment: no imported weapon PackedScene assigned for role: " + role)
		return
	var hand_index := _find_hand_bone(skeleton)
	if hand_index < 0:
		return
	var attachment := BoneAttachment3D.new()
	attachment.name = "GCSVisualWeaponAttachment"
	attachment.bone_name = skeleton.get_bone_name(hand_index)
	skeleton.add_child(attachment)
	var weapon := scene.instantiate()
	weapon.name = "GCSVisualWeapon_" + role
	attachment.add_child(weapon)
	if weapon is Node3D:
		var visual := weapon as Node3D
		visual.position = hand_position_offset
		visual.rotation_degrees = hand_rotation_degrees
		visual.scale = weapon_scale
	_attached_skeletons[key] = role

func _find_hand_bone(skeleton: Skeleton3D) -> int:
	for i in range(skeleton.get_bone_count()):
		var bone := skeleton.get_bone_name(i).to_lower().replace("_", "").replace(" ", "")
		for hint in HAND_HINTS:
			var normalized_hint := hint.to_lower().replace("_", "").replace(" ", "")
			if bone == normalized_hint or bone.ends_with(normalized_hint):
				return i
	return -1
