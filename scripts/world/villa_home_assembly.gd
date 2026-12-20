extends Node3D
## Loads the recovered villa GLBs when they exist in the project.
## The source models must be committed under assets/environment/villa first.

@export var exterior_path := "res://assets/environment/villa/villa_exterior.glb"
@export var interior_path := "res://assets/environment/villa/villa_interior_blockout.glb"
@export var pool_path := "res://assets/environment/villa/pool_and_swing_area.glb"
@export var exterior_scale := Vector3.ONE
@export var interior_scale := Vector3.ONE
@export var pool_position := Vector3(0, 0, -18)
@export var hero_spawn_position := Vector3(0, 0.2, 0)

var interior_loaded := false

func _ready() -> void:
	_mount_glb(exterior_path, "VillaExterior", Vector3.ZERO, exterior_scale)
	interior_loaded = _mount_glb(interior_path, "VillaInterior", Vector3.ZERO, interior_scale)
	_mount_glb(pool_path, "PoolAndSwingArea", pool_position, Vector3.ONE)
	var spawn := Marker3D.new()
	spawn.name = "HeroInteriorSpawn" if interior_loaded else "HeroCompoundSpawnFallback"
	spawn.position = hero_spawn_position if interior_loaded else Vector3(0, 0.2, 5.8)
	add_child(spawn)
	if not interior_loaded:
		push_warning("Villa interior GLB is missing. Hero will use the courtyard fallback spawn.")

func _mount_glb(path: String, node_name: String, at: Vector3, model_scale: Vector3) -> bool:
	if not ResourceLoader.exists(path):
		push_warning("GCS villa asset missing from repository: " + path)
		return false
	var packed := load(path) as PackedScene
	if packed == null:
		push_error("GCS villa asset could not be imported as a PackedScene: " + path)
		return false
	var instance := packed.instantiate()
	instance.name = node_name
	instance.position = at
	instance.scale = model_scale
	add_child(instance)
	print("GCS villa asset mounted: ", path)
	return true
