extends Node3D
## Bodyguard formation controller. Uses imported 3D model scenes only.
## No primitive/box placeholder characters are generated.

@export var guard_model_scene: PackedScene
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

func _ready() -> void:
	_resolve_hero()
	_spawn_model_guards()
	set_guard_level(guard_level)

func _physics_process(delta: float) -> void:
	if not is_instance_valid(_hero):
		_resolve_hero()
		return
	if not follow_enabled:
		return
	for i in range(mini(_active_count, _guards.size())):
		var guard := _guards[i]
		if not is_instance_valid(guard):
			continue
		var target := _hero.global_transform * _formation_offset(i)
		var gap := guard.global_position.distance_to(target)
		if gap > catchup_distance:
			guard.global_position = target
		elif gap > 0.12:
			guard.global_position = guard.global_position.move_toward(target, follow_speed * delta)
		_face_hero(guard, delta)

func _spawn_model_guards() -> void:
	_guards.clear()
	if guard_model_scene == null:
		push_warning("Bodyguard model scene is not assigned. No placeholder boxes will be created.")
		return
	for i in range(MAX_GUARDS):
		var instance := guard_model_scene.instantiate()
		if not instance is Node3D:
			push_warning("Bodyguard model scene root must inherit Node3D.")
			instance.queue_free()
			continue
		var guard := instance as Node3D
		guard.name = "Bodyguard_%02d" % (i + 1)
		add_child(guard)
		_guards.append(guard)
	_place_initial_formation()

func _resolve_hero() -> void:
	var root := get_tree().current_scene
	if root == null:
		return
	_hero = root.find_child("PlayerCharacter", true, false) as Node3D

func set_guard_level(level: int) -> void:
	guard_level = clampi(level, 1, 6)
	_active_count = LEVEL_COUNTS[guard_level - 1]
	_update_visibility()
	_place_initial_formation()

func set_guard_count(count: int) -> void:
	_active_count = clampi(count, 1, MAX_GUARDS)
	for i in range(LEVEL_COUNTS.size()):
		if _active_count <= LEVEL_COUNTS[i]:
			guard_level = i + 1
			break
	_update_visibility()
	_place_initial_formation()

func get_active_guard_count() -> int:
	return _active_count

func get_spawned_guard_count() -> int:
	return _guards.size()

func get_max_guard_count() -> int:
	return MAX_GUARDS

func command_follow(enabled: bool) -> void:
	follow_enabled = enabled
	if enabled:
		_place_initial_formation()

func _update_visibility() -> void:
	for i in range(_guards.size()):
		_guards[i].visible = i < _active_count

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
