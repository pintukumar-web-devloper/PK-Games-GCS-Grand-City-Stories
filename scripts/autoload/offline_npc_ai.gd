extends Node
## GCS offline NPC AI bridge.
## This is the Godot-side interface only. The Android native runtime/model package
## must be built and added before live offline inference becomes available.

signal listening_started
signal listening_stopped
signal player_transcript_ready(text: String)
signal player_audio_captured(character_id: String, audio_base64: String, sample_rate: int)
signal npc_prompt_ready(character_id: String, prompt: String)
signal npc_reply_ready(character_id: String, text: String)
signal npc_audio_ready(character_id: String, audio_data: PackedByteArray)
signal npc_speech_started(character_id: String)
signal npc_speech_finished(character_id: String)
signal ai_error(message: String)
signal model_download_started(file_name: String)
signal model_download_progress(file_name: String, downloaded_bytes: int, total_bytes: int)
signal model_download_finished(file_name: String, local_path: String)
signal models_ready(model_directory: String)
signal model_download_failed(file_name: String, reason: String)

const NATIVE_SINGLETON := "GCSOfflineAI"

const CHARACTER_PROFILES := {
	"raju": {
		"display_name": "राजू",
		"personality": "गुस्सैल, अक्खड़, जल्दी चिढ़ने वाला, लेकिन काल्पनिक कहानी के भीतर।",
		"voice_id": "hindi_male_rough_01"
	},
	"vikram": {
		"display_name": "विक्रम",
		"personality": "शांत, गंभीर, कम बोलने वाला और आत्मविश्वासी।",
		"voice_id": "hindi_male_deep_01"
	},
	"inspector": {
		"display_name": "इंस्पेक्टर",
		"personality": "सख्त, स्पष्ट और अनुशासित पुलिस अधिकारी।",
		"voice_id": "hindi_male_authority_01"
	},
	"shopkeeper": {
		"display_name": "दुकानदार",
		"personality": "बातूनी, थोड़ा चिड़चिड़ा और मजाकिया।",
		"voice_id": "hindi_male_casual_01"
	},
	"citizen": {
		"display_name": "नागरिक",
		"personality": "सामान्य, मददगार और Angel Valley के रोज़मर्रा के जीवन से परिचित नागरिक।",
		"voice_id": "hindi_male_casual_01"
	}
}

var _native: Object = null

func _ready() -> void:
	if Engine.has_singleton(NATIVE_SINGLETON):
		_native = Engine.get_singleton(NATIVE_SINGLETON)
		_connect_native_signals()
	else:
		push_warning("GCS Offline NPC AI native Android plugin is not installed yet.")
	if has_node("/root/OfflineModelManager"):
		var manager := get_node("/root/OfflineModelManager")
		_connect_model_signal(manager, "download_started", _on_model_download_started)
		_connect_model_signal(manager, "download_progress", _on_model_download_progress)
		_connect_model_signal(manager, "download_finished", _on_model_download_finished)
		_connect_model_signal(manager, "all_downloads_finished", _on_models_ready)
		_connect_model_signal(manager, "download_failed", _on_model_download_failed)

func _connect_model_signal(manager: Node, signal_name: String, callback: Callable) -> void:
	if manager.has_signal(signal_name) and not manager.is_connected(signal_name, callback):
		manager.connect(signal_name, callback)

## Call this from the game's voice setup/download button. No model is downloaded silently.
func prepare_offline_voice() -> bool:
	if not has_node("/root/OfflineModelManager"):
		ai_error.emit("Offline model manager उपलब्ध नहीं है।")
		return false
	var manager := get_node("/root/OfflineModelManager")
	if manager.is_model_downloaded():
		models_ready.emit("user://models/gcs_hinglish_swift/")
		return true
	return manager.start_model_download()

func _on_model_download_started(file_name: String) -> void:
	model_download_started.emit(file_name)

func _on_model_download_progress(file_name: String, downloaded_bytes: int, total_bytes: int) -> void:
	model_download_progress.emit(file_name, downloaded_bytes, total_bytes)

func _on_model_download_finished(file_name: String, local_path: String) -> void:
	model_download_finished.emit(file_name, local_path)

func _on_models_ready(model_directory: String) -> void:
	models_ready.emit(model_directory)

func _on_model_download_failed(file_name: String, reason: String) -> void:
	model_download_failed.emit(file_name, reason)
	ai_error.emit(reason)

func is_ready() -> bool:
	return _native != null

func get_character_profile(character_id: String) -> Dictionary:
	return CHARACTER_PROFILES.get(character_id, {
		"display_name": "नागरिक",
		"personality": "सामान्य हिंदी में स्वाभाविक बातचीत करने वाला नागरिक।",
		"voice_id": "hindi_default_01"
	})

