# GCS Offline NPC Voice — Update 2 proposal

**Status: postponed. This feature is not included or enabled in the current game version.**

The source implementation is retained in this repository for possible use in GCS Update 2, but is disconnected from the current Godot project:
- No NPC voice HUD is loaded in the current world.
- The offline AI and model downloader are not registered as current-game autoloads.
- The Android export plugin is disabled in the current project.
- The current version does not download the voice/AI models.

## What the proposed feature would do

If the community votes to include it, a player could walk near a civilian NPC and speak through the phone microphone in Hindi/Hinglish. The game would transcribe the player's speech, generate a short NPC response with a local AI model, and speak the reply using an available offline Hindi Text-to-Speech voice. The conversation could continue turn by turn without cloud AI inference.

## Download size and offline behavior

The currently prototyped model set is approximately **650 MB** in total:
- Hinglish speech recognition model: approximately 161 MB.
- Local NPC response model: approximately 491 MB.

The first setup would require an internet connection to download the models. After the download, speech recognition and AI response generation are intended to run locally/offline. Hindi speech playback currently depends on an offline Hindi voice being installed in Android; a bundled standalone Hindi TTS model has not been completed.

## Update 2 community vote — planned

The in-game proposal presents two choices:
1. **YES** — include Offline NPC Voice in a future update.
2. **NO** — do not include it in a future update.

Voting is **not open in the current version**. When Update 2 voting is implemented, it must use a shared vote service so all players see the same total vote count and live YES/NO percentages. Percentages must be calculated from recorded votes, not invented or stored only on an individual phone. One vote per player/account should be enforced by the vote service.

## Engineering notes retained for Update 2

The Android/Godot prototype sources remain in the repository under the offline NPC AI source folders and scripts. They are not active in the current project. The Android build workflow is retained as development infrastructure only.

No Android device test has been completed. The feature must not be described as ready until a successful native build, a real device test, and the shared voting service are complete.