package app.cajui.juju

/** Um trecho dito de um fôlego só, e o descanso até o próximo. */
data class SpokenPiece(val text: String, val restMs: Int)

/**
 * Em que trechos a fala vai para o modelo, e onde ela respira.
 *
 * Nasceu para o primeiro som sair logo (06/12/2026): ele só toca quando o
 * primeiro trecho inteiro foi gerado, então a frase longa é cortada na
 * primeira vírgula. A vírgula fica no trecho: o modelo faz a entonação de
 * quem vai continuar.
 *
 * Em 23/12/2026 passou a cuidar também do ritmo. O modelo emenda as frases
 * com 0,08 a 0,15 s entre elas; a pessoa que emprestou a voz descansa de
 * 0,2 a 0,46 s. Sem esse descanso, a resposta mais longa soava como leitura
 * de robô. Agora cada trecho cabe num fôlego, e o silêncio depois dele
 * depende da pontuação, como na fala.
 */
object SpokenPieces {

    /** Primeira frase com menos que isto vai inteira. */
    const val LONG = 40

    /** Na primeira frase, a vírgula só corta depois deste tanto: "Oi, ...". */
    const val MIN_HEAD = 12

    /** Nas outras, cada lado do corte tem ao menos isto. */
    const val MIN_BREATH = 25

    /** O descanso no fim da frase; o modelo já deixa uns 0,15 s dele. */
    const val SENTENCE_MS = 260

    /** Depois de uma pergunta se espera um pouco mais. */
    const val QUESTION_MS = 320

    /** Dois-pontos e ponto e vírgula: a pessoa espera o que vem. */
    const val COLON_MS = 200

    /** Vírgula: só o tempo de tomar ar. */
    const val COMMA_MS = 120

    private val sentenceEnd = Regex("(?<=[.!?])\\s+")
    private val clauseEnd = Regex("[,;:]\\s+")

    /**
     * Os trechos de [text]. Com [opening], é o começo da fala, e o primeiro
     * corte vem mais cedo, para o som não demorar.
     */
    fun of(text: String, opening: Boolean = true): List<SpokenPiece> =
        text.trim().split(sentenceEnd).filter { it.isNotBlank() }
            .flatMapIndexed { index, sentence -> breaths(sentence, opening && index == 0) }
            .map { SpokenPiece(it, restAfter(it)) }

    /** Quanto se descansa depois de [text], pela pontuação do fim dele. */
    fun restAfter(text: String): Int = when (text.trimEnd().lastOrNull()) {
        ',' -> COMMA_MS
        ':', ';' -> COLON_MS
        '?' -> QUESTION_MS
        else -> SENTENCE_MS
    }

    private fun breaths(sentence: String, opening: Boolean): List<String> {
        val pieces = mutableListOf<String>()
        var start = 0
        for (mark in clauseEnd.findAll(sentence)) {
            val early = opening && pieces.isEmpty() && sentence.length >= LONG
            val before = mark.range.first - start
            val after = sentence.length - mark.range.last - 1
            val fits = if (early) before >= MIN_HEAD else before >= MIN_BREATH && after >= MIN_BREATH
            if (!fits) continue
            pieces += sentence.substring(start, mark.range.first + 1)
            start = mark.range.last + 1
        }
        return pieces + sentence.substring(start)
    }
}
