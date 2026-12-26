# GCS Offline NPC Voice System

Godot 4.3 Android plugin source for the Angel Valley civilian NPC voice feature.

## Source implementation

- User-started Android microphone capture: mono PCM16 at 16 kHz, capped at 8 seconds per turn.
- Local sherpa-onnx Whisper ASR using the INT8 Hinglish Swift encoder, decoder and tokens files.
- Local NPC response generation using llama.cpp on ARM64 and the Qwen2.5-0.5B-Instruct Q4_K_M GGUF model.
- ASR and LLM are loaded sequentially: the ASR recognizer is released before local LLM inference to reduce peak memory on 4 GB phones.
- Hindi response playback through Android TextToSpeech, selecting only an installed Hindi voice marked as offline.
- Godot conversation profiles and four-turn context history.
- World HUD voice panel: first-run model setup, download progress, talk button for a nearby civilian, recognized-text/reply status, stop button, and automatic listening for the next turn after the NPC finishes speaking.
- Godot Android Plugin v2 export packaging files under `addons/GCSOfflineAI/`.

## First-run model downloads

The first setup downloads the ASR model files (about 161 MB total) and the Qwen GGUF model (about 491 MB). The total is approximately 650 MB. A connection is required for this first download; model inference is local afterward. Files are stored in app-private `user://models/gcs_hinglish_swift/` storage and are not committed to GitHub.

The downloader checks minimum file sizes and retries incomplete files. It downloads files one at a time.

## Hindi voice requirement

NPC speech uses Android's installed Text-to-Speech engine. The plugin selects a Hindi voice only when Android marks it as not requiring a network connection. If the phone has no offline Hindi voice installed, Android Settings must be used to install one; the game reports a clear error rather than silently using a cloud voice.

## Build and package

The workflow `.github/workflows/build-offline-npc-ai.yml`:
1. Builds the ARM64 Android AAR with the llama.cpp native runtime and sherpa-onnx.
2. Copies the AAR into the Godot v2 plugin package.
3. Uploads the `GCSOfflineAI-GodotAddon` artifact.

The artifact is the Android plugin package, not a complete game APK.

## Verification status and limits

- Earlier ASR-only and Android TTS plugin revisions passed the Android AAR build.
- The current llama.cpp-integrated AAR and Godot addon package must pass the latest GitHub Actions build before they are considered build-verified.
- No Android device test has been completed yet. Microphone permission, Hindi ASR quality, model load time, memory pressure, thermal behavior, battery use, offline Hindi voice availability and repeated conversation turns still require one consolidated test on the target phone.
- The 0.5B model is intentionally small for a 4 GB device; response quality and speed will be limited compared with larger models.
- Do not describe the feature as fully operational until the native build succeeds and the target Android device test passes.
