extends Node3D
## Ambient pedestrian crowd for Angel Valley. NPCs stay on sidewalk corridors.
## Visual-only crowd: no collision bodies, so they do not obstruct the hero or traffic.

@export_range(0, 96, 1) var pedestrian_count := 0
@export_range(0, 48, 1) var tourist_count := 0
@export var walking_speed := 1.25

var _routes: Array = []
var _walkers: Array[Dictionary] = []
var _skin_materials: Array[StandardMaterial3D] = []
var _shirt_materials: Array[StandardMaterial3D] = []
var _pants_materials: Array[StandardMaterial3D] = []
var _shoe_material: StandardMaterial3D
var _hair_material: StandardMaterial3D
var _time := 0.0
var _model_walkers: Array[Dictionary] = []
var _weapon_rng := RandomNumberGenerator.new()
const NPC_MODEL_PATHS := [
	"res://blonde-man.glb",
	"res://businessman-with-briefcase.glb",
	"res://chinese-man-in-casual-clothes.glb",
	"res://indian-businessman-in-suit.glb",
	"res://a-pose-male-character.glb"
]


func _ready() -> void:
	_weapon_rng.randomize()
	_make_materials()
	_make_routes()
	_spawn_crowd()
	_spawn_model_citizens()
	_spawn_tourists()


func _process(delta: float) -> void:
	_time += delta
	for data in _walkers:
		var root: Node3D = data.root
		var route: Array = data.route
		var target_index: int = data.target
		var target: Vector3 = route[target_index]
		var direction := target - root.position
		direction.y = 0.0
		if direction.length() < 0.7:
			target_index = (target_index + 1) % route.size()
			data.target = target_index
			target = route[target_index]
			direction = target - root.position
			direction.y = 0.0
		if direction.length() > 0.01:
			var horizontal_distance := direction.length()
			var heading := direction / horizontal_distance
			var travel := walking_speed * float(data.speed_scale) * delta
			var step := minf(travel, horizontal_distance)
			root.position += heading * step
			root.position.y = lerp(
				root.position.y, target.y, step / maxf(horizontal_distance, 0.001)
			)
			root.rotation.y = lerp_angle(root.rotation.y, atan2(heading.x, heading.z), delta * 5.0)
		var phase: float = _time * 7.0 * float(data.speed_scale) + float(data.phase)
		var swing := sin(phase) * 0.48
		(data.left_leg as Node3D).rotation.x = swing
		(data.right_leg as Node3D).rotation.x = -swing
		(data.left_arm as Node3D).rotation.x = -swing * 0.75
		(data.right_arm as Node3D).rotation.x = swing * 0.75
		(data.body as Node3D).position.y = 0.03 + abs(sin(phase * 2.0)) * 0.035
	_process_model_citizens(delta)


func _make_materials() -> void:
	for c in [
		Color(0.66, 0.43, 0.29),
		Color(0.82, 0.61, 0.43),
		Color(0.48, 0.30, 0.20),
		Color(0.91, 0.72, 0.55)
	]:
		_skin_materials.append(_mat(c))
	for c in [
		Color(0.10, 0.24, 0.55),
		Color(0.65, 0.16, 0.12),
		Color(0.12, 0.39, 0.27),
		Color(0.72, 0.48, 0.12),
		Color(0.30, 0.20, 0.43),
		Color(0.72, 0.72, 0.68),
		Color(0.08, 0.09, 0.12)
	]:
		_shirt_materials.append(_mat(c))
	for c in [
		Color(0.10, 0.12, 0.18),
		Color(0.20, 0.23, 0.28),
		Color(0.36, 0.25, 0.17),
		Color(0.08, 0.20, 0.25)
	]:
		_pants_materials.append(_mat(c))
	_shoe_material = _mat(Color(0.045, 0.045, 0.05))
	_hair_material = _mat(Color(0.055, 0.045, 0.035))


