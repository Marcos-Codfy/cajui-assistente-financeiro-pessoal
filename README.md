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
  <img src="docs/media/demo.webp" width="320" alt="Demonstração do Cajui em 35 segundos, com dados fictícios: a Juju lança um gasto e cadastra um cartão depois do sim; o Painel mostra o saldo e marca uma conta como paga; depois, o Meu mês com o gráfico, os cartões e as dívidas." />
</picture>

<sub>Gravado no app de verdade, com uma casa inventada. Nenhum número é de alguém.</sub>

![CI](https://github.com/Marcos-Codfy/cajui-assistente-financeiro-pessoal/actions/workflows/ci.yml/badge.svg)
![Flutter](https://img.shields.io/badge/Flutter-3.47-02569B?logo=flutter&logoColor=white)
![Dart](https://img.shields.io/badge/Dart-3.13-0175C2?logo=dart&logoColor=white)
![Kotlin](https://img.shields.io/badge/Kotlin-Android-7F52FF?logo=kotlin&logoColor=white)

**[Baixar o APK de demonstração](https://github.com/Marcos-Codfy/cajui-assistente-financeiro-pessoal/releases/latest)** ·
**[Gallery do design system](https://cajui-design-system.vinicius-codfy.workers.dev/)**

[Especificação](docs/spec) · [Decisões (ADRs)](docs/architecture/adr) · [API](docs/api.md) ·
[Wireframes](docs/design/wireframes.html)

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

Na demonstração, a Juju não usa IA generativa. Ela lê a frase com técnicas clássicas de processamento de linguagem
natural (PLN) e chama as mesmas ferramentas do servidor, com as mesmas regras (detalhes em
[App de uso e demonstração](#app-de-uso-e-demonstração)). Experimente:

- "gastei 12 na padaria", depois "era 15" ou "cancela o último"
- "paguei 300 no cartão Ipê em 3x ontem", "paguei aluguel", "recebi 2400 do salário do Beto"
- "qual meu saldo?", "o que falta pagar?", "quanto gastei no mercado?"
- "cadastra o cartão Arara, fecha dia 3 e vence dia 10": ela mostra o que entendeu e só guarda depois do seu "sim"
- **Galeria:** um comprovante (foto ou PDF) vira proposta pronta; um extrato em PDF abre a conversa por blocos

Frases muito diferentes dessas ela não entende, e responde com exemplos. Para compilar a demonstração você mesmo:
`.\scripts\apk-demo.ps1`.

## O que o app faz

- **Juju, a assistente:** você escreve "gastei 45 no mercado" e ela lança; pergunta "quanto eu tenho?" e ela responde
  com os seus números. Também corrige e cancela o que já foi lançado.
- **Operar o app pela conversa:** as contas em aberto aparecem com o botão "Paguei"; o cadastro com um dado faltando vira
  uma ficha que se completa com um toque; dois cartões na mesma frase são confirmados juntos. Ela também troca o tema,
  abre telas e monta o relatório do mês, que sai em PDF ou planilha. Tudo funciona por escrito e por voz.
- **Modelos da Juju:** no chat e na conversa por voz, cada um com a sua escolha, dá para usar o modelo mais rápido, o
  mais capaz ou deixar a escolha para cada pergunta: tarefa simples vai para o rápido; análise e configuração, para o
  mais capaz.
- **Saldo real:** o número principal é o dinheiro que está na conta. Uma conta cadastrada só é descontada quando você
  diz que pagou; até lá, aparece em "Falta pagar".
- **Cartões:** cadastro com a cor e o ícone do banco, fatura fechada, próxima fatura e as parcelas que ainda vêm. A compra
  no crédito só sai do saldo quando a fatura é paga.
- **Dívidas:** quanto falta, quando acaba e quanto volta para o mês no fim. Dá para corrigir, apagar e desfazer, na tela
  ou pela conversa.
- **Para onde foi o dinheiro:** um gráfico por tipo de gasto e a conta completa do mês, que também sai em planilha.
- **Metas, combinados e relatório:** a Juju responde "posso comprar?", indica o próximo passo, lembra o que foi
  combinado e resume a semana e o mês.
- **Leitura da notificação do banco:** a notificação de compra aprovada vira lançamento sozinha, com "Desfazer".
- **Comprovante por foto ou PDF:** o texto é lido no próprio aparelho, com OCR (reconhecimento de texto em imagem), e
  vira uma proposta de lançamento pronta para um toque.
- **Extrato pela conversa:** lê o PDF do banco página a página, avisa o que já estava lançado e confere por blocos
  antes de gravar, com "Desfazer tudo".

## App de uso e demonstração

As duas versões têm as mesmas telas, as mesmas regras e as mesmas ferramentas no servidor. Muda quem entende o que a
pessoa escreveu e onde o servidor roda.

| Funcionalidade                | App de uso                                                         | Demonstração (APK)                                     |
| ----------------------------- | ------------------------------------------------------------------ | ------------------------------------------------------ |
| Conversa com a Juju           | IA generativa (DeepSeek V4) com *tool calling*                     | PLN clássico, sem IA generativa                        |
| Cadastrar cartão, dívida e conta | A IA monta a proposta; o servidor só grava com o "sim"             | A mesma proposta e o mesmo "sim"                       |
| Lançar, corrigir e cancelar   | A IA escolhe a ferramenta do servidor e preenche os campos         | O classificador escolhe a mesma ferramenta             |
| Notificação do banco          | Vira lançamento, com "Desfazer"                                    | Igual                                                  |
| Comprovante por foto ou PDF   | OCR no aparelho (ML Kit); a IA organiza os dados lidos             | OCR no aparelho; regras locais organizam os dados      |
| Extrato em PDF                | A IA lê bloco a bloco                                              | Regras locais leem bloco a bloco                       |
| Onde ficam os dados           | Servidor na nuvem                                                 | Servidor dentro do app, sem internet                   |

*Tool calling* é quando o modelo de IA não responde só com texto: ele pede para o servidor executar uma ação, como
"lançar R$ 45 em Mercado". O servidor confere os dados com as regras do domínio antes de gravar.

Na demonstração, o PLN tenta chegar perto da IA sem custo e sem internet. A frase passa por:

- **Pré-processamento:** minúsculas, sem acento, sem palavras vazias e com radical (RSLP).
- **Classificação do pedido:** TF-IDF com similaridade de cosseno, Naive Bayes e regras, combinados com um limite de
  confiança. Abaixo do limite, a Juju mostra exemplos em vez de chutar.
- **Leitura dos campos:** busca gulosa para o valor ("trinta e cinco e cinquenta"), distância de edição para erro de
  digitação ("farmacai") e pontuação para achar qual lançamento a frase cita ("o de 45 era 54").

O treino foi medido contra frases que o classificador nunca viu, para ele generalizar em vez de decorar. Como foi feito
e medido: [`docs/demo-juju-nlp.md`](docs/demo-juju-nlp.md).

<p align="center">
  <img src="docs/media/o-mes-na-mao.png" width="860" alt="Três telas: o Painel com o saldo; o Meu mês, com o gráfico de para onde foi o dinheiro; e os cartões." />
</p>

## Como foi feito

O app segue a arquitetura limpa, organizada por feature (`features/<x>/{application,infrastructure,presentation}`).
As regras e as contas ficam num domínio em Dart puro, que não conhece Flutter, banco nem IA. O mesmo código roda no
celular e no servidor.

```mermaid
flowchart LR
  APP["Celular<br/>Flutter + Kotlin"] -- "HTTPS" --> API["Servidor<br/>Dart"]
  API --> DOM["Domínio<br/>regras e contas"]
  API --> AI["IA<br/>tool calling"]
  API --> DB[("Lançamentos")]
```

| Camada        | Tecnologias                                                                                     |
| ------------- | ----------------------------------------------------------------------------------------------- |
| App           | Flutter 3.47, Riverpod 3, Dart 3.13                                                             |
| Nativo        | Kotlin: OCR com ML Kit no aparelho, leitura de notificações, compartilhamento, widget, lembretes |
| Servidor      | Dart + Shelf                                                                                    |
| IA            | DeepSeek V4 com tool calling, só no servidor                                                    |
| Design system | Pacote próprio com tokens, componentes, movimento e sons; [gallery publicada](https://cajui-design-system.vinicius-codfy.workers.dev/) |

## Padrões aplicados

O Cajui também é o meu trabalho de Dispositivos Móveis II. Cada padrão entrou para resolver um problema concreto:

| Padrão                  | O que resolve no Cajui                                                                                       |
| ----------------------- | ------------------------------------------------------------------------------------------------------------ |
| MVVM                    | A tela só desenha; o ViewModel (`Notifier`) decide e entrega um estado selado: carregando, com dados ou erro ([exemplo](app/lib/src/features/ledger/presentation/entries)) |
| Arquitetura limpa       | O domínio fica no centro e não depende de nada; app, servidor e banco dependem dele, nunca o contrário       |
| Injeção de dependência  | Um único [`composition.dart`](app/lib/src/app/composition.dart) liga cada interface à sua implementação      |
| Repository              | A tela pede "os lançamentos do mês" sem saber se vêm do celular ou do servidor                              |
| Adapter                 | Traduz o que vem de fora (IA, OCR, notificação do banco) para os tipos do app                               |
| Strategy                | `ChatClient` troca DeepSeek, Claude ou a Juju da demonstração sem mudar quem conversa com ela               |
| Factory                 | Monta o objeto certo pelos dados: `TenderAmounts.single` põe o valor no dinheiro ou no vale, conforme a forma de pagamento |
| Observer                | A tela observa o estado com Riverpod e se redesenha sozinha quando ele muda                                 |
| Coordinator             | A navegação fica num lugar só por feature; a tela só diz "quero ir para os lançamentos" ([ADR-031](docs/architecture/adr/ADR-031-navegacao-com-coordinator.md)) |
| `Result` selado         | Erro vira valor: o compilador obriga a tratar o sucesso e a falha                                           |
| Event Sourcing          | Cada lançamento é um evento; corrigir é um evento novo, e o saldo sai da soma de todos                      |

Entregas da disciplina: [problema e público](docs/spec/problem.md), [marca](docs/brand),
[wireframes](docs/design/wireframes.html), [design system](packages/design_system) com a
[gallery](https://cajui-design-system.vinicius-codfy.workers.dev/) como app de exemplo, e a [API](docs/api.md) com cada rota.

## Qualidade

- Cada regra de negócio tem um teste com o mesmo número, e todo exemplo numérico da especificação vira teste.
- Analisador sem aviso e um [verificador próprio](tool/code_metrics) que reprova arquivo ou função grandes demais e
  import entre camadas, a cada commit.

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
`packages/persistence` e `server`. O passo a passo de operação está no [runbook](docs/ops/runbook.md),
e o de trocar de computador em [pc-novo.md](docs/ops/pc-novo.md).

## Créditos e licença

Especificação, design e desenvolvimento: [Marcos Vinicius Muniz Arruda](https://github.com/Marcos-Codfy). Fontes
Fraunces e Geist (SIL Open Font License); sons de toque da Pixabay, tratados no projeto
([origem de cada um](packages/design_system/assets/CREDITS.md)). Reconhecimento de fala:
[Parakeet TDT 0.6B v3](https://huggingface.co/nvidia/parakeet-tdt-0.6b-v3), da NVIDIA (CC BY 4.0), convertido pelo
projeto [sherpa-onnx](https://github.com/k2-fsa/sherpa-onnx). Código sob a licença [MIT](LICENSE).

<div align="center">

<sub>O nome vem do **cajuí** (<i>Anacardium humile</i>), o cajuzinho rasteiro do Cerrado tocantinense · Palmas-TO · 2026</sub>

</div>
