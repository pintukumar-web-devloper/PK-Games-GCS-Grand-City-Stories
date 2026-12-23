extends Node3D
## Original, non-combat escort bodyguard crowd for the player.
## Up to twenty guards unlock across progression tiers and follow the hero.

@export_range(1, 6, 1) var guard_level := 1
@export var follow_speed := 4.2
@export var follow_distance := 3.2

const MAX_GUARDS := 20
const LEVEL_COUNTS := [6, 8, 10, 12, 16, 20]
var _guards: Array[Node3D] = []
var _hero: Node3D
var _time := 0.0
var _suit_dark: StandardMaterial3D
var _suit_light: StandardMaterial3D
var _shirt: StandardMaterial3D
var _skin: StandardMaterial3D
var _hair: StandardMaterial3D
var _shoe: StandardMaterial3D

func _ready() -> void:
	_hero = get_parent().get_node_or_null("PlayerCharacter") as Node3D
	_make_materials()
	for i in range(MAX_GUARDS):
		var guard := _make_guard(i)
		guard.name = "Bodyguard_%02d" % (i + 1)
		add_child(guard)
		_guards.append(guard)
	set_guard_level(guard_level)
	_place_initial_formation()

func _process(delta: float) -> void:
	_time += delta
	if not is_instance_valid(_hero):
		_hero = get_parent().get_node_or_null("PlayerCharacter") as Node3D
		return
	var active := get_active_guard_count()
	for i in range(active):
		var guard := _guards[i]
		var slot := _formation_offset(i)
		var target := _hero.global_position + _hero.global_transform.basis * slot
		target.y = _hero.global_position.y
		var gap := guard.global_position.distance_to(target)
		if gap > 0.12:
			guard.global_position = guard.global_position.move_toward(target, follow_speed * delta)
			var look := _hero.global_position - guard.global_position
			look.y = 0.0
			if look.length() > 0.1:
				guard.rotation.y = lerp_angle(guard.rotation.y, atan2(look.x, look.z), delta * 4.0)
			var stride := sin(_time * 8.0 + float(i)) * minf(gap, 1.0) * 0.22
			(guard.get_node("LeftLeg") as Node3D).rotation.x = stride
			(guard.get_node("RightLeg") as Node3D).rotation.x = -stride
		else:
			(guard.get_node("LeftLeg") as Node3D).rotation.x = 0.0
			(guard.get_node("RightLeg") as Node3D).rotation.x = 0.0

func set_guard_level(level: int) -> void:
	guard_level = clampi(level, 1, 6)
	var active := get_active_guard_count()
	for i in range(_guards.size()):
		_guards[i].visible = i < active

func get_active_guard_count() -> int:
	return LEVEL_COUNTS[clampi(guard_level, 1, 6) - 1]

func get_max_guard_count() -> int:
	return MAX_GUARDS

func _formation_offset(index: int) -> Vector3:
	# Two columns behind the player, expanding into orderly rows.
	var row := int(index / 2) + 1
	var side := -1.0 if index % 2 == 0 else 1.0
	return Vector3(side * (1.55 + float(row / 5) * 0.25), 0.0, float(row) * follow_distance)

func _place_initial_formation() -> void:
	if not is_instance_valid(_hero):
		return
	for i in range(_guards.size()):
		_guards[i].global_position = _hero.global_position + _formation_offset(i)

func _make_materials() -> void:
	_suit_dark = _mat(Color(0.055,0.07,0.10))
	_suit_light = _mat(Color(0.20,0.23,0.27))
	_shirt = _mat(Color(0.78,0.79,0.76))
	_skin = _mat(Color(0.68,0.46,0.32))
	_hair = _mat(Color(0.045,0.035,0.03))
	_shoe = _mat(Color(0.025,0.028,0.035))

func _mat(color: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.roughness = 0.82
	return m

func _make_guard(index: int) -> Node3D:
	var root := Node3D.new()
	var suit: Material = _suit_dark if index % 3 != 0 else _suit_light
	var torso := _part(root, "Torso", Vector3(0.58,0.78,0.30), Vector3(0,1.27,0), suit)
	_part(root, "Shirt", Vector3(0.20,0.58,0.035), Vector3(0,1.28,-0.17), _shirt)
	_part(root, "Head", Vector3(0.36,0.42,0.34), Vector3(0,1.91,0), _skin)
	_part(root, "Hair", Vector3(0.37,0.13,0.35), Vector3(0,2.13,0), _hair)
	var left_leg := _limb(root, "LeftLeg", Vector3(-0.16,0.91,0), Vector3(0.20,0.78,0.22), suit)
	var right_leg := _limb(root, "RightLeg", Vector3(0.16,0.91,0), Vector3(0.20,0.78,0.22), suit)
	_part(left_leg, "Shoe", Vector3(0.23,0.12,0.34), Vector3(0,-0.37,-0.06), _shoe)
	_part(right_leg, "Shoe", Vector3(0.23,0.12,0.34), Vector3(0,-0.37,-0.06), _shoe)
	_limb(root, "LeftArm", Vector3(-0.39,1.54,0), Vector3(0.18,0.68,0.20), suit)
	_limb(root, "RightArm", Vector3(0.39,1.54,0), Vector3(0.18,0.68,0.20), suit)
	return root

func _limb(parent: Node3D, label: String, pivot: Vector3, size: Vector3, material: Material) -> Node3D:
	var limb := Node3D.new()
	limb.name = label
	limb.position = pivot
	parent.add_child(limb)
	_part(limb, "Segment", size, Vector3(0,-size.y*0.5,0), material)
	return limb

func _part(parent: Node3D, label: String, size: Vector3, pos: Vector3, material: Material) -> MeshInstance3D:
	var mesh := BoxMesh.new()
	mesh.size = size
	var node := MeshInstance3D.new()
	node.name = label
	node.mesh = mesh
	node.material_override = material
	node.position = pos
	parent.add_child(node)
	return node
