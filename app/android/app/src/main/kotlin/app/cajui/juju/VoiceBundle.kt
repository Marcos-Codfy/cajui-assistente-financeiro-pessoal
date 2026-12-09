package app.cajui.juju

import android.content.Context
import com.k2fsa.sherpa.onnx.OfflineTts
import com.k2fsa.sherpa.onnx.OfflineTtsConfig
import com.k2fsa.sherpa.onnx.OfflineTtsKokoroModelConfig
import com.k2fsa.sherpa.onnx.OfflineTtsModelConfig
import java.io.File

/**
 * A voz da Dora no aparelho (BL-135): o modelo Kokoro em int8, com a
 * tabela de vozes e o espeak-ng que transforma o português em fonemas.
 *
 * Não vai dentro do APK: são uns 150 MB, que pesariam em quem nunca liga a
 * voz. A pessoa baixa uma vez, nos Ajustes, do pacote público do
 * sherpa-onnx (licença Apache 2.0); depois tudo roda sem internet. Do
 * pacote, fica só o que a voz em português usa — o modelo, as vozes, os
 * símbolos e o espeak-ng; os dicionários de chinês e inglês ficam de fora.
 */
class VoiceBundle(context: Context) : VoiceSource {

    private val root = File(context.filesDir, "juju-voice")
    private val dir = File(root, "kokoro")
    private val ready = File(root, "ready")

    override val id = ID

    override val isInstalled: Boolean get() = ready.exists()

    override val expectedBytes = EXPECTED_BYTES

    override val speaker = DORA

    override val tuning = VoiceTuning.KOKORO

    override fun install(progress: (Int) -> Unit) {
        VoicePackage(SOURCE, EXPECTED_BYTES).installInto(dir, ::keeps, progress)
        ready.writeText(SOURCE)
        progress(100)
    }

    override fun remove() {
        ready.delete()
        root.deleteRecursively()
    }

    override fun open(threads: Int): OfflineTts {
        val kokoro = OfflineTtsKokoroModelConfig(
            model = File(dir, "model.int8.onnx").path,
            voices = File(dir, "voices.bin").path,
            tokens = File(dir, "tokens.txt").path,
            dataDir = File(dir, "espeak-ng-data").path,
            lang = "pt-br",
        )
        val model = OfflineTtsModelConfig(kokoro = kokoro, numThreads = threads)
        return OfflineTts(config = OfflineTtsConfig(model = model, maxNumSentences = 1))
    }

    private fun keeps(name: String): Boolean =
        name in FILES || name.startsWith("espeak-ng-data/")

    companion object {
        /** O nome da voz para o Dart. */
        const val ID = "dora"

        /** O pacote público do sherpa-onnx com o Kokoro multilíngue em int8. */
        const val SOURCE =
            "https://github.com/k2-fsa/sherpa-onnx/releases/download/tts-models/" +
                "kokoro-int8-multi-lang-v1_0.tar.bz2"

        /** O tamanho do pacote, para a tela dizer antes de baixar. */
        const val EXPECTED_BYTES = 132_400_000L

        /** A `pf_dora` na tabela de vozes do Kokoro v1.0 do sherpa-onnx. */
        private const val DORA = 42
        private val FILES = setOf("model.int8.onnx", "voices.bin", "tokens.txt")
    }
}
