extends Node3D
## Angel Valley replacement city generator.
## Uses curved/round architectural forms, plane road surfaces, layered foliage,
## terrain silhouettes and a reflective water material. No BoxMesh geometry.

@export var build_on_ready := true
@export_range(1, 3) var detail_tier := 2

var asphalt: StandardMaterial3D
var concrete: StandardMaterial3D
var glass: StandardMaterial3D
var warm_wall: StandardMaterial3D
var dark_wall: StandardMaterial3D
var roof_mat: StandardMaterial3D
var foliage: Array[StandardMaterial3D] = []
var bark: StandardMaterial3D
var water: Material
var road_mark: StandardMaterial3D
var lamp_glow: StandardMaterial3D

func _ready() -> void:
	if build_on_ready:
		build_city()

func build_city() -> void:
	for child in get_children():
		child.queue_free()
	_make_materials()
	_build_terrain()
	_build_road_network()
	_build_river_and_bridges()
	_build_downtown()
	_build_residential_districts()
	_build_commercial_strip()
	_build_forest_and_parks()
	_build_mountain_range()
	_build_street_furniture()
	_build_marine_drive_and_coast()
	_build_road_junction_details()
	_build_park_features()
	_build_outer_town_and_village()
	_build_airport_and_rail_hub()
	_build_harbour_and_lighthouse()

func _make_materials() -> void:
	asphalt = _mat(Color(0.055, 0.062, 0.068), 0.02, 0.92)
	concrete = _mat(Color(0.43, 0.45, 0.44), 0.0, 0.86)
	glass = _mat(Color(0.025, 0.13, 0.19), 0.48, 0.18)
	warm_wall = _mat(Color(0.68, 0.59, 0.46), 0.0, 0.83)
	dark_wall = _mat(Color(0.27, 0.31, 0.32), 0.08, 0.78)
	roof_mat = _mat(Color(0.15, 0.17, 0.18), 0.08, 0.8)
	bark = _mat(Color(0.20, 0.105, 0.055), 0.0, 1.0)
	var water_shader := Shader.new()
	water_shader.code = """
shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_disabled;
uniform vec3 deep_color : source_color = vec3(0.012, 0.105, 0.19);
uniform vec3 shallow_color : source_color = vec3(0.035, 0.34, 0.39);
void vertex() {
	float wave_a = sin(VERTEX.x * 0.075 + TIME * 1.25);
	float wave_b = cos(VERTEX.z * 0.11 - TIME * 0.9);
	VERTEX.y += (wave_a + wave_b) * 0.075;
}
void fragment() {
	float ripple = sin(UV.x * 180.0 + TIME * 1.4) * cos(UV.y * 135.0 - TIME) * 0.035;
	float fresnel = pow(1.0 - clamp(dot(normalize(NORMAL), normalize(VIEW)), 0.0, 1.0), 2.2);
	ALBEDO = mix(deep_color, shallow_color, clamp(fresnel + ripple + 0.12, 0.0, 0.7));
	METALLIC = 0.28;
	ROUGHNESS = 0.16;
	ALPHA = 0.94;
}
"""
	var water_shader_material := ShaderMaterial.new()
	water_shader_material.shader = water_shader
	water = water_shader_material
	road_mark = _mat(Color(0.91, 0.84, 0.63), 0.0, 0.7)
	lamp_glow = StandardMaterial3D.new()
	lamp_glow.albedo_color = Color(1.0, 0.78, 0.42)
	lamp_glow.emission_enabled = true
	lamp_glow.emission = Color(1.0, 0.55, 0.18)
	lamp_glow.emission_energy_multiplier = 1.5
	foliage.clear()
	for c in [Color(0.055, 0.20, 0.075), Color(0.10, 0.29, 0.10), Color(0.19, 0.34, 0.12), Color(0.08, 0.25, 0.17)]:
		foliage.append(_mat(c, 0.0, 0.98))

func _mat(c: Color, metal: float, rough: float) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.metallic = metal
	m.roughness = rough
	return m

func _plane(label: String, size: Vector2, p: Vector3, material: Material) -> MeshInstance3D:
	var mesh := PlaneMesh.new()
	mesh.size = size
	var node := MeshInstance3D.new()
	node.name = label
	node.mesh = mesh
	node.material_override = material
	node.position = p
	add_child(node)
	return node

