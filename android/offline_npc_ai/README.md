# GCS Offline NPC Voice System

Godot 4.3 Android plugin source for the GCS NPC voice pipeline.

## Implemented in source

- Android microphone permission request and user-started mono PCM16 capture at 16 kHz (maximum 8 seconds).
- sherpa-onnx Whisper ASR integration using local encoder, decoder and tokens files.
- Sequential first-run download of the INT8 Hinglish ASR files into Godot's app-private `user://models/gcs_hinglish_swift/` directory.
- Download-size sanity checks and progress signals.
- Godot NPC profiles, bounded four-turn conversation history, prompt construction and transcript hand-off.
- Android TextToSpeech integration that selects only an installed Hindi voice marked as not requiring a network connection. NPC reply delivery requests speech playback; pitch is varied slightly by NPC profile.

## Important limitations

- The local language-model inference engine is **not integrated yet**. `npc_prompt_ready` is the hand-off point; it currently does not generate a reply by itself.
- Offline Hindi speech depends on the device having an offline Hindi voice installed in Android's Text-to-Speech engine. The plugin reports an error if none is available.
- The Android plugin AAR has passed a GitHub Actions build for the sherpa-onnx ASR implementation. The newer TTS change is awaiting its own build verification.
- Microphone, ASR, offline voice availability, memory use and latency have not yet been tested on the target 4 GB Android phone. Do not describe the in-game voice system as fully operational until that final device test passes.

## Model files

The ASR model weights are downloaded at first setup and are not stored in GitHub. The current model set is the INT8 Hinglish Swift encoder, decoder and tokens file. A network connection is needed only for this initial download; ASR inference itself is local.

## Build

The workflow `.github/workflows/build-offline-npc-ai.yml` builds the Android AAR when files under `android/offline_npc_ai/` change. The resulting AAR is a native plugin build artifact, not a complete game APK.

## Remaining work

1. Integrate a compact ARM64 local LLM and a suitable quantized Hindi-capable GGUF model.
2. Connect transcript -> local LLM -> NPC reply -> TTS as one asynchronous conversation path.
3. Package the Godot Android plugin artifacts and verify the export integration.
4. Perform one consolidated test on the target Android device, including offline mode, memory, heat, battery and latency.
