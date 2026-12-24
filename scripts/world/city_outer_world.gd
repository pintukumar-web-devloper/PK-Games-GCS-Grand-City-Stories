extends Node3D
## Angel Valley outer-world expansion: town, village, farms, forest, lake,
## hills and connecting highways. All buildings here are exterior-only.
## Hero gameplay remains inside the existing villa compound.

@export var build_on_ready := true

var _ground: StandardMaterial3D
var _road: StandardMaterial3D
var _road_line: StandardMaterial3D
var _grass: StandardMaterial3D
var _field_a: StandardMaterial3D
var _field_b: StandardMaterial3D
var _wall: Array[StandardMaterial3D] = []
var _roof: Array[StandardMaterial3D] = []
var _glass: StandardMaterial3D
var _rock: StandardMaterial3D
var _water: StandardMaterial3D
var _sand: StandardMaterial3D
var _trunk: StandardMaterial3D
var _leaf: Array[StandardMaterial3D] = []

func _ready() -> void:
	if build_on_ready:
		build_outer_world()

func build_outer_world() -> void:
	for child in get_children():
		child.queue_free()
	_make_materials()
	_build_outer_highways()
	_build_complete_city_roads()
	_build_east_town()
	_build_dense_town_district()
	_build_landmarks_and_transport()
	_build_transport_models()
	_build_malls_and_streetscape()
	_build_south_village()
	_build_village_expansion()
	_build_farms()
	_build_forest()
	_build_lake_and_hills()
	_build_super_region_expansion()
	_build_coastal_beach()
	_build_second_city_and_bridges()

func _make_materials() -> void:
	_ground = _mat(Color(0.20, 0.29, 0.16), 0.0, 1.0)
	_road = _mat(Color(0.065, 0.075, 0.082), 0.0, 0.94)
	_road_line = _mat(Color(0.92, 0.84, 0.60), 0.0, 0.8)
	_grass = _mat(Color(0.18, 0.34, 0.15), 0.0, 1.0)
	_field_a = _mat(Color(0.38, 0.43, 0.17), 0.0, 1.0)
	_field_b = _mat(Color(0.49, 0.40, 0.18), 0.0, 1.0)
	_glass = _mat(Color(0.035, 0.15, 0.20), 0.35, 0.22)
	_rock = _mat(Color(0.27, 0.30, 0.29), 0.0, 0.98)
	_water = StandardMaterial3D.new()
	_water.albedo_color = Color(0.035, 0.27, 0.39, 0.86)
	_water.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_water.roughness = 0.14
	_water.metallic = 0.12
	_water.emission_enabled = true
 	_water.emission = Color(0.01, 0.07, 0.11)
	_sand = _mat(Color(0.76, 0.66, 0.45), 0.0, 0.98)
	_trunk = _mat(Color(0.25, 0.14, 0.075), 0.0, 1.0)
	_wall.clear()
	for c in [Color(0.72,0.65,0.52), Color(0.60,0.66,0.64), Color(0.78,0.72,0.61), Color(0.54,0.59,0.57)]:
		_wall.append(_mat(c, 0.0, 0.82))
	_roof.clear()
	for c in [Color(0.16,0.18,0.19), Color(0.34,0.18,0.12), Color(0.23,0.25,0.25)]:
		_roof.append(_mat(c, 0.0, 0.82))
	_leaf.clear()
	for c in [Color(0.10,0.25,0.11), Color(0.16,0.34,0.14), Color(0.22,0.31,0.12)]:
		_leaf.append(_mat(c, 0.0, 0.98))

func _mat(c: Color, metal: float, rough: float) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.metallic = metal
	m.roughness = rough
	return m

func _build_outer_highways() -> void:
	# Wide perimeter connectors extend the existing city into outer districts.
	_road_strip("West_Outer_Highway_6_Lane", Vector3(-218,0,-12), Vector3(27,0.18,650), false)
	_road_strip("East_Outer_Highway_6_Lane", Vector3(218,0,-12), Vector3(27,0.18,650), false)
	_road_strip("South_Outer_Highway_6_Lane", Vector3(0,0,-188), Vector3(650,0.18,27), true)
	_road_strip("North_Outer_Highway_6_Lane", Vector3(0,0,188), Vector3(650,0.18,27), true)
	# Lane dividers on all six-lane perimeter highways.
	for x in [-218.0, 218.0]:
		for lane in [-8.0, -4.0, 0.0, 4.0, 8.0]:
			for z in range(-320, 321, 18):
				_box("Highway_Lane_Dash", Vector3(0.16,0.035,5.0), Vector3(x+lane,0.13,float(z)), _road_line)
	for z in [-188.0, 188.0]:
		for lane in [-8.0, -4.0, 0.0, 4.0, 8.0]:
			for x in range(-320, 321, 18):
				_box("Highway_Lane_Dash", Vector3(5.0,0.035,0.16), Vector3(float(x),0.13,z+lane), _road_line)
	# Feeder roads connect the central grid, town, village and farms.
	_road_strip("West_City_To_Highway", Vector3(-165,0,24), Vector3(110,0.16,8), true)
	_road_strip("East_City_To_Town", Vector3(165,0,24), Vector3(110,0.16,8), true)
	_road_strip("East_Town_Highway_Link", Vector3(270,0,106), Vector3(8,0.16,150), false)
	_road_strip("South_City_To_Highway", Vector3(0,0,-126), Vector3(8,0.16,132), false)
	_road_strip("South_Highway_To_Village", Vector3(0,0,-220), Vector3(8,0.16,64), false)
	_road_strip("South_Highway_To_Farms", Vector3(-115,0,-248), Vector3(8,0.16,120), false)


