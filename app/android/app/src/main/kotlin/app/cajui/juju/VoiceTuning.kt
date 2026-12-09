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
) {
    companion object {
        /** A Dora: o tratamento calibrado para o Kokoro em int8. */
        val KOKORO = VoiceTuning(gain = VoiceFilter.GAIN, cleanup = true, boostMb = 400)

        /** A Cla: a fala sai como o modelo gera, só com a rampa de entrada. */
        val CLEAN = VoiceTuning(gain = 1f, cleanup = false, boostMb = 0)
    }
}
