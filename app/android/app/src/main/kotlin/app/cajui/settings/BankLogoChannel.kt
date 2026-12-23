package app.cajui.settings

import android.content.Context
import android.content.pm.PackageManager
import android.graphics.Bitmap
import android.graphics.Canvas
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import java.io.ByteArrayOutputStream

/**
 * O canal `app.cajui/bank-logos`: entrega o ícone do app de um banco que a
 * pessoa tem instalado. A marca não viaja dentro do Cajuí: ela já está no
 * aparelho, sempre na versão do próprio banco.
 */
class BankLogoChannel(private val context: Context, messenger: BinaryMessenger) :
    MethodChannel.MethodCallHandler {

    init {
        MethodChannel(messenger, "app.cajui/bank-logos").setMethodCallHandler(this)
    }

    override fun onMethodCall(call: MethodCall, result: MethodChannel.Result) {
        when (call.method) {
            "icon" -> result.success(iconOf(call.arguments as? List<*> ?: emptyList<Any>()))
            else -> result.notImplemented()
        }
    }

    /** O ícone do primeiro app de [packages] que está instalado, em PNG. */
    private fun iconOf(packages: List<*>): ByteArray? =
        packages.filterIsInstance<String>().firstNotNullOfOrNull(::pngOf)

    private fun pngOf(name: String): ByteArray? = try {
        val icon = context.packageManager.getApplicationIcon(name)
        val bitmap = Bitmap.createBitmap(SIZE, SIZE, Bitmap.Config.ARGB_8888)
        icon.setBounds(0, 0, SIZE, SIZE)
        icon.draw(Canvas(bitmap))
        ByteArrayOutputStream().use { out ->
            bitmap.compress(Bitmap.CompressFormat.PNG, 100, out)
            out.toByteArray()
        }
    } catch (missing: PackageManager.NameNotFoundException) {
        null
    }

    private companion object {
        /** Nítido no plástico do cartão sem pesar na memória. */
        const val SIZE = 192
    }
}
