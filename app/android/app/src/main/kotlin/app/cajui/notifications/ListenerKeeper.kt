package app.cajui.notifications

import android.app.job.JobInfo
import android.app.job.JobScheduler
import android.content.ComponentName
import android.content.Context
import android.content.pm.PackageManager
import android.service.notification.NotificationListenerService

/**
 * Mantém o leitor de notificações ligado (BL-134).
 *
 * No Poco (MIUI/HyperOS), o sistema derruba o leitor para poupar bateria e
 * não o religa: a chave "acesso às notificações" continua ligada, mas
 * nada chega. Daí a leitura que falhava "do nada". O Cajui confere quando
 * o app abre e numa checagem do sistema a cada 15 minutos — nunca com um
 * serviço rodando o tempo todo, que gastaria a bateria que o sistema quis
 * poupar.
 */
object ListenerKeeper {

    /** Se o leitor está ligado neste processo agora. */
    @Volatile
    var isConnected: Boolean = false
        private set

    private const val JOB_ID = 7401
    private const val EVERY_MS = 15 * 60 * 1000L

    /** O sistema ligou o leitor. */
    fun connected(context: Context) {
        isConnected = true
        NoticeLog.add(context, "connected")
    }

    /** O sistema desligou o leitor: pede para religar na hora. */
    fun disconnected(context: Context) {
        isConnected = false
        NoticeLog.add(context, "disconnected")
        requestRebind(context)
    }

    /**
     * Religa o leitor se a pessoa deu o acesso e ele não está ligado. O
     * pedido simples nem sempre basta no MIUI; desligar e ligar o
     * componente obriga o sistema a se ligar a ele de novo.
     */
    fun ensure(context: Context) {
        if (isConnected || !NotificationAccess.isGranted(context)) return
        NoticeLog.add(context, "rebind")
        toggle(context)
        requestRebind(context)
    }

    /** Agenda a checagem periódica; agendar de novo só troca a anterior. */
    fun schedule(context: Context) {
        val scheduler = context.getSystemService(JobScheduler::class.java) ?: return
        if (scheduler.getPendingJob(JOB_ID) != null) return
        val job = JobInfo.Builder(JOB_ID, ComponentName(context, ListenerCheckJob::class.java))
            .setPeriodic(EVERY_MS)
            .build()
        scheduler.schedule(job)
    }

    private fun component(context: Context) =
        ComponentName(context, BankNotificationListener::class.java)

    private fun requestRebind(context: Context) {
        try {
            NotificationListenerService.requestRebind(component(context))
        } catch (failure: Exception) {
            NoticeLog.add(context, "rebind-failed")
        }
    }

    private fun toggle(context: Context) {
        val manager = context.packageManager
        val target = component(context)
        manager.setComponentEnabledSetting(
            target,
            PackageManager.COMPONENT_ENABLED_STATE_DISABLED,
            PackageManager.DONT_KILL_APP,
        )
        manager.setComponentEnabledSetting(
            target,
            PackageManager.COMPONENT_ENABLED_STATE_ENABLED,
            PackageManager.DONT_KILL_APP,
        )
    }
}
