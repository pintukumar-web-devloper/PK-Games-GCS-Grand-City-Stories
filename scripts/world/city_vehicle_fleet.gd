extends Node3D
## Procedural vehicle catalogue and ambient traffic for Angel Valley.
## 60 car variants, 20 motorcycle variants, 3 aircraft and 3 helicopters.
## Models are original low-poly procedural meshes; traffic is visual-only.

@export var traffic_cars := 24
@export var traffic_bikes := 12
@export var parked_cars := 0
@export var aircraft_count := 0
@export var helicopter_count := 0
@export var traffic_speed := 7.0

var _palette: Array[StandardMaterial3D] = []
var _glass: StandardMaterial3D
var _rubber: StandardMaterial3D
var _metal: StandardMaterial3D
var _lamp: StandardMaterial3D
var _traffic: Array[Dictionary] = []
var _air: Array[Dictionary] = []
var _clock := 0.0

const CAR_NAMES := [
	"Compact Hatchback",
	"Family Hatchback",
	"City Sedan",
	"Executive Sedan",
	"Luxury Sedan",
	"Sport Sedan",
	"Grand Tourer",
	"Muscle Coupe",
	"Supercar",
	"Hypercar",
	"Offroad SUV",
	"Luxury SUV",
	"Family SUV",
	"Compact SUV",
	"Pickup Truck",
	"Double Cab Pickup",
	"Delivery Van",
	"Passenger Van",
	"Minivan",
	"Taxi Sedan",
	"Police Sedan",
	"Police SUV",
	"Fire Response SUV",
	"Ambulance Van",
	"City Service Van",
	"Electric Hatchback",
	"Electric Sedan",
	"Electric SUV",
	"Classic Coupe",
	"Retro Sedan",
	"Convertible",
	"Roadster",
	"Track Coupe",
	"Rally Hatchback",
	"Rally Sedan",
	"Racing Coupe",
	"Armoured Utility",
	"Airport Shuttle",
	"City Mini Bus",
	"Touring Van",
	"Premium Crossover",
	"Sport Crossover",
	"Long Wheelbase Sedan",
	"Estate Wagon",
	"Compact Wagon",
	"Offroad 4x4",
	"Desert SUV",
	"Urban Utility",
	"Luxury Coupe",
	"Grand Limousine",
	"Performance SUV",
	"Electric Coupe",
	"Electric Pickup",
	"Vintage Muscle",
	"Modern Muscle",
	"Compact Taxi",
	"Premium Taxi",
	"Police Interceptor",
	"Rescue Utility",
	"Concept GT"
]
const AMBIENT_CAR_MODELS := [
	"res://Mercedes_Benz_GLS_580.glb",
	"res://converted_assets/Range_Rover_Sports_2018_.FBX_.zip__Range_Rover_Sports_2018_.FBX.glb",
	"res://gt-race-car.glb",
	"res://supercar.glb",
	"res://converted_assets/r8.glb",
	"res://converted_assets/Free_Brutalist_Automotive_3D_Scene_v01.glb",
	"res://converted_assets/Ford_Crown_Victoria_Police_Interceptor.glb",
	"res://assets/vehicles/cars/black-car.glb",
	"res://assets/vehicles/cars/luxury-limousine.glb"
]
const AMBIENT_BIKE_MODELS := ["res://race-sport-bike.glb"]

const BIKE_NAMES := [
	"Commuter 100",
	"Commuter 125",
	"Street 150",
	"Street 200",
	"Sport 250",
	"Sport 300",
	"Naked 400",
	"Naked 650",
	"Superbike 1000",
	"Touring Bike",
	"Adventure Bike",
	"Dual Sport",
	"Cruiser",
	"Classic Roadster",
	"Cafe Racer",
	"Electric Scooter",
	"City Scooter",
	"Delivery Scooter",
	"Police Motorcycle",
	"Track Motorcycle"
]


func _ready() -> void:
	_make_materials()
	_spawn_traffic()
	_spawn_bike_traffic()
	_spawn_parked_cars()
	_spawn_garage_displays()
	_spawn_aircraft()
	_spawn_helicopters()


func _process(delta: float) -> void:
	_clock += delta
	for item in _traffic:
		var node: Node3D = item.node
		var distance: float = float(item.distance) + traffic_speed * float(item.speed_scale) * delta
		var length: float = float(item.length)
		if distance >= length:
			distance = fposmod(distance, length)
		item.distance = distance
		if item.has("path"):
			var path: Array = item.path
			var remaining := distance
			for segment in range(path.size()):
				var a: Vector3 = path[segment]
				var b: Vector3 = path[(segment + 1) % path.size()]
				var segment_length := a.distance_to(b)
				if remaining <= segment_length:
					var direction := (b - a).normalized()
					node.position = a.lerp(b, remaining / maxf(segment_length, 0.001))
					node.rotation.y = atan2(-direction.x, -direction.z)
					break
				remaining -= segment_length
		else:
			var route: int = int(item.route)
			if route == 0:
				node.position = Vector3(-82.0, 0.0, -188.0 + distance)
				node.rotation.y = PI
			elif route == 1:
				node.position = Vector3(-218.0 + distance, 0.0, 64.0)
				node.rotation.y = -PI * 0.5
			elif route == 2:
				node.position = Vector3(44.0, 0.0, 188.0 - distance)
				node.rotation.y = 0.0
			else:
				node.position = Vector3(218.0 - distance, 0.0, 110.0)
				node.rotation.y = PI * 0.5
		for wheel in item.wheels:
			(wheel as Node3D).rotate_x(delta * 8.0 * float(item.speed_scale))
	for item in _air:
		var node: Node3D = item.node
		var phase: float = _clock * float(item.speed) + float(item.phase)
		if item.kind == "plane":
			node.position = Vector3(
				cos(phase) * 125.0, 55.0 + sin(phase * 2.0) * 2.2, 292.0 + sin(phase) * 22.0
			)
			node.rotation.y = -phase
		else:
			node.position = Vector3(
				float(item.base_x) + cos(phase) * 24.0,
				18.0 + sin(phase * 1.7) * 1.8,
				float(item.base_z) + sin(phase) * 24.0
			)
			node.rotation.y = -phase
			(item.rotor as Node3D).rotate_y(delta * 16.0)


