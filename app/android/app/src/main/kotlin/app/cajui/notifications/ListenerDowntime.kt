package app.cajui.notifications

import android.content.Context

/**
 * A parada em curso do leitor: desde quando, a última tentativa de religar
 * e se a pessoa já foi avisada. Fica em disco porque o sistema derruba o
 * processo junto com o leitor.
 */
class ListenerDowntime(context: Context) {

    private val prefs =
        context.getSharedPreferences("cajui-listener", Context.MODE_PRIVATE)

    /** Quando parou; 0 quando está tudo certo. */
    val since: Long get() = prefs.getLong(SINCE, 0L)

    /** A última tentativa de religar desta parada; 0 quando não houve. */
    var triedAt: Long
        get() = prefs.getLong(TRIED, 0L)
        set(value) = prefs.edit().putLong(TRIED, value).apply()

    /** Se o aviso desta parada já saiu. */
    var warned: Boolean
        get() = prefs.getBoolean(WARNED, false)
        set(value) = prefs.edit().putBoolean(WARNED, value).apply()

    /** Marca o começo da parada; a que já começou guarda a hora dela. */
    fun start(now: Long) {
        if (since == 0L) prefs.edit().putLong(SINCE, now).apply()
    }

    /** Voltou a responder. */
    fun clear() = prefs.edit().clear().apply()

    private companion object {
        const val SINCE = "downSince"
        const val TRIED = "triedAt"
        const val WARNED = "warned"
    }
}
