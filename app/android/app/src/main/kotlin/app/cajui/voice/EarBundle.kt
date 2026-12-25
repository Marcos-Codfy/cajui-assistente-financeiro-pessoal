package app.cajui.voice

import android.app.ActivityManager
import android.content.Context
import android.os.Build
import com.k2fsa.sherpa.onnx.OfflineModelConfig
import com.k2fsa.sherpa.onnx.OfflineRecognizer
import com.k2fsa.sherpa.onnx.OfflineRecognizerConfig
import com.k2fsa.sherpa.onnx.OfflineTransducerModelConfig
import java.io.File
import java.net.HttpURLConnection
import java.net.URL

/**
 * O reconhecedor de fala do próprio Cajui (24/12/2026): o Parakeet TDT 0.6B
 * v3, da NVIDIA (licença CC BY 4.0), no formato do sherpa-onnx.
 *
 * O reconhecedor que vem no celular muda de um para outro, e no Poco não
 * respondia. Este é igual em todos, funciona sem internet e o som não sai do
 * aparelho. Não vai no APK, porque pesa: baixa uma vez, de uma versão fixa.
 */
class EarBundle(private val context: Context) {

    private val root = File(context.filesDir, "juju-ear")
    private val dir = File(root, "parakeet")
    private val ready = File(root, "ready")
    private val opening = EarOpening(File(root, "opening"))
    private val download = EarDownload(FILES, ::connect)

    /** Se este celular aguenta: 64 bits e memória para o modelo aberto. */
    val isSupported: Boolean by lazy {
        Build.VERSION.SDK_INT >= Build.VERSION_CODES.O &&
            Build.SUPPORTED_64_BIT_ABIS.isNotEmpty() &&
            memory() >= NEEDED_MEMORY
    }

    /** Se já está no aparelho, e é o modelo que foi testado. */
    val isInstalled: Boolean
        get() = isSupported && ready.exists() && download.isIn(dir)

    /** Baixa e guarda, avisando o andamento de 0 a 100. */
    fun install(progress: (Int) -> Unit) {
        root.mkdirs()
        check(root.usableSpace >= NEEDED_SPACE) { "sem espaço" }
        download.into(dir, progress)
        opening.forget()
        ready.writeText(SOURCE)
        progress(100)
    }

    /** Apaga do aparelho. */
    fun remove() {
        ready.delete()
        root.deleteRecursively()
    }

    /** Abre o modelo; quem chama solta com `release()`. */
    fun open(): OfflineRecognizer = opening.guard {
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
        OfflineRecognizer(config = OfflineRecognizerConfig(modelConfig = model))
    }

    private fun connect(name: String) =
        (URL("$SOURCE/$name").openConnection() as HttpURLConnection).run {
            // Sem prazo, a rede que cai no meio deixaria "baixando" para sempre.
            connectTimeout = CONNECT_TIMEOUT_MS
            readTimeout = READ_TIMEOUT_MS
            check(responseCode == HttpURLConnection.HTTP_OK) { "download recusado" }
            inputStream
        }

    private fun path(name: String): String = File(dir, name).path

    private fun memory(): Long {
        val info = ActivityManager.MemoryInfo()
        context.getSystemService(ActivityManager::class.java).getMemoryInfo(info)
        return info.totalMem
    }

    companion object {
        private val FILES = listOf(
            EarFile(
                "encoder.int8.onnx",
                653_312_901L,
                "75746d7d8c3c386eb12e4a853f97bc821c577f2635aba078777ed3466c5dfd2f",
            ),
            EarFile(
                "decoder.int8.onnx",
                11_845_274L,
                "0222a86147299d4dee90edf95b6d13827edb42ad8b7c9cf0b2582f030937c0b5",
            ),
            EarFile(
                "joiner.int8.onnx",
                6_355_277L,
                "cbd02f3696e9944970111fb439d9c3fd365a80374565f13f2b9c7007d253fc98",
            ),
            EarFile(
                "tokens.txt",
                93_939L,
                "d58544679ea4bc6ac563d1f545eb7d474bd6cfa467f0a6e2c1dc1c7d37e3c35d",
            ),
        )

        /** O tamanho do download, para a tela dizer antes de baixar. */
        val EXPECTED_BYTES = FILES.sumOf { it.bytes }

        /** O endereço leva a versão: o que está nele não muda. */
        private const val SOURCE =
            "https://huggingface.co/csukuangfj/" +
                "sherpa-onnx-nemo-parakeet-tdt-0.6b-v3-int8/resolve/" +
                "1b9656b62082e659d631466eedad15e7fa75b2e0"
        private const val CONNECT_TIMEOUT_MS = 15_000
        private const val READ_TIMEOUT_MS = 30_000
        private const val THREADS = 4

        /** O modelo aberto ocupa perto de 700 MB, no disco e na memória. */
        private const val NEEDED_SPACE = 900_000_000L

        /** Celular de 6 GB para cima: o sistema informa um pouco menos. */
        private const val NEEDED_MEMORY = 5_000_000_000L
    }
}
