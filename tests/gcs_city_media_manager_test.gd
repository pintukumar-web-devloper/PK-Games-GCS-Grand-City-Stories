extends SceneTree


class FakeScreen:
	extends Node
	var last_payload: Dictionary = {}

	func apply_media_payload(payload: Dictionary) -> bool:
		last_payload = payload
		return true


var _failures: Array[String] = []


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var world_scene := load("res://scenes/world/world_root.tscn") as PackedScene
	_check(world_scene != null, "live world scene and its external resources load")
	if world_scene != null:
		var world_state := world_scene.get_state()
		var realistic_director_script: Script
		for node_index in range(world_state.get_node_count()):
			if not str(world_state.get_node_path(node_index)).ends_with(
				"GCSRealisticAssetDirector"
			):
				continue
			for property_index in range(world_state.get_node_property_count(node_index)):
				if world_state.get_node_property_name(node_index, property_index) == "script":
					realistic_director_script = (
						world_state.get_node_property_value(node_index, property_index) as Script
					)
		_check(
			(
				realistic_director_script != null
				and (
					realistic_director_script.resource_path
					== "res://scripts/world/gcs_realistic_asset_director.gd"
				)
			),
			"live world binds the realistic asset director to its correct script"
		)
	var city_scene := load("res://scenes/world/angel_valley_rebuilt_city.tscn") as PackedScene
	_check(city_scene != null, "Angel Valley city scene resource loads")

	var store_path := "user://gcs_city_media/campaigns.json"
	var logs_path := "user://gcs_city_media/playback.json"
	var store_backup := _capture_file(store_path)
	var logs_backup := _capture_file(logs_path)
	var media_path := "user://gcs_city_media_test_%d.png" % Time.get_ticks_usec()
	var manager: Variant = root.get_node_or_null("GCSCityMedia")
	if manager == null:
		push_error("GCSCityMedia autoload is unavailable in the test project.")
		quit(1)
		return
	var screen_ids: Array = manager.call("get_screen_ids")
	_check(
		screen_ids.has("gcs_update_tower_01") and screen_ids.has("roadside_led_04"),
		"the original city media screen IDs remain available"
	)
	_check(
		screen_ids.has("downtown_led_01") and screen_ids.has("waterfront_led_01"),
		"new downtown and waterfront campaign screens are registered"
	)

	manager.campaigns.clear()
	manager.playback_logs.clear()
	manager._registered_screens.clear()
	manager.feature_state = "DEVELOPMENT"
	manager.call("toggle_admin_dashboard")
	_check(
		manager.get_node_or_null("GCSCityMediaAdmin") != null,
		"local admin dashboard loads through the manager"
	)

	var image := Image.create(4, 4, false, Image.FORMAT_RGBA8)
	image.fill(Color.WHITE)
	_check(image.save_png(media_path) == OK, "test PNG can be created")
	var screen_root := Node3D.new()
	var display_surface := MeshInstance3D.new()
	display_surface.name = "MediaSurface"
	display_surface.mesh = BoxMesh.new()
	display_surface.material_override = StandardMaterial3D.new()
	screen_root.add_child(display_surface)
	var display_label := Label3D.new()
	display_label.name = "MediaLabel"
	screen_root.add_child(display_label)
	var display_controller := Node3D.new()
	display_controller.set_script(load("res://scripts/world/gcs_city_media_screen.gd"))
	display_controller.set("screen_id", "gcs_update_tower_01")
	display_controller.set("surface_path", NodePath("../MediaSurface"))
	display_controller.set("label_path", NodePath("../MediaLabel"))
	screen_root.add_child(display_controller)
	root.add_child(screen_root)
	_check(display_label.visible, "unapproved content displays the shared announcement")

	var delayed_result: Dictionary = manager.call(
		"create_campaign", "Scheduled test", "gcs_update_tower_01", media_path, 5.0, 1.0, 100.0
	)
	_check(bool(delayed_result.get("ok", false)), "valid image campaign is recorded")
	_check(
		manager.feature_state == "DEVELOPMENT", "campaign submission does not approve the feature"
	)
	var delayed_campaign: Dictionary = manager.get_campaigns()[-1]
	var delayed_id := str(delayed_campaign.get("campaign_id", ""))
	_check(
		str(manager.get_screen_payload("gcs_update_tower_01").get("campaign_id", "")).is_empty(),
		"pending campaign never plays"
	)
	_check(
		bool(manager.call("approve_campaign", delayed_id)),
		"pending campaign can be explicitly approved"
	)
	_check(
		str(manager.get_screen_payload("gcs_update_tower_01").get("campaign_id", "")).is_empty(),
		"approved campaign respects its future start time"
	)

	var active_result: Dictionary = manager.call(
		"create_campaign", "Immediate test", "gcs_update_tower_01", media_path, 0.0, 1.0, 100.0
	)
	_check(bool(active_result.get("ok", false)), "second valid campaign is recorded")
	var active_campaign: Dictionary = manager.get_campaigns()[-1]
	var active_id := str(active_campaign.get("campaign_id", ""))
	_check(
		str(manager.get_screen_payload("gcs_update_tower_01").get("campaign_id", "")).is_empty(),
		"unapproved campaign remains hidden"
	)
	_check(bool(manager.call("approve_campaign", active_id)), "campaign approval succeeds")
	_check(
		manager.get_screen_payload("gcs_update_tower_01").get("campaign_id", "") == active_id,
		"approved and scheduled campaign becomes screen content"
	)
	_check(not display_label.visible, "approved image hides the announcement label")
	_check(
		(display_surface.material_override as StandardMaterial3D).albedo_texture is Texture2D,
		"approved image is applied to the live screen surface"
	)

	var fake_screen := FakeScreen.new()
	root.add_child(fake_screen)
	manager.call("register_screen", "gcs_update_tower_01", fake_screen)
	_check(
		bool(manager.call("report_playback", "gcs_update_tower_01", active_id, 15.0)),
		"active media render can be logged"
	)
	_check(manager.call("get_campaign_play_count", active_id) == 1, "render log is recorded once")
	_check(
		is_equal_approx(float(manager.call("get_estimated_value", active_id)), 0.1),
		"estimated value uses the configured local render rate"
	)
	_check(
		not bool(manager.call("report_playback", "gcs_update_tower_01", delayed_id, 15.0)),
		"inactive campaign cannot create a playback log"
	)

	_check(bool(manager.call("advance_feature_state")), "DEVELOPMENT advances by explicit action")
	_check(manager.feature_state == "REVIEW", "feature state enters REVIEW")
	_check(bool(manager.call("advance_feature_state")), "REVIEW advances by explicit action")
	_check(manager.feature_state == "APPROVED", "feature state enters APPROVED")
	_check(bool(manager.call("advance_feature_state")), "APPROVED advances by explicit action")
	_check(manager.feature_state == "RELEASED", "feature state enters RELEASED")
	_check(not bool(manager.call("advance_feature_state")), "RELEASED cannot advance further")

	if not _failures.is_empty():
		for failure in _failures:
			push_error(failure)
		await _cleanup(
			manager,
			fake_screen,
			screen_root,
			media_path,
			store_path,
			store_backup,
			logs_path,
			logs_backup
		)
		quit(1)
		return

	print("GCS city media manager tests passed.")
	await _cleanup(
		manager,
		fake_screen,
		screen_root,
		media_path,
		store_path,
		store_backup,
		logs_path,
		logs_backup
	)
	quit(0)