func _build_complete_city_roads() -> void:
	# Extend the four central north-south streets to the perimeter highways.
	for x in [-84.0, -42.0, 42.0, 84.0]:
		_road_strip("Central_North_South_Connector", Vector3(x,0,0), Vector3(8.0,0.18,376.0), false)
		for side in [-1.0,1.0]:
			_box("Central_Road_Sidewalk", Vector3(1.8,0.12,376.0), Vector3(x+side*6.0,0.09,0), _wall[2])
	# Boulevard and avenues link west/east access roads and the outer town.
	for z in [24.0,66.0,108.0]:
		_road_strip("Central_East_West_Connector", Vector3(0,0,z), Vector3(436.0,0.18,10.0), true)
		for side in [-1.0,1.0]:
			_box("Central_Road_Sidewalk", Vector3(436.0,0.12,1.8), Vector3(0,0.09,z+side*7.0), _wall[2])
	# A connected street grid through the dense eastern town blocks.
	for x in [120.0,170.0,220.0,270.0,320.0]:
		_road_strip("East_Town_Grid_Road", Vector3(x,0,0), Vector3(8.0,0.18,260.0), false)
	for z in [-120.0,-60.0,0.0,60.0,120.0]:
		_road_strip("East_Town_Grid_Crossroad", Vector3(232.0,0,z), Vector3(232.0,0.18,8.0), true)
	# Links from the town grid to the north/east perimeter and airport.
	_road_strip("North_Town_Highway_Link", Vector3(220,0,154), Vector3(8.0,0.18,68.0), false)
	_road_strip("Airport_West_Access_Link", Vector3(-82,0,218), Vector3(8.0,0.18,60.0), false)
	_road_strip("Airport_East_Access_Link", Vector3(82,0,218), Vector3(8.0,0.18,60.0), false)
	# Additional village lanes connect homes to the south and west highways.
	_road_strip("South_Village_Connector", Vector3(0,0,-220), Vector3(8.0,0.18,64.0), false)
	_road_strip("West_Village_Connector", Vector3(-218,0,-175), Vector3(64.0,0.18,8.0), true)
	# Visible dashed centre lines on the added long connectors.
	for x in [-84.0,-42.0,42.0,84.0,120.0,170.0,220.0,270.0,320.0]:
		for z in range(-180,181,18):
			_box("City_Road_Centre_Dash", Vector3(0.16,0.035,5.0), Vector3(x,0.13,float(z)), _road_line)
	for z in [-120.0,-60.0,0.0,24.0,66.0,108.0,120.0]:
		for x in range(-200,341,18):
			_box("City_Road_Centre_Dash", Vector3(5.0,0.035,0.16), Vector3(float(x),0.13,z), _road_line)

func _build_east_town() -> void:
	# Small town east of the main city: civic buildings, apartments and shops.
	var centers := [Vector3(254,0,-70), Vector3(286,0,-70), Vector3(254,0,-34), Vector3(286,0,-34),
		Vector3(254,0,4), Vector3(286,0,4), Vector3(254,0,42), Vector3(286,0,42)]
	for i in range(centers.size()):
		_town_building("East_Town_Building_%02d" % i, centers[i], i)
	_road_strip("East_Town_Main_Street", Vector3(270,0,-12), Vector3(8,0.16,130), false)
	_road_strip("East_Town_Cross_Street", Vector3(270,0,22), Vector3(82,0.16,8), true)
	_town_building("Town_Clinic", Vector3(238,0,76), 1, 18.0, 10.0, 8.0)
	_town_building("Town_School", Vector3(296,0,76), 2, 22.0, 9.0, 12.0)
	_town_building("Town_Market_Hall", Vector3(270,0,-112), 3, 28.0, 11.0, 15.0)

func _town_building(label: String, p: Vector3, idx: int, w: float = 15.0, h: float = 9.0, d: float = 13.0) -> void:
	_solid_box(label + "_Body", Vector3(w,h,d), p + Vector3(0,h*0.5,0), _wall[idx % _wall.size()])
	_box(label + "_Roof", Vector3(w+0.8,0.55,d+0.8), p + Vector3(0,h+0.28,0), _roof[idx % _roof.size()])
	for floor_y in [2.4, 6.2]:
		if floor_y < h:
			for side in [-1.0,1.0]:
				_box(label + "_Window", Vector3(2.0,1.5,0.12), p + Vector3(side*w*0.27,floor_y,-d*0.5-0.07), _glass)
	_box(label + "_Entrance", Vector3(1.5,2.6,0.14), p + Vector3(0,1.3,-d*0.5-0.08), _roof[0])


