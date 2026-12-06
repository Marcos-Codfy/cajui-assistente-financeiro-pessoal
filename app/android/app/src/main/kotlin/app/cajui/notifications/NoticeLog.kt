package app.cajui.notifications

import android.content.Context
import org.json.JSONObject
import java.io.File

/**
 * O diário curto da leitura das notificações (BL-134): quando o leitor
 * ligou e caiu, e o que aconteceu com cada aviso de banco.
 *
 * Existe porque, no Poco, a leitura falhava "do nada" e não havia como
 * saber se o aviso nem chegou ou se chegou e foi descartado. Guarda só o
 * banco, a hora e o desfecho — nunca valor, nome ou texto (RN-797).
 */
object NoticeLog {

    /** Quantas linhas ficam: o bastante para uma semana de compras. */
    private const val MAX_LINES = 60

    private val LOCK = Any()

    /** Anota [event], do banco [bank] quando houver. */
    fun add(context: Context, event: String, bank: String? = null) = synchronized(LOCK) {
        val file = file(context)
        val line = JSONObject()
            .put("at", System.currentTimeMillis())
            .put("event", event)
            .put("bank", bank.orEmpty())
            .toString()
        val kept = lines(file).takeLast(MAX_LINES - 1) + line
        file.writeText(kept.joinToString("") { it + "\n" })
    }

    /** As linhas, da mais nova para a mais antiga. */
    fun recent(context: Context): List<Map<String, Any?>> = synchronized(LOCK) {
        lines(file(context)).reversed().mapNotNull { line ->
            try {
                val item = JSONObject(line)
                item.keys().asSequence().associateWith { key -> item.opt(key) }
            } catch (broken: Exception) {
                null
            }
        }
    }

    private fun file(context: Context): File =
        File(File(context.filesDir, "bank-notices").apply { mkdirs() }, "log.jsonl")

    private fun lines(file: File): List<String> =
        if (file.exists()) file.readLines().filter { it.isNotBlank() } else emptyList()
}
