package app.cajui.voice

import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertThrows
import org.junit.Assert.assertTrue
import org.junit.Rule
import org.junit.Test
import org.junit.rules.TemporaryFolder
import java.io.File
import java.io.IOException
import java.security.MessageDigest

class EarDownloadTest {
    @get:Rule val folder = TemporaryFolder()

    private val good = mapOf("a.onnx" to "modelo inteiro", "tokens.txt" to "a b c")
    private val files = good.map { (name, text) ->
        val sum = MessageDigest.getInstance("SHA-256").digest(text.toByteArray())
        EarFile(name, text.length.toLong(), sum.joinToString("") { "%02x".format(it) })
    }

    private fun from(served: Map<String, String>) =
        EarDownload(files) { name -> served[name]?.byteInputStream() ?: throw IOException(name) }

    @Test fun `os arquivos testados entram, e o andamento so cresce ate 99`() {
        val dir = File(folder.root, "modelo")
        val steps = mutableListOf<Int>()
        from(good).into(dir, steps::add)
        assertTrue(from(good).isIn(dir))
        assertEquals("a b c", File(dir, "tokens.txt").readText())
        assertEquals(steps.sorted(), steps)
        assertEquals(99, steps.last())
    }

    @Test fun `arquivo trocado, cortado, maior ou ausente e recusado, e o que ja estava la fica`() {
        val dir = File(folder.root, "modelo")
        from(good).into(dir) {}
        for (bad in listOf("modelo trocado", "modelo", "modelo inteiro e mais", null)) {
            val served = good.toMutableMap().apply { if (bad == null) remove("a.onnx") else put("a.onnx", bad) }
            assertThrows(Exception::class.java) { from(served).into(dir) {} }
            assertEquals("modelo inteiro", File(dir, "a.onnx").readText())
        }
    }

    @Test fun `modelo de outro tamanho, ja guardado por versao antiga, nao vale`() {
        val dir = folder.newFolder("modelo")
        good.forEach { (name, text) -> File(dir, name).writeText(text) }
        assertTrue(from(good).isIn(dir))
        File(dir, "a.onnx").writeText("outro")
        assertFalse(from(good).isIn(dir))
    }
}