func _build_dense_town_district() -> void:
	# 320 exterior buildings in 4x5 blocks, with streets kept clear.
	for col in range(16):
		for row in range(20):
			var block_x := int(col / 4)
			var local_x := col % 4
			var block_z := int(row / 4)
			var local_z := row % 4
			var x := 130.0 + float(block_x) * 50.0 + float(local_x) * 10.0
			var z := -110.0 + float(block_z) * 60.0 + float(local_z) * 10.0
			var idx := col * 20 + row
			_town_building("Town_Block_%03d" % idx, Vector3(x,0,z), idx, 7.6, 5.5 + float(idx%5)*0.7, 7.6)
	for x in [120.0,170.0,220.0,270.0,320.0]:
		_road_strip("Town_Avenue", Vector3(x,0,0), Vector3(7.0,0.16,260.0), false)
	for z in [-120.0,-60.0,0.0,60.0,120.0]:
		_road_strip("Town_Crossroad", Vector3(220,0,z), Vector3(207.0,0.16,7.0), true)
	_town_building("Angel_Valley_Police_Station", Vector3(345,0,125), 0, 20,9,15)
	_town_building("Angel_Valley_Fire_Station", Vector3(345,0,155), 1, 20,8,15)
	_town_building("Angel_Valley_Central_Hospital", Vector3(345,0,185), 2, 22,12,18)
	_town_building("Angel_Valley_College", Vector3(345,0,215), 3, 22,10,17)
	_town_building("Angel_Valley_Petrol_Pump", Vector3(345,0,-145), 1, 20,5,15)
	_town_building("Angel_Valley_Bus_Terminal", Vector3(345,0,-175), 0, 22,7,16)
	_town_building("Angel_Valley_Auto_Garage", Vector3(345,0,-205), 2, 20,7,15)
	_town_building("Angel_Valley_Supermarket", Vector3(345,0,-235), 3, 22,8,16)

func _build_landmarks_and_transport() -> void:
	# Large exterior-only shopping mall in the east town.
	_town_building("Angel_Valley_Mega_Mall", Vector3(345,0,-78), 2, 42.0, 15.0, 30.0)
	_box("Mega_Mall_Glass_Front", Vector3(34.0,7.0,0.22), Vector3(345,6.2,-93.1), _glass)
	_box("Mega_Mall_Main_Sign", Vector3(20.0,2.0,0.35), Vector3(345,14.0,-93.3), _roof[1])
	# Train station west of downtown, with platforms, rails and a stationary train.
	_town_building("Angel_Valley_Railway_Station", Vector3(-145,0,5), 1, 38.0, 9.0, 20.0)
	_box("Railway_Station_Canopy", Vector3(48.0,0.55,13.0), Vector3(-160,7.0,20.0), _roof[2])
	for track_x in [-190.0,-182.0]:
		_box("Railway_Track_Bed", Vector3(3.0,0.25,280.0), Vector3(track_x,0.12,145.0), _rock)
		_box("Railway_Rail_Left", Vector3(0.16,0.22,280.0), Vector3(track_x-0.85,0.32,145.0), _road_line)
		_box("Railway_Rail_Right", Vector3(0.16,0.22,280.0), Vector3(track_x+0.85,0.32,145.0), _road_line)
		for z in range(8,280,4):
			_box("Railway_Sleeper", Vector3(3.0,0.18,0.42), Vector3(track_x,0.25,float(z)), _roof[0])
	# The moving train model is assembled separately below; keep the station tracks clear.
	# Airport on the northern outskirts: runway, taxiway, terminal and control tower.
	_box("Angel_Valley_Airport_Runway", Vector3(250.0,0.22,26.0), Vector3(0,0.02,292), _road)
	_box("Airport_Runway_Centre_Line", Vector3(226.0,0.035,0.22), Vector3(0,0.15,292), _road_line)
	for x in range(-112,113,16):
		_box("Runway_Threshold_Marking", Vector3(0.8,0.04,7.0), Vector3(float(x),0.16,280), _road_line)
		_box("Runway_Threshold_Marking", Vector3(0.8,0.04,7.0), Vector3(float(x),0.16,304), _road_line)
	_box("Airport_Taxiway", Vector3(18.0,0.18,65.0), Vector3(0,0.02,337), _road)
	_town_building("Angel_Valley_Airport_Terminal", Vector3(0,0,350), 0, 66.0, 13.0, 22.0)
	_box("Airport_Terminal_Glass", Vector3(54.0,6.0,0.22), Vector3(0,6.0,338.8), _glass)
	_town_building("Airport_Hangar_West", Vector3(-88,0,345), 2, 34.0, 10.0, 25.0)
	_town_building("Airport_Hangar_East", Vector3(88,0,345), 1, 34.0, 10.0, 25.0)
	_solid_box("Airport_Control_Tower_Base", Vector3(10.0,12.0,10.0), Vector3(52,6.0,350), _wall[1])
	_box("Airport_Control_Tower_Glass", Vector3(11.0,3.0,11.0), Vector3(52,13.5,350), _glass)
	_box("Airport_Control_Tower_Roof", Vector3(13.0,0.8,13.0), Vector3(52,15.4,350), _roof[0])
	# Airport access road joins the north perimeter highway.
	_road_strip("Airport_Access_Road", Vector3(0,0,244), Vector3(9.0,0.16,92.0), false)

