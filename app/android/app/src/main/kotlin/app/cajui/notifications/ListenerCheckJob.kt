package app.cajui.notifications

import android.app.job.JobParameters
import android.app.job.JobService

/**
 * A checagem do sistema, a cada 15 minutos, que religa o leitor quando o
 * MIUI o derrubou (BL-134). Roda em milissegundos e o Android junta com as
 * checagens de outros apps: quase não custa bateria.
 */
class ListenerCheckJob : JobService() {

    override fun onStartJob(params: JobParameters?): Boolean {
        ListenerKeeper.ensure(applicationContext)
        return false
    }

    override fun onStopJob(params: JobParameters?): Boolean = false
}