func _cylinder(label: String, bottom: float, top: float, height: float, p: Vector3, material: Material, sides: int = 12) -> MeshInstance3D:
	var mesh := CylinderMesh.new()
	mesh.bottom_radius = bottom
	mesh.top_radius = top
	mesh.height = height
	mesh.radial_segments = sides
	mesh.rings = 2
	var node := MeshInstance3D.new()
	node.name = label
	node.mesh = mesh
	node.material_override = material
	node.position = p
	add_child(node)
	return node

func _sphere(label: String, radius: float, p: Vector3, material: Material, scale: Vector3 = Vector3.ONE) -> MeshInstance3D:
	var mesh := SphereMesh.new()
	mesh.radius = radius
	mesh.height = radius * 2.0
	mesh.radial_segments = 16 if detail_tier == 1 else 24
	mesh.rings = 8 if detail_tier == 1 else 12
	var node := MeshInstance3D.new()
	node.name = label
	node.mesh = mesh
	node.material_override = material
	node.position = p
	node.scale = scale
	add_child(node)
	return node

func _terrain_height(x: float, z: float) -> float:
	var radius := Vector2(x, z).length()
	var fade := clamp((radius - 610.0) / 650.0, 0.0, 1.0)
	fade = fade * fade * (3.0 - 2.0 * fade)
	var broad := sin(x * 0.0042 + z * 0.0021) * 2.1
	var detail := sin(x * 0.017) * cos(z * 0.014) * 0.85
	return (broad + detail) * fade

func _build_terrain() -> void:
	# A tessellated valley floor replaces the old flat green disc and distant hill blobs.
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	var divisions := 72
	var extent := 1300.0
	for z in range(divisions):
		for x in range(divisions):
			var x0 := -extent + extent * 2.0 * float(x) / float(divisions)
			var x1 := -extent + extent * 2.0 * float(x + 1) / float(divisions)
			var z0 := -extent + extent * 2.0 * float(z) / float(divisions)
			var z1 := -extent + extent * 2.0 * float(z + 1) / float(divisions)
			var a := Vector3(x0, _terrain_height(x0, z0) - 0.22, z0)
			var b := Vector3(x1, _terrain_height(x1, z0) - 0.22, z0)
			var c := Vector3(x1, _terrain_height(x1, z1) - 0.22, z1)
			var d := Vector3(x0, _terrain_height(x0, z1) - 0.22, z1)
			# Counter-clockwise winding as viewed from above keeps terrain normals facing skyward.
			surface.set_uv(Vector2(float(x) / divisions, float(z) / divisions))
			surface.add_vertex(a)
			surface.set_uv(Vector2(float(x + 1) / divisions, float(z + 1) / divisions))
			surface.add_vertex(c)
			surface.set_uv(Vector2(float(x + 1) / divisions, float(z) / divisions))
			surface.add_vertex(b)
			surface.set_uv(Vector2(float(x) / divisions, float(z) / divisions))
			surface.add_vertex(a)
			surface.set_uv(Vector2(float(x) / divisions, float(z + 1) / divisions))
			surface.add_vertex(d)
			surface.set_uv(Vector2(float(x + 1) / divisions, float(z + 1) / divisions))
			surface.add_vertex(c)
	surface.generate_normals()
	var terrain_mesh := surface.commit()
	var terrain := MeshInstance3D.new()
	terrain.name = "Angel_Valley_Tessellated_Terrain"
	terrain.mesh = terrain_mesh
	var earth_shader := Shader.new()
	earth_shader.code = """
shader_type spatial;
uniform vec3 grass_dark : source_color = vec3(0.10, 0.17, 0.075);
uniform vec3 grass_light : source_color = vec3(0.23, 0.29, 0.12);
void fragment() {
	float grain = fract(sin(dot(floor(UV * 900.0), vec2(127.1, 311.7))) * 43758.5453);
	ALBEDO = mix(grass_dark, grass_light, grain * 0.28 + 0.12);
	ROUGHNESS = 0.98;
}
"""
	var terrain_material := ShaderMaterial.new()
	terrain_material.shader = earth_shader
	terrain.material_override = terrain_material
	add_child(terrain)

