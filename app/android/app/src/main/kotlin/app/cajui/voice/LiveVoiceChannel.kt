package app.cajui.voice

import android.Manifest
import android.app.Activity
import android.content.pm.PackageManager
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
 * aqui a escuta roda por dentro do app: o volume da voz chega a cada
 * instante, o texto chega enquanto a pessoa ainda fala, e o fim da frase sai
 * sem janela nenhuma.
 *
 * Quem ouve é o reconhecedor do próprio Cajui ([OwnEar]), se a pessoa o
 * baixou; senão, o que vem no celular ([AndroidEar]).
 *
 * Isso pede a permissão de microfone, pedida só quando a pessoa abre a
 * conversa por voz. O Cajui continua sem gravar nem guardar áudio.
 *
 * Enquanto a Juju fala, `guard` liga a escuta por cima da fala ([BargeIn],
 * BL-141): alguém falando de verdade vira o método `barge`.
 *
 * Os acontecimentos vão para o Dart pelo método `heard`, com `type` e
 * `value` ([Heard]).
 */
class LiveVoiceChannel(
    private val activity: Activity,
    messenger: BinaryMessenger,
) : MethodChannel.MethodCallHandler {

    private val channel = MethodChannel(messenger, NAME)
    private var asking: MethodChannel.Result? = null
    private val barge = BargeIn(activity) { channel.invokeMethod("barge", null) }
    private val bundle = EarBundle(activity.applicationContext)
    private val heard = Heard { type, value ->
        channel.invokeMethod("heard", mapOf("type" to type, "value" to value))
    }
    private val android = AndroidEar(activity, heard)
    private val own = OwnEar(activity.applicationContext, heard)

    /** Se quem ouve é o reconhecedor do próprio Cajui. */
    private val hearsAlone: Boolean get() = bundle.isInstalled && !EarEngine.isBroken

    init {
        channel.setMethodCallHandler(this)
    }

    override fun onMethodCall(call: MethodCall, result: MethodChannel.Result) {
        when (call.method) {
            "isAvailable" -> result.success(
                hearsAlone || SpeechRecognizer.isRecognitionAvailable(activity),
            )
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
        // O modelo leva segundos para abrir: começa já, com a tela.
        if (hearsAlone) EarEngine.warm(bundle)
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
        if (hearsAlone) own.listen() else android.listen()
    }

    private fun release() {
        own.stop()
        android.stop()
    }

    /**
     * A tela não apaga enquanto a conversa por voz está aberta: no meio da
     * resposta, a tela apagada cortaria o microfone da próxima pergunta.
     */
    private fun keepAwake(on: Boolean) {
        val flag = WindowManager.LayoutParams.FLAG_KEEP_SCREEN_ON
        if (on) activity.window.addFlags(flag) else activity.window.clearFlags(flag)
    }

    private companion object {
        const val NAME = "app.cajui/voice-live"
        const val REQUEST = 7302
    }
}
