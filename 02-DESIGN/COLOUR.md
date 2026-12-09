# Colour

`tokens.json` is the single source of the palette. This page explains it. `kit_check.py` recomputes every ratio below from `tokens.json` and fails when a number here is wrong or a listed pair is under the minimum. The app's colour constants must equal `tokens.json`; a unit test (`PaletteContrastTests`) holds the same pairs.

The look stays the mockup's: warm cream paper, leaf green, coral, amber, a little pale blue, ink that is warm charcoal and never black. The values changed where the mockup's own colours fail contrast (section 4).

## 1. Tokens

Surfaces (what text and icons sit on):

| token | hex | use |
|---|---|---|
| `paper` | `#F6EAD7` | screen background, flat (no texture, no gradient) |
| `card` | `#FAF1DE` | cards, fields, unselected chips, sheets |
| `cardSunk` | `#EDE4D3` | inset areas: tip boxes, progress troughs, pressed state |
| `green` | `#47705A` | primary button and selected chip fill |
| `greenWash` | `#DCE4C4` | Ready now pill, vegetables tile, selected swap |
| `coralWash` | `#F8D8CB` | Expiring pill, expiry alert banner |
| `amberWash` | `#FBE6C7` | Almost ready pill, low-stock tile |
| `blueWash` | `#DAE9EC` | Smart swap pill, dairy tile |

Text colours:

| token | hex | use |
|---|---|---|
| `ink` | `#282E28` | all main text |
| `inkSoft` | `#6B604F` | metadata, helper text, placeholders |
| `greenDeep` | `#2E6A4F` | wordmark, tagline, link buttons, text on `greenWash` |
| `coralText` | `#9E4033` | expiry and missing-ingredient text, text on `coralWash` |
| `amberText` | `#8A5A14` | almost-ready and swap helper text, text on `amberWash` |
| `blueText` | `#3A6680` | Smart swap label, text on `blueWash` |
| `onGreen` | `#FBF4E5` | label on `green` |

Lines:

| token | hex | use |
|---|---|---|
| `lineStrong` | `#827460` | borders of fields, secondary buttons, anything the person must find: 3.83 on `paper`, 4.05 on `card`, 3.60 on `cardSunk` |
| `lineSoft` | `#BFB19A` | card outlines, dividers, unselected chip outlines: 1.77 to 1.88, so decoration only |
| `greenStroke` | `#2E6A4F` | outline of primary button and selected chip (same value as `greenDeep`) |

Decorative fills (illustration tiles, star and sun accents; only `ink` text may sit on them, 6.45 or better): `peach #F8DCC4`, `orange #E7A34D`, `yellow #F4CE83`, `lavender #DFDAE9` (Others tile), `greenPale #EAF0DC`.

## 2. Allowed text pairs

Minimum ratio 4.5 for every text size (hand-drawn faces have thin strokes, so the large-text 3.0 allowance is not used). Struck-through numbers are not allowed.

| text colour \ surface | paper | card | cardSunk | green | greenWash | coralWash | amberWash | blueWash |
|---|---|---|---|---|---|---|---|---|
| `ink` | 11.69 | 12.37 | 11.01 | ~~2.47~~ | 10.54 | 10.37 | 11.41 | 11.15 |
| `inkSoft` | 5.18 | 5.48 | 4.88 | ~~1.09~~ | 4.67 | 4.60 | 5.06 | 4.94 |
| `greenDeep` | 5.37 | 5.68 | 5.06 | ~~1.13~~ | 4.84 | 4.76 | 5.24 | 5.12 |
| `coralText` | 5.46 | 5.78 | 5.14 | ~~1.15~~ | 4.93 | 4.85 | 5.33 | 5.21 |
| `amberText` | 4.97 | 5.26 | 4.68 | ~~1.05~~ | ~~4.49~~ | ~~4.41~~ | 4.85 | 4.74 |
| `blueText` | 5.21 | 5.51 | 4.91 | ~~1.10~~ | 4.70 | 4.62 | 5.08 | 4.97 |
| `onGreen` | ~~1.09~~ | ~~1.03~~ | ~~1.15~~ | 5.14 | ~~1.20~~ | ~~1.22~~ | ~~1.11~~ | ~~1.14~~ |

Two rules follow from the table: `onGreen` sits only on `green`, and `amberText` never sits on `greenWash` or `coralWash`.

## 3. How the pairs are enforced

Text colour and surface are chosen together inside a component variant, never separately in a view. Variants (the only places that name a pair):

| variant | surface | text | where |
|---|---|---|---|
| `expiring` | `coralWash` | `coralText` | Soon pill, expiry banner, expiry lines |
| `almostReady` | `amberWash` | `amberText` | Almost ready pill, swap helper line |
| `swap` | `blueWash` | `blueText` | Smart swap pill |
| `ready` | `greenWash` | `greenDeep` | Ready now pill |
| `primary` | `green` | `onGreen` | primary button, selected chip |
| `plain` | `paper`, `card`, `cardSunk` | `ink`, `inkSoft` | everything else |

`PaletteContrastTests` iterates the variants and asserts the ratio of each pair is at least 4.5, and that the constants equal `tokens.json`.

## 4. What changed from the mockup, and why

| mockup colour | measured problem | replacement |
|---|---|---|
| `#527B5E` button fill with `#FBF4E5` label | 4.40, under 4.5 | `green #47705A`, 5.14 |
| `#C96658` expiry text | pale on cream | `coralText #9E4033` |
| `#B87937` swap helper text | pale on cream | `amberText #8A5A14` |
| `#5B8DA5` swap label | pale on `blueWash` | `blueText #3A6680` |
| `#F7EEDC` screen background (design.md) | the median of the 13 rectified screens is `#F6EAD7` (49 percent of pixels) | `paper #F6EAD7` |

Provenance: the text colours `coralText`, `amberText`, `blueText` first appeared in the friend's plan; each was recomputed here and kept only because it passes (the friend's base tokens were copied from the project's `design.md`, so they were not independent confirmation).

## 5. Rules

1. Light appearance only: `UIUserInterfaceStyle` is `Light`; no dark palette exists.
2. Flat `paper` background. The texture tile in `assets/art/texture/` is off by default and may be used only after a side-by-side with the flat version, at 0.35 opacity at most, multiply blend.
3. Shadows: none, or one soft shadow of at most 2 pt. No blur, no glass, no gradients on anything the app draws. The system's own tab bar and navigation bar are the one exception, as the system draws them (`DESIGN-SYSTEM.md` §5, Q-02).
4. Increase Contrast (`colorSchemeContrast == .increased`): `inkSoft` becomes `ink` and `lineSoft` becomes `lineStrong`.
5. A control is never identified by an outline of `lineSoft` alone: an unselected chip differs from a selected one by fill and text colour, and its label is `ink`.
6. Colour never carries meaning alone: expiry also says the number of days in words, Almost ready also says what is missing.
7. No pure black, no pure white, no saturated green, no system red.

## 6. Open

- Increase Contrast mapping (rule 4) is `confirm` on a device.
- The `green` and `paper` pairing (4.73) is the weakest non-text pairing; judge on the first screenshot.