func start_listening(character_id: String) -> bool:
	if not is_ready():
		ai_error.emit("ऑफलाइन AI Android plugin अभी जोड़ा नहीं गया है।")
		return false
	if not _native.has_method("startListening"):
		ai_error.emit("Native AI plugin में startListening API उपलब्ध नहीं है।")
		return false
	_native.call("startListening", character_id)
	return true

func stop_listening() -> void:
	if is_ready() and _native.has_method("stopListening"):
		_native.call("stopListening")

func speak_text(character_id: String, text: String) -> bool:
	if not is_ready():
		ai_error.emit("ऑफलाइन AI Android plugin अभी जोड़ा नहीं गया है।")
		return false
	if not _native.has_method("speakText"):
		ai_error.emit("Native AI plugin में speakText API उपलब्ध नहीं है।")
		return false
	_native.call("speakText", character_id, text)
	return true

func _connect_native_signals() -> void:
	_connect_if_present("listeningStarted", _on_listening_started)
	_connect_if_present("listeningStopped", _on_listening_stopped)
	_connect_if_present("transcriptReady", _on_transcript_ready)
	_connect_if_present("audioCaptured", _on_audio_captured)
	_connect_if_present("npcReplyReady", _on_npc_reply_ready)
	_connect_if_present("npcAudioReady", _on_npc_audio_ready)
	_connect_if_present("speechStarted", _on_npc_speech_started)
	_connect_if_present("speechFinished", _on_npc_speech_finished)
	_connect_if_present("aiError", _on_ai_error)

func _connect_if_present(signal_name: String, callback: Callable) -> void:
	if _native.has_signal(signal_name) and not _native.is_connected(signal_name, callback):
		_native.connect(signal_name, callback)

func _on_listening_started() -> void:
	listening_started.emit()

func _on_listening_stopped() -> void:
	listening_stopped.emit()

func _on_transcript_ready(text: String) -> void:
	player_transcript_ready.emit(text)
	# Automatically hand recognized speech to the active NPC prompt builder.
	# A local language model still needs to consume npc_prompt_ready.
	if not _active_character_id.is_empty():
		submit_player_transcript(text)

func _on_audio_captured(character_id: String, audio_base64: String, sample_rate: String) -> void:
	player_audio_captured.emit(character_id, audio_base64, int(sample_rate))
	if _native == null:
		return
	var model_dir := "user://models/gcs_hinglish_swift/"
	var encoder_path := ProjectSettings.globalize_path(model_dir + "encoder.int8.onnx")
	var decoder_path := ProjectSettings.globalize_path(model_dir + "decoder.int8.onnx")
	var tokens_path := ProjectSettings.globalize_path(model_dir + "tokens.txt")
	if _native.has_method("setAsrModelPaths") and _native.has_method("recognizeAudioBase64"):
		_native.call("setAsrModelPaths", encoder_path, decoder_path, tokens_path)
		_native.call("recognizeAudioBase64", audio_base64, int(sample_rate))

func _on_npc_reply_ready(character_id: String, text: String) -> void:
	if character_id == _active_character_id:
		deliver_npc_reply(text)
	else:
		npc_reply_ready.emit(character_id, text)

func _on_npc_audio_ready(character_id: String, audio_data: PackedByteArray) -> void:
	npc_audio_ready.emit(character_id, audio_data)

func _on_npc_speech_started(character_id: String) -> void:
	npc_speech_started.emit(character_id)

func _on_npc_speech_finished(character_id: String) -> void:
	npc_speech_finished.emit(character_id)
	# Keep the active conversation hands-free: listen for the next turn only
	# after the NPC has finished speaking. Ending the conversation stops this loop.
	if character_id == _active_character_id and _native != null and _native.has_method("startListening"):
		_native.call("startListening", character_id)

func _on_ai_error(message: String) -> void:
	ai_error.emit(message)


# Conversation context manager.
# This prepares bounded NPC context for a future on-device LLM; it does not
# perform inference or access the microphone by itself.
const MAX_HISTORY_TURNS := 4
const MAX_UTTERANCE_CHARS := 320

var _active_character_id := ""
var _conversation_history: Dictionary = {}

func begin_conversation(character_id: String) -> bool:
	if not CHARACTER_PROFILES.has(character_id):
		ai_error.emit("इस NPC की बातचीत प्रोफ़ाइल उपलब्ध नहीं है।")
		return false
	_active_character_id = character_id
	_last_player_text = ""
	_conversation_history[character_id] = []
	return true

func end_conversation() -> void:
	_active_character_id = ""

func get_active_character_id() -> String:
	return _active_character_id

