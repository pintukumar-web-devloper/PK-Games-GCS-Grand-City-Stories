extends Node3D
## Angel Valley river corridor with four raised road bridges and landscaped banks.
## Geometry uses simple reusable meshes for stable mobile rendering.

@export var build_on_ready := true
const RIVER_Z := 88.0
const RIVER_WIDTH := 18.0
const BRIDGE_X_POSITIONS := [-84.0, -42.0, 42.0, 84.0]
var _water_mat: StandardMaterial3D
var _bed_mat: StandardMaterial3D
var _stone_mat: StandardMaterial3D
var _bridge_mat: StandardMaterial3D
var _rail_mat: StandardMaterial3D
var _green_mat: StandardMaterial3D
var _lamp_mat: StandardMaterial3D

func _ready() -> void:
	if build_on_ready:
		build_river()

func build_river() -> void:
	for child in get_children():
		child.queue_free()
	_make_materials()
	_make_waterway()
	_make_banks()
	_make_bridges()
	_make_waterfront()

func _make_materials() -> void:
	_water_mat = StandardMaterial3D.new()
	_water_mat.albedo_color = Color(0.035, 0.34, 0.48, 0.88)
	_water_mat.roughness = 0.16
	_water_mat.metallic = 0.18
	_water_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_water_mat.emission_enabled = true
	_water_mat.emission = Color(0.015, 0.12, 0.17)
	_water_mat.emission_energy_multiplier = 0.35
	_bed_mat = _mat(Color(0.12, 0.16, 0.15), 0.0, 0.95)
	_stone_mat = _mat(Color(0.55, 0.56, 0.53), 0.0, 0.88)
	_bridge_mat = _mat(Color(0.19, 0.22, 0.24), 0.35, 0.48)
	_rail_mat = _mat(Color(0.09, 0.12, 0.14), 0.72, 0.28)
	_green_mat = _mat(Color(0.13, 0.31, 0.13), 0.0, 0.92)
	_lamp_mat = _mat(Color(0.12, 0.14, 0.16), 0.7, 0.3)

func _mat(color: Color, metallic: float, roughness: float) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.metallic = metallic
	material.roughness = roughness
	return material

func _make_waterway() -> void:
	_box("River_Bed", Vector3(216.0, 0.7, RIVER_WIDTH + 4.0), Vector3(0, -0.55, RIVER_Z), _bed_mat)
	var water_mesh := PlaneMesh.new()
	water_mesh.size = Vector2(216.0, RIVER_WIDTH)
	var water := MeshInstance3D.new()
	water.name = "Angel_Valley_River_Water"
	water.mesh = water_mesh
	water.material_override = _water_mat
	water.position = Vector3(0, -0.12, RIVER_Z)
	add_child(water)
	# Long, low stone embankment walls frame the channel.
	for side in [-1.0, 1.0]:
		_box("River_Retaining_Wall", Vector3(216.0, 1.35, 0.8), Vector3(0, 0.45, RIVER_Z + side * (RIVER_WIDTH * 0.5 + 0.4)), _stone_mat)
		_box("River_Upper_Coping", Vector3(216.0, 0.22, 1.15), Vector3(0, 1.18, RIVER_Z + side * (RIVER_WIDTH * 0.5 + 0.4)), _stone_mat)

func _make_banks() -> void:
	for side in [-1.0, 1.0]:
		var bank_z := RIVER_Z + side * 13.0
		_box("Waterfront_Promenade", Vector3(216.0, 0.18, 7.0), Vector3(0, 0.05, bank_z), _stone_mat)
		for x in range(-96, 97, 24):
			_tree(Vector3(float(x), 0.15, bank_z + side * 2.0))
			_lamp(Vector3(float(x) + 10.0, 0.15, bank_z - side * 1.5))

func _make_bridges() -> void:
	for x in BRIDGE_X_POSITIONS:
		_bridge(float(x))

