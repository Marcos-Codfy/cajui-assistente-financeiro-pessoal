package app.cajui.juju

import android.media.AudioAttributes
import android.media.AudioFormat
import android.media.AudioTrack
import android.media.audiofx.LoudnessEnhancer
import java.io.File
import java.nio.ByteBuffer
import java.nio.ByteOrder
import java.util.concurrent.CountDownLatch
import java.util.concurrent.LinkedBlockingQueue
import java.util.concurrent.TimeUnit

/**
 * A saída de uma fala da Juju: a faixa de som, o tratamento e uma linha só
 * para tocar (06/12/2026).
 *
 * Antes, a mesma linha gerava e tocava: enquanto a primeira frase soava, a
 * segunda nem começava a ser gerada, e cada frase esperava a anterior
 * terminar — no S22 o modelo leva quase o tempo da própria fala para
 * gerar. Agora o modelo entrega os pedaços numa fila ([offer]) e segue
 * gerando, e esta linha toca o que chega, um atrás do outro.
 *
 * [stillMine] diz se a fala ainda tem a vez: perdida a vez, a linha para
 * no próximo pedaço.
 *
 * Enquanto toca, a linha mede o volume do que sai ([onLevel], de 0 a 1,
 * umas quinze vezes por segundo) e avisa quando chega a vez de cada texto
 * marcado com [mark] ([onMark]): é o que faz o orbe pulsar com a voz de
 * verdade e a legenda mostrar a frase que está sendo dita (BL-143,
 * 07/12/2026).
 */
class VoicePlayback(
    rate: Int,
    /** Como a voz da vez é tratada (09/12/2026). */
    tuning: VoiceTuning,
    private val stillMine: () -> Boolean,
    private val onLevel: (Float) -> Unit = {},
    private val onMark: (Int) -> Unit = {},
    /**
     * Só na versão de depuração: guarda a fala exatamente como vai para o
     * alto-falante, para conferir no PC que ela bate com a gerada lá.
     */
    private val dump: File? = null,
) {

    private val track = newTrack(rate)
    private val booster = if (tuning.boostMb > 0) boost(track, tuning.boostMb) else null
    private val filter = VoiceFilter(rate, tuning)
    private val queue = LinkedBlockingQueue<Any>()
    private val frame = rate / FRAMES_PER_SECOND
    private val meter = LevelMeter(frame)
    private val finished = CountDownLatch(1)
    private val player = Thread(::run, "juju-voz-saida")

    @Volatile
    private var written = 0

    init {
        dump?.writeBytes(ByteArray(0))
    }

    private fun save(file: File, samples: FloatArray) {
        val bytes = ByteBuffer.allocate(samples.size * 4).order(ByteOrder.LITTLE_ENDIAN)
        samples.forEach { bytes.putFloat(it) }
        file.appendBytes(bytes.array())
    }

    /** Começa a tocar o que chegar. */
    fun start() {
        track.play()
        player.start()
    }

    /** Mais um pedaço da fala, tratado e posto na fila. */
    fun offer(samples: FloatArray) {
        val copy = samples.copyOf()
        filter.process(copy)
        dump?.let { save(it, copy) }
        queue.put(copy)
    }

    /**
     * Um descanso de [ms] entre dois trechos. Entra na fila antes de o
     * trecho seguinte ser gerado: a geração corre enquanto ele toca. Se o
     * som já acabou, porque a frase seguinte demorou a chegar, o silêncio já
     * aconteceu, e não se acrescenta outro.
     */
    fun rest(ms: Int) {
        if (ms > 0 && !isQuiet()) queue.put(FloatArray(track.sampleRate * ms / 1000))
    }

    /** Se tudo o que chegou já tocou. */
    private fun isQuiet() = queue.isEmpty() &&
        runCatching { track.playbackHeadPosition }.getOrDefault(0) >= written

    /** O texto [index] começa aqui: quando o som chegar neste ponto, [onMark]. */
    fun mark(index: Int) = queue.put(index)

    /** O modelo terminou: depois do que está na fila, a fala acaba. */
    fun finish() = queue.put(END)

    /** Espera a fala tocar até o fim, ou perder a vez. */
    fun awaitEnd() {
        var waited = 0L
        while (stillMine() && waited < MAX_SPEECH_MS &&
            !finished.await(STEP_MS, TimeUnit.MILLISECONDS)
        ) {
            waited += STEP_MS
        }
    }

    /** Corta o som na hora; quem criou solta a faixa com [release]. */
    fun pause() {
        runCatching { track.pause() }
    }

    /** Solta a faixa e o realce. A linha de tocar sai no próximo pedaço. */
    fun release() {
        queue.clear()
        queue.put(END)
        runCatching { booster?.release() }
        runCatching { track.release() }
    }

    private fun run() {
        try {
            while (true) {
                val item = queue.take()
                if (item === END || !stillMine()) break
                if (item is Int) onMark(item)
                if (item is FloatArray && !write(item)) break
            }
            drain()
            onLevel(0f)
        } catch (_: InterruptedException) {
            Thread.currentThread().interrupt()
        } finally {
            finished.countDown()
        }
    }

    /**
     * Escreve [chunk] em quadros de 20 ms, medindo o volume de cada um. A
     * escrita bloqueia no ritmo do som, então a medida sai no tempo da fala.
     */
    private fun write(chunk: FloatArray): Boolean {
        var at = 0
        while (at < chunk.size && stillMine()) {
            val size = minOf(frame, chunk.size - at)
            if (track.write(chunk, at, size, AudioTrack.WRITE_BLOCKING) < 0) return false
            meter.add(chunk, at, size)?.let(onLevel)
            at += size
            written += size
        }
        return true
    }

    /** Espera o alto-falante tocar o que já foi escrito. */
    private fun drain() {
        var waited = 0L
        while (stillMine() && waited < MAX_DRAIN_MS &&
            runCatching { track.playbackHeadPosition }.getOrDefault(written) < written
        ) {
            Thread.sleep(STEP_MS)
            waited += STEP_MS
        }
    }

    private companion object {
        val END = FloatArray(0)

        /** Quadros de 20 ms. */
        const val FRAMES_PER_SECOND = 50
        const val STEP_MS = 50L
        const val MAX_DRAIN_MS = 5_000L

        /** Nenhuma resposta falada passa disto; é só a trava de segurança. */
        const val MAX_SPEECH_MS = 180_000L

        /**
         * O realce de volume do próprio Android, preso à faixa da fala: sobe
         * o volume percebido com o compressor dele, sem distorcer. Aparelho
         * que não o tem fala só com o ganho do [VoiceFilter].
         */
        fun boost(out: AudioTrack, millibels: Int): LoudnessEnhancer? = runCatching {
            LoudnessEnhancer(out.audioSessionId).apply {
                setTargetGain(millibels)
                enabled = true
            }
        }.getOrNull()

        fun newTrack(rate: Int): AudioTrack {
            val format = AudioFormat.Builder()
                .setEncoding(AudioFormat.ENCODING_PCM_FLOAT)
                .setSampleRate(rate)
                .setChannelMask(AudioFormat.CHANNEL_OUT_MONO)
                .build()
            val attributes = AudioAttributes.Builder()
                // Mídia, e não assistente: no S22 o canal de assistente tem
                // volume próprio, e o botão de volume não chegava nele.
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
    }
}
