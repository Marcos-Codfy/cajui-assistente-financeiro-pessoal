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
    private const val HARD_AFTER_MS = 60_000L
    private const val STALLED_SINCE = "stalledSince"
    private const val EVERY_MS = 15 * 60 * 1000L

    /** O sistema ligou o leitor. */
    fun connected(context: Context) {
        isConnected = true
        stalledSince(context, 0L)
        NoticeLog.add(context, "connected")
    }

    /** O sistema desligou o leitor: pede para religar na hora. */
    fun disconnected(context: Context) {
        isConnected = false
        NoticeLog.add(context, "disconnected")
        requestRebind(context)
    }

    /**
     * Religa o leitor se a pessoa deu o acesso e ele não está ligado.
     *
     * Primeiro só pede ao sistema, que é barato: na abertura do app, o
     * leitor costuma ligar um instante depois desta conferência. Se na
     * conferência seguinte, passado um minuto, ele continua parado, aí
     * desliga e liga o componente, que obriga o MIUI a se ligar de novo —
     * e avisa o sistema todo, por isso não a cada abertura (auditoria de
     * 06/12).
     */
    fun ensure(context: Context) {
        if (isConnected || !NotificationAccess.isGranted(context)) return
        val now = System.currentTimeMillis()
        val since = stalledSince(context)
        if (since > 0L && now - since >= HARD_AFTER_MS) {
            NoticeLog.add(context, "rebind")
            toggle(context)
            stalledSince(context, now)
        } else if (since == 0L) {
            stalledSince(context, now)
        }
        requestRebind(context)
    }

    /** Desde quando o leitor está parado; 0 quando não está. */
    private fun stalledSince(context: Context): Long =
        prefs(context).getLong(STALLED_SINCE, 0L)

    private fun stalledSince(context: Context, at: Long) =
        prefs(context).edit().putLong(STALLED_SINCE, at).apply()

    private fun prefs(context: Context) =
        context.getSharedPreferences("cajui-listener", Context.MODE_PRIVATE)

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
