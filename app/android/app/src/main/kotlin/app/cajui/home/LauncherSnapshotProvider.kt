package app.cajui.home

import android.content.ContentProvider
import android.content.ContentValues
import android.content.Context
import android.database.Cursor
import android.database.MatrixCursor
import android.net.Uri

/**
 * Entrega ao launcher do dono (`dev.marcos.launcher`) o número do widget
 * grande, para o card "Sobra do mês" do Painel dele. O Android não deixa
 * um app ler as preferências de outro: este provedor é a porta, e só de
 * leitura.
 *
 * Exportado, mas só responde ao pacote da lista: qualquer outro app recebe
 * `null`, como se o provedor não existisse. O widget continua lendo o
 * [HomeSnapshotStore] direto; nada aqui muda o que ele mostra.
 */
class LauncherSnapshotProvider : ContentProvider() {

    override fun onCreate(): Boolean = true

    override fun query(
        uri: Uri,
        projection: Array<out String>?,
        selection: String?,
        selectionArgs: Array<out String>?,
        sortOrder: String?,
    ): Cursor? {
        val context = context ?: return null
        if (!isAllowedCaller(callingPackage)) return null
        if (uri.lastPathSegment != PATH) return null
        val cursor = MatrixCursor(LauncherSnapshotRow.COLUMNS)
        val store = HomeSnapshotStore(context)
        // Sem retrato ainda, o cursor vai vazio: o launcher mostra o card sem número.
        if (store.exists) cursor.addRow(rowOf(store).values())
        cursor.setNotificationUri(context.contentResolver, uri)
        return cursor
    }

    private fun rowOf(store: HomeSnapshotStore) = LauncherSnapshotRow(
        label = store.label,
        amount = store.amount,
        caption = store.caption,
        current = store.isCurrent(),
        hidden = store.hidden,
        savedAt = store.savedAt,
        nextBill = store.bills().firstOrNull(),
        reviewCount = store.reviewCount(),
        voucherLabel = store.voucherLabel,
        voucherAmount = store.voucherAmount,
    )

    override fun getType(uri: Uri): String? = null

    override fun insert(uri: Uri, values: ContentValues?): Uri? = readOnly()

    override fun update(uri: Uri, values: ContentValues?, selection: String?, args: Array<out String>?): Int =
        readOnly()

    override fun delete(uri: Uri, selection: String?, args: Array<out String>?): Int = readOnly()

    private fun readOnly(): Nothing = throw UnsupportedOperationException("Somente leitura")

    companion object {
        /** Os únicos apps que podem ler. Lista fixa: nada de permissão que outro app possa pedir. */
        val ALLOWED_CALLERS = setOf("dev.marcos.launcher")

        private const val PATH = "snapshot"

        /** Se o pacote que pergunta está na lista; nome igual, sem prefixo nem curinga. */
        fun isAllowedCaller(callingPackage: String?): Boolean = callingPackage in ALLOWED_CALLERS

        /** `content://<applicationId>.launcher/snapshot`: a variante demo tem a sua. */
        fun uri(context: Context): Uri = Uri.parse("content://${context.packageName}.launcher/$PATH")
    }
}
