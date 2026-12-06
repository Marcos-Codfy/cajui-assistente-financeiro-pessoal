package app.cajui.notifications

import java.text.Normalizer

/**
 * A peneira grossa, antes de acordar o Flutter (BL-136).
 *
 * Com o app fechado, cada aviso na fila sobe um motor do Flutter inteiro
 * em segundo plano — segundos de processador e memória. Os apps de banco
 * mandam muita propaganda ("seu limite aumentou", "aproveite"), e cada
 * uma acordava o motor só para descobrir que não era compra. Aqui fica o
 * que nem tem cara de dinheiro movimentado.
 *
 * É mais larga que a leitura do domínio (`MovementReader`): na dúvida,
 * passa, e o domínio decide. Só sai o que não tem valor nenhum, ou o aviso
 * de banco sem nenhuma palavra de movimentação.
 */
object NoticePrefilter {

    /** "R$ 45,90", "R$45", "45,90". */
    private val money = Regex("""r\$\s?\d|\d,\d{2}\b""")

    /** Palavras que toda leitura de movimentação do domínio usa. */
    private val movementWords = listOf(
        "compra", "pix", "pagamento", "pagou", "pago", "transfer", "ted ",
        "doc ", "boleto", "receb", "deposito", "credito", "debito", "aprovad",
        "enviou", "enviad", "realizad", "efetuad",
    )

    /** Se o aviso [title] + [text] de [packageName] pode ser movimentação. */
    fun mayBeMovement(packageName: String, title: String, text: String): Boolean {
        val folded = fold("$title\n$text")
        if (!money.containsMatchIn(folded)) return false
        // A carteira escreve só o valor e o cartão: "R$ 45,90 com Visa".
        if (packageName in BankApps.wallets) return true
        return movementWords.any { folded.contains(it) }
    }

    /** Minúsculas e sem acento, como o `NoticeText.fold` do domínio. */
    fun fold(text: String): String =
        Normalizer.normalize(text.lowercase(), Normalizer.Form.NFD)
            .replace(Regex("\\p{M}+"), "")
            // O banco separa "R$" do número com espaço que não quebra, que o
            // `\s` do Java não reconhece (auditoria de 06/12).
            .replace(Regex("[\\s\\u00A0\\u202F]+"), " ")
}
