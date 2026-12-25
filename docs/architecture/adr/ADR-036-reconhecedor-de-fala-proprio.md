# ADR-036 — Reconhecedor de fala próprio na conversa por voz

**Estado:** aceita · 24/12/2026
**Relacionada:** [ADR-018](ADR-018-ditar-a-pergunta.md) (ditar uma pergunta, que continua com o reconhecedor do aparelho)

## Contexto

A conversa por voz usava só o reconhecedor de fala do celular. Ele muda de um aparelho para outro. Em 23/12 o app passou a abrir o microfone e entregar o som pronto a esse reconhecedor, o que funcionou no Galaxy S22, o único aparelho testado. No Poco, nenhuma pergunta por voz chegou ao servidor. Uma primeira correção, em 24/12, trocava de jeito quando não vinha resposta; a conversa continuou muda.

## Decisão

O app tem o próprio reconhecedor: o modelo **Parakeet TDT 0.6B v3**, da NVIDIA, reduzido para inteiros de 8 bits e executado pelo sherpa-onnx, que o app já usava para a voz da Juju. O detector Silero VAD, também já presente, diz quando a pessoa começou e terminou de falar.

- É baixado uma vez, a pedido, em Ajustes ou na própria tela da conversa: 671 MB, de uma versão fixa do modelo. Cada arquivo só é aceito se o tamanho e a assinatura forem os do que foi testado.
- Roda no celular, sem internet. O áudio não é gravado nem enviado.
- Só é oferecido em Android de 64 bits com 6 GB de memória ou mais.
- Sem ele, a conversa usa o reconhecedor do celular do jeito comum, sem som pronto e com limite de tempo em cada etapa.

## Alternativas

Taxa de erro por palavra em 60 gravações de brasileiros do conjunto FLEURS, medida num computador:

| Modelo | Erro | Observação |
|---|---|---|
| Parakeet TDT 0.6B v3 | 4,9% | já escreve pontuação e valores em reais |
| FastConformer em português | 10,1% | menor e mais rápido, com o dobro de erros |

Serviços pagos de transcrição ficaram fora pelo custo e porque mandariam a voz para terceiros.

## Consequências

- O reconhecimento passa a ser o mesmo em todos os aparelhos que o suportam.
- Enquanto ouve, o modelo ocupa cerca de 700 MB de memória; ao sair do app, é descarregado.
- Nome estrangeiro ainda sai errado às vezes. Valor e estabelecimento continuam sendo mostrados antes de gravar.
- A conversa funcionou no Poco. Velocidade e memória só foram medidas em emulador (BL-153).