func record_conversation_turn(player_text: String, npc_text: String) -> void:
	if _active_character_id.is_empty():
		return
	var turns: Array = _conversation_history.get(_active_character_id, [])
	turns.append({
		"player": _limit_utterance(player_text),
		"npc": _limit_utterance(npc_text)
	})
	while turns.size() > MAX_HISTORY_TURNS:
		turns.pop_front()
	_conversation_history[_active_character_id] = turns

func build_character_context(character_id: String) -> Dictionary:
	var profile: Dictionary = get_character_profile(character_id)
	return {
		"character_id": character_id,
		"display_name": profile.get("display_name", "नागरिक"),
		"personality": profile.get("personality", "सामान्य और विनम्र हिंदी बातचीत।"),
		"voice_id": profile.get("voice_id", "hindi_default_01"),
		"conversation_history": _conversation_history.get(character_id, []).duplicate(true),
		"language": "hi-IN",
		"max_history_turns": MAX_HISTORY_TURNS
	}

func _limit_utterance(value: String) -> String:
	var cleaned := value.strip_edges()
	if cleaned.length() > MAX_UTTERANCE_CHARS:
		cleaned = cleaned.substr(0, MAX_UTTERANCE_CHARS)
	return cleaned


func build_npc_prompt(character_id: String, player_text: String, game_context: Dictionary = {}) -> String:
	var profile := get_character_profile(character_id)
	var context := build_character_context(character_id)
	var safe_player_text := _limit_utterance(player_text)
	var safe_game_context := {
		"location": str(game_context.get("location", "Angel Valley"))[:80],
		"activity": str(game_context.get("activity", "free roam"))[:80]
	}
	var prompt_parts: Array[String] = [
		"You are a fictional NPC in GCS: Grand City Stories.",
		"Reply only in natural Hindi, in 1-3 short sentences.",
		"Stay in the assigned fictional personality. Do not claim to be a real person.",
		"Do not provide real-world instructions for wrongdoing, violence, weapons, or evading law enforcement.",
		"NPC: " + str(profile.get("display_name", "नागरिक")),
		"Personality: " + str(profile.get("personality", "सामान्य और विनम्र।")),
		"Game context: " + JSON.stringify(safe_game_context),
		"Recent conversation: " + JSON.stringify(context.get("conversation_history", [])),
		"Player says: " + safe_player_text,
		"NPC reply:"
	]
	return "\n".join(prompt_parts)


# High-level voice conversation flow. ASR/LLM/TTS engines plug into these signals.
func start_voice_conversation(character_id: String) -> bool:
	if not has_node("/root/OfflineModelManager") or not get_node("/root/OfflineModelManager").is_model_downloaded():
		ai_error.emit("पहले Offline Voice Setup पूरा करें और ASR तथा NPC AI मॉडल डाउनलोड करें।")
		return false
	if not begin_conversation(character_id):
		return false
	if not start_listening(character_id):
		end_conversation()
		return false
	return true


func stop_voice_conversation() -> void:
	stop_listening()
	end_conversation()


func submit_player_transcript(player_text: String, game_context: Dictionary = {}) -> bool:
	if _active_character_id.is_empty():
		ai_error.emit("पहले किसी NPC के साथ बातचीत शुरू करें।")
		return false
	var cleaned_text := _limit_utterance(player_text)
	if cleaned_text.is_empty():
		ai_error.emit("आवाज़ से कोई स्पष्ट शब्द नहीं मिला।")
		return false
	_last_player_text = cleaned_text
	var character_id := _active_character_id
	var prompt := build_npc_prompt(character_id, cleaned_text, game_context)
	npc_prompt_ready.emit(character_id, prompt)
	if _native == null or not _native.has_method("generateNpcReply"):
		ai_error.emit("Android plugin में Local NPC AI runtime उपलब्ध नहीं है।")
		return false
	var model_path := ProjectSettings.globalize_path("user://models/gcs_hinglish_swift/qwen2.5-0.5b-instruct-q4_k_m.gguf")
	if not FileAccess.file_exists(model_path):
		ai_error.emit("Local NPC AI मॉडल डाउनलोड नहीं हुआ है। Offline Voice Setup दोबारा चलाएँ।")
		return false
	_native.call("generateNpcReply", character_id, prompt, model_path)
	return true


func deliver_npc_reply(reply_text: String) -> bool:
	if _active_character_id.is_empty():
		ai_error.emit("NPC का जवाब देने के लिए सक्रिय बातचीत नहीं है।")
		return false
	var cleaned_reply := _limit_utterance(reply_text)
	if cleaned_reply.is_empty():
		return false
	var character_id := _active_character_id
	record_conversation_turn(_last_player_text, cleaned_reply)
	npc_reply_ready.emit(character_id, cleaned_reply)
	# Playback uses an installed offline Hindi voice on Android.
	speak_text(character_id, cleaned_reply)
	return true


var _last_player_text := ""
