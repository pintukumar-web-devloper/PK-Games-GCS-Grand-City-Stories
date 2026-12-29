extends SceneTree

const PROFILE_PATH := "user://gcs_profile.cfg"

var _failures: Array[String] = []


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var game_state: Variant = root.get_node_or_null("GameState")
	if game_state == null:
		push_error("GameState autoload is unavailable in the test project.")
		quit(1)
		return

	var profile_existed := FileAccess.file_exists(PROFILE_PATH)
	var profile_backup := (
		FileAccess.get_file_as_bytes(PROFILE_PATH) if profile_existed else PackedByteArray()
	)
	var original_balance: int = game_state.currency_balance
	var original_owned: Array[StringName] = game_state.owned_outfit_ids.duplicate()
	var original_selected: StringName = game_state.selected_outfit_id

	game_state.currency_balance = 1000
	game_state.owned_outfit_ids = [&"streetwear"]
	game_state.selected_outfit_id = &"streetwear"

	_check(game_state.purchase_outfit(&"coastal"), "unowned outfit can be purchased")
	_check(game_state.currency_balance == 750, "purchase deducts the correct balance")
	_check(game_state.has_outfit(&"coastal"), "purchased outfit is owned")
	_check(game_state.selected_outfit_id == &"coastal", "purchased outfit is equipped")
	_check(not game_state.purchase_outfit(&"coastal"), "repeat purchase is rejected")
	_check(game_state.currency_balance == 750, "repeat purchase does not deduct currency")
	_check(not game_state.purchase_outfit(&"unknown"), "unknown outfit purchase is rejected")
	game_state.currency_balance = 499
	_check(not game_state.purchase_outfit(&"evening"), "purchase without enough coins is rejected")
	_check(game_state.currency_balance == 499, "failed purchase does not deduct currency")
	game_state.currency_balance = 500
	_check(game_state.purchase_outfit(&"evening"), "purchase at the exact price succeeds")
	_check(game_state.currency_balance == 0, "exact-price purchase uses the remaining balance")
	_check(game_state.equip_outfit(&"streetwear"), "owned outfit can be equipped")

	var saved_profile := ConfigFile.new()
	_check(saved_profile.load(PROFILE_PATH) == OK, "clothing state is saved to the player profile")
	if saved_profile.get_sections().has("wallet"):
		_check(
			saved_profile.get_value("wallet", "coins", -1) == 0, "saved wallet matches balance"
		)
		_check(
			saved_profile.get_value("appearance", "owned_outfits", []).has("coastal"),
			"saved outfit inventory includes purchased style"
		)
		_check(
			saved_profile.get_value("appearance", "owned_outfits", []).has("evening"),
			"saved outfit inventory includes second purchased style"
		)
	else:
		_check(false, "saved profile contains wallet section")

	game_state.currency_balance = original_balance
	game_state.owned_outfit_ids = original_owned
	game_state.selected_outfit_id = original_selected
	_restore_profile(profile_existed, profile_backup)

	if _failures.is_empty():
		print("GCS clothing shop tests passed.")
		quit(0)
		return
	for failure in _failures:
		push_error(failure)
	quit(1)


func _check(condition: bool, message: String) -> void:
	if not condition:
		_failures.append(message)


func _restore_profile(existed: bool, backup: PackedByteArray) -> void:
	if not existed:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(PROFILE_PATH))
		return
	var file := FileAccess.open(PROFILE_PATH, FileAccess.WRITE)
	if file == null:
		push_error("Could not restore the player profile after the clothing shop test.")
		return
	file.store_buffer(backup)
	file.close()
