package app.cajui.voice

import android.content.Context
import android.content.Intent
import android.os.Bundle
import android.os.Handler
import android.os.Looper
import android.os.SystemClock
import android.speech.RecognitionListener
import android.speech.RecognizerIntent
import android.speech.SpeechRecognizer

/**
 * O reconhecedor de fala que vem no celular, rodando por dentro do app.
 *
 * Ele abre o microfone do jeito dele. De 23 a 24/12/2026 o Cajui abria o
 * microfone e lhe entregava o som pronto, para ele não apitar: no S22
 * funcionava, no Poco a conversa ficou muda. Cada celular traz um
 * reconhecedor diferente, e só o caminho comum serve a todos.
 *
 * Aqui também se decide o fim da fala, mais cedo que ele decidiria sozinho
 * ([SpeechEnd], BL-142), e nenhuma espera por ele é sem prazo: reconhecedor
 * que para de responder encerra a escuta com o que já se tinha ouvido.
 */
class AndroidEar(
    private val context: Context,
    private val heard: Heard,
) : Ear {

    private val main = Handler(Looper.getMainLooper())
    private var recognizer: SpeechRecognizer? = null
    private var end = SpeechEnd(0)
    private val watch = object : Runnable {
        override fun run() {
            val now = SystemClock.elapsedRealtime()
            when (end.next(now)) {
                SpeechEnd.Next.WAIT -> Unit
                SpeechEnd.Next.CLOSE -> runCatching { recognizer?.stopListening() }
                SpeechEnd.Next.GIVE_UP -> return finish(null)
            }
            main.postDelayed(this, WATCH_MS)
        }
    }

    override fun listen() {
        stop()
        val ear = SpeechRecognizer.createSpeechRecognizer(context)
        recognizer = ear
        ear.setRecognitionListener(Listener(ear))
        end = SpeechEnd(SystemClock.elapsedRealtime())
        ear.startListening(intent())
        main.postDelayed(watch, WATCH_MS)
    }

    override fun stop() {
        main.removeCallbacks(watch)
        recognizer?.let {
            runCatching { it.cancel() }
            runCatching { it.destroy() }
        }
        recognizer = null
    }

    private fun finish(result: String?) {
        stop()
        val said = end.settle(result)
        if (said != null) heard.on("final", said) else heard.on("nothing", null)
    }

    private fun intent(): Intent =
        Intent(RecognizerIntent.ACTION_RECOGNIZE_SPEECH)
            .putExtra(RecognizerIntent.EXTRA_LANGUAGE_MODEL, RecognizerIntent.LANGUAGE_MODEL_FREE_FORM)
            .putExtra(RecognizerIntent.EXTRA_LANGUAGE, "pt-BR")
            .putExtra(RecognizerIntent.EXTRA_PARTIAL_RESULTS, true)
            .putExtra(RecognizerIntent.EXTRA_MAX_RESULTS, 1)
        // Sem pedir silêncio mais curto: no S22 o reconhecedor do Google trata
        // esse pedido como prazo para começar a falar, e fechava a escuta em
        // 0,7 s, antes de a pessoa abrir a boca (06/12/2026).

    /**
     * Escuta [mine]. O reconhecedor largado ainda manda um erro atrasado ao
     * se desligar, e ele derrubava a escuta nova: o que vem de um que já não
     * é o da vez é ignorado.
     */
    private inner class Listener(private val mine: SpeechRecognizer) : RecognitionListener {
        private val isLate get() = recognizer !== mine

        override fun onRmsChanged(rmsdB: Float) {
            if (isLate) return
            // O reconhecedor manda de uns -2 dB (silêncio) a uns 10 (voz
            // alta); o orbe quer de 0 a 1.
            val level = ((rmsdB - RMS_FLOOR) / RMS_RANGE).coerceIn(0f, 1f)
            end.level(level, SystemClock.elapsedRealtime())
            heard.on("level", level.toDouble())
        }

        override fun onPartialResults(partialResults: Bundle?) {
            if (isLate) return
            text(partialResults)?.takeIf { it.isNotBlank() }?.let {
                end.partial(it, SystemClock.elapsedRealtime())
                heard.on("partial", it)
            }
        }

        override fun onResults(results: Bundle?) {
            if (!isLate) finish(text(results))
        }

        override fun onError(error: Int) {
            if (isLate) return
            val quiet = error == SpeechRecognizer.ERROR_NO_MATCH ||
                error == SpeechRecognizer.ERROR_SPEECH_TIMEOUT
            // Com palavras já ouvidas, o tropeço do fim não as joga fora.
            if (quiet || end.heard.isNotEmpty()) return finish(null)
            stop()
            heard.on("failed", error)
        }

        override fun onReadyForSpeech(params: Bundle?) = Unit
        override fun onBeginningOfSpeech() = Unit
        override fun onBufferReceived(buffer: ByteArray?) = Unit
        override fun onEndOfSpeech() = Unit
        override fun onEvent(eventType: Int, params: Bundle?) = Unit

        private fun text(bundle: Bundle?): String? =
            bundle?.getStringArrayList(SpeechRecognizer.RESULTS_RECOGNITION)?.firstOrNull()
    }

    private companion object {
        const val RMS_FLOOR = -2f
        const val RMS_RANGE = 12f

        /**
         * De quanto em quanto tempo confere se a fala acabou. É espera que
         * se soma ao silêncio, e a conta é barata: duas comparações.
         */
        const val WATCH_MS = 50L
    }
}
