<div align="center">

<sub>[Português](README.md) · **English**</sub>

<img src="../../docs/brand/assets/app-icon.svg" width="72" alt="Cajui icon: the cajuí, a fruit of the Brazilian Cerrado, in terracotta." />

# Cajui · Design system

**The components, colors, sounds and animations of the Cajui app, in one Flutter package.**

The package comes with a gallery: a website that shows each component working and each app screen in all its states.
The app doesn't define colors, text styles or durations of its own. It uses what is here, and an automated check fails
code that doesn't.

<picture>
  <source media="(prefers-reduced-motion: reduce)" srcset="../../docs/media/design-system/widget.png" />
  <img src="../../docs/media/design-system/widget-chegada.webp" width="300" alt="Gallery demo: the glass widget over the aurora on the home screen; tapping the number opens the app growing out of the widget, the aurora lights up behind the numbers and the glass veil fades away." />
</picture>

<sub>The arrival from the widget, recorded in the gallery: the app grows out of the glass and the numbers come through
the veil.</sub>

**[See the gallery live](https://cajui-design-system.vinicius-codfy.workers.dev/)** · [Project README](../../README.en.md) ·
[Brand](../../docs/brand) · [Tokens](../../docs/design/tokens.md) · [Components](../../docs/design/components.md)

</div>

---

**For reviewers:** [In 30 seconds](#in-30-seconds) · [Visuals](#visuals) · [What's inside](#whats-inside) ·
[Design decisions](#design-decisions) · [Quality](#quality)<br />
**For developers:** [Using it](#using-it) · [Running the gallery](#running-the-gallery) · [Structure](#structure)

## In 30 seconds

- **Single source:** changing the color of every primary button in the app means changing one token. A custom checker
  fails `Color(`, `TextStyle(` and Material inside the app.
- **Built for a money app:** amounts use tabular figures that line up in columns, a negative balance is shown in
  clay and not in red, and cash and meal voucher stay apart, even in color.
- **Animation that shows what happened:** when a bill is paid, the seal draws itself and the toast shows how long there
  is to undo; when an installment is marked, the ring moves forward. There are three levels (`full`, `lite`, `reduced`),
  and people who ask the system for reduced motion see only the final state.
- **Sound as a token:** each control family has its own sound, mastered for a phone speaker. Sound starts
  off, and vibration has its own switch.
- **Accessible by test:** every color pair in use has its WCAG contrast measured in both themes, every control has a
  minimum touch target and a name for the screen reader, and keyboard focus shows in a ring of its own.
- **A gallery shaped like a company design system:** the menu follows Get started → Foundations → Components → Patterns → App screens. Each component has its own page, with a live example, when to use it and when not to, variants, states, properties, copyable code, accessibility and do's and don'ts ([Botão](https://cajui-design-system.vinicius-codfy.workers.dev/#/botao)). There is also a [getting started](https://cajui-design-system.vinicius-codfy.workers.dev/#/como-usar) page, patterns such as [forms](https://cajui-design-system.vinicius-codfy.workers.dev/#/formularios), and the app's screens in all their states, side by side ([Estados das telas](https://cajui-design-system.vinicius-codfy.workers.dev/#/estados-das-telas)), with a dark theme, sound and an address for every page.

## Visuals

<p align="center">
  <img src="../../docs/media/design-system/mosaico.png" width="960" alt="Four gallery pages: Widget, with the glass panel over the aurora on a phone home screen; Conversation, with Juju's messages and purchase lists; the 3D Carousel of the month's numbers; and the Sound desk, with each touch sound and where it is used." />
  <br /><sub>The gallery: the glass widget, the conversation, the 3D carousel and the sound desk.</sub>
</p>

## What's inside

| Layer | What it is |
| --- | --- |
| **Tokens** | A raw palette (not exported) and semantic roles: surface, text, action, border, intent, data and brand. Spacing, radius, shadow, depth, duration, curve and spring |
| **Typography** | Fraunces for the voice (titles and the headline number) and Geist for data, with tabular figures |
| **Components** | Button, chip and chip choice, switch, stepper, fields, card, list row, bill row with a pay action, meter, rolling amount, chat message, confirmation card, notice, toast with undo, skeleton, month-by-month chart, ring with tappable slices, progress ring, 3D credit card in the bank's color, bank mark, wallet, carousel, base screen and the glass (aurora, panel and orb) |
| **Motion** | Screen entrance, camera between screens, depth scrolling, a number that counts and flies, tilt, the arrival through the glass and the monitor that lowers the level when the device drops frames |
| **Sound** | Tokens by meaning (`tap`, `card`, `key`, `saved`, `notice`…), three families switched on separately and a slight speed variation, so the same sound never plays twice in a row exactly alike. In voice conversations, taking turns only vibrates |
| **Icons** | Drawn in code, all with the same 1.75 stroke and round caps |

## Design decisions

### Glass without blur in the widget

The home screen widget is glass over an aurora, but Android won't let a widget blur the wallpaper. So the
glass was made without blur: the aurora (`CajuiAurora`) is only diffuse light, with no edges,
and the glass (`CajuiGlassPanel`) is just a translucent veil with a rim of light. It looks frosted because what is
behind it has no edges anymore. The gallery replica and the app's `home_widget.xml` share the same values.

### Sound you can hear on a phone

The touch sounds came from recordings I picked, and on the phone they could barely be heard. A phone speaker barely
plays below 300–400 Hz, and the button click had 99% of its energy between 150 and 300 Hz.
[`level_sounds.py`](../../tool/sound/level_sounds.py) masters each file for the speaker:

1. it creates harmonics from the lows, and the ear rebuilds the note;
2. it cuts the sub-bass;
3. it gently saturates up to the family's target, measured the way the phone plays it (ITU-R BS.1770 K-weighting,
   nothing below 400 Hz).

When saturation made the click harsh, the button got a softer recording, and its target went up with less
saturation. A test fails any sound that drops back out of reach.

### Color for a negative balance

A negative balance shows in clay, not red: I chose a tone that informs without sounding like a scolding. The side-by-side comparison lives in the gallery itself (the
[Cor da falta](https://cajui-design-system.vinicius-codfy.workers.dev/#/cor-da-falta) page), and red is kept for actual errors.

### Bank colors without logos

Cards use the bank's color and initials, never the logo, which belongs to each company. Colors were adjusted where
needed to keep the text readable, and a test checks the contrast of all of them. The app can pass its own image for the
mark if it has the right to use it.

### Confirm before saving

When the assistant proposes adding or deleting something, the confirmation card shows what it understood, line by line,
and nothing changes until the tap. The buttons lock for a moment after the first tap, so a double tap doesn't save the
same purchase twice.

### Animation levels

Each effect states what it does at each level: `lite` drops the shader and the blur and keeps parallax simple;
`reduced` turns transitions into a 120 ms crossfade and shows the number still, at its final value. A frame monitor
lowers the level on its own if the device can't keep up.

## Quality

| Item | Status |
| --- | --- |
| Tests | In the package and in the gallery, including the contrast of every pair in both themes, the level of every sound and the opening of every page and every screen state |
| Coverage | Measured on every push; CI fails when it drops below the minimum |
| Analyzer | `very_good_analysis`, zero warnings |
| Size | Short files and functions and one public type per file, checked by a custom tool |
| Origin | Every bundled file (sound, font) has its source and license in [`assets/CREDITS.md`](assets/CREDITS.md) |

---

## Using it

```dart
import 'package:design_system/design_system.dart';

CajuiTheme(
  data: CajuiThemeData.light(),
  child: CajuiFeedbackScope(
    feedback: const SilentFeedback(),
    child: CajuiButton(label: 'Lançar', onPressed: () {}),
  ),
);
```

Colors, text and measures always come from `CajuiTheme.of(context)` and from the tokens (`CajuiSpacing`,
`CajuiRadius`, `CajuiDurations`…). Components don't play sound: they tell `CajuiFeedback` what happened, and whoever
assembles the app decides whether there is sound, vibration or nothing.

## Running the gallery

```bash
cd packages/design_system/gallery
flutter run -d chrome
```

Or the production build, from the same folder: `flutter build web --release --wasm --no-web-resources-cdn` builds the gallery into
`build/web`, and `wrangler deploy` publishes it to Cloudflare.

## Structure

<details>
<summary><b>Folder tree</b></summary>

```text
lib/src/
  tokens/          raw palette and semantic roles, spacing, radius, shadow, time, curve, spring
  typography/      the type scale
  theme/           CajuiTheme and both themes
  components/      one folder per component (the glass in glass/)
  motion/          entrance, camera, depth, count-up, arrival through the glass, levels
  interaction/     the touch, the focus ring and each control's sound family
  feedback/        the sound and haptics contract
  sound/           sound tokens, preferences and the player
  icons/           icons drawn in code
  illustrations/   the opening cajuí, painted in code
  accessibility/   WCAG contrast math and the audit of every pair
  format/          amounts in reais, always written the same way
  app/             the app surface, routes and Flutter's texts in Portuguese
assets/            fonts and sounds, with their origin in CREDITS.md
gallery/           the browsable sample
```

</details>

<div align="center">

<sub>Part of <a href="../../README.en.md">Cajui</a> · made by <a href="https://github.com/Marcos-Codfy">Marcos Vinicius
Muniz Arruda</a> · Palmas, Brazil · 2026</sub>

</div>