func _check(condition: bool, description: String) -> void:
	if not condition:
		_failures.append("FAILED: " + description)


func _capture_file(path: String) -> Dictionary:
	var exists := FileAccess.file_exists(path)
	return {
		"exists": exists,
		"data": FileAccess.get_file_as_bytes(path) if exists else PackedByteArray(),
	}


func _restore_file(path: String, backup: Dictionary) -> void:
	if bool(backup.get("exists", false)):
		var file := FileAccess.open(path, FileAccess.WRITE)
		if file == null:
			push_error("Could not restore city media test backup: " + path)
			return
		file.store_buffer(backup.get("data", PackedByteArray()))
	elif FileAccess.file_exists(path):
		var error := DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
		if error != OK:
			push_error("Could not remove city media test file: " + path)


func _cleanup(
	manager: Node,
	fake_screen: FakeScreen,
	screen_root: Node3D,
	media_path: String,
	store_path: String,
	store_backup: Dictionary,
	logs_path: String,
	logs_backup: Dictionary
) -> void:
	manager.call("unregister_screen", "gcs_update_tower_01", fake_screen)
	root.remove_child(fake_screen)
	fake_screen.queue_free()
	root.remove_child(screen_root)
	screen_root.queue_free()
	var admin_panel: Node = manager.get_node_or_null("GCSCityMediaAdmin")
	if admin_panel != null:
		manager.remove_child(admin_panel)
		admin_panel.queue_free()
	_restore_file(media_path, {"exists": false})
	_restore_file(store_path, store_backup)
	_restore_file(logs_path, logs_backup)
	await process_frame
