package app.cajui.juju

import android.os.Handler
import android.os.Looper
import android.os.SystemClock
import android.util.Log
import com.k2fsa.sherpa.onnx.OfflineTts
import java.util.concurrent.Executors
import java.util.concurrent.LinkedBlockingQueue
import java.util.concurrent.TimeUnit
import java.util.concurrent.atomic.AtomicInteger

/**
 * A Juju falando (BL-135): a voz escolhida — a Dora, do Kokoro, ou uma voz
 * extra do Piper (BL-144) — gera a fala no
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
 *
 * Uma fala pode ficar aberta ([speak] com `open`): a resposta ainda está
 * chegando do servidor, frase a frase, e cada frase nova entra no fim da
 * mesma fala ([append]) até [close] (BL-138, 07/12/2026).
 */
class JujuSpeaker(
    /** A voz escolhida agora: a Dora ou uma voz extra (BL-144). */
    private val voice: () -> VoiceSource,
    private val onSpeaking: (Boolean) -> Unit,
    /** O volume da voz que está saindo, de 0 a 1 (BL-143). */
    private val onLevel: (Float) -> Unit = {},
    /** Começou a tocar o texto de número tal da fala, contando do zero. */
    private val onSentence: (Int) -> Unit = {},
    /** Só na versão de depuração: onde guardar a última fala tocada. */
    private val dumpTo: java.io.File? = null,
) {

    private val worker = Executors.newSingleThreadExecutor()
    private val main = Handler(Looper.getMainLooper())
    private val turn = AtomicInteger()
    private val release = Runnable { worker.execute(::unload) }

    @Volatile
    private var playing: VoicePlayback? = null

    /** Os textos da fala da vez; uma fala nova troca a fila. */
    @Volatile
    private var texts = LinkedBlockingQueue<String>()
    private var tts: OfflineTts? = null

    /** De que voz é o modelo carregado: trocar a voz troca o modelo. */
    private var loaded: VoiceSource? = null

    /**
     * Fala [text] na velocidade [speed]; a fala anterior, se ainda soava,
     * para. Com [open], a fala espera mais frases por [append] até [close].
     */
    fun speak(text: String, speed: Float = SPEED, open: Boolean = false) {
        val mine = turn.incrementAndGet()
        val queue = LinkedBlockingQueue<String>().apply {
            put(text)
            if (!open) put(END)
        }
        // A fala anterior pode estar parada esperando frase: o fim a acorda,
        // senão a linha de trabalho ficaria presa nela até o prazo.
        texts.put(END)
        texts = queue
        main.removeCallbacks(release)
        silence()
        worker.execute { runCatching { play(queue, mine, speed) } }
    }

    /** Mais uma frase no fim da fala aberta. */
    fun append(text: String) {
        texts.put(text)
    }

    /** A fala aberta não recebe mais frases: termina no que já tem. */
    fun close() {
        texts.put(END)
    }

    /**
     * Deixa o modelo carregado: a primeira resposta sai sem a espera de
     * carregar (06/12/2026). Fica pronto enquanto o app está na frente.
     */
    fun warm() {
        main.removeCallbacks(release)
        worker.execute { runCatching { engineFor(voice()) } }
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
        texts.put(END)
        silence()
        scheduleRelease()
        main.post { onSpeaking(false) }
    }

    private fun play(queue: LinkedBlockingQueue<String>, mine: Int, speed: Float) {
        val asked = SystemClock.elapsedRealtime()
        val source = voice()
        val engine = engineFor(source)
        if (turn.get() != mine) return scheduleRelease()
        val playback = VoicePlayback(
            engine.sampleRate(),
            source.tuning,
            stillMine = { turn.get() == mine },
            onLevel = { level -> main.post { onLevel(level) } },
            onMark = { index -> main.post { onSentence(index) } },
            dump = dumpTo,
        )
        playing = playback
        main.post { onSpeaking(true) }
        try {
            playback.start()
            var first = true
            val sink = SampleSink { samples ->
                if (turn.get() != mine) return@SampleSink false
                if (first) {
                    first = false
                    Log.i(TAG, "primeiro som em ${SystemClock.elapsedRealtime() - asked} ms")
                }
                playback.offer(samples)
                true
            }
            val pace = speed * source.tuning.pace
            var texts = 0
            var rest = 0
            while (turn.get() == mine) {
                // A frase seguinte ainda pode estar a caminho do servidor; se
                // nada chega no prazo, a fala termina no que já tem.
                val text = queue.poll(WAIT_MS, TimeUnit.MILLISECONDS)
                if (text == null || text === END) break
                // O descanso entra antes do trecho seguinte, e não depois do
                // último: assim a fala não demora a terminar.
                playback.rest(rest)
                val pieces = SpokenPieces.of(text, opening = texts == 0)
                playback.mark(texts++)
                for ((index, piece) in pieces.withIndex()) {
                    if (turn.get() != mine) break
                    if (index > 0) playback.rest(rest)
                    engine.generateWithCallback(piece.text, sid = source.speaker, speed = pace, callback = sink)
                    rest = piece.restMs
                }
            }
            playback.finish()
            playback.awaitEnd()
        } finally {
            if (playing === playback) playing = null
            playback.release()
            if (turn.get() == mine) {
                scheduleRelease()
                // Terminou ou foi cortada por um "parar": a tela tira o
                // "falando". Se outra fala tomou a vez, ela avisa por si.
                main.post { onSpeaking(false) }
            }
        }
    }

    /** Corta a fala que está tocando; quem a criou solta a faixa. */
    private fun silence() {
        playing?.pause()
    }

    /** O modelo de [source], carregando-o se ainda não é o da memória. */
    private fun engineFor(source: VoiceSource): OfflineTts {
        val current = tts
        if (current != null && loaded?.id == source.id) return current
        unload()
        return source.open(THREADS).also {
            tts = it
            loaded = source
        }
    }

    private fun unload() {
        tts?.release()
        tts = null
        loaded = null
    }

    /** Solta o modelo um minuto depois; uma fala nova cancela. */
    private fun scheduleRelease() {
        main.removeCallbacks(release)
        main.postDelayed(release, IDLE_MS)
    }

    private companion object {
        const val SPEED = 1.0f
        const val THREADS = 4
        /** Quanto o modelo fica carregado sem falar, com o app na frente. */
        const val IDLE_MS = 5 * 60_000L
        const val TAG = "JujuVoz"

        /**
         * O fim da fila: a fala não recebe mais frases. É comparado pela
         * identidade (`===`): uma frase "." de verdade é outro objeto.
         */
        val END = String(charArrayOf('.'))

        /**
         * Quanto a fala aberta espera a frase seguinte chegar. Passa do prazo
         * do servidor (45 s): depois de "Vou conferir.", a IA pode levar o
         * prazo inteiro consultando, e a resposta não pode chegar a uma fala
         * que já desistiu (revisão de 07/12/2026).
         */
        const val WAIT_MS = 60_000L
    }
}