func car_catalogue_size() -> int:
	return 60


func bike_catalogue_size() -> int:
	return 20


func create_car(index: int) -> Node3D:
	return _make_car(index % 60)


func create_bike(index: int) -> Node3D:
	return _make_bike(index % 20)


func create_aircraft(index: int) -> Node3D:
	return _make_plane(index % 3)


func create_helicopter(index: int) -> Node3D:
	return _make_helicopter(index % 3)


func get_car_name(index: int) -> String:
	return CAR_NAMES[index % CAR_NAMES.size()]


func get_bike_name(index: int) -> String:
	return BIKE_NAMES[index % BIKE_NAMES.size()]


func _make_materials() -> void:
	for color in [
		Color(0.78, 0.08, 0.07),
		Color(0.05, 0.18, 0.42),
		Color(0.78, 0.78, 0.74),
		Color(0.07, 0.08, 0.09),
		Color(0.72, 0.53, 0.12),
		Color(0.10, 0.35, 0.23),
		Color(0.43, 0.12, 0.52),
		Color(0.12, 0.53, 0.62),
		Color(0.65, 0.65, 0.67),
		Color(0.22, 0.24, 0.28),
		Color(0.86, 0.82, 0.70),
		Color(0.30, 0.39, 0.48)
	]:
		var m := StandardMaterial3D.new()
		m.albedo_color = color
		m.roughness = 0.48
		m.metallic = 0.28
		_palette.append(m)
	_glass = _material(Color(0.035, 0.12, 0.18), 0.35, 0.18)
	_glass.cull_mode = BaseMaterial3D.CULL_DISABLED
	_rubber = _material(Color(0.025, 0.028, 0.032), 0.0, 0.94)
	_metal = _material(Color(0.43, 0.47, 0.50), 0.75, 0.28)
	_lamp = _material(Color(0.95, 0.86, 0.57), 0.1, 0.3)
	_lamp.emission_enabled = true
	_lamp.emission = Color(0.9, 0.72, 0.35)


func _material(color: Color, metal: float, rough: float) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.metallic = metal
	m.roughness = rough
	return m


func _spawn_traffic() -> void:
	var loops := [
		[
			Vector3(-560.0, 0.0, -560.0),
			Vector3(560.0, 0.0, -560.0),
			Vector3(560.0, 0.0, 560.0),
			Vector3(-560.0, 0.0, 560.0)
		],
		[
			Vector3(-820.0, 0.0, -820.0),
			Vector3(820.0, 0.0, -820.0),
			Vector3(820.0, 0.0, 820.0),
			Vector3(-820.0, 0.0, 820.0)
		],
		[
			Vector3(-1100.0, 0.0, -1050.0),
			Vector3(1100.0, 0.0, -1050.0),
			Vector3(1100.0, 0.0, 1050.0),
			Vector3(-1100.0, 0.0, 1050.0)
		],
		[
			Vector3(-1650.0, 0.0, -1650.0),
			Vector3(1650.0, 0.0, -1650.0),
			Vector3(1650.0, 0.0, 1650.0),
			Vector3(-1650.0, 0.0, 1650.0)
		],
		[
			Vector3(-560.0, 0.0, 550.0),
			Vector3(-560.0, 0.0, 584.0),
			Vector3(-560.0, 6.12, 644.0),
			Vector3(-560.0, 6.12, 756.0),
			Vector3(-560.0, 0.0, 816.0),
			Vector3(-560.0, 0.0, 820.0),
			Vector3(-1100.0, 0.0, 820.0),
			Vector3(-1100.0, 0.0, 550.0)
		],
		[
			Vector3(560.0, 0.0, 550.0),
			Vector3(560.0, 0.0, 584.0),
			Vector3(560.0, 6.12, 644.0),
			Vector3(560.0, 6.12, 756.0),
			Vector3(560.0, 0.0, 816.0),
			Vector3(560.0, 0.0, 820.0),
			Vector3(1100.0, 0.0, 820.0),
			Vector3(1100.0, 0.0, 550.0)
		],
		[
			Vector3(-140.0, 0.0, 550.0),
			Vector3(-140.0, 0.0, 584.0),
			Vector3(-140.0, 6.12, 644.0),
			Vector3(-140.0, 6.12, 756.0),
			Vector3(-140.0, 0.0, 816.0),
			Vector3(-140.0, 0.0, 820.0),
			Vector3(-550.0, 0.0, 820.0),
			Vector3(-550.0, 0.0, 550.0)
		],
		[
			Vector3(280.0, 0.0, 550.0),
			Vector3(280.0, 0.0, 584.0),
			Vector3(280.0, 6.12, 644.0),
			Vector3(280.0, 6.12, 756.0),
			Vector3(280.0, 0.0, 816.0),
			Vector3(280.0, 0.0, 820.0),
			Vector3(550.0, 0.0, 820.0),
			Vector3(550.0, 0.0, 550.0)
		]
	]
	for i in range(traffic_cars):
		var car := _make_traffic_car(i)
		car.name = "AI_Traffic_Car_%02d" % i
		add_child(car)
		var path: Array = loops[i % loops.size()]
		var total := 0.0
		for segment in range(path.size()):
			total += (path[(segment + 1) % path.size()] as Vector3).distance_to(path[segment])
		var distance := fposmod(float(i) * total / float(traffic_cars), total)
		_traffic.append(
			{
				"node": car,
				"path": path,
				"distance": distance,
				"length": total,
				"speed_scale": 0.72 + float(i % 6) * 0.09,
				"wheels": car.get_meta("wheels")
			}
		)


