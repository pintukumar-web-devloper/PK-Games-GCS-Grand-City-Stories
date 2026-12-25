extends Node
class_name GCSForceWeaponAttachment
## Visual-only loadout attachment for imported character rigs.

@export var player_weapon_scene: PackedScene
@export var police_weapon_scene: PackedScene
@export var police_dual_pistol_scene: PackedScene
@export var army_weapon_scene: PackedScene
@export var navy_weapon_scene: PackedScene
@export var commando_weapon_scene: PackedScene
@export var generic_weapon_scene: PackedScene
@export var m4_weapon_scene: PackedScene
@export var rpg7_weapon_scene: PackedScene
@export var grenade_weapon_scene: PackedScene
@export var scan_interval := 0.75
@export var weapon_scale := Vector3.ONE
@export var hand_position_offset := Vector3.ZERO
@export var hand_rotation_degrees := Vector3.ZERO

const ROLE_HINTS := {
	"player": ["playercharacter", "hero"],
	"police": ["police", "constable", "inspector"],
	"army": ["army", "military", "soldier", "troop"],
	"navy": ["navy", "sailor", "shipcrew", "marine"],
	"commando": ["commando", "bodyguard", "escort", "security"],
	"airforce": ["airforce", "aircrew", "pilot"],
	"pedestrian": ["citycitizen"]
}
const WEAPON_PATHS := {
	"glock17": "res://assets/weapons/glock17.glb",
	"ak47": "res://assets/weapons/ak47.glb",
	"m4": "res://assets/weapons/m4.glb",
	"rpg7": "res://assets/weapons/rpg7.glb",
	"grenade": "res://assets/weapons/grenade.glb"
}
const HAND_HINTS := [
	"bip01 r hand", "r hand", "right hand", "hand_r", "hand.r",
	"mixamorig:righthand", "mixamorig:right_hand", "righthand", "handright"
]

var _scan_left := 0.0
var _attached_skeletons: Dictionary = {}
var _warned_roles: Dictionary = {}
var _weapon_scenes: Dictionary = {}

func _ready() -> void:
	_resolve_default_scenes()
	_scan_world()

func _process(delta: float) -> void:
	_scan_left -= delta
	if _scan_left <= 0.0:
		_scan_left = scan_interval
		_scan_world()

func _resolve_default_scenes() -> void:
	for weapon_type in WEAPON_PATHS:
		_weapon_scenes[weapon_type] = _load_first_scene([WEAPON_PATHS[weapon_type]])
	if player_weapon_scene == null:
		player_weapon_scene = _weapon_scenes["ak47"] as PackedScene
	if police_weapon_scene == null:
		police_weapon_scene = _weapon_scenes["glock17"] as PackedScene
	if army_weapon_scene == null:
		army_weapon_scene = _weapon_scenes["ak47"] as PackedScene
	if navy_weapon_scene == null:
		navy_weapon_scene = _weapon_scenes["ak47"] as PackedScene
	if commando_weapon_scene == null:
		commando_weapon_scene = _weapon_scenes["m4"] as PackedScene
	if m4_weapon_scene == null:
		m4_weapon_scene = _weapon_scenes["m4"] as PackedScene
	if rpg7_weapon_scene == null:
		rpg7_weapon_scene = _weapon_scenes["rpg7"] as PackedScene
	if grenade_weapon_scene == null:
		grenade_weapon_scene = _weapon_scenes["grenade"] as PackedScene
	if generic_weapon_scene == null:
		generic_weapon_scene = _weapon_scenes["ak47"] as PackedScene

func _load_first_scene(paths: Array) -> PackedScene:
	for path in paths:
		if not ResourceLoader.exists(path):
			continue
		var candidate := load(path) as PackedScene
		if candidate != null:
			return candidate
	return null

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

func _weapon_type_for_actor(skeleton: Skeleton3D, role: String) -> String:
	var actor: Node = skeleton
	while actor != null:
		if actor.has_meta("gcs_weapon_type"):
			var tagged_type := str(actor.get_meta("gcs_weapon_type")).to_lower()
			if WEAPON_PATHS.has(tagged_type):
				return tagged_type
		var normalized_name := actor.name.to_lower().replace("_", "").replace("-", "").replace(" ", "")
		if normalized_name.contains("watchtower") or normalized_name.contains("towerguard"):
			return "rpg7"
		if normalized_name.contains("commando") or normalized_name.contains("specialforces"):
			return "m4"
		actor = actor.get_parent()
	match role:
		"police":
			return "glock17"
		"army":
			return "ak47"
		"navy":
			return "ak47"
		"commando", "airforce":
			return "m4"
		"pedestrian":
			return ""
	return ""

