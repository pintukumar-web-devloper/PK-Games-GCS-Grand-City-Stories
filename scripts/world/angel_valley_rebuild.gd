extends Node3D
## Angel Valley replacement city generator.
## Builds Angel Valley from custom architectural meshes, terrain, roads, forest and cliffs.
## Existing imported landmark scenes are kept separate and remain connected in WorldRoot.

@export var build_on_ready := true
@export_range(1, 3) var detail_tier := 2

var asphalt: Material
var concrete: StandardMaterial3D
var glass: StandardMaterial3D
var warm_wall: Material
var dark_wall: Material
var roof_mat: Material
var foliage: Array[Material] = []
var bark: Material
var water: Material
var road_mark: StandardMaterial3D
var lamp_glow: StandardMaterial3D
var traffic_signal_groups: Array[Dictionary] = []
var _traffic_signal_elapsed := 0.0
var _traffic_signal_phase := -1
var _tree_positions: Array[Vector3] = []
var _tree_scales: Array[float] = []
var _static_geometry_staging: Node3D


func _ready() -> void:
	if build_on_ready:
		build_city()


func build_city() -> void:
	for child in get_children():
		child.queue_free()
	var build_started_usec := Time.get_ticks_usec()
	print("GCS Angel Valley: city build started")
	_static_geometry_staging = Node3D.new()
	_static_geometry_staging.name = "Static_Geometry_Staging"
	traffic_signal_groups.clear()
	_tree_positions.clear()
	_tree_scales.clear()
	_traffic_signal_elapsed = 0.0
	_traffic_signal_phase = -1
	_make_materials()
	_build_terrain()
	_build_road_network()
	_build_tunnel_network()
	_build_citywide_road_connections()
	_build_citywide_road_markings_and_collisions()
	_build_arterial_lane_details()
	_build_citywide_street_lighting()
	_build_river_and_bridges()
	_build_downtown()
	_build_residential_districts()
	_build_commercial_strip()
	_build_forest_and_parks()
	_build_dense_forest_belts()
	_build_cinematic_jungle_biome()
	_build_mountain_range()
	_build_royal_ruin_castle()
	_build_street_furniture()
	_build_marine_drive_and_coast()
	_build_road_junction_details()
	_build_park_features()
	_build_outer_town_and_village()
	_build_airport_and_rail_hub()
	_build_harbour_and_lighthouse()
	_build_fortress_jungle_details()
	_build_outer_city_expansion()
	_build_mega_city_districts()
	_build_skyline_helipads_and_bypass()
	_build_named_city_malls()
	_build_clothing_boutique()
	_build_city_utility_and_public_details()
	_build_citywide_night_accents()
	_build_outer_village_hamlets()
	_build_city_update_towers_and_ad_screens()
	_flush_tree_instances()
	_batch_static_city_meshes()
	print(
		"GCS Angel Valley: city build complete in ",
		float(Time.get_ticks_usec() - build_started_usec) / 1000000.0,
		" seconds"
	)


func _process(delta: float) -> void:
	if traffic_signal_groups.is_empty():
		return
	_traffic_signal_elapsed += delta
	var phase := int(floor(_traffic_signal_elapsed / 4.0)) % 3
	if phase == _traffic_signal_phase:
		return
	_traffic_signal_phase = phase
	for signal_lenses in traffic_signal_groups:
		signal_lenses["red"].visible = phase == 0
		signal_lenses["amber"].visible = phase == 1
		signal_lenses["green"].visible = phase == 2


func _register_traffic_signal(
	red: MeshInstance3D, amber: MeshInstance3D, green: MeshInstance3D
) -> void:
	for lens in [red, amber, green]:
		lens.remove_from_group("city_static_batchable")
	traffic_signal_groups.append({"red": red, "amber": amber, "green": green})


func _make_materials() -> void:
	var asphalt_shader := Shader.new()
	asphalt_shader.code = """
shader_type spatial;
float hash21(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}
void fragment() {
	vec2 fine_cell = floor(UV * vec2(1250.0, 92.0));
	vec2 broad_cell = floor(UV * vec2(74.0, 12.0));
	float grain = hash21(fine_cell);
	float patch = hash21(broad_cell);
	float wear = hash21(floor(UV * vec2(18.0, 5.0)));
	float aggregate = hash21(floor(UV * vec2(2450.0, 185.0)));
	float fine_grit = hash21(floor(UV * vec2(5100.0, 420.0)));
	float patch_edge = smoothstep(0.34, 0.42, patch) * (1.0 - smoothstep(0.48, 0.58, patch));
	float repair_patch = patch_edge * 0.10;
	float faded = smoothstep(0.72, 0.96, wear) * 0.035;
	float surface_tone = 0.88 + grain * 0.09 + aggregate * 0.045 + fine_grit * 0.018;
	vec3 base = vec3(0.052, 0.060, 0.067);
	vec3 asphalt_color = base * surface_tone + vec3(faded + repair_patch);
	ALBEDO = asphalt_color;
	NORMAL_MAP = normalize(vec3(
		(grain - 0.5) * 0.10 + (aggregate - 0.5) * 0.16,
		(fine_grit - 0.5) * 0.10 + (wear - 0.5) * 0.12,
		1.0
	)) * 0.5 + 0.5;
	NORMAL_MAP_DEPTH = 0.22;
	ROUGHNESS = 0.82 + aggregate * 0.16;
	AO = 0.9 + patch_edge * 0.1;
	METALLIC = 0.01;
	SPECULAR = 0.24;
}
"""
	var asphalt_material := ShaderMaterial.new()
	asphalt_material.shader = asphalt_shader
	asphalt = asphalt_material
	concrete = _mat(Color(0.43, 0.45, 0.44), 0.0, 0.86)
	glass = _mat(Color(0.025, 0.13, 0.19), 0.48, 0.18)
	warm_wall = _procedural_surface_material(Color(0.68, 0.59, 0.46), 0)
	dark_wall = _procedural_surface_material(Color(0.27, 0.31, 0.32), 0)
	roof_mat = _procedural_surface_material(Color(0.15, 0.17, 0.18), 1)
	bark = _procedural_surface_material(Color(0.20, 0.105, 0.055), 0)
	var water_shader := Shader.new()
	water_shader.code = """
shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_disabled;
uniform vec3 deep_color : source_color = vec3(0.012, 0.105, 0.19);
uniform vec3 shallow_color : source_color = vec3(0.035, 0.34, 0.39);
void vertex() {
	float broad_a = sin(VERTEX.x * 0.026 + TIME * 0.62);
	float broad_b = cos(VERTEX.z * 0.034 - TIME * 0.48);
	float mid_a = sin((VERTEX.x + VERTEX.z) * 0.095 + TIME * 1.05);
	float mid_b = cos((VERTEX.x - VERTEX.z) * 0.071 - TIME * 0.82);
	VERTEX.y += broad_a * 0.12 + broad_b * 0.09 + mid_a * 0.035 + mid_b * 0.025;
}
void fragment() {
	float view_fresnel = pow(1.0 - clamp(dot(normalize(NORMAL), normalize(VIEW)), 0.0, 1.0), 3.0);
	float long_ripples = sin(UV.x * 92.0 + TIME * 0.72) * 0.5 + 0.5;
	float cross_ripples = cos(UV.y * 118.0 - TIME * 0.86) * 0.5 + 0.5;
	float fine_ripples = sin((UV.x + UV.y) * 310.0 + TIME * 1.7) * 0.5 + 0.5;
	float normal_x = cos(UV.x * 92.0 + TIME * 0.72) * 0.5
		+ cos((UV.x + UV.y) * 310.0 + TIME * 1.7) * 0.16;
	float normal_y = sin(UV.y * 118.0 - TIME * 0.86) * 0.5
		+ cos((UV.x + UV.y) * 310.0 + TIME * 1.7) * 0.16;
	float wave_detail = long_ripples * 0.10 + cross_ripples * 0.07 + fine_ripples * 0.025;
	float horizon = clamp(view_fresnel * 0.72 + wave_detail, 0.0, 0.82);
	vec3 water_color = mix(deep_color, shallow_color, horizon);
	float sun_glint = smoothstep(0.88, 0.99, fine_ripples + long_ripples * 0.08) * 0.18;
	ALBEDO = water_color + vec3(0.42, 0.58, 0.57) * sun_glint;
	NORMAL_MAP = normalize(vec3(normal_x, normal_y, 1.0)) * 0.5 + 0.5;
	NORMAL_MAP_DEPTH = 0.42;
	METALLIC = 0.16;
	ROUGHNESS = 0.19 + fine_ripples * 0.09;
	SPECULAR = 0.62;
	ALPHA = 0.97;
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
	for c in [
		Color(0.055, 0.20, 0.075),
		Color(0.10, 0.29, 0.10),
		Color(0.19, 0.34, 0.12),
		Color(0.08, 0.25, 0.17)
	]:
		foliage.append(_foliage_surface_material(c))


func _foliage_surface_material(base_color: Color) -> ShaderMaterial:
	var shader := Shader.new()
	shader.code = """
shader_type spatial;
uniform vec4 leaf_tint : source_color = vec4(0.08, 0.24, 0.09, 1.0);
float leaf_hash(vec2 p) {
	p = fract(p * vec2(127.1, 311.7));
	p += dot(p, p + 19.19);
	return fract(p.x * p.y);
}
float leaf_noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(leaf_hash(i), leaf_hash(i + vec2(1.0, 0.0)), f.x),
		mix(leaf_hash(i + vec2(0.0, 1.0)), leaf_hash(i + vec2(1.0, 1.0)), f.x), f.y);
}
void vertex() {
	float sway = sin(TIME * 0.75 + VERTEX.x * 0.8 + VERTEX.z * 0.55);
	VERTEX.x += sway * UV.y * 0.035;
	VERTEX.z += cos(TIME * 0.62 + VERTEX.x * 0.6) * UV.y * 0.025;
}
void fragment() {
	float clusters = leaf_noise(UV * vec2(42.0, 28.0));
	float fine_leaf = leaf_noise(UV * vec2(170.0, 115.0));
	float shade = 0.78 + clusters * 0.27 + fine_leaf * 0.10;
	ALBEDO = leaf_tint.rgb * shade;
	ROUGHNESS = 0.94;
	SPECULAR = 0.12;
}
"""
	var material := ShaderMaterial.new()
	material.shader = shader
	material.set_shader_parameter("leaf_tint", Color(base_color.r, base_color.g, base_color.b, 1.0))
	return material


func _procedural_surface_material(base_color: Color, surface_kind: int) -> ShaderMaterial:
	# Procedural micro-texture gives large facades and roofs visible material breakup
	# without loading image textures or creating per-building texture resources.
	var shader := Shader.new()
	shader.code = """
