package app.cajui.voice

import android.Manifest
import android.app.Activity
import android.content.Context
import android.content.Intent
import android.content.pm.PackageManager
import android.os.Bundle
import android.os.Handler
import android.os.Looper
import android.os.SystemClock
import android.speech.RecognitionListener
import android.speech.RecognizerIntent
import android.speech.SpeechRecognizer
import android.view.WindowManager
import androidx.core.content.ContextCompat
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel

/**
 * O ouvido da conversa por voz (06/12/2026), pelo canal
 * `app.cajui/voice-live`.
 *
 * O ditado da conversa escrita abre a janela do Google (ADR-018). Na tela
 * de conversa por voz essa janela cobria o orbe e atrasava a volta, então
 * aqui o reconhecedor do aparelho roda por dentro do app: o volume da voz
 * chega a cada instante (o orbe pulsa com ele), o texto chega enquanto a
 * pessoa ainda fala, e o fim da frase sai sem janela nenhuma.
 *
 * Isso pede a permissão de microfone, pedida só quando a pessoa abre a
 * conversa por voz. O Cajui continua sem gravar nem guardar áudio: quem
 * ouve é o reconhecedor do sistema, e o que chega aqui é texto e volume.
 *
 * Do Android 13 em diante o som vem do [MicrophoneFeed], para o reconhecedor
 * não apitar a cada troca de vez. Se o deste aparelho não entende esse som,
 * o [ListeningMode] passa a deixá-lo ouvir do jeito dele.
 *
 * O fim da fala também é decidido aqui, mais cedo que o reconhecedor
 * decidiria sozinho, quando já houve palavras e veio um silêncio
 * do tamanho que a frase pede ([SpeechEnd], BL-142).
 *
 * Enquanto a Juju fala, `guard` liga a escuta por cima da fala ([BargeIn],
 * BL-141): alguém falando de verdade vira o método `barge`.
 *
 * Os acontecimentos vão para o Dart pelo método `heard`, com `type`:
 * `level` (0 a 1), `partial` e `final` (texto), `nothing` (ninguém falou)
 * e `failed`.
 */
