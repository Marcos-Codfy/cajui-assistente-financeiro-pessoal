package app.cajui.voice

/**
 * O texto do reconhecedor próprio, do jeito que a conversa espera.
 *
 * O modelo pontua pela entonação, e um "não" curto às vezes vira "Não?". O
 * servidor não aceita pergunta como resposta a uma confirmação, e está
 * certo: quem tira a dúvida é este lado, que sabe que veio de fala.
 */
object EarText {
    /** Até aqui, é resposta curta, e não pergunta. */
    private const val SHORT = 2

    private val SPACES = Regex("\\s+")
    private val END = charArrayOf('.', '?', '!', ',', ' ')

    /** [raw] sem sobra de espaço, e sem pontuação quando é resposta curta. */
    fun clean(raw: String): String {
        val text = raw.trim().replace(SPACES, " ")
        val words = text.split(' ').count { word -> word.any(Char::isLetterOrDigit) }
        return when {
            words == 0 -> ""
            words <= SHORT -> text.trimEnd(*END)
            else -> text
        }
    }
}
