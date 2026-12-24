package app.cajui.notifications

import android.app.job.JobInfo
import android.app.job.JobScheduler
import android.content.ComponentName
import android.content.Context
import android.content.pm.PackageManager
import android.os.Build
import android.os.Handler
import android.os.Looper
import android.service.notification.NotificationListenerService
import androidx.annotation.RequiresApi

/**
 * Mantém o leitor de notificações ligado (BL-134, BL-152).
 *
 * No Poco (MIUI/HyperOS), o sistema derruba o leitor para poupar bateria e
 * não o religa: a chave "acesso às notificações" continua ligada, mas
 * nada chega. Daí a leitura que falhava "do nada". O Cajui confere quando
 * o app abre, quando o celular reinicia e numa checagem do sistema a cada
 * 15 minutos — nunca com um serviço rodando o tempo todo, que gastaria a
 * bateria que o sistema quis poupar.
 */
object ListenerKeeper {

    private const val JOB_ID = 7401
    private const val EVERY_MS = 15 * 60 * 1000L

    @Volatile
    private var reader: BankNotificationListener? = null

    private val main = Handler(Looper.getMainLooper())

    /** O sistema ligou o leitor [listener]. */
    fun connected(listener: BankNotificationListener) {
        val context = listener.applicationContext
        reader = listener
        ListenerDowntime(context).clear()
        NoticePoster(context).cancelStalled()
        NoticeLog.add(context, "connected")
    }

    /**
     * O sistema desligou o leitor [listener]: pede para religar na hora. O
     * Android avisa de novo ao destruir o serviço, e o aviso atrasado do
     * antigo não pode apagar o novo.
     */
    fun disconnected(listener: BankNotificationListener) {
        if (reader !== listener) return
        reader = null
        val context = listener.applicationContext
        NoticeLog.add(context, "disconnected")
        ListenerDowntime(context).start(System.currentTimeMillis())
        requestRebind(context)
    }

    /**
     * Se o leitor responde **agora**. Pergunta ao sistema em vez de lembrar
     * do último aviso de ligação: no Poco o vínculo cai sem que ninguém
     * conte ao app. A pergunta é a própria passada pela gaveta, e recolhe o
     * que chegou enquanto o app estava congelado.
     */
    fun isAnswering(context: Context): Boolean {
        val listener = reader ?: return false
        if (listener.sweep()) return true
        reader = null
        NoticeLog.add(context, "silent")
        return false
    }

    /**
     * Religa o leitor se a pessoa deu o acesso e ele não responde. Com
     * [insist], a pessoa tocou em Religar, e vai direto ao que obriga.
     */
    fun ensure(context: Context, insist: Boolean = false) {
        restore(context)
        val granted = NotificationAccess.isGranted(context)
        val downtime = ListenerDowntime(context)
        // Sem acesso não há parada: foi a pessoa que desligou.
        if (!granted) return downtime.clear()
        val now = System.currentTimeMillis()
        val answering = isAnswering(context)
        when (ListenerPolicy.next(granted, answering, downtime.triedAt, now, insist)) {
            ListenerPolicy.Step.NONE -> return
            ListenerPolicy.Step.ASK -> ask(context, downtime, now)
            ListenerPolicy.Step.FORCE -> force(context, downtime, now)
        }
        warnIfLong(context, downtime, now)
    }

    /**
     * Pede por bem e, na primeira vez, volta para conferir: sem isso, o app
     * aberto só descobriria que o pedido não valeu na checagem seguinte.
     */
    private fun ask(context: Context, downtime: ListenerDowntime, now: Long) {
        downtime.start(now)
        if (downtime.triedAt == 0L) {
            downtime.triedAt = now
            main.postDelayed({ ensure(context) }, ListenerPolicy.HARD_AFTER_MS)
        }
        requestRebind(context)
    }

    private fun force(context: Context, downtime: ListenerDowntime, now: Long) {
        downtime.start(now)
        downtime.triedAt = now
        NoticeLog.add(context, "rebind")
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.UPSIDE_DOWN_CAKE) {
            release(context)
        } else {
            toggle(context)
        }
        requestRebind(context)
    }

    private fun warnIfLong(context: Context, downtime: ListenerDowntime, now: Long) {
        if (!ListenerPolicy.shouldWarn(downtime.since, downtime.warned, now)) return
        downtime.warned = true
        NoticePoster(context).stalled()
    }

    /**
     * Agenda a checagem periódica, que sobrevive a reiniciar o celular. A
     * de versões antigas do app não sobrevivia, e é trocada.
     */
    fun schedule(context: Context) {
        val scheduler = context.getSystemService(JobScheduler::class.java) ?: return
        if (scheduler.getPendingJob(JOB_ID)?.isPersisted == true) return
        val job = JobInfo.Builder(JOB_ID, ComponentName(context, ListenerCheckJob::class.java))
            .setPeriodic(EVERY_MS)
            .setPersisted(true)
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

    /** Se há uma parada em curso. */
    fun isDown(context: Context): Boolean = ListenerDowntime(context).since > 0L

    /**
     * Solta o vínculo que o sistema acha que ainda tem. O pedido de religar
     * sozinho é ignorado nesse caso; depois de soltar, ele cria um vínculo
     * novo, sem mexer no acesso que a pessoa deu.
     */
    @RequiresApi(Build.VERSION_CODES.UPSIDE_DOWN_CAKE)
    private fun release(context: Context) {
        try {
            NotificationListenerService.requestUnbind(component(context))
        } catch (failure: Exception) {
            NoticeLog.add(context, "rebind-failed")
        }
    }

    /**
     * Até o Android 13, onde não dá para soltar o vínculo: desliga e liga
     * em seguida. As duas ordens saem juntas porque o Android retira o
     * acesso da pessoa quando encontra o leitor desligado.
     */
    private fun toggle(context: Context) {
        enable(context, PackageManager.COMPONENT_ENABLED_STATE_DISABLED)
        enable(context, PackageManager.COMPONENT_ENABLED_STATE_ENABLED)
    }

    /**
     * Se o processo caiu no meio do [toggle], o leitor ficou desligado e o
     * Cajui some da lista de acessos do sistema: liga de novo, para a
     * pessoa ao menos poder dar o acesso outra vez.
     */
    private fun restore(context: Context) {
        val state = context.packageManager.getComponentEnabledSetting(component(context))
        if (state != PackageManager.COMPONENT_ENABLED_STATE_DISABLED) return
        NoticeLog.add(context, "restored")
        enable(context, PackageManager.COMPONENT_ENABLED_STATE_ENABLED)
    }

    private fun enable(context: Context, state: Int) =
        context.packageManager.setComponentEnabledSetting(
            component(context),
            state,
            PackageManager.DONT_KILL_APP,
        )
}
