extends Node3D
## Procedural GCS villa outdoor courtyard.
## Creates a pool, tiled deck, sun loungers, parasols, swing, sofa set,
## planting beds and warm garden lights using native Godot meshes.
## Attach this scene beside the villa exterior after checking its scale.

@export var courtyard_width := 22.0
@export var courtyard_depth := 18.0
@export var build_on_ready := true

var _root: Node3D
var _materials: Dictionary = {}

func _ready() -> void:
	if build_on_ready:
		build_courtyard()

func build_courtyard() -> void:
	if _root != null:
		_root.queue_free()
	_root = Node3D.new()
	_root.name = "GCS_Villa_Courtyard_Generated"
	add_child(_root)
	_make_materials()
	_make_deck()
	_make_pool()
	_make_pool_furniture()
	_make_lounge()
	_make_swing()
	_make_garden()
	_make_lights()

func _make_materials() -> void:
	_materials = {
		"deck": _mat(Color(0.72, 0.68, 0.59), 0.0, 0.18),
		"stone": _mat(Color(0.84, 0.82, 0.75), 0.0, 0.22),
		"water": _mat(Color(0.025, 0.48, 0.68, 0.78), 0.25, 0.08, true),
		"dark": _mat(Color(0.075, 0.09, 0.105), 0.0, 0.32),
		"wood": _mat(Color(0.34, 0.19, 0.105), 0.0, 0.32),
		"fabric": _mat(Color(0.91, 0.88, 0.79), 0.0, 0.72),
		"cushion": _mat(Color(0.18, 0.32, 0.36), 0.0, 0.75),
		"green": _mat(Color(0.12, 0.30, 0.12), 0.0, 0.9),
		"trunk": _mat(Color(0.31, 0.19, 0.11), 0.0, 0.9),
		"metal": _mat(Color(0.16, 0.18, 0.19), 0.72, 0.25),
		"warm": _mat(Color(1.0, 0.72, 0.36), 0.0, 0.4, true),
	}

func _mat(color: Color, metallic := 0.0, roughness := 0.6, emission := false) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.metallic = metallic
	m.roughness = roughness
	if emission:
		m.emission_enabled = true
		m.emission = color
		m.emission_energy_multiplier = 0.7
	return m

func _make_deck() -> void:
	_box("Courtyard_Base", Vector3(courtyard_width, 0.28, courtyard_depth), Vector3(0, -0.14, 0), "deck")
	# Border strips give the deck a clean architectural edge.
	_box("Deck_Edge_Front", Vector3(courtyard_width, 0.18, 0.22), Vector3(0, 0.03, courtyard_depth * 0.5), "stone")
	_box("Deck_Edge_Back", Vector3(courtyard_width, 0.18, 0.22), Vector3(0, 0.03, -courtyard_depth * 0.5), "stone")

func _make_pool() -> void:
	var pool_x := -4.0
	var pool_z := -1.0
	_box("Pool_Outer_Rim", Vector3(9.2, 0.42, 6.2), Vector3(pool_x, 0.12, pool_z), "stone")
	_box("Pool_Basin", Vector3(8.55, 0.30, 5.55), Vector3(pool_x, -0.12, pool_z), "cushion")
	_box("Pool_Water", Vector3(8.28, 0.035, 5.28), Vector3(pool_x, 0.055, pool_z), "water")
	# Shallow entry steps on the near-right corner.
	for i in range(3):
		_box("Pool_Step_%d" % i, Vector3(1.1, 0.12, 0.48), Vector3(0.25, 0.02 - i * 0.11, 1.45 + i * 0.45), "stone")

func _make_pool_furniture() -> void:
	for i in range(3):
		var x := 2.2 + i * 1.45
		_make_lounger("Pool_Lounger_%d" % i, Vector3(x, 0.08, -2.6), -0.08)
	# Two parasols, each with pole and canopy.
	_make_parasol(Vector3(2.8, 0.0, -5.4))
	_make_parasol(Vector3(6.0, 0.0, -5.4))
	# Small side tables.
	for x in [2.8, 6.0]:
		_cylinder("Pool_Side_Table", 0.42, 0.48, Vector3(x, 0.25, -3.65), "stone", 20)

func _make_lounger(label: String, pos: Vector3, tilt: float) -> void:
	var chair := Node3D.new()
	chair.name = label
	chair.position = pos
	chair.rotation.y = tilt
	_root.add_child(chair)
	_box_at(chair, "Lounger_Base", Vector3(0.92, 0.12, 2.05), Vector3(0, 0.22, 0), "metal")
	_box_at(chair, "Lounger_Cushion", Vector3(0.86, 0.12, 1.95), Vector3(0, 0.32, 0), "fabric")
	_box_at(chair, "Lounger_Back", Vector3(0.86, 0.12, 1.0), Vector3(0, 0.65, -0.46), "cushion")
	for x in [-0.36, 0.36]:
		for z in [-0.78, 0.78]:
			_box_at(chair, "Lounger_Leg", Vector3(0.07, 0.24, 0.07), Vector3(x, 0.10, z), "metal")

