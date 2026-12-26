extends Node3D

@onready var player: CharacterBody3D = $PlayerCharacter

func _ready() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	var home_spawn := get_node_or_null("VillaHomeAssembly/VillaInterior/HeroInteriorSpawn")
	if home_spawn == null:
		home_spawn = get_node_or_null("VillaHomeAssembly/HeroCompoundSpawnFallback")
	if home_spawn is Marker3D:
		player.global_position = home_spawn.global_position
		print("GCS hero spawn marker: ", home_spawn.name, " at ", player.global_position)
	else:
		push_warning("Villa spawn marker missing; using scene default player position.")
	print("GCS Angel Valley world loaded. Hero: ", player.name)
