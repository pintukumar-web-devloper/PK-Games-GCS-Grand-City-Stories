extends Node
## Shared settings and runtime state for GCS.

signal game_mode_changed(new_mode: StringName)
signal pause_state_changed(is_paused: bool)
signal graphics_preset_changed(preset_index: int)
signal joystick_style_changed(style_index: int)
signal steering_style_changed(style_index: int)
signal outfit_changed(outfit_id: StringName)
signal wallet_changed(balance: int)
signal outfit_inventory_changed

enum Mode { BOOT, MENU, LOADING, WORLD, MISSIONS, SETTINGS }

const PROFILE_PATH := "user://gcs_profile.cfg"
const OUTFIT_IDS: Array[StringName] = [&"streetwear", &"coastal", &"evening"]
const OUTFIT_PRICES := {&"streetwear": 0, &"coastal": 250, &"evening": 500}
const STARTING_CURRENCY := 1000

var current_mode: Mode = Mode.BOOT
var is_paused: bool = false
var active_profile: String = "player_1"
var selected_vehicle_id: StringName = &"fortuner"
var selected_outfit_id: StringName = &"streetwear"
var currency_balance: int = STARTING_CURRENCY
var owned_outfit_ids: Array[StringName] = [&"streetwear"]
var graphics_preset: int = 1
var joystick_style: int = 0
var steering_style: int = 0


func _ready() -> void:
	var profile := ConfigFile.new()
	var load_error := profile.load(PROFILE_PATH)
	if load_error == OK:
		var saved_outfit: StringName = StringName(
			profile.get_value("appearance", "outfit", "streetwear")
		)
		if OUTFIT_IDS.has(saved_outfit):
			selected_outfit_id = saved_outfit
		currency_balance = maxi(0, int(profile.get_value("wallet", "coins", STARTING_CURRENCY)))
		var saved_owned: Variant = profile.get_value("appearance", "owned_outfits", ["streetwear"])
		if saved_owned is Array:
			owned_outfit_ids.clear()
			for value in saved_owned:
				var outfit_id := StringName(str(value))
				if OUTFIT_IDS.has(outfit_id) and not owned_outfit_ids.has(outfit_id):
					owned_outfit_ids.append(outfit_id)
		if not owned_outfit_ids.has(&"streetwear"):
			owned_outfit_ids.push_front(&"streetwear")
		if OUTFIT_IDS.has(selected_outfit_id) and not owned_outfit_ids.has(selected_outfit_id):
			owned_outfit_ids.append(selected_outfit_id)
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
	if not equip_outfit(outfit_id):
		push_warning("Could not equip unowned or unknown outfit style: %s" % outfit_id)


func get_outfit_price(outfit_id: StringName) -> int:
	return int(OUTFIT_PRICES.get(outfit_id, -1))


func has_outfit(outfit_id: StringName) -> bool:
	return owned_outfit_ids.has(outfit_id)


func equip_outfit(outfit_id: StringName) -> bool:
	if not OUTFIT_IDS.has(outfit_id) or not has_outfit(outfit_id):
		return false
	if selected_outfit_id == outfit_id:
		return true
	if not _save_profile_state(outfit_id, currency_balance, owned_outfit_ids):
		return false
	selected_outfit_id = outfit_id
	outfit_changed.emit(outfit_id)
	return true


func purchase_outfit(outfit_id: StringName) -> bool:
	if not OUTFIT_IDS.has(outfit_id) or has_outfit(outfit_id):
		return false
	var price := get_outfit_price(outfit_id)
	if price < 0 or currency_balance < price:
		return false
	var next_owned: Array[StringName] = owned_outfit_ids.duplicate()
	next_owned.append(outfit_id)
	var next_balance := currency_balance - price
	if not _save_profile_state(outfit_id, next_balance, next_owned):
		return false
	owned_outfit_ids = next_owned
	currency_balance = next_balance
	selected_outfit_id = outfit_id
	wallet_changed.emit(currency_balance)
	outfit_inventory_changed.emit()
	outfit_changed.emit(outfit_id)
	return true


func _save_profile_state(
	outfit_id: StringName, balance: int, owned_outfits: Array[StringName]
) -> bool:
	var profile := ConfigFile.new()
	var load_error := profile.load(PROFILE_PATH)
	if load_error != OK and load_error != ERR_FILE_NOT_FOUND:
		push_error(
			(
				"Could not load player profile before saving clothing state: %s"
				% error_string(load_error)
			)
		)
		return false
	profile.set_value("appearance", "outfit", String(outfit_id))
	var serialized_owned: Array[String] = []
	for owned_id in owned_outfits:
		serialized_owned.append(String(owned_id))
	profile.set_value("appearance", "owned_outfits", serialized_owned)
	profile.set_value("wallet", "coins", balance)
	var save_error := profile.save(PROFILE_PATH)
	if save_error != OK:
		push_error("Could not save player clothing state: %s" % error_string(save_error))
		return false
	return true