func _spawn_bike_traffic() -> void:
	var loops := [
		[
			Vector3(-557.0, 0.0, -557.0),
			Vector3(557.0, 0.0, -557.0),
			Vector3(557.0, 0.0, 557.0),
			Vector3(-557.0, 0.0, 557.0)
		],
		[
			Vector3(-817.0, 0.0, -817.0),
			Vector3(817.0, 0.0, -817.0),
			Vector3(817.0, 0.0, 817.0),
			Vector3(-817.0, 0.0, 817.0)
		],
		[
			Vector3(-1097.0, 0.0, -1050.0),
			Vector3(1097.0, 0.0, -1050.0),
			Vector3(1097.0, 0.0, 1050.0),
			Vector3(-1097.0, 0.0, 1050.0)
		],
		[
			Vector3(-557.0, 0.0, 550.0),
			Vector3(-557.0, 0.0, 584.0),
			Vector3(-557.0, 6.12, 644.0),
			Vector3(-557.0, 6.12, 756.0),
			Vector3(-557.0, 0.0, 816.0),
			Vector3(-557.0, 0.0, 820.0),
			Vector3(-1097.0, 0.0, 820.0),
			Vector3(-1097.0, 0.0, 550.0)
		]
	]
	for i in range(traffic_bikes):
		var bike := _make_traffic_bike(i)
		bike.name = "AI_Traffic_Bike_%02d" % i
		add_child(bike)
		var path: Array = loops[i % loops.size()]
		var total := 0.0
		for segment in range(path.size()):
			total += (path[(segment + 1) % path.size()] as Vector3).distance_to(path[segment])
		var distance := fposmod(float(i) * total / float(traffic_bikes), total)
		_traffic.append(
			{
				"node": bike,
				"path": path,
				"distance": distance,
				"length": total,
				"speed_scale": 0.88 + float(i % 5) * 0.08,
				"wheels": bike.get_meta("wheels")
			}
		)


func _make_traffic_car(index: int) -> Node3D:
	var model_path: String = AMBIENT_CAR_MODELS[index % AMBIENT_CAR_MODELS.size()]
	var root := Node3D.new()
	root.name = "Imported_Traffic_Vehicle"
	var model := _load_runtime_vehicle(model_path)
	if model != null:
		model.name = "Imported_Vehicle_Model"
		model.scale = Vector3.ONE * 0.82
		root.add_child(model)
	root.set_meta("wheels", [])
	return root


func _make_traffic_bike(index: int) -> Node3D:
	var root := Node3D.new()
	root.name = "Imported_Traffic_Motorcycle"
	var model := _load_runtime_vehicle(AMBIENT_BIKE_MODELS[0])
	if model != null:
		model.name = "Imported_Motorcycle_Model"
		model.scale = Vector3.ONE * 0.78
		root.add_child(model)
	root.set_meta("wheels", [])
	return root


func _load_runtime_vehicle(path: String) -> Node3D:
	var document := GLTFDocument.new()
	var state := GLTFState.new()
	var error := document.append_from_file(path, state)
	if error != OK:
		push_warning("GCS vehicle: runtime GLB import failed: " + path)
		return null
	var scene := document.generate_scene(state)
	if scene is Node3D:
		return scene as Node3D
	return null


func _spawn_parked_cars() -> void:
	for i in range(parked_cars):
		var car := _make_car(i * 7 + 11)
		car.name = "Parked_Car_%02d" % i
		car.position = Vector3(-105.0 + float(i) * 13.0, 0.0, 34.0 if i % 2 == 0 else 38.0)
		car.rotation.y = PI if i % 2 == 0 else 0.0
		add_child(car)


func _spawn_garage_displays() -> void:
	# Seven varied garages. Repeated catalogue designs are intentional; each site has a different mix.
	_build_display_garage("Central_Car_Garage", Vector3(255.0, 0.0, -270.0), 20, 0, 0)
	_build_display_garage("Riverside_Bike_Garage", Vector3(-230.0, 0.0, -275.0), 0, 20, 7)
	_build_display_garage("Airport_Car_Garage", Vector3(340.0, 0.0, 245.0), 30, 0, 13)
	_build_display_garage("Grand_Motor_Park", Vector3(-340.0, 0.0, 245.0), 40, 10, 21)
	_build_display_garage("Highway_Mixed_Garage", Vector3(15.0, 0.0, 300.0), 25, 15, 29)
	_build_display_garage("West_Bike_Centre", Vector3(360.0, 0.0, -300.0), 15, 20, 37)
	_build_display_garage("South_Mixed_Garage", Vector3(-360.0, 0.0, -300.0), 20, 10, 43)


