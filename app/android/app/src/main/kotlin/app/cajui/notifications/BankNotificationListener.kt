package app.cajui.notifications

import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.content.IntentFilter
import android.service.notification.NotificationListenerService
import android.service.notification.StatusBarNotification
import android.util.Log
import androidx.core.content.ContextCompat

/**
 * O leitor das notificações dos bancos (ADR-025).
 *
 * Só existe depois que a pessoa libera, na tela do sistema, o acesso às
 * notificações — e pode ser desligado lá a qualquer momento. Do que chega,
 * fica só o que vem de um banco da lista; o resto é ignorado sem ser lido.
 *
 * Quando liga, e a cada desbloqueio do celular, ele passa também pelo que
 * está na gaveta (BL-134): o aviso que chegou enquanto o sistema o tinha
 * derrubado ainda está lá, e a chave da notificação impede lançar duas
 * vezes o que já passou.
 */
class BankNotificationListener : NotificationListenerService() {

    private var unlockWatcher: BroadcastReceiver? = null

    override fun onListenerConnected() {
        ListenerKeeper.connected(this)
        watchUnlock()
        sweep()
    }

    override fun onListenerDisconnected() {
        stopWatchingUnlock()
        ListenerKeeper.disconnected(this)
    }

    override fun onDestroy() {
        stopWatchingUnlock()
        super.onDestroy()
    }

    override fun onNotificationPosted(sbn: StatusBarNotification?) {
        val posted = sbn ?: return
        if (accept(posted)) NoticeRouter.kick(applicationContext)
    }

    /**
     * Passa pela gaveta: o que já passou é recusado pela fila. Só os
     * avisos dos últimos dois dias: ao ligar o acesso pela primeira vez, a
     * compra de semanas atrás esquecida na gaveta não vira lançamento.
     *
     * Devolve `false` quando o sistema não entrega a gaveta: é o sinal de
     * que o vínculo caiu, mesmo sem ninguém ter avisado (BL-152).
     */
    fun sweep(): Boolean {
        val drawer = try {
            activeNotifications
        } catch (failure: Exception) {
            // Leitor que o sistema já não reconhece é recusado aqui.
            null
        } ?: return false
        val since = System.currentTimeMillis() - CATCH_UP_MS
        val anyNew = drawer.filter { it.postTime >= since }
            .fold(false) { found, sbn -> accept(sbn) || found }
        if (anyNew) NoticeRouter.kick(applicationContext)
        return true
    }

    /** Põe na fila o que [sbn] avisa; `true` quando entrou algo novo. */
    private fun accept(sbn: StatusBarNotification): Boolean {
        if (sbn.packageName !in BankApps.packages) return false
        return try {
            val queue = NoticeQueue(applicationContext)
            NoticeReader.readAll(sbn).fold(false) { found, item ->
                enqueue(queue, item, sbn.packageName) || found
            }
        } catch (failure: Exception) {
            // Só o tipo da falha: o texto da notificação tem valor e nome, e
            // não vai para log nenhum (RN-797).
            Log.w(TAG, "notificação do banco recusada: ${failure.javaClass.simpleName}")
            NoticeLog.add(applicationContext, "failed", sbn.packageName)
            false
        }
    }

    /**
     * Passa pela peneira e põe na fila; `true` quando entrou. O que a
     * peneira tira não acorda o Flutter (BL-136) e fica no diário uma vez.
     */
    private fun enqueue(queue: NoticeQueue, item: org.json.JSONObject, bank: String): Boolean {
        val title = item.optString("title")
        val text = item.optString("text")
        if (!NoticePrefilter.mayBeMovement(bank, title, text)) {
            if (queue.remember(item.optString("id"))) {
                NoticeLog.add(applicationContext, "not-movement", bank)
            }
            return false
        }
        val fresh = queue.offer(item)
        if (fresh) NoticeLog.add(applicationContext, "queued", bank)
        return fresh
    }

    /** O desbloqueio só é ouvido enquanto o leitor está ligado. */
    private fun watchUnlock() {
        if (unlockWatcher != null) return
        val watcher = object : BroadcastReceiver() {
            override fun onReceive(context: Context?, intent: Intent?) {
                // Desbloquear é a hora em que a pessoa espera ver o gasto: se
                // o leitor não responde, já religa.
                ListenerKeeper.ensure(applicationContext)
            }
        }
        ContextCompat.registerReceiver(
            this,
            watcher,
            IntentFilter(Intent.ACTION_USER_PRESENT),
            ContextCompat.RECEIVER_NOT_EXPORTED,
        )
        unlockWatcher = watcher
    }

    private fun stopWatchingUnlock() {
        val watcher = unlockWatcher ?: return
        unlockWatcher = null
        try {
            unregisterReceiver(watcher)
        } catch (gone: IllegalArgumentException) {
            // Já tinha saído junto com o serviço.
        }
    }

    private companion object {
        const val TAG = "cajui-notices"

        /** Até quantos dias atrás a passada pela gaveta olha. */
        const val CATCH_UP_MS = 2 * 24 * 60 * 60 * 1000L
    }
}
