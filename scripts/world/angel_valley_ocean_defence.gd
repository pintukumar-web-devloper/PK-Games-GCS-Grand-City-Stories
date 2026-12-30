extends Node3D
## Angel Valley outer ocean, naval district and air-force station.
## Lightweight shared meshes/materials keep the distant military world affordable on Android.

@export var build_on_ready := true
var ocean_material: ShaderMaterial
var hull_material: StandardMaterial3D
var deck_material: StandardMaterial3D
var navy_trim: StandardMaterial3D
var runway_material: StandardMaterial3D
var aircraft_material: StandardMaterial3D
var glass_material: StandardMaterial3D

func _ready() -> void:
	if build_on_ready:
		build_outer_defence_world()

func build_outer_defence_world() -> void:
	_make_materials()
	_build_surrounding_ocean()
	_build_naval_base()
	_build_naval_fleet()
	_build_imported_civilian_boats()
	_build_missouri_flight_deck()
	_build_air_force_station()
	_build_aircraft()

func _make_materials() -> void:
	var shader := Shader.new()
	shader.code = """
shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back, diffuse_burley, specular_schlick_ggx;
uniform vec4 deep_color : source_color = vec4(0.012, 0.105, 0.16, 1.0);
uniform vec4 shallow_color : source_color = vec4(0.035, 0.31, 0.36, 1.0);
uniform float wave_scale = 0.018;
uniform float wave_speed = 0.22;
void vertex() {
	float t = TIME * wave_speed;
	float w1 = sin(VERTEX.x * wave_scale + t) * 0.34;
	float w2 = cos(VERTEX.z * wave_scale * 1.7 - t * 1.3) * 0.22;
	float w3 = sin((VERTEX.x + VERTEX.z) * wave_scale * 0.7 + t * 0.6) * 0.16;
	VERTEX.y += w1 + w2 + w3;
}
void fragment() {
	float t = TIME * 0.12;
	float bands = sin(UV.x * 145.0 + UV.y * 88.0 + t) * 0.5 + 0.5;
	float broad = sin(UV.x * 24.0 - UV.y * 17.0 - t * 1.8) * 0.5 + 0.5;
	vec3 water = mix(deep_color.rgb, shallow_color.rgb, clamp(broad * 0.42 + bands * 0.12, 0.0, 0.7));
	float glint = smoothstep(0.91, 0.995, bands * 0.55 + broad * 0.45);
	ALBEDO = water + vec3(0.24, 0.34, 0.36) * glint * 0.18;
	ROUGHNESS = 0.19;
	METALLIC = 0.12;
	SPECULAR = 0.8;
}
"""
	ocean_material = ShaderMaterial.new()
	ocean_material.shader = shader
	hull_material = _mat(Color(0.075, 0.105, 0.13), 0.52, 0.42)
	deck_material = _mat(Color(0.34, 0.38, 0.39), 0.28, 0.62)
	navy_trim = _mat(Color(0.78, 0.79, 0.73), 0.32, 0.48)
	runway_material = _mat(Color(0.075, 0.085, 0.09), 0.0, 0.92)
	aircraft_material = _mat(Color(0.34, 0.40, 0.40), 0.55, 0.38)
	glass_material = _mat(Color(0.035, 0.16, 0.21), 0.45, 0.18)

func _mat(color: Color, metallic: float, roughness: float) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.metallic = metallic
	m.roughness = roughness
	return m

func _build_surrounding_ocean() -> void:
	# The existing Angel Bay remains in place; these outer panels extend the sea
	# around the north, east and west edges without covering the playable city.
	_water_panel("North_Outer_Ocean", Vector2(4400, 520), Vector3(0, -1.1, -2180))
	_water_panel("East_Outer_Ocean", Vector2(520, 3900), Vector3(2180, -1.1, 0))
	_water_panel("West_Outer_Ocean", Vector2(520, 3900), Vector3(-2180, -1.1, 0))
	_water_panel("South_Outer_Ocean", Vector2(4400, 420), Vector3(0, -1.1, 2180))
	# A distant horizon rim gives the playable bay a clear open-water boundary.
	for x in [-2050.0, 0.0, 2050.0]:
		_water_panel("Outer_Horizon_Water", Vector2(700, 280), Vector3(x, -1.3, 2460))
	for z in [-1900.0, 0.0, 1900.0]:
		_water_panel("Outer_Horizon_Water", Vector2(280, 700), Vector3(2460, -1.3, z))

