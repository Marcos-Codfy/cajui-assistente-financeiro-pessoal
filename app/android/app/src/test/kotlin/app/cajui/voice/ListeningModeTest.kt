package app.cajui.voice

import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertTrue
import org.junit.Test

/** De que jeito ouvir em cada aparelho (24/12/2026). */
class ListeningModeTest {

    @Test
    fun `som pronto que nunca rendeu palavras e trocado no primeiro silencio`() {
        val mode = ListeningMode()
        mode.started(fed = true, now = 0)
        assertTrue(mode.shouldSwitch())
        assertFalse("não volta a tentar", mode.wantsFeed)
    }

    @Test
    fun `do jeito do reconhecedor, silencio e so silencio`() {
        val mode = ListeningMode()
        mode.started(fed = false, now = 0)
        mode.level(0.9f, 100)
        assertFalse(mode.shouldSwitch())
        assertTrue(mode.wantsFeed)
    }

    @Test
    fun `onde o som pronto ja funcionou, ficar calado nao traz os apitos`() {
        val mode = ListeningMode(proven = true)
        mode.started(fed = true, now = 0)
        mode.level(0.1f, 100)
        assertFalse(mode.shouldSwitch())
        assertTrue(mode.wantsFeed)
    }

    @Test
    fun `onde ja funcionou, voz que nao vira texto troca o jeito`() {
        val mode = ListeningMode(proven = true)
        mode.started(fed = true, now = 0)
        mode.level(0.8f, 100)
        assertTrue(mode.shouldSwitch())
    }

    @Test
    fun `onde ja funcionou, o erro de quem recusa o som troca o jeito`() {
        val mode = ListeningMode(proven = true)
        mode.started(fed = true, now = 0)
        assertFalse(mode.shouldSwitch(blamesFeed = false))
        assertTrue(mode.shouldSwitch(blamesFeed = true))
    }

    @Test
    fun `a prova e guardada uma vez so, e so com som pronto`() {
        var saved = 0
        val mode = ListeningMode { saved++ }
        mode.started(fed = false, now = 0)
        mode.words()
        assertEquals(0, saved)
        mode.started(fed = true, now = 0)
        mode.words()
        mode.words()
        assertEquals(1, saved)
        assertFalse(mode.shouldSwitch())
    }

    @Test
    fun `falou e nada virou texto, 3 s depois da voz esta travado`() {
        val mode = ListeningMode()
        mode.started(fed = true, now = 0)
        mode.level(0.6f, 1_000)
        mode.level(0.6f, 2_000)
        assertFalse(mode.isStuck(3_999))
        assertTrue(mode.isStuck(4_000))
    }

    @Test
    fun `reconhecedor mudo tem limite, mesmo sem voz nenhuma`() {
        val trial = ListeningMode()
        trial.started(fed = true, now = 0)
        assertFalse(trial.isStuck(7_999))
        assertTrue(trial.isStuck(8_000))

        val own = ListeningMode()
        own.started(fed = false, now = 0)
        assertFalse(own.isStuck(19_999))
        assertTrue(own.isStuck(20_000))
    }

    @Test
    fun `com palavras chegando, frase longa nunca e travamento`() {
        val mode = ListeningMode()
        mode.started(fed = true, now = 0)
        mode.level(0.8f, 500)
        mode.words()
        assertFalse(mode.isStuck(60_000))
    }

    @Test
    fun `cada escuta comeca do zero`() {
        val mode = ListeningMode(proven = true)
        mode.started(fed = true, now = 0)
        mode.level(0.8f, 100)
        mode.words()
        mode.started(fed = true, now = 30_000)
        assertFalse(mode.isStuck(31_000))
        assertFalse(mode.shouldSwitch())
    }
}
