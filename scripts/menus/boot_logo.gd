extends Control

func _ready() -> void:
	await get_tree().create_timer(2.5).timeout
	SceneFlow.go_to_menu()