func _build_road_network() -> void:
	for z in [-420.0, -280.0, -140.0, 0.0, 140.0, 280.0, 420.0]:
		_road_strip("Boulevard", Vector3(0, -0.045, z), 1040.0, 15.0, true)
	for x in [-420.0, -280.0, -140.0, 0.0, 140.0, 280.0, 420.0]:
		_road_strip("Cross_Avenue", Vector3(x, -0.04, 0), 1040.0, 13.0, false)
	_add_perimeter_highway()
	for z in [-420.0, -280.0, -140.0, 0.0, 140.0, 280.0, 420.0]:
		for x in range(-500, 501, 32):
			_plane("Lane_Dash", Vector2(7.0, 0.20), Vector3(float(x), 0.012, z), road_mark)
	for x in [-420.0, -280.0, -140.0, 0.0, 140.0, 280.0, 420.0]:
		for z in range(-500, 501, 32):
			var dash := _plane("Lane_Dash", Vector2(0.20, 7.0), Vector3(x, 0.014, float(z)), road_mark)

func _road_strip(label: String, p: Vector3, length: float, width: float, horizontal: bool) -> void:
	var size := Vector2(length, width) if horizontal else Vector2(width, length)
	_plane(label + "_Asphalt", size, p, asphalt)
	var edge_offset := width * 0.5 - 0.45
	for side in [-1.0, 1.0]:
		var edge_pos := p + (Vector3(0, 0.018, side * edge_offset) if horizontal else Vector3(side * edge_offset, 0.018, 0))
		var edge_size := Vector2(length, 0.12) if horizontal else Vector2(0.12, length)
		_plane(label + "_Shoulder_Line", edge_size, edge_pos, road_mark)
		var walk_pos := p + (Vector3(0, 0.02, side * (width * 0.5 + 2.2)) if horizontal else Vector3(side * (width * 0.5 + 2.2), 0.02, 0))
		var walk_size := Vector2(length, 3.0) if horizontal else Vector2(3.0, length)
		_plane(label + "_Footpath", walk_size, walk_pos, concrete)

func _add_perimeter_highway() -> void:
	for x in [-560.0, 560.0]:
		_road_strip("Six_Lane_Ring_Road", Vector3(x, -0.03, 0), 1240.0, 29.0, false)
	for z in [-560.0, 560.0]:
		_road_strip("Six_Lane_Ring_Road", Vector3(0, -0.03, z), 1240.0, 29.0, true)

func _build_river_and_bridges() -> void:
	_plane("Angel_River_Surface", Vector2(1800, 92), Vector3(0, -0.42, 700), water)
	var bank := _mat(Color(0.36, 0.31, 0.22), 0.0, 0.98)
	for x in [-900.0, 900.0]:
		_sphere("River_Bank", 1.0, Vector3(x, -0.1, 700), bank, Vector3(38, 2.2, 75))
	for x in [-560.0, -140.0, 280.0, 560.0]:
		_cylinder("Bridge_Pier", 3.2, 2.8, 18.0, Vector3(x, 7.5, 700), concrete, 16)
		var deck := _plane("Arched_Bridge_Deck", Vector2(46, 112), Vector3(x, 17.0, 700), asphalt)
		deck.rotation.y = 0.0
		for side in [-1.0, 1.0]:
			for z in range(650, 751, 12):
				_cylinder("Bridge_Railing_Post", 0.14, 0.14, 2.0, Vector3(x + side * 21.0, 18.0, float(z)), concrete, 8)
		for z in range(650, 751, 20):
			_cylinder("Bridge_Lamp_Pole", 0.10, 0.08, 5.0, Vector3(x, 19.5, float(z)), roof_mat, 10)
			_sphere("Bridge_Lamp_Glow", 0.28, Vector3(x + 0.6, 22.0, float(z)), lamp_glow)

func _build_downtown() -> void:
	var sites := [
		Vector3(-350,0,-350), Vector3(-175,0,-350), Vector3(0,0,-350), Vector3(175,0,-350), Vector3(350,0,-350),
		Vector3(-350,0,-175), Vector3(-175,0,-175), Vector3(175,0,-175), Vector3(350,0,-175),
		Vector3(-350,0,175), Vector3(-175,0,175), Vector3(0,0,175), Vector3(175,0,175), Vector3(350,0,175),
		Vector3(-350,0,350), Vector3(-175,0,350), Vector3(0,0,350), Vector3(175,0,350), Vector3(350,0,350)
	]
	for i in range(sites.size()):
		var height := 22.0 + float((i * 13) % 8) * 7.0
		_build_tower("Downtown_Tower_%02d" % i, sites[i], 19.0 + float(i % 3) * 2.0, height, i)