func _bridge(x: float) -> void:
	# Elevated central deck and sloped approaches let the road pass over the river.
	_box("Bridge_Main_Deck", Vector3(9.8, 0.55, 20.0), Vector3(x, 1.65, RIVER_Z), _bridge_mat)
	_add_bridge_collision("Bridge_Deck_Collision", Vector3(9.8, 0.55, 20.0), Vector3(x, 1.65, RIVER_Z))
	_box("Bridge_South_Approach", Vector3(9.8, 0.42, 10.0), Vector3(x, 0.92, RIVER_Z - 15.0), _bridge_mat)
	_add_bridge_collision("Bridge_South_Approach_Collision", Vector3(9.8, 0.42, 10.0), Vector3(x, 0.92, RIVER_Z - 15.0))
	_box("Bridge_North_Approach", Vector3(9.8, 0.42, 10.0), Vector3(x, 0.92, RIVER_Z + 15.0), _bridge_mat)
	_add_bridge_collision("Bridge_North_Approach_Collision", Vector3(9.8, 0.42, 10.0), Vector3(x, 0.92, RIVER_Z + 15.0))
	for side in [-1.0, 1.0]:
		_box("Bridge_Parapet", Vector3(0.38, 1.05, 38.0), Vector3(x + side * 4.85, 2.25, RIVER_Z), _rail_mat)
		_box("Bridge_Parapet_Top", Vector3(0.48, 0.16, 38.0), Vector3(x + side * 4.85, 2.82, RIVER_Z), _stone_mat)
		for z in [RIVER_Z - 8.0, RIVER_Z + 8.0]:
			_box("Bridge_Pier", Vector3(1.25, 2.2, 1.4), Vector3(x, 0.65, z), _stone_mat)
		_lamp(Vector3(x + side * 3.9, 2.95, RIVER_Z - 14.0))
		_lamp(Vector3(x + side * 3.9, 2.95, RIVER_Z + 14.0))
	# Expansion joints and subtle lane divider.
	_box("Bridge_Centre_Marking", Vector3(0.16, 0.035, 19.0), Vector3(x, 1.95, RIVER_Z), _stone_mat)

func _make_waterfront() -> void:
	# Small planted terraces and seating breaks along both riverbanks.
	for side in [-1.0, 1.0]:
		for x in [-72.0, -24.0, 24.0, 72.0]:
			_box("River_Garden_Planter", Vector3(5.0, 0.45, 2.4), Vector3(x, 0.32, RIVER_Z + side * 15.7), _stone_mat)
			_tree(Vector3(x, 0.55, RIVER_Z + side * 15.7))
			_box("River_Bench_Seat", Vector3(2.2, 0.16, 0.55), Vector3(x + 5.0, 0.55, RIVER_Z + side * 14.0), _bridge_mat)

func _tree(pos: Vector3) -> void:
	_box("Waterfront_Tree_Trunk", Vector3(0.34, 2.2, 0.34), pos + Vector3(0, 1.1, 0), _mat(Color(0.28, 0.17, 0.1), 0.0, 0.95))
	var mesh := SphereMesh.new()
	mesh.radius = 1.35
	mesh.height = 2.7
	var crown := MeshInstance3D.new()
	crown.name = "Waterfront_Tree_Crown"
	crown.mesh = mesh
	crown.material_override = _green_mat
	crown.position = pos + Vector3(0, 2.9, 0)
	add_child(crown)

func _lamp(pos: Vector3) -> void:
	_box("Waterfront_Light_Pole", Vector3(0.14, 3.8, 0.14), pos + Vector3(0, 1.9, 0), _lamp_mat)
	_box("Waterfront_Light_Arm", Vector3(0.85, 0.12, 0.12), pos + Vector3(0.36, 3.7, 0), _lamp_mat)
	var glow := StandardMaterial3D.new()
	glow.albedo_color = Color(1.0, 0.78, 0.46)
	glow.emission_enabled = true
	glow.emission = Color(1.0, 0.58, 0.24)
	glow.emission_energy_multiplier = 1.1
	_box("Waterfront_Lamp_Glow", Vector3(0.35, 0.14, 0.35), pos + Vector3(0.78, 3.62, 0), glow)

func _box(label: String, size: Vector3, pos: Vector3, material: Material) -> MeshInstance3D:
	var mesh := BoxMesh.new()
	mesh.size = size
	var instance := MeshInstance3D.new()
	instance.name = label
	instance.mesh = mesh
	instance.material_override = material
	instance.position = pos
	add_child(instance)
	return instance

func _add_bridge_collision(label: String, size: Vector3, pos: Vector3) -> void:
	var body := StaticBody3D.new()
	body.name = label
	body.position = pos
	var shape := BoxShape3D.new()
	shape.size = size
	var collision := CollisionShape3D.new()
	collision.shape = shape
	body.add_child(collision)
	add_child(body)
