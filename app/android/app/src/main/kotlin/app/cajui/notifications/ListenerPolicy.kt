package app.cajui.notifications

/**
 * O que fazer com o leitor de notificações, decidido só com os fatos: sem
 * Android aqui dentro, dá para provar cada caso num teste (BL-152).
 */
object ListenerPolicy {

    /** Quanto se espera o sistema religar por bem antes de obrigar. */
    const val HARD_AFTER_MS = 20_000L

    /**
     * Quanto tempo parado até avisar a pessoa. Passa de uma checagem de 15
     * minutos: quando o aviso sai, obrigar o sistema também já falhou.
     */
    const val WARN_AFTER_MS = 25 * 60 * 1000L

    /** O próximo passo. */
    enum class Step {
        /** Está tudo certo, ou a pessoa não deu o acesso. */
        NONE,

        /** Pede ao sistema para religar: barato, e costuma bastar. */
        ASK,

        /** Desliga e liga o componente, que obriga o sistema a religar. */
        FORCE,
    }

    /**
     * [triedAt] é a hora da última tentativa desde que o leitor parou; 0
     * quando ainda não houve. [insist] é a pessoa tocando em Religar: quem
     * pediu na tela não espera prazo nenhum.
     */
    fun next(
        granted: Boolean,
        answering: Boolean,
        triedAt: Long,
        now: Long,
        insist: Boolean = false,
    ): Step = when {
        !granted || answering -> Step.NONE
        insist -> Step.FORCE
        triedAt == 0L -> Step.ASK
        // Relógio do aparelho atrasado: a espera nunca terminaria.
        now < triedAt -> Step.FORCE
        now - triedAt >= HARD_AFTER_MS -> Step.FORCE
        else -> Step.ASK
    }

    /**
     * Se já é hora de avisar que a leitura parou em [downSince] (0 quando
     * não parou). Um aviso por parada: repetir a cada checagem cansa.
     */
    fun shouldWarn(downSince: Long, warned: Boolean, now: Long): Boolean =
        downSince > 0L && !warned && now - downSince >= WARN_AFTER_MS
}
