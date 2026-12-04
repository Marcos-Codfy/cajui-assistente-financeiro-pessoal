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
  <img src="docs/media/demo.webp" width="320" alt="A 40-second Cajui demo with made-up data: a shared statement opens in the conversation with Juju, who sums up the movements and checks them block by block before recording; then the dashboard with what is left this month, the month view and the card wallet." />
</picture>

<sub>Recorded on the real app, with a made-up household. No number belongs to anyone.</sub>

![CI](https://github.com/Marcos-Codfy/cajui-assistente-financeiro-pessoal/actions/workflows/ci.yml/badge.svg)
![Flutter](https://img.shields.io/badge/Flutter-3.47-02569B?logo=flutter&logoColor=white)
![Dart](https://img.shields.io/badge/Dart-3.13-0175C2?logo=dart&logoColor=white)
![Kotlin](https://img.shields.io/badge/Kotlin-Android-7F52FF?logo=kotlin&logoColor=white)

**[Download the demo APK](https://github.com/Marcos-Codfy/cajui-assistente-financeiro-pessoal/releases/latest)** ·
**[Design system gallery](https://cajui-teal.vercel.app/gallery/)**

[Specification](docs/spec) · [Decisions (ADRs)](docs/architecture/adr) · [API](docs/api.md) ·
[Security](docs/security) · [Wireframes](docs/design/wireframes.html)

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
- "quanto sobra este mês?", "o que falta pagar?", "quanto gastei no mercado?"
- **Gallery:** a receipt (photo or PDF) becomes a ready proposal; a PDF statement opens the block-by-block conversation

Sentences far from these get examples back. To build the demo yourself: `.\scripts\apk-demo.ps1`.

## What the app does

- **Juju, the assistant:** you write "gastei 45 no mercado" (I spent 45 at the grocery store) and she records it; ask
  "how much is left?" and she answers with your numbers. She also corrects and cancels past entries.
- **Bank notification reading:** an approved-purchase notification becomes an entry on its own, with "Undo".
- **Receipt by photo or PDF:** the text is read on the phone itself, with OCR (text recognition in images), and becomes
  an entry proposal one tap away.
- **Statements through the conversation:** reads the bank's PDF page by page, flags what was already recorded and
  checks it block by block before saving, with "Undo all".

## Real app and demo

Both versions have the same screens, the same rules and the same server tools. What changes is who understands what
the person wrote and where the server runs.

| Feature                       | Real app                                                           | Demo (APK)                                             |
| ----------------------------- | ------------------------------------------------------------------ | ------------------------------------------------------ |
| Talking to Juju               | Generative AI (DeepSeek V4) with tool calling                      | Classical NLP, no generative AI                        |
| Record, correct and cancel    | The AI picks the server tool and fills in the fields               | The classifier picks the same tool                     |
| Bank notification             | Becomes an entry, with "Undo"                                      | Same                                                   |
| Receipt by photo or PDF       | On-device OCR (ML Kit); the AI organises the data read             | On-device OCR; local rules organise the data           |
| PDF statement                 | The AI reads it block by block                                     | Local rules read it block by block                     |
| Where the data lives          | Cloud server, encrypted                                            | Server inside the app, offline                         |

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
  <img src="docs/media/o-mes-na-mao.png" width="860" alt="Three screens: the home screen with the carousel of what is left this month; the month view, with cash and voucher kept apart; and the card wallet." />
</p>

## How it was built

Clean architecture, organised by feature (`features/<x>/{application,infrastructure,presentation}`). The arithmetic
lives in a pure Dart domain, and the same code runs on the phone and on the server. The AI only reads text and photos
and returns structured data, which the domain checks.

```mermaid
flowchart LR
  APP["Phone<br/>Flutter + Kotlin"] -- "HTTPS" --> API["Server<br/>Dart"]
  API --> DOM["Domain<br/>rules and maths"]
  API --> AI["AI<br/>tool calling"]
  API --> DB[("Data<br/>encrypted")]
```

| Layer         | Technologies                                                                                    |
| ------------- | ----------------------------------------------------------------------------------------------- |
| App           | Flutter 3.47, Riverpod 3, Dart 3.13                                                             |
| Native        | Kotlin: sharing, on-device OCR with ML Kit, notifications, widget, reminders                    |
| Server        | Dart + Shelf, a single executable on a free Oracle VM, with Caddy (TLS) and systemd             |
| Data          | Encrypted event log (AES-256-GCM), chained with SHA-256, with daily backups                     |
| AI            | DeepSeek V4, server side only                                                                   |
| Design system | Own package with tokens, components, motion and sounds; [published gallery](https://cajui-teal.vercel.app/gallery/) |
| Pipeline      | GitHub Actions, Conventional Commits, Vercel                                                    |

## Patterns and course deliverables

Cajui is also my Mobile Devices II course project. The rule was **one pattern per question**:

| Question / deliverable | In Cajui                                                                                                                  |
| ---------------------- | ------------------------------------------------------------------------------------------------------------------------- |
| One screen             | MVVM: the screen only draws and the `Notifier` decides; each screen has its own folder ([example](app/lib/src/features/ledger/presentation/entries), [ADR-033](docs/architecture/adr/ADR-033-pasta-por-tela.md)) |
| The whole app          | Layers, locked by a [custom checker](tool/code_metrics) that runs on every commit                                         |
| Navigation             | One Coordinator per feature ([ADR-031](docs/architecture/adr/ADR-031-navegacao-com-coordinator.md))                      |
| Dependencies           | Riverpod injection in a single [`composition.dart`](app/lib/src/app/composition.dart)                                    |
| Other patterns         | Repository, Adapter, Strategy (`ChatClient`: DeepSeek, Claude or the demo Juju), Factory and a sealed `Result`            |
| Theme and prototype    | [Problem and audience](docs/spec/problem.md), [brand](docs/brand) and [wireframes](docs/design/wireframes.html)          |
| Design system          | [`packages/design_system`](packages/design_system) and the [gallery](https://cajui-teal.vercel.app/gallery/), the sample app |
| API                    | [`docs/api.md`](docs/api.md): every route with request, response and errors                                              |

## Security and quality

- The AI key exists only on the server. A secret scan runs over the repository and its history on every PR.
- Before anything is sent to the AI, the phone masks people's names, tax IDs and account numbers. The AI's answer is
  treated as untrusted input: every amount it returns must be written in the document.
- Data encrypted at rest; threat model and ASVS checklist in [`docs/security`](docs/security).
- Every business rule has a test with the same number, and every numeric example in the specification becomes a test.
- Zero analyzer warnings, 86% to 93% coverage per package and a checker that rejects oversized files, functions or
  nesting and cross-layer imports.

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
`packages/persistence` and `server`. Operations are described in the [runbook](docs/ops/runbook.md).

## Credits and license

Specification, design and development: [Marcos Vinicius Muniz Arruda](https://github.com/Marcos-Codfy). Fraunces and
Geist fonts (SIL Open Font License); touch sounds from Pixabay, processed in the project
([source of each](packages/design_system/assets/CREDITS.md)). Code under the [MIT](LICENSE) license.

<div align="center">

<sub>The name comes from the **cajuí** (<i>Anacardium humile</i>), the low-growing cashew of the Tocantins Cerrado · Palmas-TO · 2026</sub>

</div>
