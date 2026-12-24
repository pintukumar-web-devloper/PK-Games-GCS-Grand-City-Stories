extends Node3D
## GCS companion bodyguards. Lightweight procedural visuals for mobile.
## The escort is non-combat: guards follow and keep formation around the hero.

@export_range(1, 6, 1) var guard_level := 1
@export var follow_speed := 4.2
@export var follow_distance := 3.2
@export var follow_enabled := true
@export var formation_width := 1.55
@export var catchup_distance := 12.0

const MAX_GUARDS := 20
const LEVEL_COUNTS := [6, 8, 10, 12, 16, 20]

var _guards: Array[Node3D] = []
var _hero: Node3D
var _active_count := 6
var _time := 0.0
var _suit_dark: StandardMaterial3D
var _suit_light: StandardMaterial3D
var _shirt: StandardMaterial3D
var _skin: StandardMaterial3D
var _hair: StandardMaterial3D
var _shoe: StandardMaterial3D

func _ready() -> void:
	_resolve_hero()
	_make_materials()
	for i in range(MAX_GUARDS):
		var guard := _make_guard(i)
		guard.name = "Bodyguard_%02d" % (i + 1)
		add_child(guard)
		_guards.append(guard)
	set_guard_level(guard_level)
	_place_initial_formation()

func _physics_process(delta: float) -> void:
	_time += delta
	if not is_instance_valid(_hero):
		_resolve_hero()
		return
	if not follow_enabled:
		_animate_idle_guards(delta)
		return

	var active := get_active_guard_count()
	for i in range(active):
		var guard := _guards[i]
		var target := _hero.global_transform * _formation_offset(i)
		var gap := guard.global_position.distance_to(target)
		if gap > catchup_distance:
			guard.global_position = target
		elif gap > 0.12:
			guard.global_position = guard.global_position.move_toward(target, follow_speed * delta)
		_face_hero(guard, delta)
		_animate_guard(guard, i, gap)

func _resolve_hero() -> void:
	var root := get_tree().current_scene
	if root == null:
		return
	_hero = root.find_child("PlayerCharacter", true, false) as Node3D

func set_guard_level(level: int) -> void:
	guard_level = clampi(level, 1, 6)
	var active := get_active_guard_count()
	_active_count = active
	for i in range(_guards.size()):
		_guards[i].visible = i < active
	_place_initial_formation()

func set_guard_count(count: int) -> void:
	var safe_count := clampi(count, 1, MAX_GUARDS)
	var level := 1
	for i in range(LEVEL_COUNTS.size()):
		if safe_count <= LEVEL_COUNTS[i]:
			level = i + 1
			break
	guard_level = level
	set_guard_level(level)
	_active_count = safe_count
	# Allow an exact count for missions/rewards, not only tier presets.
	for i in range(_guards.size()):
		_guards[i].visible = i < safe_count

func get_active_guard_count() -> int:
	return _active_count

func get_max_guard_count() -> int:
	return MAX_GUARDS

func command_follow(enabled: bool) -> void:
	follow_enabled = enabled
	if enabled:
		_place_initial_formation()

func _formation_offset(index: int) -> Vector3:
	var row := int(index / 2) + 1
	var side := -1.0 if index % 2 == 0 else 1.0
	var extra_width := (float(row) / 5.0) * 0.25
	return Vector3(side * (formation_width + extra_width), 0.0, float(row) * follow_distance)

func _place_initial_formation() -> void:
	if not is_instance_valid(_hero):
		return
	for i in range(_guards.size()):
		_guards[i].global_position = _hero.global_transform * _formation_offset(i)

func _face_hero(guard: Node3D, delta: float) -> void:
	var look := _hero.global_position - guard.global_position
	look.y = 0.0
	if look.length() > 0.1:
		guard.rotation.y = lerp_angle(guard.rotation.y, atan2(look.x, look.z), delta * 4.0)

func _animate_idle_guards(delta: float) -> void:
	for i in range(get_active_guard_count()):
		var guard := _guards[i]
		var look := _hero.global_position - guard.global_position
		look.y = 0.0
		if look.length() > 0.1:
			guard.rotation.y = lerp_angle(guard.rotation.y, atan2(look.x, look.z), delta * 2.0)
		_animate_guard(guard, i, 0.0)

func _animate_guard(guard: Node3D, index: int, gap: float) -> void:
	var moving := follow_enabled and gap > 0.18
	var phase := _time * 7.5 + float(index) * 0.83
	var swing := sin(phase) * 0.42 if moving else sin(_time * 1.4 + float(index)) * 0.025
	var left_leg := guard.get_node_or_null("LeftLeg") as Node3D
	var right_leg := guard.get_node_or_null("RightLeg") as Node3D
	var left_arm := guard.get_node_or_null("LeftArm") as Node3D
	var right_arm := guard.get_node_or_null("RightArm") as Node3D
	if left_leg: left_leg.rotation.x = swing
	if right_leg: right_leg.rotation.x = -swing
	if left_arm: left_arm.rotation.x = -swing * 0.65
	if right_arm: right_arm.rotation.x = swing * 0.65
	var torso := guard.get_node_or_null("Torso") as Node3D
	if torso:
		torso.position.y = 1.27 + sin(_time * 2.0 + float(index)) * 0.018

func _make_materials() -> void:
	_suit_dark = _mat(Color(0.055, 0.07, 0.10))
	_suit_light = _mat(Color(0.20, 0.23, 0.27))
	_shirt = _mat(Color(0.78, 0.79, 0.76))
	_skin = _mat(Color(0.68, 0.46, 0.32))
	_hair = _mat(Color(0.045, 0.035, 0.03))
	_shoe = _mat(Color(0.025, 0.028, 0.035))

func _mat(color: Color) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = 0.82
	return material

func _make_guard(index: int) -> Node3D:
	var root := Node3D.new()
	var suit: Material = _suit_dark if index % 3 != 0 else _suit_light
	_part(root, "Torso", Vector3(0.58, 0.78, 0.30), Vector3(0, 1.27, 0), suit)
	_part(root, "Shirt", Vector3(0.20, 0.58, 0.035), Vector3(0, 1.28, -0.17), _shirt)
	_part(root, "Head", Vector3(0.36, 0.42, 0.34), Vector3(0, 1.91, 0), _skin)
	_part(root, "Hair", Vector3(0.37, 0.13, 0.35), Vector3(0, 2.13, 0), _hair)
	var left_leg := _limb(root, "LeftLeg", Vector3(-0.16, 0.91, 0), Vector3(0.20, 0.78, 0.22), suit)
	var right_leg := _limb(root, "RightLeg", Vector3(0.16, 0.91, 0), Vector3(0.20, 0.78, 0.22), suit)
	_part(left_leg, "Shoe", Vector3(0.23, 0.12, 0.34), Vector3(0, -0.37, -0.06), _shoe)
	_part(right_leg, "Shoe", Vector3(0.23, 0.12, 0.34), Vector3(0, -0.37, -0.06), _shoe)
	_limb(root, "LeftArm", Vector3(-0.39, 1.54, 0), Vector3(0.18, 0.68, 0.20), suit)
	_limb(root, "RightArm", Vector3(0.39, 1.54, 0), Vector3(0.18, 0.68, 0.20), suit)
	return root

func _limb(parent: Node3D, label: String, pivot: Vector3, size: Vector3, material: Material) -> Node3D:
	var limb := Node3D.new()
	limb.name = label
	limb.position = pivot
	parent.add_child(limb)
	_part(limb, "Segment", size, Vector3(0, -size.y * 0.5, 0), material)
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
