package app.cajui.voice

import java.io.File
import java.io.InputStream
import java.security.MessageDigest

/** Um arquivo do modelo: o nome, o tamanho e a assinatura do que foi testado. */
data class EarFile(val name: String, val bytes: Long, val sha256: String)

/**
 * Baixa os arquivos do modelo e só os aceita se forem, byte a byte, os que
 * foram testados.
 *
 * Em 25/12/2026 o pacote público foi trocado no mesmo endereço: o modelo novo
 * pedia um arquivo a mais, e o app fechava ao abri-lo. O erro acontece no
 * código nativo, onde não há exceção para tratar; por isso a conferência é
 * antes de abrir.
 */
class EarDownload(
    private val files: List<EarFile>,
    private val open: (String) -> InputStream,
) {
    private val total = files.sumOf { it.bytes }

    /** Se [dir] tem todos os arquivos, no tamanho certo. */
    fun isIn(dir: File): Boolean =
        files.all { File(dir, it.name).length() == it.bytes }

    /** Baixa para [dir], de uma vez só, com [progress] de 0 a 99. */
    fun into(dir: File, progress: (Int) -> Unit) {
        val temp = File(dir.parentFile, "${dir.name}-baixando").apply {
            deleteRecursively()
            mkdirs()
        }
        var before = 0L
        for (file in files) {
            fetch(file, File(temp, file.name)) { read ->
                progress(((before + read) * 100 / total).toInt().coerceIn(0, 99))
            }
            before += file.bytes
        }
        dir.deleteRecursively()
        check(temp.renameTo(dir)) { "não deu para guardar o modelo" }
    }

    private fun fetch(file: EarFile, target: File, onRead: (Long) -> Unit) {
        val digest = MessageDigest.getInstance("SHA-256")
        var read = 0L
        open(file.name).use { input ->
            target.outputStream().use { output ->
                val buffer = ByteArray(BUFFER)
                while (true) {
                    val count = input.read(buffer)
                    if (count < 0) break
                    read += count
                    // Maior que o esperado já é outro arquivo: não enche o disco.
                    check(read <= file.bytes) { "${file.name} mudou" }
                    digest.update(buffer, 0, count)
                    output.write(buffer, 0, count)
                    onRead(read)
                }
            }
        }
        val sum = digest.digest().joinToString("") { "%02x".format(it) }
        check(sum == file.sha256) { "${file.name} não é o que foi testado" }
    }

    private companion object {
        const val BUFFER = 256 * 1024
    }
}
