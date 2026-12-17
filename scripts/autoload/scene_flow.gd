extends Node
## Centralized scene transitions for GCS.

const MENU_SCENE: String = "res://scenes/menus/main_menu.tscn"
const WORLD_SCENE: String = "res://scenes/world/world_root.tscn"

func go_to_menu() -> void:
	GameState.set_mode(GameState.Mode.MENU)
	_change_scene(MENU_SCENE)

func start_new_game() -> void:
	GameState.set_mode(GameState.Mode.LOADING)
	_change_scene(WORLD_SCENE)

func enter_world() -> void:
	GameState.set_mode(GameState.Mode.WORLD)
	_change_scene(WORLD_SCENE)

func _change_scene(scene_path: String) -> void:
	if not ResourceLoader.exists(scene_path):
		push_error("GCS scene is missing: " + scene_path)
		return
	var result := get_tree().change_scene_to_file(scene_path)
	if result != OK:
		push_error("GCS scene change failed: %s (error %s)" % [scene_path, result])