var _moving_train: Node3D
var _moving_plane: Node3D
var _transport_time := 0.0

func _process(delta: float) -> void:
	_transport_time += delta
	if is_instance_valid(_moving_train):
		_moving_train.position.z = 12.0 + fposmod(_transport_time * 8.0, 245.0)
	if is_instance_valid(_moving_plane):
		var a := _transport_time * 0.10
		_moving_plane.position = Vector3(cos(a) * 118.0, 52.0 + sin(a * 2.0) * 2.0, 292.0 + sin(a) * 24.0)
		_moving_plane.rotation.y = -a

func _build_transport_models() -> void:
	# Moving passenger train: locomotive plus two connected carriages.
	_moving_train = Node3D.new()
	_moving_train.name = "Moving_Passenger_Train"
	_moving_train.position = Vector3(-190, 0, 12)
	add_child(_moving_train)
	for i in range(3):
		var car := Node3D.new()
		car.position.z = -float(i) * 24.0
		_moving_train.add_child(car)
		var body := BoxMesh.new()
		body.size = Vector3(3.5, 3.6, 21.0)
		var shell := MeshInstance3D.new()
		shell.mesh = body
		shell.material_override = _wall[1] if i == 0 else _glass
		car.add_child(shell)
		var roof := BoxMesh.new()
		roof.size = Vector3(3.7, 0.35, 21.2)
		var roof_node := MeshInstance3D.new()
		roof_node.mesh = roof
		roof_node.material_override = _roof[0]
		roof_node.position.y = 1.95
		car.add_child(roof_node)
		for side in [-1.0, 1.0]:
			for win in range(5):
				var window_mesh := BoxMesh.new()
				window_mesh.size = Vector3(0.08, 1.0, 2.6)
				var window_node := MeshInstance3D.new()
				window_node.mesh = window_mesh
				window_node.material_override = _glass
				window_node.position = Vector3(side * 1.78, 0.45, -8.0 + float(win) * 4.0)
				car.add_child(window_node)
	# Original low-poly aircraft silhouette, animated above the airport.
	_moving_plane = Node3D.new()
	_moving_plane.name = "Moving_Passenger_Aircraft"
	_moving_plane.position = Vector3(-118, 52, 292)
	add_child(_moving_plane)
	var fuselage := BoxMesh.new()
	fuselage.size = Vector3(3.4, 3.0, 22.0)
	var fuselage_node := MeshInstance3D.new()
	fuselage_node.mesh = fuselage
	fuselage_node.material_override = _wall[2]
	_moving_plane.add_child(fuselage_node)
	var nose := SphereMesh.new()
	nose.radius = 1.7
	nose.height = 3.0
	var nose_node := MeshInstance3D.new()
	nose_node.mesh = nose
	nose_node.material_override = _wall[2]
	nose_node.position.z = -11.0
	nose_node.scale = Vector3(1.0, 0.85, 1.8)
	_moving_plane.add_child(nose_node)
	var wing := BoxMesh.new()
	wing.size = Vector3(31.0, 0.45, 5.0)
	var wing_node := MeshInstance3D.new()
	wing_node.mesh = wing
	wing_node.material_override = _roof[0]
	wing_node.position.z = 1.0
	_moving_plane.add_child(wing_node)
	var tail_wing := BoxMesh.new()
	tail_wing.size = Vector3(10.0, 0.35, 3.0)
	var tail_node := MeshInstance3D.new()
	tail_node.mesh = tail_wing
	tail_node.material_override = _roof[0]
	tail_node.position = Vector3(0, 1.5, 8.5)
	_moving_plane.add_child(tail_node)
	var fin := BoxMesh.new()
	fin.size = Vector3(0.45, 4.0, 3.5)
	var fin_node := MeshInstance3D.new()
	fin_node.mesh = fin
	fin_node.material_override = _wall[2]
	fin_node.position = Vector3(0, 2.0, 9.0)
	_moving_plane.add_child(fin_node)
	for side in [-1.0, 1.0]:
		var engine := CylinderMesh.new()
		engine.top_radius = 0.75
		engine.bottom_radius = 0.75
		engine.height = 4.0
		var engine_node := MeshInstance3D.new()
		engine_node.mesh = engine
		engine_node.material_override = _rock
		engine_node.rotation.x = PI / 2.0
		engine_node.position = Vector3(side * 7.0, -0.9, 1.0)
		_moving_plane.add_child(engine_node)