func _build_display_garage(
	label: String, origin: Vector3, car_count: int, bike_count: int, seed: int
) -> void:
	var garage := Node3D.new()
	garage.name = label
	garage.position = origin
	add_child(garage)
	var total := car_count + bike_count
	var columns := 8
	var rows := int(ceil(float(total) / float(columns)))
	var width := maxf(42.0, float(columns) * 8.2 + 8.0)
	var depth := maxf(34.0, float(rows) * 7.2 + 8.0)
	var half_w := width * 0.5
	var half_d := depth * 0.5
	var roof_material := _material(Color(0.16, 0.19, 0.22), 0.45, 0.72)
	var floor_material := _material(Color(0.24, 0.25, 0.23), 0.05, 0.95)
	var frame_material := _material(Color(0.34, 0.36, 0.38), 0.65, 0.5)
	_add_garage_box(
		garage, "Garage_Floor", Vector3(width, 0.25, depth), Vector3(0, 0.0, 0), floor_material
	)
	_add_garage_box(
		garage,
		"Garage_Roof",
		Vector3(width + 1.0, 0.45, depth + 1.0),
		Vector3(0, 7.0, 0),
		roof_material
	)
	for x in [-half_w + 1.0, half_w - 1.0]:
		for z in [-half_d + 1.0, half_d - 1.0]:
			_add_garage_box(
				garage,
				"Garage_Support",
				Vector3(0.45, 7.0, 0.45),
				Vector3(x, 3.5, z),
				frame_material
			)
	_add_garage_box(
		garage,
		"Garage_Sign",
		Vector3(minf(width - 8.0, 24.0), 1.5, 0.3),
		Vector3(0, 5.8, -half_d - 0.2),
		_palette[4]
	)
	var sign_label := Label3D.new()
	sign_label.text = label.replace("_", " ").to_upper()
	sign_label.position = Vector3(0, 5.8, -half_d - 0.35)
	sign_label.font_size = 42
	sign_label.pixel_size = 0.012
	garage.add_child(sign_label)
	var slot := 0
	for i in range(car_count):
		var car_index := (seed + i * 7) % CAR_NAMES.size()
		var car := _make_traffic_car(car_index)
		car.name = "Stored_Car_%02d" % (i + 1)
		var col := slot % columns
		var row := int(slot / columns)
		car.position = Vector3(
			-half_w + 5.5 + float(col) * 8.2, 0.18, -half_d + 5.0 + float(row) * 7.2
		)
		car.rotation.y = PI
		garage.add_child(car)
		slot += 1
	for i in range(bike_count):
		var bike_index := (seed * 3 + i * 5) % BIKE_NAMES.size()
		var bike := _make_traffic_bike(bike_index)
		bike.name = "Stored_Bike_%02d" % (i + 1)
		var col := slot % columns
		var row := int(slot / columns)
		bike.position = Vector3(
			-half_w + 5.5 + float(col) * 8.2, 0.12, -half_d + 5.0 + float(row) * 7.2
		)
		bike.rotation.y = PI
		garage.add_child(bike)
		slot += 1


func _add_garage_box(
	parent: Node3D, label: String, dimensions: Vector3, position: Vector3, material: Material
) -> void:
	var mesh := BoxMesh.new()
	mesh.size = dimensions
	var visual := MeshInstance3D.new()
	visual.name = label
	visual.mesh = mesh
	visual.material_override = material
	visual.position = position
	parent.add_child(visual)


