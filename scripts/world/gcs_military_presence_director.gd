extends Node3D
## Lightweight fictional military presence director for Angel Valley.
## Soldiers are instantiated only when a compatible character PackedScene is assigned.
## Distant squads sleep to protect low-memory Android devices.

enum AlertState { ROUTINE, ALERTED, RETURNING }

@export var soldier_scene: PackedScene
@export_range(1, 30, 1) var squad_size: int = 28
@export_range(20.0, 500.0, 10.0) var activation_radius: float = 180.0
@export_range(30.0, 700.0, 10.0) var sleep_radius: float = 240.0
@export_range(0.5, 8.0, 0.5) var patrol_speed: float = 2.2
@export var player_path: NodePath = NodePath("../PlayerCharacter")
@export var spawn_marker_paths: Array[NodePath] = []
@export var patrol_marker_paths: Array[NodePath] = []

var _player: Node3D
var _soldiers: Array[Node3D] = []
var _spawn_points: Array[Node3D] = []
var _patrol_points: Array[Node3D] = []
var _alert_state: AlertState = AlertState.ROUTINE
var _patrol_index: int = 0
var _active: bool = false
var _refresh_clock: float = 0.0

func _ready() -> void:
	_player = get_node_or_null(player_path) as Node3D
	_collect_markers(spawn_marker_paths, _spawn_points)
	_collect_markers(patrol_marker_paths, _patrol_points)
	set_process(true)
	if soldier_scene == null:
		push_warning("GCS Military: assign a rigged soldier PackedScene to enable AI squad spawning.")

func _collect_markers(paths: Array[NodePath], target: Array[Node3D]) -> void:
	for marker_path in paths:
		var marker := get_node_or_null(marker_path) as Node3D
		if marker != null:
			target.append(marker)

func _process(delta: float) -> void:
	if _player == null:
		_player = get_node_or_null(player_path) as Node3D
	if _player == null:
		return
	_refresh_clock += delta
	if _refresh_clock >= 1.0:
		_refresh_clock = 0.0
		_update_activation()
	if not _active:
		return
	_update_squad(delta)

func _update_activation() -> void:
	var distance := global_position.distance_to(_player.global_position)
	if not _active and distance <= activation_radius:
		_activate_squad()
	elif _active and distance >= sleep_radius:
		_deactivate_squad()

func _activate_squad() -> void:
	_active = true
	if soldier_scene == null or _spawn_points.is_empty():
		return
	while _soldiers.size() < squad_size:
		var index := _soldiers.size()
		var soldier := soldier_scene.instantiate() as Node3D
		if soldier == null:
			push_warning("GCS Military: soldier scene root must inherit Node3D.")
			return
		add_child(soldier)
		soldier.global_position = _spawn_points[index % _spawn_points.size()].global_position
		soldier.set_meta("gcs_military_alert", int(_alert_state))
		soldier.set_meta("gcs_unit_number", index + 1)
		soldier.set_meta("gcs_unit_role", _get_unit_role(index))
		_add_unit_nameplate(soldier, index)
		_soldiers.append(soldier)

func _get_unit_role(index: int) -> String:
	var roles := ["BASE GUARD", "PATROL", "RADIO OPERATOR", "GATE SECURITY"]
	return roles[index % roles.size()]

func _add_unit_nameplate(soldier: Node3D, index: int) -> void:
	var plate := Label3D.new()
	plate.name = "UnitNameplate"
	plate.text = "%s  %02d" % [_get_unit_role(index), index + 1]
	plate.position = Vector3(0.0, 2.25, 0.0)
	plate.font_size = 28
	plate.outline_size = 6
	plate.pixel_size = 0.004
	plate.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	plate.no_depth_test = true
	plate.modulate = Color(0.88, 0.94, 0.82, 1.0)
	soldier.add_child(plate)

func _deactivate_squad() -> void:
	_active = false
	for soldier in _soldiers:
		if is_instance_valid(soldier):
			soldier.queue_free()
	_soldiers.clear()

func set_military_alerted(value: bool) -> void:
	_alert_state = AlertState.ALERTED if value else AlertState.RETURNING
	for soldier in _soldiers:
		if is_instance_valid(soldier):
			soldier.set_meta("gcs_military_alert", int(_alert_state))

func reset_military_alert() -> void:
	_alert_state = AlertState.ROUTINE
	for soldier in _soldiers:
		if is_instance_valid(soldier):
			soldier.set_meta("gcs_military_alert", int(_alert_state))

func _update_squad(delta: float) -> void:
	if _patrol_points.is_empty():
		return
	var target := _patrol_points[_patrol_index]
	if not is_instance_valid(target):
		return
	for soldier in _soldiers:
		if not is_instance_valid(soldier):
			continue
		var offset := target.global_position - soldier.global_position
		offset.y = 0.0
		if offset.length() > 0.8:
			var direction := offset.normalized()
			if soldier is CharacterBody3D:
				var body := soldier as CharacterBody3D
				body.velocity.x = direction.x * patrol_speed
				body.velocity.z = direction.z * patrol_speed
				body.move_and_slide()
			else:
				soldier.global_position += direction * patrol_speed * delta
			soldier.look_at(Vector3(target.global_position.x, soldier.global_position.y, target.global_position.z), Vector3.UP)
	if _soldiers.size() > 0 and _soldiers[0].global_position.distance_to(target.global_position) < 1.2:
		_patrol_index = (_patrol_index + 1) % _patrol_points.size()

func get_active_soldier_count() -> int:
	return _soldiers.size()
