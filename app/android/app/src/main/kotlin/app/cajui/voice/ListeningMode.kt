package app.cajui.voice

/**
 * De que jeito ouvir neste aparelho (24/12/2026).
 *
 * Entregar o som pronto ao reconhecedor ([MicrophoneFeed]) evita os apitos,
 * mas nem todo reconhecedor lê esse som: alguns o ignoram e respondem que
 * ninguém falou, ou não respondem nada. Provado só no S22, isso deixava a
 * conversa por voz muda em outro celular, sem dizer por quê.
 *
 * Aqui se decide quando desistir do som pronto e deixar o reconhecedor
 * abrir o microfone dele. [proven] diz se o som pronto já rendeu palavras
 * neste aparelho; [remember] guarda essa prova para a próxima abertura.
 */
class ListeningMode(
    private var proven: Boolean = false,
    private val remember: () -> Unit = {},
) {
    private var refused = false
    private var isFed = false
    private var startedAt = 0L
    private var loudAt: Long? = null
    private var heard = false

    /** Se ainda vale tentar o som pronto. */
    val wantsFeed: Boolean get() = !refused

    /** Começou uma escuta; com [fed], de som pronto. */
    fun started(fed: Boolean, now: Long) {
        isFed = fed
        startedAt = now
        loudAt = null
        heard = false
    }

    /** O volume de agora, de 0 a 1. */
    fun level(level: Float, now: Long) {
        if (level >= SpeechEnd.LOUD && loudAt == null) loudAt = now
    }

    /** Chegaram palavras: o reconhecedor está entendendo. */
    fun words() {
        heard = true
        if (!isFed || proven) return
        proven = true
        remember()
    }

    /**
     * A escuta acabou sem palavras. Verdadeiro quando a culpa pode ser do
     * som pronto, e vale ouvir de novo do outro jeito. Onde ele já
     * funcionou, só desconfia se houve voz e ela não virou texto, ou se o
     * erro é de quem recusa o som ([blamesFeed]).
     */
    fun shouldSwitch(blamesFeed: Boolean = false): Boolean {
        if (!isFed || heard) return false
        if (proven && loudAt == null && !blamesFeed) return false
        refused = true
        return true
    }

    /** O reconhecedor não respondeu nada no tempo que se espera dele. */
    fun isStuck(now: Long): Boolean {
        if (heard) return false
        val sinceVoice = loudAt?.let { now - it } ?: 0
        if (isFed && !proven && sinceVoice >= VOICE_MS) return true
        return now - startedAt >= if (isFed && !proven) TRIAL_MS else LIMIT_MS
    }

    companion object {
        /** Voz sem nenhum texto por este tempo: o som pronto não é lido. */
        const val VOICE_MS = 3_000L

        /** A escuta inteira, enquanto o som pronto ainda não se provou. */
        const val TRIAL_MS = 8_000L

        /** O teto de qualquer escuta sem uma palavra. */
        const val LIMIT_MS = 20_000L
    }
}
