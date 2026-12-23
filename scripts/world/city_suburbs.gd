extends Node3D
## Angel Valley outer residential and commercial district.
## Lightweight procedural exterior architecture; enterable interiors are authored separately.

@export var build_on_ready := true

var _wall: Array[StandardMaterial3D] = []
var _glass: StandardMaterial3D
var _roof: StandardMaterial3D
var _trim: StandardMaterial3D
var _asphalt: StandardMaterial3D
var _green: StandardMaterial3D

func _ready() -> void:
	if build_on_ready:
		build_district()

func build_district() -> void:
	for child in get_children():
		child.queue_free()
	_make_materials()
	_build_feeder_roads()
	# Quiet residential streets south-west and south-east of downtown.
	var homes := [
		Vector3(-128, 0, -72), Vector3(-104, 0, -72),
		Vector3(-128, 0, -34), Vector3(-104, 0, -34),
		Vector3(104, 0, -72), Vector3(128, 0, -72),
		Vector3(104, 0, -34), Vector3(128, 0, -34),
		Vector3(-128, 0, 8), Vector3(-104, 0, 8),
		Vector3(104, 0, 8), Vector3(128, 0, 8)
	]
	for i in range(homes.size()):
		_house("Suburb_House_%02d" % (i + 1), homes[i], i)
	_build_gas_station(Vector3(-126, 0, 62))
	_build_retail_row(Vector3(116, 0, 62))
	_build_park(Vector3(124, 0, -112))

func _make_materials() -> void:
	_wall.clear()
	for color in [
		Color(0.72, 0.68, 0.59), Color(0.63, 0.67, 0.66),
		Color(0.78, 0.73, 0.65), Color(0.56, 0.61, 0.62)
	]:
		_wall.append(_mat(color, 0.0, 0.78))
	_glass = _mat(Color(0.045, 0.16, 0.22), 0.42, 0.2)
	_roof = _mat(Color(0.12, 0.15, 0.17), 0.12, 0.72)
	_trim = _mat(Color(0.83, 0.75, 0.58), 0.08, 0.48)
	_asphalt = _mat(Color(0.075, 0.085, 0.095), 0.0, 0.92)
	_green = _mat(Color(0.10, 0.26, 0.12), 0.0, 0.96)

func _mat(color: Color, metallic: float, roughness: float) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.metallic = metallic
	m.roughness = roughness
	return m

func _build_feeder_roads() -> void:
	_solid_box("South_Suburb_Road", Vector3(300, 0.16, 8.0), Vector3(0, -0.03, -91), _asphalt)
	_solid_box("West_Suburb_Road", Vector3(8.0, 0.16, 150.0), Vector3(-146, -0.03, -5), _asphalt)
	_solid_box("East_Suburb_Road", Vector3(8.0, 0.16, 150.0), Vector3(146, -0.03, -5), _asphalt)
	for x in [-128.0, -104.0, 104.0, 128.0]:
		_solid_box("Residential_Access_Lane", Vector3(5.0, 0.14, 115.0), Vector3(x, -0.02, -8), _asphalt)

func _house(label: String, p: Vector3, index: int) -> void:
	var w := 13.0 + float(index % 3) * 1.5
	var d := 12.0 + float(index % 2) * 1.5
	var h := 6.8 + float(index % 3) * 0.7
	var body := _wall[index % _wall.size()]
	_solid_box(label + "_Main", Vector3(w, h, d), p + Vector3(0, h * 0.5, 0), body)
	_box(label + "_Roof", Vector3(w + 0.8, 0.55, d + 0.8), p + Vector3(0, h + 0.28, 0), _roof)
	_box(label + "_Front_Trim", Vector3(w + 0.12, 0.22, 0.18), p + Vector3(0, h - 0.55, -d * 0.5 - 0.12), _trim)
	for floor_y in [2.0, 4.8]:
		for side_x in [-1.0, 1.0]:
			_box(label + "_Window", Vector3(2.0, 1.55, 0.10), p + Vector3(side_x * w * 0.27, floor_y, -d * 0.5 - 0.08), _glass)
	_box(label + "_Entry_Door", Vector3(1.35, 2.45, 0.12), p + Vector3(0, 1.22, -d * 0.5 - 0.09), _roof)
	_box(label + "_Porch_Canopy", Vector3(3.2, 0.20, 1.8), p + Vector3(0, 3.0, -d * 0.5 - 0.8), _trim)
	# Small boundary garden and driveway make repeated footprints less obvious.
	_box(label + "_Driveway", Vector3(4.2, 0.08, 5.0), p + Vector3(w * 0.28, 0.03, -d * 0.5 - 3.0), _asphalt)
	_tree(p + Vector3(-w * 0.38, 0, d * 0.42), 1.0 + float(index % 2) * 0.18)

