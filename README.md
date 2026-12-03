<div align="center">

<sub>**Português** · [English](README.en.md)</sub>

<img src="docs/brand/assets/app-icon.svg" width="88" alt="Ícone do Cajui: o cajuí, fruto do Cerrado, em terracota." />

# Cajui

**O dinheiro da casa, numa conversa.**

App de finanças pessoais para Android, com uma assistente que lança o que você diz, lê o extrato que você compartilha
do app do banco e responde com os seus números. Feito do zero: especificação, domínio em Dart puro, app em Flutter,
servidor próprio e design system. Custo fixo: **R$ 0,00 por mês**.

<picture>
  <source media="(prefers-reduced-motion: reduce)" srcset="docs/media/extrato-pela-juju.png" />
  <img src="docs/media/demo.webp" width="320" alt="Demonstração do Cajui em 40 segundos, com dados fictícios: um extrato compartilhado abre na conversa com a Juju, que resume as movimentações e confere bloco a bloco antes de lançar; depois, o Painel com a sobra do mês, o Meu mês e a carteira de cartões." />
</picture>

<sub>Gravado no app de verdade, com uma casa inventada. Nenhum número é de alguém.</sub>

![CI](https://github.com/Marcos-Codfy/cajui-assistente-financeiro-pessoal/actions/workflows/ci.yml/badge.svg)
![Flutter](https://img.shields.io/badge/Flutter-3.47-02569B?logo=flutter&logoColor=white)
![Dart](https://img.shields.io/badge/Dart-3.13-0175C2?logo=dart&logoColor=white)
![Kotlin](https://img.shields.io/badge/Kotlin-Android-7F52FF?logo=kotlin&logoColor=white)

**[Baixar o APK de demonstração](https://github.com/Marcos-Codfy/cajui-assistente-financeiro-pessoal/releases/latest)** ·
**[Gallery do design system](https://cajui-teal.vercel.app/gallery/)**

[Especificação](docs/spec) · [Decisões (ADRs)](docs/architecture/adr) · [API](docs/api.md) ·
[Segurança](docs/security) · [Wireframes](docs/design/wireframes.html)

</div>

---

## Testar no seu celular

1. Baixe o `cajui-demo.apk` na
   [página de versões](https://github.com/Marcos-Codfy/cajui-assistente-financeiro-pessoal/releases/latest) e abra no
   Android (pode ser preciso permitir a instalação de fontes desconhecidas).
2. Abra o **Cajui Demo**. Ele começa com um mês inventado: a casa de Ana e Beto, com salários, contas, dois cartões,
   vale-alimentação, um empréstimo e os gastos do mês.

O servidor do Cajui roda **dentro do próprio app**, com o mesmo código que roda na nuvem e pelas mesmas rotas HTTP,
sem sair do celular. Nada é enviado para fora, e a demonstração convive com o app de uso no mesmo aparelho.

Na demonstração, a Juju não usa um modelo de linguagem: ela lê a frase por padrões e chama as mesmas ferramentas do
servidor, com as mesmas regras. Experimente:

- "gastei 12 na padaria", depois "era 15" ou "cancela o último"
- "paguei 300 no cartão Ipê em 3x ontem", "paguei aluguel", "recebi 2400 do salário do Beto"
- "quanto sobra este mês?", "o que falta pagar?", "quanto gastei no mercado?"
- **Galeria:** um comprovante (foto ou PDF) vira proposta pronta; um extrato em PDF abre a conversa por blocos

Frases muito diferentes dessas ela não entende, e responde com exemplos. Para compilar a demonstração você mesmo:
`.\scripts\apk-demo.ps1`.

## O que o app faz

- **Juju, a assistente:** lança o gasto que você diz e responde com os números do mês.
- **Extrato pela conversa:** lê o PDF do banco página a página, avisa o que já estava lançado e confere por blocos
  antes de gravar, com "Desfazer tudo".
- **O celular trabalha sozinho:** a notificação de compra aprovada vira lançamento, com "Desfazer"; o comprovante
  compartilhado vira proposta para um toque.
- **Dois conceitos que quase todo app de finanças erra:** cartão de crédito é forma de pagamento, nunca despesa; e
  vale-alimentação é outra moeda, que nunca se soma ao dinheiro. Os dois são garantidos pelos tipos do domínio.
- **Dois celulares, os mesmos lançamentos**, sincronizados ao vivo, e três widgets na tela inicial.

<p align="center">
  <img src="docs/media/o-mes-na-mao.png" width="860" alt="Três telas: o Início com o carrossel da sobra do mês; o Meu mês, com dinheiro e vale separados; e a carteira de cartões." />
</p>

## Como foi feito

Arquitetura limpa, organizada por feature (`features/<x>/{application,infrastructure,presentation}`). As contas
moram num domínio em Dart puro, e o mesmo código roda no celular e no servidor. A IA só lê texto e foto e devolve
dados estruturados, que o domínio confere.

```mermaid
flowchart LR
  subgraph PHONE["Celular Android"]
    UI["Telas Flutter<br/>MVVM, estado selado"] --> APP["Casos de uso"]
    NAT["Kotlin<br/>OCR · notificações · widget"] --> APP
    APP --> LOG[("Registro local<br/>cifrado")]
  end
  APP --> DOM["Domínio<br/>Dart puro"]
  APP -- "HTTPS + chave de acesso" --> API
  subgraph VM["Servidor"]
    API["API Shelf"] --> STORE[("Registro de eventos<br/>AES-256-GCM")]
    API --> AI["Leitura com IA<br/>dados mascarados"]
  end
  API --> DOM
```

| Camada        | Tecnologias                                                                                     |
| ------------- | ----------------------------------------------------------------------------------------------- |
| App           | Flutter 3.47, Riverpod 3, Dart 3.13                                                             |
| Nativo        | Kotlin: compartilhamento, OCR com ML Kit no aparelho, notificações, widget, lembretes           |
| Servidor      | Dart + Shelf, executável único numa VM gratuita da Oracle, com Caddy (TLS) e systemd           |
| Dados         | Registro de eventos cifrado (AES-256-GCM), encadeado por SHA-256, com backup diário             |
| IA            | DeepSeek V4, só no servidor                                                                     |
| Design system | Pacote próprio com tokens, componentes, movimento e sons; [gallery publicada](https://cajui-teal.vercel.app/gallery/) |
| Esteira       | GitHub Actions, Conventional Commits, Vercel                                                    |

## Padrões e entregas da disciplina

O Cajui também é o meu trabalho de Dispositivos Móveis II. A regra foi **um padrão por pergunta**:

| Pergunta / entrega   | No Cajui                                                                                                                   |
| -------------------- | -------------------------------------------------------------------------------------------------------------------------- |
| Uma tela             | MVVM: a tela só desenha e o `Notifier` decide; cada tela tem a sua pasta ([exemplo](app/lib/src/features/ledger/presentation/entries), [ADR-033](docs/architecture/adr/ADR-033-pasta-por-tela.md)) |
| O app inteiro        | Camadas, travadas por um [verificador próprio](tool/code_metrics) que roda a cada commit                                   |
| Navegação            | Coordinator por feature ([ADR-031](docs/architecture/adr/ADR-031-navegacao-com-coordinator.md))                            |
| Dependências         | Injeção com Riverpod num único [`composition.dart`](app/lib/src/app/composition.dart)                                      |
| Outros padrões       | Repository, Adapter, Strategy (`ChatClient`: DeepSeek, Claude ou a Juju da demonstração), Factory e `Result` selado        |
| Tema e protótipo     | [Problema e público](docs/spec/problem.md), [marca](docs/brand) e [wireframes](docs/design/wireframes.html)                |
| Design system        | [`packages/design_system`](packages/design_system) e a [gallery](https://cajui-teal.vercel.app/gallery/), que é o app de exemplo |
| API                  | [`docs/api.md`](docs/api.md): cada rota com pedido, resposta e erros                                                       |

## Segurança e qualidade

- A chave da IA existe só no servidor. Uma varredura de segredos roda no repositório e no histórico a cada PR.
- Antes de qualquer envio à IA, o celular mascara nome de pessoa, CPF e conta. A resposta da IA é tratada como entrada
  não confiável: todo valor que ela devolve precisa estar escrito no documento.
- Dados cifrados em repouso; modelo de ameaças e checklist ASVS em [`docs/security`](docs/security).
- Cada regra de negócio tem um teste com o mesmo número, e todo exemplo numérico da especificação vira teste.
- Analisador sem aviso, cobertura de 86% a 93% por pacote e um verificador que reprova arquivo, função ou aninhamento
  grandes demais e import entre camadas.

## Problemas que encontrei

- **Testes verdes não pegaram o que o aparelho pegou.** O primeiro PDF real misturou colunas, porque o OCR devolve a
  tabela por blocos. O lado nativo passou a remontar as linhas pela posição, e o caso virou teste.
- **A compra parcelada contava inteira no mês da compra.** A tela somava sozinha em vez de perguntar ao domínio; hoje
  nenhuma conta mora no app.
- **A assistente às vezes lançava em dobro.** Quando a IA caía depois de gravar, a resposta perdia o que foi gravado.
  Agora a resposta sempre traz o que entrou, e um gasto igual no mesmo dia pede confirmação.

## Para desenvolvedores

Pré-requisitos: Flutter 3.47, Android SDK e um aparelho ou emulador.

```bash
git clone https://github.com/Marcos-Codfy/cajui-assistente-financeiro-pessoal.git
cd cajui-assistente-financeiro-pessoal && flutter pub get
cd app && flutter run -t lib/main_demo.dart   # a demonstração, com o servidor embutido
```

| Comando (PowerShell, da raiz)               | O que faz                                                         |
| ------------------------------------------- | ----------------------------------------------------------------- |
| `.\scripts\apk-demo.ps1`                    | Compila o APK de demonstração                                     |
| `.\scripts\apk.ps1 -Release`                | Compila o APK de uso, com a chave de acesso, e instala por cabo   |
| `.\scripts\servidor-local.ps1`              | Sobe o servidor nesta máquina                                     |
| `.\scripts\servidor-atualizar.ps1`          | Leva à VM o servidor da última esteira verde                      |
| `dart run tool/code_metrics/bin/check.dart` | Roda o verificador de tamanho e camadas                           |

Testes: `flutter test` em `app` e `packages/design_system`; `dart test` em `packages/domain`, `packages/api_contract`,
`packages/persistence` e `server`. O passo a passo de operação está no [runbook](docs/ops/runbook.md).

## Créditos e licença

Especificação, design e desenvolvimento: [Marcos Vinicius Muniz Arruda](https://github.com/Marcos-Codfy). Fontes
Fraunces e Geist (SIL Open Font License); sons de toque da Pixabay, tratados no projeto
([origem de cada um](packages/design_system/assets/CREDITS.md)). Código sob a licença [MIT](LICENSE).

<div align="center">

<sub>O nome vem do **cajuí** (<i>Anacardium humile</i>), o cajuzinho rasteiro do Cerrado tocantinense · Palmas-TO · 2026</sub>

</div>