func _scene_for_weapon_type(weapon_type: String, role: String) -> PackedScene:
	match weapon_type:
		"glock17":
			return police_weapon_scene if role == "police" else _weapon_scenes["glock17"] as PackedScene
		"ak47":
			return navy_weapon_scene if role == "navy" else army_weapon_scene
		"m4":
			return commando_weapon_scene if role == "commando" else m4_weapon_scene
		"rpg7":
			return rpg7_weapon_scene
		"grenade":
			return grenade_weapon_scene
	return generic_weapon_scene

func _attach_to_skeleton(skeleton: Skeleton3D, role: String) -> void:
	var key := skeleton.get_instance_id()
	if _attached_skeletons.has(key):
		return
	if role == "player":
		_attached_skeletons[key] = "player_managed"
		return
	var weapon_type := _weapon_type_for_actor(skeleton, role)
	if weapon_type.is_empty():
		if role == "pedestrian":
			_attached_skeletons[key] = "unarmed"
		return
	var hand_index := _find_hand_bone(skeleton)
	if hand_index < 0:
		return
	var attachment := BoneAttachment3D.new()
	attachment.name = "GCSVisualWeaponAttachment"
	attachment.bone_name = skeleton.get_bone_name(hand_index)
	skeleton.add_child(attachment)
	var scene := _scene_for_weapon_type(weapon_type, role)
	var weapon: Node = null
	if scene != null:
		weapon = scene.instantiate()
	if not weapon is Node3D:
		if is_instance_valid(weapon):
			weapon.queue_free()
		weapon = _make_placeholder_weapon(weapon_type)
		if not _warned_roles.has(weapon_type):
			_warned_roles[weapon_type] = true
			push_warning("GCSForceWeaponAttachment: using visual fallback for missing weapon scene: " + weapon_type)
	weapon.name = "GCSVisualWeapon_" + weapon_type
	attachment.add_child(weapon)
	if weapon is Node3D:
		var visual := weapon as Node3D
		visual.position = hand_position_offset + _weapon_position_offset(weapon_type)
		visual.rotation_degrees = hand_rotation_degrees + _weapon_rotation_offset(weapon_type)
		visual.scale = weapon_scale * _role_weapon_scale(weapon_type)
	_attached_skeletons[key] = weapon_type
	_set_actor_weapon_animation(skeleton, weapon_type)

func _weapon_position_offset(weapon_type: String) -> Vector3:
	match weapon_type:
		"glock17":
			return Vector3(0.0, -0.015, -0.045)
		"ak47", "m4":
			return Vector3(0.0, -0.01, -0.24)
		"rpg7":
			return Vector3(0.0, 0.0, -0.30)
		_:
			return Vector3(0.0, -0.025, -0.035)

func _weapon_rotation_offset(weapon_type: String) -> Vector3:
	if weapon_type == "ak47" or weapon_type == "m4" or weapon_type == "rpg7":
		return Vector3(0.0, 90.0, 0.0)
	return Vector3.ZERO

func _role_weapon_scale(weapon_type: String) -> Vector3:
	match weapon_type:
		"glock17":
			return Vector3.ONE * 2.5
		"ak47":
			return Vector3.ONE * 0.85
		"m4":
			return Vector3.ONE * 0.015
		"rpg7":
			return Vector3.ONE * 0.2
		_:
			return Vector3.ONE * 0.25

func _set_actor_weapon_animation(skeleton: Skeleton3D, weapon_type: String) -> void:
	var actor: Node = skeleton
	while actor != null:
		var bridge := actor.get_node_or_null("GCSNPCAnimationBridge")
		if bridge != null and bridge.has_method("set_weapon_type"):
			bridge.call("set_weapon_type", weapon_type)
			return
		actor = actor.get_parent()

func _make_placeholder_weapon(weapon_type: String) -> Node3D:
	var root := Node3D.new()
	var body := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = Vector3(0.06, 0.035, 0.16) if weapon_type == "glock17" else Vector3(0.08, 0.08, 0.55)
	body.mesh = mesh
	var material := StandardMaterial3D.new()
	material.albedo_color = Color(0.16, 0.18, 0.19)
	material.metallic = 0.22
	body.material_override = material
	root.add_child(body)
	return root

func _find_hand_bone(skeleton: Skeleton3D, left_hand: bool = false) -> int:
	var hints := ["bip01 l hand", "l hand", "left hand", "hand_l", "hand.l", "mixamorig:lefthand", "mixamorig:left_hand", "lefthand", "handleft"] if left_hand else HAND_HINTS
	for i in range(skeleton.get_bone_count()):
		var bone := skeleton.get_bone_name(i).to_lower().replace("_", "").replace(" ", "")
		for hint in hints:
			var normalized_hint: String = hint.to_lower().replace("_", "").replace(" ", "")
			if bone == normalized_hint or bone.ends_with(normalized_hint):
				return i
	return -1
