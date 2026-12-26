package com.pkgames.gcsofflineai

import android.Manifest
import android.content.pm.PackageManager
import android.media.AudioFormat
import android.media.AudioRecord
import android.media.MediaRecorder
import android.os.Build
import android.util.Base64
import com.k2fsa.sherpa.onnx.FeatureConfig
import com.k2fsa.sherpa.onnx.OfflineModelConfig
import com.k2fsa.sherpa.onnx.OfflineRecognizer
import com.k2fsa.sherpa.onnx.OfflineRecognizerConfig
import com.k2fsa.sherpa.onnx.OfflineWhisperModelConfig
import java.io.File
import java.nio.ByteBuffer
import java.nio.ByteOrder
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
 * This class captures a short, user-initiated mono PCM16 clip and runs local
 * sherpa-onnx Whisper ASR. It does not upload audio or perform LLM inference/TTS.
 * Recognition runs on a worker thread; model files are kept in app-private storage.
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
    @Volatile private var modelEncoderPath: String = ""
    @Volatile private var modelDecoderPath: String = ""
    @Volatile private var modelTokensPath: String = ""
    @Volatile private var recognizer: OfflineRecognizer? = null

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

    /** Set absolute app-writable paths supplied by the Godot model manager. */
    @UsedByGodot
    fun setAsrModelPaths(encoderPath: String, decoderPath: String, tokensPath: String) {
        modelEncoderPath = encoderPath
        modelDecoderPath = decoderPath
        modelTokensPath = tokensPath
        try {
            recognizer?.release()
        } catch (_: Exception) { }
        recognizer = null
    }

    @UsedByGodot
    fun recognizeAudioBase64(audioBase64: String, sampleRate: Int) {
        if (sampleRate != SAMPLE_RATE) {
            emitError("ASR के लिए ऑडियो 16 kHz होना चाहिए।")
            return
        }
        thread(start = true, name = "GCSOfflineASR") {
            try {
                val encoder = File(modelEncoderPath)
                val decoder = File(modelDecoderPath)
                val tokens = File(modelTokensPath)
                if (!encoder.isFile || !decoder.isFile || !tokens.isFile) {
                    throw IllegalStateException("Hindi/Hinglish मॉडल फाइलें अभी डाउनलोड नहीं हुई हैं।")
                }
                val activeRecognizer = recognizer ?: run {
                    val whisper = OfflineWhisperModelConfig(
                        encoder = encoder.absolutePath,
                        decoder = decoder.absolutePath,
                        language = "hi",
                        task = "transcribe"
                    )
                    val modelConfig = OfflineModelConfig(
                        whisper = whisper,
                        tokens = tokens.absolutePath,
                        numThreads = 2,
                        provider = "cpu",
                        debug = false
                    )
                    val config = OfflineRecognizerConfig(
                        featConfig = FeatureConfig(sampleRate = SAMPLE_RATE, featureDim = 80),
                        modelConfig = modelConfig,
                        decodingMethod = "greedy_search"
                    )
                    OfflineRecognizer(config = config).also { recognizer = it }
                }

                val pcm = Base64.decode(audioBase64, Base64.DEFAULT)
                if (pcm.size < 2) throw IllegalArgumentException("रिकॉर्डिंग खाली है।")
                val shorts = ByteBuffer.wrap(pcm).order(ByteOrder.LITTLE_ENDIAN)
                val samples = FloatArray(pcm.size / 2) { shorts.short / 32768.0f }
                val stream = activeRecognizer.createStream()
                try {
                    stream.acceptWaveform(samples, sampleRate = SAMPLE_RATE)
                    activeRecognizer.decode(stream)
                    val transcript = activeRecognizer.getResult(stream).text.trim()
                    if (transcript.isEmpty()) {
                        emitError("आवाज़ से शब्द पहचान नहीं पाए। फिर से बोलें।")
                    } else {
                        getActivity()?.runOnUiThread {
                            emitSignal(TRANSCRIPT_READY.name, transcript)
                        }
                    }
                } finally {
                    stream.release()
                }
            } catch (error: Exception) {
                emitError(error.message ?: "ऑफलाइन आवाज़ पहचानने में त्रुटि हुई।")
            }
        }
    }

    @UsedByGodot
    fun speakText(characterId: String, text: String) {
        emitError("Hindi TTS engine अभी जोड़ा नहीं गया है।")
    }

    private fun emitError(message: String) {
        getActivity()?.runOnUiThread { emitSignal(AI_ERROR.name, message) }
    }
}
