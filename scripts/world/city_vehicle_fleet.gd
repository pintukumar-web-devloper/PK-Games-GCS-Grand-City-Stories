extends Node3D
## Procedural vehicle catalogue and ambient traffic for Angel Valley.
## 60 car variants, 20 motorcycle variants, 3 aircraft and 3 helicopters.
## Models are original low-poly procedural meshes; traffic is visual-only.

@export var traffic_cars := 24
@export var traffic_bikes := 12
@export var parked_cars := 8
@export var aircraft_count := 2
@export var helicopter_count := 2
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
	"Compact Hatchback","Family Hatchback","City Sedan","Executive Sedan","Luxury Sedan",
	"Sport Sedan","Grand Tourer","Muscle Coupe","Supercar","Hypercar",
	"Offroad SUV","Luxury SUV","Family SUV","Compact SUV","Pickup Truck",
	"Double Cab Pickup","Delivery Van","Passenger Van","Minivan","Taxi Sedan",
	"Police Sedan","Police SUV","Fire Response SUV","Ambulance Van","City Service Van",
	"Electric Hatchback","Electric Sedan","Electric SUV","Classic Coupe","Retro Sedan",
	"Convertible","Roadster","Track Coupe","Rally Hatchback","Rally Sedan",
	"Racing Coupe","Armoured Utility","Airport Shuttle","City Mini Bus","Touring Van",
	"Premium Crossover","Sport Crossover","Long Wheelbase Sedan","Estate Wagon","Compact Wagon",
	"Offroad 4x4","Desert SUV","Urban Utility","Luxury Coupe","Grand Limousine",
	"Performance SUV","Electric Coupe","Electric Pickup","Vintage Muscle","Modern Muscle",
	"Compact Taxi","Premium Taxi","Police Interceptor","Rescue Utility","Concept GT"
]
const AMBIENT_CAR_MODELS := ["res://converted_assets/Range_Rover_Sports_2018_.FBX_.zip__Range_Rover_Sports_2018_.FBX.glb", "res://Mercedes_Benz_GLS_580.glb", "res://gt-race-car.glb", "res://supercar.glb"]
const AMBIENT_BIKE_MODELS := ["res://race-sport-bike.glb"]

const BIKE_NAMES := [
	"Commuter 100","Commuter 125","Street 150","Street 200","Sport 250",
	"Sport 300","Naked 400","Naked 650","Superbike 1000","Touring Bike",
	"Adventure Bike","Dual Sport","Cruiser","Classic Roadster","Cafe Racer",
	"Electric Scooter","City Scooter","Delivery Scooter","Police Motorcycle","Track Motorcycle"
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
					var direction := (b-a).normalized()
					node.position = a.lerp(b, remaining / maxf(segment_length,0.001))
					node.rotation.y = atan2(-direction.x,-direction.z)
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
			node.position = Vector3(cos(phase) * 125.0, 55.0 + sin(phase * 2.0) * 2.2, 292.0 + sin(phase) * 22.0)
			node.rotation.y = -phase
		else:
			node.position = Vector3(float(item.base_x) + cos(phase) * 24.0, 18.0 + sin(phase * 1.7) * 1.8, float(item.base_z) + sin(phase) * 24.0)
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
		Color(0.78,0.08,0.07), Color(0.05,0.18,0.42), Color(0.78,0.78,0.74),
		Color(0.07,0.08,0.09), Color(0.72,0.53,0.12), Color(0.10,0.35,0.23),
		Color(0.43,0.12,0.52), Color(0.12,0.53,0.62), Color(0.65,0.65,0.67),
		Color(0.22,0.24,0.28), Color(0.86,0.82,0.70), Color(0.30,0.39,0.48)
	]:
		var m := StandardMaterial3D.new()
		m.albedo_color = color
		m.roughness = 0.48
		m.metallic = 0.28
		_palette.append(m)
	_glass = _material(Color(0.035,0.12,0.18), 0.35, 0.18)
	_rubber = _material(Color(0.025,0.028,0.032), 0.0, 0.94)
	_metal = _material(Color(0.43,0.47,0.50), 0.75, 0.28)
	_lamp = _material(Color(0.95,0.86,0.57), 0.1, 0.3)
	_lamp.emission_enabled = true
	_lamp.emission = Color(0.9,0.72,0.35)