func _build_tower(label: String, p: Vector3, radius: float, height: float, style: int) -> void:
	var material: Material = glass if style % 3 == 0 else (warm_wall if style % 3 == 1 else dark_wall)
	_cylinder(label + "_Podium", radius + 2.0, radius + 1.2, 4.0, p + Vector3(0, 2.0, 0), concrete, 16)
	_cylinder(label + "_Facade", radius, radius * (0.78 if style % 2 == 0 else 1.0), height, p + Vector3(0, height * 0.5 + 4.0, 0), material, 16 if detail_tier == 1 else 24)
	_cylinder(label + "_Roof_Crown", radius * 0.82, radius * 0.72, 2.2, p + Vector3(0, height + 5.0, 0), roof_mat, 16)
	var floors := int(height / 3.4)
	for floor in range(floors):
		var y := 5.0 + float(floor) * 3.4
		for segment in range(12):
			var angle := TAU * float(segment) / 12.0
			var window := _sphere(label + "_Window", 1.0, p + Vector3(cos(angle) * (radius + 0.08), y, sin(angle) * (radius + 0.08)), glass, Vector3(1.1, 1.45, 0.16))
			window.rotation.y = -angle
	_cylinder(label + "_Entrance", 2.8, 2.1, 4.0, p + Vector3(0, 2.0, -radius), glass, 12)
	_add_cylinder_collision(label + "_Collision", p + Vector3(0, height * 0.5 + 2.0, 0), radius * 0.92, height + 4.0)

func _build_residential_districts() -> void:
	var index := 0
	for x in [-490.0, -350.0, -210.0, 210.0, 350.0, 490.0]:
		for z in [-490.0, -350.0, -210.0, 210.0, 350.0, 490.0]:
			if absf(x) < 300.0 and absf(z) < 300.0:
				continue
			_build_house("Residential_Villa_%03d" % index, Vector3(x, 0, z), index)
			index += 1

func _build_house(label: String, p: Vector3, variant: int) -> void:
	# First authored residential asset pass: layered facade, framed windows,
	# entrance portico, roof fascia, chimney and a detailed front garden edge.
	var radius := 7.0 + float(variant % 3)
	var height := 6.2 + float(variant % 3) * 0.45
	var wall: Material = warm_wall if variant % 2 == 0 else dark_wall
	var trim := _mat(Color(0.82, 0.76, 0.63), 0.0, 0.72)
	var frame := _mat(Color(0.12, 0.14, 0.15), 0.35, 0.42)
	var door_mat := _mat(Color(0.22, 0.095, 0.045), 0.0, 0.7)
	_cylinder(label + "_Main_Facade", radius, radius * 0.98, height, p + Vector3(0, height * 0.5, 0), wall, 12)
	_cylinder(label + "_Lower_Stone_Base", radius + 0.18, radius + 0.05, 0.55, p + Vector3(0, 0.28, 0), concrete, 12)
	_cylinder(label + "_Upper_Fascia", radius + 0.28, radius + 0.12, 0.32, p + Vector3(0, height - 0.12, 0), trim, 12)
	_cylinder(label + "_Roof_Eave", radius + 0.85, radius + 0.22, 0.48, p + Vector3(0, height + 0.22, 0), roof_mat, 12)
	_cylinder(label + "_Pitched_Roof", radius + 0.22, 0.30, 3.6, p + Vector3(0, height + 2.05, 0), roof_mat, 12)
	# Eight facade bays each receive a deep sill, dark frame and inset glazing.
	for side in range(8):
		var a := TAU * float(side) / 8.0
		var outward := Vector3(cos(a), 0, sin(a))
		var center := p + outward * (radius + 0.10)
		var window_y := 3.15 if side % 2 == 0 else 4.65
		var frame_node := _sphere(label + "_Window_Frame", 1.0, center + Vector3(0, window_y, 0), frame, Vector3(1.42, 1.72, 0.22))
		frame_node.rotation.y = -a
		var pane := _sphere(label + "_Inset_Glazing", 1.0, center + Vector3(0, window_y, 0.03) + outward * 0.12, glass, Vector3(1.12, 1.42, 0.13))
		pane.rotation.y = -a
		_cylinder(label + "_Window_Sill", 0.12, 0.12, 1.55, center + Vector3(0, window_y - 0.92, 0), trim, 8)
	# Front portico and entrance details.
	var front := p + Vector3(0, 0, -radius - 0.7)
	_cylinder(label + "_Entrance_Door", 0.88, 0.88, 2.55, front + Vector3(0, 1.28, 0), door_mat, 12)
	for side in [-1.0, 1.0]:
		_cylinder(label + "_Portico_Column", 0.20, 0.16, 3.2, front + Vector3(side * 1.55, 1.65, 0), trim, 10)
	_cylinder(label + "_Portico_Canopy", 2.3, 2.0, 0.34, front + Vector3(0, 3.35, 0), roof_mat, 12)
	_cylinder(label + "_Front_Steps", 2.4, 2.1, 0.24, front + Vector3(0, 0.18, -0.7), concrete, 12)
	# Chimney, balcony-like roof terrace and garden boundary.
	_cylinder(label + "_Chimney", 0.48, 0.42, 2.2, p + Vector3(radius * 0.48, height + 3.0, 0), warm_wall, 8)
	_cylinder(label + "_Chimney_Cap", 0.58, 0.58, 0.18, p + Vector3(radius * 0.48, height + 4.12, 0), concrete, 8)
	for side in range(8):
		var a := TAU * float(side) / 8.0
		var rail_pos := p + Vector3(cos(a) * (radius + 1.0), 1.0, sin(a) * (radius + 1.0))
		if side % 2 == 0:
			_cylinder(label + "_Garden_Post", 0.10, 0.10, 1.0, rail_pos, trim, 8)
	_add_cylinder_collision(label + "_Collision", p + Vector3(0, height * 0.5, 0), radius * 0.96, height + 0.4)

