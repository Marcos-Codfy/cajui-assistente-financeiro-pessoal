package app.cajui.home

import org.junit.Assert.assertArrayEquals
import org.junit.Assert.assertEquals
import org.junit.Test

/** A linha do launcher: o contrato das colunas não pode mudar sem o launcher saber. */
class LauncherSnapshotRowTest {

    private val full = LauncherSnapshotRow(
        label = "Sobra do mês",
        amount = "R$ 601,02",
        caption = "até dia 30",
        current = true,
        hidden = false,
        savedAt = 1_764_000_000_000L,
        nextBill = WidgetBill("Luz", "2026-12-10", "vence dia 10"),
        reviewCount = 3,
        voucherLabel = "Vale",
        voucherAmount = "R$ 120,00",
    )

    @Test
    fun `columns keep the names and order of the launcher contract`() {
        assertArrayEquals(
            arrayOf(
                "label", "amount", "caption", "current", "hidden", "saved_at",
                "next_bill_name", "next_bill_day", "review_count", "voucher_label", "voucher_amount",
            ),
            LauncherSnapshotRow.COLUMNS,
        )
    }

    @Test
    fun `values follow the column order with booleans as 1 and 0`() {
        assertArrayEquals(
            arrayOf<Any>(
                "Sobra do mês", "R$ 601,02", "até dia 30", 1, 0, 1_764_000_000_000L,
                "Luz", "vence dia 10", 3, "Vale", "R$ 120,00",
            ),
            full.values(),
        )
    }

    @Test
    fun `a stale and hidden snapshot is told as 0 and 1`() {
        val values = full.copy(current = false, hidden = true).values()
        assertEquals(0, values[LauncherSnapshotRow.COLUMNS.indexOf("current")])
        assertEquals(1, values[LauncherSnapshotRow.COLUMNS.indexOf("hidden")])
    }

    @Test
    fun `no bill and no voucher become empty text, never null`() {
        val values = full.copy(nextBill = null, voucherLabel = null, voucherAmount = null).values()
        listOf("next_bill_name", "next_bill_day", "voucher_label", "voucher_amount").forEach {
            assertEquals(it, "", values[LauncherSnapshotRow.COLUMNS.indexOf(it)])
        }
    }

    @Test
    fun `there is one value per column`() {
        assertEquals(LauncherSnapshotRow.COLUMNS.size, full.values().size)
    }
}
