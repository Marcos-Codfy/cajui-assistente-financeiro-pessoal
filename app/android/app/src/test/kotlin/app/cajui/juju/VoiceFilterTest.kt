package app.cajui.juju

import org.junit.Assert.assertEquals
import org.junit.Assert.assertTrue
import org.junit.Test
import kotlin.math.PI
import kotlin.math.abs
import kotlin.math.sin
import kotlin.math.sqrt

/**
 * O tratamento da fala (06/12/2026): o ronco e o deslocamento do modelo
 * int8 saem, a voz passa sem distorção, e nada passa do teto.
 */
class VoiceFilterTest {

    private val rate = 24_000

    private fun rms(x: FloatArray, from: Int = 0): Double =
        sqrt(x.drop(from).sumOf { (it * it).toDouble() } / (x.size - from))

    @Test
    fun `o deslocamento continuo some`() {
        val samples = FloatArray(rate) { 0.025f }
        VoiceFilter(rate).process(samples)
        // Depois de assentar, o que sobra do deslocamento é quase nada.
        assertTrue(rms(samples, from = rate / 2) < 0.001)
    }

    @Test
    fun `o ronco de 10 Hz cai e a voz em 300 Hz passa com o ganho`() {
        fun tone(hz: Double) = FloatArray(rate) { (0.1 * sin(2 * PI * hz * it / rate)).toFloat() }
        val hum = tone(10.0).also { VoiceFilter(rate).process(it) }
        val voice = tone(300.0).also { VoiceFilter(rate).process(it) }
        val input = 0.1 / sqrt(2.0)
        assertTrue("ronco ${rms(hum, rate / 2)}", rms(hum, rate / 2) < input * 0.1)
        assertEquals(input * VoiceFilter.GAIN, rms(voice, rate / 2), input * 0.15)
    }

    @Test
    fun `o apito de 4800 e 9600 Hz some, e a voz em 3000 e 6000 Hz passa`() {
        fun tone(hz: Double) = FloatArray(rate) { (0.05 * sin(2 * PI * hz * it / rate)).toFloat() }
        val input = 0.05 / sqrt(2.0) * VoiceFilter.GAIN
        for (hz in VoiceFilter.WHINE_HZ) {
            val out = tone(hz).also { VoiceFilter(rate).process(it) }
            assertTrue("apito $hz: ${rms(out, rate / 2)}", rms(out, rate / 2) < input * 0.05)
        }
        for (hz in listOf(3_000.0, 6_000.0)) {
            val out = tone(hz).also { VoiceFilter(rate).process(it) }
            assertEquals("voz $hz", input, rms(out, rate / 2), input * 0.05)
        }
    }

    @Test
    fun `abaixo do joelho o som passa igual, acima nunca passa de 1`() {
        assertEquals(0.5f, VoiceFilter.limit(0.5f), 0f)
        assertEquals(-0.79f, VoiceFilter.limit(-0.79f), 0f)
        for (x in listOf(0.81f, 1.2f, 3f, 50f)) {
            val y = VoiceFilter.limit(x)
            assertTrue("$x vira $y", y > VoiceFilter.KNEE && y <= 1f)
            assertEquals(-y, VoiceFilter.limit(-x), 0f)
        }
    }

    @Test
    fun `comeca em rampa, sem estalo`() {
        val samples = FloatArray(rate / 10) { 0.2f }
        VoiceFilter(rate).process(samples)
        assertTrue(abs(samples[0]) < 0.01f)
    }

    @Test
    fun `voz limpa (Piper) sai 10 por cento mais alta e so o pico raro e arredondado`() {
        // A fala da Cla chega com pico perto de 0,9: com +10%, só o que passa
        // de 0,95 é tocado; todo o resto sai igual ao modelo, 1,1 vez mais alto.
        val input = FloatArray(rate) { (0.9 * sin(2 * PI * 300.0 * it / rate)).toFloat() }
        val out = input.copyOf().also { VoiceFilter(rate, VoiceTuning.CLEAN).process(it) }
        val fade = rate * VoiceFilter.FADE_MS / 1000
        for (i in fade until rate) {
            val raised = input[i] * 1.1f
            if (abs(raised) <= 0.95f) assertEquals("amostra $i", raised, out[i], 1e-6f)
            else assertTrue("pico $i passou do teto: ${out[i]}", abs(out[i]) < 1f)
        }
    }

    @Test
    fun `com o tratamento da Dora, a fala alta da Cla seria amassada`() {
        // É o defeito de 09/12/2026: o ganho de 3 levava o pico a 2,7.
        val input = FloatArray(rate) { (0.9 * sin(2 * PI * 300.0 * it / rate)).toFloat() }
        val out = input.copyOf().also { VoiceFilter(rate, VoiceTuning.KOKORO).process(it) }
        val squashed = (rate / 2 until rate).count { abs(out[it] / VoiceFilter.GAIN - input[it]) > 0.01f }
        assertTrue("amassadas: $squashed", squashed > rate / 10)
    }
}
