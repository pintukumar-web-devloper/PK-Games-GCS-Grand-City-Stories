extends Node3D
class_name GCSPolicePatrolDirector
## Abstract wanted-response coordinator for GCS.
## Assign patrol_vehicle_scene and inspector_vehicle_scene after their GLB scenes
## have been imported and configured in Godot. Connect report_crime() to mission/game events.

signal wanted_level_changed(level: int)
signal response_stage_changed(stage: int)

@export var player_path: NodePath = NodePath("../PlayerCharacter")
@export var patrol_vehicle_scene: PackedScene
@export var inspector_vehicle_scene: PackedScene
@export var patrol_route: Array[NodePath] = []
@export_range(1, 5, 1) var max_wanted_level := 5
@export var wanted_decay_seconds := 35.0
@export var patrol_speed := 8.0

var wanted_level := 0
var _player: Node3D
var _patrol_car: Node3D
var _response_cars: Array[Node3D] = []
var _route_index := 0
var _decay_timer := 0.0
var _stage := 0

func _ready() -> void:
	_player = get_node_or_null(player_path) as Node3D
	_spawn_city_patrol()

func _process(delta: float) -> void:
	_move_patrol(delta)
	if wanted_level > 0:
		_decay_timer += delta
		if _decay_timer >= wanted_decay_seconds:
			_decay_timer = 0.0
			set_wanted_level(wanted_level - 1)

## Call once for a game event classified by the game's mission/crime system.
## severity is a game-design score, not a real-world instruction.
func report_crime(severity: int = 1) -> void:
	set_wanted_level(wanted_level + clampi(severity, 1, 2))
	_decay_timer = 0.0

func set_wanted_level(level: int) -> void:
	var next_level := clampi(level, 0, max_wanted_level)
	if next_level == wanted_level:
		return
	wanted_level = next_level
	wanted_level_changed.emit(wanted_level)
	_update_response_stage()

func clear_wanted() -> void:
	set_wanted_level(0)
	_decay_timer = 0.0

func _spawn_city_patrol() -> void:
	if patrol_vehicle_scene == null:
		push_warning("GCSPolicePatrolDirector: assign the Constable black-and-white patrol vehicle scene.")
		return
	_patrol_car = patrol_vehicle_scene.instantiate() as Node3D
	if _patrol_car == null:
		push_warning("GCSPolicePatrolDirector: patrol scene root must be Node3D.")
		return
	_patrol_car.name = "City_Constable_Patrol"
	get_tree().current_scene.add_child(_patrol_car)
	_set_patrol_start()

func _set_patrol_start() -> void:
	var points := _get_route_points()
	if points.size() > 0:
		_patrol_car.global_position = points[0].global_position
		_route_index = 1 if points.size() > 1 else 0

func _move_patrol(delta: float) -> void:
	if wanted_level > 0 or not is_instance_valid(_patrol_car):
		return
	var points := _get_route_points()
	if points.is_empty():
		return
	if points.size() == 1:
		return
	var target := points[_route_index]
	var offset := target.global_position - _patrol_car.global_position
	if offset.length() < 1.5:
		_route_index = (_route_index + 1) % points.size()
		return
	var direction := offset.normalized()
	_patrol_car.global_position += direction * patrol_speed * delta
	_patrol_car.look_at(target.global_position, Vector3.UP)

func _get_route_points() -> Array[Node3D]:
	var result: Array[Node3D] = []
	for path in patrol_route:
		var point := get_node_or_null(path) as Node3D
		if point != null:
			result.append(point)
	return result

func _update_response_stage() -> void:
	var next_stage := 0
	if wanted_level == 1:
		next_stage = 1 # One constable patrol car only.
	elif wanted_level <= 3:
		next_stage = 2 # Additional constable response, when configured.
	elif wanted_level >= 4:
		next_stage = 3 # Inspector vehicle may join, when configured.
	if next_stage == _stage:
		return
	_stage = next_stage
	response_stage_changed.emit(_stage)
	_apply_response_stage()

func _apply_response_stage() -> void:
	if _stage == 0:
		_remove_response_cars()
		return
	if _stage == 1:
		_remove_response_cars()
		return
	# Higher tiers are deliberately gated until the imported vehicle scenes and
	# a tested vehicle-fleet/dispatch system are assigned in the main scene.
	if _stage == 3 and inspector_vehicle_scene == null:
		push_warning("GCSPolicePatrolDirector: inspector vehicle scene is not assigned yet.")
	elif _stage == 2 and patrol_vehicle_scene == null:
		push_warning("GCSPolicePatrolDirector: constable vehicle scene is not assigned yet.")

func _remove_response_cars() -> void:
	for car in _response_cars:
		if is_instance_valid(car):
			car.queue_free()
	_response_cars.clear()
