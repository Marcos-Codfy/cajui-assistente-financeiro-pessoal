package app.cajui.voice

/** O som de uma frase, na memória, crescendo conforme chega. */
class SoundTape {
    private var data = FloatArray(EarTurn.RATE * 4)

    /** Quantas amostras já chegaram. */
    var size = 0
        private set

    /** Guarda mais [window]. */
    fun add(window: FloatArray) {
        if (size + window.size > data.size) data = data.copyOf(data.size * 2)
        window.copyInto(data, size)
        size += window.size
    }

    /** Uma cópia do som da amostra [start] em diante. */
    fun from(start: Int): FloatArray = data.copyOfRange(start.coerceIn(0, size), size)
}