class LiveVoiceChannel(
    private val activity: Activity,
    messenger: BinaryMessenger,
) : MethodChannel.MethodCallHandler {

    private val channel = MethodChannel(messenger, NAME)
    private var recognizer: SpeechRecognizer? = null
    private var asking: MethodChannel.Result? = null
    private val main = Handler(Looper.getMainLooper())
    private val barge = BargeIn(activity) { channel.invokeMethod("barge", null) }
    private var end = SpeechEnd()
    private val feed = MicrophoneFeed(::level)

    private val prefs = activity.getSharedPreferences(PREFS, Context.MODE_PRIVATE)
    private val mode = ListeningMode(prefs.getBoolean(FEED_WORKS, false)) {
        prefs.edit().putBoolean(FEED_WORKS, true).apply()
    }
    private var isFed = false
    private val watch = object : Runnable {
        override fun run() {
            val ear = recognizer ?: return
            if (mode.isStuck(SystemClock.elapsedRealtime())) return finish(null)
            if (end.done(SystemClock.elapsedRealtime())) {
                feed.finish()
                runCatching { ear.stopListening() }
                return
            }
            main.postDelayed(this, WATCH_MS)
        }
    }

    private val again = Runnable { listen() }

    init {
        channel.setMethodCallHandler(this)
    }

    override fun onMethodCall(call: MethodCall, result: MethodChannel.Result) {
        when (call.method) {
            "isAvailable" -> result.success(SpeechRecognizer.isRecognitionAvailable(activity))
            "hasPermission" -> result.success(granted())
            "askPermission" -> askPermission(result)
            "listen" -> {
                listen()
                result.success(null)
            }
            "stop" -> {
                barge.stop()
                release()
                result.success(null)
            }
            "guard" -> {
                if (call.argument<Boolean>("on") == true) barge.start() else barge.stop()
                result.success(null)
            }
            "keepAwake" -> {
                keepAwake(call.argument<Boolean>("on") == true)
                result.success(null)
            }
            else -> result.notImplemented()
        }
    }

    private fun granted(): Boolean = ContextCompat.checkSelfPermission(
        activity,
        Manifest.permission.RECORD_AUDIO,
    ) == PackageManager.PERMISSION_GRANTED

    private fun askPermission(result: MethodChannel.Result) {
        if (granted()) return result.success(true)
        asking?.success(false)
        asking = result
        activity.requestPermissions(arrayOf(Manifest.permission.RECORD_AUDIO), REQUEST)
    }

    /** A resposta do sistema ao pedido de microfone. */
    fun onPermission(requestCode: Int) {
        if (requestCode != REQUEST) return
        asking?.success(granted())
        asking = null
    }

    /** Começa a ouvir uma frase; a escuta anterior, se havia, encerra. */
    private fun listen() {
        // O microfone é um só: a escuta por cima da fala solta ele antes.
        barge.stop()
        release()
        val ear = SpeechRecognizer.createSpeechRecognizer(activity)
        recognizer = ear
        ear.setRecognitionListener(Ear(ear))
        val asked = intent()
        isFed = mode.wantsFeed && feed.attach(asked)
        end = SpeechEnd()
        mode.started(isFed, SystemClock.elapsedRealtime())
        ear.startListening(asked)
        main.postDelayed(watch, WATCH_MS)
    }

    private fun release() {
        main.removeCallbacks(watch)
        main.removeCallbacks(again)
        feed.release()
        recognizer?.let {
            runCatching { it.cancel() }
            runCatching { it.destroy() }
        }
        recognizer = null
    }

    /**
     * A tela não apaga enquanto a conversa por voz está aberta: no meio da
     * resposta, a tela apagada cortaria o microfone da próxima pergunta.
     */
    private fun keepAwake(on: Boolean) {
        val flag = WindowManager.LayoutParams.FLAG_KEEP_SCREEN_ON
        if (on) activity.window.addFlags(flag) else activity.window.clearFlags(flag)
    }

    private fun level(level: Float) {
        val now = SystemClock.elapsedRealtime()
        end.level(level, now)
        mode.level(level, now)
        send("level", level.toDouble())
    }

    /**
     * A escuta acabou com [result]. Sem palavra nenhuma, pode ser o som
     * pronto que este reconhecedor não lê: ouve de novo do jeito dele.
     */
    private fun finish(result: String?) {
        release()
        val said = end.settle(result)
        if (said != null) {
            mode.words()
            return send("final", said)
        }
        if (mode.shouldSwitch()) return listenAgain()
        send("nothing")
    }

    /** Ouve de novo depois de um respiro: o anterior ainda solta o microfone. */
    private fun listenAgain() {
        main.postDelayed(again, AGAIN_MS)
    }

    private fun send(type: String, value: Any? = null) {
        channel.invokeMethod("heard", mapOf("type" to type, "value" to value))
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
    private inner class Ear(private val mine: SpeechRecognizer) : RecognitionListener {
        private val isLate get() = recognizer !== mine

        override fun onRmsChanged(rmsdB: Float) {
            if (isFed || isLate) return
            // O reconhecedor manda de uns -2 dB (silêncio) a uns 10 (voz
            // alta); o orbe quer de 0 a 1.
            level(((rmsdB - RMS_FLOOR) / RMS_RANGE).coerceIn(0f, 1f))
        }

        override fun onPartialResults(partialResults: Bundle?) {
            if (isLate) return
            text(partialResults)?.takeIf { it.isNotBlank() }?.let {
                mode.words()
                end.partial(it, SystemClock.elapsedRealtime())
                send("partial", it)
            }
        }

        override fun onResults(results: Bundle?) {
            if (!isLate) finish(text(results))
        }

        override fun onError(error: Int) {
            if (isLate) return
            release()
            val quiet = error == SpeechRecognizer.ERROR_NO_MATCH ||
                error == SpeechRecognizer.ERROR_SPEECH_TIMEOUT
            if (quiet) return finish(null)
            if (mode.shouldSwitch(blamesFeed = error in REFUSALS)) return listenAgain()
            send("failed", error)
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
        const val NAME = "app.cajui/voice-live"
        const val REQUEST = 7302

        /** Os erros de quem não aceita som pronto. */
        val REFUSALS = setOf(
            SpeechRecognizer.ERROR_AUDIO,
            SpeechRecognizer.ERROR_CLIENT,
            SpeechRecognizer.ERROR_INSUFFICIENT_PERMISSIONS,
        )
        const val PREFS = "juju-ouvido"
        const val FEED_WORKS = "som-pronto-funciona"
        const val RMS_FLOOR = -2f
        const val RMS_RANGE = 12f

        /**
         * De quanto em quanto tempo confere se a fala acabou. É espera que
         * se soma ao silêncio, e a conta é barata: duas comparações.
         */
        const val WATCH_MS = 50L
        const val AGAIN_MS = 250L
    }
}
