package app.cajui.home

/**
 * A linha que o launcher do dono lê pelo [LauncherSnapshotProvider]: o
 * mesmo que o widget grande mostra, já em texto.
 *
 * Fica separada do provedor para dar para testar sem Android: aqui não há
 * Context nem cursor, só a ordem das colunas e a troca de nulo por vazio.
 * Das contas vai só a próxima — o launcher mostra um card, e não há por
 * que entregar a lista inteira a outro app.
 */
data class LauncherSnapshotRow(
    val label: String,
    val amount: String,
    val caption: String,
    val current: Boolean,
    val hidden: Boolean,
    val savedAt: Long,
    val nextBill: WidgetBill?,
    val reviewCount: Int,
    val voucherLabel: String?,
    val voucherAmount: String?,
) {

    /** Os valores na ordem de [COLUMNS]; booleano vira 1/0, ausente vira texto vazio. */
    fun values(): Array<Any> = arrayOf(
        label,
        amount,
        caption,
        if (current) 1 else 0,
        if (hidden) 1 else 0,
        savedAt,
        nextBill?.name.orEmpty(),
        nextBill?.day.orEmpty(),
        reviewCount,
        voucherLabel.orEmpty(),
        voucherAmount.orEmpty(),
    )

    companion object {
        /** Os nomes das colunas: é o contrato com o launcher, não mudar. */
        val COLUMNS = arrayOf(
            "label",
            "amount",
            "caption",
            "current",
            "hidden",
            "saved_at",
            "next_bill_name",
            "next_bill_day",
            "review_count",
            "voucher_label",
            "voucher_amount",
        )
    }
}
