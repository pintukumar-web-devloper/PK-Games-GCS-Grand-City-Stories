extends Node3D
## Modular Downtown skyline for Angel Valley. Lightweight procedural facade detail.
@export var build_on_ready := true
var _glass: StandardMaterial3D
var _warm_glass: StandardMaterial3D
var _concrete: StandardMaterial3D
var _trim: StandardMaterial3D
var _accent: StandardMaterial3D

func _ready() -> void:
	if build_on_ready:
		build_downtown()

func build_downtown() -> void:
	for child in get_children():
		child.queue_free()
	_make_materials()
	# Buildings occupy blocks between the existing streets; road corridors remain clear.
	_building("Riverfront_Hotel", Vector3(-62, 0, 48), Vector2(19, 17), 28.0, 0)
	_building("Grand_Office_Tower", Vector3(-20, 0, 48), Vector2(17, 17), 43.0, 1)
	_building("Skyline_Residence", Vector3(20, 0, 48), Vector2(18, 17), 34.0, 2)
	_building("East_Business_Hotel", Vector3(62, 0, 48), Vector2(19, 17), 25.0, 0)
	_building("West_Apartment", Vector3(-62, 0, -35), Vector2(20, 18), 23.0, 2)
	_building("Central_Mall", Vector3(-20, 0, -35), Vector2(24, 18), 15.0, 3)
	_building("City_Hospital", Vector3(24, 0, -35), Vector2(20, 18), 19.0, 0)
	_building("East_Residence", Vector3(65, 0, -35), Vector2(18, 18), 30.0, 1)
	_building("Southwest_Offices", Vector3(-62, 0, -7), Vector2(17, 15), 20.0, 1)
	_building("South_East_Apartments", Vector3(62, 0, -7), Vector2(18, 15), 24.0, 2)

func _make_materials() -> void:
	_glass = _material(Color(0.055, 0.16, 0.24), 0.38, 0.24)
	_warm_glass = _material(Color(0.32, 0.39, 0.43), 0.22, 0.3)
	_concrete = _material(Color(0.42, 0.44, 0.45), 0.0, 0.82)
	_trim = _material(Color(0.10, 0.12, 0.14), 0.55, 0.38)
	_accent = _material(Color(0.72, 0.48, 0.20), 0.35, 0.42)

func _material(color: Color, metallic: float, roughness: float) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.metallic = metallic
	m.roughness = roughness
	return m

func _building(label: String, origin: Vector3, footprint: Vector2, height: float, style: int) -> void:
	var width := footprint.x
	var depth := footprint.y
	var body_mat: Material = _glass if style == 1 else (_warm_glass if style == 2 else _concrete)
	_box(label + "_Podium", Vector3(width + 2.0, 2.2, depth + 2.0), origin + Vector3(0, 1.1, 0), _trim)
	_box(label + "_Main", Vector3(width, height, depth), origin + Vector3(0, height * 0.5 + 2.2, 0), body_mat)
	_box(label + "_Roof_Crown", Vector3(width + 0.8, 0.7, depth + 0.8), origin + Vector3(0, height + 2.55, 0), _accent)
	# Horizontal floor bands and narrow vertical fins give the facades depth.
	var floors := int(height / 3.2)
	for floor_index in range(1, floors + 1):
		var y := 2.2 + float(floor_index) * 3.2
		if y < height + 1.5:
			_box(label + "_Floor_Band", Vector3(width + 0.12, 0.12, depth + 0.12), origin + Vector3(0, y, 0), _trim)
	for x_side in [-1.0, 1.0]:
		for z_side in [-1.0, 1.0]:
			_box(label + "_Corner_Fin", Vector3(0.32, height, 0.38), origin + Vector3(x_side * (width * 0.5 - 0.18), height * 0.5 + 2.2, z_side * (depth * 0.5 - 0.18)), _accent)
	# Repeated window strips on the four sides.
	var rows := int(height / 3.2)
	for row in range(rows):
		var y := 3.1 + float(row) * 3.2
		for col in range(3):
			var x := -width * 0.30 + float(col) * width * 0.30
			_box(label + "_Front_Window", Vector3(width * 0.20, 1.55, 0.07), origin + Vector3(x, y, -depth * 0.5 - 0.045), _glass)
			_box(label + "_Back_Window", Vector3(width * 0.20, 1.55, 0.07), origin + Vector3(x, y, depth * 0.5 + 0.045), _glass)
			var z := -depth * 0.30 + float(col) * depth * 0.30
			_box(label + "_Side_Window", Vector3(0.07, 1.55, depth * 0.20), origin + Vector3(width * 0.5 + 0.045, y, z), _glass)
			_box(label + "_Side_Window", Vector3(0.07, 1.55, depth * 0.20), origin + Vector3(-width * 0.5 - 0.045, y, z), _glass)
	# Entry canopy and illuminated-looking sign panel (emissive material).
	var sign_mat := StandardMaterial3D.new()
	sign_mat.albedo_color = Color(0.12, 0.42, 0.55)
	sign_mat.emission_enabled = true
	sign_mat.emission = Color(0.04, 0.28, 0.42)
	sign_mat.emission_energy_multiplier = 0.8
	_box(label + "_Entry_Canopy", Vector3(width * 0.52, 0.45, 2.2), origin + Vector3(0, 4.2, -depth * 0.5 - 1.0), _accent)
	_box(label + "_Sign", Vector3(width * 0.44, 0.85, 0.12), origin + Vector3(0, 5.0, -depth * 0.5 - 1.13), sign_mat)

func _box(label: String, size: Vector3, pos: Vector3, material: Material) -> MeshInstance3D:
	var mesh := BoxMesh.new()
	mesh.size = size
	var node := MeshInstance3D.new()
	node.name = label
	node.mesh = mesh
	node.material_override = material
	node.position = pos
	add_child(node)
	return node

func _solid_box(label: String, size: Vector3, pos: Vector3, material: Material) -> StaticBody3D:
	var body := StaticBody3D.new()
	body.name = label
	body.position = pos
	var mesh := BoxMesh.new()
	mesh.size = size
	var visual := MeshInstance3D.new()
	visual.mesh = mesh
	visual.material_override = material
	body.add_child(visual)
	var shape := BoxShape3D.new()
	shape.size = size
	var collision := CollisionShape3D.new()
	collision.shape = shape
	body.add_child(collision)
	add_child(body)
	return body
