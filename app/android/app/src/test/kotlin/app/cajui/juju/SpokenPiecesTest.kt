package app.cajui.juju

import org.junit.Assert.assertEquals
import org.junit.Test

/** Em que pedaços a fala vai para o modelo (06/12/2026). Textos fictícios. */
class SpokenPiecesTest {

    @Test
    fun `primeira frase longa corta na primeira virgula, com a virgula`() {
        val text = "Neste mês ainda sobram mil e duzentos reais, e faltam pagar a luz. " +
            "Os detalhes estão na tela."
        assertEquals(
            listOf(
                "Neste mês ainda sobram mil e duzentos reais,",
                "e faltam pagar a luz. Os detalhes estão na tela.",
            ),
            SpokenPieces.of(text),
        )
    }

    @Test
    fun `dois-pontos tambem corta`() {
        assertEquals(
            listOf("Sobra do mês até agora:", "mil e duzentos reais e setenta centavos."),
            SpokenPieces.of("Sobra do mês até agora: mil e duzentos reais e setenta centavos."),
        )
    }

    @Test
    fun `primeira frase curta vai sozinha, e o resto junto`() {
        assertEquals(
            listOf("Lancei doze reais.", "Os detalhes estão na tela."),
            SpokenPieces.of("Lancei doze reais. Os detalhes estão na tela."),
        )
    }

    @Test
    fun `virgula colada no comeco nao corta`() {
        assertEquals(listOf("Oi, tudo certo."), SpokenPieces.of("Oi, tudo certo."))
    }

    @Test
    fun `texto vazio nao gera pedaço`() {
        assertEquals(emptyList<String>(), SpokenPieces.of("   "))
    }
}