func _material(color: Color, metal: float, rough: float) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.metallic = metal
	m.roughness = rough
	return m

func _spawn_traffic() -> void:
	var loops := [
		[Vector3(-560.0,0.0,-560.0),Vector3(560.0,0.0,-560.0),Vector3(560.0,0.0,560.0),Vector3(-560.0,0.0,560.0)],
		[Vector3(-820.0,0.0,-820.0),Vector3(820.0,0.0,-820.0),Vector3(820.0,0.0,820.0),Vector3(-820.0,0.0,820.0)],
		[Vector3(-1100.0,0.0,-1050.0),Vector3(1100.0,0.0,-1050.0),Vector3(1100.0,0.0,1050.0),Vector3(-1100.0,0.0,1050.0)],
		[Vector3(-1650.0,0.0,-1650.0),Vector3(1650.0,0.0,-1650.0),Vector3(1650.0,0.0,1650.0),Vector3(-1650.0,0.0,1650.0)],
		[Vector3(-560.0,0.0,550.0),Vector3(-560.0,0.0,584.0),Vector3(-560.0,6.12,644.0),Vector3(-560.0,6.12,756.0),Vector3(-560.0,0.0,816.0),Vector3(-560.0,0.0,820.0),Vector3(-1100.0,0.0,820.0),Vector3(-1100.0,0.0,550.0)],
		[Vector3(560.0,0.0,550.0),Vector3(560.0,0.0,584.0),Vector3(560.0,6.12,644.0),Vector3(560.0,6.12,756.0),Vector3(560.0,0.0,816.0),Vector3(560.0,0.0,820.0),Vector3(1100.0,0.0,820.0),Vector3(1100.0,0.0,550.0)],
		[Vector3(-140.0,0.0,550.0),Vector3(-140.0,0.0,584.0),Vector3(-140.0,6.12,644.0),Vector3(-140.0,6.12,756.0),Vector3(-140.0,0.0,816.0),Vector3(-140.0,0.0,820.0),Vector3(-550.0,0.0,820.0),Vector3(-550.0,0.0,550.0)],
		[Vector3(280.0,0.0,550.0),Vector3(280.0,0.0,584.0),Vector3(280.0,6.12,644.0),Vector3(280.0,6.12,756.0),Vector3(280.0,0.0,816.0),Vector3(280.0,0.0,820.0),Vector3(550.0,0.0,820.0),Vector3(550.0,0.0,550.0)]
	]
	for i in range(traffic_cars):
		var car := _make_traffic_car(i)
		car.name = "AI_Traffic_Car_%02d" % i
		add_child(car)
		var path: Array = loops[i % loops.size()]
		var total := 0.0
		for segment in range(path.size()):
			total += (path[(segment+1)%path.size()] as Vector3).distance_to(path[segment])
		var distance := fposmod(float(i) * total / float(traffic_cars), total)
		_traffic.append({"node":car,"path":path,"distance":distance,"length":total,"speed_scale":0.72+float(i%6)*0.09,"wheels":car.get_meta("wheels")})

func _spawn_bike_traffic() -> void:
	var loops := [
		[Vector3(-557.0,0.0,-557.0),Vector3(557.0,0.0,-557.0),Vector3(557.0,0.0,557.0),Vector3(-557.0,0.0,557.0)],
		[Vector3(-817.0,0.0,-817.0),Vector3(817.0,0.0,-817.0),Vector3(817.0,0.0,817.0),Vector3(-817.0,0.0,817.0)],
		[Vector3(-1097.0,0.0,-1050.0),Vector3(1097.0,0.0,-1050.0),Vector3(1097.0,0.0,1050.0),Vector3(-1097.0,0.0,1050.0)],
		[Vector3(-557.0,0.0,550.0),Vector3(-557.0,0.0,584.0),Vector3(-557.0,6.12,644.0),Vector3(-557.0,6.12,756.0),Vector3(-557.0,0.0,816.0),Vector3(-557.0,0.0,820.0),Vector3(-1097.0,0.0,820.0),Vector3(-1097.0,0.0,550.0)]
	]
	for i in range(traffic_bikes):
		var bike := _make_traffic_bike(i)
		bike.name = "AI_Traffic_Bike_%02d" % i
		add_child(bike)
		var path: Array = loops[i % loops.size()]
		var total := 0.0
		for segment in range(path.size()):
			total += (path[(segment+1)%path.size()] as Vector3).distance_to(path[segment])
		var distance := fposmod(float(i) * total / float(traffic_bikes), total)
		_traffic.append({"node":bike,"path":path,"distance":distance,"length":total,"speed_scale":0.88+float(i%5)*0.08,"wheels":bike.get_meta("wheels")})


