extends Node3D
class_name GCSPoliceResponse
## Spawns non-combat police response groups using the two uploaded rigged GLB officers.
## Call request_constable_response() or request_inspector_response() from the game's wanted/mission logic.

@export var player_path: NodePath = NodePath("../PlayerCharacter")
@export var vehicle_fleet_path: NodePath = NodePath("../CityVehicleFleet")
@export var response_distance := 24.0
@export var constable_model_path := "res://Police_Male_01.glb"
@export var inspector_model_path := "res://Police_Male_03.glb"

var _player: Node3D
var _fleet: Node
var _active_units: Array[Node3D] = []

func _ready() -> void:
	_player = get_node_or_null(player_path) as Node3D
	_fleet = get_node_or_null(vehicle_fleet_path)
	if _player == null:
		push_warning("GCSPoliceResponse: PlayerCharacter not found.")
	if _fleet == null or not _fleet.has_method("create_car"):
		push_warning("GCSPoliceResponse: CityVehicleFleet with create_car() not found.")

func request_constable_response() -> void:
	_clear_previous_response()
	_spawn_team(false)

func request_inspector_response() -> void:
	_clear_previous_response()
	_spawn_team(true)

func play_officer_animation(animation_name: String) -> int:
	var played_count := 0
	for unit in _active_units:
		if not is_instance_valid(unit):
			continue
		var rig := unit.get_node_or_null("GCSPoliceAnimationRig")
		if rig != null and rig.has_method("play"):
			if bool(rig.call("play", animation_name)):
				played_count += 1
	return played_count

func clear_response() -> void:
	_clear_previous_response()

func _spawn_team(with_inspector: bool) -> void:
	if _player == null or _fleet == null:
		return
	var forward := -_player.global_transform.basis.z
	forward.y = 0.0
	if forward.length_squared() < 0.001:
		forward = Vector3.FORWARD
	forward = forward.normalized()
	var right := Vector3.UP.cross(forward).normalized()
	var base := _player.global_position - forward * response_distance
	if with_inspector:
		_spawn_vehicle_team(base - right * 4.0, 20, 4, true)
		_spawn_vehicle_team(base + right * 4.0 - forward * 7.0, 21, 4, false)
	else:
		_spawn_vehicle_team(base, 20, 4, false)

func _spawn_vehicle_team(position: Vector3, car_index: int, officer_count: int, lead_car: bool) -> void:
	var car := _fleet.call("create_car", car_index) as Node3D
	if car == null:
		push_warning("GCSPoliceResponse: could not create response vehicle.")
		return
	car.name = "Police_Response_Car"
	get_tree().current_scene.add_child(car)
	car.global_position = position
	car.look_at(Vector3(_player.global_position.x, position.y, _player.global_position.z), Vector3.UP)
	_active_units.append(car)

	for i in range(officer_count):
		var officer_path := inspector_model_path if lead_car and i == 0 else constable_model_path
		var packed := load(officer_path) as PackedScene
		if packed == null:
			push_warning("GCSPoliceResponse: missing officer GLB: " + officer_path)
			continue
		var officer := packed.instantiate() as Node3D
		if officer == null:
			continue
		officer.name = "Inspector" if lead_car and i == 0 else "Constable_%02d" % (i + 1)
		officer.set_meta("gcs_weapon_type", "glock17")
		car.add_child(officer)
		officer.scale = Vector3.ONE * 0.82
		var seat_positions := [
			Vector3(-0.42, 0.48, -0.05),
			Vector3(0.42, 0.48, -0.05),
			Vector3(-0.42, 0.48, 0.62),
			Vector3(0.42, 0.48, 0.62)
		]
		officer.position = seat_positions[i % seat_positions.size()]
		officer.rotation.y = PI
		_attach_animation_rig(officer)
		_active_units.append(officer)

func _attach_animation_rig(character: Node3D) -> void:
	var rig_script := load("res://scripts/animation/gcs_police_animation_rig.gd") as Script
	if rig_script == null:
		push_warning("GCSPoliceResponse: procedural police animation script missing.")
	else:
		var rig := Node.new()
		rig.name = "GCSPoliceAnimationRig"
		rig.set_script(rig_script)
		rig.set("character_root_path", NodePath(".."))
		rig.set("initial_animation", "Idle")
		character.add_child(rig)
	var bridge_script := load("res://scripts/animation/gcs_npc_animation_bridge.gd") as Script
	if bridge_script == null:
		push_warning("GCSPoliceResponse: NPC weapon pose bridge script missing.")
		return
	var bridge := Node.new()
	bridge.name = "GCSNPCAnimationBridge"
	bridge.set_script(bridge_script)
	bridge.set("visual_path", NodePath(".."))
	character.add_child(bridge)

func _clear_previous_response() -> void:
	for unit in _active_units:
		if is_instance_valid(unit):
			if unit.get_parent() != null:
				unit.get_parent().remove_child(unit)
			unit.queue_free()
	_active_units.clear()
