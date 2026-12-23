package app.cajui.voice

/**
 * Quanto silêncio basta para dar a fala por terminada, pelo que já foi dito
 * (23/12/2026).
 *
 * Um prazo só servia mal aos dois lados: era espera à toa depois de "quanto
 * sobra neste mês" e pouco depois de "gastei cinquenta no…". O texto parcial
 * já diz em qual dos casos se está. Na dúvida, vale o prazo de sempre.
 */
object SpeechPause {
    /** A frase parece completa. */
    const val SHORT_MS = 450L

    /** Não dá para saber. */
    const val NORMAL_MS = 650L

    /** A frase parou no meio: a pessoa está procurando a palavra. */
    const val LONG_MS = 1_100L

    /** Quanto esperar em silêncio depois de [text]. */
    fun quietFor(text: String): Long {
        val phrase = text.lowercase().replace(PUNCTUATION, " ").trim()
        val words = phrase.split(SPACES).filter(String::isNotEmpty)
        return when {
            words.isEmpty() -> NORMAL_MS
            // Antes de tudo: "quanto eu gastei com" tem cara de pergunta, mas
            // ainda não acabou.
            words.last() in HANGING -> LONG_MS
            isComplete(phrase, words) -> SHORT_MS
            else -> NORMAL_MS
        }
    }

    private fun isComplete(phrase: String, words: List<String>): Boolean =
        phrase in ANSWERS ||
            (words.first() in ASKING && words.size >= FULL_QUESTION) ||
            SPENT.containsMatchIn(phrase)

    /** Com menos palavras que isto, a pergunta costuma continuar. */
    private const val FULL_QUESTION = 4

    private val SPACES = Regex("\\s+")
    private val PUNCTUATION = Regex("[?!.,;:](?=\\s|$)")

    /** Palavras que pedem outra depois, e as de quem está pensando. */
    private val HANGING = setOf(
        "e", "ou", "mas", "que", "porque", "se", "então", "aí", "tipo",
        "a", "o", "as", "os", "um", "uma", "de", "do", "da", "dos", "das",
        "em", "no", "na", "nos", "nas", "com", "sem", "para", "pra", "pro",
        "por", "pelo", "pela", "neste", "nesta", "nesse", "nessa", "deste",
        "desta", "meu", "minha", "mais", "é", "hum", "hã", "ah", "eh", "ahn",
    )

    private val ASKING = setOf(
        "quanto", "quantos", "quantas", "qual", "quais", "quando", "onde",
        "quem", "como", "posso",
    )

    /** O que se responde quando a Juju pergunta. */
    private val ANSWERS = setOf(
        "sim", "não", "pode", "pode sim", "não pode", "isso", "isso mesmo",
        "ok", "certo", "confirma", "cancela", "desfaz",
    )

    /** O gasto dito inteiro: o verbo, o valor e, por último, o lugar. */
    private val SPENT = Regex(
        "^(?:eu )?(?:gastei|paguei|comprei) .*\\d.* (?:no|na|em|com|de) \\p{L}{3,}$",
    )
}
