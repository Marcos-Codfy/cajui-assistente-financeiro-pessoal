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
import kotlin.math.tanh
import java.util.concurrent.atomic.AtomicInteger

/**
 * A Juju falando (BL-135): o Kokoro, com a voz `pf_dora`, gera a fala no
 * próprio aparelho, sem internet, e o som sai frase a frase — a primeira
 * começa a tocar enquanto as outras ainda estão sendo geradas.
 *
 * O modelo ocupa memória: é carregado quando a conversa aparece ([warm]),
 * fica pronto por até cinco minutos sem falar e é solto na hora em que o
 * app vai para o fundo ([cool]) (BL-136).
 *
 * Cada fala tem a sua vez ([turn]) e a sua faixa de som, criada e solta
 * pela própria linha de trabalho: falar de novo ou parar só troca a vez, e
 * a fala antiga para no próximo pedaço e solta a faixa dela.
 */
class JujuSpeaker(
    private val bundle: VoiceBundle,
    private val onSpeaking: (Boolean) -> Unit,
) {

    private val worker = Executors.newSingleThreadExecutor()
    private val main = Handler(Looper.getMainLooper())
    private val turn = AtomicInteger()
    private val release = Runnable { worker.execute(::unload) }

    @Volatile
    private var playing: AudioTrack? = null
    private var tts: OfflineTts? = null

    /** Fala [text] na velocidade [speed]; a fala anterior, se ainda soava, para. */
    fun speak(text: String, speed: Float = SPEED) {
        val mine = turn.incrementAndGet()
        main.removeCallbacks(release)
        silence()
        worker.execute { runCatching { play(text, mine, speed) } }
    }

    /**
     * Deixa o modelo carregado: a primeira resposta sai sem a espera de
     * carregar (06/12/2026). Fica pronto enquanto o app está na frente.
     */
    fun warm() {
        main.removeCallbacks(release)
        worker.execute { runCatching { if (tts == null) tts = load() } }
        scheduleRelease()
    }

    /** O app foi para o fundo: solta o modelo já, sem esperar. */
    fun cool() {
        stop()
        main.removeCallbacks(release)
        worker.execute(::unload)
    }

    /** Para de falar. */
    fun stop() {
        turn.incrementAndGet()
        silence()
        scheduleRelease()
        main.post { onSpeaking(false) }
    }

    private fun play(text: String, mine: Int, speed: Float) {
        val engine = tts ?: load().also { tts = it }
        if (turn.get() != mine) return scheduleRelease()
        val out = newTrack(engine.sampleRate())
        playing = out
        var written = 0
        main.post { onSpeaking(true) }
        try {
            out.play()
            val sink = SampleSink { samples ->
                if (turn.get() != mine) return@SampleSink false
                louder(samples)
                out.write(samples, 0, samples.size, AudioTrack.WRITE_BLOCKING)
                written += samples.size
                true
            }
            engine.generateWithCallback(text, sid = DORA, speed = speed, callback = sink)
            drain(out, written, mine)
        } finally {
            if (playing === out) playing = null
            runCatching { out.release() }
            if (turn.get() == mine) {
                scheduleRelease()
                // Terminou ou foi cortada por um "parar": a tela tira o
                // "falando". Se outra fala tomou a vez, ela avisa por si.
                main.post { onSpeaking(false) }
            }
        }
    }

    /**
     * Espera tocar o que já foi escrito — [written] amostras — antes de
     * soltar a faixa, sem prender a linha para sempre nem segurar uma fala
     * que já perdeu a vez.
     */
    private fun drain(out: AudioTrack, written: Int, mine: Int) {
        var waited = 0L
        while (turn.get() == mine && waited < MAX_DRAIN_MS &&
            out.playbackHeadPosition < written
        ) {
            Thread.sleep(DRAIN_STEP_MS)
            waited += DRAIN_STEP_MS
        }
    }

    /**
     * Sobe o volume com um limitador suave (tangente hiperbólica): a fala
     * baixa ganha cerca de [DRIVE] vezes, e o pico encosta no máximo sem
     * estourar. Antes o ganho era calculado frase a frase, e uma frase saía
     * mais alta que a outra (06/12/2026).
     */
    private fun louder(samples: FloatArray) {
        for (i in samples.indices) samples[i] = tanh(samples[i] * DRIVE)
    }

    /** Corta a fala que está tocando; quem a criou solta a faixa. */
    private fun silence() {
        runCatching { playing?.pause() }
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

    private fun unload() {
        tts?.release()
        tts = null
    }

    private fun newTrack(rate: Int): AudioTrack {
        val format = AudioFormat.Builder()
            .setEncoding(AudioFormat.ENCODING_PCM_FLOAT)
            .setSampleRate(rate)
            .setChannelMask(AudioFormat.CHANNEL_OUT_MONO)
            .build()
        val attributes = AudioAttributes.Builder()
            // Mídia, e não assistente: no S22 o canal de assistente tem
            // volume próprio, e o botão de volume não chegava nele (06/12).
            .setUsage(AudioAttributes.USAGE_MEDIA)
            .setContentType(AudioAttributes.CONTENT_TYPE_SPEECH)
            .build()
        val buffer = AudioTrack.getMinBufferSize(
            rate,
            AudioFormat.CHANNEL_OUT_MONO,
            AudioFormat.ENCODING_PCM_FLOAT,
        )
        return AudioTrack(attributes, format, buffer * 4, AudioTrack.MODE_STREAM, 0)
    }

    /** Solta o modelo um minuto depois; uma fala nova cancela. */
    private fun scheduleRelease() {
        main.removeCallbacks(release)
        main.postDelayed(release, IDLE_MS)
    }

    private companion object {
        /** A `pf_dora` na tabela de vozes do Kokoro v1.0 do sherpa-onnx. */
        const val DORA = 42
        const val SPEED = 1.0f
        const val THREADS = 4
        /** Quanto o modelo fica carregado sem falar, com o app na frente. */
        const val IDLE_MS = 5 * 60_000L
        const val MAX_DRAIN_MS = 5_000L
        const val DRIVE = 2.6f
        const val DRAIN_STEP_MS = 50L
    }
}
