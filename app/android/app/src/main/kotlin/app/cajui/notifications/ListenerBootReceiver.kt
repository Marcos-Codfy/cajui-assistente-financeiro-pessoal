package app.cajui.notifications

import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent

/**
 * O celular reiniciou, ou o app foi atualizado: confere o leitor sem
 * esperar a pessoa abrir o Cajui (BL-152). No Poco, só chega aqui com o
 * início automático liberado.
 */
class ListenerBootReceiver : BroadcastReceiver() {

    override fun onReceive(context: Context, intent: Intent) {
        val known = intent.action == Intent.ACTION_BOOT_COMPLETED ||
            intent.action == Intent.ACTION_MY_PACKAGE_REPLACED
        if (!known) return
        ListenerKeeper.schedule(context.applicationContext)
        ListenerKeeper.ensure(context.applicationContext)
    }
}