func _water_panel(label: String, size: Vector2, pos: Vector3) -> void:
	var mesh := PlaneMesh.new()
	mesh.size = size
	mesh.subdivide_width = 64
	mesh.subdivide_depth = 32
	var node := MeshInstance3D.new()
	node.name = label
	node.mesh = mesh
	node.material_override = ocean_material
	node.position = pos
	add_child(node)

func _build_naval_base() -> void:
	# Coastal naval station on the eastern shore, separate from the civilian harbour.
	var base := Node3D.new()
	base.name = "Angel_Valley_Naval_Station"
	base.position = Vector3(1510, 0, 880)
	add_child(base)
	_box(base, "Naval_Quay", Vector3(0, 0.25, 0), Vector3(330, 1.2, 92), deck_material)
	_box(base, "Naval_Operations_HQ", Vector3(-95, 10, -52), Vector3(58, 20, 38), navy_trim)
	_box(base, "HQ_Glass_Front", Vector3(-95, 11, -32.2), Vector3(48, 12, 0.6), glass_material)
	_box(base, "Naval_Control_Tower", Vector3(70, 17, -54), Vector3(16, 34, 16), navy_trim)
	_box(base, "Control_Tower_Glass", Vector3(70, 30, -45), Vector3(14, 8, 0.7), glass_material)
	_box(base, "Maintenance_Hangar", Vector3(145, 8, -55), Vector3(66, 16, 52), deck_material)
	_box(base, "Hangar_Roof", Vector3(145, 16.4, -55), Vector3(70, 1.4, 56), hull_material)
	for x in [-140.0, -70.0, 0.0, 70.0, 140.0]:
		_cylinder(base, "Quay_Mooring_Pylon", 0.75, 0.75, 8, Vector3(x, -2.6, 37), hull_material)
	_box(base, "Naval_Access_Road", Vector3(0, 0.05, -112), Vector3(330, 0.2, 18), runway_material)
	_box(base, "Station_Entrance_Gate", Vector3(0, 3.5, -128), Vector3(34, 7, 1.2), navy_trim)
	for x in [-14.0, 14.0]:
		_cylinder(base, "Gate_Pillar", 1.4, 1.4, 8, Vector3(x, 4, -128), hull_material)

func _build_naval_fleet() -> void:
	# Five varied fictional service vessels use shared materials and simple collision-free visuals.
	var ships := [
		{"name":"Coastal_Patrol_Vessel_01", "pos":Vector3(1880,-0.2,650), "scale":1.0},
		{"name":"Offshore_Support_Ship", "pos":Vector3(1590,-0.2,1190), "scale":1.25},
		{"name":"Harbour_Rescue_Craft", "pos":Vector3(1780,-0.2,1020), "scale":0.72},
		{"name":"Patrol_Vessel_02", "pos":Vector3(1120,-0.2,1300), "scale":0.9},
		{"name":"Research_Survey_Vessel", "pos":Vector3(1860,-0.2,1380), "scale":1.1}
	]
	for data in ships:
		var vessel := Node3D.new()
		vessel.name = data.name
		vessel.position = data.pos
		vessel.scale = Vector3.ONE * data.scale
		add_child(vessel)
		_build_ship(vessel)

func _build_ship(parent: Node3D) -> void:
	# Layered tapered-looking hull, deck, bridge and mast create readable ship silhouettes.
	_box(parent, "Vessel_Hull", Vector3(0, 1.1, 0), Vector3(18, 2.2, 58), hull_material)
	_box(parent, "Vessel_Bow_Deck", Vector3(0, 2.35, -20), Vector3(15, 0.55, 17), deck_material)
	_box(parent, "Vessel_Main_Deck", Vector3(0, 2.45, 8), Vector3(16, 0.55, 32), deck_material)
	_box(parent, "Vessel_Stern_Deck", Vector3(0, 2.3, 24), Vector3(15, 0.5, 9), navy_trim)
	_box(parent, "Bridge_Lower", Vector3(0, 5.0, 1), Vector3(9, 5, 13), navy_trim)
	_box(parent, "Bridge_Upper", Vector3(0, 8.2, -1), Vector3(7, 2, 8), deck_material)
	_box(parent, "Bridge_Windows", Vector3(0, 8.25, -5.1), Vector3(6.5, 1.1, 0.3), glass_material)
	_cylinder(parent, "Communication_Mast", 0.18, 0.12, 8, Vector3(0, 13, 1), navy_trim)
	_cylinder(parent, "Radar_Dome", 1.0, 1.0, 1.1, Vector3(0, 17.2, 1), navy_trim)
	_box(parent, "Lifeboat_Port", Vector3(-6.3, 3.3, 10), Vector3(2.1, 1.1, 5), navy_trim)
	_box(parent, "Lifeboat_Starboard", Vector3(6.3, 3.3, 10), Vector3(2.1, 1.1, 5), navy_trim)


