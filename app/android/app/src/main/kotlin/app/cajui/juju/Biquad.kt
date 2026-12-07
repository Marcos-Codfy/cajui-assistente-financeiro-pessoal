package app.cajui.juju

import kotlin.math.PI
import kotlin.math.cos
import kotlin.math.sin
import kotlin.math.sqrt

/**
 * Um filtro de segunda ordem (receitas do "Audio EQ Cookbook").
 *
 * Guarda estado entre os pedaços: a fala chega frase a frase, e o filtro
 * precisa continuar de onde parou para não estalar na emenda.
 */
class Biquad private constructor(
    private val b0: Float,
    private val b1: Float,
    private val b2: Float,
    private val a1: Float,
    private val a2: Float,
) {
    private var x1 = 0f
    private var x2 = 0f
    private var y1 = 0f
    private var y2 = 0f

    fun step(x: Float): Float {
        val y = b0 * x + b1 * x1 + b2 * x2 - a1 * y1 - a2 * y2
        x2 = x1
        x1 = x
        y2 = y1
        y1 = y
        return y
    }

    companion object {
        /** Passa-altas de Butterworth (Q = 1/√2): corte limpo, sem ressonância. */
        fun highPass(hz: Double, rate: Int): Biquad {
            val w = 2.0 * PI * hz / rate
            val alpha = sin(w) / (2.0 * (1.0 / sqrt(2.0)))
            val c = cos(w)
            val a0 = 1.0 + alpha
            val b0 = (1.0 + c) / 2.0 / a0
            return Biquad(
                b0.toFloat(), (-(1.0 + c) / a0).toFloat(), b0.toFloat(),
                (-2.0 * c / a0).toFloat(), ((1.0 - alpha) / a0).toFloat(),
            )
        }

        /**
         * Rejeita-faixa estreito: tira só [hz] e uns 80 Hz para cada lado
         * (com Q = 30); a voz em volta passa igual.
         */
        fun notch(hz: Double, rate: Int, q: Double = 30.0): Biquad {
            val w = 2.0 * PI * hz / rate
            val alpha = sin(w) / (2.0 * q)
            val c = cos(w)
            val a0 = 1.0 + alpha
            val edge = (-2.0 * c / a0).toFloat()
            return Biquad(
                (1.0 / a0).toFloat(), edge, (1.0 / a0).toFloat(),
                edge, ((1.0 - alpha) / a0).toFloat(),
            )
        }
    }
}
