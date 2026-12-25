package app.cajui.voice

import org.junit.Assert.assertNull
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertTrue
import org.junit.Test

/** Quando a pessoa terminou de falar (BL-142, 07/12/2026). */
class SpeechEndTest {

    @Test
    fun `sem nenhuma palavra, nunca fecha, quem decide e o reconhecedor`() {
        val end = SpeechEnd(0)
        end.level(0.1f, 0)
        assertFalse(end.done(10_000))
    }

    @Test
    fun `sem saber se a frase acabou, 0,65 s de silencio fecha`() {
        val end = SpeechEnd(0)
        end.partial("quanto sobra", 1_000)
        end.level(0.7f, 1_200)
        assertFalse(end.done(1_849))
        assertTrue(end.done(1_850))
    }

    @Test
    fun `voz alta ou texto novo adiam o fim, barulho baixo nao`() {
        val end = SpeechEnd(0)
        end.partial("quanto", 0)
        end.level(0.2f, 600)
        assertTrue("barulho baixo não conta como voz", end.done(650))
        end.partial("quanto sobra", 650)
        end.level(0.6f, 1_000)
        assertFalse("voz alta adia", end.done(1_600))
        assertTrue(end.done(1_650))
    }

    @Test
    fun `frase completa fecha antes, frase no meio espera mais`() {
        val complete = SpeechEnd(0)
        complete.partial("quanto sobra neste mês", 0)
        assertFalse(complete.done(449))
        assertTrue(complete.done(450))

        val hanging = SpeechEnd(0)
        hanging.partial("gastei 50 no", 0)
        assertFalse(hanging.done(1_099))
        assertTrue(hanging.done(1_100))
    }

    @Test
    fun `o mesmo texto repetido nao adia o fim`() {
        val end = SpeechEnd(0)
        end.partial("quanto sobra", 0)
        end.partial("quanto sobra", 600)
        assertTrue(end.done(650))
    }

    @Test
    fun `texto parcial vazio nao conta como palavra`() {
        val end = SpeechEnd(0)
        end.partial("  ", 0)
        assertFalse(end.done(5_000))
    }

    @Test
    fun `resultado final vazio nao joga fora o que ja foi ouvido`() {
        val end = SpeechEnd(0)
        assertNull(end.settle(null))
        end.partial("qual e o meu saldo", 0)
        assertEquals("qual e o meu saldo", end.settle(null))
        assertEquals("qual e o meu saldo", end.settle(" "))
        assertEquals("Qual o saldo?", end.settle("Qual o saldo?"))
    }

    @Test
    fun `lugar barulhento nao segura a frase para sempre`() {
        val end = SpeechEnd(0)
        end.partial("quanto sobra", 0)
        for (at in 100..2_900 step 100) end.level(0.9f, at.toLong())
        assertFalse(end.done(2_999))
        assertTrue(end.done(3_000))
    }

    @Test
    fun `texto final que nunca chega tem prazo de 2 s`() {
        val end = SpeechEnd(0)
        end.partial("quanto sobra neste mês", 0)
        assertEquals(SpeechEnd.Next.WAIT, end.next(449))
        assertEquals("pede o texto final uma vez", SpeechEnd.Next.CLOSE, end.next(450))
        assertEquals(SpeechEnd.Next.WAIT, end.next(2_449))
        assertEquals(SpeechEnd.Next.GIVE_UP, end.next(2_450))
        assertEquals("quanto sobra neste mês", end.settle(null))
    }

    @Test
    fun `reconhecedor mudo tem prazo de 12 s, mesmo com voz no microfone`() {
        val end = SpeechEnd(1_000)
        end.level(0.9f, 12_000)
        assertEquals(SpeechEnd.Next.WAIT, end.next(12_999))
        assertEquals(SpeechEnd.Next.GIVE_UP, end.next(13_000))
        assertNull(end.settle(null))
    }
}
