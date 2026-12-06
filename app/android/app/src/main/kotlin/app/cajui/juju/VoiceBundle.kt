package app.cajui.juju

import android.content.Context
import org.apache.commons.compress.archivers.tar.TarArchiveInputStream
import org.apache.commons.compress.compressors.bzip2.BZip2CompressorInputStream
import java.io.File
import java.io.InputStream
import java.net.HttpURLConnection
import java.net.URL

/**
 * A voz da Juju no aparelho (BL-135): o modelo Kokoro em int8, com a
 * tabela de vozes e o espeak-ng que transforma o português em fonemas.
 *
 * Não vai dentro do APK: são uns 150 MB, que pesariam em quem nunca liga a
 * voz. A pessoa baixa uma vez, nos Ajustes, do pacote público do
 * sherpa-onnx (licença Apache 2.0); depois tudo roda sem internet. Do
 * pacote, fica só o que a voz em português usa — o modelo, as vozes, os
 * símbolos e o espeak-ng; os dicionários de chinês e inglês ficam de fora.
 */
class VoiceBundle(context: Context) {

    private val root = File(context.filesDir, "juju-voice")
    private val dir = File(root, "kokoro")
    private val ready = File(root, "ready")

    /** Se a voz já está no aparelho. */
    val isInstalled: Boolean get() = ready.exists()

    /** O modelo. */
    val model: String get() = File(dir, "model.int8.onnx").path

    /** A tabela de vozes. */
    val voices: String get() = File(dir, "voices.bin").path

    /** Os símbolos do modelo. */
    val tokens: String get() = File(dir, "tokens.txt").path

    /** Os dados do espeak-ng. */
    val espeak: String get() = File(dir, "espeak-ng-data").path

    /**
     * Baixa e guarda a voz, avisando o andamento de 0 a 100 em [progress].
     * Grava numa pasta temporária e só troca no fim: a voz pela metade
     * nunca é dada como pronta.
     */
    fun install(progress: (Int) -> Unit) {
        val temp = File(root, "kokoro-baixando").apply { deleteRecursively(); mkdirs() }
        val connection = URL(SOURCE).openConnection() as HttpURLConnection
        connection.instanceFollowRedirects = true
        // Sem prazo, a rede que cai no meio deixava o download "baixando"
        // para sempre (auditoria de 06/12).
        connection.connectTimeout = CONNECT_TIMEOUT_MS
        connection.readTimeout = READ_TIMEOUT_MS
        try {
            check(connection.responseCode == HttpURLConnection.HTTP_OK) { "download recusado" }
            val total = connection.contentLengthLong.takeIf { it > 0 } ?: EXPECTED_BYTES
            val counted = CountingStream(connection.inputStream) { read ->
                progress(((read * 100) / total).toInt().coerceIn(0, 99))
            }
            extract(counted, temp)
        } finally {
            connection.disconnect()
        }
        dir.deleteRecursively()
        check(temp.renameTo(dir)) { "não deu para guardar a voz" }
        ready.writeText(SOURCE)
        progress(100)
    }

    /** Apaga a voz do aparelho. */
    fun remove() {
        ready.delete()
        root.deleteRecursively()
    }

    private fun extract(input: InputStream, into: File) {
        TarArchiveInputStream(BZip2CompressorInputStream(input.buffered())).use { tar ->
            generateSequence { tar.nextEntry }.forEach { entry ->
                val name = entry.name.substringAfter('/', "")
                if (entry.isDirectory || !keeps(name)) return@forEach
                val target = File(into, name)
                val inside = into.canonicalPath + File.separator
                check(target.canonicalPath.startsWith(inside)) { "caminho fora da pasta" }
                target.parentFile?.mkdirs()
                target.outputStream().use { tar.copyTo(it) }
            }
        }
    }

    private fun keeps(name: String): Boolean =
        name in FILES || name.startsWith("espeak-ng-data/")

    /** Conta os bytes lidos, para a barra de andamento. */
    private class CountingStream(
        private val inner: InputStream,
        private val onRead: (Long) -> Unit,
    ) : InputStream() {
        private var count = 0L
        private var lastStep = -1L

        override fun read(): Int = inner.read().also { if (it >= 0) step(1) }

        override fun read(b: ByteArray, off: Int, len: Int): Int =
            inner.read(b, off, len).also { if (it > 0) step(it.toLong()) }

        override fun close() = inner.close()

        private fun step(read: Long) {
            count += read
            val now = count / STEP_BYTES
            if (now != lastStep) {
                lastStep = now
                onRead(count)
            }
        }
    }

    companion object {
        /** O pacote público do sherpa-onnx com o Kokoro multilíngue em int8. */
        const val SOURCE =
            "https://github.com/k2-fsa/sherpa-onnx/releases/download/tts-models/" +
                "kokoro-int8-multi-lang-v1_0.tar.bz2"

        /** O tamanho do pacote, para a tela dizer antes de baixar. */
        const val EXPECTED_BYTES = 132_400_000L

        private const val STEP_BYTES = 1_000_000L
        private const val CONNECT_TIMEOUT_MS = 15_000
        private const val READ_TIMEOUT_MS = 30_000
        private val FILES = setOf("model.int8.onnx", "voices.bin", "tokens.txt")
    }
}
