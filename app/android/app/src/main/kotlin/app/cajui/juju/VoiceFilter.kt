package app.cajui.juju

import kotlin.math.PI
import kotlin.math.abs
import kotlin.math.cos
import kotlin.math.sign
import kotlin.math.sin
import kotlin.math.sqrt
import kotlin.math.tanh

/**
 * O tratamento da fala antes de ela chegar ao alto-falante (06/12/2026).
 *
 * O modelo int8 do Kokoro sai com um deslocamento contínuo (o sinal não
 * oscila em torno do zero) e um ronco abaixo de 20 Hz que o modelo
 * original não tem. O ganho alto de antes empurrava esse ronco e saturava
 * a voz inteira numa tangente hiperbólica — era o zumbido que o dono
 * ouvia em toda fala. Agora, em ordem:
 *
 * 1. um passa-altas de 80 Hz tira o deslocamento e o ronco (a voz dela
 *    não tem nada útil abaixo disso);
 * 2. um ganho fixo, igual para todas as frases, sobe o volume;
 * 3. só o pico que passaria do teto é arredondado — o resto da fala passa
 *    limpo, sem distorção;
 * 4. os primeiros milissegundos entram em rampa, sem o estalo do começo.
 *
 * Guarda estado entre os pedaços: a fala chega frase a frase, e o filtro
 * precisa continuar de onde parou para não estalar na emenda.
 */
class VoiceFilter(sampleRate: Int, private val gain: Float = GAIN) {

    private val b0: Float
    private val b1: Float
    private val b2: Float
    private val a1: Float
    private val a2: Float
    private var x1 = 0f
    private var x2 = 0f
    private var y1 = 0f
    private var y2 = 0f
    private var faded = 0
    private val fadeLength = sampleRate * FADE_MS / 1000

    init {
        // Passa-altas de Butterworth de segunda ordem (receita do "Audio EQ
        // Cookbook"), com Q = 1/√2: corte limpo, sem ressonância.
        val w = 2.0 * PI * CUTOFF_HZ / sampleRate
        val alpha = sin(w) / (2.0 * (1.0 / sqrt(2.0)))
        val a0 = 1.0 + alpha
        val c = cos(w)
        b0 = ((1.0 + c) / 2.0 / a0).toFloat()
        b1 = (-(1.0 + c) / a0).toFloat()
        b2 = b0
        a1 = (-2.0 * c / a0).toFloat()
        a2 = ((1.0 - alpha) / a0).toFloat()
    }

    /** Trata [samples] no lugar. */
    fun process(samples: FloatArray) {
        for (i in samples.indices) {
            val x = samples[i]
            val y = b0 * x + b1 * x1 + b2 * x2 - a1 * y1 - a2 * y2
            x2 = x1
            x1 = x
            y2 = y1
            y1 = y
            samples[i] = limit(y * gain) * fade()
        }
    }

    private fun fade(): Float {
        if (faded >= fadeLength) return 1f
        faded++
        return faded.toFloat() / fadeLength
    }

    companion object {
        /** Abaixo disto, só o ronco do modelo. */
        const val CUTOFF_HZ = 80.0

        /**
         * O ganho fixo: a fala do int8 tem pico perto de 0,35. Com 3, ela
         * fica tão alta quanto a versão saturada de antes, e só uns 0,05%
         * das amostras chegam a encostar no arredondamento do pico.
         */
        const val GAIN = 3f

        /** Daqui para cima, o pico é arredondado em vez de cortado. */
        const val KNEE = 0.8f

        const val FADE_MS = 8

        /**
         * Até [KNEE] o som passa igual; acima, a curva encosta em 1 sem
         * nunca passar dele.
         */
        fun limit(x: Float): Float {
            val size = abs(x)
            if (size <= KNEE) return x
            val room = 1f - KNEE
            return sign(x) * (KNEE + room * tanh((size - KNEE) / room))
        }
    }
}