func _make_traffic_car(index: int) -> Node3D:
	# Use the uploaded detailed vehicle assets for a rotating sample of ambient traffic.
	# The procedural catalogue remains the fallback and continues powering the garage UI.
	if index % 3 == 0:
		var model_path: String = AMBIENT_CAR_MODELS[int(index / 3) % AMBIENT_CAR_MODELS.size()]
		var packed := load(model_path) as PackedScene
		if packed != null:
			var root := Node3D.new()
			var model := packed.instantiate() as Node3D
			model.name = "Imported_Traffic_Vehicle"
			model.scale = Vector3.ONE * 0.82
			root.add_child(model)
			root.set_meta("wheels", [])
			return root
	return _make_car(index * 4 + 3)

func _make_traffic_bike(index: int) -> Node3D:
	if index % 3 == 0:
		var packed := load(AMBIENT_BIKE_MODELS[0]) as PackedScene
		if packed != null:
			var root := Node3D.new()
			var model := packed.instantiate() as Node3D
			model.name = "Imported_Traffic_Motorcycle"
			model.scale = Vector3.ONE * 0.78
			root.add_child(model)
			root.set_meta("wheels", [])
			return root
	return _make_bike(index * 3 + 1)

func _spawn_parked_cars() -> void:
	for i in range(parked_cars):
		var car := _make_car(i * 7 + 11)
		car.name = "Parked_Car_%02d" % i
		car.position = Vector3(-105.0 + float(i)*13.0, 0.0, 34.0 if i%2==0 else 38.0)
		car.rotation.y = PI if i%2==0 else 0.0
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

func _build_display_garage(label: String, origin: Vector3, car_count: int, bike_count: int, seed: int) -> void:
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
	var roof_material := _material(Color(0.16,0.19,0.22), 0.45, 0.72)
	var floor_material := _material(Color(0.24,0.25,0.23), 0.05, 0.95)
	var frame_material := _material(Color(0.34,0.36,0.38), 0.65, 0.5)
	_add_garage_box(garage, "Garage_Floor", Vector3(width,0.25,depth), Vector3(0,0.0,0), floor_material)
	_add_garage_box(garage, "Garage_Roof", Vector3(width+1.0,0.45,depth+1.0), Vector3(0,7.0,0), roof_material)
	for x in [-half_w+1.0, half_w-1.0]:
		for z in [-half_d+1.0, half_d-1.0]:
			_add_garage_box(garage, "Garage_Support", Vector3(0.45,7.0,0.45), Vector3(x,3.5,z), frame_material)
	_add_garage_box(garage, "Garage_Sign", Vector3(minf(width-8.0,24.0),1.5,0.3), Vector3(0,5.8,-half_d-0.2), _palette[4])
	var sign_label := Label3D.new()
	sign_label.text = label.replace("_", " ").to_upper()
	sign_label.position = Vector3(0,5.8,-half_d-0.35)
	sign_label.font_size = 42
	sign_label.pixel_size = 0.012
	garage.add_child(sign_label)
	var slot := 0
	for i in range(car_count):
		var car_index := (seed + i * 7) % CAR_NAMES.size()
		var car := _make_car(car_index)
		car.name = "Stored_Car_%02d" % (i + 1)
		var col := slot % columns
		var row := int(slot / columns)
		car.position = Vector3(-half_w+5.5+float(col)*8.2, 0.18, -half_d+5.0+float(row)*7.2)
		car.rotation.y = PI
		garage.add_child(car)
		slot += 1
	for i in range(bike_count):
		var bike_index := (seed * 3 + i * 5) % BIKE_NAMES.size()
		var bike := _make_bike(bike_index)
		bike.name = "Stored_Bike_%02d" % (i + 1)
		var col := slot % columns
		var row := int(slot / columns)
		bike.position = Vector3(-half_w+5.5+float(col)*8.2, 0.12, -half_d+5.0+float(row)*7.2)
		bike.rotation.y = PI
		garage.add_child(bike)
		slot += 1