func _build_malls_and_streetscape() -> void:
	# Eleven additional exterior malls: twelve total including the east-town mega mall.
	var mall_sites := [Vector3(-145,0,-65), Vector3(-72,0,-145), Vector3(8,0,-145), Vector3(82,0,-145), Vector3(145,0,155), Vector3(72,0,235), Vector3(-72,0,235), Vector3(-145,0,185), Vector3(345,0,245), Vector3(285,0,-285), Vector3(-285,0,5)]
	for i in range(mall_sites.size()):
		var p: Vector3 = mall_sites[i]
		_town_building("Angel_Valley_Mall_%02d" % (i + 2), p, i, 34.0, 12.0, 25.0)
		_box("Mall_Glass_Front_%02d" % i, Vector3(27.0,5.0,0.18), p + Vector3(0,6.0,-12.65), _glass)
		_box("Mall_Sign_%02d" % i, Vector3(15.0,1.4,0.3), p + Vector3(0,11.0,-12.8), _roof[1])
	# Sidewalks beside major town and city roads (visual only, no collision).
	for x in [-88.0, -80.0, 80.0, 88.0, 116.0, 124.0, 166.0, 174.0, 216.0, 224.0, 266.0, 274.0, 316.0, 324.0]:
		_box("Roadside_Sidewalk", Vector3(1.8,0.12,500.0), Vector3(x,0.07,0), _wall[2])
	for z in [-192.0, -184.0, -112.0, -104.0, 20.0, 28.0, 62.0, 70.0, 104.0, 112.0, 184.0, 192.0]:
		_box("Roadside_Sidewalk", Vector3(650.0,0.12,1.8), Vector3(0,0.07,z), _wall[2])
	# Street lamps and electricity poles along the main corridors.
	for x in [-84.0, -42.0, 42.0, 84.0, 120.0, 170.0, 220.0, 270.0, 320.0]:
		for z in range(-180, 181, 34):
			var pole := _box("Street_Light_Pole", Vector3(0.22,6.0,0.22), Vector3(x + 5.0,3.0,float(z)), _roof[0])
			_box("Street_Light_Arm", Vector3(1.8,0.16,0.16), pole.position + Vector3(0.8,2.7,0), _roof[0])
			_box("Street_Light_Lamp", Vector3(0.7,0.18,0.5), pole.position + Vector3(1.5,2.62,0), _road_line)
			if int(abs(z)) % 68 == 0:
				_box("Electricity_Utility_Pole", Vector3(0.28,8.0,0.28), Vector3(x - 4.0,4.0,float(z)), _trunk)
				_box("Utility_Crossarm", Vector3(2.2,0.16,0.16), Vector3(x - 4.0,7.5,float(z)), _roof[0])
	# Decorative benches along selected promenades; no interaction or collision.
	for i in range(14):
		var z := -150.0 + float(i) * 22.0
		var x := 92.0 if i % 2 == 0 else -92.0
		_box("Park_Bench_Seat", Vector3(2.2,0.18,0.65), Vector3(x,0.65,z), _roof[0])
		_box("Park_Bench_Back", Vector3(2.2,0.8,0.16), Vector3(x,1.05,z+0.28), _wall[1])

func _build_village_expansion() -> void:
	# 100 more rural homes: 10 columns x 10 rows, with lanes and community services.
	_road_strip("West_Village_Main_Road", Vector3(-250,0,-175), Vector3(6.5,0.14,150), false)
	_road_strip("West_Village_Cross_Road", Vector3(-250,0,-175), Vector3(155,0.14,6.5), true)
	for col in range(10):
		for row in range(10):
			var x := -315.0 + float(col) * 13.0
			var z := -230.0 + float(row) * 12.0
			var idx := col * 10 + row
			_village_house("West_Village_House_%03d" % idx, Vector3(x,0,z), idx)
			if idx % 9 == 0:
				_tree(Vector3(x+4.5,0,z+5.0), 1.0 + float(idx%3)*0.15)
	_town_building("West_Village_Grocery", Vector3(-320,0,-105), 0, 15,5,11)
	_town_building("West_Village_School", Vector3(-285,0,-105), 1, 19,7,14)
	_town_building("West_Village_Fuel_Stop", Vector3(-250,0,-105), 2, 17,5,12)

func _build_south_village() -> void:
	# Rural village with varied single-storey homes and a central lane.
	_road_strip("Village_Main_Lane", Vector3(0,0,-252), Vector3(330,0.14,6.5), true)
	for i in range(18):
		var side := -1.0 if i % 2 == 0 else 1.0
		var x := -145.0 + float(i) * 16.0
		var z := -252.0 + side * (15.0 + float(i % 3) * 5.0)
		_village_house("Village_House_%02d" % i, Vector3(x,0,z), i)
		if i % 3 == 0:
			_tree(Vector3(x+6.0,0,z+side*7.0), 1.2 + float(i%2)*0.2)
	_town_building("Village_Community_Hall", Vector3(-8,0,-296), 0, 24, 7, 15)
	_town_building("Village_Health_Post", Vector3(32,0,-296), 1, 15, 6, 12)

func _village_house(label: String, p: Vector3, i: int) -> void:
	var w := 8.0 + float(i % 3) * 1.8
	var d := 7.0 + float(i % 2) * 1.5
	var h := 3.8 + float(i % 3) * 0.35
	_solid_box(label + "_Walls", Vector3(w,h,d), p+Vector3(0,h*0.5,0), _wall[i%_wall.size()])
	_box(label + "_Roof", Vector3(w+1.2,0.55,d+1.2), p+Vector3(0,h+0.25,0), _roof[i%_roof.size()])
	_box(label + "_Door", Vector3(1.1,2.2,0.12), p+Vector3(0,1.1,-d*0.5-0.08), _roof[0])
	_box(label + "_Window", Vector3(1.5,1.1,0.12), p+Vector3(w*0.28,2.1,-d*0.5-0.08), _glass)

