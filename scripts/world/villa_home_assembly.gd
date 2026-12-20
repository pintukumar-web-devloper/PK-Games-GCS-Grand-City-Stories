extends Node3D
## Loads the villa models when their GLBs are present in the repository.
## Interior source is Z-up, so rotate it into Godot's Y-up world.

@export var exterior_path := "res://assets/environment/villa/villa_exterior.glb"
@export var interior_path := "res://assets/environment/villa/villa_interior_blockout.glb"
@export var pool_path := "res://assets/environment/villa/pool_and_swing_area.glb"
@export var exterior_scale := Vector3(10.0, 10.0, 10.0)
@export var interior_rotation_degrees := Vector3(-90.0, 0.0, 0.0)
@export var hero_spawn_local := Vector3(-5.5, -3.5, 0.2)

var interior_instance: Node3D
var interior_loaded := false

func _ready() -> void:
	_mount_exterior()
	_mount_interior()
	# Pool/swing GLB is intentionally not positioned until its orientation and
	# relationship to the villa are visually checked. The courtyard scene remains active.
	if ResourceLoader.exists(pool_path):
		print("GCS pool/swing GLB found; placement validation is still required: ", pool_path)
	else:
		push_warning("GCS pool/swing GLB missing: " + pool_path)

func _mount_exterior() -> void:
	if not ResourceLoader.exists(exterior_path):
		push_warning("GCS villa exterior GLB missing: " + exterior_path)
		return
	var packed := load(exterior_path) as PackedScene
	if packed == null:
		push_error("Could not import villa exterior GLB: " + exterior_path)
		return
	var model := packed.instantiate()
	model.name = "VillaExterior"
	model.scale = exterior_scale
	add_child(model)

func _mount_interior() -> void:
	if not ResourceLoader.exists(interior_path):
		push_warning("GCS villa interior GLB missing: " + interior_path)
		_add_compound_fallback_spawn()
		return
	var packed := load(interior_path) as PackedScene
	if packed == null:
		push_error("Could not import villa interior GLB: " + interior_path)
		_add_compound_fallback_spawn()
		return
	interior_instance = packed.instantiate()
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

func _add_compound_fallback_spawn() -> void:
	var spawn := Marker3D.new()
	spawn.name = "HeroCompoundSpawnFallback"
	spawn.position = Vector3(0, 0.2, 5.8)
	add_child(spawn)
