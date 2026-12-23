package app.cajui.juju

import org.junit.Assert.assertEquals
import org.junit.Assert.assertTrue
import org.junit.Test

/** Em que trechos a fala vai para o modelo, e onde respira. Textos fictícios. */
class SpokenPiecesTest {

    private fun texts(text: String, opening: Boolean = true) =
        SpokenPieces.of(text, opening).map { it.text }

    @Test
    fun `primeira frase longa corta na primeira virgula, com a virgula`() {
        assertEquals(
            listOf(
                "Neste mês ainda sobram mil e duzentos reais,",
                "e faltam pagar a luz.",
                "Os detalhes estão na tela.",
            ),
            texts(
                "Neste mês ainda sobram mil e duzentos reais, e faltam pagar a luz. " +
                    "Os detalhes estão na tela.",
            ),
        )
    }

    @Test
    fun `dois-pontos tambem corta`() {
        assertEquals(
            listOf("Sobra do mês até agora:", "mil e duzentos reais e setenta centavos."),
            texts("Sobra do mês até agora: mil e duzentos reais e setenta centavos."),
        )
    }

    @Test
    fun `virgula colada no comeco nao corta`() {
        assertEquals(listOf("Oi, tudo certo."), texts("Oi, tudo certo."))
    }

    @Test
    fun `fora do comeco, so corta onde os dois lados enchem um folego`() {
        assertEquals(
            listOf("O que mais pesa é a fatura do cartão,", "que já venceu, então eu começaria por ela."),
            texts("O que mais pesa é a fatura do cartão, que já venceu, então eu começaria por ela.", opening = false),
        )
        assertEquals(
            listOf("Arroz, feijão e café somaram pouco."),
            texts("Arroz, feijão e café somaram pouco.", opening = false),
        )
    }

    @Test
    fun `o descanso segue a pontuacao, e o da frase e maior que o da virgula`() {
        val rests = SpokenPieces.of("Quer que eu anote? Se pagar tudo o que está aberto, sobra pouco para a viagem.")
            .map { it.restMs }
        assertEquals(
            listOf(SpokenPieces.QUESTION_MS, SpokenPieces.COMMA_MS, SpokenPieces.SENTENCE_MS),
            rests,
        )
        assertTrue(SpokenPieces.COMMA_MS < SpokenPieces.SENTENCE_MS)
    }

    @Test
    fun `nada do texto se perde nos cortes`() {
        val text = "Dá, sim: a conta fecha com folga, mas eu esperaria a fatura vencer. Combinado?"
        assertEquals(text, texts(text).joinToString(" "))
    }

    @Test
    fun `texto vazio nao gera trecho`() {
        assertEquals(emptyList<SpokenPiece>(), SpokenPieces.of("   "))
    }
}
