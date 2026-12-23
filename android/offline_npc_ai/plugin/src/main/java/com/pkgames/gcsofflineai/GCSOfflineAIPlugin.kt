package com.pkgames.gcsofflineai

import org.godotengine.godot.Godot
import org.godotengine.godot.plugin.GodotPlugin
import org.godotengine.godot.plugin.SignalInfo
import org.godotengine.godot.plugin.UsedByGodot

/**
 * Native Android bridge scaffold for GCS.
 * ASR, local LLM inference and TTS are deliberately not implemented yet.
 * The methods report this clearly instead of pretending that AI is running.
 */
class GCSOfflineAIPlugin(godot: Godot) : GodotPlugin(godot) {

    companion object {
        private val LISTENING_STARTED = SignalInfo("listeningStarted")
        private val LISTENING_STOPPED = SignalInfo("listeningStopped")
        private val TRANSCRIPT_READY = SignalInfo("transcriptReady", String::class.java)
        private val NPC_REPLY_READY = SignalInfo(
            "npcReplyReady", String::class.java, String::class.java
        )
        private val AI_ERROR = SignalInfo("aiError", String::class.java)
    }

    override fun getPluginName(): String = "GCSOfflineAI"

    override fun getPluginSignals(): Set<SignalInfo> = setOf(
        LISTENING_STARTED,
        LISTENING_STOPPED,
        TRANSCRIPT_READY,
        NPC_REPLY_READY,
        AI_ERROR
    )

    @UsedByGodot
    fun startListening(characterId: String) {
        emitSignal(
            AI_ERROR.name,
            "GCS Offline AI अभी तैयार नहीं है: हिंदी ASR मॉडल और microphone pipeline जोड़ना बाकी है।"
        )
    }

    @UsedByGodot
    fun stopListening() {
        emitSignal(LISTENING_STOPPED.name)
    }

    @UsedByGodot
    fun speakText(characterId: String, text: String) {
        emitSignal(
            AI_ERROR.name,
            "GCS Offline AI अभी तैयार नहीं है: local LLM और Hindi TTS engine जोड़ना बाकी है।"
        )
    }
}
