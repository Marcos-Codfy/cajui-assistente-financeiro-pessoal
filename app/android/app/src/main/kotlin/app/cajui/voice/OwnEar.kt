package app.cajui.voice

import android.content.Context
import android.os.Handler
import android.os.Looper
import com.k2fsa.sherpa.onnx.Vad

/**
 * Ouvir sem depender do reconhecedor do celular (24/12/2026).
 *
 * O Cajui abre o microfone, o detector de voz diz quando a pessoa começou e
 * parou, e o modelo do [EarBundle] escreve. Enquanto ela fala, o que já se
 * ouviu é transcrito de tempos em tempos, e é isso que aparece na legenda.
 * O som fica na memória só até virar texto: nada é gravado nem enviado.
 */
class OwnEar(
    private val context: Context,
    private val heard: Heard,
) : Ear {

    private val main = Handler(Looper.getMainLooper())
    private val bundle = EarBundle(context)
    private var hearing: Hearing? = null

    override fun listen() {
        stop()
        EarEngine.warm(bundle)
        hearing = Hearing().also { Thread(it, "juju-microfone").start() }
    }

    override fun stop() {
        hearing?.stop()
        hearing = null
    }

    /** Uma escuta, do microfone aberto até o texto. */
    private inner class Hearing : Runnable {
        @Volatile private var running = true
        @Volatile private var guess: Guess? = null
        @Volatile private var guessing = false
        private var guessedAt = 0
        private val sound = SoundTape()
        private val turn = EarTurn()

        fun stop() {
            running = false
        }

        override fun run() {
            // O microfone abre antes do detector, que leva um instante para
            // carregar: a primeira palavra espera na fila dele.
            val mic = Microphone.open() ?: return tell("failed")
            val vad = runCatching { Vad(context.assets, VoiceDetector.config()) }.getOrNull()
            val verdict = try {
                if (vad == null) null else hear(mic, vad)
            } finally {
                mic.close()
                vad?.release()
            }
            when (verdict) {
                EarTurn.Verdict.DONE -> settle()
                EarTurn.Verdict.NOBODY -> tell("nothing")
                else -> tell("failed")
            }
        }

        private fun hear(mic: Microphone, vad: Vad): EarTurn.Verdict? {
            while (running) {
                val window = mic.read() ?: return null
                sound.add(window)
                tell("level", VoiceLevel.of(window).toDouble())
                guess?.let { turn.text = it.text }
                val verdict = turn.window(vad.compute(window), window.size)
                if (verdict != EarTurn.Verdict.LISTEN) return verdict
                if (turn.hasVoice) preview()
            }
            return null
        }

        /** Transcreve o que já se ouviu, para a legenda; um por vez. */
        private fun preview() {
            if (guessing || sound.size - guessedAt < PREVIEW_EVERY) return
            if (sound.size - turn.start < PREVIEW_FROM) return
            guessing = true
            guessedAt = sound.size
            val until = sound.size
            EarEngine.transcribe(bundle, sound.from(turn.start)) { text ->
                if (!text.isNullOrBlank()) {
                    guess = Guess(text, until)
                    tell("partial", text)
                }
                guessing = false
            }
        }

        /**
         * A frase acabou. A última transcrição já serve quando pegou a fala
         * inteira; senão, transcreve tudo de novo.
         */
        private fun settle() {
            guess?.takeIf { it.until >= turn.lastVoice + TAIL }?.let { return end(it.text) }
            EarEngine.transcribe(bundle, sound.from(turn.start)) { text ->
                if (text == null) tell("failed") else end(text)
            }
        }

        private fun end(text: String) =
            if (text.isBlank()) tell("nothing") else tell("final", text)

        /** Conta para a tela, se esta escuta ainda é a da vez. */
        private fun tell(type: String, value: Any? = null) {
            main.post { if (running && hearing === this) heard.on(type, value) }
        }
    }

    /** O [text] entendido do som até a amostra [until]. */
    private class Guess(val text: String, val until: Int)

    private companion object {
        /** De quanto em quanto som a legenda se atualiza. */
        const val PREVIEW_EVERY = EarTurn.RATE * 6 / 10

        /** Com menos som que isto, ele chuta uma palavra, às vezes em inglês. */
        const val PREVIEW_FROM = EarTurn.RATE * 13 / 10

        /** O resto da última sílaba, que o detector já não chama de voz. */
        const val TAIL = EarTurn.RATE / 10
    }
}
