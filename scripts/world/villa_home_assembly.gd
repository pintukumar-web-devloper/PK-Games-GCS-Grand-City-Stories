extends Node3D
## Loads the villa models when their GLBs are present in the repository.
## Interior source is Z-up, so rotate it into Godot's Y-up world.

@export var exterior_path := "res://villa_exterior.glb"
@export var interior_path := "res://villa_interior_blockout.glb"
@export var exterior_scale := Vector3(10.0, 10.0, 10.0)
@export var interior_rotation_degrees := Vector3(-90.0, 0.0, 0.0)
@export var hero_spawn_local := Vector3(-5.5, -3.5, 0.2)

var interior_instance: Node3D
var interior_loaded := false


func _load_runtime_glb(path: String) -> Node3D:
	var document := GLTFDocument.new()
	var state := GLTFState.new()
	var error := document.append_from_file(path, state)
	if error != OK:
		push_error("Could not runtime-import GLB: " + path)
		return null
	var scene := document.generate_scene(state)
	if scene is Node3D:
		return scene as Node3D
	return null


func _ready() -> void:
	_mount_exterior()
	_mount_interior()


func _mount_exterior() -> void:
	if not FileAccess.file_exists(exterior_path):
		push_warning("GCS villa exterior GLB missing: " + exterior_path)
		return
	var model := _load_runtime_glb(exterior_path)
	if model == null:
		push_error("Villa exterior scene root is not Node3D: " + exterior_path)
		return
	model.name = "VillaExterior"
	model.scale = exterior_scale
	add_child(model)
	_add_exterior_shell_collision()


func _mount_interior() -> void:
	if not FileAccess.file_exists(interior_path):
		push_warning("GCS villa interior GLB missing: " + interior_path)
		_add_compound_fallback_spawn()
		return
	interior_instance = _load_runtime_glb(interior_path)
	if interior_instance == null:
		push_error("Villa interior scene root is not Node3D: " + interior_path)
		_add_compound_fallback_spawn()
		return
	interior_instance.name = "VillaInterior"
	interior_instance.rotation_degrees = interior_rotation_degrees
	add_child(interior_instance)
	interior_loaded = true

	var spawn := Marker3D.new()
	spawn.name = "HeroInteriorSpawn"
	spawn.position = hero_spawn_local
	interior_instance.add_child(spawn)

	# The source interior has floor slabs at local Z≈0. This broad floor
	# collision keeps the hero from falling through before per-room collision
	# and stair traversal are authored and tested.
	var floor_body := StaticBody3D.new()
	floor_body.name = "VillaInteriorGroundCollision"
	var floor_shape := BoxShape3D.new()
	floor_shape.size = Vector3(20.0, 15.0, 0.24)
	var collision := CollisionShape3D.new()
	collision.shape = floor_shape
	collision.position = Vector3(0.0, 0.0, -0.12)
	floor_body.add_child(collision)
	interior_instance.add_child(floor_body)
	_add_interior_surface_collisions(interior_instance)


func _add_compound_fallback_spawn() -> void:
	var spawn := Marker3D.new()
	spawn.name = "HeroCompoundSpawnFallback"
	spawn.position = Vector3(0, 0.2, 5.8)
	add_child(spawn)


func _add_exterior_shell_collision() -> void:
	var body := StaticBody3D.new()
	body.name = "VillaExteriorWallCollision"
	add_child(body)
	_add_wall_collision(body, "VillaLeftWall", Vector3(0.5, 9.8, 15.2), Vector3(-9.2, 4.9, 0))
	_add_wall_collision(body, "VillaRightWall", Vector3(0.5, 9.8, 15.2), Vector3(9.2, 4.9, 0))
	_add_wall_collision(body, "VillaRearWall", Vector3(18.4, 9.8, 0.5), Vector3(0, 4.9, -7.7))
	# Leave the imported front-door opening clear for the interior-to-yard path.
	_add_wall_collision(
		body, "VillaFrontLeftWall", Vector3(2.95, 9.8, 0.5), Vector3(-7.975, 4.9, 7.7)
	)
	_add_wall_collision(
		body, "VillaFrontRightWall", Vector3(13.95, 9.8, 0.5), Vector3(2.475, 4.9, 7.7)
	)


func _add_wall_collision(
	parent: Node3D, label: String, dimensions: Vector3, local_position: Vector3
) -> void:
	var shape := BoxShape3D.new()
	shape.size = dimensions
	var collision := CollisionShape3D.new()
	collision.name = label
	collision.shape = shape
	collision.position = local_position
	parent.add_child(collision)


func _add_interior_surface_collisions(root: Node) -> void:
	var interior_root := root as Node3D
	if interior_root == null:
		push_error("Villa interior collision root is not Node3D.")
		return
	var pending: Array[Node] = [root]
	while not pending.is_empty():
		var node: Node = pending.pop_back()
		for child in node.get_children():
			pending.append(child)
		if not node is MeshInstance3D:
			continue
		var mesh_instance := node as MeshInstance3D
		var surface_name := mesh_instance.name.to_lower()
		if (
			not surface_name.contains("floor")
			and not surface_name.contains("north")
			and not surface_name.contains("south")
			and not surface_name.contains("east")
			and not surface_name.contains("west")
			and not surface_name.contains("stair_step")
		):
			continue
		if mesh_instance.mesh == null:
			continue
		var shape := mesh_instance.mesh.create_trimesh_shape()
		if shape == null:
			continue
		var body := StaticBody3D.new()
		body.name = mesh_instance.name + "_Collision"
		body.transform = (
			interior_root.global_transform.affine_inverse() * mesh_instance.global_transform
		)
		var collision := CollisionShape3D.new()
		collision.shape = shape
		body.add_child(collision)
		root.add_child(body)
