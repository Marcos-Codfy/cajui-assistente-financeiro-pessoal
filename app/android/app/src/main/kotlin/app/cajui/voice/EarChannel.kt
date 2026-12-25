package app.cajui.voice

import android.content.Context
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import java.util.concurrent.Executors

/**
 * O canal `app.cajui/juju-ear` (24/12/2026): em que pé está o reconhecedor de
 * fala do Cajui, baixar e apagar.
 *
 * Como na voz da Juju, o download corre numa linha à parte e o andamento
 * fica guardado aqui: sair da tela não o interrompe.
 */
class EarChannel(context: Context, messenger: BinaryMessenger) :
    MethodChannel.MethodCallHandler {

    private val bundle = EarBundle(context.applicationContext)

    init {
        MethodChannel(messenger, NAME).setMethodCallHandler(this)
    }

    override fun onMethodCall(call: MethodCall, result: MethodChannel.Result) {
        when (call.method) {
            "status" -> return result.success(status())
            "install" -> install()
            "remove" -> remove()
            else -> return result.notImplemented()
        }
        result.success(null)
    }

    private fun status(): Map<String, Any> = mapOf(
        "state" to when {
            !bundle.isSupported -> "unsupported"
            isInstalling -> "downloading"
            bundle.isInstalled -> "ready"
            hasFailed -> "failed"
            else -> "absent"
        },
        "progress" to progress,
        "megabytes" to (EarBundle.EXPECTED_BYTES / 1_000_000L).toInt(),
    )

    private fun install() {
        if (isInstalling || !bundle.isSupported || bundle.isInstalled) return
        isInstalling = true
        hasFailed = false
        progress = 0
        downloads.execute {
            hasFailed = runCatching { bundle.install { progress = it } }.isFailure
            if (hasFailed) bundle.remove() else EarEngine.renew()
            isInstalling = false
        }
    }

    private fun remove() {
        if (isInstalling) return
        EarEngine.cool()
        bundle.remove()
    }

    private companion object {
        const val NAME = "app.cajui/juju-ear"

        // Um por processo: o app pode recriar a atividade no meio do download.
        val downloads = Executors.newSingleThreadExecutor()

        @Volatile var isInstalling = false

        @Volatile var hasFailed = false

        @Volatile var progress = 0
    }
}