func _mat(color: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.roughness = 0.86
	return m


func _make_routes() -> void:
	# Sidewalk-side lanes alongside central boulevard and the outer town avenues.
	for x in [
		-88.0,
		-80.0,
		80.0,
		88.0,
		116.0,
		124.0,
		166.0,
		174.0,
		216.0,
		224.0,
		266.0,
		274.0,
		316.0,
		324.0
	]:
		_routes.append(
			[
				Vector3(x, 0.0, -158),
				Vector3(x, 0.0, -80),
				Vector3(x, 0.0, 0),
				Vector3(x, 0.0, 80),
				Vector3(x, 0.0, 158)
			]
		)
	# Cross-sidewalk routes around shopping and civic blocks.
	for z in [-112.0, -62.0, 28.0, 68.0, 112.0]:
		_routes.append(
			[Vector3(-76, 0.0, z), Vector3(-25, 0.0, z), Vector3(25, 0.0, z), Vector3(76, 0.0, z)]
		)

	# One walking corridor per large residential sector keeps citizens spread
	# across all 24 outer neighbourhoods rather than crowding only downtown.
	var district_x_positions := [-1650.0, -1100.0, -550.0, 550.0, 1100.0, 1650.0]
	var district_z_positions := [-1650.0, -1050.0, 1050.0, 1650.0]
	for center_z in district_z_positions:
		for center_x in district_x_positions:
			var sidewalk_z: float = center_z - 217.0
			_routes.append(
				[
					Vector3(center_x - 245.0, 0.0, sidewalk_z),
					Vector3(center_x - 120.0, 0.0, sidewalk_z),
					Vector3(center_x, 0.0, sidewalk_z),
					Vector3(center_x + 120.0, 0.0, sidewalk_z),
					Vector3(center_x + 245.0, 0.0, sidewalk_z)
				]
			)
	# Extend ordinary pedestrian routes into the regional city, lake town,
	# coastal district, river promenades and the second city.
	_routes.append(
		[
			Vector3(-145, 0.0, 430),
			Vector3(-120, 0.0, 520),
			Vector3(-95, 0.0, 610),
			Vector3(-70, 0.0, 690)
		]
	)
	_routes.append(
		[
			Vector3(405, 0.0, 80),
			Vector3(470, 0.0, 120),
			Vector3(535, 0.0, 160),
			Vector3(600, 0.0, 200)
		]
	)
	_routes.append(
		[
			Vector3(-30, 0.0, -470),
			Vector3(45, 0.0, -520),
			Vector3(120, 0.0, -570),
			Vector3(195, 0.0, -620)
		]
	)
	_routes.append(
		[
			Vector3(-700, 0.0, -10),
			Vector3(-630, 0.0, 35),
			Vector3(-560, 0.0, 80),
			Vector3(-490, 0.0, 125)
		]
	)
	_routes.append(
		[
			Vector3(490, 0.0, -560),
			Vector3(530, 0.0, -620),
			Vector3(570, 0.0, -680),
			Vector3(610, 0.0, -740)
		]
	)
	_routes.append(
		[
			Vector3(820, 0.0, -150),
			Vector3(920, 0.0, -70),
			Vector3(1020, 0.0, 20),
			Vector3(1120, 0.0, 110)
		]
	)
	_routes.append(
		[
			Vector3(820, 0.0, 220),
			Vector3(920, 0.0, 250),
			Vector3(1020, 0.0, 275),
			Vector3(1120, 0.0, 300)
		]
	)
	_routes.append(
		[
			Vector3(329, 0.0, -600),
			Vector3(329, 0.0, -200),
			Vector3(329, 0.0, 200),
			Vector3(329, 0.0, 600)
		]
	)
	_routes.append(
		[
			Vector3(391, 0.0, -600),
			Vector3(391, 0.0, -200),
			Vector3(391, 0.0, 200),
			Vector3(391, 0.0, 600)
		]
	)
	# New Marina Drive, supertall skyline, lighthouse and forest walking routes.
	_routes.append(
		[
			Vector3(380, 0.0, -500),
			Vector3(450, 0.0, -500),
			Vector3(550, 0.0, -500),
			Vector3(640, 0.0, -500)
		]
	)
	_routes.append(
		[
			Vector3(380, 0.0, -535),
			Vector3(470, 0.0, -535),
			Vector3(560, 0.0, -535),
			Vector3(640, 0.0, -535)
		]
	)
	_routes.append(
		[
			Vector3(430, 0.0, -650),
			Vector3(500, 0.0, -650),
			Vector3(570, 0.0, -650),
			Vector3(640, 0.0, -650)
		]
	)
	_routes.append(
		[
			Vector3(700, 0.0, -460),
			Vector3(760, 0.0, -460),
			Vector3(820, 0.0, -460),
			Vector3(820, 0.0, -380)
		]
	)

	# Citywide sidewalk routes mirror the 17 m arterial grid. Walkers stay
	# on the 3 m footpath strips, not in the vehicle lanes.
	for road_z in [-1650.0, -1050.0, -550.0, 0.0, 550.0, 1050.0, 1650.0]:
		for side in [-1.0, 1.0]:
			var sidewalk_z: float = road_z + side * 10.7
			_routes.append(
				[
					Vector3(-1700.0, 0.0, sidewalk_z),
					Vector3(-850.0, 0.0, sidewalk_z),
					Vector3(0.0, 0.0, sidewalk_z),
					Vector3(850.0, 0.0, sidewalk_z),
					Vector3(1700.0, 0.0, sidewalk_z)
				]
			)
	for road_x in [-1650.0, -1100.0, -550.0, 0.0, 550.0, 1100.0, 1650.0]:
		for side in [-1.0, 1.0]:
			var sidewalk_x: float = road_x + side * 10.7
			_routes.append(
				[
					Vector3(sidewalk_x, 0.0, -1700.0),
					Vector3(sidewalk_x, 0.0, -850.0),
					Vector3(sidewalk_x, 0.0, 0.0),
					Vector3(sidewalk_x, 0.0, 850.0),
					Vector3(sidewalk_x, 0.0, 1700.0)
				]
			)
	# Raised river-bridge sidewalks connect both riverbanks for pedestrians.
	for bridge_x in [-560.0, -140.0, 280.0, 560.0]:
		var walk_x: float = bridge_x + 11.2
		_routes.append(
			[
				Vector3(walk_x, 0.0, 550.0),
				Vector3(walk_x, 0.0, 584.0),
				Vector3(walk_x, 6.12, 644.0),
				Vector3(walk_x, 6.12, 756.0),
				Vector3(walk_x, 0.0, 816.0),
				Vector3(walk_x, 0.0, 820.0)
			]
		)
	# Outer residential corridors, town market and coastal pedestrian promenade.
	for x in [-930.0, 930.0]:
		_routes.append(
			[
				Vector3(x + 9.0, 0.0, -1600.0),
				Vector3(x + 9.0, 0.0, -800.0),
				Vector3(x + 9.0, 0.0, 0.0),
				Vector3(x + 9.0, 0.0, 800.0),
				Vector3(x + 9.0, 0.0, 1500.0)
			]
		)
	for z in [820.0, 1210.0]:
		var footpath_z: float = z + (13.7 if z == 820.0 else 8.2)
		_routes.append(
			[
				Vector3(-1700.0, 0.0, footpath_z),
				Vector3(-850.0, 0.0, footpath_z),
				Vector3(0.0, 0.0, footpath_z),
				Vector3(850.0, 0.0, footpath_z),
				Vector3(1700.0, 0.0, footpath_z)
			]
		)


func _spawn_crowd() -> void:
	for i in range(pedestrian_count):
		var route: Array = _routes[i % _routes.size()]
		var start_index := int(i / _routes.size()) % route.size()
		var root := Node3D.new()
		root.name = "Pedestrian_%02d" % (i + 1)
		root.position = route[start_index] + Vector3(0, 0, float(i % 3) * 1.1)
		add_child(root)
		var skin: StandardMaterial3D = _skin_materials[i % _skin_materials.size()]
		var shirt: StandardMaterial3D = _shirt_materials[i % _shirt_materials.size()]
		var pants: StandardMaterial3D = _pants_materials[i % _pants_materials.size()]
		var rig := Node3D.new()
		rig.name = "Animated_Body"
		root.add_child(rig)
		_capsule_part(rig, "Torso", Vector3(0.43, 0.62, 0.25), Vector3(0, 1.18, 0), shirt)
		_sphere_part(rig, "Head", 0.19, Vector3(0, 1.72, 0), skin)
		var hair := _sphere_part(rig, "Hair", 0.18, Vector3(0, 1.86, 0), _hair_material)
		hair.scale = Vector3(1.0, 0.62, 1.0)
		_add_face_and_outfit_details(rig, skin, shirt, pants)
		var left_leg := _limb(
			rig, "Left_Leg", Vector3(-0.12, 0.76, 0), Vector3(0.14, 0.67, 0.16), pants
		)
		var right_leg := _limb(
			rig, "Right_Leg", Vector3(0.12, 0.76, 0), Vector3(0.14, 0.67, 0.16), pants
		)
		_box_part(
			left_leg, "Shoe", Vector3(0.16, 0.10, 0.27), Vector3(0, -0.31, -0.045), _shoe_material
		)
		_box_part(
			right_leg, "Shoe", Vector3(0.16, 0.10, 0.27), Vector3(0, -0.31, -0.045), _shoe_material
		)
		var left_arm := _limb(
			rig, "Left_Arm", Vector3(-0.29, 1.39, 0), Vector3(0.13, 0.58, 0.14), shirt
		)
		var right_arm := _limb(
			rig, "Right_Arm", Vector3(0.29, 1.39, 0), Vector3(0.13, 0.58, 0.14), shirt
		)
		if _weapon_rng.randf() < 0.2:
			_add_crowd_glock(right_arm)
		_walkers.append(
			{
				"root": root,
				"route": route,
				"target": (start_index + 1) % route.size(),
				"left_leg": left_leg,
				"right_leg": right_leg,
				"left_arm": left_arm,
				"right_arm": right_arm,
				"body": rig,
				"speed_scale": 0.82 + float(i % 5) * 0.09,
				"phase": float(i) * 0.9
			}
		)


func _add_face_and_outfit_details(
	rig: Node3D, skin: Material, shirt: Material, pants: Material
) -> void:
	# Small shared details soften the mannequin-like look of lightweight crowd citizens.
	var eye_mat := _mat(Color(0.035, 0.028, 0.022))
	var highlight_mat := _mat(Color(0.92, 0.86, 0.72))
	var trim_mat := _mat(Color(0.78, 0.70, 0.52))
	for side in [-1.0, 1.0]:
		_sphere_part(rig, "Eye_Sclera", 0.036, Vector3(side * 0.073, 1.755, -0.164), highlight_mat)
		_sphere_part(rig, "Eye_Pupil", 0.019, Vector3(side * 0.073, 1.755, -0.194), eye_mat)
		_sphere_part(rig, "Ear", 0.052, Vector3(side * 0.185, 1.70, 0.0), skin)
		_box_part(
			rig,
			"Eyebrow",
			Vector3(0.075, 0.018, 0.025),
			Vector3(side * 0.073, 1.815, -0.17),
			_hair_material
		)
	_sphere_part(rig, "Nose", 0.045, Vector3(0.0, 1.69, -0.19), skin)
	_box_part(rig, "Shirt_Collar", Vector3(0.25, 0.075, 0.27), Vector3(0.0, 1.48, -0.015), trim_mat)
	_box_part(rig, "Shirt_Pocket", Vector3(0.105, 0.13, 0.025), Vector3(0.115, 1.28, -0.137), shirt)
	_box_part(rig, "Belt", Vector3(0.39, 0.055, 0.27), Vector3(0.0, 0.86, 0.0), _shoe_material)
	_box_part(rig, "Belt_Buckle", Vector3(0.07, 0.065, 0.025), Vector3(0.0, 0.86, -0.145), trim_mat)
	for side in [-1.0, 1.0]:
		_box_part(
			rig,
			"Trouser_Seam",
			Vector3(0.018, 0.43, 0.018),
			Vector3(side * 0.105, 0.48, -0.09),
			pants
		)


func _box_part(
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


func _capsule_part(
	parent: Node3D, label: String, size: Vector3, pos: Vector3, material: Material
) -> MeshInstance3D:
	var mesh := CapsuleMesh.new()
	mesh.radius = 0.5
	mesh.height = 2.0
	mesh.radial_segments = 12
	mesh.rings = 4
	var node := MeshInstance3D.new()
	node.name = label
	node.mesh = mesh
	node.material_override = material
	node.position = pos
	node.scale = Vector3(size.x, size.y * 0.5, size.z)
	parent.add_child(node)
	return node


func _sphere_part(
	parent: Node3D, label: String, radius: float, pos: Vector3, material: Material
) -> MeshInstance3D:
	var mesh := SphereMesh.new()
	mesh.radius = radius
	mesh.height = radius * 2.0
	var node := MeshInstance3D.new()
	node.name = label
	node.mesh = mesh
	node.material_override = material
	node.position = pos
	parent.add_child(node)
	return node


func _limb(
	parent: Node3D, label: String, pivot: Vector3, size: Vector3, material: Material
) -> Node3D:
	var limb := Node3D.new()
	limb.name = label
	limb.position = pivot
	parent.add_child(limb)
	_capsule_part(limb, "Segment", size, Vector3(0, -size.y * 0.5, 0), material)
	return limb


func _add_crowd_glock(parent: Node3D) -> void:
	var prop := Node3D.new()
	prop.name = "Visual_Glock17"
	prop.position = Vector3(0.0, -0.50, -0.08)
	prop.rotation.x = -0.15
	prop.scale = Vector3.ONE * 0.55
	parent.add_child(prop)
	var pistol_material := _mat(Color(0.10, 0.12, 0.13))
	_box_part(
		prop,
		"Pistol_Slide",
		Vector3(0.045, 0.035, 0.13),
		Vector3(0.0, 0.0, -0.035),
		pistol_material
	)
	_box_part(
		prop,
		"Pistol_Grip",
		Vector3(0.035, 0.075, 0.045),
		Vector3(0.0, -0.045, 0.015),
		pistol_material
	)


func _load_runtime_character(path: String) -> Node3D:
	var document := GLTFDocument.new()
	var state := GLTFState.new()
	var error := document.append_from_file(path, state)
	if error != OK:
		return null
	var scene := document.generate_scene(state)
	if scene is Node3D:
		return scene as Node3D
	return null


func _spawn_model_citizens() -> void:
	# Reuse the five uploaded character models as distinct everyday citizens.
	# Several instances of each model are spread across separate sidewalk routes.
	for model_index in range(NPC_MODEL_PATHS.size()):
		var model_template := _load_runtime_character(NPC_MODEL_PATHS[model_index])
		if model_template == null:
			push_warning("NPC model could not be loaded: " + NPC_MODEL_PATHS[model_index])
			continue
		for copy_index in range(4):
			var route_index := (model_index * 4 + copy_index) % _routes.size()
			var route: Array = _routes[route_index]
			var start_index := (model_index + copy_index * 2) % route.size()
			var root := Node3D.new()
			root.name = "City_Citizen_%02d_%02d" % [model_index + 1, copy_index + 1]
			if _weapon_rng.randf() < 0.2:
				root.set_meta("gcs_weapon_type", "glock17")
			root.position = route[start_index] + Vector3(0.0, 0.0, float(copy_index % 2) * 1.4)
			var model: Node3D = model_template.duplicate() as Node3D
			if model == null:
				continue
			model.name = "Character_Model"
			root.add_child(model)
			model.position = Vector3.ZERO
			var bridge_script := (
				load("res://scripts/animation/gcs_npc_animation_bridge.gd") as Script
			)
			if bridge_script != null:
				var bridge := Node.new()
				bridge.name = "GCSNPCAnimationBridge"
				bridge.set_script(bridge_script)
				root.add_child(bridge)
			add_child(root)
			_model_walkers.append(
				{
					"root": root,
					"route": route,
					"target": (start_index + 1) % route.size(),
					"speed": 1.05 + float((model_index + copy_index) % 4) * 0.16
				}
			)


func _process_model_citizens(delta: float) -> void:
	for data in _model_walkers:
		var root: Node3D = data.root
		var route: Array = data.route
		var target_index: int = data.target
		var target: Vector3 = route[target_index]
		var direction := target - root.position
		direction.y = 0.0
		if direction.length() < 0.9:
			target_index = (target_index + 1) % route.size()
			data.target = target_index
			target = route[target_index]
			direction = target - root.position
			direction.y = 0.0
		if direction.length() > 0.01:
			var horizontal_distance := direction.length()
			var heading := direction / horizontal_distance
			var travel := float(data.speed) * delta
			var step := minf(travel, horizontal_distance)
			root.position += heading * step
			root.position.y = lerpf(
				root.position.y, target.y, step / maxf(horizontal_distance, 0.001)
			)
			root.rotation.y = lerp_angle(root.rotation.y, atan2(heading.x, heading.z), delta * 3.5)
		var bridge := root.get_node_or_null("GCSNPCAnimationBridge")
		if bridge != null and bridge.has_method("set_locomotion"):
			bridge.call("set_locomotion", float(data.speed))


func _spawn_tourists() -> void:
	# Twenty-eight lightweight tourist characters are distributed across scenic
	# groups: coastal beach, riverbanks, waterfall viewpoint, lake shore, hills and waterfront.
	# Goa-inspired Angel Bay beach and Marine Drive promenade.
	var anchors := [
		Vector3(-820, -0.10, 930),
		Vector3(-640, -0.28, 985),
		Vector3(-450, -0.28, 1000),
		Vector3(-260, -0.28, 985),
		Vector3(-70, -0.28, 1000),
		Vector3(120, -0.28, 985),
		Vector3(310, -0.28, 1000),
		Vector3(500, -0.28, 985),
		Vector3(690, -0.28, 1000),
		Vector3(830, -0.10, 930),
		Vector3(-720, -0.10, 915),
		Vector3(720, -0.10, 915)
	]
	for i in range(tourist_count):
		var anchor: Vector3 = anchors[i % anchors.size()]
		var group_index := int(i / anchors.size())
		var route := [
			anchor + Vector3(-7.0, 0.0, -5.0),
			anchor + Vector3(7.0, 0.0, -5.0),
			anchor + Vector3(7.0, 0.0, 5.0),
			anchor + Vector3(-7.0, 0.0, 5.0)
		]
		var start_index := group_index % route.size()
		var root := Node3D.new()
		root.name = "Tourist_%02d" % (i + 1)
		root.position = route[start_index]
		add_child(root)
		var skin: StandardMaterial3D = _skin_materials[(i + 1) % _skin_materials.size()]
		var shirt: StandardMaterial3D = _shirt_materials[(i + 2) % _shirt_materials.size()]
		var pants: StandardMaterial3D = _pants_materials[(i + 1) % _pants_materials.size()]
		var rig := Node3D.new()
		rig.name = "Tourist_Rig"
		root.add_child(rig)
		var is_woman := i % 2 == 1
		var outfit_accent: StandardMaterial3D = _shirt_materials[(i + 4) % _shirt_materials.size()]
		_capsule_part(rig, "Tourist_Torso", Vector3(0.43, 0.62, 0.25), Vector3(0, 1.18, 0), shirt)
		_sphere_part(rig, "Tourist_Head", 0.19, Vector3(0, 1.72, 0), skin)
		_add_face_and_outfit_details(rig, skin, shirt, pants)
		if is_woman:
			# Casual summer dress / long beach tunic variants.
			_box_part(
				rig,
				"Tourist_Long_Summer_Tunic",
				Vector3(0.48, 0.48, 0.27),
				Vector3(0, 0.78, 0),
				outfit_accent
			)
			var long_hair := _sphere_part(
				rig, "Tourist_Long_Hair", 0.19, Vector3(0, 1.58, 0.10), _hair_material
			)
			long_hair.scale = Vector3(1.0, 1.2, 0.8)
		else:
			# Warm-weather shirt and knee-length shorts.
			_box_part(rig, "Tourist_Shorts", Vector3(0.40, 0.32, 0.24), Vector3(0, 0.62, 0), pants)
			var tourist_hair := _sphere_part(
				rig, "Tourist_Hair", 0.18, Vector3(0, 1.86, 0), _hair_material
			)
			tourist_hair.scale = Vector3(1.0, 0.62, 1.0)
		if i % 4 == 0:
			_box_part(
				rig,
				"Tourist_Backpack",
				Vector3(0.30, 0.42, 0.16),
				Vector3(0, 1.28, 0.19),
				outfit_accent
			)
		var left_leg := _limb(
			rig, "Left_Leg", Vector3(-0.12, 0.76, 0), Vector3(0.14, 0.67, 0.16), pants
		)
		var right_leg := _limb(
			rig, "Right_Leg", Vector3(0.12, 0.76, 0), Vector3(0.14, 0.67, 0.16), pants
		)
		_box_part(
			left_leg, "Shoe", Vector3(0.16, 0.10, 0.27), Vector3(0, -0.31, -0.045), _shoe_material
		)
		_box_part(
			right_leg, "Shoe", Vector3(0.16, 0.10, 0.27), Vector3(0, -0.31, -0.045), _shoe_material
		)
		var left_arm := _limb(
			rig, "Left_Arm", Vector3(-0.29, 1.39, 0), Vector3(0.13, 0.58, 0.14), shirt
		)
		var right_arm := _limb(
			rig, "Right_Arm", Vector3(0.29, 1.39, 0), Vector3(0.13, 0.58, 0.14), shirt
		)
		if i % 3 == 0:
			var camera := _box_part(
				right_arm,
				"Tourist_Camera",
				Vector3(0.16, 0.10, 0.12),
				Vector3(0, -0.48, -0.03),
				_metal_tourist_material()
			)
			camera.rotation.x = -0.25
		_walkers.append(
			{
				"root": root,
				"route": route,
				"target": (start_index + 1) % route.size(),
				"left_leg": left_leg,
				"right_leg": right_leg,
				"left_arm": left_arm,
				"right_arm": right_arm,
				"body": rig,
				"speed_scale": 0.58 + float(i % 4) * 0.10,
				"phase": float(i) * 1.17
			}
		)


func _metal_tourist_material() -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = Color(0.08, 0.10, 0.12)
	material.metallic = 0.35
	material.roughness = 0.38
	return material
