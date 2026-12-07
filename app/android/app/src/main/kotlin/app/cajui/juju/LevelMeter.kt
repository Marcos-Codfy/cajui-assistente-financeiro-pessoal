package app.cajui.juju

import kotlin.math.sqrt

/**
 * O volume da voz que está saindo, de 0 a 1 (BL-143, 07/12/2026).
 *
 * Soma a energia de [framesPerLevel] quadros de [frame] amostras e devolve
 * um volume a cada grupo: é o que faz o orbe pulsar com a voz dela.
 */
class LevelMeter(
    private val frame: Int,
    private val framesPerLevel: Int = FRAMES_PER_LEVEL,
    private val scale: Double = SCALE,
) {
    private var frames = 0
    private var energy = 0.0

    /** Mais um quadro; devolve o volume quando o grupo fecha, senão `null`. */
    fun add(samples: FloatArray, from: Int, size: Int): Float? {
        for (i in from until from + size) energy += samples[i] * samples[i]
        if (++frames < framesPerLevel) return null
        val rms = sqrt(energy / (frame * frames))
        frames = 0
        energy = 0.0
        return (rms * scale).toFloat().coerceIn(0f, 1f)
    }

    companion object {
        /** Um volume a cada três quadros de 20 ms: uns quinze por segundo. */
        const val FRAMES_PER_LEVEL = 3

        /** A fala tratada fica com volume médio perto de 0,2: vira quase 1. */
        const val SCALE = 4.0
    }
}
