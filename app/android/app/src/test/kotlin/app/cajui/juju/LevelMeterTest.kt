package app.cajui.juju

import org.junit.Assert.assertEquals
import org.junit.Assert.assertNull
import org.junit.Assert.assertTrue
import org.junit.Test
import kotlin.math.PI
import kotlin.math.sin

/** O volume que faz o orbe pulsar com a voz dela (BL-143, 07/12/2026). */
class LevelMeterTest {

    private val frame = 480

    @Test
    fun `um volume a cada tres quadros, nunca no meio`() {
        val meter = LevelMeter(frame)
        val quiet = FloatArray(frame)
        assertNull(meter.add(quiet, 0, frame))
        assertNull(meter.add(quiet, 0, frame))
        assertEquals(0f, meter.add(quiet, 0, frame)!!, 0f)
    }

    @Test
    fun `fala alta chega perto de 1 e nunca passa`() {
        val meter = LevelMeter(frame)
        val loud = FloatArray(frame) { (0.9 * sin(2 * PI * 200 * it / 24_000)).toFloat() }
        repeat(2) { meter.add(loud, 0, frame) }
        assertEquals(1f, meter.add(loud, 0, frame)!!, 0f)
    }

    @Test
    fun `fala baixa fica no meio do caminho`() {
        val meter = LevelMeter(frame)
        val soft = FloatArray(frame) { (0.1 * sin(2 * PI * 200 * it / 24_000)).toFloat() }
        repeat(2) { meter.add(soft, 0, frame) }
        val level = meter.add(soft, 0, frame)!!
        assertTrue("volume $level", level in 0.2f..0.4f)
    }
}
