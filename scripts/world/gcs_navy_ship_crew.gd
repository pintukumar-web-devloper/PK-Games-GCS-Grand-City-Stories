extends Node3D
## Distance-based visual navy crew for each fictional Missouri display ship.
## Crew are ordinary deck personnel; this script adds no combat or weapon behaviour.

@export var crew_scene: PackedScene
@export_range(1, 35, 1) var crew_count: int = 32
@export var deck_width: float = 30.0
@export var deck_length: float = 90.0
@export var deck_local_center: Vector3 = Vector3.ZERO
@export_range(100.0, 1200.0, 25.0) var activation_radius: float = 600.0
@export_range(150.0, 1500.0, 25.0) var sleep_radius: float = 750.0

const RPG_COMMANDO_COUNT := 7

var _player: Node3D
var _crew: Array[Node3D] = []
var _refresh_time: float = 0.0

func _ready() -> void:
	set_process(true)
	if crew_scene == null:
		push_warning("Navy ship crew model is unavailable; ship will remain without crew visuals.")

func _process(delta: float) -> void:
	_refresh_time += delta
	if _refresh_time < 1.0:
		return
	_refresh_time = 0.0
	if _player == null or not is_instance_valid(_player):
		_player = get_tree().get_first_node_in_group("player") as Node3D
	if _player == null:
		return
	var distance := global_position.distance_to(_player.global_position)
	if _crew.is_empty() and distance <= activation_radius:
		_spawn_crew()
	elif not _crew.is_empty() and distance >= sleep_radius:
		_clear_crew()

func _spawn_crew() -> void:
	if crew_scene == null:
		return
	for i in range(crew_count):
		var person := crew_scene.instantiate() as Node3D
		if person == null:
			push_warning("Navy crew asset root must be Node3D.")
			return
		var is_commando := i < RPG_COMMANDO_COUNT
		person.name = ("Navy_Commando_%02d" if is_commando else "Navy_Deck_Crew_%02d") % (i + 1)
		person.set_meta("gcs_weapon_type", "rpg7" if is_commando else ("m4" if i % 2 == 0 else "ak47"))
		var columns := 8
		var row := int(i / columns)
		var column := i % columns
		var x_step := minf(deck_width * 0.13, 4.0)
		var z_step := minf(deck_length * 0.105, 7.0)
		var x := (float(column) - 3.5) * x_step
		var z := (float(row) - 1.5) * z_step + deck_length * 0.12
		person.position = deck_local_center + Vector3(x, 1.0, z)
		person.rotation.y = float((i * 47) % 360) * PI / 180.0
		person.scale = Vector3.ONE * 0.8
		add_child(person)
		_add_animation_bridge(person)
		_crew.append(person)

func _add_animation_bridge(person: Node3D) -> void:
	var bridge_script := load("res://scripts/animation/gcs_npc_animation_bridge.gd") as Script
	if bridge_script == null:
		push_warning("Navy ship crew animation bridge script could not be loaded.")
		return
	var bridge := Node.new()
	bridge.name = "GCSNPCAnimationBridge"
	bridge.set_script(bridge_script)
	bridge.set("visual_path", NodePath(".."))
	person.add_child(bridge)

func _clear_crew() -> void:
	for person in _crew:
		if is_instance_valid(person):
			person.queue_free()
	_crew.clear()

func get_visible_crew_count() -> int:
	return _crew.size()