func _make_car(index: int) -> Node3D:
	var root := Node3D.new()
	root.name = "Car_%02d_%s" % [index + 1, CAR_NAMES[index]]
	var paint: Material = _palette[index % _palette.size()]
	var vehicle_name: String = CAR_NAMES[index].to_lower()
	var is_pickup: bool = vehicle_name.contains("pickup")
	var is_van: bool = vehicle_name.contains("van") or vehicle_name.contains("bus")
	var is_suv: bool = (
		vehicle_name.contains("suv")
		or vehicle_name.contains("crossover")
		or vehicle_name.contains("4x4")
	)
	var is_sport: bool = (
		vehicle_name.contains("sport")
		or vehicle_name.contains("coupe")
		or vehicle_name.contains("supercar")
		or vehicle_name.contains("hypercar")
		or vehicle_name.contains("gt")
	)
	var length := 4.0 + float(index % 4) * 0.28
	var width := 1.85 + float(index % 3) * 0.12
	var ride_height := 0.48
	var body_height := 1.05 + float(index % 4) * 0.10
	var cabin_height := 0.78 + float(index % 3) * 0.08
	var cabin_len_scale := 0.52
	var cabin_center_z := -0.08
	if is_pickup:
		length = 5.15
		width = 2.02
		body_height = 1.30
		cabin_height = 0.82
		cabin_len_scale = 0.40
		cabin_center_z = -0.42
	elif is_van:
		length = 4.8
		width = 2.0
		body_height = 1.38
		cabin_height = 1.18
		cabin_len_scale = 0.66
		cabin_center_z = 0.02
	elif is_suv:
		length = 4.55
		width = 1.98
		body_height = 1.28
		cabin_height = 0.98
		cabin_len_scale = 0.58
	elif is_sport:
		length = 4.38
		width = 1.92
		body_height = 0.96
		cabin_height = 0.68
		cabin_len_scale = 0.46
		cabin_center_z = 0.05
	elif vehicle_name.contains("limousine"):
		length = 5.75
		width = 1.95
		cabin_len_scale = 0.62
	var cabin_bottom := ride_height + body_height * 0.72
	var front_wheel_z := -length * (0.32 if is_pickup else 0.31)
	var rear_wheel_z := length * (0.34 if is_pickup else 0.31)
	_make_vehicle_shell(
		root,
		"Body",
		[
			{"z": -length * 0.5, "width": 0.34, "top": body_height * 0.78},
			{"z": -length * 0.39, "width": 0.50, "top": body_height * 0.98},
			{"z": length * 0.30, "width": 0.50, "top": body_height},
			{"z": length * 0.5, "width": 0.39, "top": body_height * 0.88}
		],
		width,
		ride_height,
		body_height,
		paint
	)
	if is_pickup:
		_box(
			root,
			"Pickup_Bed_Floor",
			Vector3(width * 0.78, 0.12, length * 0.30),
			Vector3(0, ride_height + body_height * 0.98, length * 0.31),
			_rubber
		)
		for bed_side in [-1.0, 1.0]:
			_box(
				root,
				"Pickup_Bed_Side_Wall",
				Vector3(0.10, 0.42, length * 0.30),
				Vector3(bed_side * width * 0.40, ride_height + body_height + 0.20, length * 0.31),
				paint
			)
		_box(
			root,
			"Pickup_Tailgate",
			Vector3(width * 0.80, 0.42, 0.10),
			Vector3(0, ride_height + body_height + 0.20, length * 0.46),
			paint
		)
	var cabin_width := width * 0.78
	var cabin_len := length * cabin_len_scale
	var cabin_front_z := cabin_center_z - cabin_len * 0.5
	var cabin_rear_z := cabin_center_z + cabin_len * 0.5
	var cabin_top := cabin_bottom + cabin_height
	_make_vehicle_shell(
		root,
		"Cabin",
		[
			{"z": cabin_front_z, "width": 0.34, "top": 0.22},
			{"z": cabin_center_z - cabin_len * 0.30, "width": 0.50, "top": cabin_height},
			{"z": cabin_center_z + cabin_len * 0.31, "width": 0.48, "top": cabin_height},
			{"z": cabin_rear_z, "width": 0.34, "top": 0.28}
		],
		cabin_width,
		cabin_bottom,
		cabin_height,
		paint
	)
	_add_vehicle_quad(
		root,
		"Windshield",
		[
			Vector3(-cabin_width * 0.34, cabin_bottom + 0.20, cabin_front_z + 0.02),
			Vector3(cabin_width * 0.34, cabin_bottom + 0.20, cabin_front_z + 0.02),
			Vector3(cabin_width * 0.46, cabin_top - 0.12, cabin_center_z - cabin_len * 0.30),
			Vector3(-cabin_width * 0.46, cabin_top - 0.12, cabin_center_z - cabin_len * 0.30)
		],
		_glass
	)
	_add_vehicle_quad(
		root,
		"Rear_Window",
		[
			Vector3(cabin_width * 0.46, cabin_top - 0.12, cabin_center_z + cabin_len * 0.31),
			Vector3(-cabin_width * 0.46, cabin_top - 0.12, cabin_center_z + cabin_len * 0.31),
			Vector3(-cabin_width * 0.34, cabin_bottom + 0.20, cabin_rear_z - 0.02),
			Vector3(cabin_width * 0.34, cabin_bottom + 0.20, cabin_rear_z - 0.02)
		],
		_glass
	)
	for side in [-1.0, 1.0]:
		for window_section in range(2):
			var front_z := (
				cabin_center_z - cabin_len * 0.28 + float(window_section) * cabin_len * 0.39
			)
			var rear_z := front_z + cabin_len * 0.34
			var lower_y := cabin_bottom + 0.20
			var upper_y := cabin_top - 0.14
			var side_x: float = side * cabin_width * 0.49
			_add_vehicle_quad(
				root,
				"Side_Window_%d" % window_section,
				[
					Vector3(side_x, lower_y, front_z),
					Vector3(side_x, lower_y, rear_z),
					Vector3(side_x, upper_y, rear_z - 0.035),
					Vector3(side_x, upper_y, front_z + 0.035)
				],
				_glass
			)
		_box(
			root,
			"Door_Handle",
			Vector3(0.06, 0.06, 0.24),
			Vector3(side * (width * 0.5 + 0.025), ride_height + body_height * 0.55, 0.34),
			_metal
		)
		_box(
			root,
			"Headlight",
			Vector3(0.42, 0.18, 0.08),
			Vector3(side * width * 0.32, 0.91, -length * 0.5 - 0.045),
			_lamp
		)
		_box(
			root,
			"Tail_Light",
			Vector3(0.34, 0.2, 0.08),
			Vector3(side * width * 0.34, 0.9, length * 0.5 + 0.045),
			_palette[0]
		)
		_box(
			root,
			"Mirror",
			Vector3(0.18, 0.16, 0.24),
			Vector3(side * (width * 0.5 + 0.08), 1.48, -0.58),
			_metal
		)
	var wheels: Array[Node3D] = []
	for x in [-width * 0.48, width * 0.48]:
		for z in [front_wheel_z, rear_wheel_z]:
			var wheel := _wheel(
				root, Vector3(x, 0.53, z), 0.39 if not is_suv and not is_pickup else 0.44
			)
			wheels.append(wheel)
	_box(
		root,
		"Front_Bumper",
		Vector3(width * 0.94, 0.2, 0.18),
		Vector3(0, 0.48, -length * 0.5),
		_metal
	)
	_box(
		root,
		"Rear_Bumper",
		Vector3(width * 0.94, 0.2, 0.18),
		Vector3(0, 0.48, length * 0.5),
		_metal
	)
	root.set_meta("wheels", wheels)
	return root


func _make_vehicle_shell(
	parent: Node3D,
	label: String,
	profiles: Array[Dictionary],
	width: float,
	bottom_y: float,
	height: float,
	material: Material
) -> MeshInstance3D:
	var rings: Array[Array] = []
	for profile in profiles:
		var half_width: float = width * float(profile["width"]) * 0.5
		var top_y: float = bottom_y + float(profile["top"])
		var corner := minf(0.16, height * 0.16)
		rings.append(
			[
				Vector3(-half_width * 0.72, bottom_y, float(profile["z"])),
				Vector3(half_width * 0.72, bottom_y, float(profile["z"])),
				Vector3(half_width, bottom_y + corner, float(profile["z"])),
				Vector3(half_width, top_y - corner, float(profile["z"])),
				Vector3(half_width * 0.72, top_y, float(profile["z"])),
				Vector3(-half_width * 0.72, top_y, float(profile["z"])),
				Vector3(-half_width, top_y - corner, float(profile["z"])),
				Vector3(-half_width, bottom_y + corner, float(profile["z"]))
			]
		)
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	for ring_index in range(rings.size() - 1):
		var front: Array = rings[ring_index]
		var rear: Array = rings[ring_index + 1]
		for point_index in range(front.size()):
			var next_index := (point_index + 1) % front.size()
			_add_vehicle_triangle(surface, front[point_index], rear[next_index], rear[point_index])
			_add_vehicle_triangle(surface, front[point_index], front[next_index], rear[next_index])
	_add_vehicle_cap(surface, rings[0], true)
	_add_vehicle_cap(surface, rings[rings.size() - 1], false)
	surface.generate_normals()
	var visual := MeshInstance3D.new()
	visual.name = label
	visual.mesh = surface.commit()
	visual.material_override = material
	parent.add_child(visual)
	return visual


