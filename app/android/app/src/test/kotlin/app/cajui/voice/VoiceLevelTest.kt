package app.cajui.voice

import kotlin.math.PI
import kotlin.math.sin
import org.junit.Assert.assertEquals
import org.junit.Assert.assertTrue
import org.junit.Test

class VoiceLevelTest {
    private fun tone(peak: Int) = FloatArray(800) { i ->
        (peak * sin(2 * PI * 200 * i / 16_000) / 32_768).toFloat()
    }

    @Test
    fun `silencio e pedaco vazio valem zero`() {
        assertEquals(0f, VoiceLevel.of(FloatArray(800)), 0f)
        assertEquals(0f, VoiceLevel.of(FloatArray(0)), 0f)
    }

    @Test
    fun `barulho de sala nao passa por voz, e voz de conversa passa`() {
        assertTrue(VoiceLevel.of(tone(120)) < SpeechEnd.LOUD)
        assertTrue(VoiceLevel.of(tone(1600)) > SpeechEnd.LOUD)
    }

    @Test
    fun `som no talo nao passa de um`() {
        assertEquals(1f, VoiceLevel.of(tone(32_000)), 0f)
    }
}
