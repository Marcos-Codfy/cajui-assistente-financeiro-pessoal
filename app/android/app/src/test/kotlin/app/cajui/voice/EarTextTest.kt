package app.cajui.voice

import org.junit.Assert.assertEquals
import org.junit.Test

/** O texto do reconhecedor próprio (24/12/2026). */
class EarTextTest {
    @Test
    fun `nao dito com entonacao de pergunta continua sendo nao`() {
        assertEquals("Não", EarText.clean(" Não? "))
        assertEquals("Pode confirmar", EarText.clean("Pode confirmar."))
    }

    @Test
    fun `pergunta e valor ficam como vieram`() {
        assertEquals("Quanto eu tenho agora?", EarText.clean("Quanto  eu tenho agora?"))
        assertEquals("Gastei R$ 127,50 no posto.", EarText.clean("Gastei R$ 127,50 no posto."))
    }

    @Test
    fun `so pontuacao nao e fala`() {
        assertEquals("", EarText.clean(" . "))
        assertEquals("", EarText.clean(""))
    }
}