func _add_vehicle_cap(surface: SurfaceTool, ring: Array, front_cap: bool) -> void:
	var center := Vector3.ZERO
	for point in ring:
		center += point
	center /= float(ring.size())
	for point_index in range(ring.size()):
		var next_index := (point_index + 1) % ring.size()
		if front_cap:
			_add_vehicle_triangle(surface, center, ring[next_index], ring[point_index])
		else:
			_add_vehicle_triangle(surface, center, ring[point_index], ring[next_index])


func _add_vehicle_triangle(surface: SurfaceTool, a: Vector3, b: Vector3, c: Vector3) -> void:
	for point in [a, b, c]:
		surface.set_uv(Vector2(point.x, point.z))
		surface.add_vertex(point)


func _add_vehicle_quad(
	parent: Node3D, label: String, points: Array[Vector3], material: Material
) -> void:
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	_add_vehicle_triangle(surface, points[0], points[1], points[2])
	_add_vehicle_triangle(surface, points[0], points[2], points[3])
	surface.generate_normals()
	var visual := MeshInstance3D.new()
	visual.name = label
	visual.mesh = surface.commit()
	visual.material_override = material
	parent.add_child(visual)


func _wheel(parent: Node3D, pos: Vector3, radius: float) -> Node3D:
	var wheel := Node3D.new()
	wheel.position = pos
	parent.add_child(wheel)
	var wheel_detail := Node3D.new()
	wheel_detail.name = "Wheel_Assembly"
	wheel_detail.rotation.z = PI * 0.5
	wheel.add_child(wheel_detail)
	var mesh := CylinderMesh.new()
	mesh.top_radius = radius
	mesh.bottom_radius = radius
	mesh.height = 0.22
	mesh.radial_segments = 32
	var visual := MeshInstance3D.new()
	visual.mesh = mesh
	visual.material_override = _rubber
	wheel_detail.add_child(visual)
	var hub := CylinderMesh.new()
	hub.top_radius = radius * 0.43
	hub.bottom_radius = radius * 0.43
	hub.height = 0.235
	hub.radial_segments = 24
	var hub_node := MeshInstance3D.new()
	hub_node.mesh = hub
	hub_node.material_override = _metal
	wheel_detail.add_child(hub_node)
	var spoke_surface := SurfaceTool.new()
	spoke_surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	for spoke_index in range(5):
		var angle := TAU * float(spoke_index) / 5.0
		var center := Vector3(sin(angle) * radius * 0.2, 0.0, cos(angle) * radius * 0.2)
		_append_vehicle_box(
			spoke_surface, center, Vector3(0.07, 0.065, radius * 0.5), Basis(Vector3.UP, angle)
		)
	spoke_surface.generate_normals()
	var spokes := MeshInstance3D.new()
	spokes.name = "Alloy_Spokes"
	spokes.mesh = spoke_surface.commit()
	spokes.material_override = _metal
	wheel_detail.add_child(spokes)
	return wheel


func _append_vehicle_box(
	surface: SurfaceTool, center: Vector3, size: Vector3, basis: Basis
) -> void:
	var half := size * 0.5
	var corners := [
		center + basis * Vector3(-half.x, -half.y, -half.z),
		center + basis * Vector3(half.x, -half.y, -half.z),
		center + basis * Vector3(half.x, half.y, -half.z),
		center + basis * Vector3(-half.x, half.y, -half.z),
		center + basis * Vector3(-half.x, -half.y, half.z),
		center + basis * Vector3(half.x, -half.y, half.z),
		center + basis * Vector3(half.x, half.y, half.z),
		center + basis * Vector3(-half.x, half.y, half.z)
	]
	var faces := [
		[0, 3, 2, 1], [4, 5, 6, 7], [0, 4, 7, 3], [1, 2, 6, 5], [0, 1, 5, 4], [3, 7, 6, 2]
	]
	for face in faces:
		for vertex_index in [face[0], face[1], face[2], face[0], face[2], face[3]]:
			var point: Vector3 = corners[vertex_index]
			surface.set_uv(Vector2(point.x, point.z))
			surface.add_vertex(point)


