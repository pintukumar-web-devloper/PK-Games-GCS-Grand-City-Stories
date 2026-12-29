extends Node

signal campaigns_changed
signal announcement_changed
signal feature_state_changed

const STORE_DIRECTORY := "user://gcs_city_media"
const STORE_PATH := STORE_DIRECTORY + "/campaigns.json"
const PLAY_LOG_PATH := STORE_DIRECTORY + "/playback.json"
const FEATURE_STATES := ["DEVELOPMENT", "REVIEW", "APPROVED", "RELEASED"]
const SCREEN_IDS := [
	"gcs_update_tower_01",
	"gcs_update_tower_02",
	"gcs_update_tower_03",
	"gcs_update_tower_04",
	"roadside_led_01",
	"roadside_led_02",
	"roadside_led_03",
	"roadside_led_04",
	"downtown_led_01",
	"business_district_led_01",
	"shopping_capital_led_01",
	"angel_grand_mall_led_01",
	"north_highway_led_01",
	"waterfront_led_01",
	"industrial_gate_led_01",
	"marina_drive_led_01",
]

var feature_state := "DEVELOPMENT"
var announcement_title := "GCS UPDATE"
var announcement_body := "VOICE CONVERSATION FEATURE\nANNOUNCEMENT FROM PK GAMES"
var campaigns: Array[Dictionary] = []
var playback_logs: Array[Dictionary] = []

var _registered_screens: Dictionary = {}
var _admin_panel: CanvasLayer
var _refresh_elapsed := 0.0


func _ready() -> void:
	_load_store()
	_load_playback_logs()
	if not InputMap.has_action("city_media_admin"):
		InputMap.add_action("city_media_admin")
		var admin_key := InputEventKey.new()
		admin_key.physical_keycode = KEY_F10
		InputMap.action_add_event("city_media_admin", admin_key)
	_refresh_screens()


func _input(event: InputEvent) -> void:
	if event.is_action_pressed("city_media_admin") and not event.is_echo():
		toggle_admin_dashboard()
		get_viewport().set_input_as_handled()


func _process(delta: float) -> void:
	_refresh_elapsed += delta
	if _refresh_elapsed < 1.0:
		return
	_refresh_elapsed = 0.0
	_refresh_screens()


func toggle_admin_dashboard() -> void:
	if not is_instance_valid(_admin_panel):
		var scene := load("res://scenes/ui/city_media_admin.tscn") as PackedScene
		if scene == null:
			push_error("GCS city media dashboard scene could not be loaded.")
			return
		_admin_panel = scene.instantiate() as CanvasLayer
		if _admin_panel == null:
			push_error("GCS city media dashboard did not instantiate as a CanvasLayer.")
			return
		add_child(_admin_panel)
	else:
		_admin_panel.visible = not _admin_panel.visible


func get_screen_ids() -> Array[String]:
	return SCREEN_IDS.duplicate()


func register_screen(screen_id: String, screen: Node) -> void:
	if not SCREEN_IDS.has(screen_id):
		push_warning("Unknown GCS city media screen ID: " + screen_id)
		return
	var screens: Array = _registered_screens.get(screen_id, [])
	for screen_ref in screens:
		if screen_ref.get_ref() == screen:
			_apply_payload(screen_id, screen)
			return
	screens.append(weakref(screen))
	_registered_screens[screen_id] = screens
	_apply_payload(screen_id, screen)


func unregister_screen(screen_id: String, screen: Node) -> void:
	var screens: Array = _registered_screens.get(screen_id, [])
	screens = screens.filter(
		func(screen_ref: WeakRef) -> bool:
			var registered: Object = screen_ref.get_ref()
			return is_instance_valid(registered) and registered != screen
	)
	_registered_screens[screen_id] = screens


func get_screen_payload(screen_id: String) -> Dictionary:
	var now := int(Time.get_unix_time_from_system())
	for index in range(campaigns.size() - 1, -1, -1):
		var campaign: Dictionary = campaigns[index]
		if str(campaign.get("screen_id", "")) != screen_id:
			continue
		if str(campaign.get("status", "")) != "APPROVED":
			continue
		if now < int(campaign.get("start_unix", 0)) or now >= int(campaign.get("end_unix", 0)):
			continue
		if not FileAccess.file_exists(str(campaign.get("media_path", ""))):
			continue
		return {
			"kind": str(campaign.get("media_type", "")),
			"title": str(campaign.get("name", "Approved campaign")),
			"body": "",
			"media_path": str(campaign.get("media_path", "")),
			"campaign_id": str(campaign.get("campaign_id", "")),
		}
	return {
		"kind": "announcement",
		"title": announcement_title,
		"body": announcement_body + "\nRelease status: " + feature_state,
		"media_path": "",
		"campaign_id": "",
	}


