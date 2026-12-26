# GCS Offline NPC AI — Android plugin scaffold

This is the native Android plugin source scaffold for the Godot 4.3 project.

## Current state

- Godot Android Plugin v2 module structure is present.
- Plugin singleton name: `GCSOfflineAI`.
- Godot-callable methods: `startListening(characterId)`, `stopListening()`, `speakText(characterId, text)`.
- Signals: `listeningStarted`, `listeningStopped`, `transcriptReady`, `npcReplyReady`, `aiError`.
- Android microphone permission is declared.

## Not implemented yet

The current Kotlin methods intentionally emit an explanatory error. They do not yet capture audio, transcribe Hindi, run a local LLM, or synthesize speech. No model weights or AAR binary are committed. The Godot bridge now also includes bounded per-NPC conversation context (four recent turns, with utterance-length limits) so a future local LLM can receive a compact, character-specific context. This context manager is not an inference engine.

## Next implementation stages

1. Implement and verify runtime microphone permission request and audio capture.
2. Integrate a compatible offline Hindi ASR model.
3. Integrate a small ARM64 local LLM runtime with strict memory limits.
4. Add offline Hindi TTS and NPC-specific voice profiles.
5. Build the AAR with Android Gradle tooling and package it through Godot's Android export plugin.
6. Test on the target 4 GB RAM Android device; keep only one NPC AI session active.

The project must not claim offline AI is operational until the AAR is built, model assets are bundled, and on-device tests pass.


## One-click build

The repository workflow `.github/workflows/build-offline-npc-ai.yml` is configured to build the Android AAR on GitHub Actions when this folder changes, and can also be started manually from the Actions tab. The build artifact is a plugin scaffold only; it is not a complete AI runtime until ASR, LLM and TTS implementations and their compatible model assets are added and tested.