func _build_gas_station(p: Vector3) -> void:
	_solid_box("Angel_Fuel_Station_Building", Vector3(15, 5.2, 10), p + Vector3(0, 2.6, 0), _wall[1])
	_box("Fuel_Station_Roof", Vector3(17, 0.45, 12), p + Vector3(0, 5.35, 0), _roof)
	_solid_box("Fuel_Canopy", Vector3(19, 0.45, 12), p + Vector3(0, 5.1, -12), _trim)
	for x in [-7.0, 7.0]:
		_solid_box("Fuel_Canopy_Column", Vector3(0.45, 5.0, 0.45), p + Vector3(x, 2.5, -12), _roof)
	for x in [-5.0, 0.0, 5.0]:
		_box("Fuel_Pump", Vector3(1.1, 2.2, 0.85), p + Vector3(x, 1.1, -12), _glass)

func _build_retail_row(p: Vector3) -> void:
	for i in range(3):
		var x := float(i) * 9.0 - 9.0
		_solid_box("Retail_Shop_%d" % i, Vector3(8.2, 6.0, 9.0), p + Vector3(x, 3.0, 0), _wall[i])
		_box("Retail_Glass_Front", Vector3(6.2, 2.3, 0.12), p + Vector3(x, 2.0, -4.58), _glass)
		_box("Retail_Sign_Band", Vector3(7.0, 0.7, 0.2), p + Vector3(x, 4.6, -4.65), _trim)

func _build_park(p: Vector3) -> void:
	_solid_box("Neighbourhood_Park_Ground", Vector3(34, 0.22, 26), p + Vector3(0, -0.08, 0), _green)
	for x in [-12.0, -4.0, 4.0, 12.0]:
		_tree(p + Vector3(x, 0.05, -7.0), 1.25)
		_tree(p + Vector3(x, 0.05, 7.0), 1.0)
	_box("Park_Walkway", Vector3(3.0, 0.08, 24.0), p + Vector3(0, 0.08, 0), _trim)

func _tree(p: Vector3, size: float) -> void:
	var trunk_mat := _mat(Color(0.25, 0.15, 0.08), 0.0, 0.95)
	var trunk := CylinderMesh.new()
	trunk.top_radius = 0.18 * size
	trunk.bottom_radius = 0.28 * size
	trunk.height = 2.8 * size
	var t := MeshInstance3D.new()
	t.mesh = trunk
	t.material_override = trunk_mat
	t.position = p + Vector3(0, 1.4 * size, 0)
	add_child(t)
	var crown := SphereMesh.new()
	crown.radius = 1.35 * size
	crown.height = 2.6 * size
	var c := MeshInstance3D.new()
	c.mesh = crown
	c.material_override = _green
	c.position = p + Vector3(0, 3.2 * size, 0)
	add_child(c)

func _box(label: String, size: Vector3, p: Vector3, material: Material) -> MeshInstance3D:
	var mesh := BoxMesh.new()
	mesh.size = size
	var node := MeshInstance3D.new()
	node.name = label
	node.mesh = mesh
	node.material_override = material
	node.position = p
	add_child(node)
	return node

func _solid_box(label: String, size: Vector3, p: Vector3, material: Material) -> StaticBody3D:
	var body := StaticBody3D.new()
	body.name = label
	body.position = p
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