func _build_farms() -> void:
	# Large field plots, crop rows, barns and connecting dirt tracks.
	for i in range(6):
		var x := -170.0 + float(i%3)*118.0
		var z := -330.0 + float(i/3)*48.0
		var field_mat := _field_a if i%2==0 else _field_b
		_box("Farm_Field_%02d" % i, Vector3(92,0.12,38), Vector3(x,-0.01,z), field_mat)
		for row in range(9):
			_box("Crop_Row", Vector3(84,0.08,0.22), Vector3(x,0.08,z-16.0+float(row)*4.0), _grass)
		_town_building("Farm_Barn_%02d" % i, Vector3(x+42,0,z+1), i, 13, 6, 11)
	_road_strip("Farm_Dirt_Track", Vector3(0,0,-308), Vector3(390,0.14,5), true)

func _build_forest() -> void:
	# Mixed woodland belts create a natural transition around the town and lake.
	for i in range(72):
		var x := -315.0 + float((i*47)%620)
		var z := 110.0 + float((i*29)%75)
		_tree(Vector3(x,0,z), 1.0 + float(i%4)*0.18)
	for i in range(48):
		var x := -315.0 + float((i*61)%620)
		var z := -145.0 - float((i*23)%55)
		_tree(Vector3(x,0,z), 1.0 + float(i%3)*0.22)

func _build_lake_and_hills() -> void:
	# A separate scenic lake and rolling hill silhouettes on the western edge.
	var lake := CylinderMesh.new()
	lake.top_radius = 31.0
	lake.bottom_radius = 31.0
	lake.height = 0.35
	var lake_node := MeshInstance3D.new()
	lake_node.name = "West_Lake_Water"
	lake_node.mesh = lake
	lake_node.material_override = _water
	lake_node.position = Vector3(-275,0.0,48)
	add_child(lake_node)
	for i in range(12):
		var angle := float(i) * TAU / 12.0
		var p := Vector3(-275 + cos(angle)*35.0, 0, 48 + sin(angle)*35.0)
		_tree(p, 1.1 + float(i%3)*0.2)
	for i in range(9):
		var x := -320.0 + float(i)*78.0
		var hill := SphereMesh.new()
		hill.radius = 25.0 + float(i%3)*4.0
		hill.height = 42.0 + float(i%3)*6.0
		var node := MeshInstance3D.new()
		node.name = "Outer_Hill_%02d" % i
		node.mesh = hill
		node.material_override = _rock
		node.scale = Vector3(1.5,0.9,1.1)
		node.position = Vector3(x,7.0,235.0 + float(i%2)*28.0)
		add_child(node)

func _road_strip(label: String, p: Vector3, size: Vector3, horizontal: bool) -> void:
	var body := StaticBody3D.new()
	body.name = label
	body.position = p
	var mesh := BoxMesh.new()
	mesh.size = size
	var visual := MeshInstance3D.new()
	visual.mesh = mesh
	visual.material_override = _road
	body.add_child(visual)
	var shape := BoxShape3D.new()
	shape.size = size
	var collision := CollisionShape3D.new()
	collision.shape = shape
	body.add_child(collision)
	add_child(body)
	if horizontal:
		for x in range(-int(size.x*0.45), int(size.x*0.45), 12):
			_box(label+"_Dash", Vector3(4.0,0.025,0.15), p+Vector3(float(x),size.y*0.5+0.02,0), _road_line)
	else:
		for z in range(-int(size.z*0.45), int(size.z*0.45), 12):
			_box(label+"_Dash", Vector3(0.15,0.025,4.0), p+Vector3(0,size.y*0.5+0.02,float(z)), _road_line)

func _tree(p: Vector3, scale_factor: float) -> void:
	var stem := CylinderMesh.new()
	stem.top_radius = 0.16*scale_factor
	stem.bottom_radius = 0.28*scale_factor
	stem.height = 3.0*scale_factor
	var trunk_node := MeshInstance3D.new()
	trunk_node.mesh = stem
	trunk_node.material_override = _trunk
	trunk_node.position = p+Vector3(0,1.5*scale_factor,0)
	add_child(trunk_node)
	var crown := SphereMesh.new()
	crown.radius = 1.55*scale_factor
	crown.height = 3.0*scale_factor
	var leaves := MeshInstance3D.new()
	leaves.mesh = crown
	leaves.material_override = _leaf[int(abs(p.x+p.z))%_leaf.size()]
	leaves.position = p+Vector3(0,3.5*scale_factor,0)
	add_child(leaves)

func _solid_box(label: String, size: Vector3, p: Vector3, material: Material) -> StaticBody3D:
	var body := StaticBody3D.new()
	body.name = label
	body.position = p
	var visual_mesh := BoxMesh.new()
	visual_mesh.size = size
	var visual := MeshInstance3D.new()
	visual.mesh = visual_mesh
	visual.material_override = material
	body.add_child(visual)
	var shape := BoxShape3D.new()
	shape.size = size
	var collision := CollisionShape3D.new()
	collision.shape = shape
	body.add_child(collision)
	add_child(body)
	return body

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


