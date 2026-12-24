package app.cajui.voice

import kotlin.math.PI
import kotlin.math.sin
import org.junit.Assert.assertEquals
import org.junit.Assert.assertTrue
import org.junit.Test

class VoiceLevelTest {
    private fun tone(peak: Int): ByteArray {
        val pcm = ByteArray(1600)
        for (i in 0 until 800) {
            val sample = (peak * sin(2 * PI * 200 * i / 16_000)).toInt()
            pcm[i * 2] = sample.toByte()
            pcm[i * 2 + 1] = (sample shr 8).toByte()
        }
        return pcm
    }

    @Test
    fun `silencio e pedaco vazio valem zero`() {
        assertEquals(0f, VoiceLevel.of(ByteArray(1600), 1600), 0f)
        assertEquals(0f, VoiceLevel.of(ByteArray(0), 0), 0f)
    }

    @Test
    fun `barulho de sala nao passa por voz, e voz de conversa passa`() {
        assertTrue(VoiceLevel.of(tone(120), 1600) < SpeechEnd.LOUD)
        assertTrue(VoiceLevel.of(tone(1600), 1600) > SpeechEnd.LOUD)
    }

    @Test
    fun `som no talo nao passa de um`() {
        assertEquals(1f, VoiceLevel.of(tone(32_000), 1600), 0f)
    }
}
