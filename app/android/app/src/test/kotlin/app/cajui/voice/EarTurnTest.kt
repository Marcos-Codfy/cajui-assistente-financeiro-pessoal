package app.cajui.voice

import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertTrue
import org.junit.Test

/** A vez de quem fala, no reconhecedor próprio (24/12/2026). Janelas de 32 ms. */
class EarTurnTest {
    private val size = Microphone.WINDOW

    /** Passa [count] janelas e devolve em qual delas a escuta acabou, ou -1. */
    private fun EarTurn.feed(probability: Float, count: Int): Int {
        for (i in 1..count) {
            if (window(probability, size) != EarTurn.Verdict.LISTEN) return i
        }
        return -1
    }

    @Test
    fun `ninguem falou em 10 s, e nada, nao e frase vazia`() {
        val turn = EarTurn()
        assertEquals(-1, turn.feed(0.1f, 312))
        assertEquals(EarTurn.Verdict.NOBODY, turn.window(0.1f, size))
    }

    @Test
    fun `um clique nao e voz, e um sim curto e`() {
        val turn = EarTurn()
        turn.feed(0.9f, 3)
        turn.feed(0.1f, 5)
        assertFalse(turn.hasVoice)
        turn.feed(0.9f, 4)
        assertTrue(turn.hasVoice)
    }

    @Test
    fun `calou, a frase completa fecha antes da que parou no meio`() {
        fun silenceAfter(text: String): Int {
            val turn = EarTurn()
            turn.feed(0.9f, 30)
            turn.text = text
            return turn.feed(0.1f, 100) * 32
        }
        val complete = silenceAfter("Quanto eu tenho agora?")
        val hanging = silenceAfter("Gastei 50 no")
        assertTrue("$complete ms", complete in 700..740)
        assertTrue("$hanging ms", hanging in 1_350..1_390)
    }

    @Test
    fun `respirar no meio nao corta a frase`() {
        val turn = EarTurn()
        turn.feed(0.9f, 30)
        assertEquals(-1, turn.feed(0.1f, 18))
        assertEquals(-1, turn.feed(0.9f, 30))
    }

    @Test
    fun `voz sem fim fecha em 30 s`() {
        val turn = EarTurn()
        assertEquals(938, turn.feed(0.9f, 2_000))
    }

    @Test
    fun `o som comeca um respiro antes da voz, e nunca antes do inicio`() {
        val late = EarTurn()
        late.feed(0.1f, 50)
        late.feed(0.9f, 10)
        assertEquals(50 * size - EarTurn.LEAD, late.start)
        assertEquals(60 * size, late.lastVoice)

        val early = EarTurn()
        early.feed(0.9f, 10)
        assertEquals(0, early.start)
    }
}
