package app.cajui.voice

import java.io.File

/**
 * Lembra, no arquivo [mark], das vezes em que o app caiu abrindo o modelo.
 *
 * Um erro no código nativo derruba o app sem dar chance de tratar. Sem esta
 * lembrança, a conversa por voz derrubaria o app toda vez; com ela, depois de
 * [LIMIT] quedas quem ouve volta a ser o reconhecedor do Android.
 */
class EarOpening(private val mark: File) {

    /** Se ainda vale tentar. Uma queda só pode ter sido o app fechado no meio. */
    val isSafe: Boolean get() = tries() < LIMIT

    /** Abre com [open]; a marca só sai se a abertura chegar ao fim. */
    fun <T> guard(open: () -> T): T {
        check(isSafe) { "o modelo derrubou o app" }
        mark.writeText("${tries() + 1}")
        return open().also { forget() }
    }

    /** O modelo é outro: as quedas de antes não valem mais. */
    fun forget() {
        mark.delete()
    }

    private fun tries(): Int =
        if (mark.exists()) mark.readText().trim().toIntOrNull() ?: LIMIT else 0

    companion object {
        /** Quantas quedas seguidas bastam. */
        const val LIMIT = 2
    }
}
