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
 * depois de haver palavras, e com um tempo sem voz e sem texto novo, a
 * escuta pode fechar — antes disso, quem decide continua sendo ele. Quanto
 * tempo depende do que foi dito ([SpeechPause]).
 */
class SpeechEnd(
    private val quietFor: (String) -> Long = SpeechPause::quietFor,
    private val loud: Float = LOUD,
) {
    /** O último texto que chegou; vazio enquanto ninguém falou. */
    var heard = ""
        private set
    private var lastSound = 0L

    /** O volume de agora, de 0 a 1. */
    fun level(level: Float, now: Long) {
        if (level >= loud) lastSound = now
    }

    /**
     * Chegou um texto parcial. Só o que mudou adia o fim: o reconhecedor
     * repete o mesmo texto depois que a pessoa já calou.
     */
    fun partial(text: String, now: Long) {
        if (text.isBlank() || text == heard) return
        heard = text
        lastSound = now
    }

    /**
     * A frase que fica valendo. O reconhecedor às vezes mostra o texto
     * enquanto a pessoa fala e, no fim, devolve o resultado vazio (S22,
     * 23/12/2026): aí vale o que já tinha sido ouvido.
     */
    fun settle(result: String?): String? =
        listOf(result, heard).firstOrNull { !it.isNullOrBlank() }

    /** Se já dá para fechar a escuta. */
    fun done(now: Long): Boolean =
        heard.isNotEmpty() && now - lastSound >= quietFor(heard)

    companion object {
        /** Daqui para cima é voz, e não o barulho do lugar. */
        const val LOUD = 0.4f
    }
}