func _add_garage_box(parent: Node3D, label: String, dimensions: Vector3, position: Vector3, material: Material) -> void:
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
	root.name = "Car_%02d_%s" % [index+1, CAR_NAMES[index]]
	var paint: Material = _palette[index % _palette.size()]
	var length := 4.0 + float(index%4)*0.28
	var width := 1.85 + float(index%3)*0.12
	var height := 1.05 + float(index%4)*0.10
	var body := _box(root,"Body",Vector3(width,height,length),Vector3(0,0.88,0),paint)
	var cabin_width := width*0.78
	var cabin_len := length*0.52
	var cabin_height := 0.78 + float(index%3)*0.08
	_box(root,"Cabin",Vector3(cabin_width,cabin_height,cabin_len),Vector3(0,1.72,-0.08),paint)
	_box(root,"Windshield",Vector3(cabin_width*0.92,0.55,0.07),Vector3(0,1.72,-cabin_len*0.5-0.035),_glass)
	_box(root,"Rear_Window",Vector3(cabin_width*0.9,0.48,0.07),Vector3(0,1.72,cabin_len*0.5+0.035),_glass)
	for side in [-1.0,1.0]:
		_box(root,"Side_Window",Vector3(0.06,0.48,cabin_len*0.72),Vector3(side*cabin_width*0.5,1.74,0),_glass)
		_box(root,"Headlight",Vector3(0.42,0.18,0.08),Vector3(side*width*0.32,0.91,-length*0.5-0.045),_lamp)
		_box(root,"Tail_Light",Vector3(0.34,0.2,0.08),Vector3(side*width*0.34,0.9,length*0.5+0.045),_palette[0])
		_box(root,"Mirror",Vector3(0.18,0.16,0.24),Vector3(side*(width*0.5+0.08),1.48,-0.58),_metal)
	var wheels: Array[Node3D] = []
	for x in [-width*0.48,width*0.48]:
		for z in [-length*0.31,length*0.31]:
			var wheel := _wheel(root,Vector3(x,0.53,z),0.39)
			wheels.append(wheel)
	_box(root,"Front_Bumper",Vector3(width*0.94,0.2,0.18),Vector3(0,0.48,-length*0.5),_metal)
	_box(root,"Rear_Bumper",Vector3(width*0.94,0.2,0.18),Vector3(0,0.48,length*0.5),_metal)
	root.set_meta("wheels",wheels)
	return root

func _wheel(parent: Node3D, pos: Vector3, radius: float) -> Node3D:
	var wheel := Node3D.new()
	wheel.position = pos
	parent.add_child(wheel)
	var mesh := CylinderMesh.new()
	mesh.top_radius = radius
	mesh.bottom_radius = radius
	mesh.height = 0.22
	var visual := MeshInstance3D.new()
	visual.mesh = mesh
	visual.material_override = _rubber
	visual.rotation.z = PI*0.5
	wheel.add_child(visual)
	var hub := CylinderMesh.new()
	hub.top_radius = radius*0.43
	hub.bottom_radius = radius*0.43
	hub.height = 0.235
	var hub_node := MeshInstance3D.new()
	hub_node.mesh = hub
	hub_node.material_override = _metal
	hub_node.rotation.z = PI*0.5
	wheel.add_child(hub_node)
	return wheel

func _make_bike(index: int) -> Node3D:
	var root := Node3D.new()
	root.name = "Bike_%02d_%s" % [index+1, BIKE_NAMES[index]]
	var paint: Material = _palette[(index*3+1)%_palette.size()]
	var bike_wheels: Array[Node3D] = []
	for z in [-0.92,0.92]:
		bike_wheels.append(_wheel(root,Vector3(0,0.55,z),0.43))
	_box(root,"Main_Frame",Vector3(0.22,0.28,1.35),Vector3(0,0.92,0),_metal)
	_box(root,"Fuel_Tank",Vector3(0.66,0.48,0.72),Vector3(0,1.18,-0.12),paint)
	_box(root,"Seat",Vector3(0.48,0.16,0.7),Vector3(0,1.42,0.52),_rubber)
	_box(root,"Front_Fork",Vector3(0.12,0.85,0.14),Vector3(0,0.9,-0.72),_metal)
	_box(root,"Handlebar",Vector3(1.0,0.1,0.12),Vector3(0,1.43,-0.7),_metal)
	_box(root,"Headlamp",Vector3(0.34,0.28,0.18),Vector3(0,1.27,-0.86),_lamp)
	_box(root,"Rear_Light",Vector3(0.25,0.16,0.12),Vector3(0,1.25,0.95),_palette[0])
	root.set_meta("wheels",bike_wheels)
	return root

