package app.cajui.juju

/**
 * Em que pedaços a fala vai para o modelo (06/12/2026).
 *
 * O primeiro som só sai quando o primeiro pedaço inteiro foi gerado. Uma
 * frase longa ("Neste mês ainda sobram mil duzentos e quarenta reais e
 * cinquenta centavos, e faltam pagar a luz.") prende a voz por mais de um
 * segundo. Cortada na primeira vírgula (ou dois-pontos), a primeira parte sai bem antes, e
 * o resto é gerado enquanto ela toca. A vírgula fica no pedaço: o modelo
 * faz a entonação de quem vai continuar, e a emenda não se ouve.
 *
 * Do segundo pedaço em diante, quem corta é o próprio sherpa-onnx, frase a
 * frase.
 */
object SpokenPieces {

    /** Primeira frase com menos que isto vai inteira. */
    const val LONG = 40

    /** A vírgula só corta depois deste tanto: "Oi, ..." não vira pedaço. */
    const val MIN_HEAD = 12

    /** Onde a voz já faz uma pausa natural: vírgula, dois-pontos, ponto e vírgula. */
    private val PAUSES = listOf(", ", ": ", "; ")

    private val sentenceEnd = Regex("[.!?]\\s")

    fun of(text: String): List<String> {
        val clean = text.trim()
        if (clean.isEmpty()) return emptyList()
        val end = sentenceEnd.find(clean)?.range?.first?.plus(1) ?: clean.length
        val comma = PAUSES.map { clean.indexOf(it, MIN_HEAD) }.filter { it >= 0 }.minOrNull() ?: -1
        val cut = when {
            end >= LONG && comma in MIN_HEAD until end -> comma + 1
            end < clean.length -> end
            else -> return listOf(clean)
        }
        val rest = clean.substring(cut).trim()
        return if (rest.isEmpty()) listOf(clean) else listOf(clean.substring(0, cut), rest)
    }
}
