package app.cajui.juju

import android.content.Context
import android.os.Build
import android.os.Handler
import android.os.Looper
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import java.util.concurrent.Executors

/**
 * O canal `app.cajui/juju-voice` (BL-135): o Dart pergunta se a voz está
 * no aparelho, pede para baixar, para falar e para calar.
 *
 * O download corre numa linha à parte e o andamento fica guardado aqui:
 * o Dart pergunta de tempos em tempos enquanto a tela está aberta, e sair
 * da tela não interrompe o download.
 */
class JujuVoiceChannel(context: Context, messenger: BinaryMessenger) :
    MethodChannel.MethodCallHandler {

    private val bundle = VoiceBundle(context.applicationContext)
    private val main = Handler(Looper.getMainLooper())

    private val channel = MethodChannel(messenger, NAME)

    init {
        channel.setMethodCallHandler(this)
        // A fala sobrevive à atividade recriada: quem ouve "falando" é
        // sempre o canal da tela de agora.
        events = { method, value -> channel.invokeMethod(method, value) }
    }

    override fun onMethodCall(call: MethodCall, result: MethodChannel.Result) {
        when (call.method) {
            "status" -> result.success(status())
            "install" -> install(result)
            "remove" -> remove(result)
            "speak" -> speak(call, result)
            "append" -> {
                call.argument<String>("text")?.takeIf { it.isNotBlank() }
                    ?.let { speaker(bundle).append(it) }
                result.success(null)
            }
            "close" -> {
                speaker(bundle).close()
                result.success(null)
            }
            "warm" -> {
                if (bundle.isInstalled) speaker(bundle).warm()
                result.success(null)
            }
            "stop" -> {
                speaker(bundle).stop()
                result.success(null)
            }
            else -> result.notImplemented()
        }
    }

    private fun status(): Map<String, Any> = mapOf(
        "state" to when {
            // O leitor do pacote da voz usa `java.time`, que chega no
            // Android 8: antes dele a opção nem aparece (auditoria de 06/12).
            Build.VERSION.SDK_INT < Build.VERSION_CODES.O -> "unsupported"
            installing -> "downloading"
            bundle.isInstalled -> "ready"
            failed -> "failed"
            else -> "absent"
        },
        "progress" to progress,
        "megabytes" to (VoiceBundle.EXPECTED_BYTES / 1_000_000L).toInt(),
    )

    private fun install(result: MethodChannel.Result) {
        if (!installing && !bundle.isInstalled) {
            installing = true
            failed = false
            progress = 0
            downloads.execute {
                val ok = runCatching { bundle.install { progress = it } }.isSuccess
                if (!ok) bundle.remove()
                main.post {
                    installing = false
                    failed = !ok
                }
            }
        }
        result.success(null)
    }

    private fun remove(result: MethodChannel.Result) {
        if (!installing) {
            speaker(bundle).stop()
            bundle.remove()
        }
        result.success(null)
    }

    private fun speak(call: MethodCall, result: MethodChannel.Result) {
        val text = call.argument<String>("text").orEmpty()
        val speed = (call.argument<Double>("speed") ?: 1.0).toFloat().coerceIn(0.8f, 1.4f)
        val open = call.argument<Boolean>("open") ?: false
        if (bundle.isInstalled && text.isNotBlank()) speaker(bundle).speak(text, speed, open)
        result.success(null)
    }

    companion object {
        /** O nome do canal: o contrato com `native_juju_voice.dart`. */
        const val NAME = "app.cajui/juju-voice"

        // Um por processo: o app pode recriar a atividade, e o download e a
        // voz carregada continuam.
        private val downloads = Executors.newSingleThreadExecutor()
        @Volatile private var installing = false
        @Volatile private var failed = false
        @Volatile private var progress = 0
        private var shared: JujuSpeaker? = null
        /** Quem avisa a tela: "speaking", "level" (BL-143) e "sentence". */
        @Volatile private var events: ((String, Any) -> Unit)? = null

        /** O app foi para o fundo: a voz carregada sai da memória. */
        fun cool() {
            shared?.cool()
        }

        private fun speaker(bundle: VoiceBundle): JujuSpeaker =
            shared ?: JujuSpeaker(
                bundle,
                onSpeaking = { speaking -> events?.invoke("speaking", speaking) },
                onLevel = { level -> events?.invoke("level", level.toDouble()) },
                onSentence = { index -> events?.invoke("sentence", index) },
            )
                .also { shared = it }
    }
}
