# ADR-033 — Uma pasta por tela dentro de `presentation`

- **Estado:** aceita em 2026-12-03
- **Data:** 2026-12-03
- **Complementa:** a [ADR-002](ADR-002-estado-com-riverpod.md) e a [ADR-031](ADR-031-navegacao-com-coordinator.md)

## Contexto

A pasta `presentation` de cada feature era plana. Na de lançamentos havia 27 arquivos lado a lado: telas, ViewModels, estados e componentes visuais misturados. Para achar as peças do MVVM de uma tela, era preciso saber os nomes de antemão.

## Decisão

Dentro de `features/<feature>/presentation/`:

```text
presentation/
├── <tela>/                     uma pasta por tela
│   ├── <tela>_page.dart        View: só desenha
│   ├── <tela>_view_model.dart  ViewModel (Notifier)
│   ├── <tela>_state.dart       estado selado
│   └── widgets/                componentes usados só por esta tela
├── shared/                     componentes usados por mais de uma tela
└── <feature>_coordinator.dart  navegação entre as telas da feature
```

- Um componente vai para `widgets/` de uma tela quando só aquela tela o usa. Se duas telas ou outra feature o usam, vai para `shared/`.
- Features que não têm tela própria (só uma linha de ajuste ou um componente da Home, como `notifications` e `reminders`) continuam com os arquivos direto em `presentation/`.
- **Toda tela tem as três peças.** O verificador (`tool/code_metrics`, regra `mvvm`) reprova o `<tela>_page.dart` que não importa o `<tela>_view_model.dart` da mesma pasta. A View não lê a camada `application` nem chama serviço: só desenha o estado e repassa o toque ao ViewModel.
- Os testes continuam em `app/test/features/<feature>/`, sem subpastas.

## Consequências

- **Bom:** abrir a pasta de uma tela mostra a cena completa do MVVM. Fica fácil explicar e fácil achar o que mudar.
- **Bom:** a mudança é só de lugar. Nenhum comportamento mudou, e o verificador de camadas continua valendo, porque ele olha o trecho `/presentation/` do caminho.
- **Custo:** os imports ficaram um nível mais longos.
