package app.cajui.voice

import kotlin.math.log10
import kotlin.math.sqrt

/**
 * O volume de um pedaço de som, de 0 a 1, na mesma régua do volume que o
 * reconhecedor do Google mandava: silêncio perto de 0, voz de conversa
 * acima de [SpeechEnd.LOUD].
 */
object VoiceLevel {
    private const val FLOOR_DB = -55f
    private const val RANGE_DB = 35f
    private const val FULL_SCALE = 32_768.0

    /** O volume dos primeiros [size] bytes de [pcm], em PCM de 16 bits. */
    fun of(pcm: ByteArray, size: Int): Float {
        val samples = size / 2
        if (samples == 0) return 0f
        var sum = 0.0
        for (i in 0 until samples) {
            val low = pcm[i * 2].toInt() and 0xFF
            val sample = (pcm[i * 2 + 1].toInt() shl 8) or low
            sum += sample.toDouble() * sample
        }
        val rms = sqrt(sum / samples) / FULL_SCALE
        if (rms <= 0.0) return 0f
        val db = 20 * log10(rms).toFloat()
        return ((db - FLOOR_DB) / RANGE_DB).coerceIn(0f, 1f)
    }
}
