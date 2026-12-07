package app.cajui.voice

import android.annotation.SuppressLint
import android.content.Context
import android.media.AudioFormat
import android.media.AudioRecord
import android.media.MediaRecorder
import android.media.audiofx.AcousticEchoCanceler
import android.media.audiofx.AudioEffect
import android.media.audiofx.NoiseSuppressor
import android.os.Handler
import android.os.Looper
import android.os.SystemClock
import com.k2fsa.sherpa.onnx.SileroVadModelConfig
import com.k2fsa.sherpa.onnx.Vad
import com.k2fsa.sherpa.onnx.VadModelConfig

/**
 * Interromper a Juju falando por cima (BL-141, 07/12/2026).
 *
 * Enquanto ela fala, o microfone fica aberto no modo de chamada, que liga o
 * cancelamento de eco do aparelho: a voz dela sai do alto-falante e quase
 * não volta. O que volta passa pelo detector de voz Silero (no aparelho,
 * sem internet, nada gravado), e só fala seguida conta ([VoiceRun]). Aí o
 * microfone fecha primeiro — o reconhecedor do Google vai precisar dele — e
 * [onVoice] avisa.
 *
 * Aparelho sem cancelamento de eco não liga a escuta: ali a voz dela se
 * interromperia sozinha.
 */
class BargeIn(private val context: Context, private val onVoice: () -> Unit) {

    private val main = Handler(Looper.getMainLooper())

    @Volatile
    private var running = false
    private var worker: Thread? = null

    /** Começa a escutar por cima da fala; já escutando, não faz nada. */
    fun start() {
        if (running || !AcousticEchoCanceler.isAvailable()) return
        running = true
        worker = Thread(::run, "juju-fala-por-cima").also { it.start() }
    }

    /** Para de escutar e solta o microfone. */
    fun stop() {
        running = false
        runCatching { worker?.join(JOIN_MS) }
        worker = null
    }

    private fun run() {
        val vad = runCatching { Vad(context.assets, config()) }.getOrNull() ?: return
        val record = open()
        if (record == null) {
            vad.release()
            return
        }
        val effects = effects(record.audioSessionId)
        try {
            if (listen(record, vad)) main.post(onVoice)
        } finally {
            runCatching { record.stop() }
            record.release()
            effects.forEach { it.release() }
            vad.release()
        }
    }

    /** Lê janelas até achar fala seguida ou mandarem parar. */
    private fun listen(record: AudioRecord, vad: Vad): Boolean {
        record.startRecording()
        val pcm = ShortArray(WINDOW)
        val window = FloatArray(WINDOW)
        val run = VoiceRun()
        val started = SystemClock.elapsedRealtime()
        while (running) {
            val read = record.read(pcm, 0, WINDOW)
            if (read < WINDOW) return false
            for (i in 0 until WINDOW) window[i] = pcm[i] / PCM_SCALE
            val probability = vad.compute(window)
            // O começo da fala dela é o eco mais forte, antes de o
            // cancelamento se acertar: ali ninguém interrompe.
            if (SystemClock.elapsedRealtime() - started < WARMUP_MS) continue
            if (run.add(probability)) {
                running = false
                return true
            }
        }
        return false
    }

    @SuppressLint("MissingPermission") // só liga na conversa por voz, que já pediu o microfone
    private fun open(): AudioRecord? = runCatching {
        val minimum = AudioRecord.getMinBufferSize(
            RATE,
            AudioFormat.CHANNEL_IN_MONO,
            AudioFormat.ENCODING_PCM_16BIT,
        )
        AudioRecord(
            MediaRecorder.AudioSource.VOICE_COMMUNICATION,
            RATE,
            AudioFormat.CHANNEL_IN_MONO,
            AudioFormat.ENCODING_PCM_16BIT,
            maxOf(minimum, WINDOW * 2 * 4),
        ).takeIf { it.state == AudioRecord.STATE_INITIALIZED }
    }.getOrNull()

    private fun effects(session: Int): List<AudioEffect> = listOfNotNull(
        runCatching { AcousticEchoCanceler.create(session) }.getOrNull(),
        runCatching { NoiseSuppressor.create(session) }.getOrNull(),
    ).onEach { runCatching { it.enabled = true } }

    private fun config() = VadModelConfig(
        sileroVadModelConfig = SileroVadModelConfig(
            model = "silero_vad.onnx",
            threshold = VoiceRun.THRESHOLD,
            minSilenceDuration = 0.25f,
            minSpeechDuration = 0.25f,
            windowSize = WINDOW,
        ),
        sampleRate = RATE,
        numThreads = 1,
    )

    private companion object {
        const val RATE = 16_000
        const val WINDOW = 512
        const val PCM_SCALE = 32_768f
        const val WARMUP_MS = 600L
        const val JOIN_MS = 300L
    }
}