func set_announcement(title: String, body: String) -> bool:
	var clean_title := title.strip_edges()
	var clean_body := body.strip_edges()
	if clean_title.is_empty() or clean_body.is_empty():
		return false
	announcement_title = clean_title.left(80)
	announcement_body = clean_body.left(500)
	_save_store()
	announcement_changed.emit()
	_refresh_screens()
	return true


func advance_feature_state() -> bool:
	var current_index := FEATURE_STATES.find(feature_state)
	if current_index < 0 or current_index >= FEATURE_STATES.size() - 1:
		return false
	feature_state = FEATURE_STATES[current_index + 1]
	_save_store()
	feature_state_changed.emit(feature_state)
	_refresh_screens()
	return true


func create_campaign(
	campaign_name: String,
	screen_id: String,
	media_path: String,
	delay_minutes: float,
	duration_hours: float,
	rate_per_thousand: float
) -> Dictionary:
	var clean_name := campaign_name.strip_edges()
	if clean_name.is_empty():
		return {"ok": false, "message": "Campaign name is required."}
	if not SCREEN_IDS.has(screen_id):
		return {"ok": false, "message": "Choose a known city screen."}
	if not _validate_media(media_path):
		return {
			"ok": false,
			"message": "Choose a readable PNG/JPG/WebP image or an engine-supported OGV video.",
		}
	if duration_hours <= 0.0 or rate_per_thousand < 0.0:
		return {"ok": false, "message": "Duration must be positive; rate cannot be negative."}
	var extension := media_path.get_extension().to_lower()
	var media_type := "video" if extension == "ogv" else "image"
	var start_unix := int(Time.get_unix_time_from_system() + maxf(delay_minutes, 0.0) * 60.0)
	var campaign := {
		"campaign_id":
		"gcs-%d-%d" % [Time.get_unix_time_from_system(), Time.get_ticks_usec() % 1000000],
		"name": clean_name.left(80),
		"screen_id": screen_id,
		"media_type": media_type,
		"media_path": media_path,
		"status": "PENDING",
		"start_unix": start_unix,
		"end_unix": start_unix + int(duration_hours * 3600.0),
		"rate_per_thousand": rate_per_thousand,
	}
	campaigns.append(campaign)
	_save_store()
	campaigns_changed.emit()
	return {"ok": true, "message": "Campaign saved as PENDING. It will not play before approval."}


func approve_campaign(campaign_id: String) -> bool:
	var index := _find_campaign(campaign_id)
	if index < 0 or str(campaigns[index].get("status", "")) != "PENDING":
		return false
	if not _validate_media(str(campaigns[index].get("media_path", ""))):
		return false
	campaigns[index]["status"] = "APPROVED"
	_save_store()
	campaigns_changed.emit()
	_refresh_screens()
	return true


func reject_campaign(campaign_id: String) -> bool:
	var index := _find_campaign(campaign_id)
	if index < 0 or str(campaigns[index].get("status", "")) != "PENDING":
		return false
	campaigns[index]["status"] = "REJECTED"
	_save_store()
	campaigns_changed.emit()
	_refresh_screens()
	return true


func get_campaigns() -> Array[Dictionary]:
	return campaigns.duplicate(true)


func get_campaign_play_count(campaign_id: String) -> int:
	var count := 0
	for entry in playback_logs:
		if str(entry.get("campaign_id", "")) == campaign_id:
			count += 1
	return count


func get_estimated_value(campaign_id: String) -> float:
	var index := _find_campaign(campaign_id)
	if index < 0:
		return 0.0
	var rate := float(campaigns[index].get("rate_per_thousand", 0.0))
	return float(get_campaign_play_count(campaign_id)) * rate / 1000.0


func report_playback(screen_id: String, campaign_id: String, rendered_seconds: float) -> bool:
	if rendered_seconds < 5.0 or not _registered_screens.has(screen_id):
		return false
	var payload := get_screen_payload(screen_id)
	if str(payload.get("campaign_id", "")) != campaign_id:
		return false
	(
		playback_logs
		. append(
			{
				"campaign_id": campaign_id,
				"screen_id": screen_id,
				"timestamp_unix": int(Time.get_unix_time_from_system()),
				"rendered_seconds": rendered_seconds,
				"verification": "local_screen_render",
			}
		)
	)
	if playback_logs.size() > 10000:
		playback_logs.pop_front()
	_save_playback_logs()
	campaigns_changed.emit()
	return true


