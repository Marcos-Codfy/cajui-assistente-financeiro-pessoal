package app.cajui.juju

import android.content.Context
import com.k2fsa.sherpa.onnx.OfflineTts
import com.k2fsa.sherpa.onnx.OfflineTtsConfig
import com.k2fsa.sherpa.onnx.OfflineTtsModelConfig
import com.k2fsa.sherpa.onnx.OfflineTtsVitsModelConfig
import java.io.File

/**
 * Uma voz extra da Juju (BL-144): um modelo Piper treinado a partir da
 * gravação de uma pessoa que autorizou o uso só neste app.
 *
 * Por isso desce do servidor da casa, com a chave de acesso no cabeçalho, e
 * não de um endereço público. O pacote traz o modelo, os símbolos e o
 * espeak-ng; depois de baixado, fala sem internet, como a Dora.
 */
class PiperVoice(
    context: Context,
    override val id: String,
    /** De onde baixar e com que cabeçalhos; `null` para quem só vai falar. */
    private val download: Pair<String, Map<String, String>>? = null,
) : VoiceSource {

    private val root = File(context.filesDir, "juju-voice-$id")
    private val dir = File(root, "piper")
    private val ready = File(root, "ready")

    override val isInstalled: Boolean get() = ready.exists()

    override val expectedBytes = EXPECTED_BYTES

    override val speaker = 0

    override val tuning = VoiceTuning.CLEAN

    override fun install(progress: (Int) -> Unit) {
        val (url, headers) = checkNotNull(download) { "voz sem endereço" }
        VoicePackage(url, EXPECTED_BYTES, headers).installInto(dir, ::keeps, progress)
        check(File(dir, MODEL).exists()) { "pacote sem o modelo" }
        ready.writeText(id)
        progress(100)
    }

    override fun remove() {
        ready.delete()
        root.deleteRecursively()
    }

    override fun open(threads: Int): OfflineTts {
        val vits = OfflineTtsVitsModelConfig(
            model = File(dir, MODEL).path,
            tokens = File(dir, "tokens.txt").path,
            dataDir = File(dir, "espeak-ng-data").path,
            // Os valores do Piper "medium": variação natural de tom e ritmo,
            // sem o tremido que ruído alto traz.
            noiseScale = NOISE,
            noiseScaleW = NOISE_W,
            lengthScale = 1.0f,
        )
        val model = OfflineTtsModelConfig(vits = vits, numThreads = threads)
        return OfflineTts(config = OfflineTtsConfig(model = model, maxNumSentences = 1))
    }

    private fun keeps(name: String): Boolean =
        name == MODEL || name == "tokens.txt" || name.startsWith("espeak-ng-data/")

    companion object {
        /** O tamanho aproximado do pacote, até o servidor dizer o certo. */
        const val EXPECTED_BYTES = 70_000_000L
        private const val MODEL = "model.onnx"
        private const val NOISE = 0.667f
        private const val NOISE_W = 0.8f
    }
}
