extends Node3D

@onready var player: CharacterBody3D = $PlayerCharacter
@onready var dialogue_audio: GCSDialogueAudioManager = $GCSDialogueAudioManager
@onready var navy_director: GCSNavyInterceptionDirector = $GCSNavyInterceptionDirector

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
	if is_instance_valid(navy_director) and is_instance_valid(dialogue_audio):
		navy_director.dialogue_requested.connect(_on_navy_dialogue_requested)
	print("GCS Angel Valley world loaded. Hero: ", player.name)

func _on_navy_dialogue_requested(line_id: String, fallback_text: String) -> void:
	if is_instance_valid(dialogue_audio):
		dialogue_audio.play_dialogue(line_id, fallback_text)