func _make_bike(index: int) -> Node3D:
	var root := Node3D.new()
	root.name = "Bike_%02d_%s" % [index + 1, BIKE_NAMES[index]]
	var paint: Material = _palette[(index * 3 + 1) % _palette.size()]
	var bike_wheels: Array[Node3D] = []
	for z in [-0.92, 0.92]:
		bike_wheels.append(_wheel(root, Vector3(0, 0.55, z), 0.43))
	var rear_pivot := Vector3(0, 0.88, 0.68)
	var crank := Vector3(0, 0.90, 0.04)
	var head_pivot := Vector3(0, 1.23, -0.60)
	var fork_base := Vector3(0, 0.67, -0.70)
	_rod_between(root, "Frame_Upper_Rail", rear_pivot, head_pivot, 0.085, _metal)
	_rod_between(root, "Frame_Lower_Rail", crank, head_pivot, 0.085, _metal)
	_rod_between(root, "Frame_Seat_Rail", rear_pivot, crank, 0.075, _metal)
	_rod_between(root, "Rear_Swingarm", Vector3(0, 0.60, 0.92), crank, 0.065, _metal)
	_rod_between(
		root,
		"Front_Fork_Left",
		fork_base + Vector3(-0.09, 0, 0),
		head_pivot + Vector3(-0.09, 0, 0),
		0.055,
		_metal
	)
	_rod_between(
		root,
		"Front_Fork_Right",
		fork_base + Vector3(0.09, 0, 0),
		head_pivot + Vector3(0.09, 0, 0),
		0.055,
		_metal
	)
	var tank := _sphere_part(root, "Fuel_Tank", 0.37, Vector3(0, 1.18, -0.12), paint)
	tank.scale = Vector3(1.0, 0.72, 1.15)
	var seat := _sphere_part(root, "Seat", 0.28, Vector3(0, 1.43, 0.48), _rubber)
	seat.scale = Vector3(0.88, 0.30, 1.35)
	_rod_between(
		root, "Handlebar", Vector3(-0.48, 1.42, -0.63), Vector3(0.48, 1.42, -0.63), 0.045, _metal
	)
	var headlamp := _sphere_part(root, "Headlamp", 0.20, Vector3(0, 1.26, -0.76), _lamp)
	headlamp.scale = Vector3(1.0, 0.82, 0.55)
	_rod_between(
		root, "Exhaust", Vector3(0.28, 0.70, 0.68), Vector3(0.30, 0.67, -0.05), 0.065, _metal
	)
	var front_disc := _cylinder(
		root, "Front_Brake_Disc", 0.19, 0.035, Vector3(0.23, 0.55, -0.92), _metal
	)
	front_disc.rotation.z = PI * 0.5
	var rear_disc := _cylinder(
		root, "Rear_Brake_Disc", 0.16, 0.035, Vector3(0.23, 0.55, 0.92), _metal
	)
	rear_disc.rotation.z = PI * 0.5
	_box(root, "Rear_Light", Vector3(0.25, 0.16, 0.12), Vector3(0, 1.25, 0.95), _palette[0])
	root.set_meta("wheels", bike_wheels)
	return root


func _rod_between(
	parent: Node3D,
	label: String,
	start: Vector3,
	finish: Vector3,
	radius: float,
	material: Material
) -> MeshInstance3D:
	var direction := finish - start
	var mesh := CylinderMesh.new()
	mesh.top_radius = radius * 0.86
	mesh.bottom_radius = radius
	mesh.height = direction.length()
	mesh.radial_segments = 10
	var visual := MeshInstance3D.new()
	visual.name = label
	visual.mesh = mesh
	visual.material_override = material
	visual.position = (start + finish) * 0.5
	visual.basis = Basis(Quaternion(Vector3.UP, direction.normalized()))
	parent.add_child(visual)
	return visual


func _sphere_part(
	parent: Node3D, label: String, radius: float, position: Vector3, material: Material
) -> MeshInstance3D:
	var mesh := SphereMesh.new()
	mesh.radius = radius
	mesh.height = radius * 2.0
	mesh.radial_segments = 16
	mesh.rings = 8
	var visual := MeshInstance3D.new()
	visual.name = label
	visual.mesh = mesh
	visual.material_override = material
	visual.position = position
	parent.add_child(visual)
	return visual


func _spawn_aircraft() -> void:
	for i in range(aircraft_count):
		var plane := _make_plane(i)
		plane.name = "Airport_Aircraft_%02d" % i
		add_child(plane)
		_air.append(
			{
				"node": plane,
				"kind": "plane",
				"speed": 0.075 + float(i) * 0.012,
				"phase": float(i) * PI
			}
		)


func _make_plane(index: int) -> Node3D:
	var imported := _load_runtime_vehicle("res://converted_assets/f104starfighterexport.glb")
	if imported != null:
		imported.name = "Imported_F104_Aircraft"
		imported.scale = Vector3.ONE * 0.72
		return imported
	var root := Node3D.new()
	var paint: Material = _palette[(index * 4 + 2) % _palette.size()]
	var fuselage := _sphere_part(root, "Fuselage", 1.0, Vector3.ZERO, paint)
	fuselage.scale = Vector3(1.5, 1.35, 11.0)
	var nose := _sphere_part(root, "Nose", 1.0, Vector3(0, 0, -10.0), paint)
	nose.scale = Vector3(1.2, 1.08, 2.8)
	_aircraft_wing(
		root,
		"Main_Wings",
		{
			"y": 0.0,
			"root_halfspan": 2.4,
			"tip_halfspan": 15.5,
			"root_front": -3.0,
			"root_back": 4.5,
			"tip_front": 0.5,
			"tip_back": 5.2,
			"thickness": 0.2
		},
		paint
	)
	_aircraft_wing(
		root,
		"Tail_Wing",
		{
			"y": 0.8,
			"root_halfspan": 1.25,
			"tip_halfspan": 5.0,
			"root_front": 7.2,
			"root_back": 9.8,
			"tip_front": 8.0,
			"tip_back": 10.0,
			"thickness": 0.14
		},
		paint
	)
	_aircraft_fin(
		root, "Tail_Fin", Vector3(0, 1.6, 9.1), Vector2(0.18, 3.4), Vector2(3.4, 1.7), paint
	)
	for side in [-1.0, 1.0]:
		var engine := _cylinder(
			root, "Jet_Engine", 0.72, 3.5, Vector3(side * 7.0, -0.65, 1.8), _metal
		)
		engine.rotation.x = PI * 0.5
	return root