func _spawn_aircraft() -> void:
	for i in range(aircraft_count):
		var plane := _make_plane(i)
		plane.name = "Airport_Aircraft_%02d" % i
		add_child(plane)
		_air.append({"node":plane,"kind":"plane","speed":0.075+float(i)*0.012,"phase":float(i)*PI})
func _make_plane(index: int) -> Node3D:
	var root := Node3D.new()
	var paint: Material = _palette[(index*4+2)%_palette.size()]
	_box(root,"Fuselage",Vector3(3.0,2.7,22.0),Vector3(0,0,0),paint)
	_box(root,"Nose",Vector3(2.5,2.2,4.2),Vector3(0,0,-12.1),_glass)
	_box(root,"Main_Wings",Vector3(31.0,0.42,4.8),Vector3(0,0.1,1.0),paint)
	_box(root,"Tail_Wing",Vector3(10.0,0.3,2.8),Vector3(0,1.1,8.8),paint)
	_box(root,"Tail_Fin",Vector3(0.35,3.8,3.6),Vector3(0,1.8,9.0),paint)
	for side in [-1.0,1.0]:
		var engine := _cylinder(root,"Jet_Engine",0.72,3.5,Vector3(side*7.0,-0.7,1.8),_metal)
	return root

func _spawn_helicopters() -> void:
	for i in range(helicopter_count):
		var heli := _make_helicopter(i)
		heli.name = "Airport_Helicopter_%02d" % i
		add_child(heli)
		var rotor: Node3D = heli.get_node("Main_Rotor")
		_air.append({"node":heli,"kind":"heli","speed":0.12+float(i)*0.02,"phase":float(i)*PI,"base_x":-70.0+float(i)*140.0,"base_z":270.0,"rotor":rotor})

func _make_helicopter(index: int) -> Node3D:
	var root := Node3D.new()
	var paint: Material = _palette[(index*5+3)%_palette.size()]
	_box(root,"Cabin_Body",Vector3(3.2,2.6,5.8),Vector3(0,0,0),paint)
	_box(root,"Cockpit_Glass",Vector3(2.6,1.6,0.12),Vector3(0,0.25,-2.96),_glass)
	_box(root,"Tail_Boom",Vector3(0.65,0.7,7.0),Vector3(0,0.1,6.0),_metal)
	_box(root,"Tail_Fin",Vector3(0.25,2.0,1.5),Vector3(0,1.0,9.0),paint)
	_box(root,"Tail_Rotor",Vector3(0.18,2.2,0.18),Vector3(0,0.7,9.6),_metal)
	var rotor := Node3D.new()
	rotor.name = "Main_Rotor"
	rotor.position.y = 1.65
	root.add_child(rotor)
	_box(rotor,"Rotor_Blade_A",Vector3(12.0,0.12,0.38),Vector3.ZERO,_metal)
	_box(rotor,"Rotor_Blade_B",Vector3(0.38,0.12,12.0),Vector3.ZERO,_metal)
	for x in [-1.1,1.1]:
		_cylinder(root,"Landing_Skid_Pillar",0.09,1.1,Vector3(x,-1.45,0),_metal)
		_box(root,"Landing_Skid",Vector3(0.16,0.16,5.0),Vector3(x,-1.95,0),_metal)
	return root

func _box(parent: Node3D, label: String, size: Vector3, pos: Vector3, material: Material) -> MeshInstance3D:
	var mesh := BoxMesh.new()
	mesh.size = size
	var node := MeshInstance3D.new()
	node.name = label
	node.mesh = mesh
	node.material_override = material
	node.position = pos
	parent.add_child(node)
	return node

func _cylinder(parent: Node3D, label: String, radius: float, height: float, pos: Vector3, material: Material) -> MeshInstance3D:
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