func _build_commercial_strip() -> void:
	for i in range(8):
		var x := -490.0 + float(i) * 140.0
		_build_tower("Commercial_Mixed_Use_%02d" % i, Vector3(x, 0, 0), 10.0, 13.0 + float(i % 3) * 3.0, i + 1)

func _build_forest_and_parks() -> void:
	for i in range(180 if detail_tier > 1 else 90):
		var x := -980.0 + float((i * 97) % 1960)
		var z := -980.0 + float((i * 157) % 1960)
		if absf(x) < 590.0 and absf(z) < 590.0:
			continue
		_tree(Vector3(x, 0, z), 0.8 + float(i % 5) * 0.12)
	for i in range(48):
		var x := -560.0 + float(i % 8) * 16.0
		var z := 500.0 + float(int(i / 8)) * 16.0
		_tree(Vector3(x, 0, z), 1.0 + float(i % 3) * 0.12)

func _tree(p: Vector3, scale_factor: float) -> void:
	_cylinder("Tree_Trunk", 0.32 * scale_factor, 0.22 * scale_factor, 4.8 * scale_factor, p + Vector3(0, 2.4 * scale_factor, 0), bark, 9)
	for tier in range(3):
		var r := (2.1 - float(tier) * 0.35) * scale_factor
		var y := (4.0 + float(tier) * 1.05) * scale_factor
		_sphere("Layered_Tree_Canopy", r, p + Vector3(0, y, 0), foliage[(tier + int(absf(p.x + p.z))) % foliage.size()], Vector3(1.0, 0.9, 1.0))

func _build_mountain_range() -> void:
	var rock := _mat(Color(0.28, 0.30, 0.29), 0.0, 1.0)
	var snow := _mat(Color(0.72, 0.76, 0.75), 0.0, 0.9)
	for i in range(14):
		var x := -900.0 + float(i) * 140.0
		var h := 100.0 + float((i * 7) % 6) * 22.0
		_sphere("Distant_Mountain", 1.0, Vector3(x, h * 0.42, -1120), rock, Vector3(105.0, h, 150.0))
		if i % 3 == 0:
			_sphere("Mountain_Pale_Ridge", 1.0, Vector3(x, h * 0.92, -1125), snow, Vector3(30.0, 12.0, 42.0))
	for i in range(8):
		_sphere("Waterfall_Cliff", 1.0, Vector3(850.0, 70.0 + float(i % 3) * 18.0, -650.0 - float(i) * 60.0), rock, Vector3(42.0, 90.0, 48.0))
	# Vertical animated water ribbon at the cliff face, plus a wide plunge pool.
	var fall := _plane("Angel_Falls_Cascade", Vector2(42, 96), Vector3(820, 42, -690), water)
	fall.rotation.x = PI * 0.5
	_plane("Mountain_Waterfall_Pool", Vector2(190, 140), Vector3(820, 1.0, -760), water)
	_plane("Waterfall_Mist_Basin", Vector2(220, 90), Vector3(820, 0.15, -820), water)


