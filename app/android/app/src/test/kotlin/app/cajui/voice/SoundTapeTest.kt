package app.cajui.voice

import org.junit.Assert.assertArrayEquals
import org.junit.Assert.assertEquals
import org.junit.Test

class SoundTapeTest {
    @Test
    fun `cresce sem perder nem trocar som`() {
        val tape = SoundTape()
        for (i in 0 until 400) tape.add(FloatArray(512) { i.toFloat() })
        assertEquals(400 * 512, tape.size)
        assertArrayEquals(FloatArray(512) { 399f }, tape.from(399 * 512), 0f)
        assertEquals(0, tape.from(tape.size + 10).size)
    }
}
