package app.cajui.juju

import android.content.Context
import android.os.Build
import android.os.Handler
import android.os.Looper
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import java.util.concurrent.ConcurrentHashMap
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

    private val app = context.applicationContext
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
            "status" -> result.success(status(source(call)))
            "install" -> install(call, result)
            "remove" -> remove(source(call), result)
            "speak" -> speak(call, result)
            "append" -> {
                call.argument<String>("text")?.takeIf { it.isNotBlank() }
                    ?.let { speaker(app).append(it) }
                result.success(null)
            }
            "close" -> {
                speaker(app).close()
                result.success(null)
            }
            "warm" -> {
                choose(call)
                if (selected(app).isInstalled) speaker(app).warm()
                result.success(null)
            }
            "stop" -> {
                speaker(app).stop()
                result.success(null)
            }
            else -> result.notImplemented()
        }
    }

    /** A voz do pedido; sem nome, a Dora. */
    private fun source(call: MethodCall): VoiceSource = sourceOf(app, idOf(call), download(call))

    /** A voz da fala: o Dart diz qual a cada fala, e ela vale até a próxima. */
    private fun choose(call: MethodCall) {
        chosen = idOf(call)
    }

    private fun download(call: MethodCall): Pair<String, Map<String, String>>? {
        val url = call.argument<String>("url") ?: return null
        return url to call.argument<Map<String, String>>("headers").orEmpty()
    }

    private fun status(voice: VoiceSource): Map<String, Any> = mapOf(
        "state" to when {
            // O leitor do pacote da voz usa `java.time`, que chega no
            // Android 8: antes dele a opção nem aparece (auditoria de 06/12).
            Build.VERSION.SDK_INT < Build.VERSION_CODES.O -> "unsupported"
            voice.id in installing -> "downloading"
            voice.isInstalled -> "ready"
            voice.id in failed -> "failed"
            else -> "absent"
        },
        "progress" to (progress[voice.id] ?: 0),
        "megabytes" to (voice.expectedBytes / 1_000_000L).toInt(),
    )

    private fun install(call: MethodCall, result: MethodChannel.Result) {
        val voice = source(call)
        if (voice.id !in installing && !voice.isInstalled) {
            installing += voice.id
            failed -= voice.id
            progress[voice.id] = 0
            downloads.execute {
                val ok = runCatching { voice.install { progress[voice.id] = it } }.isSuccess
                if (!ok) voice.remove()
                main.post {
                    installing -= voice.id
                    if (!ok) failed += voice.id
                }
            }
        }
        result.success(null)
    }

    private fun remove(voice: VoiceSource, result: MethodChannel.Result) {
        if (voice.id !in installing) {
            speaker(app).stop()
            voice.remove()
        }
        result.success(null)
    }

    private fun speak(call: MethodCall, result: MethodChannel.Result) {
        val text = call.argument<String>("text").orEmpty()
        val speed = (call.argument<Double>("speed") ?: 1.0).toFloat().coerceIn(0.8f, 1.4f)
        val open = call.argument<Boolean>("open") ?: false
        choose(call)
        if (selected(app).isInstalled && text.isNotBlank()) speaker(app).speak(text, speed, open)
        result.success(null)
    }

    companion object {
        /** O nome do canal: o contrato com `native_juju_voice.dart`. */
        const val NAME = "app.cajui/juju-voice"

        // Um por processo: o app pode recriar a atividade, e o download e a
        // voz carregada continuam.
        private val downloads = Executors.newSingleThreadExecutor()
        private val installing = ConcurrentHashMap.newKeySet<String>()
        private val failed = ConcurrentHashMap.newKeySet<String>()
        private val progress = ConcurrentHashMap<String, Int>()
        @Volatile private var chosen = VoiceBundle.ID
        private var shared: JujuSpeaker? = null

        /** Só letras minúsculas: o nome vira pasta no aparelho. */
        private val NAME_RULE = Regex("^[a-z]{2,20}$")

        private fun idOf(call: MethodCall): String =
            call.argument<String>("voice")?.takeIf { NAME_RULE.matches(it) } ?: VoiceBundle.ID

        private fun sourceOf(
            context: Context,
            id: String,
            download: Pair<String, Map<String, String>>? = null,
        ): VoiceSource =
            if (id == VoiceBundle.ID) VoiceBundle(context) else PiperVoice(context, id, download)

        /** A voz escolhida para falar agora. */
        private fun selected(context: Context): VoiceSource = sourceOf(context, chosen)
        /** Quem avisa a tela: "speaking", "level" (BL-143) e "sentence". */
        @Volatile private var events: ((String, Any) -> Unit)? = null

        /** O app foi para o fundo: a voz carregada sai da memória. */
        fun cool() {
            shared?.cool()
        }

        /** Na versão de depuração, a última fala fica num arquivo para conferir. */
        private fun debugDump(context: Context): java.io.File? {
            val debuggable = context.applicationInfo.flags and
                android.content.pm.ApplicationInfo.FLAG_DEBUGGABLE != 0
            return if (debuggable) java.io.File(context.getExternalFilesDir(null), "juju-ultima-fala.f32") else null
        }

        private fun speaker(context: Context): JujuSpeaker =
            shared ?: JujuSpeaker(
                voice = { selected(context) },
                onSpeaking = { speaking -> events?.invoke("speaking", speaking) },
                onLevel = { level -> events?.invoke("level", level.toDouble()) },
                onSentence = { index -> events?.invoke("sentence", index) },
                dumpTo = debugDump(context),
            )
                .also { shared = it }
    }
}
