package app.cajui.voice

/**
 * Quando a pessoa terminou de falar (BL-142, 07/12/2026).
 *
 * O reconhecedor do Google decide sozinho, e espera bastante depois da
 * última palavra. Pedir um silêncio mais curto pelas opções dele não serve:
 * no S22 ele trata o pedido como prazo para começar a falar e fecha a
 * escuta antes de a pessoa abrir a boca (06/12/2026). E o microfone não dá
 * para dividir com outro detector enquanto ele ouve.
 *
 * Então a decisão usa o que ele já manda: o volume e o texto parcial. Só
 * depois de haver palavras, e com [quietMs] sem voz e sem texto novo, a
 * escuta pode fechar — antes disso, quem decide continua sendo ele.
 */
class SpeechEnd(
    private val quietMs: Long = QUIET_MS,
    private val loud: Float = LOUD,
) {
    private var words = false
    private var lastSound = 0L

    /** O volume de agora, de 0 a 1. */
    fun level(level: Float, now: Long) {
        if (level >= loud) lastSound = now
    }

    /** O texto parcial mudou: a pessoa ainda está falando. */
    fun partial(text: String, now: Long) {
        if (text.isBlank()) return
        words = true
        lastSound = now
    }

    /** Se já dá para fechar a escuta. */
    fun done(now: Long): Boolean = words && now - lastSound >= quietMs

    companion object {
        /**
         * Sem voz e sem texto novo por este tempo depois da última palavra.
         * Era 1 s; 0,65 s fica perto do que os assistentes de voz usam e
         * ainda deixa respirar entre palavras, porque cada texto parcial
         * novo zera a conta (09/12/2026).
         */
        const val QUIET_MS = 650L

        /** Daqui para cima é voz, e não o barulho do lugar. */
        const val LOUD = 0.4f
    }
}
