package com.pkgames.gcsofflineai

import android.Manifest
import android.content.pm.PackageManager
import android.media.AudioFormat
import android.media.AudioRecord
import android.media.MediaRecorder
import android.os.Build
import android.util.Base64
import org.godotengine.godot.Godot
import org.godotengine.godot.plugin.GodotPlugin
import org.godotengine.godot.plugin.SignalInfo
import org.godotengine.godot.plugin.UsedByGodot
import java.io.ByteArrayOutputStream
import java.util.concurrent.atomic.AtomicBoolean
import kotlin.concurrent.thread

/**
 * GCS Android microphone capture bridge.
 *
 * This class captures a short, user-initiated mono PCM16 clip. It does not
 * upload audio or perform speech recognition, LLM inference, or TTS.
 */
class GCSOfflineAIPlugin(godot: Godot) : GodotPlugin(godot) {

    companion object {
        private const val AUDIO_PERMISSION_REQUEST = 7314
        private const val SAMPLE_RATE = 16000
        private const val MAX_CAPTURE_SECONDS = 8
        private const val CHANNEL_CONFIG = AudioFormat.CHANNEL_IN_MONO
        private const val AUDIO_ENCODING = AudioFormat.ENCODING_PCM_16BIT

        private val LISTENING_STARTED = SignalInfo("listeningStarted")
        private val LISTENING_STOPPED = SignalInfo("listeningStopped")
        private val TRANSCRIPT_READY = SignalInfo("transcriptReady", String::class.java)
        private val NPC_REPLY_READY = SignalInfo(
            "npcReplyReady", String::class.java, String::class.java
        )
        private val AUDIO_CAPTURED = SignalInfo(
            "audioCaptured", String::class.java, String::class.java, String::class.java
        )
        private val AI_ERROR = SignalInfo("aiError", String::class.java)
    }

    private val captureActive = AtomicBoolean(false)
    @Volatile private var pendingCharacterId: String = ""
    @Volatile private var recorder: AudioRecord? = null
    @Volatile private var captureThread: Thread? = null

    override fun getPluginName(): String = "GCSOfflineAI"

    override fun getPluginSignals(): Set<SignalInfo> = setOf(
        LISTENING_STARTED,
        LISTENING_STOPPED,
        TRANSCRIPT_READY,
        NPC_REPLY_READY,
        AUDIO_CAPTURED,
        AI_ERROR
    )

    @UsedByGodot
    fun startListening(characterId: String) {
        if (captureActive.get()) {
            emitError("माइक्रोफोन पहले से सक्रिय है।")
            return
        }
        pendingCharacterId = characterId
        val activity = getActivity()
        if (activity == null) {
            emitError("Android Activity उपलब्ध नहीं है।")
            return
        }
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M &&
            activity.checkSelfPermission(Manifest.permission.RECORD_AUDIO) != PackageManager.PERMISSION_GRANTED
        ) {
            activity.runOnUiThread {
                activity.requestPermissions(
                    arrayOf(Manifest.permission.RECORD_AUDIO),
                    AUDIO_PERMISSION_REQUEST
                )
            }
            return
        }
        beginCapture()
    }

    override fun onMainRequestPermissionsResult(
        requestCode: Int,
        permissions: Array<out String>?,
        grantResults: IntArray?
    ) {
        super.onMainRequestPermissionsResult(requestCode, permissions, grantResults)
        if (requestCode != AUDIO_PERMISSION_REQUEST) return
        val granted = grantResults?.isNotEmpty() == true &&
            grantResults[0] == PackageManager.PERMISSION_GRANTED
        if (granted) {
            beginCapture()
        } else {
            emitError("माइक्रोफोन अनुमति नहीं मिली। Android Settings में अनुमति देकर फिर प्रयास करें।")
        }
    }

    private fun beginCapture() {
        if (!captureActive.compareAndSet(false, true)) return
        captureThread = thread(start = true, name = "GCSMicCapture") {
            capturePcmClip()
        }
    }

    private fun capturePcmClip() {
        var audioRecord: AudioRecord? = null
        try {
            val minBuffer = AudioRecord.getMinBufferSize(
                SAMPLE_RATE, CHANNEL_CONFIG, AUDIO_ENCODING
            )
            if (minBuffer <= 0) {
                throw IllegalStateException("इस डिवाइस पर 16 kHz microphone format उपलब्ध नहीं है।")
            }
            audioRecord = AudioRecord(
                MediaRecorder.AudioSource.MIC,
                SAMPLE_RATE,
                CHANNEL_CONFIG,
                AUDIO_ENCODING,
                maxOf(minBuffer, SAMPLE_RATE * 2)
            )
            if (audioRecord.state != AudioRecord.STATE_INITIALIZED) {
                throw IllegalStateException("माइक्रोफोन रिकॉर्डर शुरू नहीं हो सका।")
            }
            recorder = audioRecord
            audioRecord.startRecording()
            getActivity()?.runOnUiThread { emitSignal(LISTENING_STARTED.name) }

            val output = ByteArrayOutputStream()
            val buffer = ByteArray(4096)
            val maxBytes = SAMPLE_RATE * 2 * MAX_CAPTURE_SECONDS
            while (captureActive.get() && output.size() < maxBytes) {
                val read = audioRecord.read(buffer, 0, buffer.size)
                if (read > 0) {
                    val allowed = minOf(read, maxBytes - output.size())
                    output.write(buffer, 0, allowed)
                } else if (read < 0) {
                    throw IllegalStateException("माइक्रोफोन से ऑडियो पढ़ने में त्रुटि हुई।")
                }
            }

            val captured = output.toByteArray()
            if (captured.isNotEmpty()) {
                val encoded = Base64.encodeToString(captured, Base64.NO_WRAP)
                getActivity()?.runOnUiThread {
                    emitSignal(
                        AUDIO_CAPTURED.name,
                        pendingCharacterId,
                        encoded,
                        SAMPLE_RATE.toString()
                    )
                }
            } else {
                emitError("कोई ऑडियो रिकॉर्ड नहीं हुआ।")
            }
        } catch (error: SecurityException) {
            emitError("माइक्रोफोन अनुमति उपलब्ध नहीं है।")
        } catch (error: Exception) {
            emitError(error.message ?: "माइक्रोफोन कैप्चर में त्रुटि हुई।")
        } finally {
            try {
                if (audioRecord?.recordingState == AudioRecord.RECORDSTATE_RECORDING) {
                    audioRecord.stop()
                }
            } catch (_: Exception) { }
            audioRecord?.release()
            recorder = null
            captureActive.set(false)
            getActivity()?.runOnUiThread { emitSignal(LISTENING_STOPPED.name) }
        }
    }

    @UsedByGodot
    fun stopListening() {
        captureActive.set(false)
        try {
            recorder?.stop()
        } catch (_: Exception) { }
    }

    @UsedByGodot
    fun speakText(characterId: String, text: String) {
        emitError("Hindi TTS engine अभी जोड़ा नहीं गया है।")
    }

    private fun emitError(message: String) {
        getActivity()?.runOnUiThread { emitSignal(AI_ERROR.name, message) }
    }
}
