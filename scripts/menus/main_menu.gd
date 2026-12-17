extends Control

func _on_play_pressed() -> void:
	SceneFlow.start_new_game()

func _on_missions_pressed() -> void:
	$Panel/Message.text = "Missions will unlock as the story is added."

func _on_settings_pressed() -> void:
	$Panel/Message.text = "Settings are being prepared."