func _build_imported_civilian_boats() -> void:
	# Reuse the imported boat model already tracked in the repository.
	# Models are normalized to a consistent length after their actual mesh bounds
	# are read, avoiding guessed scale values across different source packages.
	var boat_positions := [
		{"name": "Angel_Bay_Leisure_Boat_01", "position": Vector3(-520, -0.15, 1450), "yaw": 0.18, "length": 16.0},
		{"name": "Angel_Bay_Leisure_Boat_02", "position": Vector3(420, -0.15, 1590), "yaw": -0.42, "length": 19.0},
		{"name": "Outer_Harbour_Work_Boat", "position": Vector3(930, -0.15, 1820), "yaw": 0.72, "length": 22.0},
		{"name": "West_Coast_Rescue_Boat", "position": Vector3(-1120, -0.15, 1760), "yaw": -0.85, "length": 14.0}
	]
	for data in boat_positions:
		_add_imported_boat(
			"res://converted_assets/Boat.glb",
			str(data.name),
			data.position,
			float(data.yaw),
			float(data.length)
		)


func _add_imported_boat(
	model_path: String,
	label: String,
	world_position: Vector3,
	yaw: float,
	target_length: float
) -> void:
	var packed := load(model_path) as PackedScene
	if packed == null:
		push_warning("GCS ocean boat model missing or not imported: " + model_path)
		return
	var vessel := Node3D.new()
	vessel.name = label
	vessel.position = world_position
	vessel.rotation.y = yaw
	add_child(vessel)
	var model := packed.instantiate() as Node3D
	if model == null:
		push_warning("GCS ocean boat model root must be Node3D: " + model_path)
		vessel.queue_free()
		return
	model.name = "Imported_Boat_Model"
	vessel.add_child(model)
	var bounds := _get_visual_bounds(model)
	var source_length := maxf(bounds.size.x, bounds.size.z)
	if source_length <= 0.001:
		push_warning("GCS ocean boat bounds unavailable: " + model_path)
		vessel.queue_free()
		return
	var uniform_scale := target_length / source_length
	model.scale = Vector3.ONE * uniform_scale
	model.position = Vector3(
		-bounds.get_center().x * uniform_scale,
		-bounds.position.y * uniform_scale,
		-bounds.get_center().z * uniform_scale
	)

func _build_missouri_flight_deck() -> void:
	# Repeated fictional Missouri display ships around Angel Valley's outer sea.
	var ship_positions := [
		Vector3(1330, 0, 1110),
		Vector3(-1330, 0, 1110),
		Vector3(1330, 0, -1110),
		Vector3(-1330, 0, -1110),
		Vector3(0, 0, 1770),
		Vector3(0, 0, -1770)
	]
	for i in range(ship_positions.size()):
		_build_missouri_flight_deck_ship(i + 1, ship_positions[i])

