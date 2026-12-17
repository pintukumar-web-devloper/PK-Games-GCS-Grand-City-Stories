extends Node
## Centralized navigation for the complete GCS opening flow.

const BOOT_SCENE := "res://scenes/boot/boot_logo.tscn"
const INTRO_LOADING_SCENE := "res://scenes/loading/intro_loading.tscn"
const MENU_SCENE := "res://scenes/menus/main_menu.tscn"
const MISSIONS_SCENE := "res://scenes/menus/missions.tscn"
const SETTINGS_SCENE := "res://scenes/menus/settings.tscn"
const CITY_LOADING_SCENE := "res://scenes/loading/city_loading.tscn"
const WORLD_SCENE := "res://scenes/world/city_placeholder.tscn"

func show_intro_loading() -> void:
	GameState.set_mode(GameState.Mode.LOADING)
	_change_scene(INTRO_LOADING_SCENE)

func go_to_menu() -> void:
	GameState.set_mode(GameState.Mode.MENU)
	_change_scene(MENU_SCENE)

func go_to_missions() -> void:
	GameState.set_mode(GameState.Mode.MISSIONS)
	_change_scene(MISSIONS_SCENE)

func go_to_settings() -> void:
	GameState.set_mode(GameState.Mode.SETTINGS)
	_change_scene(SETTINGS_SCENE)

func show_city_loading() -> void:
	GameState.set_mode(GameState.Mode.LOADING)
	_change_scene(CITY_LOADING_SCENE)

func start_new_game() -> void:
	show_city_loading()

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
