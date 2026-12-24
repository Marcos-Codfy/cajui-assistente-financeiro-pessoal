package app.cajui.voice

import android.annotation.SuppressLint
import android.content.Intent
import android.media.AudioFormat
import android.media.AudioRecord
import android.media.MediaRecorder
import android.os.Build
import android.os.Handler
import android.os.Looper
import android.os.ParcelFileDescriptor
import android.speech.RecognizerIntent
import java.util.concurrent.atomic.AtomicBoolean

/**
 * O microfone aberto pelo Cajui e entregue ao reconhecedor por um cano
 * (23/12/2026).
 *
 * Quando o reconhecedor do Google abre o microfone sozinho, ele toca um
 * aviso ao abrir e outro ao fechar, e numa conversa isso apita a cada troca
 * de vez. Recebendo o som pronto, ele só transcreve. O áudio passa pela
 * memória e some: nada é gravado.
 *
 * Só existe do Android 13 em diante; antes disso, [isSupported] é falso e o
 * reconhecedor ouve do jeito dele.
 */
class MicrophoneFeed(private val onLevel: (Float) -> Unit) {

    private val main = Handler(Looper.getMainLooper())
    private val running = AtomicBoolean()
    private var worker: Thread? = null
    private var ear: ParcelFileDescriptor? = null

    /** Abre o microfone e põe em [intent] de onde o som vem; falso se não deu. */
    fun attach(intent: Intent): Boolean {
        if (!isSupported) return false
        val record = open() ?: return false
        val pipe = runCatching { ParcelFileDescriptor.createPipe() }.getOrNull()
        if (pipe == null) {
            record.release()
            return false
        }
        ear = pipe[0]
        intent.putExtra(RecognizerIntent.EXTRA_AUDIO_SOURCE, pipe[0])
            .putExtra(RecognizerIntent.EXTRA_AUDIO_SOURCE_CHANNEL_COUNT, 1)
            .putExtra(RecognizerIntent.EXTRA_AUDIO_SOURCE_ENCODING, AudioFormat.ENCODING_PCM_16BIT)
            .putExtra(RecognizerIntent.EXTRA_AUDIO_SOURCE_SAMPLING_RATE, RATE)
        running.set(true)
        worker = Thread({ pump(record, pipe[1]) }, "juju-microfone").also { it.start() }
        return true
    }

    /** Fecha o microfone: para o reconhecedor, a fala acabou aqui. */
    fun finish() {
        running.set(false)
        runCatching { worker?.join(JOIN_MS) }
        worker = null
    }

    /** Fecha o microfone e solta o cano. */
    fun release() {
        // Soltar a ponta de leitura primeiro destrava uma escrita parada.
        running.set(false)
        runCatching { ear?.close() }
        ear = null
        finish()
    }

    private fun pump(record: AudioRecord, mouth: ParcelFileDescriptor) {
        val pcm = ByteArray(CHUNK)
        try {
            ParcelFileDescriptor.AutoCloseOutputStream(mouth).use { out ->
                record.startRecording()
                while (running.get()) {
                    val read = record.read(pcm, 0, CHUNK)
                    if (read <= 0) break
                    out.write(pcm, 0, read)
                    val level = VoiceLevel.of(pcm, read)
                    main.post { if (running.get()) onLevel(level) }
                }
            }
        } catch (_: java.io.IOException) {
            // O reconhecedor fechou o lado dele: a frase já acabou.
        } finally {
            runCatching { record.stop() }
            record.release()
        }
    }

    @SuppressLint("MissingPermission") // só na conversa por voz, que já pediu o microfone
    private fun open(): AudioRecord? = runCatching {
        val minimum = AudioRecord.getMinBufferSize(
            RATE,
            AudioFormat.CHANNEL_IN_MONO,
            AudioFormat.ENCODING_PCM_16BIT,
        )
        AudioRecord(
            MediaRecorder.AudioSource.VOICE_RECOGNITION,
            RATE,
            AudioFormat.CHANNEL_IN_MONO,
            AudioFormat.ENCODING_PCM_16BIT,
            maxOf(minimum, CHUNK * 4),
        )
    }.getOrNull()?.let {
        if (it.state == AudioRecord.STATE_INITIALIZED) return it
        it.release()
        null
    }

    companion object {
        /** Se este Android aceita som pronto no reconhecedor. */
        val isSupported: Boolean
            get() = Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU

        private const val RATE = 16_000

        /** 50 ms de som por vez: o orbe acompanha a voz sem atraso visível. */
        private const val CHUNK = RATE / 20 * 2
        private const val JOIN_MS = 300L
    }
}
