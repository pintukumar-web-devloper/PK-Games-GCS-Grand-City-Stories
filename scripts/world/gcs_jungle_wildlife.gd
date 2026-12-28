extends Node3D
## Loads the bundled wildlife GLBs directly from wildlife.zip and scatters them through the outer jungle.
## The source archive is kept intact; no imported user assets are overwritten.

const WILDLIFE_ARCHIVE := "res://wildlife.zip"
const SPECIES := ["elephant", "lion", "rhino", "hippo", "fox", "giraffe", "zebra"]

var _living_animals: Array[Dictionary] = []
var _wildlife_time := 0.0


func _process(delta: float) -> void:
	_wildlife_time += delta
	for data in _living_animals:
		var animal: Node3D = data.animal
		var phase: float = float(data.phase)
		var species: String = str(data.species)
		var base_scale: Vector3 = data.base_scale
		# Gentle breathing and alert-idle motion while preserving the imported GLB pose.
		var breath := sin(_wildlife_time * 1.65 + phase) * 0.008
		animal.scale = Vector3(base_scale.x, base_scale.y * (1.0 + breath), base_scale.z)
		var alert_turn := sin(_wildlife_time * 0.31 + phase) * 0.055
		var alert_tilt := sin(_wildlife_time * 0.57 + phase) * 0.012
		animal.rotation.y = float(data.base_yaw) + alert_turn
		animal.rotation.z = alert_tilt
		if species == "elephant" or species == "giraffe":
			animal.rotation.x = sin(_wildlife_time * 0.43 + phase) * 0.009
		else:
			animal.rotation.x = sin(_wildlife_time * 0.68 + phase) * 0.006


func _ready() -> void:
	_spawn_wildlife()


func _load_animal(species: String) -> Node3D:
	var reader := ZIPReader.new()
	if reader.open(WILDLIFE_ARCHIVE) != OK:
		push_warning("GCS wildlife archive could not be opened.")
		return null
	var path := "wildlife/%s.glb" % species
	if not reader.get_files().has(path):
		reader.close()
		push_warning("Missing wildlife model: " + path)
		return null
	var bytes := reader.read_file(path)
	reader.close()
	if bytes.is_empty():
		return null
	var document := GLTFDocument.new()
	var state := GLTFState.new()
	var error := document.append_from_buffer(bytes, "res://", state)
	if error != OK:
		push_warning("Could not import wildlife model: " + species)
		return null
	return document.generate_scene(state)


func _spawn_wildlife() -> void:
	var templates: Dictionary = {}
	for species in SPECIES:
		var model := _load_animal(species)
		if model != null:
			templates[species] = model
	# Keep the animal groups in the forest belt beyond the dense city blocks.
	var placements := [
		["elephant", Vector3(-1430, 0, -1180), 1.0],
		["elephant", Vector3(1510, 0, 1120), 0.92],
		["lion", Vector3(-1640, 0, 980), 0.9],
		["lion", Vector3(1720, 0, -940), 0.86],
		["rhino", Vector3(-1280, 0, 1480), 0.95],
		["rhino", Vector3(1380, 0, -1510), 0.9],
		["hippo", Vector3(970, 0, 1530), 0.95],
		["hippo", Vector3(-1020, 0, 1580), 0.9],
		["fox", Vector3(-1510, 0, -1420), 0.82],
		["fox", Vector3(1600, 0, 1430), 0.82],
		["giraffe", Vector3(1780, 0, 520), 0.9],
		["zebra", Vector3(-1780, 0, 360), 0.9],
		["zebra", Vector3(1460, 0, -1280), 0.88]
	]
	for i in range(placements.size()):
		var entry: Array = placements[i]
		var species: String = entry[0]
		if not templates.has(species):
			continue
		var base_yaw := float(i * 47 % 360) * PI / 180.0
		_spawn_animal_instance(templates[species], species, entry[1], base_yaw, float(entry[2]), i)
	_spawn_preserved_habitat_groups(templates)
	# Remove the temporary templates after all independent instances are created.
	for template in templates.values():
		(template as Node3D).free()


func _spawn_preserved_habitat_groups(templates: Dictionary) -> void:
	var habitats := [
		{"name": "Emerald_Rainforest_Clearings", "center": Vector3(-1380.0, 0.0, 520.0)},
		{"name": "Misty_River_Jungle", "center": Vector3(1380.0, 0.0, 520.0)},
		{"name": "Deep_Canopy_Sanctuary", "center": Vector3(-1380.0, 0.0, -520.0)},
		{"name": "Waterfall_Wildlife_Basin", "center": Vector3(1380.0, 0.0, -520.0)}
	]
	var groups := [
		{"species": "elephant", "count": 2, "scale": 1.0},
		{"species": "hippo", "count": 2, "scale": 0.9},
		{"species": "lion", "count": 2, "scale": 0.85},
		{"species": "rhino", "count": 2, "scale": 0.9},
		{"species": "giraffe", "count": 1, "scale": 0.85},
		{"species": "zebra", "count": 2, "scale": 0.85},
		{"species": "fox", "count": 2, "scale": 0.7}
	]
	var animal_index := 0
	for group in groups:
		var species: String = group["species"]
		if not templates.has(species):
			animal_index += int(group["count"])
			continue
		var habitat: Dictionary = habitats[animal_index % habitats.size()]
		var center: Vector3 = habitat["center"]
		for instance_index in range(int(group["count"])):
			var angle := float(animal_index * 2 + instance_index) * 2.399963
			var radius := 22.0 + float((animal_index * 13 + instance_index * 7) % 34)
			var position := center + Vector3(cos(angle) * radius, 0.0, sin(angle) * radius)
			var spawn_index := 100 + animal_index + instance_index
			_spawn_animal_instance(
				templates[species],
				species,
				position,
				angle,
				float(group["scale"]),
				spawn_index,
				str(habitat["name"])
			)
			animal_index += 1


func _spawn_animal_instance(
	template: Node,
	species: String,
	spawn_position: Vector3,
	base_yaw: float,
	scale_factor: float,
	spawn_index: int,
	group_name: String = "Jungle_Wildlife"
) -> void:
	var animal := (template as Node3D).duplicate() as Node3D
	if animal == null:
		push_error("Could not duplicate imported wildlife model: " + species)
		return
	animal.name = "%s_%s_%02d" % [group_name, species.capitalize(), spawn_index + 1]
	animal.position = spawn_position
	animal.rotation.y = base_yaw
	animal.scale = Vector3.ONE * scale_factor
	add_child(animal)
	_set_model_lod(animal)
	_play_idle_clip(animal, species)
	_living_animals.append(
		{
			"animal": animal,
			"species": species,
			"phase": float(spawn_index) * 1.73,
			"base_scale": animal.scale,
			"base_yaw": base_yaw
		}
	)


func _set_model_lod(animal: Node3D) -> void:
	for node in animal.find_children("*", "GeometryInstance3D", true, false):
		var geometry := node as GeometryInstance3D
		geometry.visibility_range_end = 520.0
		geometry.visibility_range_end_margin = 80.0
		geometry.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_SELF


func _play_idle_clip(animal: Node3D, species: String) -> void:
	var players := animal.find_children("*", "AnimationPlayer", true, false)
	for node in players:
		var player := node as AnimationPlayer
		if player.has_animation("Idle"):
			player.play("Idle")
			return
	push_warning("Imported wildlife model has no playable Idle animation: " + species)
