package app.cajui.juju

import android.media.AudioAttributes
import android.media.AudioFormat
import android.media.AudioTrack
import android.os.Handler
import android.os.Looper
import com.k2fsa.sherpa.onnx.OfflineTts
import com.k2fsa.sherpa.onnx.OfflineTtsConfig
import com.k2fsa.sherpa.onnx.OfflineTtsKokoroModelConfig
import com.k2fsa.sherpa.onnx.OfflineTtsModelConfig
import java.util.concurrent.Executors
import java.util.concurrent.atomic.AtomicInteger

/**
 * A Juju falando (BL-135): o Kokoro, com a voz `pf_dora`, gera a fala no
 * próprio aparelho, sem internet, e o som sai frase a frase — a primeira
 * começa a tocar enquanto as outras ainda estão sendo geradas.
 *
 * O modelo ocupa memória e acorda o processador: só é carregado quando a
 * Juju vai falar, e é solto um minuto depois da última fala (BL-136).
 */
class JujuSpeaker(private val bundle: VoiceBundle) {

    private val worker = Executors.newSingleThreadExecutor()
    private val main = Handler(Looper.getMainLooper())
    private val turn = AtomicInteger()
    private var tts: OfflineTts? = null
    private var track: AudioTrack? = null

    /** Fala [text]; a fala anterior, se ainda soava, para. */
    fun speak(text: String) {
        val mine = turn.incrementAndGet()
        main.removeCallbacksAndMessages(null)
        stopTrack()
        worker.execute { runCatching { play(text, mine) } }
    }

    /** Para de falar. */
    fun stop() {
        turn.incrementAndGet()
        stopTrack()
    }

    private fun play(text: String, mine: Int) {
        val engine = tts ?: load().also { tts = it }
        val out = newTrack(engine.sampleRate()).also { track = it }
        out.play()
        engine.generateWithCallback(text, sid = DORA, speed = SPEED) { samples ->
            if (turn.get() != mine) return@generateWithCallback 0
            out.write(samples, 0, samples.size, AudioTrack.WRITE_BLOCKING)
            1
        }
        if (turn.get() == mine) scheduleRelease()
    }

    private fun load(): OfflineTts {
        val kokoro = OfflineTtsKokoroModelConfig(
            model = bundle.model,
            voices = bundle.voices,
            tokens = bundle.tokens,
            dataDir = bundle.espeak,
            lang = "pt-br",
        )
        val model = OfflineTtsModelConfig(kokoro = kokoro, numThreads = THREADS)
        return OfflineTts(config = OfflineTtsConfig(model = model, maxNumSentences = 1))
    }

    private fun newTrack(rate: Int): AudioTrack {
        val format = AudioFormat.Builder()
            .setEncoding(AudioFormat.ENCODING_PCM_FLOAT)
            .setSampleRate(rate)
            .setChannelMask(AudioFormat.CHANNEL_OUT_MONO)
            .build()
        val attributes = AudioAttributes.Builder()
            .setUsage(AudioAttributes.USAGE_ASSISTANT)
            .setContentType(AudioAttributes.CONTENT_TYPE_SPEECH)
            .build()
        val buffer = AudioTrack.getMinBufferSize(
            rate,
            AudioFormat.CHANNEL_OUT_MONO,
            AudioFormat.ENCODING_PCM_FLOAT,
        )
        return AudioTrack(attributes, format, buffer * 4, AudioTrack.MODE_STREAM, 0)
    }

    private fun stopTrack() {
        val old = track ?: return
        track = null
        runCatching {
            old.pause()
            old.flush()
            old.release()
        }
    }

    /** Solta o modelo um minuto depois da última fala. */
    private fun scheduleRelease() {
        main.postDelayed({
            stopTrack()
            worker.execute {
                tts?.release()
                tts = null
            }
        }, IDLE_MS)
    }

    private companion object {
        /** A `pf_dora` na tabela de vozes do Kokoro v1.0 do sherpa-onnx. */
        const val DORA = 42
        const val SPEED = 1.0f
        const val THREADS = 4
        const val IDLE_MS = 60_000L
    }
}