func _build_street_furniture() -> void:
	for x in range(-520, 521, 80):
		for z in [-430.0, -290.0, -150.0, -10.0, 130.0, 270.0, 410.0]:
			_streetlight(Vector3(float(x), 0, z + 10.0))
	for z in range(-520, 521, 80):
		for x in [-430.0, -290.0, -150.0, -10.0, 130.0, 270.0, 410.0]:
			_streetlight(Vector3(x + 10.0, 0, float(z)))

func _streetlight(p: Vector3) -> void:
	_cylinder("Streetlight_Tapered_Pole", 0.13, 0.08, 6.5, p + Vector3(0, 3.25, 0), roof_mat, 10)
	_cylinder("Streetlight_Arm", 0.07, 0.06, 1.5, p + Vector3(0.65, 6.2, 0), roof_mat, 8)
	_sphere("Streetlight_LED", 0.28, p + Vector3(1.25, 6.05, 0), lamp_glow, Vector3(1.2, 0.35, 0.7))

func _add_cylinder_collision(label: String, p: Vector3, radius: float, height: float) -> void:
	var body := StaticBody3D.new()
	body.name = label
	body.position = p
	var shape := CylinderShape3D.new()
	shape.radius = radius
	shape.height = height
	var collision := CollisionShape3D.new()
	collision.shape = shape
	body.add_child(collision)
	add_child(body)


func _build_marine_drive_and_coast() -> void:
	# Coastal district: sea, sandy shore, promenade, sea wall and repeated lamp bays.
	var sea := _mat(Color(0.012, 0.105, 0.19, 0.94), 0.28, 0.16)
	sea.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	sea.refraction_enabled = true
	sea.refraction_scale = 0.035
	var sand := _mat(Color(0.63, 0.53, 0.37), 0.0, 0.96)
	var promenade := _mat(Color(0.55, 0.54, 0.49), 0.0, 0.78)
	var rail := _mat(Color(0.12, 0.15, 0.17), 0.72, 0.3)
	_plane("Angel_Bay_Sea", Vector2(1900, 720), Vector3(0, -0.55, 1420), sea)
	_plane("Golden_Shore_Sand", Vector2(1900, 105), Vector3(0, -0.30, 1010), sand)
	_plane("Marine_Drive_Promenade", Vector2(1900, 24), Vector3(0, -0.12, 930), promenade)
	_plane("Marine_Drive_Carriageway", Vector2(1900, 18), Vector3(0, -0.04, 895), asphalt)
	_plane("Coastal_Sea_Wall", Vector2(1900, 2.2), Vector3(0, 0.9, 948), concrete)
	for x in range(-900, 901, 12):
		_cylinder("Promenade_Railing_Post", 0.075, 0.075, 1.25, Vector3(float(x), 1.55, 946), rail, 8)
	for x in range(-900, 901, 36):
		_cylinder("Promenade_Railing_Baluster", 0.045, 0.045, 0.85, Vector3(float(x), 1.45, 946), rail, 8)
	for x in range(-880, 881, 80):
		_streetlight(Vector3(float(x), 0, 915))
	for x in range(-850, 851, 100):
		_cylinder("Marine_Drive_Palm_Trunk", 0.28, 0.18, 7.0, Vector3(float(x), 3.5, 965), bark, 10)
		for leaf in range(6):
			var a := TAU * float(leaf) / 6.0
			var crown := _sphere("Marine_Drive_Palm_Crown", 1.0, Vector3(float(x) + cos(a) * 1.5, 7.2, 965 + sin(a) * 1.5), foliage[1], Vector3(1.7, 0.18, 0.48))
			crown.rotation.y = -a
	# Broad breakwater arms make the bay edge read as a designed waterfront.
	for side in [-1.0, 1.0]:
		_plane("Bay_Breakwater", Vector2(18, 210), Vector3(side * 760.0, 0.15, 1110), concrete)

func _build_road_junction_details() -> void:
	# Raised central roundabouts and pedestrian crossing bars at selected junctions.
	var island_mat := _mat(Color(0.20, 0.31, 0.16), 0.0, 0.98)
	var curb_mat := _mat(Color(0.68, 0.67, 0.61), 0.0, 0.82)
	for x in [-280.0, 0.0, 280.0]:
		for z in [-280.0, 0.0, 280.0]:
			_cylinder("Roundabout_Curb", 11.0, 11.0, 0.28, Vector3(x, 0.13, z), curb_mat, 32)
			_cylinder("Roundabout_Planting", 9.8, 9.8, 0.22, Vector3(x, 0.28, z), island_mat, 32)
			_tree(Vector3(x, 0.38, z), 0.72)
	for z in [-420.0, -140.0, 140.0, 420.0]:
		for x in [-420.0, -140.0, 140.0, 420.0]:
			if absf(x) == 420.0 or absf(z) == 420.0:
				for stripe in range(7):
					_plane("Pedestrian_Crosswalk_Stripe", Vector2(1.15, 9.0), Vector3(x - 5.0 + float(stripe) * 1.65, 0.025, z), road_mark)

