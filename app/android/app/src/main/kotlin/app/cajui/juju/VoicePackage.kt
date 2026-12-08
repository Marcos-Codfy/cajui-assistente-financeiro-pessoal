package app.cajui.juju

import org.apache.commons.compress.archivers.tar.TarArchiveInputStream
import org.apache.commons.compress.compressors.bzip2.BZip2CompressorInputStream
import java.io.File
import java.io.InputStream
import java.net.HttpURLConnection
import java.net.URL

/**
 * Baixa e abre o pacote `.tar.bz2` de uma voz, avisando o andamento.
 *
 * É o mesmo caminho para a Dora (pacote público do sherpa-onnx) e para as
 * vozes extras (BL-144), que descem do servidor da casa com a chave de
 * acesso no cabeçalho. Grava numa pasta temporária e só troca no fim: a voz
 * pela metade nunca é dada como pronta.
 */
class VoicePackage(
    private val url: String,
    private val expectedBytes: Long,
    private val headers: Map<String, String> = emptyMap(),
) {

    /**
     * Baixa para [dir], guardando só os arquivos que [keeps] aceita (o
     * caminho sem a pasta de cima do pacote), com [progress] de 0 a 99.
     */
    fun installInto(dir: File, keeps: (String) -> Boolean, progress: (Int) -> Unit) {
        val temp = File(dir.parentFile, "${dir.name}-baixando").apply {
            deleteRecursively()
            mkdirs()
        }
        val connection = URL(url).openConnection() as HttpURLConnection
        connection.instanceFollowRedirects = true
        // Sem prazo, a rede que cai no meio deixava o download "baixando"
        // para sempre (auditoria de 06/12).
        connection.connectTimeout = CONNECT_TIMEOUT_MS
        connection.readTimeout = READ_TIMEOUT_MS
        headers.forEach { (name, value) -> connection.setRequestProperty(name, value) }
        try {
            check(connection.responseCode == HttpURLConnection.HTTP_OK) { "download recusado" }
            val total = connection.contentLengthLong.takeIf { it > 0 } ?: expectedBytes
            val counted = CountingStream(connection.inputStream) { read ->
                progress(((read * 100) / total).toInt().coerceIn(0, 99))
            }
            extract(counted, temp, keeps)
        } finally {
            connection.disconnect()
        }
        dir.deleteRecursively()
        check(temp.renameTo(dir)) { "não deu para guardar a voz" }
    }

    private fun extract(input: InputStream, into: File, keeps: (String) -> Boolean) {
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

    private companion object {
        const val STEP_BYTES = 1_000_000L
        const val CONNECT_TIMEOUT_MS = 15_000
        const val READ_TIMEOUT_MS = 30_000
    }
}