func _make_parasol(pos: Vector3) -> void:
	_cylinder("Parasol_Pole", 0.045, 2.1, pos + Vector3(0, 1.05, 0), "metal")
	var canopy := _sphere("Parasol_Canopy", Vector3(1.25, 0.30, 1.25), pos + Vector3(0, 2.12, 0), "fabric")
	canopy.scale.y = 0.42

func _make_lounge() -> void:
	# Covered outdoor seating area at the far-right side.
	_box("Lounge_Rug", Vector3(6.4, 0.06, 3.8), Vector3(6.1, 0.05, 3.0), "stone")
	_box("Outdoor_Sofa_Base", Vector3(4.0, 0.48, 0.95), Vector3(6.0, 0.34, 3.9), "wood")
	_box("Outdoor_Sofa_Cushion", Vector3(3.8, 0.18, 0.85), Vector3(6.0, 0.66, 3.9), "fabric")
	_box("Outdoor_Sofa_Back", Vector3(4.0, 0.85, 0.20), Vector3(6.0, 1.02, 4.28), "cushion")
	for x in [4.2, 7.8]:
		_box("Sofa_Arm", Vector3(0.25, 0.58, 1.0), Vector3(x, 0.68, 3.9), "wood")
	_box("Lounge_Coffee_Table", Vector3(1.8, 0.12, 0.9), Vector3(6.0, 0.48, 2.65), "wood")
	for x in [5.3, 6.7]:
		_box("Coffee_Table_Leg", Vector3(0.08, 0.42, 0.08), Vector3(x, 0.24, 2.65), "metal")

func _make_swing() -> void:
	var center := Vector3(6.4, 0.0, -6.7)
	for x in [-1.25, 1.25]:
		_box("Swing_Post", Vector3(0.14, 2.6, 0.14), center + Vector3(x, 1.3, 0), "wood")
	_box("Swing_Top_Beam", Vector3(2.8, 0.16, 0.18), center + Vector3(0, 2.62, 0), "wood")
	for x in [-0.72, 0.72]:
		_cylinder("Swing_Rope", 0.025, 1.45, center + Vector3(x, 1.85, 0), "metal")
	_box("Swing_Seat", Vector3(1.65, 0.16, 0.62), center + Vector3(0, 1.08, 0), "wood")
	_box("Swing_Cushion", Vector3(1.58, 0.10, 0.55), center + Vector3(0, 1.20, 0), "fabric")

func _make_garden() -> void:
	for i in range(5):
		var z := -7.0 + i * 3.2
		_box("Garden_Bed", Vector3(1.15, 0.28, 2.2), Vector3(-10.0, 0.12, z), "wood")
		_sphere("Shrub", Vector3(0.75, 0.55, 0.75), Vector3(-10.0, 0.55, z), "green")
	for pos in [Vector3(-9.0, 0.0, 7.0), Vector3(9.4, 0.0, 7.0), Vector3(-9.2, 0.0, -7.0)]:
		_cylinder("Palm_Trunk", 0.22, 3.2, pos + Vector3(0, 1.6, 0), "trunk", 12)
		for j in range(6):
			var angle := TAU * float(j) / 6.0
			var leaf_pos := pos + Vector3(cos(angle) * 1.05, 3.0, sin(angle) * 1.05)
			var leaf := _box("Palm_Leaf", Vector3(0.22, 0.10, 2.2), leaf_pos, "green")
			leaf.rotation.y = -angle
			leaf.rotation.z = -0.35

func _make_lights() -> void:
	for pos in [Vector3(-8.7, 0.0, 0.0), Vector3(9.0, 0.0, 0.0), Vector3(0.0, 0.0, 7.7)]:
		_cylinder("Garden_Lamp_Post", 0.07, 1.55, pos + Vector3(0, 0.78, 0), "metal")
		_sphere("Garden_Lamp_Glow", Vector3(0.28, 0.28, 0.28), pos + Vector3(0, 1.65, 0), "warm")

func _box(label: String, size: Vector3, pos: Vector3, material_key: String) -> MeshInstance3D:
	return _box_at(_root, label, size, pos, material_key)

func _box_at(parent: Node3D, label: String, size: Vector3, pos: Vector3, material_key: String) -> MeshInstance3D:
	var mesh := BoxMesh.new()
	mesh.size = size
	var instance := MeshInstance3D.new()
	instance.name = label
	instance.mesh = mesh
	instance.material_override = _materials[material_key]
	instance.position = pos
	parent.add_child(instance)
	return instance

func _cylinder(label: String, radius: float, height: float, pos: Vector3, material_key: String, radial_segments := 24) -> MeshInstance3D:
	var mesh := CylinderMesh.new()
	mesh.top_radius = radius
	mesh.bottom_radius = radius
	mesh.height = height
	mesh.radial_segments = radial_segments
	var instance := MeshInstance3D.new()
	instance.name = label
	instance.mesh = mesh
	instance.material_override = _materials[material_key]
	instance.position = pos
	_root.add_child(instance)
	return instance

func _sphere(label: String, size: Vector3, pos: Vector3, material_key: String) -> MeshInstance3D:
	var mesh := SphereMesh.new()
	mesh.radius = 0.5
	mesh.height = 1.0
	var instance := MeshInstance3D.new()
	instance.name = label
	instance.mesh = mesh
	instance.material_override = _materials[material_key]
	instance.scale = size
	instance.position = pos
	_root.add_child(instance)
	return instance
