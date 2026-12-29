extends CanvasLayer

var _manager: Node
var _panel: PanelContainer
var _feature_state: Label
var _announcement_title: LineEdit
var _announcement_body: TextEdit
var _campaign_name: LineEdit
var _screen_select: OptionButton
var _media_path: LineEdit
var _delay_minutes: LineEdit
var _duration_hours: LineEdit
var _rate: LineEdit
var _status: Label
var _campaign_rows: VBoxContainer
var _file_dialog: FileDialog


func _ready() -> void:
	_manager = get_node_or_null("/root/GCSCityMedia")
	if _manager == null:
		push_error("GCS city media admin cannot find its manager.")
		return
	_build_ui()
	_manager.campaigns_changed.connect(_refresh_campaigns)
	_manager.announcement_changed.connect(_refresh_announcement)
	_manager.feature_state_changed.connect(_refresh_feature_state)
	_refresh_announcement()
	_refresh_feature_state()
	_refresh_campaigns()


func _build_ui() -> void:
	_panel = PanelContainer.new()
	_panel.anchor_left = 0.5
	_panel.anchor_top = 0.5
	_panel.anchor_right = 0.5
	_panel.anchor_bottom = 0.5
	var viewport_size := get_viewport().get_visible_rect().size
	var panel_width := minf(780.0, viewport_size.x - 24.0)
	var panel_height := minf(660.0, viewport_size.y - 24.0)
	_panel.offset_left = -panel_width * 0.5
	_panel.offset_top = -panel_height * 0.5
	_panel.offset_right = panel_width * 0.5
	_panel.offset_bottom = panel_height * 0.5
	add_child(_panel)

	var outer := VBoxContainer.new()
	outer.add_theme_constant_override("separation", 8)
	_panel.add_child(outer)
	var heading := Label.new()
	heading.text = "GCS CITY MEDIA — LOCAL DEVICE ADMIN"
	heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	outer.add_child(heading)
	var notice := Label.new()
	notice.text = "Development-only controls. No remote authentication, ad server, or payment integration is configured."
	notice.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	outer.add_child(notice)

	var state_row := HBoxContainer.new()
	_feature_state = Label.new()
	_feature_state.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	state_row.add_child(_feature_state)
	var advance_button := Button.new()
	advance_button.text = "Advance Release State"
	advance_button.pressed.connect(_advance_feature_state)
	state_row.add_child(advance_button)
	outer.add_child(state_row)

	var announcement_heading := Label.new()
	announcement_heading.text = "Central GCS announcement (shared by registered city screens)"
	outer.add_child(announcement_heading)
	_announcement_title = LineEdit.new()
	_announcement_title.placeholder_text = "Announcement title"
	outer.add_child(_announcement_title)
	_announcement_body = TextEdit.new()
	_announcement_body.custom_minimum_size = Vector2(0, 60)
	_announcement_body.placeholder_text = "Announcement body"
	outer.add_child(_announcement_body)
	var save_announcement := Button.new()
	save_announcement.text = "Save Announcement Locally"
	save_announcement.pressed.connect(_save_announcement)
	outer.add_child(save_announcement)

	var campaign_heading := Label.new()
	campaign_heading.text = "Create campaign — new campaigns start PENDING"
	outer.add_child(campaign_heading)
	_campaign_name = _new_line_edit("Campaign name")
	outer.add_child(_campaign_name)
	_screen_select = OptionButton.new()
	for screen_id in _manager.call("get_screen_ids"):
		_screen_select.add_item(str(screen_id))
	outer.add_child(_screen_select)
	var media_row := HBoxContainer.new()
	_media_path = _new_line_edit("Selected image or .ogv video path")
	_media_path.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	media_row.add_child(_media_path)
	var browse := Button.new()
	browse.text = "Browse"
	browse.pressed.connect(_open_file_picker)
	media_row.add_child(browse)
	outer.add_child(media_row)
	_delay_minutes = _new_line_edit("Start delay minutes (0)")
	_duration_hours = _new_line_edit("Duration hours (24)")
	_rate = _new_line_edit("Simulated rate per 1000 local renders (0)")
	_delay_minutes.text = "0"
	_duration_hours.text = "24"
	_rate.text = "0"
	outer.add_child(_delay_minutes)
	outer.add_child(_duration_hours)
	outer.add_child(_rate)
	var submit := Button.new()
	submit.text = "Submit Campaign for Review"
	submit.pressed.connect(_submit_campaign)
	outer.add_child(submit)

	var campaigns_heading := Label.new()
	campaigns_heading.text = "Campaigns and local render-log estimates"
	outer.add_child(campaigns_heading)
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	outer.add_child(scroll)
	_campaign_rows = VBoxContainer.new()
	_campaign_rows.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(_campaign_rows)

	_status = Label.new()
	_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	outer.add_child(_status)
	var close_button := Button.new()
	close_button.text = "CLOSE"
	close_button.pressed.connect(func() -> void: visible = false)
	outer.add_child(close_button)

	_file_dialog = FileDialog.new()
	_file_dialog.file_mode = FileDialog.FILE_MODE_OPEN_FILE
	_file_dialog.access = FileDialog.ACCESS_FILESYSTEM
	_file_dialog.filters = PackedStringArray(
		[
			"*.png ; PNG image",
			"*.jpg,*.jpeg ; JPEG image",
			"*.webp ; WebP image",
			"*.ogv ; OGV video"
		]
	)
	_file_dialog.file_selected.connect(_copy_selected_media)
	add_child(_file_dialog)


