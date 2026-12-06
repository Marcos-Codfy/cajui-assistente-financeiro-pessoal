package app.cajui.juju;

import kotlin.jvm.functions.Function1;

/**
 * Quem recebe a fala, pedaço a pedaço, do sherpa-onnx (BL-135).
 *
 * O lado nativo do sherpa-onnx chama de volta {@code invoke(float[])} com
 * retorno {@code Integer}, pelo nome e pela assinatura exata. O lambda do
 * Kotlin, depois do R8, não tinha mais esse método, e o app abortava ao
 * falar, só na versão de uso (S22, 06/12/2026). Em Java a assinatura é a
 * que está escrita, e a regra em {@code proguard-rules.pro} a guarda.
 */
public final class SampleSink implements Function1<float[], Integer> {

    /** O que fazer com cada pedaço: {@code false} para parar de gerar. */
    public interface Target {
        boolean accept(float[] samples);
    }

    private final Target target;

    public SampleSink(Target target) {
        this.target = target;
    }

    @Override
    public Integer invoke(float[] samples) {
        return target.accept(samples) ? 1 : 0;
    }
}
