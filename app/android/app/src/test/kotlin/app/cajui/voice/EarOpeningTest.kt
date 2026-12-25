package app.cajui.voice

import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertThrows
import org.junit.Assert.assertTrue
import org.junit.Rule
import org.junit.Test
import org.junit.rules.TemporaryFolder
import java.io.File

class EarOpeningTest {
    @get:Rule val folder = TemporaryFolder()

    private fun mark() = File(folder.root, "opening")

    /** O app que cai no meio: a marca fica, e um processo novo a encontra. */
    private fun crash() {
        runCatching { EarOpening(mark()).guard { error("queda") } }
    }

    @Test fun `abrir direito nao deixa marca`() {
        assertEquals(7, EarOpening(mark()).guard { 7 })
        assertFalse(mark().exists())
    }

    @Test fun `uma queda ainda tenta, duas seguidas nao`() {
        crash()
        assertTrue(EarOpening(mark()).isSafe)
        crash()
        assertFalse(EarOpening(mark()).isSafe)
        var opened = false
        assertThrows(IllegalStateException::class.java) {
            EarOpening(mark()).guard { opened = true }
        }
        assertFalse(opened)
    }

    @Test fun `abrir direito depois de uma queda zera a conta, e baixar de novo tambem`() {
        crash()
        EarOpening(mark()).guard { }
        crash()
        assertTrue(EarOpening(mark()).isSafe)
        crash()
        EarOpening(mark()).forget()
        assertTrue(EarOpening(mark()).isSafe)
    }

    @Test fun `marca ilegivel conta como queda`() {
        mark().writeText("lixo")
        assertFalse(EarOpening(mark()).isSafe)
    }
}