func _new_line_edit(placeholder: String) -> LineEdit:
	var field := LineEdit.new()
	field.placeholder_text = placeholder
	return field


func _refresh_announcement() -> void:
	_announcement_title.text = str(_manager.get("announcement_title"))
	_announcement_body.text = str(_manager.get("announcement_body"))


func _refresh_feature_state(_state: String = "") -> void:
	_feature_state.text = "Feature release state: " + str(_manager.get("feature_state"))


func _advance_feature_state() -> void:
	if not bool(_manager.call("advance_feature_state")):
		_status.text = "Release state is already RELEASED; it is never advanced automatically."


func _save_announcement() -> void:
	var saved: bool = bool(
		_manager.call("set_announcement", _announcement_title.text, _announcement_body.text)
	)
	_status.text = (
		"Announcement saved on this device." if saved else "Both announcement fields are required."
	)


func _open_file_picker() -> void:
	_file_dialog.popup_centered_ratio(0.72)


func _copy_selected_media(source_path: String) -> void:
	var source := FileAccess.open(source_path, FileAccess.READ)
	if source == null:
		_status.text = "Could not read the selected media file."
		return
	var file_size := source.get_length()
	var extension := source_path.get_extension().to_lower()
	if not ["png", "jpg", "jpeg", "webp", "ogv"].has(extension):
		_status.text = "Only PNG, JPG, WebP, and OGV are accepted."
		return
	var size_limit := 12 * 1024 * 1024 if extension != "ogv" else 50 * 1024 * 1024
	if file_size <= 0 or file_size > size_limit:
		_status.text = "Images are limited to 12 MB; OGV video is limited to 50 MB."
		return
	var directory_error := DirAccess.make_dir_recursive_absolute(
		ProjectSettings.globalize_path("user://gcs_city_media")
	)
	if directory_error != OK:
		_status.text = "Could not create local campaign storage."
		return
	var destination := (
		"user://gcs_city_media/upload_%d.%s"
		% [
			Time.get_ticks_usec(),
			extension,
		]
	)
	var output := FileAccess.open(destination, FileAccess.WRITE)
	if output == null:
		_status.text = "Could not copy the selected media into local campaign storage."
		return
	output.store_buffer(source.get_buffer(file_size))
	_media_path.text = destination
	_status.text = "Media copied locally. It still requires explicit approval before playback."


func _submit_campaign() -> void:
	if _screen_select.item_count == 0:
		_status.text = "No city media screen is available."
		return
	var result: Dictionary = _manager.call(
		"create_campaign",
		_campaign_name.text,
		_screen_select.get_item_text(_screen_select.selected),
		_media_path.text.strip_edges(),
		_delay_minutes.text.to_float(),
		_duration_hours.text.to_float(),
		_rate.text.to_float()
	)
	_status.text = str(result.get("message", "Campaign could not be saved."))


func _refresh_campaigns() -> void:
	for child in _campaign_rows.get_children():
		_campaign_rows.remove_child(child)
		child.queue_free()
	for campaign in _manager.call("get_campaigns"):
		var row := HBoxContainer.new()
		var campaign_id := str(campaign.get("campaign_id", ""))
		var play_count := int(_manager.call("get_campaign_play_count", campaign_id))
		var estimated_value := float(_manager.call("get_estimated_value", campaign_id))
		var summary := Label.new()
		summary.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		summary.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		summary.text = (
			"%s · %s · %s · local renders %d · estimated value $%.4f (SIMULATED)"
			% [
				str(campaign.get("name", "Campaign")),
				str(campaign.get("screen_id", "")),
				str(campaign.get("status", "")),
				play_count,
				estimated_value,
			]
		)
		row.add_child(summary)
		if str(campaign.get("status", "")) == "PENDING":
			var approve := Button.new()
			approve.text = "Approve"
			approve.pressed.connect(_approve_campaign.bind(campaign_id))
			row.add_child(approve)
			var reject := Button.new()
			reject.text = "Reject"
			reject.pressed.connect(_reject_campaign.bind(campaign_id))
			row.add_child(reject)
		_campaign_rows.add_child(row)


func _approve_campaign(campaign_id: String) -> void:
	var approved: bool = bool(_manager.call("approve_campaign", campaign_id))
	_status.text = (
		"Campaign approved locally."
		if approved
		else "Campaign approval failed; media may be invalid."
	)


func _reject_campaign(campaign_id: String) -> void:
	_status.text = (
		"Campaign rejected."
		if bool(_manager.call("reject_campaign", campaign_id))
		else "Campaign could not be rejected."
	)
