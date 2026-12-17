extends Node3D

@onready var player: CharacterBody3D = $PlayerCharacter

func _ready() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	print("GCS Angel Valley prototype world loaded. Hero: ", player.name)
