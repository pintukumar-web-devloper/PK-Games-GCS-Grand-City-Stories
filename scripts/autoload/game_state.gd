extends Node
## Shared settings and runtime state for GCS.

signal game_mode_changed(new_mode: StringName)
signal pause_state_changed(is_paused: bool)
signal graphics_preset_changed(preset_index: int)
signal joystick_style_changed(style_index: int)
signal steering_style_changed(style_index: int)
signal outfit_changed(outfit_id: StringName)

enum Mode { BOOT, MENU, LOADING, WORLD, MISSIONS, SETTINGS }

const PROFILE_PATH := "user://gcs_profile.cfg"
const OUTFIT_IDS: Array[StringName] = [&"streetwear", &"coastal", &"evening"]

var current_mode: Mode = Mode.BOOT
var is_paused: bool = false
var active_profile: String = "player_1"
var selected_vehicle_id: StringName = &"fortuner"
var selected_outfit_id: StringName = &"streetwear"
var graphics_preset: int = 1
var joystick_style: int = 0
var steering_style: int = 0

func _ready() -> void:
	var profile := ConfigFile.new()
	var load_error := profile.load(PROFILE_PATH)
	if load_error == OK:
		var saved_outfit: StringName = StringName(profile.get_value("appearance", "outfit", "streetwear"))
		if OUTFIT_IDS.has(saved_outfit):
			selected_outfit_id = saved_outfit
	elif load_error != ERR_FILE_NOT_FOUND:
		push_warning("Could not load player appearance profile: %s" % error_string(load_error))

func set_mode(next_mode: Mode) -> void:
	if current_mode == next_mode:
		return
	current_mode = next_mode
	game_mode_changed.emit(StringName(Mode.keys()[next_mode].to_lower()))

func set_paused(value: bool) -> void:
	if is_paused == value:
		return
	is_paused = value
	get_tree().paused = value
	pause_state_changed.emit(is_paused)

func set_graphics_preset(preset_index: int) -> void:
	graphics_preset = clampi(preset_index, 0, 2)
	graphics_preset_changed.emit(graphics_preset)

func set_joystick_style(style_index: int) -> void:
	joystick_style = clampi(style_index, 0, 2)
	joystick_style_changed.emit(joystick_style)

func set_steering_style(style_index: int) -> void:
	steering_style = clampi(style_index, 0, 2)
	steering_style_changed.emit(steering_style)

func set_selected_outfit(outfit_id: StringName) -> void:
	if not OUTFIT_IDS.has(outfit_id):
		push_warning("Ignoring unknown outfit identifier: %s" % outfit_id)
		return
	selected_outfit_id = outfit_id
	var profile := ConfigFile.new()
	var load_error := profile.load(PROFILE_PATH)
	if load_error != OK and load_error != ERR_FILE_NOT_FOUND:
		push_error("Could not load player profile before saving outfit: %s" % error_string(load_error))
		return
	profile.set_value("appearance", "outfit", String(outfit_id))
	var save_error := profile.save(PROFILE_PATH)
	if save_error != OK:
		push_error("Could not save player outfit: %s" % error_string(save_error))
		return
	outfit_changed.emit(outfit_id)