func _build_missouri_flight_deck_ship(ship_number: int, world_position: Vector3) -> void:
	var ship_scene := load("res://converted_assets/Missouri2.glb") as PackedScene
	if ship_scene == null:
		push_warning("USS Missouri model could not be loaded; fleet copy skipped.")
		return
	var ship := Node3D.new()
	ship.name = "USS_Missouri_FlightDeck_Ship_%02d" % ship_number
	ship.position = world_position
	add_child(ship)
	var ship_model := ship_scene.instantiate()
	ship_model.name = "USS_Missouri_Imported_Model"
	ship.add_child(ship_model)
	var ship_bounds := _get_visual_bounds(ship_model)
	if ship_bounds.size.length() < 1.0:
		push_warning("USS Missouri model bounds unavailable for fleet copy %02d." % ship_number)
		return
	var deck_width := maxf(ship_bounds.size.x * 0.78, 24.0)
	var deck_length := maxf(ship_bounds.size.z * 0.78, 72.0)
	var deck_y := ship_bounds.position.y + ship_bounds.size.y + 1.2
	var deck_center := Vector3(ship_bounds.position.x + ship_bounds.size.x * 0.5, deck_y, ship_bounds.position.z + ship_bounds.size.z * 0.5)
	var deck_body := StaticBody3D.new()
	deck_body.name = "Walkable_Aircraft_Parking_Deck"
	deck_body.position = deck_center
	ship.add_child(deck_body)
	var deck_mesh := BoxMesh.new()
	deck_mesh.size = Vector3(deck_width, 1.0, deck_length)
	var deck_visual := MeshInstance3D.new()
	deck_visual.name = "3D_Flight_Deck_Surface"
	deck_visual.mesh = deck_mesh
	deck_visual.material_override = runway_material
	deck_body.add_child(deck_visual)
	var deck_collision := CollisionShape3D.new()
	deck_collision.name = "Flight_Deck_Walkable_Collision"
	var deck_shape := BoxShape3D.new()
	deck_shape.size = deck_mesh.size
	deck_collision.shape = deck_shape
	deck_body.add_child(deck_collision)
	var stripe := _box(deck_body, "Deck_Centerline", Vector3(0, 0.53, 0), Vector3(0.35, 0.04, deck_length * 0.86), navy_trim)
	stripe.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for side in [-1.0, 1.0]:
		for bay in range(3):
			var z := (float(bay) - 1.0) * deck_length * 0.25
			var mark := _box(deck_body, "Aircraft_Parking_Bay", Vector3(side * deck_width * 0.29, 0.53, z), Vector3(deck_width * 0.24, 0.04, 0.22), navy_trim)
			mark.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# Aircraft are parked as static visual props; no weapon or combat behaviour is added.
	_add_parked_aircraft(ship, "res://converted_assets/ORCA_4.5GEN_JET.glb", "ORCA_Fighter_Jet", deck_center, deck_width, deck_length, -1)
	_add_parked_aircraft(ship, "res://converted_assets/f104starfighterexport.glb", "F104_Starfighter", deck_center, deck_width, deck_length, 1)
	var crew_director := Node3D.new()
	crew_director.name = "Navy_Crew_Spawner"
	crew_director.set_script(load("res://scripts/world/gcs_navy_ship_crew.gd"))
	crew_director.set("crew_scene", load("res://converted_assets/privage_military_contractor.glb"))
	crew_director.set("crew_count", 32)
	crew_director.set("deck_width", deck_width)
	crew_director.set("deck_length", deck_length)
	crew_director.set("deck_local_center", deck_center)
	ship.add_child(crew_director)

func _add_parked_aircraft(ship: Node3D, model_path: String, label: String, deck_center: Vector3, deck_width: float, deck_length: float, slot: int) -> void:
	var packed := load(model_path) as PackedScene
	if packed == null:
		push_warning("Aircraft model missing or not imported: " + model_path)
		return
	var aircraft := packed.instantiate()
	aircraft.name = label
	var x := float(slot) * deck_width * 0.22
	var z := -deck_length * 0.22
	aircraft.position = deck_center + Vector3(x, 0.65, z)
	aircraft.scale = Vector3.ONE * 0.55
	ship.add_child(aircraft)

func _get_visual_bounds(root: Node) -> AABB:
	var found := false
	var combined := AABB()
	var pending: Array[Node] = [root]
	while not pending.is_empty():
		var current: Node = pending.pop_back()
		if current is MeshInstance3D:
			var mesh_instance := current as MeshInstance3D
			if mesh_instance.mesh != null:
				var local_bounds := mesh_instance.mesh.get_aabb()
				var local_transform: Transform3D = root.global_transform.affine_inverse() * mesh_instance.global_transform
				var transformed: AABB = local_transform * local_bounds
				if not found:
					combined = transformed
					found = true
				else:
					combined = combined.merge(transformed)
		for child in current.get_children():
			pending.append(child)
	return combined if found else AABB()

