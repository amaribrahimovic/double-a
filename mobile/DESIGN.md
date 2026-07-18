# Overtone — Design System

Single source of truth for the app's visual language. Every screen composes from the
tokens and reusable widgets described here — **never** hard-code a `Color(0x…)`,
`TextStyle(...)`, radius, or spacing value at a call site. If a screen needs something
new, add it here first, then reference it.

Design origin: the "Overtone" Claude Design (`Overtone.dc.html`). Warm, cream, editorial,
creator-facing. Coral is the one accent — it belongs to actions and to *your voice*.

---

## Brand in one line

> Karaoke-style delivery coach for short-form creators. Bright, warm, confident.
> Coral (`#FF5C39`) = actions + the user's live pitch. Everything else is warm ink on cream.

---

## Colour tokens → `AppColors`

| Token            | Hex        | Use                                                    |
| ---------------- | ---------- | ------------------------------------------------------ |
| `canvas`         | `#E7E2D8`  | Outermost page wash (rarely visible in-app)            |
| `background`     | `#F5F1E9`  | **App screen background** (every scaffold)             |
| `surfaceAlt`     | `#F1ECE1`  | Grouped panel background                               |
| `surface`        | `#FFFFFF`  | White cards (inputs, list rows, stat tiles)            |
| `primary`        | `#FF5C39`  | **Coral** — CTAs, selected chips, playhead, fill       |
| `primaryLight`   | `#FF7A5C`  | "YOU" live-pitch dot / lighter coral highlight         |
| `primaryDark`    | `#C8461F`  | Coral text on light (AI labels, links, mono accents)   |
| `ink`            | `#1B1820`  | Primary text                                           |
| `meterSurface`   | `#211E26`  | Pitch-meter dark container                             |
| `frame`          | `#141216`  | Device frame / deepest dark                            |
| `success`        | `#34C759`  | Positive states                                        |
| `error`          | `#FF3B30`  | Errors / destructive                                   |

Muted ink is expressed as opacity over `ink`, exposed as helpers so call sites don't
sprinkle `.withValues(alpha:)`:

- `AppColors.inkMuted`   → ink @ 55%  (secondary body copy)
- `AppColors.inkFaint`   → ink @ 40%  (mono labels, meta)
- `AppColors.inkHairline`→ ink @ 10%  (borders, dividers)

---

## Typography → `AppTextStyle` (Google Fonts)

Three families, each with a job. Loaded via `google_fonts`.

| Family                  | Role                                             |
| ----------------------- | ------------------------------------------------ |
| **Bricolage Grotesque** | Display, screen questions, app-bar titles, buttons, big numbers (700/800) |
| **Space Grotesk**       | Body, chips, lyric/karaoke text (400/500/600/700) |
| **Space Mono**          | Uppercase labels, timers, meta captions (400/700) |

Named styles:

| Style              | Spec                                              | Where                          |
| ------------------ | ------------------------------------------------- | ------------------------------ |
| `display`          | Bricolage 800 · 25 · ls -0.4                      | The big screen question        |
| `heading`          | Bricolage 800 · 27 · ls -0.5                      | Results headline               |
| `appBarTitle`      | Bricolage 800 · 15                                | Centered top-bar title         |
| `button`           | Bricolage 800 · 15                                | CTA label                      |
| `numeric`          | Bricolage 800 · 23                                | Score / stat numbers           |
| `body`             | Space Grotesk 500 · 16 · h 1.5                    | Paragraphs, script text        |
| `lyric`            | Space Grotesk 700 · 26 · ls -0.5 · h 1.42         | Karaoke words (base)           |
| `chip`             | Space Grotesk 600 · 13                            | Unselected chip                |
| `chipSelected`     | Space Grotesk 700 · 13                            | Selected chip                  |
| `label`            | Space Mono 700 · 9 · ls 2 · faint                 | Section labels (UPPERCASE)     |
| `meta`             | Space Mono 700 · 10 · faint                       | Word counts, meta              |
| `mono`             | Space Mono 700 · 13                               | Clock / timer                  |

Colour defaults to `ink`; pass a colour to override (e.g. coral labels use `primaryDark`).

---

## Spacing, radii, motion → `StyleConstants`

Spacing scale (px): `xs 4 · sm 8 · md 16 · lg 24 · xl 32`.

Radii: `sm 8 · md 12 · card 14 · button 15 · input 18 · lg 20 · meter 24 · pill 999`.

Motion: `animFast 150ms · animNormal 300ms`. Countdown beat ~700ms. Cursor blink 1.1s.

Screen padding: horizontal **16**, first section top **20**, CTA bottom **24–30**.

---

## Reusable widgets → `lib/app/widgets/core/`

Compose screens from these. Do **not** re-implement a button/appbar/chip inline.

