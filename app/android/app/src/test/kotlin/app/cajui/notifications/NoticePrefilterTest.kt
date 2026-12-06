package app.cajui.notifications

import org.junit.Assert.assertFalse
import org.junit.Assert.assertTrue
import org.junit.Test

/**
 * A peneira antes do Flutter (BL-136): propaganda fica, e nenhuma
 * movimentação que o domínio leria pode ficar. Textos e valores fictícios.
 */
class NoticePrefilterTest {

    private val nubank = "com.nu.production"
    private val wallet = "com.google.android.apps.walletnfcrel"

    @Test
    fun `compra, Pix e pagamento passam`() {
        val moves = listOf(
            "Compra de R$ 45,90 APROVADA em MERCADO BOM PRECO.",
            "Você recebeu um Pix de R$ 150,00 de FULANO.",
            "Pix enviado: R$ 30,00 para Beltrano",
            "Pagamento de R$ 22,90 aprovado",
            "Transferência recebida de R$ 1.234,56",
            "Boleto de R$ 99,00 pago com sucesso",
            "Compra no débito de R$ 12,00 realizada",
        )
        moves.forEach { assertTrue(it, NoticePrefilter.mayBeMovement(nubank, "", it)) }
    }

    @Test
    fun `propaganda e aviso sem valor ficam`() {
        val noise = listOf(
            "Seu limite aumentou! Aproveite.",
            "Seu código de acesso é 482913",
            "Confira as novidades do app",
            "Ganhe até R$ 50,00 de desconto em parceiros",
        )
        noise.forEach { assertFalse(it, NoticePrefilter.mayBeMovement(nubank, "", it)) }
    }

    @Test
    fun `a carteira passa só com o valor`() {
        assertTrue(NoticePrefilter.mayBeMovement(wallet, "MERCADO", "R$ 45,90 com Visa •••• 1234"))
        assertFalse(NoticePrefilter.mayBeMovement(wallet, "Wallet", "Cartão adicionado"))
    }

    @Test
    fun `espaco que nao quebra entre R$ e o numero, sem centavos`() {
        assertTrue(NoticePrefilter.mayBeMovement(nubank, "", "Pix de R$ 50 recebido"))
        assertTrue(NoticePrefilter.mayBeMovement(nubank, "", "Compra de R$ 8 aprovada"))
    }

    @Test
    fun `o titulo tambem conta`() {
        assertTrue(NoticePrefilter.mayBeMovement(nubank, "Compra aprovada", "R$ 8,00 em CAFE"))
    }
}
