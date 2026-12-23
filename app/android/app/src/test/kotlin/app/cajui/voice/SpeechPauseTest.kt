package app.cajui.voice

import org.junit.Assert.assertEquals
import org.junit.Test

/** Quanto silêncio cada frase pede para ser dada por terminada. */
class SpeechPauseTest {

    private fun expect(quiet: Long, vararg phrases: String) = phrases.forEach {
        assertEquals("\"$it\"", quiet, SpeechPause.quietFor(it))
    }

    @Test
    fun `pergunta inteira, gasto com lugar e resposta curta esperam pouco`() = expect(
        SpeechPause.SHORT_MS,
        "Quanto sobra neste mês?",
        "quais contas vencem amanhã",
        "gastei 50 reais na padaria",
        "Paguei R$ 120,50 no mercado",
        "sim",
        "Pode.",
    )

    @Test
    fun `frase que para em conectivo ou hesitacao espera mais`() = expect(
        SpeechPause.LONG_MS,
        "gastei 50 reais no",
        "quanto eu gastei com",
        "paguei a luz e",
        "quanto sobra se eu comprar um",
        "lança hum",
    )

    @Test
    fun `na duvida, o prazo de sempre`() = expect(
        SpeechPause.NORMAL_MS,
        "",
        "   ",
        "quanto sobra",
        "gastei 50",
        "gastei na padaria",
        "pode cancelar",
        "?",
    )
}
