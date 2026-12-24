package app.cajui.notifications

import android.app.Activity
import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.net.Uri
import android.os.Build
import android.os.PowerManager
import android.provider.Settings

/**
 * A saúde da leitura das notificações, para a tela "Leitura das
 * notificações" (BL-134): se o acesso foi dado, se o leitor está ligado
 * agora, se o sistema pode pôr o app para dormir, e o diário curto.
 *
 * E os atalhos para o que só a pessoa libera: o início automático da
 * Xiaomi e a bateria sem restrição.
 */
object NoticeHealth {

    private val xiaomiMakers = setOf("xiaomi", "redmi", "poco")

    /** O retrato que atravessa o canal. */
    fun report(context: Context): Map<String, Any?> = mapOf(
        "granted" to NotificationAccess.isGranted(context),
        "connected" to ListenerKeeper.isAnswering(context),
        "batteryFree" to batteryFree(context),
        "xiaomi" to isXiaomi(),
        "log" to NoticeLog.recent(context),
    )

    /** Se o aparelho é da Xiaomi, onde o início automático vem desligado. */
    fun isXiaomi(): Boolean = Build.MANUFACTURER.lowercase() in xiaomiMakers

    private fun batteryFree(context: Context): Boolean {
        val power = context.getSystemService(PowerManager::class.java) ?: return false
        return power.isIgnoringBatteryOptimizations(context.packageName)
    }

    /** A tela de início automático da Xiaomi; noutro aparelho, a do app. */
    fun openAutostart(activity: Activity) {
        val miui = Intent().setComponent(
            ComponentName(
                "com.miui.securitycenter",
                "com.miui.permcenter.autostart.AutoStartManagementActivity",
            ),
        )
        open(activity, miui, appDetails(activity))
    }

    /** O pedido do sistema para o Cajui não ser posto para dormir. */
    fun openBattery(activity: Activity) {
        val ask = Intent(Settings.ACTION_REQUEST_IGNORE_BATTERY_OPTIMIZATIONS)
            .setData(Uri.parse("package:${activity.packageName}"))
        open(activity, ask, Intent(Settings.ACTION_IGNORE_BATTERY_OPTIMIZATION_SETTINGS))
    }

    private fun appDetails(activity: Activity) =
        Intent(Settings.ACTION_APPLICATION_DETAILS_SETTINGS)
            .setData(Uri.parse("package:${activity.packageName}"))

    /** Cada fabricante esconde a tela num lugar: tenta, e cai na reserva. */
    private fun open(activity: Activity, first: Intent, fallback: Intent) {
        try {
            activity.startActivity(first)
        } catch (missing: Exception) {
            activity.startActivity(fallback)
        }
    }
}