func _build_park_features() -> void:
	var seat := _mat(Color(0.30, 0.18, 0.10), 0.0, 0.72)
	var metal := _mat(Color(0.10, 0.12, 0.13), 0.68, 0.36)
	var path := _mat(Color(0.58, 0.56, 0.49), 0.0, 0.9)
	_plane("Central_Park_Walkway", Vector2(190, 9), Vector3(0, 0.025, 510), path)
	_plane("Central_Park_Lawn", Vector2(220, 70), Vector3(0, -0.005, 560), foliage[1])
	for x in range(-90, 91, 30):
		_tree(Vector3(float(x), 0, 540), 0.9 + float(abs(x) % 3) * 0.08)
		# Bench seat and backrest are slender cylinders, not placeholder box meshes.
		_cylinder("Park_Bench_Seat", 0.12, 0.12, 3.2, Vector3(float(x), 0.65, 585), seat, 10)
		_cylinder("Park_Bench_Back", 0.10, 0.10, 3.2, Vector3(float(x), 1.25, 586), seat, 10)
		for side in [-1.0, 1.0]:
			_cylinder("Park_Bench_Leg", 0.07, 0.07, 0.75, Vector3(float(x) + side * 1.15, 0.36, 585), metal, 8)
	for x in [-70.0, 0.0, 70.0]:
		_cylinder("Park_Lamp_Post", 0.09, 0.07, 4.8, Vector3(x, 2.4, 525), metal, 10)
		_sphere("Park_Lamp_Glow", 0.22, Vector3(x, 4.9, 525), lamp_glow)


func _build_outer_town_and_village() -> void:
	var town_road := _mat(Color(0.075, 0.082, 0.085), 0.0, 0.96)
	var village_wall := _mat(Color(0.72, 0.58, 0.39), 0.0, 0.92)
	var tile_roof := _mat(Color(0.35, 0.12, 0.075), 0.0, 0.9)
	for z in [-760.0, -620.0, 760.0, 900.0]:
		_plane("Outer_Town_Road", Vector2(1250, 11), Vector3(0, -0.035, z), town_road)
		for x in range(-580, 581, 34):
			_plane("Town_Road_Dash", Vector2(6.0, 0.16), Vector3(float(x), 0.012, z), road_mark)
	for x in [-760.0, -620.0, 620.0, 760.0]:
		_plane("Village_Link_Road", Vector2(11, 780), Vector3(x, -0.03, 0), town_road)
	var n := 0
	for row in range(4):
		for col in range(8):
			var x := -540.0 + float(col) * 155.0
			var z := 690.0 + float(row) * 82.0
			if absf(x) < 190.0 and row < 2:
				continue
			var p := Vector3(x, 0, z)
			var w := 5.2 + float((n * 7) % 4)
			var h := 4.2 + float(n % 3) * 0.55
			_cylinder("Village_House_Wall_%03d" % n, w, w * 0.96, h, p + Vector3(0, h * 0.5, 0), village_wall, 8)
			_cylinder("Village_House_Tile_Roof_%03d" % n, w + 0.5, 0.25, 2.8, p + Vector3(0, h + 1.35, 0), tile_roof, 8)
			for side in range(4):
				var a := TAU * float(side) / 4.0 + 0.785
				var outward := Vector3(cos(a), 0, sin(a))
				_sphere("Village_Window", 0.65, p + outward * (w + 0.08) + Vector3(0, 2.3, 0), glass, Vector3(0.75, 0.9, 0.16))
			_cylinder("Village_Door", 0.55, 0.55, 2.0, p + Vector3(0, 1.0, -w), village_wall, 8)
			_add_cylinder_collision("Village_House_Collision", p + Vector3(0, h * 0.5, 0), w * 0.92, h + 0.3)
			n += 1
	var field := _mat(Color(0.24, 0.36, 0.13), 0.0, 1.0)
	for i in range(10):
		var x := -650.0 + float(i) * 145.0
		_plane("Village_Cultivated_Field", Vector2(105, 64), Vector3(x, -0.07, 1060), field)
	for i in range(54):
		var x := -880.0 + float((i * 71) % 1760)
		var z := 760.0 + float((i * 43) % 480)
		_tree(Vector3(x, 0, z), 0.72 + float(i % 4) * 0.1)

