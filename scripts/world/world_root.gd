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
	_setup_offline_npc_voice_hud()

func _setup_offline_npc_voice_hud() -> void:
	var hud_script := load("res://scripts/ui/offline_voice_hud.gd") as Script
	if hud_script == null:
		push_warning("GCS offline NPC voice HUD script could not be loaded.")
		return
	var layer := CanvasLayer.new()
	layer.name = "OfflineNPCVoiceHUDLayer"
	add_child(layer)
	var hud := Control.new()
	hud.name = "OfflineNPCVoiceHUD"
	hud.set_script(hud_script)
	hud.set("player", player)
	layer.add_child(hud)
