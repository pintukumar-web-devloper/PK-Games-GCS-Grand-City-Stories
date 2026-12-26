extends Node
class_name GCSDialogueAudioManager
## Shared dialogue playback, subtitle fallback and voice priority for Angel Valley.
## Audio files are optional until generated/licensed assets are committed.

signal dialogue_started(line_id: String, speaker: String, subtitle: String)
signal dialogue_finished(line_id: String)

@export_file("*.json") var manifest_path := "res://data/dialogue/gcs_dialogue_manifest.json"
@export_range(1.0, 12.0, 0.5) var subtitle_seconds := 4.5
@export var subtitles_enabled := true
@export var voice_enabled := true
@export_range(0.0, 1.0, 0.05) var voice_volume := 0.9

var _catalog: Dictionary = {}
var _player: AudioStreamPlayer
var _subtitle_layer: CanvasLayer
var _subtitle_panel: PanelContainer
var _subtitle_label: Label
var _subtitle_clock := 0.0
var _active_line_id := ""
var _missing_audio_warned: Dictionary = {}

func _ready() -> void:
	_load_manifest()
	_create_audio_player()
	_create_subtitle_ui()

func _process(delta: float) -> void:
	if _subtitle_clock > 0.0:
		_subtitle_clock -= delta
		if _subtitle_clock <= 0.0:
			_hide_subtitle()
			if not _active_line_id.is_empty():
				dialogue_finished.emit(_active_line_id)
			_active_line_id = ""

func _load_manifest() -> void:
	if not FileAccess.file_exists(manifest_path):
		push_warning("GCS Dialogue: manifest missing: " + manifest_path)
		return
	var file := FileAccess.open(manifest_path, FileAccess.READ)
	if file == null:
		push_warning("GCS Dialogue: could not open manifest.")
		return
	var parsed: Variant = JSON.parse_string(file.get_as_text())
	if parsed is Dictionary:
		_catalog = parsed.get("dialogues", {})
	else:
		push_warning("GCS Dialogue: manifest JSON is invalid.")

func _create_audio_player() -> void:
	_player = AudioStreamPlayer.new()
	_player.name = "GCSDialogueVoicePlayer"
	_player.bus = "Master"
	add_child(_player)

func _create_subtitle_ui() -> void:
	_subtitle_layer = CanvasLayer.new()
	_subtitle_layer.name = "GCSDialogueSubtitles"
	_subtitle_layer.layer = 30
	add_child(_subtitle_layer)
	_subtitle_panel = PanelContainer.new()
	_subtitle_panel.anchor_left = 0.08
	_subtitle_panel.anchor_right = 0.92
	_subtitle_panel.anchor_top = 0.80
	_subtitle_panel.anchor_bottom = 0.94
	_subtitle_panel.offset_left = 0.0
	_subtitle_panel.offset_right = 0.0
	_subtitle_panel.offset_top = 0.0
	_subtitle_panel.offset_bottom = 0.0
	_subtitle_layer.add_child(_subtitle_panel)
	_subtitle_label = Label.new()
	_subtitle_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_subtitle_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_subtitle_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_subtitle_label.add_theme_font_size_override("font_size", 25)
	_subtitle_label.add_theme_color_override("font_color", Color(1.0, 1.0, 1.0))
	_subtitle_panel.add_child(_subtitle_label)
	_hide_subtitle()

func play_dialogue(line_id: String, fallback_text: String = "", speaker_override: String = "") -> void:
	var entry: Dictionary = _catalog.get(line_id, {})
	var speaker := speaker_override if not speaker_override.is_empty() else str(entry.get("speaker", ""))
	var spoken_text := fallback_text if not fallback_text.is_empty() else str(entry.get("text", ""))
	if spoken_text.is_empty():
		push_warning("GCS Dialogue: unknown or empty line id: " + line_id)
		return
	_active_line_id = line_id
	if subtitles_enabled:
		_show_subtitle(speaker, spoken_text)
	if voice_enabled:
		var audio_path := str(entry.get("audio", ""))
		if not audio_path.is_empty() and ResourceLoader.exists(audio_path):
			var stream := load(audio_path) as AudioStream
			if stream != null:
				_player.stop()
				_player.stream = stream
				_player.volume_db = linear_to_db(maxf(voice_volume, 0.001))
				_player.play()
				_subtitle_clock = maxf(subtitle_seconds, stream.get_length() + 0.4)
				return
		if not _missing_audio_warned.has(line_id):
			_missing_audio_warned[line_id] = true
			push_warning("GCS Dialogue audio not installed yet: " + audio_path)
	_subtitle_clock = subtitle_seconds

func stop_dialogue() -> void:
	if _player != null:
		_player.stop()
	_subtitle_clock = 0.0
	_hide_subtitle()
	_active_line_id = ""

func set_voice_enabled(enabled: bool) -> void:
	voice_enabled = enabled
	if not enabled and _player != null:
		_player.stop()

func set_subtitles_enabled(enabled: bool) -> void:
	subtitles_enabled = enabled
	if not enabled:
		_hide_subtitle()

func _show_subtitle(speaker: String, spoken_text: String) -> void:
	if _subtitle_label == null:
		return
	_subtitle_label.text = (speaker + ": " if not speaker.is_empty() else "") + spoken_text
	_subtitle_panel.visible = true
	dialogue_started.emit(_active_line_id, speaker, spoken_text)

func _hide_subtitle() -> void:
	if _subtitle_panel != null:
		_subtitle_panel.visible = false
