# O ML Kit acha os seus componentes pelo nome, no manifesto, e cria cada um
# por reflexão, pelo construtor sem argumentos.
#
# A regra que vem com a biblioteca (`firebase-components`) guarda a classe e
# deixa o construtor ir embora: no modo em que o R8 roda hoje, guardar a
# classe já não guarda o construtor dela. Sem o construtor o componente não
# nasce, o leitor de comprovantes fica sem onde se apoiar, e o app **fecha ao
# abrir** — só na versão de uso, que é a única que passa pelo R8. Foi o
# primeiro teste dela num aparelho que mostrou.
-keep class * implements com.google.firebase.components.ComponentRegistrar {
    <init>();
}

# A voz da Juju (BL-135): o lado nativo do sherpa-onnx lê os campos das
# classes de configuração pelo nome, via JNI. Renomeadas pelo R8, a voz não
# carrega — e só na versão de uso.
-keep class com.k2fsa.sherpa.onnx.** { *; }

# A fala sai frase a frase pelo `SampleSink`, que o sherpa-onnx chama de
# volta pelo nome e pela assinatura exata: `invoke(float[]): Integer`. Com um
# lambda do Kotlin, o R8 sumia com esse método e o app abortava ao falar, só
# na versão de uso (visto no S22 em 06/12/2026).
-keep class app.cajui.juju.SampleSink {
    public java.lang.Integer invoke(float[]);
}
