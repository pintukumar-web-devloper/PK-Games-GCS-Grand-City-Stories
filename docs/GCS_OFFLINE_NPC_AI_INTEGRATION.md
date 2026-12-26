# GCS Offline NPC AI — Android integration plan

## Goal
Player speaks Hindi in the game; an NPC-specific local language model generates a fresh reply; local TTS speaks it in that NPC's voice. No cloud API or network connection is required during gameplay.

## Repository facts
- The project is Godot 4.3 and targets Android/mobile.
- The current renderer is GL Compatibility.
- The project does not yet contain an Android AI AAR, native inference library, or model weights.
- `scripts/autoload/offline_npc_ai.gd` is only the Godot-side bridge contract. It does not generate speech or AI replies until the native plugin is built and installed.

## Plugin choice
- Do NOT use NVIDIA's NVIGI Godot extension for this Android target. Its published build requirements specify Windows 10/11 and an NVIDIA GPU; its packaged artifacts are Windows x64 DLLs.
- Use a custom Godot 4 Android Plugin v2 (Gradle AAR) as the integration boundary.
- Use sherpa-onnx Android ARM64 for offline speech recognition and text-to-speech where compatible Hindi models/voices are selected and tested.
- Use a separate Android-compatible local LLM runtime (for example, llama.cpp built for arm64) for NPC response generation. The exact quantized model must be chosen only after profiling the target phone's available RAM and storage.

## Native plugin contract
Plugin singleton name: `GCSOfflineAI`

Methods exposed to GDScript:
- `startListening(character_id: String)`
- `stopListening()`
- `speakText(character_id: String, text: String)`

Signals exposed to GDScript:
- `listeningStarted`
- `listeningStopped`
- `transcriptReady(text: String)`
- `npcReplyReady(character_id: String, text: String)`
- `npcAudioReady(character_id: String, audio_data: PackedByteArray)`
- `aiError(message: String)`

## Runtime pipeline
1. Capture microphone input with Android permission and VAD.
2. sherpa-onnx ASR transcribes Hindi speech locally.
3. Local LLM receives the transcript, current NPC profile, short conversation context, and game event context.
4. LLM returns a concise Hindi in-character reply. Fictional dialogue is allowed, but the NPC must not provide real-world actionable instructions for crimes or evading law enforcement.
5. sherpa-onnx TTS synthesizes the reply using that NPC's selected speaker/model voice.
6. Godot plays the generated PCM audio and updates the dialogue UI.

## Godot-side conversation flow (implemented in source)

`scripts/autoload/offline_npc_ai.gd` now includes:
- NPC conversation start/end tracking.
- Character-specific context packaging (Hindi locale, display name, personality and voice ID).
- A rolling history capped at four player/NPC turn pairs.
- Per-utterance length limiting to keep future model prompts bounded.

The Android plugin source now captures a user-started microphone clip and emits it to Godot as Base64 PCM16. The Godot bridge exposes `start_voice_conversation`, `submit_player_transcript`, `npc_prompt_ready`, `deliver_npc_reply`, and `stop_voice_conversation`. The `npc_prompt_ready` signal is intended for the local LLM adapter. This is still a staged pipeline: audio is not yet transcribed, no LLM inference runs, and no reply audio is synthesized.

## Performance safeguards
- Start with one nearby conversational NPC; do not run a separate model per NPC.
- Keep one LLM instance and switch character profiles/voice IDs.
- Use a small quantized model, short context, response token cap, and asynchronous inference.
- Load ASR/TTS/LLM only when needed; release or pause them when conversation ends.
- Profile memory, heat, battery, and latency on the actual Android device before enabling crowds of AI NPCs.

## Not completed yet
- The Android microphone capture source is implemented (runtime permission request, bounded 16 kHz PCM16 capture, Base64 clip signal); its AAR build and on-device behavior are not yet verified.
- The Godot-side voice-session and prompt hand-off API is implemented in source; it is not connected to an ASR or LLM engine yet.
- sherpa-onnx Android binaries and Hindi ASR/TTS model assets have not been bundled.
- The local LLM model has not been selected or bundled.
- Microphone permission, capture behavior, and Godot-to-native audio signal have not been runtime-tested.
- Audio endpoint detection/VAD, Hindi transcription, local response generation, Hindi speech playback, and dialogue UI integration remain outstanding.
- Therefore the in-game AI is NOT live yet. The current commit adds only the Godot bridge scaffold and integration specification.
