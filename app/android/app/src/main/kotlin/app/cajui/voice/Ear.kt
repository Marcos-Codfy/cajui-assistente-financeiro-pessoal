package app.cajui.voice

/**
 * Quem ouve uma frase na conversa por voz (24/12/2026): o reconhecedor do
 * Android ([AndroidEar]) ou o do próprio Cajui ([OwnEar]).
 *
 * Os dois contam o que acontece do mesmo jeito, por [Heard], e sempre
 * terminam: em `final`, `nothing` ou `failed`.
 */
interface Ear {
    /** Começa a ouvir uma frase; a escuta anterior, se havia, encerra. */
    fun listen()

    /** Para de ouvir e solta o microfone, sem avisar nada. */
    fun stop()
}

/**
 * O que a escuta conta: `level` (0 a 1), `partial` e `final` (texto),
 * `nothing` (ninguém falou) e `failed`. Sempre na linha principal.
 */
fun interface Heard {
    /** Aconteceu [type], com [value] quando há o que dizer. */
    fun on(type: String, value: Any?)
}
