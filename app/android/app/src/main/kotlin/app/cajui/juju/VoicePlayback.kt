package app.cajui.juju

import android.media.AudioAttributes
import android.media.AudioFormat
import android.media.AudioTrack
import android.media.audiofx.LoudnessEnhancer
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
 */
class VoicePlayback(rate: Int, private val stillMine: () -> Boolean) {

    private val track = newTrack(rate)
    private val booster = boost(track)
    private val filter = VoiceFilter(rate)
    private val queue = LinkedBlockingQueue<FloatArray>()
    private val finished = CountDownLatch(1)
    private val player = Thread(::run, "juju-voz-saida")

    @Volatile
    private var written = 0

    /** Começa a tocar o que chegar. */
    fun start() {
        track.play()
        player.start()
    }

    /** Mais um pedaço da fala, tratado e posto na fila. */
    fun offer(samples: FloatArray) {
        val copy = samples.copyOf()
        filter.process(copy)
        queue.put(copy)
    }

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
                val chunk = queue.take()
                if (chunk === END || !stillMine()) break
                if (track.write(chunk, 0, chunk.size, AudioTrack.WRITE_BLOCKING) < 0) break
                written += chunk.size
            }
            drain()
        } catch (_: InterruptedException) {
            Thread.currentThread().interrupt()
        } finally {
            finished.countDown()
        }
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
        const val STEP_MS = 50L
        const val MAX_DRAIN_MS = 5_000L

        /** Nenhuma resposta falada passa disto; é só a trava de segurança. */
        const val MAX_SPEECH_MS = 180_000L

        /** Quanto o realce do Android sobe, em milésimos de decibel. */
        const val BOOST_MB = 400

        /**
         * O realce de volume do próprio Android, preso à faixa da fala: sobe
         * o volume percebido com o compressor dele, sem distorcer. Aparelho
         * que não o tem fala só com o ganho do [VoiceFilter].
         */
        fun boost(out: AudioTrack): LoudnessEnhancer? = runCatching {
            LoudnessEnhancer(out.audioSessionId).apply {
                setTargetGain(BOOST_MB)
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
