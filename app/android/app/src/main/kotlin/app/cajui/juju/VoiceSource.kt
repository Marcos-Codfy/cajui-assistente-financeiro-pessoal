package app.cajui.juju

import com.k2fsa.sherpa.onnx.OfflineTts

/**
 * Uma voz que a Juju pode usar (BL-144): a Dora, do Kokoro, ou uma voz
 * extra treinada no Piper. Cada uma sabe se está no aparelho, como se
 * baixa, como se apaga e como vira um sintetizador pronto.
 */
interface VoiceSource {

    /** O nome com que o Dart pede a voz: "dora", "cla". */
    val id: String

    /** Se a voz já está no aparelho. */
    val isInstalled: Boolean

    /** O tamanho do pacote, para a tela dizer antes de baixar. */
    val expectedBytes: Long

    /** Quem fala dentro do modelo: no Kokoro, a posição na tabela de vozes. */
    val speaker: Int

    /** Como a fala desta voz é tratada antes do alto-falante. */
    val tuning: VoiceTuning

    /** Baixa e guarda a voz, avisando o andamento de 0 a 100. */
    fun install(progress: (Int) -> Unit)

    /** Apaga a voz do aparelho. */
    fun remove()

    /** Carrega o modelo na memória; quem chama solta com `release()`. */
    fun open(threads: Int): OfflineTts
}
