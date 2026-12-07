package app.cajui.voice

/**
 * Se a voz que o microfone pega já é de alguém falando de verdade (BL-141,
 * 07/12/2026).
 *
 * O detector dá, a cada janela de 32 ms, a chance de ser voz. Uma janela
 * alta sozinha é tosse, porta batendo ou um resto da voz da própria Juju
 * que o cancelamento de eco deixou passar. Só [needed] janelas altas em
 * sequência contam como fala; janela baixa desconta duas, então ruído
 * picado não se acumula.
 */
class VoiceRun(
    private val needed: Int = NEEDED,
    private val threshold: Float = THRESHOLD,
) {
    private var run = 0

    /** Mais uma janela, com a chance [probability]; `true` quando é fala. */
    fun add(probability: Float): Boolean {
        run = if (probability >= threshold) run + 1 else maxOf(0, run - 2)
        return run >= needed
    }

    companion object {
        /** Treze janelas de 32 ms: uns 0,4 s de voz seguida. */
        const val NEEDED = 13

        /** Acima do 0,5 de costume: o eco da Juju fica perto dele. */
        const val THRESHOLD = 0.7f
    }
}
