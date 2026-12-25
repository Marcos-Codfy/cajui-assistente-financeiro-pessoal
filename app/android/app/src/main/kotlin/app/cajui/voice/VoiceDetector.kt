package app.cajui.voice

import com.k2fsa.sherpa.onnx.SileroVadModelConfig
import com.k2fsa.sherpa.onnx.VadModelConfig

/** O detector de voz Silero, que vem no APK e roda sem internet. */
object VoiceDetector {
    /** Como ele é aberto; quem usa decide o limite de cada janela. */
    fun config() = VadModelConfig(
        sileroVadModelConfig = SileroVadModelConfig(
            model = "silero_vad.onnx",
            threshold = VoiceRun.THRESHOLD,
            minSilenceDuration = 0.25f,
            minSpeechDuration = 0.25f,
            windowSize = Microphone.WINDOW,
        ),
        sampleRate = EarTurn.RATE,
        numThreads = 1,
    )
}
