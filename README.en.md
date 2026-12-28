<div align="center">

<sub>[Português](README.md) · **English**</sub>

<img src="docs/brand/assets/app-icon.svg" width="88" alt="Cajui icon: the cajuí, a Cerrado fruit, in terracotta." />

# Cajui

**Household money, in a conversation.**

A personal finance app for Android, with an assistant that records what you say, reads the statement you share from
your bank's app and answers with your own numbers. Built from scratch: specification, pure Dart domain, Flutter app,
its own server and design system. Fixed cost: **R$ 0.00 a month**.

<picture>
  <source media="(prefers-reduced-motion: reduce)" srcset="docs/media/extrato-pela-juju.png" />
  <img src="docs/media/demo.webp" width="320" alt="A 35-second Cajui demo with made-up data: Juju records an expense and adds a card after a yes; the dashboard shows the balance and marks a bill as paid; then the month view with its chart, the cards and the debts." />
</picture>

<sub>Recorded on the real app, with a made-up household. No number belongs to anyone.</sub>

![CI](https://github.com/Marcos-Codfy/cajui-assistente-financeiro-pessoal/actions/workflows/ci.yml/badge.svg)
![Flutter](https://img.shields.io/badge/Flutter-3.47-02569B?logo=flutter&logoColor=white)
![Dart](https://img.shields.io/badge/Dart-3.13-0175C2?logo=dart&logoColor=white)
![Kotlin](https://img.shields.io/badge/Kotlin-Android-7F52FF?logo=kotlin&logoColor=white)

**[Download the demo APK](https://github.com/Marcos-Codfy/cajui-assistente-financeiro-pessoal/releases/latest)** ·
**[Design system gallery](https://cajui-design-system.vinicius-codfy.workers.dev/)**

[Specification](docs/spec) · [Decisions (ADRs)](docs/architecture/adr) · [API](docs/api.md) ·
[Wireframes](docs/design/wireframes.html)

</div>

---

## Try it on your phone

1. Download `cajui-demo.apk` from the
   [releases page](https://github.com/Marcos-Codfy/cajui-assistente-financeiro-pessoal/releases/latest) and open it on
   Android (you may need to allow installs from unknown sources).
2. Open **Cajui Demo**. It starts with a made-up month: Ana and Beto's household, with salaries, bills, two credit
   cards, a meal voucher, a loan and the month's expenses.

The Cajui server runs **inside the app itself**, with the same code that runs in the cloud and through the same HTTP
routes, without leaving the phone. Nothing is sent out, and the demo can live next to the real app on the same device.

In the demo, Juju does not use generative AI. She reads the sentence with classical natural language processing (NLP)
techniques and calls the same server tools, under the same rules (details in
[Real app and demo](#real-app-and-demo)). Try (in Portuguese):

- "gastei 12 na padaria", then "era 15" or "cancela o último"
- "paguei 300 no cartão Ipê em 3x ontem", "paguei aluguel", "recebi 2400 do salário do Beto"
- "qual meu saldo?", "o que falta pagar?", "quanto gastei no mercado?"
- "cadastra o cartão Arara, fecha dia 3 e vence dia 10": she shows what she understood and saves only after your "sim"
- **Gallery:** a receipt (photo or PDF) becomes a ready proposal; a PDF statement opens the block-by-block conversation

Sentences far from these get examples back. To build the demo yourself: `.\scripts\apk-demo.ps1`.

## What the app does

- **Juju, the assistant:** you write "gastei 45 no mercado" (I spent 45 at the grocery store) and she records it; ask
  "what is my balance?" and she answers with your numbers. She also corrects and cancels past entries.
- **Bank notification reading:** an approved-purchase notification becomes an entry on its own, with "Undo".
- **Receipt by photo or PDF:** the text is read on the phone itself, with OCR (text recognition in images), and becomes
  an entry proposal one tap away.
- **Statements through the conversation:** reads the bank's PDF page by page, flags what was already recorded and
  checks it block by block before saving, with "Undo all".
- **Cards:** the bank's color and icon, the closed bill, the next one and the installments still to come. A credit
  purchase leaves the balance only when the bill is paid.
- **Debts:** what is left, when it ends and how much comes back to the month. Fix, remove and undo on screen or by
  talking to Juju.
- **Where the money went:** a chart by type of expense and the full month statement, also exported as a spreadsheet.

## Real app and demo

Both versions have the same screens, the same rules and the same server tools. What changes is who understands what
the person wrote and where the server runs.

| Feature                       | Real app                                                           | Demo (APK)                                             |
| ----------------------------- | ------------------------------------------------------------------ | ------------------------------------------------------ |
| Talking to Juju               | Generative AI (DeepSeek V4) with tool calling                      | Classical NLP, no generative AI                        |
| Add a card, debt or bill      | The AI builds a proposal; the server saves only after a "yes"       | Same proposal, same "yes"                              |
| Record, correct and cancel    | The AI picks the server tool and fills in the fields               | The classifier picks the same tool                     |
| Bank notification             | Becomes an entry, with "Undo"                                      | Same                                                   |
| Receipt by photo or PDF       | On-device OCR (ML Kit); the AI organises the data read             | On-device OCR; local rules organise the data           |
| PDF statement                 | The AI reads it block by block                                     | Local rules read it block by block                     |
| Where the data lives          | Cloud server                                                       | Server inside the app, offline                         |

Tool calling means the AI model does not only answer with text: it asks the server to run an action, such as "record
R$ 45 under Groceries". The server checks the data against the domain rules before saving.

In the demo, NLP tries to get close to the AI at no cost and without internet. The sentence goes through:

- **Preprocessing:** lowercase, no accents, no stopwords, and stemming (RSLP, a Portuguese stemmer).
- **Intent classification:** TF-IDF with cosine similarity, Naive Bayes and rules, combined with a confidence
  threshold. Below it, Juju shows examples instead of guessing.
- **Field reading:** greedy search for the amount ("trinta e cinco e cinquenta"), edit distance for typos
  ("farmacai") and scoring to find which entry the sentence refers to ("o de 45 era 54").

Training was measured against sentences the classifier had never seen, so it generalises instead of memorising. How it
was built and measured: [`docs/demo-juju-nlp.md`](docs/demo-juju-nlp.md) (in Portuguese).

<p align="center">
  <img src="docs/media/o-mes-na-mao.png" width="860" alt="Three screens: the dashboard with the balance; the month view, with a chart of where the money went; and the cards." />
</p>

## How it was built

The app follows clean architecture, organised by feature (`features/<x>/{application,infrastructure,presentation}`).
The rules and the maths live in a pure Dart domain that knows nothing about Flutter, the database or the AI. The same
code runs on the phone and on the server.

```mermaid
flowchart LR
  APP["Phone<br/>Flutter + Kotlin"] -- "HTTPS" --> API["Server<br/>Dart"]
  API --> DOM["Domain<br/>rules and maths"]
  API --> AI["AI<br/>tool calling"]
  API --> DB[("Entries")]
```

| Layer         | Technologies                                                                                    |
| ------------- | ----------------------------------------------------------------------------------------------- |
| App           | Flutter 3.47, Riverpod 3, Dart 3.13                                                             |
| Native        | Kotlin: on-device OCR with ML Kit, notification reading, sharing, widget, reminders             |
| Server        | Dart + Shelf                                                                                    |
| AI            | DeepSeek V4 with tool calling, server side only                                                 |
| Design system | Own package with tokens, components, motion and sounds; [published gallery](https://cajui-design-system.vinicius-codfy.workers.dev/) |

## Patterns applied

Cajui is also my Mobile Development II coursework. Each pattern came in to solve a concrete problem:

| Pattern                 | What it solves in Cajui                                                                                      |
| ----------------------- | ------------------------------------------------------------------------------------------------------------ |
| MVVM                    | The screen only draws; the ViewModel (`Notifier`) decides and hands over a sealed state: loading, data or error ([example](app/lib/src/features/ledger/presentation/entries)) |
| Clean architecture      | The domain sits at the centre and depends on nothing; app, server and database depend on it, never the reverse |
| Dependency injection    | A single [`composition.dart`](app/lib/src/app/composition.dart) wires each interface to its implementation   |
| Repository              | The screen asks for "this month's entries" without knowing whether they come from the phone or the server   |
| Adapter                 | Translates what comes from outside (AI, OCR, bank notification) into the app's types                        |
| Strategy                | `ChatClient` swaps DeepSeek, Claude or the demo Juju without changing who talks to it                       |
| Factory                 | Builds the right object from the data: `TenderAmounts.single` puts the amount in cash or in the meal voucher, depending on how it was paid|
| Observer                | The screen watches the state with Riverpod and redraws itself when it changes                               |
| Coordinator             | Navigation lives in one place per feature; the screen only says "go to the entries" ([ADR-031](docs/architecture/adr/ADR-031-navegacao-com-coordinator.md)) |
| Sealed `Result`         | Errors become values: the compiler forces both success and failure to be handled                           |
| Event Sourcing          | Each entry is an event; a correction is a new event, and the balance is the sum of all of them             |

Course deliverables: [problem and audience](docs/spec/problem.md), [brand](docs/brand),
[wireframes](docs/design/wireframes.html), the [design system](packages/design_system) with the
[gallery](https://cajui-design-system.vinicius-codfy.workers.dev/) as the sample app, and the [API](docs/api.md) with every route.

## Quality

- Every business rule has a test with the same number, and every numeric example in the spec becomes a test.
- Zero analyzer warnings and an [own checker](tool/code_metrics) that fails oversized files or functions and imports
  across layers, on every commit.

## Problems I ran into

- **Green tests missed what the phone caught.** The first real PDF mixed up columns, because the OCR returns a table
  in blocks. The native side now rebuilds rows by position, and the case became a test.
- **An instalment purchase counted in full in the month it was made.** The screen was adding things up instead of
  asking the domain; today no arithmetic lives in the app.
- **The assistant sometimes recorded twice.** When the AI dropped after saving, the answer lost what had been saved.
  Now the answer always carries what went in, and an identical expense on the same day asks for confirmation.

## For developers

Requirements: Flutter 3.47, the Android SDK and a device or emulator.

```bash
git clone https://github.com/Marcos-Codfy/cajui-assistente-financeiro-pessoal.git
cd cajui-assistente-financeiro-pessoal && flutter pub get
cd app && flutter run -t lib/main_demo.dart   # the demo, with the embedded server
```

| Command (PowerShell, from the root)         | What it does                                                    |
| ------------------------------------------- | --------------------------------------------------------------- |
| `.\scripts\apk-demo.ps1`                    | Builds the demo APK                                             |
| `.\scripts\apk.ps1 -Release`                | Builds the real APK with the access key and installs it by cable |
| `.\scripts\servidor-local.ps1`              | Runs the server on this machine                                 |
| `.\scripts\servidor-atualizar.ps1`          | Ships the server from the last green pipeline to the VM         |
| `dart run tool/code_metrics/bin/check.dart` | Runs the size and layer checker                                 |

Tests: `flutter test` in `app` and `packages/design_system`; `dart test` in `packages/domain`, `packages/api_contract`,
`packages/persistence` and `server`. Operations are described in the [runbook](docs/ops/runbook.md),
and moving to another computer in [pc-novo.md](docs/ops/pc-novo.md) (in Portuguese).

## Credits and license

Specification, design and development: [Marcos Vinicius Muniz Arruda](https://github.com/Marcos-Codfy). Fraunces and
Geist fonts (SIL Open Font License); touch sounds from Pixabay, processed in the project
([source of each](packages/design_system/assets/CREDITS.md)). Speech recognition:
[Parakeet TDT 0.6B v3](https://huggingface.co/nvidia/parakeet-tdt-0.6b-v3) by NVIDIA (CC BY 4.0), converted by the
[sherpa-onnx](https://github.com/k2-fsa/sherpa-onnx) project. Code under the [MIT](LICENSE) license.

<div align="center">

<sub>The name comes from the **cajuí** (<i>Anacardium humile</i>), the low-growing cashew of the Tocantins Cerrado · Palmas-TO · 2026</sub>

</div>