func _build_airport_and_rail_hub() -> void:
	var runway := _mat(Color(0.10, 0.11, 0.12), 0.0, 0.88)
	var runway_white := _mat(Color(0.9, 0.9, 0.84), 0.0, 0.7)
	var terminal_glass := _mat(Color(0.06, 0.22, 0.28), 0.35, 0.2)
	_plane("Angel_Valley_Airport_Runway", Vector2(660, 48), Vector3(-1120, -0.02, 260), runway)
	_plane("Airport_Taxiway", Vector2(420, 18), Vector3(-1110, 0.0, 220), asphalt)
	for x in range(-1430, -800, 32):
		_plane("Runway_Centerline", Vector2(13, 0.34), Vector3(float(x), 0.012, 260), runway_white)
	for x in [-1430.0, -800.0]:
		for z in [240.0, 280.0]:
			_cylinder("Runway_End_Light", 0.18, 0.18, 0.4, Vector3(x, 0.25, z), lamp_glow, 8)
	_cylinder("Airport_Terminal_Main", 34, 28, 13, Vector3(-1100, 6.5, 165), terminal_glass, 24)
	_cylinder("Airport_Terminal_Roof", 36, 30, 1.8, Vector3(-1100, 13.7, 165), roof_mat, 24)
	for x in [-1120.0, -1100.0, -1080.0]:
		_cylinder("Airport_Apron_Column", 0.45, 0.45, 9.0, Vector3(x, 4.5, 140), concrete, 10)
	_plane("Rail_Corridor_Bed", Vector2(1450, 22), Vector3(0, -0.08, -900), dark_wall)
	for z in [-904.0, -896.0]:
		_cylinder("Rail_Track", 0.16, 0.16, 1450, Vector3(0, 0.1, z), roof_mat, 8).rotation.z = PI * 0.5
	for x in [-180.0, 0.0, 180.0]:
		_plane("Rail_Platform", Vector2(150, 7), Vector3(x, 0.35, -875), concrete)
	_cylinder("Angel_Valley_Station_Hall", 24, 20, 9, Vector3(0, 4.5, -850), warm_wall, 20)
	_cylinder("Station_Glass_Concourse", 20, 17, 5, Vector3(0, 8.0, -850), terminal_glass, 20)
	for x in range(-60, 61, 20):
		_cylinder("Station_Platform_Lamp", 0.12, 0.1, 5.5, Vector3(float(x), 3.1, -875), roof_mat, 8)
		_sphere("Station_Lamp_Glow", 0.2, Vector3(float(x), 5.9, -875), lamp_glow)

func _build_harbour_and_lighthouse() -> void:
	var dock := _mat(Color(0.29, 0.31, 0.30), 0.12, 0.88)
	var white := _mat(Color(0.82, 0.82, 0.75), 0.0, 0.78)
	var red := _mat(Color(0.68, 0.12, 0.08), 0.0, 0.78)
	for x in [-520.0, -260.0, 0.0, 260.0, 520.0]:
		_plane("Harbour_Pier", Vector2(22, 145), Vector3(x, 0.1, 1135), dock)
		for z in range(1080, 1201, 24):
			_cylinder("Harbour_Mooring_Pile", 0.42, 0.34, 7.0, Vector3(x - 10, -2.8, float(z)), roof_mat, 10)
			_cylinder("Harbour_Mooring_Pile", 0.42, 0.34, 7.0, Vector3(x + 10, -2.8, float(z)), roof_mat, 10)
	_cylinder("Lighthouse_Base", 9.0, 7.5, 4.0, Vector3(820, 2.0, 1110), concrete, 24)
	_cylinder("Angel_Bay_Lighthouse", 6.0, 3.6, 28.0, Vector3(820, 18.0, 1110), white, 20)
	_cylinder("Lighthouse_Red_Band", 4.4, 4.0, 2.0, Vector3(820, 22.0, 1110), red, 20)
	_cylinder("Lighthouse_Lantern_Room", 4.0, 4.0, 4.0, Vector3(820, 34.0, 1110), glass, 20)
	_cylinder("Lighthouse_Roof", 4.8, 0.25, 2.8, Vector3(820, 37.4, 1110), red, 20)
	_sphere("Lighthouse_Beacon", 0.7, Vector3(820, 34.0, 1110), lamp_glow)
