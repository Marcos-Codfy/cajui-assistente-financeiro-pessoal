package app.cajui.voice

import android.annotation.SuppressLint
import android.media.AudioFormat
import android.media.AudioRecord
import android.media.MediaRecorder

/** O microfone aberto para reconhecer fala, lido em janelas de 32 ms. */
class Microphone private constructor(private val record: AudioRecord) {
    private val pcm = ShortArray(WINDOW)

    /** A próxima janela, de -1 a 1; `null` se o microfone parou. */
    fun read(): FloatArray? {
        if (record.read(pcm, 0, WINDOW) < WINDOW) return null
        return FloatArray(WINDOW) { pcm[it] / PCM_SCALE }
    }

    /** Solta o microfone. */
    fun close() {
        runCatching { record.stop() }
        record.release()
    }

    companion object {
        /** O tamanho de janela que o detector de voz pede. */
        const val WINDOW = 512
        private const val PCM_SCALE = 32_768f

        /** Um segundo de folga, para nada se perder enquanto o resto carrega. */
        private const val BUFFER_BYTES = EarTurn.RATE * 2

        /** Abre e começa a gravar na memória; `null` se não deu. */
        @SuppressLint("MissingPermission") // só na conversa por voz, que já pediu o microfone
        fun open(): Microphone? = runCatching {
            AudioRecord(
                MediaRecorder.AudioSource.VOICE_RECOGNITION,
                EarTurn.RATE,
                AudioFormat.CHANNEL_IN_MONO,
                AudioFormat.ENCODING_PCM_16BIT,
                BUFFER_BYTES,
            )
        }.getOrNull()?.let { record ->
            runCatching { record.startRecording() }
            if (record.recordingState == AudioRecord.RECORDSTATE_RECORDING) {
                return Microphone(record)
            }
            record.release()
            null
        }
    }
}
