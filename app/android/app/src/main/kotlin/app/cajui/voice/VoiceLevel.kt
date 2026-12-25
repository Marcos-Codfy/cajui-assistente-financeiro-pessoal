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

    /** O volume de [window], de -1 a 1. */
    fun of(window: FloatArray): Float {
        if (window.isEmpty()) return 0f
        var sum = 0.0
        for (sample in window) sum += sample.toDouble() * sample
        val rms = sqrt(sum / window.size)
        if (rms <= 0.0) return 0f
        val db = 20 * log10(rms).toFloat()
        return ((db - FLOOR_DB) / RANGE_DB).coerceIn(0f, 1f)
    }
}