func _find_campaign(campaign_id: String) -> int:
	for index in range(campaigns.size()):
		if str(campaigns[index].get("campaign_id", "")) == campaign_id:
			return index
	return -1


func _validate_media(media_path: String) -> bool:
	if media_path.is_empty() or not FileAccess.file_exists(media_path):
		return false
	match media_path.get_extension().to_lower():
		"png", "jpg", "jpeg", "webp":
			var image_file := FileAccess.open(media_path, FileAccess.READ)
			if image_file == null or image_file.get_length() > 12 * 1024 * 1024:
				return false
			var image := Image.load_from_file(media_path)
			return (
				image != null
				and not image.is_empty()
				and image.get_width() <= 4096
				and image.get_height() <= 4096
			)
		"ogv":
			var video_file := FileAccess.open(media_path, FileAccess.READ)
			if video_file == null or video_file.get_length() > 50 * 1024 * 1024:
				return false
			return ResourceLoader.load(media_path) is VideoStream
		_:
			return false


func _apply_payload(screen_id: String, screen: Node) -> void:
	if not is_instance_valid(screen) or not screen.has_method("apply_media_payload"):
		return
	var payload := get_screen_payload(screen_id)
	if (
		not bool(screen.call("apply_media_payload", payload))
		and not str(payload.get("campaign_id", "")).is_empty()
	):
		(
			screen
			. call(
				"apply_media_payload",
				{
					"kind": "announcement",
					"title": announcement_title,
					"body": announcement_body + "\nRelease status: " + feature_state,
					"media_path": "",
					"campaign_id": "",
				}
			)
		)


func _refresh_screens() -> void:
	for screen_id in _registered_screens.keys():
		var screens: Array = _registered_screens[screen_id]
		var remaining: Array[WeakRef] = []
		for screen_ref in screens:
			var screen: Object = screen_ref.get_ref()
			if not is_instance_valid(screen):
				continue
			remaining.append(screen_ref)
			_apply_payload(str(screen_id), screen)
		_registered_screens[screen_id] = remaining


func _load_store() -> void:
	if not FileAccess.file_exists(STORE_PATH):
		return
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(STORE_PATH))
	if not parsed is Dictionary:
		push_warning("GCS city media store is invalid; using safe development defaults.")
		return
	feature_state = str(parsed.get("feature_state", "DEVELOPMENT"))
	if not FEATURE_STATES.has(feature_state):
		feature_state = "DEVELOPMENT"
	announcement_title = str(parsed.get("announcement_title", announcement_title))
	announcement_body = str(parsed.get("announcement_body", announcement_body))
	var loaded_campaigns: Variant = parsed.get("campaigns", [])
	if loaded_campaigns is Array:
		for item in loaded_campaigns:
			if item is Dictionary:
				campaigns.append(item)


func _load_playback_logs() -> void:
	if not FileAccess.file_exists(PLAY_LOG_PATH):
		return
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(PLAY_LOG_PATH))
	if parsed is Array:
		for item in parsed:
			if item is Dictionary:
				playback_logs.append(item)
	else:
		push_warning("GCS playback log is invalid; no playback history was loaded.")


func _save_store() -> void:
	if DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(STORE_DIRECTORY)) != OK:
		push_error("Could not create GCS city media storage directory.")
		return
	var file := FileAccess.open(STORE_PATH, FileAccess.WRITE)
	if file == null:
		push_error("Could not save GCS city media campaigns: " + str(FileAccess.get_open_error()))
		return
	(
		file
		. store_string(
			(
				JSON
				. stringify(
					{
						"feature_state": feature_state,
						"announcement_title": announcement_title,
						"announcement_body": announcement_body,
						"campaigns": campaigns,
					},
					"\t"
				)
			)
		)
	)


func _save_playback_logs() -> void:
	if DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(STORE_DIRECTORY)) != OK:
		push_error("Could not create GCS city media playback directory.")
		return
	var file := FileAccess.open(PLAY_LOG_PATH, FileAccess.WRITE)
	if file == null:
		push_error(
			"Could not save GCS city media playback log: " + str(FileAccess.get_open_error())
		)
		return
	file.store_string(JSON.stringify(playback_logs, "\t"))