func _aircraft_wing(
	parent: Node3D, label: String, dimensions: Dictionary, material: Material
) -> void:
	var y := float(dimensions["y"])
	var root_halfspan := float(dimensions["root_halfspan"])
	var tip_halfspan := float(dimensions["tip_halfspan"])
	var root_front := float(dimensions["root_front"])
	var root_back := float(dimensions["root_back"])
	var tip_front := float(dimensions["tip_front"])
	var tip_back := float(dimensions["tip_back"])
	var thickness := float(dimensions["thickness"])
	var outline := [
		Vector3(-root_halfspan, y, root_front),
		Vector3(-tip_halfspan, y, tip_front),
		Vector3(-tip_halfspan, y, tip_back),
		Vector3(-root_halfspan, y, root_back),
		Vector3(root_halfspan, y, root_back),
		Vector3(tip_halfspan, y, tip_back),
		Vector3(tip_halfspan, y, tip_front),
		Vector3(root_halfspan, y, root_front)
	]
	var center := Vector3.ZERO
	for point in outline:
		center += point
	center /= float(outline.size())
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	for index in range(outline.size()):
		var next := (index + 1) % outline.size()
		var a: Vector3 = outline[index]
		var b: Vector3 = outline[next]
		var a_bottom: Vector3 = a - Vector3(0, thickness, 0)
		var b_bottom: Vector3 = b - Vector3(0, thickness, 0)
		_add_vehicle_triangle(surface, center, a, b)
		_add_vehicle_triangle(surface, center - Vector3(0, thickness, 0), b_bottom, a_bottom)
		_add_vehicle_triangle(surface, a, a_bottom, b_bottom)
		_add_vehicle_triangle(surface, a, b_bottom, b)
	surface.generate_normals()
	var visual := MeshInstance3D.new()
	visual.name = label
	visual.mesh = surface.commit()
	visual.material_override = material
	parent.add_child(visual)


func _aircraft_fin(
	parent: Node3D,
	label: String,
	center: Vector3,
	root_size: Vector2,
	tip_size: Vector2,
	material: Material
) -> void:
	var front_root := center + Vector3(0, -root_size.x * 0.5, root_size.y * 0.5)
	var rear_root := center + Vector3(0, -root_size.x * 0.5, -root_size.y * 0.5)
	var front_tip := center + Vector3(0, tip_size.x * 0.5, tip_size.y * 0.5)
	var rear_tip := center + Vector3(0, tip_size.x * 0.5, -tip_size.y * 0.5)
	_add_vehicle_quad(parent, label, [front_root, rear_root, rear_tip, front_tip], material)
	_add_vehicle_quad(
		parent, label + "_Reverse", [rear_root, front_root, front_tip, rear_tip], material
	)


func _spawn_helicopters() -> void:
	for i in range(helicopter_count):
		var heli := _make_helicopter(i)
		heli.name = "Airport_Helicopter_%02d" % i
		add_child(heli)
		var rotor: Node3D = heli.get_node("Main_Rotor")
		_air.append(
			{
				"node": heli,
				"kind": "heli",
				"speed": 0.12 + float(i) * 0.02,
				"phase": float(i) * PI,
				"base_x": -70.0 + float(i) * 140.0,
				"base_z": 270.0,
				"rotor": rotor
			}
		)


func _make_helicopter(index: int) -> Node3D:
	var root := Node3D.new()
	var paint: Material = _palette[(index * 5 + 3) % _palette.size()]
	var cabin := _sphere_part(root, "Cabin_Body", 1.0, Vector3.ZERO, paint)
	cabin.scale = Vector3(1.6, 1.3, 2.9)
	var cockpit := _sphere_part(root, "Cockpit_Glass", 1.0, Vector3(0, 0.28, -2.1), _glass)
	cockpit.scale = Vector3(1.3, 0.9, 0.95)
	_rod_between(root, "Tail_Boom", Vector3(0, 0.08, 2.0), Vector3(0, 0.52, 9.1), 0.32, _metal)
	_box(root, "Tail_Fin", Vector3(0.25, 2.0, 1.5), Vector3(0, 1.0, 9.0), paint)
	_box(root, "Tail_Rotor", Vector3(0.18, 2.2, 0.18), Vector3(0, 0.7, 9.6), _metal)
	var rotor := Node3D.new()
	rotor.name = "Main_Rotor"
	rotor.position.y = 1.65
	root.add_child(rotor)
	_box(rotor, "Rotor_Blade_A", Vector3(12.0, 0.12, 0.38), Vector3.ZERO, _metal)
	_box(rotor, "Rotor_Blade_B", Vector3(0.38, 0.12, 12.0), Vector3.ZERO, _metal)
	for x in [-1.1, 1.1]:
		_cylinder(root, "Landing_Skid_Pillar", 0.09, 1.1, Vector3(x, -1.45, 0), _metal)
		_box(root, "Landing_Skid", Vector3(0.16, 0.16, 5.0), Vector3(x, -1.95, 0), _metal)
	return root


func _box(
	parent: Node3D, label: String, size: Vector3, pos: Vector3, material: Material
) -> MeshInstance3D:
	var mesh := BoxMesh.new()
	mesh.size = size
	var node := MeshInstance3D.new()
	node.name = label
	node.mesh = mesh
	node.material_override = material
	node.position = pos
	parent.add_child(node)
	return node


func _cylinder(
	parent: Node3D, label: String, radius: float, height: float, pos: Vector3, material: Material
) -> MeshInstance3D:
	var mesh := CylinderMesh.new()
	mesh.top_radius = radius
	mesh.bottom_radius = radius
	mesh.height = height
	var node := MeshInstance3D.new()
	node.name = label
	node.mesh = mesh
	node.material_override = material
	node.position = pos
	parent.add_child(node)
	return node
