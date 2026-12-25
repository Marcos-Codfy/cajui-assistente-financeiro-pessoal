package app.cajui.voice

import com.k2fsa.sherpa.onnx.OfflineRecognizer
import java.util.concurrent.Executors

/**
 * O modelo aberto e a fila de quem quer transcrever.
 *
 * Um por processo: abrir leva segundos, e a conversa reabre o microfone a
 * cada vez. Tudo passa por uma linha só, então soltar o modelo nunca pega
 * uma transcrição no meio.
 */
object EarEngine {
    private val line = Executors.newSingleThreadExecutor { Thread(it, "juju-ouvido") }
    private var model: OfflineRecognizer? = null

    /** O modelo não abriu: quem ouve passa a ser o reconhecedor do Android. */
    @Volatile
    var isBroken = false
        private set

    /** Abre o modelo de [bundle], se ainda não está aberto. */
    fun warm(bundle: EarBundle) = line.execute { ready(bundle) }

    /** Transcreve [sound] (16 kHz, de -1 a 1); `null` em [done] se não deu. */
    fun transcribe(bundle: EarBundle, sound: FloatArray, done: (String?) -> Unit) =
        line.execute {
            done(ready(bundle)?.let { runCatching { read(it, sound) }.getOrNull() })
        }

    /** O app foi para o fundo: o modelo sai da memória. */
    fun cool() = line.execute {
        model?.release()
        model = null
    }

    /** Baixado de novo: o defeito de antes não vale mais. */
    fun renew() {
        isBroken = false
    }

    private fun ready(bundle: EarBundle): OfflineRecognizer? {
        model?.let { return it }
        if (isBroken || !bundle.isInstalled) return null
        model = runCatching { bundle.open() }.getOrNull()
        isBroken = model == null
        return model
    }

    private fun read(recognizer: OfflineRecognizer, sound: FloatArray): String {
        val stream = recognizer.createStream()
        try {
            stream.acceptWaveform(sound, EarTurn.RATE)
            recognizer.decode(stream)
            return EarText.clean(recognizer.getResult(stream).text)
        } finally {
            stream.release()
        }
    }
}
