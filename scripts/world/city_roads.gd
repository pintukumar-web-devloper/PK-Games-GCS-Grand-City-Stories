extends Node3D
## First playable Angel Valley street network. Roads are generated from reusable
## box meshes so the layout stays lightweight on Android/GL Compatibility.

@export var build_on_ready := true
const ROAD_Y := -0.025
const ROAD_WIDTH := 10.0
const SIDEWALK_WIDTH := 2.2
const ROAD_LENGTH := 216.0
var _road_mat: StandardMaterial3D
var _line_mat: StandardMaterial3D
var _walk_mat: StandardMaterial3D
var _curb_mat: StandardMaterial3D
var _lamp_mat: StandardMaterial3D
var _green_mat: StandardMaterial3D

func _ready() -> void:
	if build_on_ready:
		build_roads()

func build_roads() -> void:
	for child in get_children():
		child.queue_free()
	_make_materials()
	# Main boulevard immediately outside the villa's front gate.
	_add_road("Villa_Exit_Connector", Vector3(0, ROAD_Y, 14.5), Vector3(7.0, 0.12, 11.0), false)
	_add_road("Grand_Boulevard", Vector3(0, ROAD_Y, 24.0), Vector3(216.0, 0.12, ROAD_WIDTH + 2.0), true)
	# Three east-west avenues form the first city blocks.
	for z in [66.0, 108.0]:
		_add_road("East_West_Avenue", Vector3(0, ROAD_Y, z), Vector3(ROAD_LENGTH, 0.12, ROAD_WIDTH), true)
	# North-south streets begin beyond the villa compound, leaving its footprint clear.
	for x in [-84.0, -42.0, 42.0, 84.0]:
		_add_road("North_South_Street", Vector3(x, ROAD_Y, 66.0), Vector3(ROAD_WIDTH, 0.12, 132.0), false)
	# Sidewalks, curbs, dashed centre markings and street furniture.
	for z in [24.0, 66.0, 108.0]:
		_add_sidewalk_pair(Vector3(0, 0, z), Vector3(216.0, 1.0, 2.2), true)
		_add_lane_dashes(z, -102.0, 102.0, true)
	for x in [-84.0, -42.0, 42.0, 84.0]:
		_add_sidewalk_pair(Vector3(x, 0, 66.0), Vector3(2.2, 1.0, 132.0), false)
		_add_lane_dashes(x, 6.0, 126.0, false)
	_add_lamp_rows()
	_add_roadside_trees()

func _make_materials() -> void:
	_road_mat = _mat(Color(0.075, 0.085, 0.095), 0.0, 0.92)
	_line_mat = _mat(Color(0.92, 0.88, 0.68), 0.0, 0.75)
	_walk_mat = _mat(Color(0.48, 0.49, 0.47), 0.0, 0.9)
	_curb_mat = _mat(Color(0.72, 0.72, 0.67), 0.0, 0.85)
	_lamp_mat = _mat(Color(0.12, 0.14, 0.16), 0.72, 0.3)
	_green_mat = _mat(Color(0.12, 0.29, 0.12), 0.0, 0.95)

func _mat(color: Color, metallic: float, roughness: float) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.metallic = metallic
	material.roughness = roughness
	return material

func _add_road(label: String, pos: Vector3, size: Vector3, horizontal: bool) -> void:
	_box(label, size, pos, _road_mat)
	# A thin shoulder edge helps the asphalt read clearly from the driving camera.
	if horizontal:
		for side in [-1.0, 1.0]:
			_box("Road_Edge", Vector3(size.x, 0.025, 0.12), pos + Vector3(0, 0.075, side * (size.z * 0.5 - 0.22)), _line_mat)
	else:
		for side in [-1.0, 1.0]:
			_box("Road_Edge", Vector3(0.12, 0.025, size.z), pos + Vector3(side * (size.x * 0.5 - 0.22), 0.075, 0), _line_mat)

func _add_sidewalk_pair(center: Vector3, span: Vector3, horizontal: bool) -> void:
	for side in [-1.0, 1.0]:
		var offset := Vector3(0, 0, side * (ROAD_WIDTH * 0.5 + SIDEWALK_WIDTH * 0.5)) if horizontal else Vector3(side * (ROAD_WIDTH * 0.5 + SIDEWALK_WIDTH * 0.5), 0, 0)
		var walk_size := Vector3(span.x, 0.18, SIDEWALK_WIDTH) if horizontal else Vector3(SIDEWALK_WIDTH, 0.18, span.z)
		_box("Raised_Sidewalk", walk_size, center + offset + Vector3(0, 0.02, 0), _walk_mat)
		var curb_offset := Vector3(0, 0, side * (ROAD_WIDTH * 0.5 + 0.12)) if horizontal else Vector3(side * (ROAD_WIDTH * 0.5 + 0.12), 0, 0)
		var curb_size := Vector3(span.x, 0.22, 0.24) if horizontal else Vector3(0.24, 0.22, span.z)
		_box("Concrete_Curb", curb_size, center + curb_offset + Vector3(0, 0.12, 0), _curb_mat)

func _add_lane_dashes(axis: float, start: float, finish: float, horizontal: bool) -> void:
	var p := start
	while p <= finish:
		var pos := Vector3(p, 0.055, axis) if horizontal else Vector3(axis, 0.055, p)
		var size := Vector3(3.2, 0.025, 0.16) if horizontal else Vector3(0.16, 0.025, 3.2)
		_box("Dashed_Centre_Line", size, pos, _line_mat)
		p += 8.0

func _add_lamp_rows() -> void:
	for z in [24.0, 66.0, 108.0]:
		for x in range(-96, 97, 24):
			for side in [-1.0, 1.0]:
				_lamp(Vector3(float(x), 0, z + side * 8.2))
	for x in [-84.0, -42.0, 42.0, 84.0]:
		for z in range(18, 127, 24):
			for side in [-1.0, 1.0]:
				_lamp(Vector3(x + side * 8.2, 0, float(z)))

func _lamp(pos: Vector3) -> void:
	_box("Streetlight_Pole", Vector3(0.16, 5.2, 0.16), pos + Vector3(0, 2.6, 0), _lamp_mat)
	_box("Streetlight_Arm", Vector3(1.1, 0.12, 0.12), pos + Vector3(0.48, 5.05, 0), _lamp_mat)
	var bulb := _box("Streetlight_Lamp", Vector3(0.42, 0.16, 0.42), pos + Vector3(0.95, 4.96, 0), _line_mat)

func _add_roadside_trees() -> void:
	for z in [24.0, 66.0, 108.0]:
		for x in range(-96, 97, 24):
			for side in [-1.0, 1.0]:
				_tree(Vector3(float(x) + 7.0, 0, z + side * 12.0))
	for x in [-84.0, -42.0, 42.0, 84.0]:
		for z in range(30, 127, 24):
			for side in [-1.0, 1.0]:
				_tree(Vector3(x + side * 12.0, 0, float(z)))

func _tree(pos: Vector3) -> void:
	_box("Tree_Trunk", Vector3(0.38, 2.4, 0.38), pos + Vector3(0, 1.2, 0), _mat(Color(0.28, 0.16, 0.09), 0.0, 0.95))
	var crown := SphereMesh.new()
	crown.radius = 1.35
	crown.height = 2.7
	var foliage := MeshInstance3D.new()
	foliage.name = "Tree_Crown"
	foliage.mesh = crown
	foliage.material_override = _green_mat
	foliage.position = pos + Vector3(0, 3.0, 0)
	add_child(foliage)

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
