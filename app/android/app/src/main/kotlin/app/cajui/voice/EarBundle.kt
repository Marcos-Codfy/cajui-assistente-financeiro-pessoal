package app.cajui.voice

import android.app.ActivityManager
import android.content.Context
import android.os.Build
import app.cajui.juju.VoicePackage
import com.k2fsa.sherpa.onnx.OfflineModelConfig
import com.k2fsa.sherpa.onnx.OfflineRecognizer
import com.k2fsa.sherpa.onnx.OfflineRecognizerConfig
import com.k2fsa.sherpa.onnx.OfflineTransducerModelConfig
import java.io.File

/**
 * O reconhecedor de fala do próprio Cajui (24/12/2026): o Parakeet TDT 0.6B
 * v3, da NVIDIA (licença CC BY 4.0), no formato do sherpa-onnx.
 *
 * O reconhecedor que vem no celular muda de um para outro, e no Poco não
 * respondia. Este é igual em todos, funciona sem internet e o som não sai do
 * aparelho. Não vai no APK, porque pesa: baixa uma vez, do pacote público.
 */
class EarBundle(private val context: Context) {

    private val root = File(context.filesDir, "juju-ear")
    private val dir = File(root, "parakeet")
    private val ready = File(root, "ready")

    /** Se este celular aguenta: 64 bits e memória para o modelo aberto. */
    val isSupported: Boolean by lazy {
        Build.VERSION.SDK_INT >= Build.VERSION_CODES.O &&
            Build.SUPPORTED_64_BIT_ABIS.isNotEmpty() &&
            memory() >= NEEDED_MEMORY
    }

    /** Se já está no aparelho. */
    val isInstalled: Boolean get() = isSupported && ready.exists()

    /** Baixa e guarda, avisando o andamento de 0 a 100. */
    fun install(progress: (Int) -> Unit) {
        root.mkdirs()
        check(root.usableSpace >= NEEDED_SPACE) { "sem espaço" }
        VoicePackage(SOURCE, EXPECTED_BYTES).installInto(dir, FILES::contains, progress)
        check(FILES.all { File(dir, it).length() > 0 }) { "pacote incompleto" }
        ready.writeText(SOURCE)
        progress(100)
    }

    /** Apaga do aparelho. */
    fun remove() {
        ready.delete()
        root.deleteRecursively()
    }

    /** Abre o modelo; quem chama solta com `release()`. */
    fun open(): OfflineRecognizer {
        val model = OfflineModelConfig(
            transducer = OfflineTransducerModelConfig(
                encoder = path("encoder.int8.onnx"),
                decoder = path("decoder.int8.onnx"),
                joiner = path("joiner.int8.onnx"),
            ),
            tokens = path("tokens.txt"),
            numThreads = THREADS,
            modelType = "nemo_transducer",
        )
        return OfflineRecognizer(config = OfflineRecognizerConfig(modelConfig = model))
    }

    private fun path(name: String): String = File(dir, name).path

    private fun memory(): Long {
        val info = ActivityManager.MemoryInfo()
        context.getSystemService(ActivityManager::class.java).getMemoryInfo(info)
        return info.totalMem
    }

    companion object {
        /** O tamanho do pacote, para a tela dizer antes de baixar. */
        const val EXPECTED_BYTES = 488_343_609L

        private const val SOURCE =
            "https://github.com/k2-fsa/sherpa-onnx/releases/download/asr-models/" +
                "sherpa-onnx-nemo-parakeet-tdt-0.6b-v3-int8.tar.bz2"
        private const val THREADS = 4

        /** O modelo aberto ocupa perto de 700 MB, no disco e na memória. */
        private const val NEEDED_SPACE = 900_000_000L

        /** Celular de 6 GB para cima: o sistema informa um pouco menos. */
        private const val NEEDED_MEMORY = 5_000_000_000L

        private val FILES = setOf(
            "encoder.int8.onnx",
            "decoder.int8.onnx",
            "joiner.int8.onnx",
            "tokens.txt",
        )
    }
}
