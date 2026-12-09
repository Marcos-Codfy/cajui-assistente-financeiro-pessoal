package app.cajui.voice

import org.junit.Assert.assertFalse
import org.junit.Assert.assertTrue
import org.junit.Test

/** Quando a pessoa terminou de falar (BL-142, 07/12/2026). */
class SpeechEndTest {

    @Test
    fun `sem nenhuma palavra, nunca fecha, quem decide e o reconhecedor`() {
        val end = SpeechEnd()
        end.level(0.1f, 0)
        assertFalse(end.done(10_000))
    }

    @Test
    fun `0,65 s de silencio depois da ultima palavra fecha`() {
        val end = SpeechEnd()
        end.partial("quanto sobra", 1_000)
        end.level(0.7f, 1_200)
        assertFalse(end.done(1_849))
        assertTrue(end.done(1_850))
    }

    @Test
    fun `voz alta ou texto novo adiam o fim, barulho baixo nao`() {
        val end = SpeechEnd()
        end.partial("quanto", 0)
        end.level(0.2f, 600)
        assertTrue("barulho baixo não conta como voz", end.done(650))
        end.partial("quanto sobra neste", 650)
        end.level(0.6f, 1_000)
        assertFalse("voz alta adia", end.done(1_600))
        assertTrue(end.done(1_650))
    }

    @Test
    fun `texto parcial vazio nao conta como palavra`() {
        val end = SpeechEnd()
        end.partial("  ", 0)
        assertFalse(end.done(5_000))
    }
}
