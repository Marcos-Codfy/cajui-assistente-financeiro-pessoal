package app.cajui.voice

/**
 * A vez de quem fala, no reconhecedor próprio (24/12/2026): se já falou, onde a
 * voz começa e termina no som, e se a frase acabou.
 *
 * Quem diz o que é voz é o detector Silero, e não o volume: ventilador e
 * televisão baixa não seguram a escuta aberta. O tempo é contado em
 * amostras de som, e não no relógio, para o mesmo som dar sempre a mesma
 * resposta.
 */
class EarTurn(private val quietFor: (String) -> Long = SpeechPause::quietFor) {

    /** O que fazer depois de mais uma janela. */
    enum class Verdict { LISTEN, DONE, NOBODY }

    private var samples = 0
    private var run = 0
    private var firstVoice = -1

    /** Onde a voz terminou, em amostras. */
    var lastVoice = 0
        private set

    /** O que já se entendeu da frase. */
    var text = ""

    /** Se alguém já falou. */
    val hasVoice: Boolean get() = firstVoice >= 0

    /** Onde o reconhecimento começa: um respiro antes da voz. */
    val start: Int get() = maxOf(0, firstVoice - LEAD)

    /** Mais [size] amostras, com a chance [probability] de serem voz. */
    fun window(probability: Float, size: Int): Verdict {
        samples += size
        run = if (probability >= VOICE) run + 1 else 0
        if (run >= NEEDED) {
            if (!hasVoice) firstVoice = samples - run * size
            lastVoice = samples
        }
        return verdict()
    }

    private fun verdict(): Verdict {
        val quiet = millis(samples - lastVoice)
        return when {
            !hasVoice -> if (quiet >= NOBODY_MS) Verdict.NOBODY else Verdict.LISTEN
            millis(samples) >= LIMIT_MS -> Verdict.DONE
            quiet >= quietFor(text) + BREATH_MS -> Verdict.DONE
            else -> Verdict.LISTEN
        }
    }

    private fun millis(count: Int): Long = count * 1_000L / RATE

    companion object {
        /** Amostras por segundo. */
        const val RATE = 16_000

        /** Daqui para cima o detector tem certeza de que é voz. */
        const val VOICE = 0.5f

        /** Quatro janelas de 32 ms: cabe um "sim", e um clique não. */
        const val NEEDED = 4

        /** O som de antes da voz que vai junto: a primeira sílaba é fraca. */
        const val LEAD = RATE * 3 / 10

        /**
         * O texto daqui chega um pouco depois da fala, e o silêncio é medido
         * no som: sem esta folga, a pausa para respirar cortava a frase.
         */
        const val BREATH_MS = 250L

        /** Ninguém falou por este tempo. */
        const val NOBODY_MS = 10_000L

        /** A frase mais longa que se ouve de uma vez. */
        const val LIMIT_MS = 30_000L
    }
}