shader_type spatial;
uniform vec4 base_tint : source_color = vec4(0.6, 0.5, 0.4, 1.0);
uniform int surface_kind = 0;
float hash21(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}
float noise21(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash21(i), hash21(i + vec2(1.0, 0.0)), f.x),
		mix(hash21(i + vec2(0.0, 1.0)), hash21(i + vec2(1.0, 1.0)), f.x), f.y);
}
void fragment() {
	vec2 uv = UV;
	float broad = noise21(uv * vec2(34.0, 26.0));
	float fine = noise21(uv * vec2(420.0, 310.0));
	float streak = noise21(vec2(uv.x * 115.0, uv.y * 8.0));
	float bump_x = sin(uv.x * 310.0 + broad * 4.0);
	float bump_y = cos(uv.y * 280.0 + fine * 5.0);
	float variation = (broad - 0.5) * 0.105 + (fine - 0.5) * 0.045;
	if (surface_kind == 3) {
		float strata = noise21(vec2(uv.x * 18.0, uv.y * 5.5));
		float fracture = noise21(uv * vec2(95.0, 72.0));
		float chips = noise21(uv * vec2(310.0, 245.0));
		float crack_lines = smoothstep(0.76, 0.91, noise21(vec2(uv.x * 145.0, uv.y * 38.0)));
		float rock_shade = 0.72 + strata * 0.30 + fracture * 0.12 + chips * 0.06 - crack_lines * 0.13;
		ALBEDO = base_tint.rgb * rock_shade;
		ROUGHNESS = 0.82 + fracture * 0.16;
		NORMAL_MAP = normalize(vec3(bump_x * 0.34, bump_y * 0.34, 1.0)) * 0.5 + 0.5;
		NORMAL_MAP_DEPTH = 0.48;
	} else if (surface_kind == 0) {
		float weathering = smoothstep(0.52, 0.92, streak) * (1.0 - uv.y) * 0.11;
		float pores = noise21(uv * vec2(190.0, 160.0));
		ALBEDO = base_tint.rgb * (1.0 + variation - weathering + (pores - 0.5) * 0.035);
		ROUGHNESS = 0.78 + pores * 0.18;
		NORMAL_MAP = normalize(vec3(bump_x * 0.13, bump_y * 0.13, 1.0)) * 0.5 + 0.5;
		NORMAL_MAP_DEPTH = 0.24;
	} else {
		vec2 tile_uv = uv * vec2(18.0, 24.0);
		float grout = step(0.94, fract(tile_uv.x)) + step(0.94, fract(tile_uv.y));
		float tile_shade = 0.92 + broad * 0.12 - min(grout, 1.0) * 0.12;
		ALBEDO = base_tint.rgb * tile_shade * (1.0 + variation);
		ROUGHNESS = 0.72 + broad * 0.22;
		NORMAL_MAP = normalize(vec3(bump_x * 0.19, bump_y * 0.19, 1.0)) * 0.5 + 0.5;
		NORMAL_MAP_DEPTH = 0.32;
	}
	AO = clamp(0.91 + (broad - 0.5) * 0.16, 0.72, 1.0);
	SPECULAR = 0.28;
}
"""
	var material := ShaderMaterial.new()
	material.shader = shader
	material.set_shader_parameter("base_tint", Color(base_color.r, base_color.g, base_color.b, 1.0))
	material.set_shader_parameter("surface_kind", surface_kind)
	return material


func _mat(c: Color, metal: float, rough: float) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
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
	node.add_to_group("city_static_batchable")
	_add_generated_mesh_node(node)
	return node


func _water_plane(label: String, size: Vector2, p: Vector3, material: Material) -> MeshInstance3D:
	var mesh := PlaneMesh.new()
	mesh.size = size
	mesh.subdivide_width = 96
	mesh.subdivide_depth = 48
	var node := MeshInstance3D.new()
	node.name = label
	node.mesh = mesh
	node.material_override = material
	node.position = p
	node.add_to_group("city_static_batchable")
	_add_generated_mesh_node(node)
	return node


func _cylinder(
	label: String,
	bottom: float,
	top: float,
	height: float,
	p: Vector3,
	material: Material,
	sides: int = 12
) -> MeshInstance3D:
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
	node.add_to_group("city_static_batchable")
	_add_generated_mesh_node(node)
	return node


func _sphere(
	label: String, radius: float, p: Vector3, material: Material, scale: Vector3 = Vector3.ONE
) -> MeshInstance3D:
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
	node.add_to_group("city_static_batchable")
	_add_generated_mesh_node(node)
	return node


func _add_generated_mesh_node(node: MeshInstance3D) -> void:
	if _static_geometry_staging == null:
		add_child(node)
	else:
		_static_geometry_staging.add_child(node)


func _terrain_height(x: float, z: float) -> float:
	var radius := Vector2(x, z).length()
	var fade: float = clampf((radius - 610.0) / 1450.0, 0.0, 1.0)
	fade = fade * fade * (3.0 - 2.0 * fade)
	var broad := sin(x * 0.0042 + z * 0.0021) * 2.1
	var detail := sin(x * 0.017) * cos(z * 0.014) * 0.85
	var fine := sin(x * 0.041 + z * 0.027) * cos(z * 0.036 - x * 0.019) * 0.24
	return (broad + detail + fine) * fade


func _build_terrain() -> void:
	# A tessellated valley floor replaces the old flat green disc and distant hill blobs.
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	# Higher tessellation reduces the broad, visibly faceted valley-floor appearance.
	var divisions := 192 if detail_tier < 3 else 224
	var extent := 2100.0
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
varying vec3 terrain_normal;
void vertex() {
	terrain_normal = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}
void fragment() {
	float broad = fract(sin(dot(floor(UV * 125.0), vec2(127.1, 311.7))) * 43758.5453);
	float fine = fract(sin(dot(floor(UV * 1800.0), vec2(269.5, 183.3))) * 43758.5453);
	float slope = 1.0 - clamp(terrain_normal.y, 0.0, 1.0);
	float grass_mix = clamp(0.14 + broad * 0.42 + fine * 0.13 - slope * 0.8, 0.0, 1.0);
	vec3 soil = vec3(0.18, 0.145, 0.095);
	vec3 rock = vec3(0.29, 0.28, 0.25);
	vec3 ground = mix(grass_dark, grass_light, grass_mix);
	ground = mix(ground, soil, smoothstep(0.22, 0.62, broad) * 0.24);
	ALBEDO = mix(ground, rock, smoothstep(0.48, 0.86, slope));
	NORMAL_MAP = normalize(vec3((fine - 0.5) * 0.2, (broad - 0.5) * 0.2, 1.0)) * 0.5 + 0.5;
	NORMAL_MAP_DEPTH = 0.24;
	ROUGHNESS = 0.9 + fine * 0.09;
	AO = clamp(0.88 + broad * 0.12, 0.78, 1.0);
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
			var dash := _plane(
				"Lane_Dash", Vector2(0.20, 7.0), Vector3(x, 0.014, float(z)), road_mark
			)


func _build_tunnel_network() -> void:
	# A hierarchy of narrow lanes, local streets, collector roads and major highway links.
	var local_road := _mat(Color(0.105, 0.112, 0.118), 0.0, 0.94)
	for z in [-350.0, -175.0, 175.0, 350.0]:
		_road_strip("Residential_Local_Street", Vector3(0.0, -0.052, z), 980.0, 6.5, true)
	for x in [-350.0, -175.0, 175.0, 350.0]:
		_road_strip("Residential_Local_Street", Vector3(x, -0.052, 0.0), 980.0, 6.5, false)
	for z in [-490.0, -245.0, 245.0, 490.0]:
		_road_strip("District_Collector_Road", Vector3(0.0, -0.048, z), 1160.0, 10.0, true)
	for x in [-490.0, -245.0, 245.0, 490.0]:
		_road_strip("District_Collector_Road", Vector3(x, -0.048, 0.0), 1160.0, 10.0, false)
	# Wider multi-lane radial connectors tie the downtown ring to outer districts.
	for z in [-820.0, 820.0]:
		_road_strip("Four_Lane_Outer_Connector", Vector3(0.0, -0.035, z), 2100.0, 20.0, true)
	for x in [-820.0, 820.0]:
		_road_strip("Four_Lane_Outer_Connector", Vector3(x, -0.035, 0.0), 2100.0, 20.0, false)
	# Three mountain-pass tunnels with paved approaches, portal frames and repeated roof ribs.
	var tunnel_positions := [
		Vector3(-1320.0, 0.0, -1450.0), Vector3(1320.0, 0.0, -1450.0), Vector3(0.0, 0.0, 1510.0)
	]
	var stone := _mat(Color(0.19, 0.205, 0.20), 0.0, 0.96)
	for tunnel_index in range(tunnel_positions.size()):
		var p: Vector3 = tunnel_positions[tunnel_index]
		var tunnel_length := 360.0
		_road_strip(
			"Mountain_Tunnel_Approach", Vector3(p.x, -0.025, p.z), tunnel_length + 180.0, 16.0, true
		)
		for end_sign in [-1.0, 1.0]:
			var portal_z: float = p.z + end_sign * tunnel_length * 0.5
			_cylinder(
				"Tunnel_Portal_Left_Pier",
				1.15,
				0.9,
				12.0,
				Vector3(p.x - 8.0, 6.0, portal_z),
				stone,
				12
			)
			_cylinder(
				"Tunnel_Portal_Right_Pier",
				1.15,
				0.9,
				12.0,
				Vector3(p.x + 8.0, 6.0, portal_z),
				stone,
				12
			)
			_cylinder(
				"Tunnel_Portal_Crown", 1.0, 1.0, 17.0, Vector3(p.x, 11.5, portal_z), stone, 12
			)
			for lamp_index in range(4):
				_sphere(
					"Tunnel_Entrance_Lamp",
					0.32,
					Vector3(p.x - 5.0 + float(lamp_index) * 3.3, 8.8, portal_z - end_sign * 5.0),
					lamp_glow,
					Vector3(1.2, 0.45, 0.7)
				)
		for rib_index in range(13):
			var rz := p.z - tunnel_length * 0.5 + float(rib_index) * (tunnel_length / 12.0)
			_cylinder(
				"Tunnel_Interior_Roof_Rib", 0.38, 0.38, 18.0, Vector3(p.x, 9.0, rz), stone, 10
			)
		for dash_index in range(18):
			_plane(
				"Tunnel_Centre_Lane_Dash",
				Vector2(8.0, 0.18),
				Vector3(p.x, 0.025, p.z - 160.0 + float(dash_index) * 18.0),
				road_mark
			)
		_plane(
			"Tunnel_Interior_Asphalt",
			Vector2(16.0, tunnel_length),
			Vector3(p.x, -0.02, p.z),
			local_road
		)


func _build_citywide_road_markings_and_collisions() -> void:
	# Main arterial centre lines and marked pedestrian crossings.
	for road_z in [-1650.0, -1050.0, -550.0, 0.0, 550.0, 1050.0, 1650.0]:
		_plane(
			"City_Arterial_Centre_Line",
			Vector2(3650.0, 0.18),
			Vector3(0.0, 0.018, road_z),
			road_mark
		)
	for road_x in [-1650.0, -1100.0, -550.0, 0.0, 550.0, 1100.0, 1650.0]:
		_plane(
			"City_Arterial_Centre_Line",
			Vector2(0.18, 3650.0),
			Vector3(road_x, 0.018, 0.0),
			road_mark
		)
	# High-visibility zebra crossings at key district intersections.
	for x in [-1650.0, -1100.0, -550.0, 550.0, 1100.0, 1650.0]:
		for z in [-1050.0, -550.0, 0.0, 550.0, 1050.0]:
			for stripe in range(6):
				_plane(
					"City_Zebra_Crossing_Horizontal",
					Vector2(1.1, 8.8),
					Vector3(x - 4.5 + float(stripe) * 1.8, 0.028, z + 9.0),
					road_mark
				)
				_plane(
					"City_Zebra_Crossing_Vertical",
					Vector2(8.8, 1.1),
					Vector3(x + 9.0, 0.029, z - 4.5 + float(stripe) * 1.8),
					road_mark
				)
	# Traffic signal poles are added to selected outer arterial junctions too.
	var signal_pole := _mat(Color(0.16, 0.18, 0.19), 0.55, 0.48)
	var signal_red := _mat(Color(0.72, 0.035, 0.02), 0.0, 0.35)
	var signal_amber := _mat(Color(0.9, 0.42, 0.025), 0.0, 0.35)
	var signal_green := _mat(Color(0.025, 0.56, 0.13), 0.0, 0.35)
	for x in [-1100.0, -550.0, 550.0, 1100.0]:
		for z in [-1050.0, -550.0, 550.0, 1050.0]:
			var sx: float = x + 12.0
			var sz: float = z + 12.0
			_cylinder(
				"Outer_Arterial_Signal_Pole", 0.13, 0.10, 5.8, Vector3(sx, 2.9, sz), signal_pole, 8
			)
			_architectural_shell(
				"Outer_Arterial_Signal_Housing", Vector3(sx, 4.9, sz), 0.72, 0.48, 1.8, roof_mat
			)
			var red := _sphere(
				"Outer_Signal_Red_Lens",
				0.16,
				Vector3(sx, 5.52, sz - 0.27),
				signal_red,
				Vector3(1.0, 1.0, 0.45)
			)
			var amber := _sphere(
				"Outer_Signal_Amber_Lens",
				0.16,
				Vector3(sx, 5.02, sz - 0.27),
				signal_amber,
				Vector3(1.0, 1.0, 0.45)
			)
			var green := _sphere(
				"Outer_Signal_Green_Lens",
				0.16,
				Vector3(sx, 4.52, sz - 0.27),
				signal_green,
				Vector3(1.0, 1.0, 0.45)
			)
			_register_traffic_signal(red, amber, green)


func _build_arterial_lane_details() -> void:
	# Build all lane dashes and road-edge lines into one mesh per orientation.
	# This gives the wide city grid clear multi-lane road reading without
	# creating thousands of individual MeshInstance3D nodes on mobile.
	var horizontal := SurfaceTool.new()
	var vertical := SurfaceTool.new()
	horizontal.begin(Mesh.PRIMITIVE_TRIANGLES)
	vertical.begin(Mesh.PRIMITIVE_TRIANGLES)
	for road_x in [-1650.0, -1100.0, -550.0, 0.0, 550.0, 1100.0, 1650.0]:
		for lane_offset in [-4.25, 4.25]:
			for z in range(-1800, 1801, 64):
				_append_road_mark_quad(
					vertical,
					Vector3(road_x + lane_offset - 0.09, 0.031, float(z)),
					Vector3(road_x + lane_offset + 0.09, 0.031, float(z)),
					Vector3(road_x + lane_offset + 0.09, 0.031, float(z) + 15.0),
					Vector3(road_x + lane_offset - 0.09, 0.031, float(z) + 15.0)
				)
		for edge_offset in [-8.1, 8.1]:
			_append_road_mark_quad(
				vertical,
				Vector3(road_x + edge_offset - 0.07, 0.032, -1825.0),
				Vector3(road_x + edge_offset + 0.07, 0.032, -1825.0),
				Vector3(road_x + edge_offset + 0.07, 0.032, 1825.0),
				Vector3(road_x + edge_offset - 0.07, 0.032, 1825.0)
			)
	for road_z in [-1650.0, -1050.0, -550.0, 0.0, 550.0, 1050.0, 1650.0]:
		for lane_offset in [-4.25, 4.25]:
			for x in range(-1800, 1801, 64):
				_append_road_mark_quad(
					horizontal,
					Vector3(float(x), 0.031, road_z + lane_offset - 0.09),
					Vector3(float(x) + 15.0, 0.031, road_z + lane_offset - 0.09),
					Vector3(float(x) + 15.0, 0.031, road_z + lane_offset + 0.09),
					Vector3(float(x), 0.031, road_z + lane_offset + 0.09)
				)
		for edge_offset in [-8.1, 8.1]:
			_append_road_mark_quad(
				horizontal,
				Vector3(-1825.0, 0.032, road_z + edge_offset - 0.07),
				Vector3(1825.0, 0.032, road_z + edge_offset - 0.07),
				Vector3(1825.0, 0.032, road_z + edge_offset + 0.07),
				Vector3(-1825.0, 0.032, road_z + edge_offset + 0.07)
			)
	vertical.generate_normals()
	horizontal.generate_normals()
	var vertical_mesh := vertical.commit()
	var vertical_marks := MeshInstance3D.new()
	vertical_marks.name = "City_Grid_Vertical_Lane_Markings"
	vertical_marks.mesh = vertical_mesh
	vertical_marks.material_override = road_mark
	add_child(vertical_marks)
	var horizontal_mesh := horizontal.commit()
	var horizontal_marks := MeshInstance3D.new()
	horizontal_marks.name = "City_Grid_Horizontal_Lane_Markings"
	horizontal_marks.mesh = horizontal_mesh
	horizontal_marks.material_override = road_mark
	add_child(horizontal_marks)


func _append_road_mark_quad(
	surface: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3
) -> void:
	surface.add_vertex(a)
	surface.add_vertex(c)
	surface.add_vertex(b)
	surface.add_vertex(a)
	surface.add_vertex(d)
	surface.add_vertex(c)


func _build_citywide_street_lighting() -> void:
	# Batched streetlights extend the night-time city look across the full arterial grid.
	# MultiMesh keeps hundreds of fixtures to three draw calls for mobile rendering.
	var pole_mesh := CylinderMesh.new()
	pole_mesh.top_radius = 0.075
	pole_mesh.bottom_radius = 0.14
	pole_mesh.height = 7.2
	pole_mesh.radial_segments = 7
	var arm_mesh := CylinderMesh.new()
	arm_mesh.top_radius = 0.055
	arm_mesh.bottom_radius = 0.055
	arm_mesh.height = 1.45
	arm_mesh.radial_segments = 6
	var lamp_mesh := SphereMesh.new()
	lamp_mesh.radius = 0.27
	lamp_mesh.height = 0.34
	lamp_mesh.radial_segments = 8
	lamp_mesh.rings = 4
	var poles := MultiMesh.new()
	var arms := MultiMesh.new()
	var lamps := MultiMesh.new()
	poles.transform_format = MultiMesh.TRANSFORM_3D
	arms.transform_format = MultiMesh.TRANSFORM_3D
	lamps.transform_format = MultiMesh.TRANSFORM_3D
	poles.mesh = pole_mesh
	arms.mesh = arm_mesh
	lamps.mesh = lamp_mesh
	var positions: Array[Vector3] = []
	for road_x in [-1650.0, -1100.0, -550.0, 0.0, 550.0, 1100.0, 1650.0]:
		for side in [-1.0, 1.0]:
			for z in range(-1740, 1741, 180):
				positions.append(Vector3(road_x + side * 13.4, 0.0, float(z)))
	for road_z in [-1650.0, -1050.0, -550.0, 0.0, 550.0, 1050.0, 1650.0]:
		for side in [-1.0, 1.0]:
			for x in range(-1740, 1741, 180):
				positions.append(Vector3(float(x), 0.0, road_z + side * 13.4))
	for road_z in [-900.0, 820.0]:
		for x in range(-1710, 1711, 180):
			positions.append(Vector3(float(x), 0.0, road_z + 14.8))
	poles.instance_count = positions.size()
	arms.instance_count = positions.size()
	lamps.instance_count = positions.size()
	var arm_basis := Basis(Vector3.FORWARD, PI * 0.5)
	for i in range(positions.size()):
		var p := positions[i]
		poles.set_instance_transform(i, Transform3D(Basis.IDENTITY, p + Vector3(0, 3.6, 0)))
		arms.set_instance_transform(i, Transform3D(arm_basis, p + Vector3(0.62, 6.85, 0)))
		lamps.set_instance_transform(i, Transform3D(Basis.IDENTITY, p + Vector3(1.28, 6.72, 0)))
	var pole_node := MultiMeshInstance3D.new()
	pole_node.name = "Citywide_Batched_Streetlight_Poles"
	pole_node.multimesh = poles
	pole_node.material_override = roof_mat
	add_child(pole_node)
	var arm_node := MultiMeshInstance3D.new()
	arm_node.name = "Citywide_Batched_Streetlight_Arms"
	arm_node.multimesh = arms
	arm_node.material_override = roof_mat
	add_child(arm_node)
	var lamp_node := MultiMeshInstance3D.new()
	lamp_node.name = "Citywide_Batched_LED_Lamp_Heads"
	lamp_node.multimesh = lamps
	lamp_node.material_override = lamp_glow
	add_child(lamp_node)


func _build_road_ramp(
	label: String, x: float, z_start: float, y_start: float, z_end: float, y_end: float
) -> void:
	var half_width := 9.5
	_quad_mesh(
		label + "_Asphalt",
		Vector3(x - half_width, y_start, z_start),
		Vector3(x + half_width, y_start, z_start),
		Vector3(x + half_width, y_end, z_end),
		Vector3(x - half_width, y_end, z_end),
		asphalt
	)
	var side_width := 3.0
	var midpoint := Vector3(x, (y_start + y_end) * 0.5, (z_start + z_end) * 0.5)
	var slope := -atan2(y_end - y_start, z_end - z_start)
	var ramp_length := Vector2(z_end - z_start, y_end - y_start).length()
	for side in [-1.0, 1.0]:
		var sx: float = x + side * (half_width + side_width * 0.5)
		_quad_mesh(
			label + "_Footpath",
			Vector3(sx - side_width * 0.5, y_start + 0.035, z_start),
			Vector3(sx + side_width * 0.5, y_start + 0.035, z_start),
			Vector3(sx + side_width * 0.5, y_end + 0.035, z_end),
			Vector3(sx - side_width * 0.5, y_end + 0.035, z_end),
			concrete
		)
		_add_road_box_collision(
			label + "_Footpath_Collision",
			Vector3(sx, midpoint.y + 0.035, midpoint.z),
			Vector3(side_width, 0.6, ramp_length + 1.0),
			Vector3(slope, 0.0, 0.0)
		)
	var collision_size := Vector3(19.0, 0.6, ramp_length + 1.0)
	_add_road_box_collision(
		label + "_Collision", midpoint, collision_size, Vector3(slope, 0.0, 0.0)
	)


func _add_road_box_collision(
	label: String, p: Vector3, dimensions: Vector3, rotation: Vector3 = Vector3.ZERO
) -> void:
	var body := StaticBody3D.new()
	body.name = label
	body.position = p
	body.rotation = rotation
	var shape := BoxShape3D.new()
	shape.size = dimensions
	var collision := CollisionShape3D.new()
	collision.shape = shape
	body.add_child(collision)
	add_child(body)


func _road_strip(label: String, p: Vector3, length: float, width: float, horizontal: bool) -> void:
	var size := Vector2(length, width) if horizontal else Vector2(width, length)
	_plane(label + "_Asphalt", size, p, asphalt)
	var edge_offset := width * 0.5 - 0.45
	for side in [-1.0, 1.0]:
		var edge_pos := (
			p
			+ (
				Vector3(0, 0.018, side * edge_offset)
				if horizontal
				else Vector3(side * edge_offset, 0.018, 0)
			)
		)
		var edge_size := Vector2(length, 0.12) if horizontal else Vector2(0.12, length)
		_plane(label + "_Shoulder_Line", edge_size, edge_pos, road_mark)
		var walk_pos := (
			p
			+ (
				Vector3(0, 0.02, side * (width * 0.5 + 2.2))
				if horizontal
				else Vector3(side * (width * 0.5 + 2.2), 0.02, 0)
			)
		)
		var walk_size := Vector2(length, 3.0) if horizontal else Vector2(3.0, length)
		_plane(label + "_Footpath", walk_size, walk_pos, concrete)


func _add_perimeter_highway() -> void:
	for x in [-560.0, 560.0]:
		_road_strip("Six_Lane_Ring_Road", Vector3(x, -0.03, 0), 1240.0, 29.0, false)
	for z in [-560.0, 560.0]:
		_road_strip("Six_Lane_Ring_Road", Vector3(0, -0.03, z), 1240.0, 29.0, true)


func _build_river_and_bridges() -> void:
	_water_plane("Angel_River_Surface", Vector2(1800, 92), Vector3(0, -0.42, 700), water)
	var bank := _mat(Color(0.36, 0.31, 0.22), 0.0, 0.98)
	var foam := _mat(Color(0.82, 0.88, 0.86), 0.0, 0.36)
	for band in range(8):
		var z := 650.0 + float(band) * 12.0
		_plane(
			"River_Shore_Foam_Band_%02d" % band, Vector2(1700.0, 0.85), Vector3(0.0, -0.34, z), foam
		)
	for x in [-900.0, 900.0]:
		_sphere("River_Bank", 1.0, Vector3(x, -0.1, 700), bank, Vector3(38, 2.2, 75))
	for x in [-560.0, -140.0, 280.0, 560.0]:
		_cylinder("Bridge_Pier", 3.2, 2.8, 8.0, Vector3(x, 2.5, 700), concrete, 16)
		var deck := _plane("Arched_Bridge_Deck", Vector2(52, 112), Vector3(x, 6.0, 700), asphalt)
		deck.rotation.y = 0.0
		for side in [-1.0, 1.0]:
			for z in range(650, 751, 12):
				_cylinder(
					"Bridge_Railing_Post",
					0.14,
					0.14,
					2.0,
					Vector3(x + side * 15.0, 7.0, float(z)),
					concrete,
					8
				)
		for z in range(650, 751, 20):
			_cylinder("Bridge_Lamp_Pole", 0.10, 0.08, 5.0, Vector3(x, 8.5, float(z)), roof_mat, 10)
			_sphere("Bridge_Lamp_Glow", 0.28, Vector3(x + 0.6, 11.0, float(z)), lamp_glow)


func _build_downtown() -> void:
	var sites := [
		Vector3(-350, 0, -350),
		Vector3(-175, 0, -350),
		Vector3(0, 0, -350),
		Vector3(175, 0, -350),
		Vector3(350, 0, -350),
		Vector3(-350, 0, -175),
		Vector3(-175, 0, -175),
		Vector3(175, 0, -175),
		Vector3(350, 0, -175),
		Vector3(-350, 0, 175),
		Vector3(-175, 0, 175),
		Vector3(0, 0, 175),
		Vector3(175, 0, 175),
		Vector3(350, 0, 175),
		Vector3(-350, 0, 350),
		Vector3(-175, 0, 350),
		Vector3(0, 0, 350),
		Vector3(175, 0, 350),
		Vector3(350, 0, 350)
	]
	for i in range(sites.size()):
		var height := 22.0 + float((i * 13) % 8) * 7.0
		_build_tower("Downtown_Tower_%02d" % i, sites[i], 19.0 + float(i % 3) * 2.0, height, i)


func _quad_mesh(
	label: String, a: Vector3, b: Vector3, c: Vector3, d: Vector3, material: Material
) -> MeshInstance3D:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_uv(Vector2(0, 1))
	st.add_vertex(a)
	st.set_uv(Vector2(1, 1))
	st.add_vertex(b)
	st.set_uv(Vector2(1, 0))
	st.add_vertex(c)
	st.set_uv(Vector2(0, 1))
	st.add_vertex(a)
	st.set_uv(Vector2(1, 0))
	st.add_vertex(c)
	st.set_uv(Vector2(0, 0))
	st.add_vertex(d)
	st.generate_normals()
	var node := MeshInstance3D.new()
	node.name = label
	node.mesh = st.commit()
	node.material_override = material
	node.add_to_group("city_static_batchable")
	_add_generated_mesh_node(node)
	return node


func _architectural_shell(
	label: String, p: Vector3, width: float, depth: float, height: float, material: Material
) -> void:
	var x := width * 0.5
	var z := depth * 0.5
	var y0 := p.y
	var y1 := p.y + height
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	# Four individually modelled facade planes and a roof slab; no BoxMesh primitives.
	_add_shell_quad(
		st,
		Vector3(p.x - x, y0, p.z - z),
		Vector3(p.x + x, y0, p.z - z),
		Vector3(p.x + x, y1, p.z - z),
		Vector3(p.x - x, y1, p.z - z)
	)
	_add_shell_quad(
		st,
		Vector3(p.x + x, y0, p.z + z),
		Vector3(p.x - x, y0, p.z + z),
		Vector3(p.x - x, y1, p.z + z),
		Vector3(p.x + x, y1, p.z + z)
	)
	_add_shell_quad(
		st,
		Vector3(p.x - x, y0, p.z + z),
		Vector3(p.x - x, y0, p.z - z),
		Vector3(p.x - x, y1, p.z - z),
		Vector3(p.x - x, y1, p.z + z)
	)
	_add_shell_quad(
		st,
		Vector3(p.x + x, y0, p.z - z),
		Vector3(p.x + x, y0, p.z + z),
		Vector3(p.x + x, y1, p.z + z),
		Vector3(p.x + x, y1, p.z - z)
	)
	_add_shell_quad(
		st,
		Vector3(p.x - x, y1, p.z - z),
		Vector3(p.x + x, y1, p.z - z),
		Vector3(p.x + x, y1, p.z + z),
		Vector3(p.x - x, y1, p.z + z)
	)
	st.generate_normals()
	var node := MeshInstance3D.new()
	node.name = label
	node.mesh = st.commit()
	node.material_override = material
	node.add_to_group("city_static_batchable")
	_add_generated_mesh_node(node)


func _add_shell_quad(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3) -> void:
	var normal := (b - a).cross(c - a).normalized()
	for point in [a, b, c, a, c, d]:
		if absf(normal.y) > 0.5:
			st.set_uv(Vector2(point.x, point.z))
		elif absf(normal.x) > absf(normal.z):
			st.set_uv(Vector2(point.z, point.y))
		else:
			st.set_uv(Vector2(point.x, point.y))
		st.add_vertex(point)


func _facade_window(
	label: String,
	center: Vector3,
	right: Vector3,
	up: Vector3,
	width: float,
	height: float,
	material: Material
) -> void:
	var half_w := right * width * 0.5
	var half_h := up * height * 0.5
	var pane_center := center + up * 0.02
	_quad_mesh(
		label + "_Glass",
		pane_center - half_w - half_h,
		pane_center + half_w - half_h,
		pane_center + half_w + half_h,
		pane_center - half_w + half_h,
		glass
	)
	var frame_material := roof_mat
	var t := 0.12
	_quad_mesh(
		label + "_Frame_Top",
		center + up * (height * 0.5 + t * 0.5) - half_w - right * t * 0.5,
		center + up * (height * 0.5 + t * 0.5) + half_w + right * t * 0.5,
		center + up * (height * 0.5 - t * 0.5) + half_w + right * t * 0.5,
		center + up * (height * 0.5 - t * 0.5) - half_w - right * t * 0.5,
		frame_material
	)
	_quad_mesh(
		label + "_Frame_Bottom",
		center - up * (height * 0.5 - t * 0.5) - half_w - right * t * 0.5,
		center - up * (height * 0.5 - t * 0.5) + half_w + right * t * 0.5,
		center - up * (height * 0.5 + t * 0.5) + half_w + right * t * 0.5,
		center - up * (height * 0.5 + t * 0.5) - half_w - right * t * 0.5,
		frame_material
	)
	_quad_mesh(
		label + "_Frame_Left",
		center - half_w - right * t * 0.5 - up * height * 0.5,
		center - half_w + right * t * 0.5 - up * height * 0.5,
		center - half_w + right * t * 0.5 + up * height * 0.5,
		center - half_w - right * t * 0.5 + up * height * 0.5,
		frame_material
	)
	_quad_mesh(
		label + "_Frame_Right",
		center + half_w - right * t * 0.5 - up * height * 0.5,
		center + half_w + right * t * 0.5 - up * height * 0.5,
		center + half_w + right * t * 0.5 + up * height * 0.5,
		center + half_w - right * t * 0.5 + up * height * 0.5,
		frame_material
	)


func _append_quad_surface(
	surface: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3
) -> void:
	surface.set_uv(Vector2(0, 1))
	surface.add_vertex(a)
	surface.set_uv(Vector2(1, 1))
	surface.add_vertex(b)
	surface.set_uv(Vector2(1, 0))
	surface.add_vertex(c)
	surface.set_uv(Vector2(0, 1))
	surface.add_vertex(a)
	surface.set_uv(Vector2(1, 0))
	surface.add_vertex(c)
	surface.set_uv(Vector2(0, 0))
	surface.add_vertex(d)


func _append_facade_window_surfaces(
	glass_surface: SurfaceTool,
	frame_surface: SurfaceTool,
	center: Vector3,
	right: Vector3,
	up: Vector3,
	width: float,
	height: float
) -> void:
	var half_w := right * width * 0.5
	var half_h := up * height * 0.5
	var pane_center := center + up * 0.02
	_append_quad_surface(
		glass_surface,
		pane_center - half_w - half_h,
		pane_center + half_w - half_h,
		pane_center + half_w + half_h,
		pane_center - half_w + half_h
	)
	var thickness := 0.12
	_append_quad_surface(
		frame_surface,
		center + up * (height * 0.5 + thickness * 0.5) - half_w - right * thickness * 0.5,
		center + up * (height * 0.5 + thickness * 0.5) + half_w + right * thickness * 0.5,
		center + up * (height * 0.5 - thickness * 0.5) + half_w + right * thickness * 0.5,
		center + up * (height * 0.5 - thickness * 0.5) - half_w - right * thickness * 0.5
	)
	_append_quad_surface(
		frame_surface,
		center - up * (height * 0.5 - thickness * 0.5) - half_w - right * thickness * 0.5,
		center - up * (height * 0.5 - thickness * 0.5) + half_w + right * thickness * 0.5,
		center - up * (height * 0.5 + thickness * 0.5) + half_w + right * thickness * 0.5,
		center - up * (height * 0.5 + thickness * 0.5) - half_w - right * thickness * 0.5
	)
	_append_quad_surface(
		frame_surface,
		center - half_w - right * thickness * 0.5 - up * height * 0.5,
		center - half_w + right * thickness * 0.5 - up * height * 0.5,
		center - half_w + right * thickness * 0.5 + up * height * 0.5,
		center - half_w - right * thickness * 0.5 + up * height * 0.5
	)
	_append_quad_surface(
		frame_surface,
		center + half_w - right * thickness * 0.5 - up * height * 0.5,
		center + half_w + right * thickness * 0.5 - up * height * 0.5,
		center + half_w + right * thickness * 0.5 + up * height * 0.5,
		center + half_w - right * thickness * 0.5 + up * height * 0.5
	)


func _add_batched_surfaces(label: String, surfaces: Array, materials: Array) -> void:
	var mesh := ArrayMesh.new()
	for index in range(surfaces.size()):
		var surface: SurfaceTool = surfaces[index]
		surface.generate_normals()
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, surface.commit_to_arrays())
		mesh.surface_set_material(mesh.get_surface_count() - 1, materials[index])
	if mesh.get_surface_count() == 0:
		return
	var instance := MeshInstance3D.new()
	instance.name = label
	instance.mesh = mesh
	add_child(instance)


func _build_tower(label: String, p: Vector3, radius: float, height: float, style: int) -> void:
	var width := radius * (1.65 if style % 2 == 0 else 1.85)
	var depth := radius * (1.5 if style % 3 == 0 else 1.72)
	var material: Material = (
		glass if style % 3 == 0 else (warm_wall if style % 3 == 1 else dark_wall)
	)
	var podium_height := 4.5
	_architectural_shell(
		label + "_Podium_Architecture",
		p + Vector3(0, 0.05, 0),
		width * 1.22,
		depth * 1.22,
		podium_height,
		concrete
	)
	_architectural_shell(
		label + "_Detailed_Facade", p + Vector3(0, podium_height, 0), width, depth, height, material
	)
	var window_glass := SurfaceTool.new()
	var window_frame := SurfaceTool.new()
	var spandrels := SurfaceTool.new()
	var corner_details := SurfaceTool.new()
	var facade_fins := SurfaceTool.new()
	var balcony_details := SurfaceTool.new()
	var rooftop_details := SurfaceTool.new()
	for surface in [
		window_glass,
		window_frame,
		spandrels,
		corner_details,
		facade_fins,
		balcony_details,
		rooftop_details
	]:
		surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	var floors := int(height / 3.6)
	for floor in range(floors):
		var y := p.y + podium_height + 1.9 + float(floor) * 3.6
		for side in range(4):
			var center: Vector3
			var right: Vector3
			if side == 0:
				center = p + Vector3(0, y, -depth * 0.5 - 0.035)
				right = Vector3.RIGHT
			elif side == 1:
				center = p + Vector3(0, y, depth * 0.5 + 0.035)
				right = Vector3.LEFT
			elif side == 2:
				center = p + Vector3(-width * 0.5 - 0.035, y, 0)
				right = Vector3.FORWARD
			else:
				center = p + Vector3(width * 0.5 + 0.035, y, 0)
				right = Vector3.BACK
			for bay in range(3):
				var offset := (float(bay) - 1.0) * (width * 0.27 if side < 2 else depth * 0.27)
				var window_center := center + right * offset
				_append_facade_window_surfaces(
					window_glass, window_frame, window_center, right, Vector3.UP, 2.0, 2.45
				)
	# Fine horizontal spandrel bands make each floor read as a layered facade.
	var spandrel_mat := _mat(Color(0.36, 0.41, 0.43), 0.48, 0.38)
	for floor_band in range(1, floors):
		var band_y := p.y + podium_height + float(floor_band) * 3.6
		for side_sign in [-1.0, 1.0]:
			var front_z: float = p.z + side_sign * (depth * 0.5 + 0.075)
			_append_quad_surface(
				spandrels,
				Vector3(p.x - width * 0.5, band_y - 0.07, front_z),
				Vector3(p.x + width * 0.5, band_y - 0.07, front_z),
				Vector3(p.x + width * 0.5, band_y + 0.07, front_z),
				Vector3(p.x - width * 0.5, band_y + 0.07, front_z)
			)
			var side_x: float = p.x + side_sign * (width * 0.5 + 0.075)
			_append_quad_surface(
				spandrels,
				Vector3(side_x, band_y - 0.07, p.z - depth * 0.5),
				Vector3(side_x, band_y - 0.07, p.z + depth * 0.5),
				Vector3(side_x, band_y + 0.07, p.z + depth * 0.5),
				Vector3(side_x, band_y + 0.07, p.z - depth * 0.5)
			)
	# Slim corner piers add depth to the tower's four vertical edges.
	var corner_mat := _mat(Color(0.48, 0.52, 0.52), 0.38, 0.42)
	for sx in [-1.0, 1.0]:
		for sz in [-1.0, 1.0]:
			_append_district_box(
				corner_details,
				(
					p
					+ Vector3(
						sx * (width * 0.5 - 0.32),
						podium_height + height * 0.5,
						sz * (depth * 0.5 + 0.10)
					)
				),
				Vector3(0.48, height, 0.30)
			)
	# Recessed crown, mechanical penthouse and a roof parapet.
	_architectural_shell(
		label + "_Crown_Setback",
		p + Vector3(0, podium_height + height, 0),
		width * 0.76,
		depth * 0.76,
		3.0,
		roof_mat
	)
	_architectural_shell(
		label + "_Mechanical_Penthouse",
		p + Vector3(0, podium_height + height + 3.0, 0),
		width * 0.38,
		depth * 0.38,
		4.5,
		concrete
	)
	# Vertical aluminium fins and two recessed balcony bands break up the flat tower silhouette.
	var fin_mat := _mat(Color(0.34, 0.39, 0.41), 0.62, 0.32)
	for side_sign in [-1.0, 1.0]:
		for fin_index in range(3):
			var fx := p.x + (float(fin_index) - 1.0) * width * 0.31
			_append_quad_surface(
				facade_fins,
				Vector3(fx - 0.12, p.y + podium_height, p.z + side_sign * (depth * 0.5 + 0.12)),
				Vector3(fx + 0.12, p.y + podium_height, p.z + side_sign * (depth * 0.5 + 0.12)),
				Vector3(
					fx + 0.12, p.y + podium_height + height, p.z + side_sign * (depth * 0.5 + 0.12)
				),
				Vector3(
					fx - 0.12, p.y + podium_height + height, p.z + side_sign * (depth * 0.5 + 0.12)
				)
			)
	for balcony_floor in [2, max(2, floors - 2)]:
		var balcony_y := p.y + podium_height + float(balcony_floor) * 3.6
		_append_district_box(
			balcony_details,
			Vector3(p.x, balcony_y, p.z - depth * 0.5 - 0.72),
			Vector3(width * 0.72, 1.25, 0.12)
		)
		_append_quad_surface(
			window_glass,
			Vector3(p.x - width * 0.36, balcony_y, p.z - depth * 0.5 - 1.30),
			Vector3(p.x + width * 0.36, balcony_y, p.z - depth * 0.5 - 1.30),
			Vector3(p.x + width * 0.36, balcony_y + 1.05, p.z - depth * 0.5 - 1.30),
			Vector3(p.x - width * 0.36, balcony_y + 1.05, p.z - depth * 0.5 - 1.30)
		)
	# Rooftop service equipment is grouped tightly behind the parapet.
	for unit in range(2):
		_append_district_box(
			rooftop_details,
			p + Vector3((float(unit) - 0.5) * width * 0.22, podium_height + height + 3.15, 0),
			Vector3(width * 0.14, 1.15, depth * 0.16)
		)
	for side in [-1.0, 1.0]:
		_append_district_box(
			rooftop_details,
			p + Vector3(0, podium_height + height + 0.2, side * depth * 0.38),
			Vector3(width * 0.8, 0.35, 0.12)
		)
	_add_batched_surfaces(
		label + "_Batched_Facade_Details",
		[
			window_glass,
			window_frame,
			spandrels,
			corner_details,
			facade_fins,
			balcony_details,
			rooftop_details
		],
		[glass, roof_mat, spandrel_mat, corner_mat, fin_mat, concrete, fin_mat]
	)
	_add_cylinder_collision(
		label + "_Collision",
		p + Vector3(0, (podium_height + height) * 0.5, 0),
		maxf(width, depth) * 0.48,
		podium_height + height
	)


func _build_residential_districts() -> void:
	var index := 0
	for x in [-490.0, -350.0, -210.0, 210.0, 350.0, 490.0]:
		for z in [-490.0, -350.0, -210.0, 210.0, 350.0, 490.0]:
			if absf(x) < 300.0 and absf(z) < 300.0:
				continue
			_build_house("Residential_Villa_%03d" % index, Vector3(x, 0, z), index)
			index += 1


func _build_house(label: String, p: Vector3, variant: int) -> void:
	var width := 13.0 + float(variant % 3) * 2.2
	var depth := 12.0 + float((variant + 1) % 3) * 1.8
	var height := 6.8 + float(variant % 3) * 0.65
	var wall: Material = warm_wall if variant % 2 == 0 else dark_wall
	var trim := _mat(Color(0.82, 0.76, 0.63), 0.0, 0.72)
	var frame_mat := roof_mat
	var window_glass := SurfaceTool.new()
	var window_frames := SurfaceTool.new()
	var window_trim := SurfaceTool.new()
	var stone_details := SurfaceTool.new()
	var door_details := SurfaceTool.new()
	for surface in [window_glass, window_frames, window_trim, stone_details, door_details]:
		surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	_architectural_shell(label + "_Masonry_Facade", p, width, depth, height, wall)
	# Distinct sloped roof planes form a real pitched roof silhouette.
	var ridge_y := p.y + height + 3.2
	var ridge_z := p.z
	var roof_x := width * 0.58
	var eave_y := p.y + height + 0.35
	_quad_mesh(
		label + "_Roof_Front_Slope",
		Vector3(p.x - width * 0.58, eave_y, p.z - depth * 0.58),
		Vector3(p.x + width * 0.58, eave_y, p.z - depth * 0.58),
		Vector3(p.x + width * 0.05, ridge_y, ridge_z),
		Vector3(p.x - width * 0.05, ridge_y, ridge_z),
		roof_mat
	)
	_quad_mesh(
		label + "_Roof_Back_Slope",
		Vector3(p.x + width * 0.58, eave_y, p.z + depth * 0.58),
		Vector3(p.x - width * 0.58, eave_y, p.z + depth * 0.58),
		Vector3(p.x - width * 0.05, ridge_y, ridge_z),
		Vector3(p.x + width * 0.05, ridge_y, ridge_z),
		roof_mat
	)
	# Front and rear gable infill, stone plinth, fascia and entrance porch.
	_quad_mesh(
		label + "_Front_Gable",
		Vector3(p.x - width * 0.5, p.y + height, p.z - depth * 0.5),
		Vector3(p.x + width * 0.5, p.y + height, p.z - depth * 0.5),
		Vector3(p.x, p.y + height + 3.0, p.z - depth * 0.5),
		Vector3(p.x - width * 0.5, p.y + height, p.z - depth * 0.5),
		wall
	)
	_architectural_shell(label + "_Stone_Plinth", p, width + 0.55, depth + 0.55, 0.55, concrete)
	for floor_y in [2.6, 4.9]:
		for bay in [-1.0, 0.0, 1.0]:
			var wx: float = p.x + bay * width * 0.27
			var wy: float = p.y + floor_y
			var wz := p.z - depth * 0.5 - 0.04
			var center := Vector3(wx, wy, wz)
			_append_facade_window_surfaces(
				window_glass, window_frames, center, Vector3.RIGHT, Vector3.UP, 1.65, 1.45
			)
			# Deep stone reveals, projecting sills and four-sided window surrounds.
			var left := wx - 0.96
			var right := wx + 0.96
			var bottom := wy - 0.88
			var top := wy + 0.88
			_append_quad_surface(
				window_trim,
				Vector3(left, bottom, wz - 0.035),
				Vector3(left + 0.13, bottom, wz - 0.035),
				Vector3(left + 0.13, top, wz - 0.035),
				Vector3(left, top, wz - 0.035)
			)
			_append_quad_surface(
				window_trim,
				Vector3(right - 0.13, bottom, wz - 0.035),
				Vector3(right, bottom, wz - 0.035),
				Vector3(right, top, wz - 0.035),
				Vector3(right - 0.13, top, wz - 0.035)
			)
			_append_quad_surface(
				window_trim,
				Vector3(left, top - 0.13, wz - 0.045),
				Vector3(right, top - 0.13, wz - 0.045),
				Vector3(right, top, wz - 0.045),
				Vector3(left, top, wz - 0.045)
			)
			_append_quad_surface(
				stone_details,
				Vector3(left - 0.12, bottom - 0.12, wz - 0.22),
				Vector3(right + 0.12, bottom - 0.12, wz - 0.22),
				Vector3(right + 0.12, bottom, wz - 0.22),
				Vector3(left - 0.12, bottom, wz - 0.22)
			)
	for side in [-1.0, 1.0]:
		for bay in [-1.0, 1.0]:
			var side_center := Vector3(
				p.x + side * (width * 0.5 + 0.04), p.y + 3.5, p.z + bay * depth * 0.24
			)
			_append_facade_window_surfaces(
				window_glass, window_frames, side_center, Vector3.FORWARD, Vector3.UP, 1.5, 1.6
			)
	# Continuous masonry string courses and corner pilasters break up broad wall surfaces.
	for course_y in [0.72, 6.05]:
		_append_quad_surface(
			window_trim,
			Vector3(p.x - width * 0.5, p.y + course_y, p.z - depth * 0.5 - 0.065),
			Vector3(p.x + width * 0.5, p.y + course_y, p.z - depth * 0.5 - 0.065),
			Vector3(p.x + width * 0.5, p.y + course_y + 0.16, p.z - depth * 0.5 - 0.065),
			Vector3(p.x - width * 0.5, p.y + course_y + 0.16, p.z - depth * 0.5 - 0.065)
		)
	for corner_x in [-1.0, 1.0]:
		for corner_z in [-1.0, 1.0]:
			_architectural_shell(
				label + "_Corner_Stone_Pilaster",
				(
					p
					+ Vector3(
						corner_x * (width * 0.5 - 0.16),
						height * 0.5,
						corner_z * (depth * 0.5 - 0.12)
					)
				),
				0.32,
				0.28,
				height,
				trim
			)
	# Roof fascia and fine raised battens add scale to both pitched roof planes.
	for tile_row in range(1, 9):
		var t := float(tile_row) / 9.0
		var tile_y := eave_y + (ridge_y - eave_y) * t
		var front_z := p.z - depth * 0.58 + (depth * 0.58 - depth * 0.05) * t
		var back_z := p.z + depth * 0.58 - (depth * 0.58 - depth * 0.05) * t
		_append_quad_surface(
			door_details,
			Vector3(p.x - width * 0.56, tile_y, front_z),
			Vector3(p.x + width * 0.56, tile_y, front_z),
			Vector3(p.x + width * 0.56, tile_y + 0.07, front_z),
			Vector3(p.x - width * 0.56, tile_y + 0.07, front_z)
		)
		_append_quad_surface(
			door_details,
			Vector3(p.x - width * 0.56, tile_y, back_z),
			Vector3(p.x + width * 0.56, tile_y, back_z),
			Vector3(p.x + width * 0.56, tile_y + 0.07, back_z),
			Vector3(p.x - width * 0.56, tile_y + 0.07, back_z)
		)
	_append_quad_surface(
		window_trim,
		Vector3(p.x - width * 0.60, eave_y - 0.12, p.z - depth * 0.60),
		Vector3(p.x + width * 0.60, eave_y - 0.12, p.z - depth * 0.60),
		Vector3(p.x + width * 0.60, eave_y + 0.12, p.z - depth * 0.60),
		Vector3(p.x - width * 0.60, eave_y + 0.12, p.z - depth * 0.60)
	)
	# A recessed side bay and dormer create a non-identical residential silhouette.
	_architectural_shell(
		label + "_Side_Bay_Window_Base",
		p + Vector3(width * 0.5 + 0.42, 3.0, 0.0),
		0.9,
		3.8,
		2.5,
		trim
	)
	_append_quad_surface(
		window_glass,
		Vector3(p.x + width * 0.5 + 0.90, 2.25, p.z - 1.55),
		Vector3(p.x + width * 0.5 + 0.90, 2.25, p.z + 1.55),
		Vector3(p.x + width * 0.5 + 0.90, 4.0, p.z + 1.55),
		Vector3(p.x + width * 0.5 + 0.90, 4.0, p.z - 1.55)
	)
	_append_quad_surface(
		door_details,
		Vector3(p.x - 0.62, p.y, p.z - depth * 0.5 - 0.07),
		Vector3(p.x + 0.62, p.y, p.z - depth * 0.5 - 0.07),
		Vector3(p.x + 0.62, p.y + 2.5, p.z - depth * 0.5 - 0.07),
		Vector3(p.x - 0.62, p.y + 2.5, p.z - depth * 0.5 - 0.07)
	)
	# Recessed door panels, a stone surround and a small metal handle give the entrance depth.
	_append_quad_surface(
		door_details,
		Vector3(p.x - 0.43, p.y + 1.28, p.z - depth * 0.5 - 0.095),
		Vector3(p.x + 0.43, p.y + 1.28, p.z - depth * 0.5 - 0.095),
		Vector3(p.x + 0.43, p.y + 2.25, p.z - depth * 0.5 - 0.095),
		Vector3(p.x - 0.43, p.y + 2.25, p.z - depth * 0.5 - 0.095)
	)
	_append_quad_surface(
		door_details,
		Vector3(p.x - 0.43, p.y + 0.18, p.z - depth * 0.5 - 0.095),
		Vector3(p.x + 0.43, p.y + 0.18, p.z - depth * 0.5 - 0.095),
		Vector3(p.x + 0.43, p.y + 1.08, p.z - depth * 0.5 - 0.095),
		Vector3(p.x - 0.43, p.y + 1.08, p.z - depth * 0.5 - 0.095)
	)
	_cylinder(
		label + "_Door_Handle",
		0.055,
		0.055,
		0.12,
		Vector3(p.x + 0.43, p.y + 1.22, p.z - depth * 0.5 - 0.14),
		frame_mat,
		10
	)
	for side in [-1.0, 1.0]:
		_cylinder(
			label + "_Porch_Column",
			0.16,
			0.14,
			3.0,
			Vector3(p.x + side * 1.6, p.y + 1.5, p.z - depth * 0.5 - 1.0),
			trim,
			12
		)
		_architectural_shell(
			label + "_Entrance_Lamp_Housing",
			Vector3(p.x + side * 1.12, p.y + 2.05, p.z - depth * 0.5 - 0.18),
			0.22,
			0.18,
			0.34,
			frame_mat
		)
		_sphere(
			label + "_Entrance_Lamp_Glass",
			0.12,
			Vector3(p.x + side * 1.12, p.y + 2.08, p.z - depth * 0.5 - 0.285),
			glass,
			Vector3(0.72, 1.0, 0.55)
		)
	# Entrance canopy, stone doorstep and layered approach steps.
	_plane(
		label + "_Entrance_Canopy",
		Vector2(4.6, 2.0),
		Vector3(p.x, p.y + 3.05, p.z - depth * 0.5 - 1.0),
		roof_mat
	)
	_plane(
		label + "_Stone_Doorstep",
		Vector2(2.5, 1.0),
		Vector3(p.x, p.y + 0.08, p.z - depth * 0.5 - 0.55),
		trim
	)
	for step_index in range(3):
		var step_depth := 0.42
		var step_y := p.y + 0.11 + float(step_index) * 0.16
		_architectural_shell(
			label + "_Entry_Stone_Step_%d" % step_index,
			Vector3(p.x, step_y, p.z - depth * 0.5 - 0.95 - float(step_index) * 0.36),
			2.65,
			step_depth,
			0.16,
			concrete
		)
	_cylinder(
		label + "_Rainwater_Downpipe",
		0.10,
		0.10,
		height + 0.25,
		Vector3(p.x + width * 0.48, p.y + height * 0.5, p.z - depth * 0.48),
		frame_mat,
		8
	)
	# A subset of homes receives a balcony and rooftop water tank to keep the skyline varied.
	if variant % 4 == 0:
		var balcony_y := p.y + 4.15
		_plane(
			label + "_Front_Balcony_Slab",
			Vector2(4.8, 1.25),
			Vector3(p.x, p.y + 3.85, p.z - depth * 0.5 - 0.72),
			concrete
		)
		_quad_mesh(
			label + "_Front_Balcony_Railing",
			Vector3(p.x - 2.35, balcony_y, p.z - depth * 0.5 - 1.30),
			Vector3(p.x + 2.35, balcony_y, p.z - depth * 0.5 - 1.30),
			Vector3(p.x + 2.35, balcony_y + 0.92, p.z - depth * 0.5 - 1.30),
			Vector3(p.x - 2.35, balcony_y + 0.92, p.z - depth * 0.5 - 1.30),
			glass
		)
		for baluster_index in range(9):
			var bx := p.x - 2.15 + float(baluster_index) * 0.5375
			_cylinder(
				label + "_Balcony_Metal_Baluster",
				0.035,
				0.035,
				0.92,
				Vector3(bx, balcony_y + 0.46, p.z - depth * 0.5 - 1.34),
				frame_mat,
				6
			)
		_plane(
			label + "_Balcony_Handrail",
			Vector2(4.9, 0.16),
			Vector3(p.x, balcony_y + 0.96, p.z - depth * 0.5 - 1.34),
			trim
		)
	if variant % 7 == 0:
		_cylinder(
			label + "_Roof_Water_Tank",
			0.78,
			0.78,
			1.55,
			Vector3(p.x + width * 0.27, ridge_y + 0.9, p.z + depth * 0.18),
			concrete,
			16
		)
	_add_batched_surfaces(
		label + "_Batched_Facade_Details",
		[window_glass, window_frames, window_trim, stone_details, door_details],
		[glass, frame_mat, trim, concrete, frame_mat]
	)
	_add_cylinder_collision(
		label + "_Collision",
		p + Vector3(0, height * 0.5, 0),
		maxf(width, depth) * 0.46,
		height + 0.5
	)


func _house_detail_quad(
	label: String, a: Vector3, b: Vector3, c: Vector3, d: Vector3, material: Material
) -> void:
	_quad_mesh(label, a, b, c, d, material)


func _build_commercial_strip() -> void:
	for i in range(8):
		var x := -490.0 + float(i) * 140.0
		_build_tower(
			"Commercial_Mixed_Use_%02d" % i,
			Vector3(x, 0, 0),
			10.0,
			13.0 + float(i % 3) * 3.0,
			i + 1
		)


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
	_tree_positions.append(p)
	_tree_scales.append(scale_factor)


func _flush_tree_instances() -> void:
	if _tree_positions.is_empty():
		return
	var trunk_mesh := CylinderMesh.new()
	trunk_mesh.bottom_radius = 0.32
	trunk_mesh.top_radius = 0.22
	trunk_mesh.height = 4.8
	trunk_mesh.radial_segments = 18 if detail_tier >= 3 else 12
	var branch_mesh := CylinderMesh.new()
	branch_mesh.bottom_radius = 0.16
	branch_mesh.top_radius = 0.045
	branch_mesh.height = 1.0
	branch_mesh.radial_segments = 10 if detail_tier >= 3 else 7
	var trunk_transforms: Array[Transform3D] = []
	var branch_transforms: Array[Transform3D] = []
	var foliage_transforms: Array = [[], [], [], []]
	for tree_index in range(_tree_positions.size()):
		var p := _tree_positions[tree_index]
		var scale_factor := _tree_scales[tree_index]
		var seed := int(absf(p.x * 13.0 + p.z * 7.0))
		trunk_transforms.append(
			Transform3D(
				Basis().scaled(Vector3.ONE * scale_factor), p + Vector3(0, 2.4 * scale_factor, 0)
			)
		)
		for branch_index in range(5):
			var angle := float((seed + branch_index * 137) % 360) * PI / 180.0
			var branch_length := (1.35 + float(branch_index % 3) * 0.22) * scale_factor
			var branch_direction := (
				Vector3(cos(angle) * 0.78, 0.48 + float(branch_index % 2) * 0.12, sin(angle) * 0.78)
				. normalized()
			)
			var branch_basis := Basis(Quaternion(Vector3.UP, branch_direction))
			branch_basis = branch_basis.scaled(
				Vector3(0.82 * scale_factor, branch_length, 0.82 * scale_factor)
			)
			var branch_origin := (
				p + Vector3(0, (2.35 + float(branch_index % 2) * 0.55) * scale_factor, 0)
			)
			branch_transforms.append(
				Transform3D(branch_basis, branch_origin + branch_direction * branch_length * 0.5)
			)
		for tier in range(3):
			var radius := (2.0 - float(tier) * 0.32) * scale_factor
			var y := (4.0 + float(tier) * 1.05) * scale_factor
			var angle := float((seed + tier * 127) % 360) * PI / 180.0
			var offset := Vector3(cos(angle) * 0.34, 0.0, sin(angle) * 0.34) * scale_factor
			var crown_scale := Vector3(
				1.0 + float((seed + tier) % 4) * 0.07,
				0.82 + float((seed + tier * 3) % 3) * 0.08,
				0.92 + float((seed + tier * 5) % 4) * 0.06
			)
			var material_index := (tier + seed) % foliage.size()
			var transform_scale := crown_scale * radius
			foliage_transforms[material_index].append(
				Transform3D(Basis().scaled(transform_scale), p + Vector3(0, y, 0) + offset)
			)
	var canopy_mesh := _make_tree_canopy_mesh()
	_add_multimesh_instances("Tree_Trunks", trunk_mesh, bark, trunk_transforms)
	_add_multimesh_instances("Tree_Branches", branch_mesh, bark, branch_transforms)
	for material_index in range(foliage.size()):
		var transforms: Array[Transform3D] = []
		for transform_variant in foliage_transforms[material_index]:
			var transform: Transform3D = transform_variant
			transforms.append(transform)
		_add_multimesh_instances(
			"Tree_Canopies_%d" % material_index, canopy_mesh, foliage[material_index], transforms
		)
	_tree_positions.clear()
	_tree_scales.clear()


func _make_tree_canopy_mesh() -> ArrayMesh:
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	var radial_segments := 32 if detail_tier >= 3 else 20
	var vertical_rings := 16 if detail_tier >= 3 else 10
	for ring in range(vertical_rings):
		var phi_a := PI * float(ring) / float(vertical_rings)
		var phi_b := PI * float(ring + 1) / float(vertical_rings)
		for segment in range(radial_segments):
			var theta_a := TAU * float(segment) / float(radial_segments)
			var theta_b := TAU * float(segment + 1) / float(radial_segments)
			var a := _canopy_vertex(theta_a, phi_a)
			var b := _canopy_vertex(theta_b, phi_a)
			var c := _canopy_vertex(theta_b, phi_b)
			var d := _canopy_vertex(theta_a, phi_b)
			_add_canopy_vertex(surface, a, Vector2(theta_a / TAU, phi_a / PI))
			_add_canopy_vertex(surface, b, Vector2(theta_b / TAU, phi_a / PI))
			_add_canopy_vertex(surface, c, Vector2(theta_b / TAU, phi_b / PI))
			_add_canopy_vertex(surface, a, Vector2(theta_a / TAU, phi_a / PI))
			_add_canopy_vertex(surface, c, Vector2(theta_b / TAU, phi_b / PI))
			_add_canopy_vertex(surface, d, Vector2(theta_a / TAU, phi_b / PI))
	surface.generate_normals()
	return surface.commit() as ArrayMesh


func _canopy_vertex(theta: float, phi: float) -> Vector3:
	var lobe := sin(theta * 5.0 + phi * 2.0) * 0.045
	lobe += cos(theta * 9.0 - phi * 3.0) * 0.022
	var ring_weight := sin(phi)
	var radial := ring_weight * (1.0 + lobe)
	var crown_height := cos(phi) * (1.0 + lobe * 0.42)
	return Vector3(cos(theta) * radial, crown_height, sin(theta) * radial)


func _add_canopy_vertex(surface: SurfaceTool, vertex: Vector3, uv: Vector2) -> void:
	surface.set_uv(uv)
	surface.add_vertex(vertex)


func _add_multimesh_instances(
	label: String, mesh: Mesh, material: Material, transforms: Array[Transform3D]
) -> void:
	if transforms.is_empty():
		return
	var multimesh := MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.mesh = mesh
	multimesh.instance_count = transforms.size()
	for index in range(transforms.size()):
		multimesh.set_instance_transform(index, transforms[index])
	var instance := MultiMeshInstance3D.new()
	instance.name = label
	instance.multimesh = multimesh
	instance.material_override = material
	instance.visibility_range_end = 1700.0
	instance.visibility_range_end_margin = 100.0
	instance.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_SELF
	add_child(instance)


func _batch_static_city_meshes() -> void:
	var batches: Dictionary = {}
	var batch_materials: Dictionary = {}
	var batch_positions: Dictionary = {}
	var batch_root: Node3D = self if _static_geometry_staging == null else _static_geometry_staging
	var source_instances := batch_root.find_children("*", "MeshInstance3D", true, false)
	for source_node in source_instances:
		var source := source_node as MeshInstance3D
		if not source.is_in_group("city_static_batchable") or source.mesh == null:
			continue
		var material := source.material_override
		if material == null:
			continue
		var bounds := source.mesh.get_aabb()
		var center := source.transform * bounds.get_center()
		var cell_x := floori(center.x / 500.0)
		var cell_z := floori(center.z / 500.0)
		var batch_key := "%d:%d:%d" % [cell_x, cell_z, material.get_instance_id()]
		if not batches.has(batch_key):
			var surface := SurfaceTool.new()
			surface.begin(Mesh.PRIMITIVE_TRIANGLES)
			surface.set_material(material)
			batches[batch_key] = surface
			batch_materials[batch_key] = material
			batch_positions[batch_key] = Vector3(
				float(cell_x) * 500.0 + 250.0, 0.0, float(cell_z) * 500.0 + 250.0
			)
		var batch_surface: SurfaceTool = batches[batch_key]
		var batch_origin: Vector3 = batch_positions[batch_key]
		var batch_transform := (
			Transform3D(Basis.IDENTITY, batch_origin).affine_inverse() * source.transform
		)
		for surface_index in range(source.mesh.get_surface_count()):
			batch_surface.append_from(source.mesh, surface_index, batch_transform)
		batch_root.remove_child(source)
		source.free()

	var batch_index := 0
	for batch_key in batches:
		var surface: SurfaceTool = batches[batch_key]
		surface.generate_normals()
		var mesh := surface.commit()
		if mesh.get_surface_count() == 0:
			continue
		var instance := MeshInstance3D.new()
		instance.name = "City_Static_Batch_%03d" % batch_index
		instance.mesh = mesh
		instance.material_override = batch_materials[batch_key]
		instance.position = batch_positions[batch_key]
		instance.visibility_range_end = 2100.0
		instance.visibility_range_end_margin = 160.0
		instance.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_SELF
		add_child(instance)
		batch_index += 1
	if _static_geometry_staging != null:
		for child in _static_geometry_staging.get_children():
			_static_geometry_staging.remove_child(child)
			add_child(child)
		_static_geometry_staging.free()
		_static_geometry_staging = null


func _build_dense_forest_belts() -> void:
	# Dense forest is batched with MultiMesh so the expanded world stays practical on mobile.
	var trunk_mesh := CylinderMesh.new()
	trunk_mesh.top_radius = 0.22
	trunk_mesh.bottom_radius = 0.42
	trunk_mesh.height = 8.0
	trunk_mesh.radial_segments = 16 if detail_tier >= 3 else 10
	var canopy_mesh := SphereMesh.new()
	canopy_mesh.radius = 3.8
	canopy_mesh.height = 9.0
	canopy_mesh.radial_segments = 22 if detail_tier >= 3 else 14
	canopy_mesh.rings = 12 if detail_tier >= 3 else 8
	var trunks := MultiMesh.new()
	trunks.transform_format = MultiMesh.TRANSFORM_3D
	trunks.mesh = trunk_mesh
	var crowns := MultiMesh.new()
	crowns.transform_format = MultiMesh.TRANSFORM_3D
	crowns.mesh = canopy_mesh
	var placements: Array[Vector3] = []
	for i in range(520):
		var angle := float(i) * 2.399963
		var radius := 690.0 + float((i * 83) % 1180)
		var x := cos(angle) * radius
		var z := sin(angle) * radius
		if absf(x) < 650.0 and absf(z) < 650.0:
			continue
		placements.append(Vector3(x, _terrain_height(x, z), z))
	trunks.instance_count = placements.size()
	crowns.instance_count = placements.size()
	for i in range(placements.size()):
		var p := placements[i]
		var scale_factor := 0.72 + float((i * 13) % 9) * 0.085
		var yaw := float((i * 37) % 360) * PI / 180.0
		var trunk_transform := Transform3D(
			Basis(Vector3.UP, yaw).scaled(Vector3(scale_factor, scale_factor, scale_factor)),
			p + Vector3(0, 4.0 * scale_factor, 0)
		)
		var crown_scale := Vector3(
			scale_factor * (0.86 + float((i * 7) % 5) * 0.055),
			scale_factor * (0.90 + float((i * 11) % 4) * 0.07),
			scale_factor * (0.84 + float((i * 5) % 6) * 0.06)
		)
		var crown_transform := Transform3D(
			Basis(Vector3.UP, yaw).scaled(crown_scale), p + Vector3(0, 8.6 * scale_factor, 0)
		)
		trunks.set_instance_transform(i, trunk_transform)
		crowns.set_instance_transform(i, crown_transform)
	var trunk_node := MultiMeshInstance3D.new()
	trunk_node.name = "Batched_Forest_Tree_Trunks"
	trunk_node.multimesh = trunks
	trunk_node.material_override = bark
	add_child(trunk_node)
	var crown_node := MultiMeshInstance3D.new()
	crown_node.name = "Batched_Forest_Canopy"
	crown_node.multimesh = crowns
	crown_node.material_override = foliage[1]
	add_child(crown_node)
	# Add shadowy woodland pockets and exposed boulders as landmarks.
	var rock := _mat(Color(0.17, 0.19, 0.18), 0.0, 1.0)
	for i in range(65):
		var x := -1750.0 + float((i * 193) % 3500)
		var z := -1750.0 + float((i * 277) % 3500)
		if absf(x) < 720.0 and absf(z) < 720.0:
			continue
		_sphere(
			"Forest_Boulder_%03d" % i,
			1.0,
			Vector3(x, _terrain_height(x, z) + 1.4, z),
			rock,
			Vector3(3.0 + float(i % 5), 2.0 + float(i % 4), 2.5 + float(i % 6))
		)


func _build_cinematic_jungle_biome() -> void:
	# Layered jungle biome: giant buttress trees, understory, shrubs, vines and boulder fields.
	var giant_bark := _procedural_surface_material(Color(0.105, 0.067, 0.038), 0)
	var moss := _procedural_surface_material(Color(0.075, 0.19, 0.085), 0)
	var fern_mat := _mat(Color(0.10, 0.27, 0.105), 0.0, 0.96)
	var deep_rock := _procedural_surface_material(Color(0.105, 0.13, 0.13), 0)
	var giant_trunk_mesh := CylinderMesh.new()
	giant_trunk_mesh.top_radius = 0.72
	giant_trunk_mesh.bottom_radius = 1.65
	giant_trunk_mesh.height = 22.0
	giant_trunk_mesh.radial_segments = 18 if detail_tier >= 3 else 9
	var giant_crown_mesh := SphereMesh.new()
	giant_crown_mesh.radius = 8.5
	giant_crown_mesh.height = 17.0
	giant_crown_mesh.radial_segments = 20 if detail_tier >= 3 else 12
	giant_crown_mesh.rings = 12 if detail_tier >= 3 else 8
	var shrub_mesh := SphereMesh.new()
	shrub_mesh.radius = 1.0
	shrub_mesh.height = 1.4
	shrub_mesh.radial_segments = 14 if detail_tier >= 3 else 8
	shrub_mesh.rings = 8 if detail_tier >= 3 else 5
	var giant_trunks := MultiMesh.new()
	giant_trunks.transform_format = MultiMesh.TRANSFORM_3D
	giant_trunks.mesh = giant_trunk_mesh
	var giant_crowns := MultiMesh.new()
	giant_crowns.transform_format = MultiMesh.TRANSFORM_3D
	giant_crowns.mesh = giant_crown_mesh
	var shrubs := MultiMesh.new()
	shrubs.transform_format = MultiMesh.TRANSFORM_3D
	shrubs.mesh = shrub_mesh
	var tree_points: Array[Vector3] = []
	var shrub_points: Array[Vector3] = []
	# Several broad woodland belts surround the developed city, leaving roads and districts clear.
	for i in range(760):
		var angle := float(i) * 2.399963
		var radius := 1120.0 + float((i * 71) % 850)
		var x := cos(angle) * radius
		var z := sin(angle) * radius
		if absf(x) < 900.0 and absf(z) < 900.0:
			continue
		tree_points.append(Vector3(x, _terrain_height(x, z), z))
	giant_trunks.instance_count = tree_points.size()
	giant_crowns.instance_count = tree_points.size()
	for i in range(tree_points.size()):
		var p := tree_points[i]
		var scale_factor := 0.82 + float((i * 17) % 10) * 0.105
		var yaw := float((i * 43) % 360) * PI / 180.0
		giant_trunks.set_instance_transform(
			i,
			Transform3D(
				Basis(Vector3.UP, yaw).scaled(Vector3(scale_factor, scale_factor, scale_factor)),
				p + Vector3(0, 11.0 * scale_factor, 0)
			)
		)
		giant_crowns.set_instance_transform(
			i,
			Transform3D(
				Basis(Vector3.UP, yaw).scaled(
					Vector3(scale_factor * 1.25, scale_factor, scale_factor * 1.25)
				),
				p + Vector3(0, 23.0 * scale_factor, 0)
			)
		)
	var trunk_node := MultiMeshInstance3D.new()
	trunk_node.name = "Cinematic_Jungle_Giant_Buttress_Trunks"
	trunk_node.multimesh = giant_trunks
	trunk_node.material_override = giant_bark
	add_child(trunk_node)
	var crown_node := MultiMeshInstance3D.new()
	crown_node.name = "Cinematic_Jungle_Overhead_Canopy"
	crown_node.multimesh = giant_crowns
	crown_node.material_override = foliage[0]
	add_child(crown_node)
	# Thick low vegetation fills the gaps beneath the canopy.
	for i in range(2600):
		var angle := float(i) * 2.399963
		var radius := 1040.0 + float((i * 47) % 920)
		var x := cos(angle) * radius
		var z := sin(angle) * radius
		if absf(x) < 880.0 and absf(z) < 880.0:
			continue
		shrub_points.append(Vector3(x, _terrain_height(x, z) + 0.9, z))
	shrubs.instance_count = shrub_points.size()
	for i in range(shrub_points.size()):
		var p := shrub_points[i]
		var scale_factor := 1.05 + float((i * 11) % 15) * 0.17
		var yaw := float((i * 29) % 360) * PI / 180.0
		shrubs.set_instance_transform(
			i,
			Transform3D(
				Basis(Vector3.UP, yaw).scaled(
					Vector3(scale_factor * 1.45, scale_factor, scale_factor)
				),
				p
			)
		)
	var shrub_node := MultiMeshInstance3D.new()
	shrub_node.name = "Cinematic_Jungle_Dense_Understory"
	shrub_node.multimesh = shrubs
	shrub_node.material_override = fern_mat
	add_child(shrub_node)
	# Close-up landmark trees, roots, hanging vines and mossy rock clusters.
	for i in range(44):
		var x := -1720.0 + float((i * 173) % 3440)
		var z := -1720.0 + float((i * 251) % 3440)
		if absf(x) < 1050.0 and absf(z) < 1050.0:
			continue
		var p := Vector3(x, _terrain_height(x, z), z)
		var scale_factor := 1.5 + float(i % 5) * 0.28
		_cylinder(
			"Ancient_Jungle_Giant_Trunk_%02d" % i,
			1.45 * scale_factor,
			1.05 * scale_factor,
			19.0 * scale_factor,
			p + Vector3(0, 9.5 * scale_factor, 0),
			giant_bark,
			11
		)
		for root_index in range(4):
			var a := TAU * float(root_index) / 4.0 + float(i)
			var root_start := p + Vector3(cos(a) * 0.7, 1.1, sin(a) * 0.7)
			var root_end := (
				p + Vector3(cos(a) * 5.2 * scale_factor, 0.65, sin(a) * 5.2 * scale_factor)
			)
			var root_mid := (root_start + root_end) * 0.5
			var root := _cylinder(
				"Giant_Buttress_Root",
				0.62 * scale_factor,
				0.18 * scale_factor,
				root_start.distance_to(root_end),
				root_mid,
				giant_bark,
				7
			)
			root.look_at_from_position(root.position, root_end, Vector3.UP)
		for vine_index in range(3):
			var vx := x + float(vine_index - 1) * 1.8
			var vine := _cylinder(
				"Hanging_Jungle_Vine",
				0.075,
				0.045,
				8.0 + float(vine_index % 2) * 3.0,
				Vector3(vx, 14.0 * scale_factor, z + 2.0),
				moss,
				5
			)
			vine.rotation.z = 0.18 * float(vine_index - 1)
		_sphere(
			"Mossy_Jungle_Boulder",
			1.0,
			p + Vector3(3.0, 1.1, -2.0),
			deep_rock,
			Vector3(4.0, 2.3, 3.2)
		)
		_sphere(
			"Jungle_Fern_Cluster",
			1.0,
			p + Vector3(-3.5, 0.8, 2.5),
			fern_mat,
			Vector3(3.8, 1.2, 3.0)
		)
	# More dramatic stepped cascades and pools complement the existing Angel Falls ravine.
	var cascade_water := water
	for i in range(5):
		var y := 118.0 - float(i) * 19.0
		var z := -690.0 - float(i) * 33.0
		var sheet := _plane(
			"Angel_Falls_Stepped_Cascade_%02d" % i,
			Vector2(22.0 + float(i % 2) * 8.0, 42.0),
			Vector3(850.0, y, z),
			cascade_water
		)
		sheet.rotation.x = PI * 0.5
		_plane(
			"Angel_Falls_Rock_Ledge_%02d" % i,
			Vector2(74.0, 34.0),
			Vector3(850.0, y - 2.5, z - 19.0),
			deep_rock
		)
	var final_cascade_index := 4
	_plane(
		"Jungle_Waterfall_Foam_Pool_%02d" % final_cascade_index,
		Vector2(95.0 + float(final_cascade_index) * 12.0, 54.0),
		Vector3(
			850.0,
			1.0 + float(final_cascade_index) * 0.4,
			-690.0 - float(final_cascade_index) * 33.0 - 30.0
		),
		cascade_water
	)
	# A shadowy ravine grove frames the falls with towering cliff-like rock formations.
	for i in range(16):
		var side := -1.0 if i % 2 == 0 else 1.0
		var x := 850.0 + side * (72.0 + float(i % 4) * 24.0)
		var z := -590.0 - float(i) * 27.0
		_build_rock_peak(
			"Jungle_Falls_Monolithic_Cliff_%02d" % i,
			Vector3(x, 0, z),
			48.0 + float(i % 3) * 12.0,
			125.0 + float(i % 5) * 22.0,
			deep_rock
		)


func _build_procedural_jungle_wildlife() -> void:
	# Procedural Amazon-region wildlife. All animals are built from low-poly meshes,
	# so no external animal archive or imported model is required.
	var habitats := [
		Vector3(-1450.0, 0.0, 1120.0),
		Vector3(1450.0, 0.0, 1120.0),
		Vector3(-1450.0, 0.0, -1120.0),
		Vector3(1450.0, 0.0, -1120.0),
		Vector3(-1780.0, 0.0, 250.0),
		Vector3(1780.0, 0.0, -250.0)
	]
	var species := [
		{
			"name": "Jaguar",
			"count": 4,
			"kind": 0,
			"body": Color(0.78, 0.59, 0.27),
			"accent": Color(0.12, 0.075, 0.035)
		},
		{
			"name": "Elephant",
			"count": 3,
			"kind": 8,
			"body": Color(0.42, 0.43, 0.42),
			"accent": Color(0.58, 0.57, 0.54)
		},
		{
			"name": "Lion",
			"count": 3,
			"kind": 9,
			"body": Color(0.62, 0.39, 0.16),
			"accent": Color(0.34, 0.19, 0.075)
		},
		{
			"name": "Tapir",
			"count": 4,
			"kind": 1,
			"body": Color(0.24, 0.22, 0.18),
			"accent": Color(0.82, 0.78, 0.65)
		},
		{
			"name": "Capybara",
			"count": 6,
			"kind": 2,
			"body": Color(0.48, 0.34, 0.22),
			"accent": Color(0.20, 0.14, 0.09)
		},
		{
			"name": "Howler_Monkey",
			"count": 6,
			"kind": 3,
			"body": Color(0.20, 0.13, 0.085),
			"accent": Color(0.48, 0.29, 0.16)
		},
		{
			"name": "Sloth",
			"count": 4,
			"kind": 4,
			"body": Color(0.48, 0.39, 0.25),
			"accent": Color(0.22, 0.17, 0.12)
		},
		{
			"name": "Toucan",
			"count": 6,
			"kind": 5,
			"body": Color(0.025, 0.025, 0.025),
			"accent": Color(0.98, 0.48, 0.035)
		},
		{
			"name": "Macaw",
			"count": 8,
			"kind": 6,
			"body": Color(0.78, 0.075, 0.045),
			"accent": Color(0.05, 0.30, 0.75)
		},
		{
			"name": "Caiman",
			"count": 6,
			"kind": 7,
			"body": Color(0.18, 0.27, 0.16),
			"accent": Color(0.42, 0.48, 0.25)
		}
	]
	var total := 0
	for animal_data in species:
		for instance_index in range(int(animal_data["count"])):
			var habitat_index := (total + instance_index) % habitats.size()
			var habitat: Vector3 = habitats[habitat_index]
			var angle := float(total * 7 + instance_index * 13) * 2.399963
			var radius := 18.0 + float((total * 11 + instance_index * 17) % 68)
			var x := habitat.x + cos(angle) * radius
			var z := habitat.z + sin(angle) * radius
			var animal_root := Node3D.new()
			animal_root.name = (
				"Amazon_Wildlife_" + str(animal_data["name"]) + "_%02d" % instance_index
			)
			animal_root.position = Vector3(x, _terrain_height(x, z), z)
			animal_root.rotation.y = angle
			var controller := load("res://scripts/world/jungle_animal_controller.gd") as Script
			animal_root.set_script(controller)
			animal_root.set("animal_kind", int(animal_data["kind"]))
			animal_root.set("movement_speed", _wildlife_speed(int(animal_data["kind"])))
			animal_root.set("wander_radius", 24.0 if int(animal_data["kind"]) == 4 else 48.0)
			animal_root.set(
				"vertical_bob",
				0.12 if int(animal_data["kind"]) == 5 or int(animal_data["kind"]) == 6 else 0.025
			)
			add_child(animal_root)
			_make_procedural_animal(
				animal_root, int(animal_data["kind"]), animal_data["body"], animal_data["accent"]
			)
		total += int(animal_data["count"])


func _wildlife_speed(kind: int) -> float:
	match kind:
		0:
			return 1.15
		1:
			return 0.75
		2:
			return 0.55
		3:
			return 1.35
		4:
			return 0.08
		5, 6:
			return 0.45
		7:
			return 0.28
		_:
			return 0.6


func _animal_part_sphere(
	parent: Node3D, label: String, radius: float, p: Vector3, material: Material, scale: Vector3
) -> MeshInstance3D:
	var mesh := SphereMesh.new()
	mesh.radius = radius
	mesh.height = radius * 2.0
	mesh.radial_segments = 12
	mesh.rings = 7
	var node := MeshInstance3D.new()
	node.name = label
	node.mesh = mesh
	node.material_override = material
	node.position = p
	node.scale = scale
	parent.add_child(node)
	return node


func _animal_part_cylinder(
	parent: Node3D,
	label: String,
	radius: float,
	height: float,
	p: Vector3,
	material: Material,
	rotation: Vector3 = Vector3.ZERO
) -> MeshInstance3D:
	var mesh := CylinderMesh.new()
	mesh.top_radius = radius * 0.78
	mesh.bottom_radius = radius
	mesh.height = height
	mesh.radial_segments = 8
	var node := MeshInstance3D.new()
	node.name = label
	node.mesh = mesh
	node.material_override = material
	node.position = p
	node.rotation = rotation
	parent.add_child(node)
	return node


func _make_procedural_animal(
	root: Node3D, kind: int, body_color: Color, accent_color: Color
) -> void:
	var body_mat := _mat(body_color, 0.0, 0.92)
	var accent_mat := _mat(accent_color, 0.0, 0.9)
	var dark_mat := _mat(Color(0.035, 0.03, 0.025), 0.0, 0.88)
	var eye_mat := _mat(Color(0.95, 0.72, 0.22), 0.0, 0.35)
	var beak_mat := _mat(Color(0.96, 0.36, 0.035), 0.0, 0.58)
	if kind == 5 or kind == 6:
		_animal_part_sphere(
			root, "Bird_Body", 0.78, Vector3(0, 1.25, 0), body_mat, Vector3(0.72, 1.0, 1.0)
		)
		_animal_part_sphere(root, "Bird_Head", 0.42, Vector3(0, 2.12, -0.12), body_mat, Vector3.ONE)
		_animal_part_sphere(
			root,
			"Bird_Wing_Left",
			0.48,
			Vector3(-0.52, 1.45, 0.05),
			accent_mat,
			Vector3(0.28, 1.0, 0.72)
		)
		_animal_part_sphere(
			root,
			"Bird_Wing_Right",
			0.48,
			Vector3(0.52, 1.45, 0.05),
			accent_mat,
			Vector3(0.28, 1.0, 0.72)
		)
		_animal_part_sphere(
			root, "Bird_Tail", 0.48, Vector3(0, 0.98, 0.78), accent_mat, Vector3(0.22, 0.45, 1.5)
		)
		_animal_part_sphere(
			root, "Bird_Beak", 0.24, Vector3(0, 2.02, -0.52), beak_mat, Vector3(0.75, 0.55, 1.5)
		)
		for side in [-1.0, 1.0]:
			_animal_part_sphere(
				root, "Bird_Eye", 0.075, Vector3(side * 0.29, 2.22, -0.39), eye_mat, Vector3.ONE
			)
			_animal_part_cylinder(
				root, "Bird_Leg", 0.075, 0.48, Vector3(side * 0.22, 0.42, 0), dark_mat, Vector3.ZERO
			)
		return
	if kind == 7:
		_animal_part_sphere(
			root, "Caiman_Long_Body", 0.68, Vector3(0, 0.72, 0), body_mat, Vector3(0.75, 0.72, 2.0)
		)
		_animal_part_sphere(
			root, "Caiman_Head", 0.43, Vector3(0, 0.72, -1.35), body_mat, Vector3(0.85, 0.58, 1.35)
		)
		_animal_part_sphere(
			root, "Caiman_Snout", 0.25, Vector3(0, 0.57, -1.9), accent_mat, Vector3(0.8, 0.45, 1.45)
		)
		_animal_part_sphere(
			root, "Caiman_Tail", 0.28, Vector3(0, 0.65, 1.85), body_mat, Vector3(0.7, 0.7, 2.0)
		)
		for side in [-1.0, 1.0]:
			_animal_part_sphere(
				root, "Caiman_Eye", 0.10, Vector3(side * 0.31, 1.04, -1.42), eye_mat, Vector3.ONE
			)
			for ridge in range(5):
				_animal_part_sphere(
					root,
					"Caiman_Back_Scale",
					0.12,
					Vector3(side * 0.25, 1.28, -0.75 + float(ridge) * 0.38),
					accent_mat,
					Vector3(0.8, 0.55, 1.0)
				)
		return
	var is_sloth := kind == 4
	var body_y := 1.15 if is_sloth else 1.0
	_animal_part_sphere(
		root,
		"Animal_Body",
		0.82,
		Vector3(0, body_y, 0),
		body_mat,
		Vector3(0.88, 0.9, 1.42 if kind == 0 else 1.15)
	)
	_animal_part_sphere(
		root,
		"Animal_Chest",
		0.48,
		Vector3(0, body_y + 0.05, -0.72),
		accent_mat,
		Vector3(0.95, 1.0, 0.72)
	)
	_animal_part_sphere(
		root,
		"Animal_Head",
		0.48,
		Vector3(0, body_y + 0.36, -1.12),
		body_mat,
		Vector3(0.9, 0.95, 0.92)
	)
	for side in [-1.0, 1.0]:
		_animal_part_sphere(
			root,
			"Animal_Eye",
			0.085,
			Vector3(side * 0.29, body_y + 0.48, -1.48),
			eye_mat,
			Vector3.ONE
		)
		if kind == 0 or kind == 3:
			_animal_part_sphere(
				root,
				"Animal_Ear",
				0.20,
				Vector3(side * 0.38, body_y + 0.73, -1.04),
				accent_mat,
				Vector3(0.75, 1.0, 0.5)
			)
		for leg in range(2):
			var z_leg := -0.68 if leg == 0 else 0.68
			var leg_x: float = side * (0.47 if kind != 2 else 0.38)
			var leg_length := 0.78 if not is_sloth else 0.96
			_animal_part_cylinder(
				root,
				"Animal_Leg",
				0.16,
				leg_length,
				Vector3(leg_x, 0.48, z_leg),
				body_mat,
				Vector3(0, 0, side * 0.10)
			)
	if kind == 0:
		_animal_part_sphere(
			root, "Jaguar_Tail", 0.14, Vector3(0, 0.95, 1.45), body_mat, Vector3(0.8, 0.8, 2.4)
		)
		for spot in range(18):
			var sx := float((spot * 7) % 7 - 3) * 0.17
			var sz := -0.78 + float(spot % 6) * 0.30
			_animal_part_sphere(
				root,
				"Jaguar_Rosette",
				0.075,
				Vector3(sx, 1.55, sz),
				accent_mat,
				Vector3(1.0, 0.65, 1.0)
			)
	elif kind == 1:
		_animal_part_sphere(
			root,
			"Tapir_Short_Trunk",
			0.20,
			Vector3(0, 1.18, -1.58),
			body_mat,
			Vector3(0.8, 0.8, 1.55)
		)
		_animal_part_sphere(
			root, "Tapir_Saddle", 0.68, Vector3(0, 1.62, 0.22), accent_mat, Vector3(1.0, 0.36, 0.85)
		)
	elif kind == 2:
		_animal_part_sphere(
			root,
			"Capybara_Muzzle",
			0.24,
			Vector3(0, 1.12, -1.50),
			accent_mat,
			Vector3(1.1, 0.7, 1.0)
		)
	elif kind == 3:
		_animal_part_sphere(
			root, "Monkey_Tail", 0.12, Vector3(0, 1.35, 1.25), body_mat, Vector3(0.7, 0.7, 2.4)
		)
		_animal_part_sphere(
			root, "Monkey_Face", 0.26, Vector3(0, 1.38, -1.48), accent_mat, Vector3(1.0, 1.0, 0.55)
		)
	elif kind == 8:
		_animal_part_sphere(
			root,
			"Elephant_Ear_Left",
			0.58,
			Vector3(-0.62, 1.48, -1.02),
			accent_mat,
			Vector3(0.35, 1.35, 1.05)
		)
		_animal_part_sphere(
			root,
			"Elephant_Ear_Right",
			0.58,
			Vector3(0.62, 1.48, -1.02),
			accent_mat,
			Vector3(0.35, 1.35, 1.05)
		)
		_animal_part_sphere(
			root, "Elephant_Trunk", 0.24, Vector3(0, 0.78, -1.82), body_mat, Vector3(0.8, 1.9, 0.85)
		)
		_animal_part_sphere(
			root,
			"Elephant_Tusk_Left",
			0.10,
			Vector3(-0.24, 0.98, -1.62),
			eye_mat,
			Vector3(0.7, 0.7, 2.2)
		)
		_animal_part_sphere(
			root,
			"Elephant_Tusk_Right",
			0.10,
			Vector3(0.24, 0.98, -1.62),
			eye_mat,
			Vector3(0.7, 0.7, 2.2)
		)
	elif kind == 9:
		_animal_part_sphere(
			root, "Lion_Mane", 0.66, Vector3(0, 1.42, -1.0), accent_mat, Vector3(1.12, 1.15, 0.82)
		)
		_animal_part_sphere(
			root, "Lion_Face", 0.34, Vector3(0, 1.48, -1.48), body_mat, Vector3(0.9, 0.9, 0.75)
		)
		_animal_part_sphere(
			root, "Lion_Tail_Tuft", 0.18, Vector3(0, 1.02, 1.88), accent_mat, Vector3(1.0, 1.0, 1.4)
		)
	elif kind == 4:
		_animal_part_sphere(
			root,
			"Sloth_Face_Mask",
			0.27,
			Vector3(0, 1.58, -1.48),
			accent_mat,
			Vector3(0.9, 0.8, 0.55)
		)
		for side in [-1.0, 1.0]:
			_animal_part_cylinder(
				root,
				"Sloth_Long_Claw",
				0.055,
				0.42,
				Vector3(side * 0.35, 1.0, -1.78),
				dark_mat,
				Vector3(0.15, 0, side * 0.25)
			)


func _build_mountain_range() -> void:
	var rock := _procedural_surface_material(Color(0.22, 0.24, 0.24), 3)
	var rock_light := _procedural_surface_material(Color(0.34, 0.34, 0.31), 3)
	var shadow_rock := _procedural_surface_material(Color(0.105, 0.12, 0.12), 3)
	var snow := _procedural_surface_material(Color(0.68, 0.72, 0.71), 3)
	# Jagged faceted ridgelines replace the soft sphere-hill silhouette.
	for i in range(42):
		var x := -1900.0 + float(i) * 92.0
		var z := -1580.0 - float((i * 47) % 420)
		var height := 170.0 + float((i * 29) % 8) * 34.0
		var width := 105.0 + float((i * 17) % 5) * 18.0
		_build_rock_peak(
			"North_Ridge_Peak_%02d" % i,
			Vector3(x, 0, z),
			width,
			height,
			rock if i % 2 == 0 else rock_light
		)
	for i in range(18):
		var x := 1100.0 + float((i * 73) % 650)
		var z := -1500.0 + float(i) * 78.0
		var height := 190.0 + float((i * 31) % 6) * 38.0
		_build_rock_peak(
			"Eastern_Cliff_Peak_%02d" % i,
			Vector3(x, 0, z),
			130.0,
			height,
			shadow_rock if i % 2 == 0 else rock
		)
	# Snowless, dark cliff faces and sparse pale high ridges create a mysterious silhouette.
	for i in range(0, 42, 5):
		var x := -1900.0 + float(i) * 92.0
		var z := -1580.0 - float((i * 47) % 420)
		_build_rock_peak("Pale_High_Ridge_%02d" % i, Vector3(x, 0, z), 42.0, 36.0, snow)
	# Deep ravine and a multi-step waterfall landmark.
	for i in range(12):
		var x := 920.0 + float(i % 3) * 24.0
		var z := -680.0 - float(i) * 58.0
		_build_rock_peak(
			"Angel_Falls_Ravine_Wall_%02d" % i, Vector3(x, 0, z), 54.0, 105.0, shadow_rock
		)
	var fall := _plane("Angel_Falls_Cascade", Vector2(32, 128), Vector3(850, 64, -700), water)
	fall.rotation.x = PI * 0.5
	_plane("Angel_Falls_Upper_Pool", Vector2(115, 82), Vector3(850, 4, -650), water)
	_plane("Angel_Falls_Plunging_Pool", Vector2(230, 175), Vector3(850, 1, -790), water)
	_plane("Waterfall_Mist_Basin", Vector2(260, 110), Vector3(850, 0.15, -860), water)


func _build_royal_ruin_castle() -> void:
	# Ancient Maharaja-era stone fortress on a remote northern summit.
	var stone := _procedural_surface_material(Color(0.34, 0.32, 0.28), 3)
	var weathered := _procedural_surface_material(Color(0.22, 0.23, 0.22), 3)
	var pale_stone := _procedural_surface_material(Color(0.48, 0.43, 0.35), 3)
	var deep_opening := _mat(Color(0.025, 0.032, 0.034), 0.0, 1.0)
	var fx := -80.0
	var fz := -1640.0
	var summit := 228.0
	for i in range(9):
		var angle := TAU * float(i) / 9.0
		var radius := 210.0 + float(i % 3) * 24.0
		var h := 235.0 + float((i * 19) % 5) * 26.0
		_build_rock_peak(
			"Fortress_Summit_Crag_%02d" % i,
			Vector3(fx + cos(angle) * radius, 0, fz + sin(angle) * radius),
			95.0 + float(i % 3) * 15.0,
			h,
			weathered
		)
	_plane(
		"Fortress_Rocky_Summit_Court", Vector2(230, 190), Vector3(fx, summit - 1.8, fz), weathered
	)
	var summit_body := StaticBody3D.new()
	summit_body.name = "Fortress_Summit_Walkable_Collision"
	var summit_shape := CollisionShape3D.new()
	var summit_box := BoxShape3D.new()
	summit_box.size = Vector3(230, 3, 190)
	summit_shape.shape = summit_box
	summit_body.position = Vector3(fx, summit - 1.8, fz)
	summit_body.add_child(summit_shape)
	add_child(summit_body)
	var half_w := 82.0
	var half_d := 62.0
	var wall_y := summit
	var wall_h := 19.0
	_quad_mesh(
		"Fortress_West_Curtain_Wall",
		Vector3(fx - half_w, wall_y, fz - half_d),
		Vector3(fx - half_w, wall_y, fz + half_d),
		Vector3(fx - half_w, wall_y + wall_h, fz + half_d),
		Vector3(fx - half_w, wall_y + wall_h, fz - half_d),
		stone
	)
	_quad_mesh(
		"Fortress_East_Curtain_Wall",
		Vector3(fx + half_w, wall_y, fz + half_d),
		Vector3(fx + half_w, wall_y, fz - half_d),
		Vector3(fx + half_w, wall_y + wall_h, fz - half_d),
		Vector3(fx + half_w, wall_y + wall_h, fz + half_d),
		stone
	)
	_quad_mesh(
		"Fortress_North_Curtain_Wall",
		Vector3(fx - half_w, wall_y, fz - half_d),
		Vector3(fx + half_w, wall_y, fz - half_d),
		Vector3(fx + half_w, wall_y + wall_h, fz - half_d),
		Vector3(fx - half_w, wall_y + wall_h, fz - half_d),
		stone
	)
	_quad_mesh(
		"Fortress_South_Wall_Left",
		Vector3(fx - half_w, wall_y, fz + half_d),
		Vector3(fx - 25, wall_y, fz + half_d),
		Vector3(fx - 25, wall_y + wall_h, fz + half_d),
		Vector3(fx - half_w, wall_y + wall_h, fz + half_d),
		stone
	)
	_quad_mesh(
		"Fortress_South_Wall_Right",
		Vector3(fx + 25, wall_y, fz + half_d),
		Vector3(fx + half_w, wall_y, fz + half_d),
		Vector3(fx + half_w, wall_y + wall_h, fz + half_d),
		Vector3(fx + 25, wall_y + wall_h, fz + half_d),
		stone
	)
	for i in range(4):
		var sx := -half_w if i % 2 == 0 else half_w
		var sz := -half_d if i < 2 else half_d
		_cylinder(
			"Fortress_Round_Bastion_%d" % i,
			11.0,
			9.0,
			27.0,
			Vector3(fx + sx, summit + 13.5, fz + sz),
			weathered,
			16
		)
		_cylinder(
			"Fortress_Bastion_Inner_Ring_%d" % i,
			9.4,
			9.4,
			1.4,
			Vector3(fx + sx, summit + 27.2, fz + sz),
			pale_stone,
			16
		)
		for j in range(8):
			if (j + i) % 4 == 0:
				continue
			var a := TAU * float(j) / 8.0
			_cylinder(
				"Bastion_Broken_Merlon",
				1.1,
				0.9,
				3.2,
				Vector3(fx + sx + cos(a) * 9.4, summit + 29.2, fz + sz + sin(a) * 9.4),
				stone,
				7
			)
	_architectural_shell(
		"Fortress_Royal_Keep_Lower", Vector3(fx, summit, fz - 7), 48, 38, 24, stone
	)
	_architectural_shell(
		"Fortress_Royal_Keep_Upper_Ruin", Vector3(fx, summit + 24, fz - 7), 36, 29, 13, weathered
	)
	for bay in [-1.0, 1.0]:
		_quad_mesh(
			"Keep_Empty_Arrow_Slit",
			Vector3(fx + bay * 12 - 1.1, summit + 9, fz - 26.3),
			Vector3(fx + bay * 12 + 1.1, summit + 9, fz - 26.3),
			Vector3(fx + bay * 12 + 1.1, summit + 17, fz - 26.3),
			Vector3(fx + bay * 12 - 1.1, summit + 17, fz - 26.3),
			deep_opening
		)
	_architectural_shell(
		"Fortress_Gatehouse_Left", Vector3(fx - 20, summit, fz + 49), 13, 16, 23, stone
	)
	_architectural_shell(
		"Fortress_Gatehouse_Right", Vector3(fx + 20, summit, fz + 49), 13, 16, 23, stone
	)
	_quad_mesh(
		"Fortress_Gate_Arch_Shadow",
		Vector3(fx - 8, summit, fz + 40),
		Vector3(fx + 8, summit, fz + 40),
		Vector3(fx + 8, summit + 17, fz + 40),
		Vector3(fx - 8, summit + 17, fz + 40),
		deep_opening
	)
	for i in range(16):
		var x := fx - 12.0 + float(i) * 1.6
		var y := summit + float((i * 7) % 6) * 1.25
		_cylinder(
			"Collapsed_Wall_Stone_Block",
			1.4,
			1.1,
			2.8,
			Vector3(x, y, fz + half_d + float((i * 11) % 5)),
			weathered,
			6
		)
	for i in range(34):
		var a := float(i) * 2.399963
		var radius := 78.0 + float((i * 17) % 38)
		_sphere(
			"Fortress_Rubble_%02d" % i,
			1.0,
			Vector3(fx + cos(a) * radius, summit + 1.0 + float(i % 3), fz + sin(a) * radius),
			stone,
			Vector3(2.5 + float(i % 4), 1.4 + float(i % 3), 2.0 + float(i % 5))
		)
	# Broken stone courses, irregular battlements and carved corner details.
	for wall_side in range(4):
		for block in range(24):
			var t := float(block) / 23.0
			var y := summit + 1.2 + float(block % 3) * 0.16
			var offset := -half_w + float(block) * ((half_w * 2.0) / 23.0)
			var p := (
				Vector3(fx + offset, y, fz - half_d)
				if wall_side == 0
				else (
					Vector3(fx + offset, y, fz + half_d)
					if wall_side == 1
					else (
						Vector3(fx - half_w, y, fz + offset * 0.76)
						if wall_side == 2
						else Vector3(fx + half_w, y, fz + offset * 0.76)
					)
				)
			)
			if (block + wall_side * 3) % 7 == 0:
				continue
			_cylinder(
				"Fortress_Hand_Cut_Masonry_Course",
				1.25,
				1.05,
				2.8,
				p,
				weathered if block % 3 == 0 else stone,
				6
			)
	for i in range(18):
		var x := fx - 72.0 + float(i) * 8.4
		var h := 8.0 + float((i * 11) % 7) * 1.8
		if i % 4 != 1:
			_cylinder(
				"Fortress_Broken_Battlement_Tooth",
				1.5,
				1.25,
				h,
				Vector3(x, summit + wall_h - h * 0.5, fz - half_d - 0.3),
				pale_stone,
				6
			)
	# Ruined palace arcade and a collapsed royal hall with exposed stone ribs.
	for i in range(5):
		var x := fx - 34.0 + float(i) * 17.0
		_cylinder(
			"Royal_Hall_Stone_Pillar",
			2.1,
			1.7,
			15.0,
			Vector3(x, summit + 7.5, fz + 4.0),
			pale_stone,
			10
		)
		_cylinder(
			"Royal_Hall_Capital", 2.8, 2.3, 1.4, Vector3(x, summit + 15.0, fz + 4.0), weathered, 8
		)
	for i in range(7):
		var x := fx - 38.0 + float(i) * 12.0
		var broken_height := 5.0 + float((i * 13) % 8) * 2.0
		_cylinder(
			"Royal_Palace_Collapsed_Stone_Rib",
			1.0,
			0.8,
			broken_height,
			Vector3(x, summit + broken_height * 0.5, fz - 31.0),
			weathered,
			7
		)
	# Rubble terraces and fractured stairway wind around the exposed mountain face.
	for i in range(64):
		var t := float(i) / 63.0
		var angle := t * TAU * 2.35 - PI * 0.5
		var radius := 250.0 - 150.0 * t
		var x := fx + cos(angle) * radius
		var z := fz + sin(angle) * radius + 150.0 - 120.0 * t
		var y := 4.0 + t * (summit - 8.0)
		var step := _plane(
			"Fortress_Dangerous_Winding_Stone_Tread_%02d" % i,
			Vector2(12.0, 5.5),
			Vector3(x, y, z),
			pale_stone if i % 4 != 0 else weathered
		)
		step.rotation.y = -angle
		step.rotation.x = -0.10
		var stair_body := StaticBody3D.new()
		stair_body.name = "Fortress_Winding_Path_Collision_%02d" % i
		var stair_shape := CollisionShape3D.new()
		var stair_box := BoxShape3D.new()
		stair_box.size = Vector3(12.0, 1.0, 5.5)
		stair_shape.shape = stair_box
		stair_body.position = Vector3(x, y - 0.55, z)
		stair_body.rotation.y = -angle
		stair_body.add_child(stair_shape)
		add_child(stair_body)
		if i % 5 == 0:
			_sphere(
				"Cliff_Path_Loose_Rock_%02d" % i,
				1.0,
				Vector3(x + cos(angle) * 8.0, y + 1.0, z + sin(angle) * 8.0),
				weathered,
				Vector3(3.5, 2.0, 2.7)
			)
	# Broken lookout balcony and a weathered stone arch above the valley.
	for side in [-1.0, 1.0]:
		_cylinder(
			"Fortress_Cliff_Lookout_Pillar",
			2.2,
			1.8,
			11.0,
			Vector3(fx + side * 112.0, summit + 5.5, fz + 18.0),
			stone,
			9
		)
		_cylinder(
			"Fortress_Lookout_Rubble_Block",
			2.4,
			1.8,
			2.0,
			Vector3(fx + side * 112.0, summit + 11.0, fz + 18.0),
			pale_stone,
			6
		)
	_architectural_shell(
		"Fortress_Outer_Ruined_Gate_Tower",
		Vector3(fx, summit - 1.0, fz + 102.0),
		34.0,
		19.0,
		21.0,
		weathered
	)
	for i in range(5):
		var light := OmniLight3D.new()
		light.name = "Fortress_Haunted_Window_Glow_%d" % i
		light.position = Vector3(
			fx - 23.0 + float(i) * 11.5, summit + 14.0 + float(i % 2) * 8.0, fz - 27.0
		)
		light.light_color = Color(0.20, 0.34, 0.52)
		light.light_energy = 0.7
		light.omni_range = 24.0
		add_child(light)
	var gate_light := OmniLight3D.new()
	gate_light.name = "Fortress_Gate_Moonlight"
	gate_light.position = Vector3(fx, summit + 8.0, fz + 62.0)
	gate_light.light_color = Color(0.28, 0.35, 0.46)
	gate_light.light_energy = 0.9
	gate_light.omni_range = 34.0
	add_child(gate_light)


func _build_rock_peak(
	label: String, p: Vector3, width: float, height: float, material: Material
) -> void:
	# Layered irregular rock rings create broken cliff faces instead of a simple cone.
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var sides := 28 if detail_tier >= 3 else 18
	var phase := float(abs(hash(label)) % 1000) * 0.006
	var ring_levels := [0.0, 0.16, 0.39, 0.66, 0.88, 1.0]
	var ring_radii := [0.92, 1.02, 0.76, 0.61, 0.34, 0.10]
	var rings: Array = []
	for ring_index in range(ring_levels.size()):
		var ring: Array[Vector3] = []
		for i in range(sides):
			var angle := TAU * float(i) / float(sides) + phase
			var wobble := 0.82 + float((i * 17 + ring_index * 11) % 9) * 0.045
			var radius: float = width * ring_radii[ring_index] * wobble
			var ledge := sin(angle * 3.0 + phase) * width * 0.035
			var y: float = p.y + height * ring_levels[ring_index] + ledge
			ring.append(Vector3(p.x + cos(angle) * radius, y, p.z + sin(angle) * radius))
		rings.append(ring)
	for ring_index in range(rings.size() - 1):
		var lower: Array = rings[ring_index]
		var upper: Array = rings[ring_index + 1]
		for i in range(sides):
			var next := (i + 1) % sides
			st.add_vertex(lower[i])
			st.add_vertex(lower[next])
			st.add_vertex(upper[next])
			st.add_vertex(lower[i])
			st.add_vertex(upper[next])
			st.add_vertex(upper[i])
	var summit := Vector3(
		p.x + sin(phase) * width * 0.09, p.y + height * 1.12, p.z + cos(phase) * width * 0.09
	)
	var top_ring: Array = rings[rings.size() - 1]
	for i in range(sides):
		var next := (i + 1) % sides
		st.add_vertex(top_ring[i])
		st.add_vertex(top_ring[next])
		st.add_vertex(summit)
	st.generate_normals()
	var node := MeshInstance3D.new()
	node.name = label
	node.mesh = st.commit()
	node.material_override = material
	add_child(node)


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
	# Reuse the animated multi-scale water shader for the bay so the coast has
	# moving broad swells and fine surface glints without per-frame node spawning.
	var sea := water
	var sand := _procedural_surface_material(Color(0.63, 0.53, 0.37), 2)
	var promenade := _procedural_surface_material(Color(0.55, 0.54, 0.49), 0)
	var rail := _mat(Color(0.12, 0.15, 0.17), 0.72, 0.3)
	var shoreline_foam := _mat(Color(0.80, 0.86, 0.84), 0.0, 0.32)
	_water_plane("Angel_Bay_Sea", Vector2(1900, 720), Vector3(0, -0.55, 1420), sea)
	_plane("Golden_Shore_Sand", Vector2(1900, 105), Vector3(0, -0.30, 1010), sand)
	for foam_band in range(6):
		var foam_z := 1062.0 + float(foam_band) * 3.5
		_plane(
			"Angel_Bay_Shore_Foam_%02d" % foam_band,
			Vector2(1900.0, 0.75),
			Vector3(0.0, -0.46 + float(foam_band % 2) * 0.025, foam_z),
			shoreline_foam
		)
	_plane("Marine_Drive_Promenade", Vector2(1900, 24), Vector3(0, -0.12, 930), promenade)
	_plane("Marine_Drive_Carriageway", Vector2(1900, 18), Vector3(0, -0.04, 895), asphalt)
	_plane("Coastal_Sea_Wall", Vector2(1900, 2.2), Vector3(0, 0.9, 948), concrete)
	for x in range(-900, 901, 12):
		_cylinder(
			"Promenade_Railing_Post", 0.075, 0.075, 1.25, Vector3(float(x), 1.55, 946), rail, 8
		)
	for x in range(-900, 901, 36):
		_cylinder(
			"Promenade_Railing_Baluster", 0.045, 0.045, 0.85, Vector3(float(x), 1.45, 946), rail, 8
		)
	for x in range(-880, 881, 80):
		_streetlight(Vector3(float(x), 0, 915))
	for x in range(-850, 851, 100):
		_cylinder("Marine_Drive_Palm_Trunk", 0.28, 0.18, 7.0, Vector3(float(x), 3.5, 965), bark, 10)
		for leaf in range(6):
			var a := TAU * float(leaf) / 6.0
			var crown := _sphere(
				"Marine_Drive_Palm_Crown",
				1.0,
				Vector3(float(x) + cos(a) * 1.5, 7.2, 965 + sin(a) * 1.5),
				foliage[1],
				Vector3(1.7, 0.18, 0.48)
			)
			crown.rotation.y = -a
	# Broad breakwater arms make the bay edge read as a designed waterfront.
	for side in [-1.0, 1.0]:
		_plane("Bay_Breakwater", Vector2(18, 210), Vector3(side * 760.0, 0.15, 1110), concrete)
	# Small coastal kiosks and beach shade clusters give the public shore a lived-in,
	# Goa-inspired holiday-town feel without replacing the real uploaded landmarks.
	var kiosk_trim := _mat(Color(0.78, 0.66, 0.48), 0.0, 0.88)
	var canopy_colors := [
		_mat(Color(0.82, 0.28, 0.16), 0.0, 0.82),
		_mat(Color(0.88, 0.76, 0.48), 0.0, 0.84),
		_mat(Color(0.16, 0.38, 0.42), 0.0, 0.82)
	]
	for i in range(7):
		var x := -720.0 + float(i) * 240.0
		_architectural_shell(
			"Angel_Bay_Beach_Kiosk_%02d" % i,
			Vector3(x, -0.22, 1040),
			15.0,
			9.0,
			3.8,
			warm_wall if i % 2 == 0 else kiosk_trim
		)
		_architectural_shell(
			"Beach_Kiosk_Roof_%02d" % i, Vector3(x, 3.62, 1040), 17.0, 11.0, 0.55, roof_mat
		)
		_quad_mesh(
			"Beach_Kiosk_Service_Window_%02d" % i,
			Vector3(x - 4.0, 0.7, 1035.35),
			Vector3(x + 4.0, 0.7, 1035.35),
			Vector3(x + 4.0, 2.5, 1035.35),
			Vector3(x - 4.0, 2.5, 1035.35),
			glass
		)
	for i in range(14):
		var x := -780.0 + float(i) * 120.0
		var z := 985.0 if i % 2 == 0 else 1020.0
		_cylinder("Beach_Umbrella_Pole_%02d" % i, 0.10, 0.08, 3.2, Vector3(x, 1.3, z), rail, 8)
		_sphere(
			"Beach_Umbrella_Canopy_%02d" % i,
			1.0,
			Vector3(x, 2.85, z),
			canopy_colors[i % canopy_colors.size()],
			Vector3(2.8, 0.18, 2.8)
		)
		for side in [-1.0, 1.0]:
			var lounger := _plane(
				"Beach_Sun_Lounger",
				Vector2(2.2, 0.85),
				Vector3(x + side * 2.2, -0.12, z + 3.2),
				kiosk_trim
			)
			lounger.rotation.x = -0.08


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
					_plane(
						"Pedestrian_Crosswalk_Stripe",
						Vector2(1.15, 9.0),
						Vector3(x - 5.0 + float(stripe) * 1.65, 0.025, z),
						road_mark
					)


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
			_cylinder(
				"Park_Bench_Leg",
				0.07,
				0.07,
				0.75,
				Vector3(float(x) + side * 1.15, 0.36, 585),
				metal,
				8
			)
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
			_build_house("Village_House_%03d" % n, p, n + 40)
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
	_architectural_shell(
		"Airport_Terminal_Glass_Concourse", Vector3(-1100, 0.2, 165), 68, 56, 13, terminal_glass
	)
	_architectural_shell(
		"Airport_Terminal_Roof_Mezzanine", Vector3(-1100, 13.2, 165), 72, 60, 1.8, roof_mat
	)
	for x in [-1120.0, -1100.0, -1080.0]:
		_cylinder("Airport_Apron_Column", 0.45, 0.45, 9.0, Vector3(x, 4.5, 140), concrete, 10)
	_plane("Rail_Corridor_Bed", Vector2(1450, 22), Vector3(0, -0.08, -900), dark_wall)
	for z in [-904.0, -896.0]:
		_cylinder("Rail_Track", 0.16, 0.16, 1450, Vector3(0, 0.1, z), roof_mat, 8).rotation.z = (
			PI * 0.5
		)
	for x in [-180.0, 0.0, 180.0]:
		_plane("Rail_Platform", Vector2(150, 7), Vector3(x, 0.35, -875), concrete)
	_architectural_shell("Angel_Valley_Station_Hall", Vector3(0, 0.2, -850), 48, 40, 9, warm_wall)
	_architectural_shell(
		"Station_Glass_Concourse", Vector3(0, 9.2, -850), 40, 34, 5, terminal_glass
	)
	for x in range(-60, 61, 20):
		_cylinder(
			"Station_Platform_Lamp", 0.12, 0.1, 5.5, Vector3(float(x), 3.1, -875), roof_mat, 8
		)
		_sphere("Station_Lamp_Glow", 0.2, Vector3(float(x), 5.9, -875), lamp_glow)


func _build_harbour_and_lighthouse() -> void:
	var dock := _mat(Color(0.29, 0.31, 0.30), 0.12, 0.88)
	var white := _mat(Color(0.82, 0.82, 0.75), 0.0, 0.78)
	var red := _mat(Color(0.68, 0.12, 0.08), 0.0, 0.78)
	for x in [-520.0, -260.0, 0.0, 260.0, 520.0]:
		_plane("Harbour_Pier", Vector2(22, 145), Vector3(x, 0.1, 1135), dock)
		for z in range(1080, 1201, 24):
			_cylinder(
				"Harbour_Mooring_Pile",
				0.42,
				0.34,
				7.0,
				Vector3(x - 10, -2.8, float(z)),
				roof_mat,
				10
			)
			_cylinder(
				"Harbour_Mooring_Pile",
				0.42,
				0.34,
				7.0,
				Vector3(x + 10, -2.8, float(z)),
				roof_mat,
				10
			)
	_cylinder("Lighthouse_Base", 9.0, 7.5, 4.0, Vector3(820, 2.0, 1110), concrete, 24)
	_cylinder("Angel_Bay_Lighthouse", 6.0, 3.6, 28.0, Vector3(820, 18.0, 1110), white, 20)
	_cylinder("Lighthouse_Red_Band", 4.4, 4.0, 2.0, Vector3(820, 22.0, 1110), red, 20)
	_cylinder("Lighthouse_Lantern_Room", 4.0, 4.0, 4.0, Vector3(820, 34.0, 1110), glass, 20)
	_cylinder("Lighthouse_Roof", 4.8, 0.25, 2.8, Vector3(820, 37.4, 1110), red, 20)
	_sphere("Lighthouse_Beacon", 0.7, Vector3(820, 34.0, 1110), lamp_glow)


func _build_fortress_jungle_details() -> void:
	# Monumental outer approach: layered cliff terraces, old stone bridges and jungle reclaiming the ruin.
	var basalt := _mat(Color(0.105, 0.12, 0.115), 0.0, 1.0)
	var moss_stone := _mat(Color(0.25, 0.29, 0.23), 0.0, 1.0)
	var ancient_gold := _mat(Color(0.43, 0.34, 0.19), 0.22, 0.72)
	var fx := -80.0
	var fz := -1640.0
	var summit := 228.0
	# Huge broken retaining walls make the mountain fortress silhouette readable from the valley.
	for tier in range(3):
		var radius := 270.0 - float(tier) * 47.0
		var y := 28.0 + float(tier) * 61.0
		for segment in range(14):
			var angle := TAU * float(segment) / 14.0
			var x := fx + cos(angle) * radius
			var z := fz + sin(angle) * radius + 75.0
			if segment % 5 != 2:
				_architectural_shell(
					"Fortress_Outer_Terrace_Wall_%d_%d" % [tier, segment],
					Vector3(x, y, z),
					34.0,
					9.0,
					12.0 + float(segment % 3) * 3.0,
					basalt if segment % 2 == 0 else weathered_fort_material()
				)
			if segment % 3 == 0:
				_cylinder(
					"Fortress_Terrace_Round_Turret",
					7.0,
					5.0,
					19.0,
					Vector3(x, y + 9.0, z),
					moss_stone,
					12
				)
	# Two ancient stone spans cross the ravine approach; broken parapets frame the drop.
	for bridge_index in range(2):
		var bridge_z := fz + 175.0 - float(bridge_index) * 82.0
		var bridge_y := 54.0 + float(bridge_index) * 66.0
		var deck := _plane(
			"Fortress_Ravine_Stone_Bridge_Deck_%d" % bridge_index,
			Vector2(76.0, 15.0),
			Vector3(fx + 155.0, bridge_y, bridge_z),
			moss_stone
		)
		deck.rotation.y = -0.16
		for side in [-1.0, 1.0]:
			for post in range(7):
				var px := fx + 119.0 + float(post) * 12.0
				_cylinder(
					"Fortress_Bridge_Broken_Parapet_Post",
					0.75,
					0.62,
					3.2,
					Vector3(px, bridge_y + 1.6, bridge_z + side * 7.0),
					ancient_gold,
					7
				)
		for side in [-1.0, 1.0]:
			_cylinder(
				"Fortress_Bridge_Stone_Arch_Pier",
				4.0,
				3.0,
				bridge_y + 8.0,
				Vector3(fx + 155.0, bridge_y * 0.5, bridge_z + side * 6.0),
				basalt,
				10
			)
	# Tall carved gateway fragments and a monumental fallen lintel on the final ascent.
	for side in [-1.0, 1.0]:
		_architectural_shell(
			"Fortress_Great_Approach_Gate_Pier",
			Vector3(fx + side * 25.0, summit - 2.0, fz + 137.0),
			8.0,
			10.0,
			31.0,
			weathered_fort_material()
		)
		_cylinder(
			"Fortress_Gate_Pier_Capital",
			5.5,
			4.2,
			3.2,
			Vector3(fx + side * 25.0, summit + 30.0, fz + 137.0),
			ancient_gold,
			8
		)
	_quad_mesh(
		"Fortress_Fallen_Gate_Lintel",
		Vector3(fx - 30.0, summit + 26.0, fz + 132.0),
		Vector3(fx + 30.0, summit + 26.0, fz + 132.0),
		Vector3(fx + 27.0, summit + 31.0, fz + 137.0),
		Vector3(fx - 27.0, summit + 31.0, fz + 137.0),
		moss_stone
	)
	# Jungle roots and vines climb the outer walls and abandoned towers.
	for i in range(26):
		var angle := float(i) * 2.399963
		var x := fx + cos(angle) * (88.0 + float(i % 4) * 4.0)
		var z := fz + sin(angle) * (68.0 + float(i % 3) * 5.0)
		var height := 7.0 + float((i * 7) % 13)
		var vine := _cylinder(
			"Fortress_Hanging_Jungle_Vine_%02d" % i,
			0.22,
			0.08,
			height,
			Vector3(x, summit + height * 0.5 + 8.0, z),
			foliage[i % foliage.size()],
			7
		)
		vine.rotation.z = cos(angle) * 0.18
		vine.rotation.x = sin(angle) * 0.18
		if i % 2 == 0:
			_tree(
				Vector3(x + cos(angle) * 7.0, summit, z + sin(angle) * 7.0),
				0.62 + float(i % 3) * 0.12
			)
	# Broken royal courtyard altar, stone relief panels and an eerie blue-green beacon.
	_architectural_shell(
		"Fortress_Ancient_Courtyard_Altar",
		Vector3(fx + 7.0, summit + 0.2, fz + 19.0),
		18.0,
		13.0,
		5.0,
		moss_stone
	)
	for i in range(6):
		var x := fx - 22.0 + float(i) * 8.8
		_cylinder(
			"Fortress_Courtyard_Carved_Pillar",
			1.0,
			0.75,
			9.0,
			Vector3(x, summit + 4.5, fz + 43.0),
			ancient_gold,
			8
		)
	var eerie := OmniLight3D.new()
	eerie.name = "Fortress_Overgrown_Ruin_Eerie_Beacon"
	eerie.position = Vector3(fx + 8.0, summit + 18.0, fz + 12.0)
	eerie.light_color = Color(0.12, 0.42, 0.32)
	eerie.light_energy = 1.05
	eerie.omni_range = 52.0
	add_child(eerie)


func weathered_fort_material() -> Material:
	return _mat(Color(0.29, 0.28, 0.24), 0.0, 0.99)


func _build_outer_city_expansion() -> void:
	# New low-rise neighbourhoods extend Angel Valley beyond the original central grid.
	var town_asphalt := _mat(Color(0.075, 0.082, 0.085), 0.0, 0.96)
	var market_trim := _mat(Color(0.76, 0.61, 0.39), 0.0, 0.84)
	var civic_stone := _mat(Color(0.48, 0.47, 0.41), 0.0, 0.94)
	var district_index := 0
	for side in [-1.0, 1.0]:
		var district_x: float = side * 930.0
		for z in [-470.0, -320.0, -170.0, 170.0, 320.0, 470.0]:
			var road := _plane(
				"Outer_District_Access_Road",
				Vector2(13.0, 128.0),
				Vector3(district_x, -0.025, z),
				town_asphalt
			)
			for dash in range(4):
				_plane(
					"Outer_District_Road_Marking",
					Vector2(0.18, 8.0),
					Vector3(district_x, 0.015, z - 45.0 + float(dash) * 28.0),
					road_mark
				)
			for lane_side in [-1.0, 1.0]:
				_plane(
					"Outer_District_Footpath",
					Vector2(3.0, 128.0),
					Vector3(district_x + lane_side * 9.0, 0.01, z),
					concrete
				)
			for offset in [-52.0, 52.0]:
				var house_x: float = district_x + offset
				_build_house(
					"Outer_District_Home_%03d" % district_index,
					Vector3(house_x, 0, z),
					district_index + 80
				)
				district_index += 1
	# A distinct old-town market with arcaded shopfronts and a public square.
	for i in range(6):
		var x := -390.0 + float(i) * 156.0
		_architectural_shell(
			"Old_Town_Market_Arcade_%02d" % i,
			Vector3(x, 0, 790.0),
			26.0,
			18.0,
			8.0,
			market_trim if i % 2 == 0 else warm_wall
		)
		for bay in range(3):
			var wx := x - 7.0 + float(bay) * 7.0
			_quad_mesh(
				"Old_Town_Market_Shutter",
				Vector3(wx, 1.0, 780.75),
				Vector3(wx + 4.2, 1.0, 780.75),
				Vector3(wx + 4.2, 5.8, 780.75),
				Vector3(wx, 5.8, 780.75),
				glass
			)
			_cylinder(
				"Old_Town_Arcade_Column",
				0.48,
				0.38,
				7.5,
				Vector3(wx + 5.2, 3.75, 779.0),
				civic_stone,
				9
			)
	# Small civic landmarks give the new suburbs recognisable destinations.
	_architectural_shell(
		"Outer_District_Civic_Hall", Vector3(900.0, 0, 680.0), 54.0, 36.0, 17.0, civic_stone
	)
	_architectural_shell(
		"Outer_District_Bus_Terminal", Vector3(-900.0, 0, 680.0), 68.0, 28.0, 8.0, concrete
	)
	for i in range(5):
		var x := -940.0 + float(i) * 20.0
		_cylinder(
			"Bus_Terminal_Canopy_Support", 0.42, 0.32, 7.0, Vector3(x, 3.5, 664.0), roof_mat, 8
		)
	for x in [-1050.0, -850.0, 850.0, 1050.0]:
		_tree(Vector3(x, 0, 760.0), 1.15)


func _build_mega_city_districts() -> void:
	# Four shared, multi-surface building meshes replace 1,200 node-heavy houses.
	# Each sector is a separate visibility-range chunk for mobile distance culling.
	var district_names := [
		"Downtown",
		"Marine_Drive",
		"Luxury_Residential",
		"Normal_Residential",
		"Commercial",
		"Shopping",
		"Industrial",
		"Airport",
		"Beach",
		"Jungle",
		"Mountain",
		"Riverfront",
		"Entertainment",
		"Old_City",
		"Civic_Centre",
		"Harbour"
	]
	var district_centers := [
		Vector3(0.0, 0.0, -350.0),
		Vector3(-400.0, 0.0, 820.0),
		Vector3(650.0, 0.0, -300.0),
		Vector3(-900.0, 0.0, -450.0),
		Vector3(180.0, 0.0, 60.0),
		Vector3(1220.0, 0.0, -760.0),
		Vector3(1450.0, 0.0, 500.0),
		Vector3(-1000.0, 0.0, 450.0),
		Vector3(300.0, 0.0, 1050.0),
		Vector3(1450.0, 0.0, 900.0),
		Vector3(0.0, 0.0, -1550.0),
		Vector3(-1250.0, 0.0, 760.0),
		Vector3(450.0, 0.0, -450.0),
		Vector3(420.0, 0.0, 820.0),
		Vector3(-950.0, 0.0, -1150.0),
		Vector3(820.0, 0.0, 1135.0)
	]
	# These districts already have dedicated skyline, mall, old-town, shoreline,
	# jungle, mountain, or harbour builds; avoid stacking generic blocks on them.
	var authored_districts := [0, 4, 5, 8, 9, 10, 13, 15]
	var archetypes: Array[ArrayMesh] = []

	var placements_per_district := 28 if detail_tier > 1 else 14
	var apartment_mat := _mat(Color(0.055, 0.13, 0.18), 0.56, 0.2)
	apartment_mat.emission_enabled = true
	apartment_mat.emission = Color(0.12, 0.075, 0.035)
	apartment_mat.emission_energy_multiplier = 0.32
	for style in range(4):
		archetypes.append(_make_district_building_mesh(style, apartment_mat))
	for district_index in range(district_names.size()):
		if district_index in authored_districts:
			continue
		var center: Vector3 = district_centers[district_index]
		var sector_name := "Angel_Valley_%s_Architecture" % district_names[district_index]
		for style in range(4):
			var transforms: Array[Transform3D] = []
			for building_index in range(placements_per_district):
				if (building_index + district_index) % 4 != style:
					continue
				var column := building_index % 7
				var row := int(building_index / 7)
				var x := -135.0 + float(column) * 45.0
				var z := -60.0 + float(row) * 40.0
				var yaw := 0.0 if (building_index + district_index) % 2 == 0 else PI
				transforms.append(Transform3D(Basis(Vector3.UP, yaw), center + Vector3(x, 0.0, z)))
			if transforms.is_empty():
				continue
			var multimesh := MultiMesh.new()
			multimesh.transform_format = MultiMesh.TRANSFORM_3D
			multimesh.mesh = archetypes[style]
			multimesh.instance_count = transforms.size()
			for instance_index in range(transforms.size()):
				multimesh.set_instance_transform(instance_index, transforms[instance_index])
			var chunk := MultiMeshInstance3D.new()
			chunk.name = "%s_Style_%d" % [sector_name, style]
			chunk.multimesh = multimesh
			chunk.visibility_range_end = 1450.0
			chunk.visibility_range_end_margin = 120.0
			chunk.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_SELF
			add_child(chunk)
		_add_district_collision_chunk(center, district_index, placements_per_district)
	# A small set of individually detailed landmarks keeps the skyline varied.
	for i in range(12):
		var x := -1450.0 + float(i % 6) * 580.0
		var z := 1450.0 + float(int(i / 6)) * 190.0
		_build_tower(
			"Mega_City_District_Landmark_%02d" % i,
			Vector3(x, 0.0, z),
			15.0 + float(i % 3) * 3.0,
			34.0 + float(i % 4) * 9.0,
			i + 20
		)


func _make_district_building_mesh(style: int, night_glass: StandardMaterial3D) -> ArrayMesh:
	var walls := SurfaceTool.new()
	var glazing := SurfaceTool.new()
	var trim := SurfaceTool.new()
	for surface in [walls, glazing, trim]:
		surface.begin(Mesh.PRIMITIVE_TRIANGLES)

	var width: float = [26.0, 34.0, 42.0, 22.0][style]
	var depth: float = [22.0, 26.0, 32.0, 19.0][style]
	var floors: int = [8, 12, 1, 3][style]
	var floor_height: float = [3.4, 3.8, 0.0, 3.2][style]
	var height: float = [27.2, 45.6, 12.0, 9.6][style]
	_append_district_box(walls, Vector3(0, height * 0.5, 0), Vector3(width, height, depth))
	_append_district_box(trim, Vector3(0, height + 0.35, 0), Vector3(width + 1.4, 0.7, depth + 1.4))

	if style == 2:
		# Industrial shed: raised clerestory, loading bays, canopy and roof vents.
		_append_district_box(
			walls, Vector3(0, height + 2.0, 0), Vector3(width * 0.55, 4.0, depth * 0.72)
		)
		_append_district_box(
			trim, Vector3(0, 3.5, -depth * 0.5 - 1.1), Vector3(width * 0.9, 0.5, 2.2)
		)
		for bay in range(4):
			var bay_x: float = -width * 0.34 + float(bay) * width * 0.226
			_append_district_box(
				glazing, Vector3(bay_x, 3.1, -depth * 0.5 - 0.035), Vector3(width * 0.13, 4.4, 0.07)
			)
		for vent in range(5):
			var vent_x: float = -width * 0.38 + float(vent) * width * 0.19
			_append_district_box(trim, Vector3(vent_x, height + 4.2, 0), Vector3(1.3, 1.0, 1.8))
	else:
		var window_width: float = width / 10.0
		for floor_index in range(floors):
			var y: float = 1.7 + float(floor_index) * floor_height
			for bay in range(8):
				var x: float = -width * 0.39 + float(bay) * width * 0.112
				var window_dimensions := Vector3(window_width * 0.72, floor_height * 0.58, 0.09)
				_append_district_box(
					glazing, Vector3(x, y, -depth * 0.5 - 0.045), window_dimensions
				)
				_append_district_box(glazing, Vector3(x, y, depth * 0.5 + 0.045), window_dimensions)
				for facade_sign in [-1.0, 1.0]:
					var facade_z: float = facade_sign * (depth * 0.5 + 0.12)
					var frame_width := window_dimensions.x + 0.28
					var frame_height := window_dimensions.y + 0.24
					_append_district_box(
						trim,
						Vector3(x, y - frame_height * 0.5, facade_z),
						Vector3(frame_width, 0.12, 0.16)
					)
					_append_district_box(
						trim,
						Vector3(x, y + frame_height * 0.5, facade_z),
						Vector3(frame_width, 0.12, 0.16)
					)
					for jamb_sign in [-1.0, 1.0]:
						_append_district_box(
							trim,
							Vector3(x + jamb_sign * frame_width * 0.5, y, facade_z),
							Vector3(0.12, frame_height, 0.16)
						)
					_append_district_box(
						trim,
						Vector3(x, y, facade_sign * (depth * 0.5 + 0.17)),
						Vector3(0.08, window_dimensions.y, 0.08)
					)
				if style == 0 and floor_index % 2 == 1:
					_append_district_box(
						trim,
						Vector3(x, y - 0.12, -depth * 0.5 - 0.85),
						Vector3(window_width * 0.78, 0.16, 1.6)
					)
					_append_district_box(
						trim,
						Vector3(x, y + 0.48, -depth * 0.5 - 1.42),
						Vector3(window_width * 0.72, 0.08, 0.10)
					)
			if style == 1 and floor_index % 3 == 1:
				for balcony_side in [-1.0, 1.0]:
					_append_district_box(
						trim,
						Vector3(0, y - 1.18, balcony_side * (depth * 0.5 + 0.8)),
						Vector3(width * 0.72, 0.16, 1.45)
					)
					_append_district_box(
						trim,
						Vector3(0, y - 0.48, balcony_side * (depth * 0.5 + 1.45)),
						Vector3(width * 0.72, 0.10, 0.10)
					)
					for rail_post in range(7):
						var rail_x := -width * 0.34 + float(rail_post) * width * 0.113
						_append_district_box(
							trim,
							Vector3(rail_x, y - 0.84, balcony_side * (depth * 0.5 + 1.45)),
							Vector3(0.08, 0.72, 0.08)
						)
			for side_sign in [-1.0, 1.0]:
				for bay in range(5):
					var z: float = -depth * 0.36 + float(bay) * depth * 0.18
					_append_district_box(
						glazing,
						Vector3(side_sign * (width * 0.5 + 0.045), y, z),
						Vector3(0.09, floor_height * 0.58, depth / 8.0)
					)
			if style == 1 and floor_index % 3 == 0:
				_append_district_box(
					trim, Vector3(0, y - 1.45, 0), Vector3(width + 1.0, 0.22, depth + 1.0)
				)

	# Recessed mechanical roof, corner fins and a framed shopfront/entrance.
	_append_district_box(
		walls, Vector3(0, height + 1.3, 0), Vector3(width * 0.52, 2.6, depth * 0.56)
	)
	for side in [-1.0, 1.0]:
		for fin in [-1.0, 1.0]:
			_append_district_box(
				trim,
				Vector3(fin * width * 0.47, height * 0.5, side * (depth * 0.5 + 0.12)),
				Vector3(0.38, height, 0.28)
			)
	_append_district_box(
		glazing, Vector3(0, 1.65, -depth * 0.5 - 0.055), Vector3(width * 0.42, 2.7, 0.11)
	)
	for column in [-1.0, 1.0]:
		_append_district_box(
			trim, Vector3(column * width * 0.25, 1.6, -depth * 0.5 - 0.35), Vector3(0.65, 3.2, 0.7)
		)
	if style == 3:
		for shop_bay in range(3):
			var shop_x := (float(shop_bay) - 1.0) * width * 0.29
			_append_district_box(
				trim, Vector3(shop_x, 3.2, -depth * 0.5 - 1.15), Vector3(width * 0.24, 0.18, 2.2)
			)
			_append_district_box(
				trim, Vector3(shop_x, 4.25, -depth * 0.5 - 2.20), Vector3(width * 0.24, 0.14, 0.12)
			)
	for floor_band in range(1, floors):
		var band_y := float(floor_band) * floor_height
		for side_sign in [-1.0, 1.0]:
			_append_district_box(
				trim,
				Vector3(0, band_y, side_sign * (depth * 0.5 + 0.14)),
				Vector3(width + 0.36, 0.10, 0.18)
			)
			_append_district_box(
				trim,
				Vector3(side_sign * (width * 0.5 + 0.14), band_y, 0),
				Vector3(0.18, 0.10, depth + 0.36)
			)

	var mesh := ArrayMesh.new()
	for surface_index in range(3):
		var source: SurfaceTool = [walls, glazing, trim][surface_index]
		source.generate_normals()
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, source.commit_to_arrays())
	var wall_material: Material = warm_wall if style == 0 or style == 3 else dark_wall
	var glass_material: Material = night_glass if style == 0 else glass
	var trim_material: Material = concrete if style == 2 or style == 3 else roof_mat
	mesh.surface_set_material(0, wall_material)
	mesh.surface_set_material(1, glass_material)
	mesh.surface_set_material(2, trim_material)
	return mesh


func _add_district_collision_chunk(center: Vector3, district_index: int, placements: int) -> void:
	var body := StaticBody3D.new()
	body.name = "Angel_Valley_District_%02d_Building_Collisions" % district_index
	for building_index in range(placements):
		var style := (building_index + district_index) % 4
		var column := building_index % 7
		var row := int(building_index / 7)
		var x := -135.0 + float(column) * 45.0
		var z := -60.0 + float(row) * 40.0
		var yaw := 0.0 if (building_index + district_index) % 2 == 0 else PI
		var dimensions := Vector3(
			[26.0, 34.0, 42.0, 22.0][style],
			[31.0, 50.0, 17.0, 13.5][style],
			[22.0, 26.0, 32.0, 19.0][style]
		)
		var shape := BoxShape3D.new()
		shape.size = dimensions
		var collision := CollisionShape3D.new()
		collision.shape = shape
		collision.position = center + Vector3(x, dimensions.y * 0.5, z)
		collision.rotation.y = yaw
		body.add_child(collision)
	add_child(body)


func _append_district_box(surface: SurfaceTool, center: Vector3, size: Vector3) -> void:
	var half := size * 0.5
	var corners := [
		center + Vector3(-half.x, -half.y, -half.z),
		center + Vector3(half.x, -half.y, -half.z),
		center + Vector3(half.x, half.y, -half.z),
		center + Vector3(-half.x, half.y, -half.z),
		center + Vector3(-half.x, -half.y, half.z),
		center + Vector3(half.x, -half.y, half.z),
		center + Vector3(half.x, half.y, half.z),
		center + Vector3(-half.x, half.y, half.z)
	]
	var faces := [
		[0, 3, 2, 1], [4, 5, 6, 7], [0, 4, 7, 3], [1, 2, 6, 5], [0, 1, 5, 4], [3, 7, 6, 2]
	]
	for face in faces:
		for vertex_index in [face[0], face[1], face[2], face[0], face[2], face[3]]:
			surface.set_uv(Vector2(corners[vertex_index].x, corners[vertex_index].y))
			surface.add_vertex(corners[vertex_index])


func _build_clothing_boutique() -> void:
	var boutique_path := "res://clothing-boutique.glb"
	if not FileAccess.file_exists(boutique_path):
		push_warning("Clothing boutique model is missing: " + boutique_path)
		return
	var document := GLTFDocument.new()
	var state := GLTFState.new()
	var import_error := document.append_from_file(boutique_path, state)
	if import_error != OK:
		push_error("Could not runtime-import clothing boutique model: " + boutique_path)
		return
	var scene := document.generate_scene(state)
	if not scene is Node3D:
		push_error("Clothing boutique model root is not Node3D: " + boutique_path)
		return
	var model := scene as Node3D
	if model == null:
		push_error("Clothing boutique model root is not Node3D: " + boutique_path)
		return
	var interaction_script := load("res://scripts/world/clothing_boutique_interaction.gd") as Script
	if interaction_script == null:
		push_error("Could not load clothing boutique interaction script.")
		return
	var shop_sites := [
		{
			"id": "AV-S01",
			"name": "PK FASHION HOUSE",
			"district": "Royal Heights",
			"p": Vector3(925, 0, -300),
			"color": Color(0.76, 0.55, 0.24)
		},
		{
			"id": "AV-S02",
			"name": "ROYAL STYLE",
			"district": "Shopping Capital",
			"p": Vector3(1400, 0, -1000),
			"color": Color(0.52, 0.30, 0.72)
		},
		{
			"id": "AV-S03",
			"name": "ANGEL FASHION",
			"district": "Angel Valley Downtown",
			"p": Vector3(-330, 0, -200),
			"color": Color(0.24, 0.52, 0.75)
		},
		{
			"id": "AV-S04",
			"name": "LUXURY CLOSET",
			"district": "Marina Bay",
			"p": Vector3(-650, 0, 1000),
			"color": Color(0.70, 0.59, 0.35)
		},
		{
			"id": "AV-S05",
			"name": "VALLEY COLLECTION",
			"district": "Green Valley",
			"p": Vector3(-1300, 0, -400),
			"color": Color(0.26, 0.56, 0.39)
		},
		{
			"id": "AV-S06",
			"name": "STREET STYLE",
			"district": "Old Angel Town",
			"p": Vector3(700, 0, 1050),
			"color": Color(0.76, 0.34, 0.25)
		},
		{
			"id": "AV-S07",
			"name": "IMPERIAL FASHION",
			"district": "Grand Business District",
			"p": Vector3(280, 0, 300),
			"color": Color(0.60, 0.43, 0.30)
		},
		{
			"id": "AV-S08",
			"name": "CITY TREND",
			"district": "Airport City",
			"p": Vector3(-1400, 0, 90),
			"color": Color(0.20, 0.57, 0.64)
		},
		{
			"id": "AV-S09",
			"name": "DIAMOND FASHION",
			"district": "Ocean Drive",
			"p": Vector3(800, 0, 1500),
			"color": Color(0.66, 0.34, 0.53)
		},
		{
			"id": "AV-S10",
			"name": "URBAN OUTFITS",
			"district": "Railway Quarter",
			"p": Vector3(500, 0, -760),
			"color": Color(0.42, 0.48, 0.55)
		}
	]
	for index in range(shop_sites.size()):
		var site: Dictionary = shop_sites[index]
		var shop_name := str(site["name"])
		var boutique := Node3D.new()
		boutique.name = "%s_%s" % [site["id"], shop_name.replace(" ", "_")]
		boutique.position = site["p"]
		boutique.set_meta("location_id", str(site["id"]))
		boutique.set_meta("district", str(site["district"]))
		boutique.set_meta("shop_name", shop_name)
		boutique.add_to_group("city_boutique")

		var model_instance := model.duplicate() as Node3D
		if model_instance == null:
			push_error("Could not duplicate imported boutique model for %s." % shop_name)
			continue
		model_instance.name = "Imported_Clothing_Boutique"
		boutique.add_child(model_instance)
		for geometry_node in model_instance.find_children("*", "GeometryInstance3D", true, false):
			var geometry := geometry_node as GeometryInstance3D
			if geometry == null:
				continue
			geometry.visibility_range_end = 1250.0
			geometry.visibility_range_end_margin = 120.0
			geometry.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_SELF

		var sign_panel_mesh := BoxMesh.new()
		sign_panel_mesh.size = Vector3(8.2, 1.15, 0.18)
		var sign_panel := MeshInstance3D.new()
		sign_panel.name = str(site["id"]) + "_Sign_Panel"
		sign_panel.mesh = sign_panel_mesh
		var panel_material := StandardMaterial3D.new()
		panel_material.albedo_color = site["color"]
		panel_material.emission_enabled = true
		panel_material.emission = site["color"]
		panel_material.emission_energy_multiplier = 0.55
		panel_material.roughness = 0.42
		sign_panel.material_override = panel_material
		sign_panel.position = Vector3(0.0, 3.65, -5.82)
		boutique.add_child(sign_panel)

		var sign := Label3D.new()
		sign.name = str(site["id"]) + "_Visible_Name_Sign"
		sign.text = shop_name
		sign.font_size = 34
		sign.pixel_size = 0.012
		sign.outline_size = 6
		sign.modulate = Color(1.0, 0.95, 0.82)
		var sign_material := StandardMaterial3D.new()
		sign_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		sign_material.albedo_color = sign.modulate
		sign_material.emission_enabled = true
		sign_material.emission = site["color"]
		sign_material.emission_energy_multiplier = 1.0
		sign.material_override = sign_material
		sign.position = Vector3(0.0, 3.7, -5.94)
		boutique.add_child(sign)

		var interaction := Node3D.new()
		interaction.name = "BoutiqueInteraction"
		interaction.set_script(interaction_script)
		interaction.set("outfit_visuals_controller", index == 0)
		boutique.add_child(interaction)
		add_child(boutique)
	model.free()


func _build_skyline_helipads_and_bypass() -> void:
	# Landmark skyline: detailed facade towers distributed across central and outer districts.
	var tower_sites := [
		Vector3(-620, 0, -610),
		Vector3(-300, 0, -650),
		Vector3(40, 0, -620),
		Vector3(380, 0, -640),
		Vector3(690, 0, -560),
		Vector3(-700, 0, -120),
		Vector3(-350, 0, -80),
		Vector3(360, 0, 80),
		Vector3(700, 0, 130),
		Vector3(-680, 0, 540),
		Vector3(-330, 0, 610),
		Vector3(80, 0, 590),
		Vector3(420, 0, 620),
		Vector3(720, 0, 570),
		Vector3(-1370, 0, -1360),
		Vector3(-820, 0, -1360),
		Vector3(820, 0, -1360),
		Vector3(1370, 0, -1360),
		Vector3(-1370, 0, 1360),
		Vector3(-820, 0, 1360),
		Vector3(820, 0, 1360),
		Vector3(1370, 0, 1360)
	]
	var landmark_names := [
		"ANGEL ONE TOWER",
		"PK GRAND TOWER",
		"SKYLINE INTERNATIONAL",
		"ROYAL EMPIRE TOWER",
		"DIAMOND BUSINESS TOWER",
		"OCEAN VIEW TOWER",
		"IMPERIAL HEIGHTS",
		"GRAND CENTRAL TOWER",
		"ANGEL FINANCIAL CENTRE",
		"CRYSTAL SKY TOWER",
		"MARINA CROWN TOWER",
		"VALLEY INTERNATIONAL TOWER"
	]
	var landmark_heights := [
		136.0, 184.0, 118.0, 160.0, 196.0, 128.0, 104.0, 210.0, 172.0, 144.0, 188.0, 124.0
	]
	var landmark_radii := [18.0, 22.0, 17.0, 20.0, 24.0, 16.0, 19.0, 23.0, 21.0, 17.0, 25.0, 20.0]
	for i in range(tower_sites.size()):
		var p: Vector3 = tower_sites[i]
		var height := 48.0 + float((i * 17) % 8) * 13.0
		var radius := 16.0 + float(i % 4) * 3.0
		if i < landmark_names.size():
			height = landmark_heights[i]
			radius = landmark_radii[i]
		var tower_depth := radius * (1.5 if (i + 31) % 3 == 0 else 1.72)
		var tower_label := "Angel_Valley_Skyline_Tower_%02d" % i
		if i < landmark_names.size():
			tower_label = "AV-T%02d_%s" % [i + 1, str(landmark_names[i]).replace(" ", "_")]
		_build_tower(tower_label, p, radius, height, i + 31)
		if i < landmark_names.size():
			_add_named_tower_rooftop(i, tower_label, p, radius, height)
			var tower_sign := Label3D.new()
			tower_sign.name = tower_label + "_Visible_Name_Sign"
			tower_sign.text = str(landmark_names[i])
			tower_sign.font_size = 28
			tower_sign.pixel_size = 0.02
			tower_sign.outline_size = 6
			tower_sign.modulate = Color(0.94, 0.88, 0.68)
			var tower_sign_material := StandardMaterial3D.new()
			tower_sign_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			tower_sign_material.albedo_color = Color(0.94, 0.88, 0.68)
			tower_sign_material.emission_enabled = true
			tower_sign_material.emission = Color(0.72, 0.63, 0.42)
			tower_sign_material.emission_energy_multiplier = 1.15
			tower_sign.material_override = tower_sign_material
			tower_sign.position = p + Vector3(
				0.0, 4.5 + height + 1.5, -tower_depth * 0.5 - 0.1
			)
			tower_sign.add_to_group("city_landmark_tower")
			tower_sign.set_meta("location_id", "AV-T%02d" % (i + 1))
			tower_sign.set_meta("map_position", Vector2(p.x, p.z))
			add_child(tower_sign)
		# Selected towers receive a clearly marked rooftop helipad.
		if i % 3 == 0:
			var pad_y := p.y + height + 7.8
			_cylinder(
				"Tower_Helipad_Raised_Platform_%02d" % i,
				10.5,
				10.5,
				0.45,
				Vector3(p.x, pad_y, p.z),
				concrete,
				32
			)
			_cylinder(
				"Tower_Helipad_Perimeter_Ring_%02d" % i,
				11.0,
				11.0,
				0.12,
				Vector3(p.x, pad_y + 0.28, p.z),
				lamp_glow,
				32
			)
			_plane(
				"Tower_Helipad_Horizontal_Mark_%02d" % i,
				Vector2(5.5, 0.75),
				Vector3(p.x, pad_y + 0.53, p.z),
				road_mark
			)
			_plane(
				"Tower_Helipad_Vertical_Mark_%02d" % i,
				Vector2(0.75, 5.5),
				Vector3(p.x, pad_y + 0.54, p.z),
				road_mark
			)
			_plane(
				"Tower_Helipad_Approach_Mark_%02d" % i,
				Vector2(2.2, 0.55),
				Vector3(p.x, pad_y + 0.53, p.z - 6.5),
				road_mark
			)
	# Wide peripheral bypass: four connected sides around the expanded city footprint.
	var bypass_mat := _mat(Color(0.045, 0.052, 0.058), 0.0, 0.92)
	var bypass_edge := _mat(Color(0.58, 0.59, 0.54), 0.0, 0.88)
	_plane(
		"Angel_Valley_North_Bypass", Vector2(3900.0, 24.0), Vector3(0, -0.025, -1900.0), bypass_mat
	)
	_plane(
		"Angel_Valley_South_Bypass", Vector2(3900.0, 24.0), Vector3(0, -0.025, 1900.0), bypass_mat
	)
	_plane(
		"Angel_Valley_West_Bypass", Vector2(24.0, 3800.0), Vector3(-1900.0, -0.025, 0), bypass_mat
	)
	_plane(
		"Angel_Valley_East_Bypass", Vector2(24.0, 3800.0), Vector3(1900.0, -0.025, 0), bypass_mat
	)
	for x in range(-1850, 1851, 48):
		_plane(
			"North_Bypass_Lane_Dash",
			Vector2(14.0, 0.28),
			Vector3(float(x), 0.012, -1900.0),
			road_mark
		)
		_plane(
			"South_Bypass_Lane_Dash",
			Vector2(14.0, 0.28),
			Vector3(float(x), 0.012, 1900.0),
			road_mark
		)
	for z in range(-1850, 1851, 48):
		_plane(
			"West_Bypass_Lane_Dash",
			Vector2(0.28, 14.0),
			Vector3(-1900.0, 0.012, float(z)),
			road_mark
		)
		_plane(
			"East_Bypass_Lane_Dash",
			Vector2(0.28, 14.0),
			Vector3(1900.0, 0.012, float(z)),
			road_mark
		)
	for offset in [-14.0, 14.0]:
		_plane(
			"North_Bypass_Shoulder",
			Vector2(3900.0, 1.2),
			Vector3(0, 0.0, -1900.0 + offset),
			bypass_edge
		)
		_plane(
			"South_Bypass_Shoulder",
			Vector2(3900.0, 1.2),
			Vector3(0, 0.0, 1900.0 + offset),
			bypass_edge
		)
		_plane(
			"West_Bypass_Shoulder",
			Vector2(1.2, 3800.0),
			Vector3(-1900.0 + offset, 0.0, 0),
			bypass_edge
		)
		_plane(
			"East_Bypass_Shoulder",
			Vector2(1.2, 3800.0),
			Vector3(1900.0 + offset, 0.0, 0),
			bypass_edge
		)
	# Green jungle buffer along the bypass, spaced as a continuous roadside forest belt.
	for i in range(220):
		var angle := float(i) * TAU / 220.0
		var radius := 1760.0 + float(i % 4) * 24.0
		var x := cos(angle) * radius
		var z := sin(angle) * radius
		_tree(Vector3(x, _terrain_height(x, z), z), 0.85 + float(i % 5) * 0.12)


func _add_named_tower_rooftop(
	index: int, label: String, p: Vector3, radius: float, height: float
) -> void:
	var roof_y := p.y + 4.5 + height + 8.0
	var steel := _mat(Color(0.28, 0.34, 0.39), 0.76, 0.28)
	var glass_roof := _mat(Color(0.08, 0.24, 0.32), 0.62, 0.16)
	match index:
		0:
			_cylinder(
				label + "_Single_Apex_Spire",
				1.15,
				0.08,
				22.0,
				Vector3(p.x, roof_y + 11.0, p.z),
				steel,
				12
			)
		1:
			for side in [-1.0, 1.0]:
				_cylinder(
					label + "_Twin_Crown_Spire",
					0.85,
					0.08,
					17.0,
					Vector3(p.x + side * radius * 0.38, roof_y + 8.5, p.z),
					steel,
					10
				)
		2:
			_architectural_shell(
				label + "_Wide_Skyline_Crown",
				Vector3(p.x, roof_y - 1.0, p.z),
				radius * 1.45,
				radius * 1.2,
				4.0,
				glass_roof
			)
			_cylinder(label + "_Beacon_Mast", 0.45, 0.06, 14.0, Vector3(p.x, roof_y + 9.0, p.z), steel, 10)
		3:
			_sphere(
				label + "_Imperial_Crown",
				1.0,
				Vector3(p.x, roof_y + 2.5, p.z),
				glass_roof,
				Vector3(radius * 0.72, 4.0, radius * 0.72)
			)
		4:
			for fin in range(3):
				var fin_x := p.x + (float(fin) - 1.0) * radius * 0.42
				var fin_height := 12.0 + float(fin) * 4.0
				_cylinder(
					label + "_Diamond_Crown_Fin",
					0.55,
					0.06,
					fin_height,
					Vector3(fin_x, roof_y + fin_height * 0.5, p.z),
					steel,
					8
				)
		5:
			_architectural_shell(
				label + "_Ocean_View_Penthouse",
				Vector3(p.x, roof_y, p.z),
				radius * 1.15,
				radius * 0.9,
				3.0,
				glass_roof
			)
		6:
			for step in range(3):
				var step_scale := 1.0 - float(step) * 0.22
				_architectural_shell(
					label + "_Imperial_Setback_%d" % step,
					Vector3(p.x, roof_y + float(step) * 3.0, p.z),
					radius * step_scale,
					radius * step_scale,
					2.0,
					steel
				)
		7:
			_architectural_shell(
				label + "_Central_Crown",
				Vector3(p.x, roof_y, p.z),
				radius * 1.2,
				radius * 1.2,
				4.0,
				glass_roof
			)
			_sphere(
				label + "_Glass_Crown_Dome",
				1.0,
				Vector3(p.x, roof_y + 4.0, p.z),
				glass_roof,
				Vector3(radius * 0.58, 5.0, radius * 0.58)
			)
		8:
			for side in [-1.0, 1.0]:
				_cylinder(
					label + "_Financial_Mast",
					0.65,
					0.05,
					24.0,
					Vector3(p.x + side * radius * 0.30, roof_y + 12.0, p.z),
					steel,
					9
				)
			_architectural_shell(
				label + "_Financial_Crown_Beam",
				Vector3(p.x, roof_y + 2.0, p.z),
				radius * 1.5,
				radius * 0.7,
				2.2,
				steel
			)
		9:
			_cylinder(
				label + "_Crystal_Pyramid",
				radius * 0.48,
				0.0,
				12.0,
				Vector3(p.x, roof_y + 6.0, p.z),
				glass_roof,
				4
			)
		10:
			for spike in range(5):
				var angle := float(spike) * TAU / 5.0
				var spike_height := 10.0 + float((spike * 3) % 5) * 3.0
				var spike_position := Vector3(
					p.x + cos(angle) * radius * 0.35,
					roof_y + spike_height * 0.5,
					p.z + sin(angle) * radius * 0.35
				)
				_cylinder(label + "_Marina_Crown_Spire", 0.6, 0.04, spike_height, spike_position, steel, 8)
		11:
			_architectural_shell(
				label + "_Valley_Crown_Pavilion",
				Vector3(p.x - radius * 0.22, roof_y, p.z),
				radius * 1.1,
				radius * 0.9,
				3.0,
				glass_roof
			)
			_cylinder(
				label + "_Asymmetric_Observation_Mast",
				0.75,
				0.05,
				18.0,
				Vector3(p.x + radius * 0.36, roof_y + 9.0, p.z),
				steel,
				10
			)


func _build_named_city_malls() -> void:
	# Ten distinct multi-level mall landmarks built from custom facade meshes.
	# The repository currently has a boutique GLB, but no separate mall GLB asset;
	# these are purpose-built mall structures, not falsely relabelled boutique models.
	var mall_sites := [
		{
			"id": "AV-M01",
			"district": "Airport City",
			"name": "ANGEL GRAND MALL",
			"p": Vector3(-930, 0, 60),
			"w": 112.0,
			"d": 76.0
		},
		{
			"id": "AV-M02",
			"district": "Royal Heights",
			"name": "ROYAL CROWN MALL",
			"p": Vector3(650, 0, -300),
			"w": 104.0,
			"d": 72.0
		},
		{
			"id": "AV-M03",
			"district": "Shopping Capital",
			"name": "SKYLINE GALLERIA",
			"p": Vector3(1080, 0, -760),
			"w": 116.0,
			"d": 78.0
		},
		{
			"id": "AV-M04",
			"district": "Marina Bay",
			"name": "OCEAN PEARL MALL",
			"p": Vector3(-400, 0, 820),
			"w": 108.0,
			"d": 74.0
		},
		{
			"id": "AV-M05",
			"district": "Old Angel Town",
			"name": "IMPERIAL PLAZA",
			"p": Vector3(420, 0, 820),
			"w": 116.0,
			"d": 80.0
		},
		{
			"id": "AV-M06",
			"district": "Angel Valley Downtown",
			"name": "CITY CENTRE MALL",
			"p": Vector3(300, 0, -300),
			"w": 102.0,
			"d": 72.0
		},
		{
			"id": "AV-M07",
			"district": "Grand Business District",
			"name": "LUXURY AVENUE MALL",
			"p": Vector3(760, 0, 0),
			"w": 98.0,
			"d": 70.0
		},
		{
			"id": "AV-M08",
			"district": "Green Valley",
			"name": "GREEN VALLEY MALL",
			"p": Vector3(-900, 0, -450),
			"w": 110.0,
			"d": 74.0
		},
		{
			"id": "AV-M09",
			"district": "Grand Business District",
			"name": "DIAMOND SQUARE",
			"p": Vector3(-760, 0, 0),
			"w": 108.0,
			"d": 74.0
		},
		{
			"id": "AV-M10",
			"district": "Railway Quarter",
			"name": "GRAND METRO MALL",
			"p": Vector3(-500, 0, -1050),
			"w": 112.0,
			"d": 76.0
		}
	]
	var mall_glass_styles: Array[Material] = [
		_mat(Color(0.035, 0.20, 0.27), 0.52, 0.16),
		_mat(Color(0.055, 0.16, 0.22), 0.62, 0.13),
		_mat(Color(0.10, 0.24, 0.27), 0.42, 0.2),
		_mat(Color(0.08, 0.18, 0.30), 0.55, 0.17),
		_mat(Color(0.12, 0.22, 0.26), 0.48, 0.19),
		_mat(Color(0.035, 0.15, 0.24), 0.66, 0.14),
		_mat(Color(0.08, 0.25, 0.25), 0.38, 0.22),
		_mat(Color(0.11, 0.18, 0.31), 0.58, 0.16),
		_mat(Color(0.04, 0.22, 0.32), 0.50, 0.18),
		_mat(Color(0.14, 0.20, 0.23), 0.44, 0.20)
	]
	var atrium_width_scales := [0.82, 0.68, 0.90, 0.74, 0.92, 0.62, 0.78, 0.86, 0.70, 0.96]
	var atrium_depth_scales := [0.82, 0.90, 0.68, 0.76, 0.58, 0.94, 0.84, 0.64, 0.98, 0.72]
	var pavilion_width_scales := [0.48, 0.34, 0.58, 0.42, 0.64, 0.30, 0.52, 0.70, 0.38, 0.56]
	var pavilion_depth_scales := [0.48, 0.58, 0.34, 0.42, 0.62, 0.36, 0.72, 0.44, 0.60, 0.30]
	var canopy_width_scales := [0.42, 0.52, 0.36, 0.46, 0.60, 0.32, 0.56, 0.40, 0.48, 0.68]
	var mall_stone := _mat(Color(0.62, 0.61, 0.56), 0.08, 0.72)
	var mall_trim := _mat(Color(0.78, 0.57, 0.29), 0.35, 0.38)
	var parking_mark := _mat(Color(0.88, 0.84, 0.68), 0.0, 0.88)
	for i in range(mall_sites.size()):
		var site: Dictionary = mall_sites[i]
		var location_id := str(site["id"])
		var label := location_id + "_" + str(site["name"]).replace(" ", "_")
		var p: Vector3 = site["p"]
		var w: float = site["w"]
		var d: float = site["d"]
		var facade_glass: Material = mall_glass_styles[i % mall_glass_styles.size()]
		var facade_variant := i
		var atrium_width_scale: float = atrium_width_scales[facade_variant]
		var atrium_depth_scale: float = atrium_depth_scales[facade_variant]
		var mall_window_glass := SurfaceTool.new()
		var mall_window_frames := SurfaceTool.new()
		var parking_markings := SurfaceTool.new()
		for surface in [mall_window_glass, mall_window_frames, parking_markings]:
			surface.begin(Mesh.PRIMITIVE_TRIANGLES)
		_architectural_shell(label + "_Three_Level_Mall_Structure", p, w, d, 20.0, mall_stone)
		_architectural_shell(
			label + "_Glass_Atrium_Crown",
			p + Vector3(0, 20.0, 0),
			w * atrium_width_scale,
			d * atrium_depth_scale,
			8.0,
			facade_glass
		)
		_architectural_shell(
			label + "_Roof_Pavilion",
			p + Vector3(0, 28.0, 0),
			w * pavilion_width_scales[facade_variant],
			d * pavilion_depth_scales[facade_variant],
			4.0 + float(facade_variant % 2) * 1.5,
			roof_mat
		)
		for floor in range(3):
			var y := 3.2 + float(floor) * 7.0
			for side in [-1.0, 1.0]:
				for bay in range(7):
					var x := p.x + (float(bay) - 3.0) * w * 0.125
					_append_facade_window_surfaces(
						mall_window_glass,
						mall_window_frames,
						Vector3(x, p.y + y, p.z - side * (d * 0.5 + 0.08)),
						Vector3.RIGHT,
						Vector3.UP,
						w * 0.105,
						4.2
					)
			for side in [-1.0, 1.0]:
				for bay in range(5):
					var z := p.z + (float(bay) - 2.0) * d * 0.15
					_append_facade_window_surfaces(
						mall_window_glass,
						mall_window_frames,
						Vector3(p.x + side * (w * 0.5 + 0.08), p.y + y, z),
						Vector3.FORWARD,
						Vector3.UP,
						5.2,
						4.2
					)
		# Recessed grand entrance, canopy and paired architectural columns.
		_architectural_shell(
			label + "_Entrance_Portal",
			p + Vector3(0, 0.0, -d * 0.5 - 2.5),
			w * 0.34,
			5.0,
			11.0,
			mall_trim
		)
		for side in [-1.0, 1.0]:
			_cylinder(
				label + "_Entrance_Column",
				0.85,
				0.72,
				10.0,
				Vector3(p.x + side * w * 0.22, 5.0, p.z - d * 0.5 - 4.0),
				mall_stone,
				16
			)
		# A glass entrance canopy, illuminated storefront band and rooftop skylight give each mall a distinct profile.
		_plane(
			label + "_Grand_Entrance_Canopy",
			Vector2(
				w * canopy_width_scales[facade_variant],
				8.0 + float(facade_variant % 2) * 2.0
			),
			p + Vector3(0, 11.4, -d * 0.5 - 5.5),
			facade_glass
		)
		_architectural_shell(
			label + "_Atrium_Skylight", p + Vector3(0, 32.2, 0), w * 0.34, d * 0.34, 2.2, mall_trim
		)
		_architectural_shell(
			label + "_Service_Rooftop_Block",
			p + Vector3(w * 0.28, 29.0, d * 0.22),
			w * 0.12,
			d * 0.16,
			2.6,
			mall_stone
		)
		for fin_side in [-1.0, 1.0]:
			for fin_index in range(5 + facade_variant):
				var fin_x := p.x + ((float(fin_index) / float(4 + facade_variant) - 0.5) * w * 0.88)
				_append_quad_surface(
					mall_window_frames,
					Vector3(fin_x - 0.09, p.y + 1.0, p.z + fin_side * (d * 0.5 + 0.25)),
					Vector3(fin_x + 0.09, p.y + 1.0, p.z + fin_side * (d * 0.5 + 0.25)),
					Vector3(fin_x + 0.09, p.y + 27.0, p.z + fin_side * (d * 0.5 + 0.25)),
					Vector3(fin_x - 0.09, p.y + 27.0, p.z + fin_side * (d * 0.5 + 0.25))
				)
		for corner_x in [-1.0, 1.0]:
			for corner_z in [-1.0, 1.0]:
				_architectural_shell(
					label + "_Corner_Pier",
					p + Vector3(corner_x * (w * 0.5 - 1.6), 0.0, corner_z * (d * 0.5 - 1.6)),
					3.2,
					3.2,
					20.0 + float((facade_variant + int(corner_x + 1.0)) % 3) * 2.0,
					mall_trim if facade_variant % 2 == 0 else mall_stone
				)
		# Landscaped forecourt with pedestrian paving and clearly marked visitor parking.
		_plane(
			label + "_Front_Forecourt_Paving",
			Vector2(w * 0.9, 25.0),
			p + Vector3(0, 0.025, -d * 0.5 - 17.0),
			concrete
		)
		for bay in range(8):
			var bx := p.x + (float(bay) - 3.5) * w * 0.095
			var parking_z := p.z - d * 0.5 - 17.0
			_append_quad_surface(
				parking_markings,
				Vector3(bx - 0.11, 0.055, parking_z - 4.0),
				Vector3(bx - 0.11, 0.055, parking_z + 4.0),
				Vector3(bx + 0.11, 0.055, parking_z + 4.0),
				Vector3(bx + 0.11, 0.055, parking_z - 4.0)
			)
		for side in [-1.0, 1.0]:
			_tree(Vector3(p.x + side * w * 0.43, 0.0, p.z - d * 0.5 - 18.0), 0.72)
			_cylinder(
				label + "_Forecourt_Bollard",
				0.16,
				0.12,
				1.05,
				Vector3(p.x + side * w * 0.28, 0.52, p.z - d * 0.5 - 8.5),
				mall_trim,
				10
			)
		_add_batched_surfaces(
			label + "_Batched_Facade_Details",
			[mall_window_glass, mall_window_frames, parking_markings],
			[facade_glass, mall_trim, parking_mark]
		)
		var sign := Label3D.new()
		sign.name = label + "_Visible_Name_Sign"
		sign.text = str(site["name"])
		sign.font_size = 48
		sign.outline_size = 8
		sign.position = p + Vector3(0, 23.0, -d * 0.5 - 0.8)
		sign.modulate = Color(1.0, 0.88, 0.62)
		sign.pixel_size = 0.012
		var sign_material := StandardMaterial3D.new()
		sign_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		sign_material.albedo_color = sign.modulate
		sign_material.emission_enabled = true
		sign_material.emission = Color(0.8, 0.62, 0.32)
		sign_material.emission_energy_multiplier = 1.1
		sign.material_override = sign_material
		sign.add_to_group("city_landmark_mall")
		sign.set_meta("location_id", location_id)
		sign.set_meta("map_position", Vector2(p.x, p.z))
		add_child(sign)


func _build_jungle_wildlife() -> void:
	# Load the GLB wildlife models already packaged in wildlife.zip.
	# Models are instanced from memory; the source archive stays intact in the project.
	var archive := ZIPReader.new()
	var open_error := archive.open("res://wildlife.zip")
	if open_error != OK:
		push_warning("GCS wildlife archive could not be opened: %s" % open_error)
		return
	var habitats := [
		{"name": "Emerald_Rainforest_Clearings", "center": Vector3(-1380.0, 0.0, 520.0)},
		{"name": "Misty_River_Jungle", "center": Vector3(1380.0, 0.0, 520.0)},
		{"name": "Deep_Canopy_Sanctuary", "center": Vector3(-1380.0, 0.0, -520.0)},
		{"name": "Waterfall_Wildlife_Basin", "center": Vector3(1380.0, 0.0, -520.0)}
	]
	var species := [
		{"file": "elephant.glb", "count": 2, "scale": 1.0},
		{"file": "hippo.glb", "count": 2, "scale": 0.9},
		{"file": "lion.glb", "count": 2, "scale": 0.85},
		{"file": "rhino.glb", "count": 2, "scale": 0.9},
		{"file": "giraffe.glb", "count": 1, "scale": 0.85},
		{"file": "zebra.glb", "count": 2, "scale": 0.85},
		{"file": "fox.glb", "count": 2, "scale": 0.7}
	]
	var loaded_scenes: Dictionary = {}
	for animal in species:
		var file_path := "wildlife/" + str(animal["file"])
		var bytes: PackedByteArray = archive.read_file(file_path)
		if bytes.is_empty():
			push_warning("Missing wildlife model in archive: " + file_path)
			continue
		var gltf := GLTFDocument.new()
		var state := GLTFState.new()
		var parse_error := gltf.append_from_buffer(bytes, "res://wildlife/", state)
		if parse_error != OK:
			push_warning("Could not import wildlife model: " + file_path)
			continue
		var animal_scene := gltf.generate_scene(state)
		if animal_scene != null:
			loaded_scenes[str(animal["file"])] = animal_scene
	archive.close()
	var animal_index := 0
	for animal in species:
		var key := str(animal["file"])
		if not loaded_scenes.has(key):
			continue
		var habitat: Dictionary = habitats[animal_index % habitats.size()]
		var center: Vector3 = habitat["center"]
		for instance_index in range(int(animal["count"])):
			var angle := float(animal_index * 2 + instance_index) * 2.399963
			var radius := 22.0 + float((animal_index * 13 + instance_index * 7) % 34)
			var position := center + Vector3(cos(angle) * radius, 0.0, sin(angle) * radius)
			var root := Node3D.new()
			root.name = str(habitat["name"]) + "_" + key.get_basename() + "_%02d" % instance_index
			root.position = position
			root.rotation.y = angle
			root.scale = Vector3.ONE * float(animal["scale"])
			var model: Node3D = loaded_scenes[key].duplicate() as Node3D
			if model != null:
				root.add_child(model)
				add_child(root)
			animal_index += 1


func _build_city_utility_and_public_details() -> void:
	# City-scale visual finishing: power distribution, signals, bus shelters,
	# planted medians, road signs and pedestrian furniture.
	var pole_mat := _mat(Color(0.20, 0.22, 0.22), 0.42, 0.58)
	var wire_mat := _mat(Color(0.075, 0.082, 0.085), 0.18, 0.72)
	var signal_red := _mat(Color(0.62, 0.035, 0.025), 0.0, 0.35)
	var signal_amber := _mat(Color(0.85, 0.38, 0.025), 0.0, 0.35)
	var signal_green := _mat(Color(0.025, 0.48, 0.12), 0.0, 0.35)
	var sign_blue := _mat(Color(0.035, 0.16, 0.28), 0.12, 0.48)
	var bench_wood := _mat(Color(0.31, 0.18, 0.095), 0.0, 0.84)
	# Power poles follow selected avenues; cross arms and insulators create a
	# readable utility silhouette using a few shared mobile-friendly mesh batches.
	var pole_transforms: Array[Transform3D] = []
	var arm_transforms: Array[Transform3D] = []
	var insulator_transforms: Array[Transform3D] = []
	var wire_transforms: Array[Transform3D] = []
	var horizontal_basis := Basis(Vector3.BACK, PI * 0.5)
	for road_z in [-560.0, -420.0, -280.0, -140.0, 0.0, 140.0, 280.0, 420.0, 560.0]:
		for x in range(-980, 981, 140):
			pole_transforms.append(
				Transform3D(Basis.IDENTITY, Vector3(float(x), 5.25, road_z + 13.0))
			)
			arm_transforms.append(
				Transform3D(horizontal_basis, Vector3(float(x), 9.1, road_z + 13.0))
			)
			for side in [-1.0, 0.0, 1.0]:
				insulator_transforms.append(
					Transform3D(
						Basis.IDENTITY, Vector3(float(x) + side * 1.25, 9.45, road_z + 13.0)
					)
				)
		for x in range(-980, 841, 140):
			for wire_side in [-1.0, 0.0, 1.0]:
				wire_transforms.append(
					Transform3D(
						horizontal_basis,
						Vector3(float(x) + 70.0, 9.5, road_z + 13.0 + wire_side * 1.25)
					)
				)
	var pole_mesh := CylinderMesh.new()
	pole_mesh.bottom_radius = 0.20
	pole_mesh.top_radius = 0.13
	pole_mesh.height = 10.5
	pole_mesh.radial_segments = 9
	var arm_mesh := CylinderMesh.new()
	arm_mesh.bottom_radius = 0.12
	arm_mesh.top_radius = 0.12
	arm_mesh.height = 3.4
	arm_mesh.radial_segments = 8
	var insulator_mesh := CylinderMesh.new()
	insulator_mesh.bottom_radius = 0.10
	insulator_mesh.top_radius = 0.08
	insulator_mesh.height = 0.55
	insulator_mesh.radial_segments = 7
	var wire_mesh := CylinderMesh.new()
	wire_mesh.bottom_radius = 0.035
	wire_mesh.top_radius = 0.035
	wire_mesh.height = 140.0
	wire_mesh.radial_segments = 5
	_add_multimesh_instances("City_Electric_Utility_Poles", pole_mesh, pole_mat, pole_transforms)
	_add_multimesh_instances("City_Utility_Cross_Arms", arm_mesh, pole_mat, arm_transforms)
	_add_multimesh_instances(
		"City_Utility_Insulators", insulator_mesh, concrete, insulator_transforms
	)
	_add_multimesh_instances("City_Utility_Overhead_Wires", wire_mesh, wire_mat, wire_transforms)
	# Traffic signals at key central junctions, with three distinct signal lenses.
	for x in [-420.0, -140.0, 140.0, 420.0]:
		for z in [-420.0, -140.0, 140.0, 420.0]:
			for corner in [-1.0, 1.0]:
				var sx: float = x + corner * 8.0
				var sz: float = z - 8.0
				_cylinder("Traffic_Signal_Pole", 0.13, 0.10, 5.8, Vector3(sx, 2.9, sz), pole_mat, 8)
				_architectural_shell(
					"Traffic_Signal_Housing", Vector3(sx, 4.9, sz), 0.72, 0.48, 1.8, roof_mat
				)
				var red := _sphere(
					"Traffic_Light_Red_Lens",
					0.16,
					Vector3(sx, 5.52, sz - 0.27),
					signal_red,
					Vector3(1.0, 1.0, 0.45)
				)
				var amber := _sphere(
					"Traffic_Light_Amber_Lens",
					0.16,
					Vector3(sx, 5.02, sz - 0.27),
					signal_amber,
					Vector3(1.0, 1.0, 0.45)
				)
				var green := _sphere(
					"Traffic_Light_Green_Lens",
					0.16,
					Vector3(sx, 4.52, sz - 0.27),
					signal_green,
					Vector3(1.0, 1.0, 0.45)
				)
				_register_traffic_signal(red, amber, green)
	# Bus shelters and street-name boards make the main avenues feel inhabited.
	for i in range(12):
		var x := -770.0 + float(i) * 140.0
		var z := 600.0 if i % 2 == 0 else -600.0
		_architectural_shell(
			"Angel_Valley_Bus_Shelter_Base_%02d" % i, Vector3(x, 0.0, z), 8.0, 3.0, 2.7, concrete
		)
		_plane("Bus_Shelter_Glass_Side", Vector2(2.5, 2.3), Vector3(x - 3.8, 1.45, z), glass)
		_plane("Bus_Shelter_Roof", Vector2(9.0, 4.0), Vector3(x, 2.95, z), roof_mat)
		_architectural_shell(
			"Bus_Stop_Name_Board", Vector3(x + 5.0, 2.2, z), 0.35, 0.3, 2.4, sign_blue
		)
	# Extra benches and planters along the civic and riverfront promenades.
	for i in range(24):
		var x := -520.0 + float(i) * 45.0
		var z := 735.0 if i % 2 == 0 else 665.0
		_cylinder("Riverfront_Bench_Seat", 0.11, 0.11, 2.8, Vector3(x, 0.62, z), bench_wood, 9)
		_cylinder(
			"Riverfront_Bench_Back", 0.09, 0.09, 2.8, Vector3(x, 1.18, z + 0.25), bench_wood, 9
		)
		_cylinder("Riverfront_Planter", 0.8, 0.72, 0.75, Vector3(x + 12.0, 0.38, z), concrete, 12)
		_tree(Vector3(x + 12.0, 0.75, z), 0.48)
	# Decorative avenue medians with palms and low planting.
	for z in [-560.0, 560.0]:
		_plane("Landscaped_Avenue_Median", Vector2(980.0, 2.2), Vector3(0, 0.04, z), foliage[1])
		for x in range(-450, 451, 90):
			_tree(Vector3(float(x), 0.08, z), 0.58)
	# Roadside reflective direction boards.
	for i in range(16):
		var x := -840.0 + float(i) * 112.0
		var z := -585.0 if i % 2 == 0 else 585.0
		_cylinder("Road_Sign_Post", 0.10, 0.08, 3.4, Vector3(x, 1.7, z), pole_mat, 8)
		_architectural_shell("Road_Direction_Sign", Vector3(x, 3.15, z), 2.8, 0.22, 0.85, sign_blue)


func _build_citywide_night_accents() -> void:
	# Emissive accent markers add a readable night-time city identity without
	# spawning hundreds of real-time lights on low-memory mobile devices.
	var glow_material := StandardMaterial3D.new()
	glow_material.albedo_color = Color(0.95, 0.66, 0.28)
	glow_material.emission_enabled = true
	glow_material.emission = Color(1.0, 0.42, 0.12)
	glow_material.emission_energy_multiplier = 1.35
	glow_material.roughness = 0.32
	var marker_mesh := SphereMesh.new()
	marker_mesh.radius = 0.16
	marker_mesh.height = 0.32
	marker_mesh.radial_segments = 7
	marker_mesh.rings = 4
	var markers := MultiMesh.new()
	markers.transform_format = MultiMesh.TRANSFORM_3D
	markers.mesh = marker_mesh
	var marker_positions: Array[Vector3] = []
	for x in [-1650.0, -1100.0, -550.0, 0.0, 550.0, 1100.0, 1650.0]:
		for z in [-1650.0, -1100.0, -550.0, 0.0, 550.0, 1100.0, 1650.0]:
			marker_positions.append(Vector3(x, 0.32, z))
	markers.instance_count = marker_positions.size()
	for i in range(marker_positions.size()):
		markers.set_instance_transform(i, Transform3D(Basis.IDENTITY, marker_positions[i]))
	var marker_node := MultiMeshInstance3D.new()
	marker_node.name = "Citywide_Emissive_Night_Intersection_Markers"
	marker_node.multimesh = markers
	marker_node.material_override = glow_material
	add_child(marker_node)
	# Small skyline beacons are emissive meshes, not expensive per-tower lights.
	var beacon_mesh := SphereMesh.new()
	beacon_mesh.radius = 0.42
	beacon_mesh.height = 0.84
	beacon_mesh.radial_segments = 8
	beacon_mesh.rings = 4
	var beacon_multi := MultiMesh.new()
	beacon_multi.transform_format = MultiMesh.TRANSFORM_3D
	beacon_multi.mesh = beacon_mesh
	var beacon_positions: Array[Vector3] = []
	for i in range(22):
		var x := -1370.0 + float((i * 19) % 2740)
		var z := -1360.0 + float((i * 37) % 2720)
		var h := 48.0 + float((i * 17) % 8) * 13.0
		beacon_positions.append(Vector3(x, h + 8.2, z))
	beacon_multi.instance_count = beacon_positions.size()
	for i in range(beacon_positions.size()):
		beacon_multi.set_instance_transform(i, Transform3D(Basis.IDENTITY, beacon_positions[i]))
	var beacon_node := MultiMeshInstance3D.new()
	beacon_node.name = "Skyline_Emissive_Rooftop_Beacons"
	beacon_node.multimesh = beacon_multi
	beacon_node.material_override = glow_material
	add_child(beacon_node)


func _build_outer_village_hamlets() -> void:
	# Four rural hamlets extend the village beyond the original southern roadside row.
	# Each cluster has 18 varied homes, a dirt lane, wells, crop plots and shade trees.
	var mud_wall := _mat(Color(0.56, 0.39, 0.25), 0.0, 0.98)
	var lime_wall := _mat(Color(0.72, 0.64, 0.45), 0.0, 0.96)
	var thatch := _mat(Color(0.34, 0.23, 0.12), 0.0, 1.0)
	var dirt := _mat(Color(0.31, 0.24, 0.15), 0.0, 1.0)
	var field := _mat(Color(0.22, 0.34, 0.12), 0.0, 1.0)
	var hamlets := [
		Vector3(-1460.0, 0.0, 520.0),
		Vector3(1460.0, 0.0, 520.0),
		Vector3(-1460.0, 0.0, -650.0),
		Vector3(1460.0, 0.0, -650.0)
	]
	var home_index := 0
	for hamlet_index in range(hamlets.size()):
		var center: Vector3 = hamlets[hamlet_index]
		_plane(
			"Village_Hamlet_Main_Dirt_Lane",
			Vector2(210.0, 7.0),
			center + Vector3(0, -0.045, 0),
			dirt
		)
		for row in range(3):
			for col in range(6):
				var side := -1.0 if row % 2 == 0 else 1.0
				var px := center.x - 82.0 + float(col) * 32.0
				var pz := center.z + side * (13.0 + float(row) * 12.0)
				var wall: Material = mud_wall if (home_index + hamlet_index) % 2 == 0 else lime_wall
				var width := 10.5 + float(home_index % 3) * 1.1
				var depth := 9.5 + float((home_index + 1) % 3) * 0.9
				_architectural_shell(
					"Village_Hamlet_Home_%03d_Mud_Plaster" % home_index,
					Vector3(px, 0, pz),
					width,
					depth,
					4.2,
					wall
				)
				_quad_mesh(
					"Village_Hamlet_Home_%03d_Thatch_Roof" % home_index,
					Vector3(px - width * 0.58, 4.1, pz - depth * 0.58),
					Vector3(px + width * 0.58, 4.1, pz - depth * 0.58),
					Vector3(px + width * 0.05, 6.8, pz),
					Vector3(px - width * 0.05, 6.8, pz),
					thatch
				)
				_quad_mesh(
					"Village_Hamlet_Home_%03d_Back_Roof" % home_index,
					Vector3(px + width * 0.58, 4.1, pz + depth * 0.58),
					Vector3(px - width * 0.58, 4.1, pz + depth * 0.58),
					Vector3(px - width * 0.05, 6.8, pz),
					Vector3(px + width * 0.05, 6.8, pz),
					thatch
				)
				_quad_mesh(
					"Village_Hamlet_Home_%03d_Door" % home_index,
					Vector3(px - 0.55, 0, pz - depth * 0.5 - 0.05),
					Vector3(px + 0.55, 0, pz - depth * 0.5 - 0.05),
					Vector3(px + 0.55, 2.1, pz - depth * 0.5 - 0.05),
					Vector3(px - 0.55, 2.1, pz - depth * 0.5 - 0.05),
					roof_mat
				)
				_facade_window(
					"Village_Hamlet_Home_%03d_Window" % home_index,
					Vector3(px + 2.5, 2.6, pz - depth * 0.5 - 0.06),
					Vector3.RIGHT,
					Vector3.UP,
					1.2,
					1.0,
					glass
				)
				home_index += 1
		# Community well, crop plots and a shared shade tree.
		_cylinder(
			"Village_Common_Well_Stone_Rim",
			1.8,
			1.55,
			1.2,
			center + Vector3(0, 0.6, 42.0),
			concrete,
			14
		)
		_cylinder(
			"Village_Common_Well_Water",
			1.25,
			1.25,
			0.12,
			center + Vector3(0, 1.22, 42.0),
			water,
			14
		)
		for plot in range(4):
			var field_pos := center + Vector3(-76.0 + float(plot) * 48.0, -0.08, 66.0)
			_plane("Village_Crop_Field_Plot", Vector2(38.0, 28.0), field_pos, field)
			for furrow in range(6):
				_plane(
					"Village_Crop_Furrow",
					Vector2(0.18, 24.0),
					field_pos + Vector3(-15.0 + float(furrow) * 6.0, 0.025, 0),
					dirt
				)
		_tree(center + Vector3(0, 0, 52.0), 1.25)


func _build_citywide_road_connections() -> void:
	# Continuous arterial grid links downtown, outer neighbourhoods, village,
	# airport, rail hub, harbour, forest access and the perimeter bypass.
	var arterial := _mat(Color(0.065, 0.073, 0.080), 0.0, 0.93)
	var boulevard := _mat(Color(0.052, 0.060, 0.067), 0.0, 0.9)
	var sidewalk := _mat(Color(0.50, 0.51, 0.48), 0.0, 0.88)
	# North-south arterial roads connect the 24 outer residential sectors.
	for x in [-1650.0, -1100.0, -550.0, 0.0, 550.0, 1100.0, 1650.0]:
		_road_strip("Citywide_North_South_Arterial", Vector3(x, -0.045, 0.0), 3650.0, 17.0, false)
	# East-west arterial roads tie the residential sectors into one continuous grid.
	for z in [-1650.0, -1050.0, -550.0, 0.0, 550.0, 1050.0, 1650.0]:
		_road_strip("Citywide_East_West_Arterial", Vector3(0.0, -0.045, z), 3650.0, 17.0, true)
	# Wider boulevard spines link the civic core with the airport and old town.
	_road_strip("Airport_City_Boulevard", Vector3(-1100.0, -0.035, 0.0), 2350.0, 23.0, false)
	_road_strip("Railway_Central_Boulevard", Vector3(0.0, -0.035, -900.0), 3650.0, 21.0, true)
	_road_strip("Old_Town_Village_Boulevard", Vector3(0.0, -0.035, 820.0), 3650.0, 23.0, true)
	# Two rural connectors run from the outer town into the four village hamlets.
	for x in [-1460.0, 1460.0]:
		_road_strip("Village_Hamlet_Connector", Vector3(x, -0.04, 650.0), 1200.0, 12.0, false)
		_road_strip("Village_Farm_Access_Road", Vector3(x, -0.045, 1040.0), 620.0, 9.0, true)
	# Harbour access road and a coastal service loop.
	_road_strip("Angel_Bay_Harbour_Access", Vector3(820.0, -0.035, 950.0), 760.0, 16.0, false)
	_road_strip("Angel_Bay_Coastal_Service_Road", Vector3(0.0, -0.04, 1210.0), 1900.0, 12.0, true)
	# Bridge decks and approach ramps align with the river crossings.
	for bridge_x in [-560.0, -140.0, 280.0, 560.0]:
		_road_strip(
			"River_Crossing_Bridge_Road_Deck", Vector3(bridge_x, 6.12, 700.0), 112.0, 19.0, false
		)
		_build_road_ramp("River_Bridge_South_Ramp", bridge_x, 584.0, 0.02, 644.0, 6.12)
		_build_road_ramp("River_Bridge_North_Ramp", bridge_x, 756.0, 6.12, 816.0, 0.02)
		_add_road_box_collision(
			"River_Bridge_Deck_Collision", Vector3(bridge_x, 6.0, 700.0), Vector3(34.0, 0.55, 112.0)
		)
	# Access spurs tie the ring bypass to the arterial grid at all four sides.
	for x in [-1650.0, -1100.0, -550.0, 0.0, 550.0, 1100.0, 1650.0]:
		_road_strip("North_Bypass_City_Entry", Vector3(x, -0.02, -1810.0), 180.0, 15.0, false)
		_road_strip("South_Bypass_City_Entry", Vector3(x, -0.02, 1810.0), 180.0, 15.0, false)
	for z in [-1650.0, -1100.0, -550.0, 0.0, 550.0, 1100.0, 1650.0]:
		_road_strip("West_Bypass_City_Entry", Vector3(-1810.0, -0.02, z), 180.0, 15.0, true)
		_road_strip("East_Bypass_City_Entry", Vector3(1810.0, -0.02, z), 180.0, 15.0, true)
	# Reflective edge markers and planted medians distinguish major boulevards.
	for z in [-900.0,820.0]:
		for x in range(-1750,1751,70):
			_cylinder("Boulevard_Reflective_Road_Stud",0.12,0.08,0.10,Vector3(float(x),0.06,z),lamp_glow,8)
		_plane("Boulevard_Landscaped_Median",Vector2(3500.0,1.3),Vector3(0.0,0.035,z),foliage[1])


func _build_city_update_towers_and_ad_screens() -> void:
	# Temporary Update 2 vote kiosks: all kiosks share one device-level vote record.
	var vote_manager := Node.new()
	vote_manager.name = "GCSUpdateVoteManager"
	var vote_script := load("res://scripts/world/gcs_update_vote_manager.gd") as Script
	if vote_script != null:
		vote_manager.set_script(vote_script)
		add_child(vote_manager)
	else:
		push_warning("GCS update vote manager script is missing; display towers remain visual-only.")

	var tower_sites := [
		Vector3(-900.0, 0.0, 180.0),
		Vector3(900.0, 0.0, 180.0),
		Vector3(-900.0, 0.0, -900.0),
		Vector3(900.0, 0.0, -900.0)
	]
	for i in range(tower_sites.size()):
		var site: Vector3 = tower_sites[i]
		var tower := Node3D.new()
		tower.name = "Temporary_GCS_Update_Vote_Tower_%02d" % (i + 1)
		tower.position = site
		add_child(tower)
		var base_mat := _mat(Color(0.075, 0.095, 0.12), 0.62, 0.34)
		var frame_mat := _mat(Color(0.28, 0.34, 0.39), 0.78, 0.28)
		var screen_mat := StandardMaterial3D.new()
		screen_mat.albedo_color = Color(0.015, 0.035, 0.055)
		screen_mat.emission_enabled = true
		screen_mat.emission = Color(0.025, 0.16, 0.24)
		screen_mat.emission_energy_multiplier = 1.4
		_add_city_display_box(
			tower, "Tower_Podium", Vector3(10.0, 1.0, 8.0), Vector3(0.0, 0.5, 0.0), base_mat
		)
		_add_city_display_box(
			tower, "Tower_Mast", Vector3(0.9, 12.0, 0.9), Vector3(0.0, 7.0, 0.0), frame_mat
		)
		_add_city_display_box(
			tower,
			"Display_Frame",
			Vector3(13.5, 8.2, 0.85),
			Vector3(0.0, 13.0, -0.7),
			frame_mat
		)
		var update_display := _add_city_display_box(
			tower,
			"Update_Display",
			Vector3(12.7, 7.4, 0.18),
			Vector3(0.0, 13.0, -1.18),
			screen_mat
		)
		var title := Label3D.new()
		title.name = "Update_Tower_Title"
		title.text = "GCS UPDATE\nCOMMUNITY VOTE"
		title.position = Vector3(0.0, 13.2, -1.31)
		title.font_size = 72
		title.pixel_size = 0.012
		title.modulate = Color(0.58, 0.91, 1.0)
		title.outline_size = 8
		title.billboard = BaseMaterial3D.BILLBOARD_DISABLED
		tower.add_child(title)
		_attach_city_media_screen(
			tower, "gcs_update_tower_%02d" % (i + 1), update_display, title
		)
		var subtitle := Label3D.new()
		subtitle.text = "COME CLOSE TO VOTE"
		subtitle.position = Vector3(0.0, 8.25, -1.28)
		subtitle.font_size = 34
		subtitle.pixel_size = 0.012
		subtitle.modulate = Color(1.0, 0.82, 0.48)
		tower.add_child(subtitle)
		var area := Area3D.new()
		area.name = "Vote_Interaction_Range"
		area.position = Vector3(0.0, 1.0, 0.0)
		area.collision_layer = 0
		area.collision_mask = 1
		area.monitoring = true
		area.monitorable = false
		var proximity := CollisionShape3D.new()
		var sphere := SphereShape3D.new()
		sphere.radius = 5.5
		proximity.shape = sphere
		area.add_child(proximity)
		tower.add_child(area)
		if vote_manager.has_method("register_terminal"):
			vote_manager.call("register_terminal", area)

	# Large roadside LED advertising pylons, styled as permanent city media buildings.
	var ad_sites := [
		Vector3(-820.0, 0.0, -250.0),
		Vector3(820.0, 0.0, -250.0),
		Vector3(-820.0, 0.0, 650.0),
		Vector3(820.0, 0.0, 650.0),
		Vector3(-220.0, 0.0, -820.0),
		Vector3(500.0, 0.0, 250.0),
		Vector3(1380.0, 0.0, -1000.0),
		Vector3(-1080.0, 0.0, -650.0),
		Vector3(-1700.0, 0.0, -1840.0),
		Vector3(930.0, 0.0, 1040.0),
		Vector3(1640.0, 0.0, 460.0),
		Vector3(-650.0, 0.0, 700.0)
	]
	var ad_lines := [
		"ANGEL VALLEY\nCITY LIFE",
		"GCS\nGRAND CITY STORIES",
		"DISCOVER\nANGEL VALLEY",
		"PK GAMES\nCITY MEDIA",
		"DOWNTOWN\nANGEL VALLEY",
		"GRAND BUSINESS\nDISTRICT",
		"SHOPPING\nCAPITAL",
		"ANGEL GRAND\nMALL",
		"ANGEL VALLEY\nNORTH GATE",
		"MARINA BAY\nWATERFRONT",
		"INDUSTRIAL\nVALLEY",
		"OCEAN DRIVE\nMARINA"
	]
	var ad_screen_ids := [
		"roadside_led_01",
		"roadside_led_02",
		"roadside_led_03",
		"roadside_led_04",
		"downtown_led_01",
		"business_district_led_01",
		"shopping_capital_led_01",
		"angel_grand_mall_led_01",
		"north_highway_led_01",
		"waterfront_led_01",
		"industrial_gate_led_01",
		"marina_drive_led_01"
	]
	var screen_widths := [17.0, 14.0, 16.0, 18.0, 15.0, 17.0, 13.0, 16.0, 18.0, 14.0, 17.0, 12.0]
	var screen_heights := [9.0, 8.0, 9.0, 10.0, 8.5, 9.0, 8.0, 9.0, 10.0, 8.0, 9.0, 7.5]
	var led_colors := [
		Color(0.02, 0.18, 0.27),
		Color(0.20, 0.07, 0.025),
		Color(0.04, 0.16, 0.09),
		Color(0.15, 0.06, 0.19),
		Color(0.025, 0.12, 0.25),
		Color(0.15, 0.08, 0.025),
		Color(0.02, 0.19, 0.17),
		Color(0.18, 0.035, 0.075),
		Color(0.06, 0.10, 0.25),
		Color(0.02, 0.15, 0.19),
		Color(0.15, 0.07, 0.025),
		Color(0.09, 0.06, 0.20)
	]
	for i in range(ad_sites.size()):
		var site: Vector3 = ad_sites[i]
		var ad := Node3D.new()
		ad.name = "GCS_City_Media_Display_%02d" % (i + 1)
		ad.position = site
		add_child(ad)
		var concrete_mat := _mat(Color(0.24, 0.27, 0.29), 0.28, 0.72)
		var steel_mat := _mat(Color(0.12, 0.15, 0.18), 0.72, 0.34)
		var led_mat := StandardMaterial3D.new()
		led_mat.albedo_color = Color(0.012, 0.025, 0.04)
		led_mat.emission_enabled = true
		led_mat.emission = led_colors[i]
		led_mat.emission_energy_multiplier = 1.6
		_add_city_display_box(
			ad,
			"Media_Building_Base",
			Vector3(18.0, 5.0, 9.0),
			Vector3(0.0, 2.5, 0.0),
			concrete_mat
		)
		_add_city_display_box(
			ad,
			"Media_Building_Tower",
			Vector3(13.0, 11.0, 7.0),
			Vector3(0.0, 10.5, 0.0),
			steel_mat
		)
		var screen_width: float = screen_widths[i]
		var screen_height: float = screen_heights[i]
		_add_city_display_box(
			ad,
			"LED_Advertising_Frame",
			Vector3(screen_width + 1.0, screen_height + 1.0, 0.8),
			Vector3(0.0, 13.0, -4.0),
			steel_mat
		)
		var led_screen := _add_city_display_box(
			ad,
			"LED_Advertising_Screen",
			Vector3(screen_width, screen_height, 0.16),
			Vector3(0.0, 13.0, -4.48),
			led_mat
		)
		var ad_label := Label3D.new()
		ad_label.name = "Advertising_Message"
		ad_label.text = ad_lines[i]
		ad_label.position = Vector3(0.0, 13.0, -4.60)
		ad_label.font_size = 78
		ad_label.pixel_size = 0.012
		ad_label.modulate = Color(0.92, 0.96, 1.0)
		ad_label.outline_size = 10
		ad.add_child(ad_label)
		_attach_city_media_screen(ad, ad_screen_ids[i], led_screen, ad_label)


func _attach_city_media_screen(
	parent: Node3D, screen_id: String, surface: MeshInstance3D, label: Label3D
) -> void:
	var media_script := load("res://scripts/world/gcs_city_media_screen.gd") as Script
	if media_script == null:
		push_error("GCS city media screen controller is missing.")
		return
	var controller := Node3D.new()
	controller.name = "CityMediaScreen"
	controller.set_script(media_script)
	controller.set("screen_id", screen_id)
	controller.set("surface_path", NodePath("../" + str(surface.name)))
	controller.set("label_path", NodePath("../" + str(label.name)))
	parent.add_child(controller)


func _add_city_display_box(
	parent: Node3D,
	label: String,
	dimensions: Vector3,
	local_position: Vector3,
	material: Material
) -> MeshInstance3D:
	var mesh := BoxMesh.new()
	mesh.size = dimensions
	var visual := MeshInstance3D.new()
	visual.name = label
	visual.mesh = mesh
	visual.material_override = material
	visual.position = local_position
	parent.add_child(visual)
	return visual
