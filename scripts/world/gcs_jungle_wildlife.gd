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
		var animal: Node3D = (templates[species] as Node3D).duplicate()
		animal.name = "Jungle_Wildlife_%s_%02d" % [species.capitalize(), i + 1]
		animal.position = entry[1]
		var base_yaw := float(i * 47 % 360) * PI / 180.0
		animal.rotation.y = base_yaw
		var scale_factor: float = entry[2]
		animal.scale = Vector3.ONE * scale_factor
		add_child(animal)
		_start_imported_animal_animation(animal)
		_living_animals.append({
			"animal": animal,
			"species": species,
			"phase": float(i) * 1.73,
			"base_scale": animal.scale,
			"base_yaw": base_yaw
		})
	# Remove the temporary templates after all independent instances are created.
	for template in templates.values():
		(template as Node3D).free()

func _start_imported_animal_animation(animal: Node) -> bool:
	var player := _find_animation_player(animal)
	if player == null:
		return false
	var candidates: Array[String] = []
	for clip_name in player.get_animation_list():
		if clip_name.to_upper() == "RESET":
			continue
		candidates.append(clip_name)
		var normalized := clip_name.to_lower()
		if normalized.contains("idle") or normalized.contains("walk") or normalized.contains("breath"):
			player.play(clip_name)
			return true
	if not candidates.is_empty():
		player.play(candidates[0])
		return true
	return false

func _find_animation_player(node: Node) -> AnimationPlayer:
	if node is AnimationPlayer:
		return node as AnimationPlayer
	for child in node.get_children():
		var found := _find_animation_player(child)
		if found != null:
			return found
	return null
