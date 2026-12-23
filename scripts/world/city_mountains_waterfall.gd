extends Node3D
## Scenic mountain range and waterfall at the edge of Angel Valley.
## Faceted mountain meshes and layered water ribbons keep the scene mobile-friendly.

@export var build_on_ready := true
const RIDGE_Z := 137.0
const WATERFALL_X := 0.0
const WATERFALL_TOP := 13.0
const WATERFALL_BOTTOM := 0.15
var _rock_mat: StandardMaterial3D
var _rock_light_mat: StandardMaterial3D
var _water_mat: StandardMaterial3D
var _foam_mat: StandardMaterial3D
var _green_mat: StandardMaterial3D
var _dark_green_mat: StandardMaterial3D

func _ready() -> void:
	if build_on_ready:
		build_mountains()

func build_mountains() -> void:
	for child in get_children():
		child.queue_free()
	_make_materials()
	_make_range()
	_make_waterfall()
	_make_foothills()
	_add_scenic_details()

func _make_materials() -> void:
	_rock_mat = _mat(Color(0.24, 0.28, 0.29), 0.0, 0.96)
	_rock_light_mat = _mat(Color(0.39, 0.41, 0.39), 0.0, 0.94)
	_water_mat = StandardMaterial3D.new()
	_water_mat.albedo_color = Color(0.12, 0.62, 0.78, 0.82)
	_water_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_water_mat.roughness = 0.12
	_water_mat.metallic = 0.12
	_water_mat.emission_enabled = true
	_water_mat.emission = Color(0.025, 0.22, 0.32)
	_water_mat.emission_energy_multiplier = 0.6
	_foam_mat = StandardMaterial3D.new()
	_foam_mat.albedo_color = Color(0.78, 0.94, 0.96, 0.88)
	_foam_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_foam_mat.emission_enabled = true
	_foam_mat.emission = Color(0.35, 0.7, 0.78)
	_foam_mat.emission_energy_multiplier = 0.5
	_green_mat = _mat(Color(0.12, 0.29, 0.13), 0.0, 0.98)
	_dark_green_mat = _mat(Color(0.07, 0.19, 0.10), 0.0, 0.98)

func _mat(color: Color, metallic: float, roughness: float) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.metallic = metallic
	material.roughness = roughness
	return material

func _make_range() -> void:
	# Layered peaks create a broad skyline instead of a single cone.
	_mountain("West_Rock_Peak", Vector3(-76, 0, RIDGE_Z + 4), Vector3(54, 29, 42), _rock_mat)
	_mountain("West_High_Peak", Vector3(-39, 0, RIDGE_Z - 4), Vector3(49, 38, 48), _rock_light_mat)
	_mountain("Central_Waterfall_Peak", Vector3(0, 0, RIDGE_Z - 1), Vector3(56, 43, 48), _rock_mat)
	_mountain("East_High_Peak", Vector3(48, 0, RIDGE_Z + 1), Vector3(58, 35, 48), _rock_light_mat)
	_mountain("East_Rock_Peak", Vector3(87, 0, RIDGE_Z + 8), Vector3(48, 26, 38), _rock_mat)

func _mountain(label: String, center: Vector3, dimensions: Vector3, material: Material) -> void:
	var mesh := ArrayMesh.new()
	var vertices := PackedVector3Array()
	var indices := PackedInt32Array()
	var half_x := dimensions.x * 0.5
	var half_z := dimensions.z * 0.5
	var base_y := -0.15
	var peak := Vector3(0, dimensions.y, 0)
	var ring := PackedVector3Array([
		Vector3(-half_x, base_y, -half_z),
		Vector3(half_x, base_y, -half_z),
		Vector3(half_x, base_y, half_z),
		Vector3(-half_x, base_y, half_z),
		Vector3(-half_x * 0.48, dimensions.y * 0.46, -half_z * 0.34),
		Vector3(half_x * 0.38, dimensions.y * 0.52, -half_z * 0.30),
		Vector3(half_x * 0.42, dimensions.y * 0.40, half_z * 0.35),
		Vector3(-half_x * 0.38, dimensions.y * 0.48, half_z * 0.32)
	])
	for point in ring:
		vertices.append(point)
	vertices.append(peak)
	for i in range(8):
		var next := (i + 1) % 8
		indices.append_array(PackedInt32Array([i, next, 8]))
	# Triangulated lower slopes.
	for i in range(4):
		var next := (i + 1) % 4
		indices.append_array(PackedInt32Array([i, next, 4 + next]))
		indices.append_array(PackedInt32Array([i, 4 + next, 4 + i]))
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = vertices
	arrays[Mesh.ARRAY_INDEX] = indices
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	var mountain := MeshInstance3D.new()
	mountain.name = label
	mountain.mesh = mesh
	mountain.material_override = material
	mountain.position = center
	add_child(mountain)

func _make_waterfall() -> void:
	# Broad vertical cascade placed on the river-facing slope.
	_box("Waterfall_Rock_Ledge", Vector3(18.0, 1.4, 7.0), Vector3(WATERFALL_X, 11.8, 112.0), _rock_light_mat)
	_box("Waterfall_Main_Curtain", Vector3(9.0, 11.4, 0.22), Vector3(WATERFALL_X, 5.9, 108.0), _water_mat)
	_box("Waterfall_Left_Ribbon", Vector3(1.8, 10.8, 0.18), Vector3(-5.4, 5.6, 107.8), _foam_mat)
	_box("Waterfall_Right_Ribbon", Vector3(1.8, 10.8, 0.18), Vector3(5.4, 5.6, 107.8), _foam_mat)
	# Splash basin and bright foam at the foot of the fall, just above river level.
	_box("Waterfall_Splash_Basin", Vector3(16.0, 0.28, 5.0), Vector3(0, 0.04, 101.5), _water_mat)
	for i in range(7):
		var x := -6.0 + float(i) * 2.0
		_box("Waterfall_Foam", Vector3(1.25, 0.10, 1.0), Vector3(x, 0.24, 99.2 + sin(float(i)) * 0.55), _foam_mat)
	# Side rocks frame the cascade and make it appear embedded in the mountain.
	_box("Waterfall_Left_Cliff", Vector3(3.0, 12.0, 5.0), Vector3(-7.0, 5.9, 109.0), _rock_mat)
	_box("Waterfall_Right_Cliff", Vector3(3.0, 12.0, 5.0), Vector3(7.0, 5.9, 109.0), _rock_mat)

func _make_foothills() -> void:
	for side in [-1.0, 1.0]:
		for x in range(-90, 91, 18):
			var shrub := SphereMesh.new()
			shrub.radius = 2.1
			shrub.height = 3.4
			var tree := MeshInstance3D.new()
			tree.name = "Mountain_Foothill_Greenery"
			tree.mesh = shrub
			tree.material_override = _green_mat if int(abs(x)) % 2 == 0 else _dark_green_mat
			tree.scale = Vector3(1.4, 0.8, 1.2)
			tree.position = Vector3(float(x), 1.3, 119.0 + side * 3.0)
			add_child(tree)

func _add_scenic_details() -> void:
	# A few pale rock facets catch the sun along the ridgelines.
	for pos in [Vector3(-52, 16, 128), Vector3(-22, 20, 126), Vector3(30, 18, 129), Vector3(66, 15, 137)]:
		_box("Sunlit_Rock_Facet", Vector3(8.0, 1.2, 5.0), pos, _rock_light_mat)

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
