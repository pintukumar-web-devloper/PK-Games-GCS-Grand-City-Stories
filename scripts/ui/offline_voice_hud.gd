extends Control
## Lightweight NPC voice panel. It only talks to nearby civilian crowd models.

var player: Node3D
var _panel: PanelContainer
var _status: Label
var _progress: ProgressBar
var _action_button: Button
var _conversation_active := false
var _download_active := false

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_build_panel()
	_connect_voice_signals()

func _build_panel() -> void:
	_panel = PanelContainer.new()
	_panel.name = "OfflineNPCVoicePanel"
	_panel.position = Vector2(18.0, 18.0)
	_panel.custom_minimum_size = Vector2(330.0, 156.0)
	_panel.add_theme_stylebox_override("panel", _panel_style())
	add_child(_panel)

	var stack := VBoxContainer.new()
	stack.add_theme_constant_override("separation", 7)
	_panel.add_child(stack)

	var heading := Label.new()
	heading.text = "ANGEL VALLEY • NPC VOICE"
	heading.add_theme_font_size_override("font_size", 17)
	heading.add_theme_color_override("font_color", Color(1.0, 0.86, 0.60))
	stack.add_child(heading)

	_status = Label.new()
	_status.text = "Offline Hindi voice setup आवश्यक है।"
	_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_status.custom_minimum_size = Vector2(300.0, 38.0)
	_status.add_theme_font_size_override("font_size", 14)
	stack.add_child(_status)

	_progress = ProgressBar.new()
	_progress.custom_minimum_size = Vector2(300.0, 12.0)
	_progress.max_value = 100.0
	_progress.visible = false
	stack.add_child(_progress)

	_action_button = Button.new()
	_action_button.text = "SET UP OFFLINE VOICE"
	_action_button.custom_minimum_size = Vector2(300.0, 42.0)
	_action_button.pressed.connect(_on_action_pressed)
	stack.add_child(_action_button)

func _panel_style() -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.015, 0.035, 0.055, 0.90)
	style.border_color = Color(0.78, 0.58, 0.31, 0.92)
	style.set_border_width_all(2)
	style.set_corner_radius_all(10)
	style.content_margin_left = 12.0
	style.content_margin_right = 12.0
	style.content_margin_top = 10.0
	style.content_margin_bottom = 10.0
	return style

func _connect_voice_signals() -> void:
	OfflineNpcAI.ai_error.connect(_on_ai_error)
	OfflineNpcAI.player_transcript_ready.connect(_on_player_transcript)
	OfflineNpcAI.npc_reply_ready.connect(_on_npc_reply)
	OfflineNpcAI.listening_started.connect(_on_listening_started)
	OfflineNpcAI.listening_stopped.connect(_on_listening_stopped)
	OfflineNpcAI.npc_speech_started.connect(_on_speech_started)
	OfflineNpcAI.npc_speech_finished.connect(_on_speech_finished)
	OfflineNpcAI.model_download_started.connect(_on_download_started)
	OfflineNpcAI.model_download_progress.connect(_on_download_progress)
	OfflineNpcAI.models_ready.connect(_on_models_ready)
	OfflineNpcAI.model_download_failed.connect(_on_download_failed)

func _on_action_pressed() -> void:
	if _download_active:
		return
	if _conversation_active:
		OfflineNpcAI.stop_voice_conversation()
		_conversation_active = false
		_status.text = "बातचीत बंद हो गई।"
		_action_button.text = "TALK TO NEARBY NPC"
		return

	if not OfflineModelManager.is_model_downloaded():
		_status.text = "पहली बार के लिए लगभग 650 MB मॉडल डाउनलोड होंगे।"
		_progress.visible = true
		_progress.value = 0.0
		_action_button.disabled = true
		_download_active = OfflineNpcAI.prepare_offline_voice()
		if not _download_active:
			_action_button.disabled = false
			_progress.visible = false
			_status.text = "डाउनलोड शुरू नहीं हो सका। इंटरनेट और स्टोरेज जाँचें।"
		return

	_start_nearby_conversation()

func _start_nearby_conversation() -> void:
	if not is_instance_valid(player):
		_status.text = "Player reference उपलब्ध नहीं है।"
		return
	var nearest := _find_nearest_citizen()
	if nearest == null:
		_status.text = "बात करने के लिए किसी नागरिक के 3.5 मीटर पास जाएँ।"
		return
	if OfflineNpcAI.start_voice_conversation("citizen"):
		_conversation_active = true
		_status.text = "नागरिक से बात करें। माइक सक्रिय है।"
		_action_button.text = "STOP CONVERSATION"

func _find_nearest_citizen() -> Node3D:
	var scene := get_tree().current_scene
	if scene == null or not is_instance_valid(player):
		return null
	var pending: Array[Node] = [scene]
	var nearest: Node3D = null
	var nearest_distance := 3.5
	while not pending.is_empty():
		var node: Node = pending.pop_back()
		if node is Node3D and (str(node.name).begins_with("City_Citizen_") or str(node.name).begins_with("Tourist_")):
			var candidate := node as Node3D
			var distance := player.global_position.distance_to(candidate.global_position)
			if distance <= nearest_distance:
				nearest_distance = distance
				nearest = candidate
		for child in node.get_children():
			pending.append(child)
	return nearest

func _on_download_started(file_name: String) -> void:
	_status.text = "डाउनलोड हो रहा है: " + file_name

func _on_download_progress(file_name: String, downloaded_bytes: int, total_bytes: int) -> void:
	if total_bytes > 0:
		_progress.value = float(downloaded_bytes) * 100.0 / float(total_bytes)
		_status.text = "%s • %.1f / %.1f MB" % [
			file_name,
			float(downloaded_bytes) / 1048576.0,
			float(total_bytes) / 1048576.0
		]
	else:
		_status.text = "%s • %.1f MB डाउनलोड" % [file_name, float(downloaded_bytes) / 1048576.0]

func _on_models_ready(_model_directory: String) -> void:
	_download_active = false
	_action_button.disabled = false
	_action_button.text = "TALK TO NEARBY NPC"
	_progress.value = 100.0
	_status.text = "Offline voice तैयार है। किसी नागरिक के पास जाकर बात करें।"

func _on_download_failed(file_name: String, reason: String) -> void:
	_download_active = false
	_action_button.disabled = false
	_action_button.text = "RETRY VOICE SETUP"
	_progress.visible = false
	_status.text = file_name + ": " + reason

func _on_listening_started() -> void:
	if _conversation_active:
		_status.text = "सुन रहा हूँ… बोलिए।"

func _on_listening_stopped() -> void:
	if _conversation_active:
		_status.text = "आपकी बात समझ रहा हूँ…"

func _on_player_transcript(text: String) -> void:
	if _conversation_active:
		_status.text = "आप: " + text

func _on_npc_reply(character_id: String, text: String) -> void:
	if _conversation_active and character_id == "citizen":
		_status.text = "नागरिक: " + text

func _on_speech_started(_character_id: String) -> void:
	if _conversation_active:
		_status.text = "नागरिक बोल रहा है…"

func _on_speech_finished(_character_id: String) -> void:
	if _conversation_active:
		_status.text = "अगली बात सुनने के लिए तैयार…"

func _on_ai_error(message: String) -> void:
	_status.text = message
