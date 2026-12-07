package app.cajui.voice

import org.junit.Assert.assertFalse
import org.junit.Assert.assertTrue
import org.junit.Test

/** Quando a voz do microfone conta como alguém falando (BL-141, 07/12/2026). */
class VoiceRunTest {

    @Test
    fun `fala seguida de uns 0,4 s conta`() {
        val run = VoiceRun()
        repeat(12) { assertFalse(run.add(0.9f)) }
        assertTrue(run.add(0.9f))
    }

    @Test
    fun `janela alta sozinha, entre baixas, nunca chega`() {
        val run = VoiceRun()
        repeat(100) { assertFalse(run.add(if (it % 2 == 0) 0.95f else 0.1f)) }
    }

    @Test
    fun `eco perto do limite comum nao conta`() {
        val run = VoiceRun()
        repeat(100) { assertFalse(run.add(0.6f)) }
    }
}