func _build_air_force_station() -> void:
	var base := Node3D.new()
	base.name = "Angel_Valley_Air_Force_Station"
	base.position = Vector3(1390, 0, -1390)
	add_child(base)
	_box(base, "Airbase_Main_Runway", Vector3(0, -0.02, 0), Vector3(620, 0.25, 64), runway_material)
	_box(base, "Airbase_Taxiway", Vector3(0, 0.0, 58), Vector3(390, 0.22, 18), deck_material)
	for x in range(-285, 286, 35):
		_box(base, "Runway_Centerline_Mark", Vector3(float(x), 0.13, 0), Vector3(16, 0.035, 0.65), navy_trim)
	for x in [-285.0, 285.0]:
		for z in [-24.0, 24.0]:
			_cylinder(base, "Runway_Edge_Light", 0.22, 0.22, 0.42, Vector3(x, 0.24, z), navy_trim)
	_box(base, "Air_Operations_Building", Vector3(-170, 8, -90), Vector3(72, 16, 42), navy_trim)
	_box(base, "Air_Operations_Glass", Vector3(-170, 11, -68.5), Vector3(58, 8, 0.5), glass_material)
	_box(base, "Aircraft_Hangar_A", Vector3(0, 10, -100), Vector3(104, 20, 72), deck_material)
	_box(base, "Hangar_A_Roof", Vector3(0, 20.5, -100), Vector3(108, 1.4, 76), hull_material)
	_box(base, "Aircraft_Hangar_B", Vector3(145, 8, -100), Vector3(78, 16, 62), deck_material)
	_box(base, "Hangar_B_Roof", Vector3(145, 16.5, -100), Vector3(82, 1.4, 66), hull_material)
	_box(base, "Airbase_Access_Apron", Vector3(0, 0.04, -45), Vector3(430, 0.18, 50), runway_material)
	_box(base, "Airbase_Security_Gate", Vector3(-240, 3, 105), Vector3(30, 6, 1), navy_trim)
	for x in [-252.0, -228.0]:
		_cylinder(base, "Airbase_Gate_Pillar", 1.2, 1.2, 7, Vector3(x, 3.5, 105), hull_material)

func _build_aircraft() -> void:
	var positions := [
		Vector3(1280, 0.7, -1390),
		Vector3(1390, 0.7, -1390),
		Vector3(1500, 0.7, -1390),
		Vector3(1390, 0.7, -1510)
	]
	for i in range(positions.size()):
		var jet := Node3D.new()
		jet.name = "Air_Force_Jet_%02d" % (i + 1)
		jet.position = positions[i]
		jet.rotation.y = PI * 0.5 if i == 3 else 0.0
		add_child(jet)
		_build_jet(jet)

func _build_jet(parent: Node3D) -> void:
	_cylinder(parent, "Jet_Fuselage", 1.15, 0.72, 15, Vector3(0, 0, 0), aircraft_material)
	_box(parent, "Jet_Wings", Vector3(0, 0, 0.5), Vector3(18, 0.22, 4.1), aircraft_material)
	_box(parent, "Jet_Tail_Wing", Vector3(0, 0.7, 6.0), Vector3(7, 0.2, 2.3), aircraft_material)
	_box(parent, "Jet_Vertical_Tail", Vector3(0, 1.4, 5.8), Vector3(0.25, 2.2, 2.6), hull_material)
	_sphere(parent, "Jet_Canopy", Vector3(0, 1.0, -2.8), glass_material, Vector3(0.8, 0.65, 1.7))
	_cylinder(parent, "Jet_Engine", 0.55, 0.55, 2.4, Vector3(0, 0, 7.8), hull_material)

func _box(parent: Node3D, label: String, pos: Vector3, size: Vector3, material: Material) -> MeshInstance3D:
	var mesh := BoxMesh.new()
	mesh.size = size
	var node := MeshInstance3D.new()
	node.name = label
	node.mesh = mesh
	node.material_override = material
	node.position = pos
	parent.add_child(node)
	return node

func _cylinder(parent: Node3D, label: String, top: float, bottom: float, height: float, pos: Vector3, material: Material) -> MeshInstance3D:
	var mesh := CylinderMesh.new()
	mesh.top_radius = top
	mesh.bottom_radius = bottom
	mesh.height = height
	mesh.radial_segments = 12
	var node := MeshInstance3D.new()
	node.name = label
	node.mesh = mesh
	node.material_override = material
	node.position = pos
	parent.add_child(node)
	return node

func _sphere(parent: Node3D, label: String, pos: Vector3, material: Material, scale_value: Vector3) -> MeshInstance3D:
	var mesh := SphereMesh.new()
	mesh.radius = 1.0
	mesh.height = 2.0
	mesh.radial_segments = 12
	mesh.rings = 6
	var node := MeshInstance3D.new()
	node.name = label
	node.mesh = mesh
	node.material_override = material
	node.position = pos
	node.scale = scale_value
	parent.add_child(node)
	return node