func _build_super_region_expansion() -> void:
	# A much larger regional world beyond the original downtown. Five districts
	# are connected by arterial roads; scenery remains procedural and lightweight.
	var districts := [
		{"name":"North Heights","center":Vector2(-120.0, 560.0),"count":110,"kind":0},
		{"name":"East Bay City","center":Vector2(520.0, 160.0),"count":130,"kind":1},
		{"name":"South Green County","center":Vector2(120.0, -560.0),"count":110,"kind":2},
		{"name":"West Lake Township","center":Vector2(-560.0, 80.0),"count":100,"kind":3},
		{"name":"Coastal Port","center":Vector2(560.0, -520.0),"count":90,"kind":4}
	]
	# Long regional highways and connectors.
	for x in [-720.0,-480.0,-240.0,0.0,240.0,480.0,720.0]:
		_road_strip("Regional_North_South_Highway", Vector3(x,0,0), Vector3(13.0,0.20,1500.0), false)
	for z in [-720.0,-480.0,-240.0,0.0,240.0,480.0,720.0]:
		_road_strip("Regional_East_West_Highway", Vector3(0,0,z), Vector3(1500.0,0.20,13.0), true)
	# Dense local streets and varied building blocks in each district.
	for district in districts:
		var center: Vector2 = district["center"]
		var kind: int = district["kind"]
		var count: int = district["count"]
		var label: String = district["name"]
		for street in range(-2,3):
			var sx := center.x + float(street) * 58.0
			var sz := center.y + float(street) * 58.0
			_road_strip(label + "_Avenue", Vector3(sx,0,center.y), Vector3(8.0,0.16,270.0), false)
			_road_strip(label + "_Cross_Street", Vector3(center.x,0,sz), Vector3(270.0,0.16,8.0), true)
		for i in range(count):
			var col := i % 11
			var row := int(i / 11)
			var x := center.x - 130.0 + float(col) * 25.0
			var z := center.y - 120.0 + float(row) * 25.0
			var height := 6.0 + float((i * 7 + kind * 11) % 8) * 2.2
			var width := 12.0 + float((i + kind) % 4) * 2.0
			var depth := 12.0 + float((i * 3) % 4) * 2.0
			_town_building(label.replace(" ","_") + "_Building_%03d" % i, Vector3(x,0,z), i + kind, width, height, depth)
		# Pocket parks and planted tree avenues make the districts feel natural.
		for tree_index in range(34):
			var tx := center.x - 145.0 + float((tree_index * 37) % 290)
			var tz := center.y - 145.0 + float((tree_index * 53) % 290)
			_tree(Vector3(tx,0,tz), 1.0 + float(tree_index % 4) * 0.18)
	# Broad river estuary and coastal waterway. Decorative water, not a navigation mesh.
	var river_mat := _water
	for segment in range(12):
		var z := -660.0 + float(segment) * 115.0
		_box("Great_River_Water_Segment", Vector3(58.0,0.24,122.0), Vector3(360.0,-0.04,z), river_mat)
		_box("River_West_Bank", Vector3(3.0,0.7,122.0), Vector3(329.0,0.25,z), _rock)
		_box("River_East_Bank", Vector3(3.0,0.7,122.0), Vector3(391.0,0.25,z), _rock)
	# The twelve connected crossings are built in _build_second_city_and_bridges().
	# Coastal bay, marina piers and small decorative boats.
	var bay := CylinderMesh.new()
	bay.top_radius = 112.0
	bay.bottom_radius = 112.0
	bay.height = 0.3
	var bay_node := MeshInstance3D.new()
	bay_node.name = "Angel_Bay_Coastal_Water"
	bay_node.mesh = bay
	bay_node.material_override = _water
	bay_node.position = Vector3(650,-0.03,-650)
	add_child(bay_node)
	for pier in range(4):
		_box("Marina_Pier", Vector3(7.0,0.5,48.0), Vector3(540.0 + float(pier)*22.0,0.25,-650.0), _roof[0])
	# Coastal and mountain scenery ring around the extended playable region.
	for i in range(42):
		var angle := float(i) * TAU / 42.0
		var x := cos(angle) * 790.0
		var z := sin(angle) * 790.0
		_tree(Vector3(x,0,z), 1.2 + float(i % 3) * 0.2)
	for i in range(14):
		var hill := SphereMesh.new()
		hill.radius = 38.0 + float(i % 4) * 8.0
		hill.height = 62.0 + float(i % 4) * 12.0
		var hill_node := MeshInstance3D.new()
		hill_node.name = "Outer_Regional_Mountain_%02d" % i
		hill_node.mesh = hill
		hill_node.material_override = _rock
		hill_node.scale = Vector3(1.7,1.0,1.3)
		hill_node.position = Vector3(-760.0 + float(i % 7) * 245.0, 10.0, 650.0 if i < 7 else -650.0)
		add_child(hill_node)


