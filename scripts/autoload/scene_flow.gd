extends Node
## All scene changes go through this service to avoid scattered path strings.

const BOOT_SCENE: String = "res://scenes/boot/boot_logo.tscn"
const MENU_SCENE: String = "res://scenes/menus/main_menu.tscn"
const PLAY_LOADING_SCENE: String = "res://scenes/menus/play_loading.tscn"
const WORLD_SCENE: String = "res://scenes/world/world_root.tscn"

func go_to_menu() -> void:
	GameState.set_mode(GameState.Mode.MENU)
	_change_scene(MENU_SCENE)

func start_new_game() -> void:
	GameState.set_mode(GameState.Mode.LOADING)
	_change_scene(PLAY_LOADING_SCENE)

func enter_world() -> void:
	GameState.set_mode(GameState.Mode.WORLD)
	_change_scene(WORLD_SCENE)

func _change_scene(scene_path: String) -> void:
	if not ResourceLoader.exists(scene_path):
		push_error("GCS scene is not created yet: " + scene_path)
		return
	var result := get_tree().change_scene_to_file(scene_path)
	if result != OK:
		push_error("GCS failed to change scene: %s (error %s)" % [scene_path, result])
