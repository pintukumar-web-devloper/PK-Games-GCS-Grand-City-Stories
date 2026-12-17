extends Node
## Central runtime state. Keep cross-scene state here, not in UI scripts.

signal game_mode_changed(new_mode: StringName)
signal pause_state_changed(is_paused: bool)
signal graphics_preset_changed(preset_index: int)

enum Mode { BOOT, MENU, LOADING, WORLD, MISSIONS, SETTINGS }

var current_mode: Mode = Mode.BOOT
var is_paused: bool = false
var active_profile: String = "player_1"
var selected_vehicle_id: StringName = &"fortuner"
var graphics_preset: int = 1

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