func _build_second_city_and_bridges() -> void:
	# Twelve drivable crossings over the Great River connect Angel Valley to
	# a separate regional city on the far eastern bank.
	for z in [-660.0,-540.0,-420.0,-300.0,-180.0,-60.0,60.0,180.0,300.0,420.0,540.0,660.0]:
		_road_strip("Twin_City_River_Approach_West", Vector3(265,0.42,z), Vector3(190.0,0.32,18.0), true)
		_road_strip("Twin_City_River_Bridge", Vector3(360,0.48,z), Vector3(190.0,0.36,18.0), true)
		_road_strip("Twin_City_River_Approach_East", Vector3(455,0.42,z), Vector3(190.0,0.32,18.0), true)
		for side in [-1.0,1.0]:
			_box("Twin_City_Bridge_Railing", Vector3(570.0,1.0,0.45), Vector3(455,1.25,z+side*8.8), _wall[1])
	# A long arterial links every bridge approach to the new city's street grid.
	_road_strip("New_Harbor_City_West_Boulevard", Vector3(760,0,0), Vector3(8.0,0.18,1450.0), false)
	for z in [-660.0,-540.0,-420.0,-300.0,-180.0,-60.0,60.0,180.0,300.0,420.0,540.0,660.0]:
		_road_strip("New_Harbor_City_Bridge_Connector", Vector3(650,0.36,z), Vector3(410.0,0.18,12.0), true)
	# Second city: 120 exterior buildings, civic landmarks, and a walkable road grid.
	var city_center := Vector2(970.0, 0.0)
	for street in range(-3,4):
		var sx := city_center.x + float(street) * 52.0
		var sz := city_center.y + float(street) * 52.0
		_road_strip("New_Harbor_City_Avenue", Vector3(sx,0,0), Vector3(8.0,0.18,430.0), false)
		_road_strip("New_Harbor_City_Cross_Street", Vector3(city_center.x,0,sz), Vector3(430.0,0.18,8.0), true)
	for col in range(12):
		for row in range(10):
			var x := 830.0 + float(col) * 25.0
			var z := -112.0 + float(row) * 25.0
			var idx := col * 10 + row
			var h := 7.0 + float((idx * 5) % 9) * 2.0
			_town_building("New_Harbor_City_Building_%03d" % idx, Vector3(x,0,z), idx + 2, 14.0 + float(idx % 3) * 2.0, h, 14.0)
	_town_building("New_Harbor_City_Hall", Vector3(970,0,205), 1, 34,18,24)
	_town_building("New_Harbor_City_Hospital", Vector3(1080,0,205), 2, 30,14,22)
	_town_building("New_Harbor_City_Station", Vector3(860,0,205), 0, 32,11,22)
	_town_building("New_Harbor_City_Market", Vector3(970,0,-205), 3, 42,12,30)
	# Green waterfront park, trees, and a promenade beside the far bank.
	_box("New_Harbor_Waterfront_Park", Vector3(360,0.12,54), Vector3(970,0.01,270), _grass)
	_road_strip("New_Harbor_Waterfront_Promenade", Vector3(970,0.08,238), Vector3(360,0.16,5.0), true)
	for i in range(28):
		var tx := 800.0 + float((i * 37) % 340)
		var tz := 250.0 + float((i * 19) % 42)
		_tree(Vector3(tx,0,tz), 1.0 + float(i % 4) * 0.16)


func _build_coastal_beach() -> void:
	# A small sandy visitor beach on the west shore of Angel Bay.
	_box("Angel_Bay_Sandy_Beach", Vector3(100.0,0.18,220.0), Vector3(488.0,0.02,-650.0), _sand)
	for i in range(4):
		var z := -725.0 + float(i) * 48.0
		var umbrella_pole := CylinderMesh.new()
		umbrella_pole.top_radius = 0.055
		umbrella_pole.bottom_radius = 0.075
		umbrella_pole.height = 2.25
		var pole_node := MeshInstance3D.new()
		pole_node.name = "Beach_Umbrella_Pole_%02d" % i
		pole_node.mesh = umbrella_pole
		pole_node.material_override = _roof[i % _roof.size()]
		pole_node.position = Vector3(488.0 + float(i % 2) * 28.0, 1.15, z)
		add_child(pole_node)
		var canopy := SphereMesh.new()
		canopy.radius = 1.75
		canopy.height = 0.7
		var canopy_node := MeshInstance3D.new()
		canopy_node.name = "Beach_Umbrella_Canopy_%02d" % i
		canopy_node.mesh = canopy
		canopy_node.scale = Vector3(1.0,0.42,1.0)
		canopy_node.material_override = _wall[i % _wall.size()]
		canopy_node.position = pole_node.position + Vector3(0,1.25,0)
		add_child(canopy_node)
		_box("Beach_Sun_Lounger_%02d" % i, Vector3(2.0,0.18,0.72), pole_node.position + Vector3(2.0,-0.9,0.0), _roof[(i+1) % _roof.size()])
		_box("Beach_Lounger_Back_%02d" % i, Vector3(0.18,0.78,0.72), pole_node.position + Vector3(2.9,-0.55,0.0), _roof[(i+1) % _roof.size()])
