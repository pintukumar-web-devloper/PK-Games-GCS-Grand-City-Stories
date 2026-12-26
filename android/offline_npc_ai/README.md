# GCS Offline NPC AI — Android plugin scaffold

This is the native Android plugin source scaffold for the Godot 4.3 project.

## Current state

- Godot Android Plugin v2 module structure is present.
- Plugin singleton name: `GCSOfflineAI`.
- Godot-callable methods: `startListening(characterId)`, `stopListening()`, `speakText(characterId, text)`.
- Signals: `listeningStarted`, `listeningStopped`, `audioCaptured`, `transcriptReady`, `npcReplyReady`, `npcAudioReady`, `aiError`.
- Android microphone permission is declared.

## Not implemented yet

The Kotlin plugin now contains a user-initiated microphone capture path: it requests Android RECORD_AUDIO permission, captures mono 16 kHz PCM16 audio for up to 8 seconds, and emits the clip to Godot as Base64 with its NPC ID and sample rate. This is source implementation only; the Android build and device behavior still need verification. Hindi ASR, local LLM inference, and Hindi TTS are not implemented. No model weights or AAR binary are committed. The Godot bridge now includes a high-level voice conversation flow (`start_voice_conversation`, `submit_player_transcript`, `deliver_npc_reply`, `stop_voice_conversation`) and bounded per-NPC context (four recent turns). The `npc_prompt_ready` signal is the hand-off point for the local LLM. These are integration interfaces, not ASR/LLM/TTS engines.

## Next implementation stages

1. Build and verify the new runtime microphone permission and audio-capture path on Android.
2. Integrate sherpa-onnx Android and the Hindi INT8 ASR model plus its matching tokens file.
3. Integrate a small ARM64 local LLM runtime and a quantized model selected for the phone's available RAM.
4. Add sherpa-onnx offline Hindi TTS model, audio playback, and NPC-specific voice profiles.
5. Build the AAR with Android Gradle tooling and package it through Godot's Android export plugin.
6. Test on the target 4 GB RAM Android device; keep only one NPC AI session active.

The project must not claim offline AI is operational until the AAR is built, model assets are bundled, and on-device tests pass.


## One-click build

The repository workflow `.github/workflows/build-offline-npc-ai.yml` is configured to build the Android AAR on GitHub Actions when this folder changes, and can also be started manually from the Actions tab. The build artifact is a plugin scaffold only; it is not a complete AI runtime until ASR, LLM and TTS implementations and their compatible model assets are added and tested.

## On-device ASR model download scaffold

The Godot autoload `OfflineModelManager` is registered in `project.godot` and its source is `scripts/autoload/offline_model_manager.gd`. It downloads the three INT8 Hinglish Swift files sequentially from the model repository into `user://models/gcs_hinglish_swift/`; model weights are not committed to GitHub. This is a download scaffold only: it does not yet run speech recognition. The sherpa-onnx Android runtime, model configuration/metadata verification, and Godot-to-native ASR call still need implementation and testing. The download path and large-file behavior have not yet been tested on the target Android phone.

## Runtime dependency wiring added

The Android plugin Gradle module now declares the official sherpa-onnx Android artifact `com.github.k2-fsa.sherpa-onnx:sherpa-onnx:v1.13.5` from JitPack, and the plugin manifest declares INTERNET permission for first-run model downloads. This wires the dependency and permission only; no Kotlin recognizer instance has been created yet, and the ASR path is not operational until the downloaded Whisper files are passed to sherpa-onnx and verified on-device.
