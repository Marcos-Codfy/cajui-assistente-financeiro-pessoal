package app.cajui.juju

/**
 * Como a fala de uma voz é tratada antes do alto-falante (09/12/2026).
 *
 * Cada modelo sai de um jeito. O Kokoro em int8 (a Dora) sai baixo, com
 * ronco e dois apitos fixos, e precisa de limpeza e de volume. O Piper (a
 * Cla) já sai limpo e alto: o mesmo ganho de 3 levava o pico dela a quase
 * 3 e amassava de 4% a 10% do som no limitador — era o ruído que o dono
 * ouvia no celular e que as amostras geradas no PC não tinham.
 */
data class VoiceTuning(
    /** Quanto o volume é multiplicado. */
    val gain: Float,
    /** Se passa pelo passa-altas, pelos rejeita-faixa e pelo limitador. */
    val cleanup: Boolean,
    /** O realce de volume do Android, em milésimos de decibel; 0 desliga. */
    val boostMb: Int,
    /** Daqui para cima, o pico é arredondado em vez de passar do teto. */
    val knee: Float = VoiceFilter.KNEE,
    /** O passo da fala antes da velocidade escolhida: abaixo de 1, mais calma. */
    val pace: Float = 1f,
) {
    companion object {
        /** A Dora: o tratamento calibrado para o Kokoro em int8. */
        val KOKORO = VoiceTuning(gain = VoiceFilter.GAIN, cleanup = true, boostMb = 400)

        /**
         * A Cla: a fala sai como o modelo gera, só com a rampa de entrada. O
         * volume sobe 10%, o que o dono escolheu de ouvido depois de testar
         * +20% (09/12/2026). O ganho fica aqui no app, para a cópia de
         * depuração mostrar o som exato que sai; a fala dela chega com pico
         * perto de 0,93, e só os picos raros acima de 0,95 são arredondados.
         *
         * O passo é 14% mais calmo (23/12/2026): com os descansos, a fala fica
         * entre 10 e 12 letras por segundo, o ritmo das gravações da Cla. Só
         * com 8%, frase cheia de valores ainda corria.
         */
        val CLEAN = VoiceTuning(gain = 1.1f, cleanup = false, boostMb = 0, knee = 0.95f, pace = 0.86f)
    }
}
