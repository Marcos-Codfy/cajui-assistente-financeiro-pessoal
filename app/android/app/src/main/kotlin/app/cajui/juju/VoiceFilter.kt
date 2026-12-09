package app.cajui.juju

import kotlin.math.abs
import kotlin.math.sign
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
 * 2. dois rejeita-faixa tiram o apito fixo em 4800 Hz e 9600 Hz: o int8
 *    deixa esses dois tons uns 20 dB acima da voz em toda fala (o modelo
 *    original, só 7 a 9 dB) — era o "zumbido agudo" que o dono ainda
 *    ouvia depois do primeiro conserto;
 * 3. um ganho fixo, igual para todas as frases, sobe o volume;
 * 4. só o pico que passaria do teto é arredondado — o resto da fala passa
 *    limpo, sem distorção;
 * 5. os primeiros milissegundos entram em rampa, sem o estalo do começo.
 */
class VoiceFilter(sampleRate: Int, private val tuning: VoiceTuning = VoiceTuning.KOKORO) {

    private val gain = tuning.gain
    private val stages = if (!tuning.cleanup) emptyList() else
        listOf(Biquad.highPass(CUTOFF_HZ, sampleRate)) +
            WHINE_HZ.filter { it < sampleRate / 2.0 }.map { Biquad.notch(it, sampleRate) }
    private var faded = 0
    private val fadeLength = sampleRate * FADE_MS / 1000

    /** Trata [samples] no lugar. */
    fun process(samples: FloatArray) {
        for (i in samples.indices) {
            var y = samples[i]
            for (stage in stages) y = stage.step(y)
            // Voz limpa não passa pelo limitador: só um teto de segurança.
            val out = if (tuning.cleanup) limit(y * gain) else (y * gain).coerceIn(-1f, 1f)
            samples[i] = out * fade()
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

        /** O apito fixo do int8, medido no espectro da fala (06/12/2026). */
        val WHINE_HZ = listOf(4_800.0, 9_600.0)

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
