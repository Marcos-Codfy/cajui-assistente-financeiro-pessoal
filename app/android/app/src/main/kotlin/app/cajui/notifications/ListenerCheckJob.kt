package app.cajui.notifications

import android.app.job.JobParameters
import android.app.job.JobService
import android.os.Handler
import android.os.Looper

/**
 * A checagem do sistema, a cada 15 minutos, que religa o leitor quando o
 * MIUI o derrubou (BL-134). Com o leitor de pé, roda em milissegundos e o
 * Android junta com as checagens de outros apps: quase não custa bateria.
 */
class ListenerCheckJob : JobService() {

    private val main = Handler(Looper.getMainLooper())

    /**
     * Só com o leitor parado a checagem fica acordada mais alguns segundos:
     * o bastante para obrigar o sistema, se o pedido por bem não valer.
     * Soltar antes deixaria isso para a checagem seguinte (BL-152).
     */
    override fun onStartJob(params: JobParameters?): Boolean {
        ListenerKeeper.ensure(applicationContext)
        if (!ListenerKeeper.isDown(applicationContext)) return false
        main.postDelayed({
            ListenerKeeper.ensure(applicationContext)
            jobFinished(params, false)
        }, ListenerPolicy.HARD_AFTER_MS + SLACK_MS)
        return true
    }

    override fun onStopJob(params: JobParameters?): Boolean {
        main.removeCallbacksAndMessages(null)
        return false
    }

    private companion object {
        const val SLACK_MS = 1_000L
    }
}