### `AppScaffold` — `page/app_scaffold.dart`
Cream (`background`) scaffold with `SafeArea`. Props: `topBar`, `body`,
`bottomBar` (pinned CTA area), `scrollable` (default true → body scrolls, bottom bar pinned).

### `AppTopBar` — `page/app_top_bar.dart`
The standard header. A 34×34 circular ghost **back** button (`‹`), a centered
`appBarTitle`, and a 34×34 circular ghost **close** button (`✕`). Optional
`stepDots` (segmented progress) or `progressLabel` (e.g. `1 / 4`, `REC`).
Circular ghost buttons are `AppCircleButton`.

### `AppCircleButton` — `buttons/app_circle_button.dart`
34×34 (configurable) circle, `ink @ 6%` fill, centered glyph/icon. Used by the top bar
and anywhere a round icon affordance is needed.

### `AppCtaButton` — `buttons/app_cta_button.dart`
The primary action. 52px tall, radius `button` (15), coral fill, white `button` text,
coral drop shadow, optional `trailingIcon`. Props: `label`, `onPressed`, `trailingIcon`,
`isLoading` (shows spinner, disables), `enabled`. Disabled → 40% opacity, no shadow.

### `AppChoiceChip` — `chips/app_choice_chip.dart`
Pill. Three visual states:
- **selected**: coral fill, white text, leading `✓`, coral shadow.
- **unselected**: white fill, `inkHairline` border, ink text.
- **custom (add)**: transparent fill, dashed `ink @ 32%` border, `+ ` prefix, muted text.
Props: `label`, `selected`, `onTap`, `variant` (`normal` | `add`).

### `AppChipWrap` — `chips/app_chip_wrap.dart`
`Wrap` (8px gaps) of `AppChoiceChip`s under a `SectionLabel`. Enforces
"min one selected". Used by all three intent groups.

### `SectionLabel` — `labels/section_label.dart`
UPPERCASE `label` style, optional trailing accent value (e.g. `ENERGY … HIGH`).

### `AppTextArea` — `inputs/app_text_area.dart`
White rounded (radius `input`) multiline field, `inkHairline` border, soft shadow,
`body` text, blinking coral cursor by default. Optional `footer` (e.g. `33 WORDS · ~13s`)
pinned bottom-left, optional `trailingAction` (e.g. a **Paste** button).

### `AppCheckRow` — `inputs/app_check_row.dart`
A 24×24 coral rounded-square checkbox (`✓` when on) + title + subtitle. Tappable row.

### `AppSlider` — `inputs/app_slider.dart`
0–1 track (8px, `ink @ 10%`), coral fill, 22px white knob with 3px coral border + shadow.
Props: `value`, `onChanged`, `minLabel`, `maxLabel`.

---

## Screen anatomy (the four flows)

1. **Script** — top bar (`1 / 4`) · label + `display` question · `AppTextArea` (Paste
   action + word/seconds footer) · `AppCheckRow` "Let AI fix grammar & filler" · pinned
   `AppCtaButton` "Continue →". Continue → loader → Intent.
2. **Intent** — top bar (`2 / 4`) · `display` "How should it land?" + AI-SUGGESTED pill ·
   three `AppChipWrap` groups (YOU SOUND / THEY FEEL / AUDIENCE, index 0 preselected,
   `+ Custom` opens an inline field) · `AppSlider` ENERGY · pinned CTA "Start recording ●".
3. **Recording** — top bar (REC + take/segment dots) · dark `PitchMeter` (note-block track,
   playhead, live coral pitch dot, 3·2·1·GO countdown) · karaoke `LyricStrip` (per-word
   emphasis styling; active word coral) · controls: RESET (54px ghost circle) + STOP (84px
   coral, pulsing) → on complete swaps to `AppCtaButton` "Continue".
4. **Results** — (not built yet) score ring, stat tiles, "the one note" callout, actions.

### Emphasis → lyric styling (recording)
`segment.emphasis` drives how loud a word *looks* ("look-at-me"):
- `low`   → `lyric` base weight, no decoration.
- `medium`→ underline (coral-tinted, offset 5) — a lift.
- `high`  → heavier weight + larger size + underline — maximum presence.
Active (currently-sung) word is always coral; past words fade to `ink @ 50%`; upcoming
words are `ink @ 28%`.

---

## Rules

- Coral is precious. Two coral things fighting on one screen = pick one.
- Labels are Space **Mono**, UPPERCASE, letter-spaced. Numbers/headlines are **Bricolage**.
  Everything you *read as a sentence* is **Space Grotesk**.
- Every tappable surface has a radius from the scale and (if raised) a soft shadow.
- Add a widget to `widgets/core/` the moment a second screen needs it. Screens should read
  as compositions, not as raw `Container`/`Text` trees.
