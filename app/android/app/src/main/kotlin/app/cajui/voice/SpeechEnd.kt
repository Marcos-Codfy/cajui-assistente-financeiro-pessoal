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
 *
 * Nenhuma espera é sem prazo (24/12/2026): num celular em que o reconhecedor
 * nunca devolve o texto final, ou nunca responde nada, a conversa ficava
 * parada para sempre, sem dizer por quê.
 */
class SpeechEnd(
    private val startedAt: Long,
    private val quietFor: (String) -> Long = SpeechPause::quietFor,
    private val loud: Float = LOUD,
) {
    /** O último texto que chegou; vazio enquanto ninguém falou. */
    var heard = ""
        private set
    private var lastSound = 0L
    private var lastText = 0L
    private var closedAt: Long? = null

    /** O que fazer agora com a escuta. */
    enum class Next { WAIT, CLOSE, GIVE_UP }

    /** O que fazer em [now]: esperar, pedir o texto final ou desistir. */
    fun next(now: Long): Next {
        val closed = closedAt
        return when {
            closed != null -> if (now - closed >= FINAL_MS) Next.GIVE_UP else Next.WAIT
            done(now) -> Next.CLOSE.also { closedAt = now }
            heard.isEmpty() && now - startedAt >= MUTE_MS -> Next.GIVE_UP
            else -> Next.WAIT
        }
    }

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
        lastText = now
    }

    /**
     * A frase que fica valendo. O reconhecedor às vezes mostra o texto
     * enquanto a pessoa fala e, no fim, devolve o resultado vazio (S22,
     * 23/12/2026): aí vale o que já tinha sido ouvido.
     */
    fun settle(result: String?): String? =
        listOf(result, heard).firstOrNull { !it.isNullOrBlank() }

    /**
     * Se já dá para fechar a escuta: calou, ou o texto parou de crescer num
     * lugar barulhento, onde o volume nunca baixa.
     */
    fun done(now: Long): Boolean = heard.isNotEmpty() &&
        (now - lastSound >= quietFor(heard) || now - lastText >= STEADY_MS)

    companion object {
        /** Daqui para cima é voz, e não o barulho do lugar. */
        const val LOUD = 0.4f

        /** Quanto esperar o texto final depois de pedi-lo. */
        const val FINAL_MS = 2_000L

        /** Sem texto novo por este tempo, o barulho não é mais a pessoa. */
        const val STEADY_MS = 3_000L

        /** Quanto esperar a primeira palavra. */
        const val MUTE_MS = 12_000L
    }
}
