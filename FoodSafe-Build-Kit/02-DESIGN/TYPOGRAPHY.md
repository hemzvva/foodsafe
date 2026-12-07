# Typography

Five fonts chosen by the owner, each with one job. The owner asked for variety, not one font used everywhere; the split below gives every screen at least two faces and keeps every number readable. Colours named here are in `COLOUR.md`. Facts about the files were measured on the files themselves (read on 2026-11-27) and are in `assets/fonts/fonts-manifest.json`.

## 1. The five faces

| face | file | PostScript name (the only name used in code) | job |
|---|---|---|---|
| Patrick Hand | `PatrickHand-Regular.ttf` | `PatrickHand-Regular` | reading text, metadata, amounts, fields |
| Caveat Brush | `CaveatBrush-Regular.ttf` | `CaveatBrush-Regular` | wordmark, badges, big amounts, timer digits |
| Kalam Bold | `Kalam-Bold.ttf` | `Kalam-Bold` | screen and recipe titles, item names, buttons |
| Kalam Regular | `Kalam-Regular.ttf` | `Kalam-Regular` | labels: chips, field labels, tile names |
| Kalam Light | `Kalam-Light.ttf` | `Kalam-Light` | notes and taglines, 20 pt and larger only |

Measured, in em (1 em = the point size):

| face | line box | x-height | cap height | digit advance, narrowest to widest | colon | space |
|---|---|---|---|---|---|---|
| Patrick Hand | 1.354 | 0.467 | 0.656 | 0.363 to 0.495 | 0.232 | 0.230 |
| Caveat Brush | 1.260 | 0.417 | 0.649 | 0.348 to 0.470 | 0.207 | 0.212 |
| Kalam Light | 1.594 | 0.505 | 0.703 | 0.321 to 0.608 | 0.246 | 0.410 |
| Kalam Regular | 1.594 | 0.513 | 0.716 | 0.314 to 0.602 | 0.246 | 0.401 |
| Kalam Bold | 1.594 | 0.528 | 0.739 | 0.302 to 0.590 | 0.246 | 0.385 |

All five: OFL 1.1, embedding flag 0 (installable), digits proportional, no `tnum` feature. The files come from `github.com/google/fonts` (`ofl/patrickhand`, `ofl/caveatbrush`, `ofl/kalam`), unmodified; the sha256 of each file in the manifest is its identity.

## 2. How the split was decided

The Inventory screen was rendered beside the mockup with the titles in Caveat Brush 34, Kalam Regular 28 and Kalam Bold 26 to 28, and the card text in several mixes. Findings, as judgements on renders (a device check is still open, section 10):

- The mockup's lettering is upright and medium in weight. Patrick Hand is the closest match, so it carries reading text and metadata.
- Caveat Brush at title size is too heavy and too narrow beside the mockup; it keeps the wordmark, badges, big amounts and timer digits, where weight is wanted.
- Kalam is slanted. Kalam Bold gives titles the strength of the mockup's titles; Kalam Regular at title size looks thin.
- In Kalam the digit 1, the capital I, the lowercase l and the bar are indistinguishable, and 0 and O are close. Digits are therefore never set in Kalam (rule TY-04).
- x-heights match across roles within 3 percent at these sizes: Patrick Hand 18, Kalam 16, Caveat Brush 20.

## 3. Roles

Sizes are points at the default Dynamic Type size (Large). Every role is `Font.custom(name, size: size, relativeTo: style)`, which scales with the user's text size (Apple, "Applying custom fonts to text", read on 2026-11-28).

| role | face | size | `relativeTo` | colour | where |
|---|---|---|---|---|---|
| `wordmarkHero` | Caveat Brush | 64 | `.largeTitle` | `greenDeep` | Welcome |
| `wordmark` | Caveat Brush | 40 | `.largeTitle` | `greenDeep` | Home header |
| `screenTitle` | Kalam Bold | 30 | `.title` | `ink` | top of every tab and sheet |
| `recipeTitle` | Kalam Bold | 34 | `.largeTitle` | `ink` | recipe detail, cooking mode |
| `sectionTitle` | Kalam Bold | 21 | `.title3` | `ink` | section headings, recipe card titles, empty-state titles |
| `itemTitle` | Kalam Bold | 18 | `.headline` | `ink` | ingredient and recipe names in rows and cards |
| `button` | Kalam Bold | 18 | `.headline` | `onGreen` on `green`, otherwise `ink` | primary and secondary buttons |
| `secondaryAction` | Kalam Bold | 16 | `.callout` | `greenDeep` | text buttons (Skip, Cancel, See all) |
| `label` | Kalam Regular | 16 | `.callout` | `ink`, `onGreen` when selected | chips, field labels, category tile names, segmented controls |
| `body` | Patrick Hand | 18 | `.body` | `ink` | paragraphs, ingredient lines, tips |
| `reading` | Patrick Hand | 22 | `.title3` | `ink` | cooking steps, welcome copy, empty-state sentences |
| `field` | Patrick Hand | 18 | `.body` | `ink`, placeholder `inkSoft` | text fields and pickers |
| `metadata` | Patrick Hand | 15 | `.subheadline` | `inkSoft`; variant colours from `COLOUR.md` | amounts, storage place, expiry, time and servings |
| `caption` | Patrick Hand | 14 | `.footnote` | `inkSoft` | footnotes, legal lines, helper text |
| `tabLabel` | Patrick Hand | 12 | `.caption` | `inkSoft`, `greenDeep` when selected | tab bar labels (the one role under the 14 pt floor, TY-08) |
| `note` | Kalam Light | 20 | `.title3` | `ink` | handwritten asides: tips, "why this recipe" |
| `tagline` | Kalam Light | 22 | `.title3` | `greenDeep` | Welcome tagline |
| `badge` | Caveat Brush | 18 | `.callout` | variant text colour on its wash | Soon, Ready now, Almost ready, Smart swap pills, count stickers |
| `amountDisplay` | Caveat Brush | 28 | `.title` | `ink` | servings stepper, quantity editor, large amounts |
| `timerDigits` | Caveat Brush | 64 | `.largeTitle` | `ink` | cooking-mode countdown, fixed cells (section 5) |
| `timerDigitsSmall` | Caveat Brush | 28 | `.title` | `ink` | timer chips and rows, fixed cells (section 5) |

Amounts inside a metadata line ("50 g · Fridge") use the `metadata` face and size with `ink` instead of `inkSoft`, so the amount reads first and the line stays one calm voice.

## 4. Rules

| id | rule | enforced by |
|---|---|---|
| TY-01 | The five fonts are used by PostScript name, unmodified. No other font and no SF font draws app text. Text that iOS draws itself (system alerts, share and mail sheets, permission prompts, VoiceOver) keeps the system font. | `FontRegistrationTests`; code review |
| TY-02 | Views never call `Font.custom` directly. One `FSTextRole` table and one `FSText` view or modifier set face, size, style, colour pair and line height. `.bold()`, `.italic()` and `.weight()` are never applied to these fonts: SwiftUI does not synthesise bold or italic, so they would do nothing (Apple, read on 2026-11-28). | `RoleTableTests`; a grep rule in CI for `Font.custom(` outside the design-system folder |
| TY-03 | Every size scales with Dynamic Type through `relativeTo`. No fixed font size except where section 6 says so. | `RoleTableTests` |
| TY-04 | Digits and fraction characters are never set in a Kalam face. Text that can contain a digit (amounts, dates, counts, times, "Step 2 of 5") uses a Patrick Hand or Caveat Brush role. Recipe titles, ingredient names, category names and tip titles contain no digit, so Kalam roles never meet one. | `validate_content.py` (no digit in those fields); a debug assertion inside `FSText` |
| TY-05 | Kalam Light is shown only at 20 pt or larger. `note` and `tagline` carry `.dynamicTypeSize(.large...)`, so a small text-size setting cannot shrink them below the default size. Anything smaller uses Kalam Regular. | `RoleTableTests` (every Kalam Light role has size at least 20) |
| TY-06 | Timers draw each digit in a fixed-width cell (section 5). | `DigitCellTests` |
| TY-07 | Shipped strings (UI text, recipe text, ingredient and category names, tips) use only the characters listed in `fonts-manifest.json` under `font_safe_characters` (318 code points: Latin text, common punctuation, the middle dot, en dash, ellipsis, degree, one half). The arrow, check mark, star, warning sign and thin space are missing from all five fonts and are drawn as `Glyph` icons instead. Text the person types is not restricted; iOS falls back to another font for a missing glyph. | `validate_content.py` |
| TY-08 | No text under 14 pt at the default size, except `tabLabel` (12 pt, because the system tab bar's own labels are smaller still). The mockup's 11.5 pt metadata is a proportion reference, not a minimum to copy. | `RoleTableTests` |
| TY-09 | Multi-line text in a Kalam face sets `.lineHeight(.multiple(factor: 1.25))`, because Kalam's natural line box (1.594 em) is far taller than the other two faces. Patrick Hand and Caveat Brush keep the default. A row never gets a fixed height; it takes the height of its text. | `FSText` applies it; screenshot review |
| TY-10 | Bold Text (section 6) is honoured through `legibilityWeight`. | `LegibilityMappingTests` |
| TY-11 | One card shows at most three faces; every screen shows at least two. | design review at the first screenshot set |
| TY-12 | The fonts are registered in the app bundle and a test proves the five names resolve. SwiftUI falls back to the system font without any error when a name is wrong, so this test is the only thing that catches it. | `FontRegistrationTests` |
| TY-13 | The three OFL licence texts ship in the bundle and the Licenses page (Settings, About; S-13 of `01-PRODUCT/SURFACE-SPECS.md`) shows each font's copyright line and licence text in full. | `LicensesScreenTests`; screenshot |

## 5. Digits and timers

None of the five fonts has tabular digits (`tnum` is absent from every feature list in the manifest), and their digits have different widths (Caveat Brush 0.348 to 0.470 em). `.monospacedDigit()` asks the font for tabular digits, so it is not relied on. A countdown therefore draws each character in its own cell:

- digit cell width = 0.48 x the scaled point size (the widest Caveat Brush digit is 0.470 em), each digit centred in its cell;
- colon cell width = 0.22 x the scaled point size (the colon advances 0.207 em);
- the scaled point size is `role.size` times the Dynamic Type factor of `role.style`, read once from `@ScaledMetric(relativeTo: role.style)`;
- `MM:SS` is four digit cells and one colon cell, 2.14 em wide; `H:MM:SS` is 2.84 em;
- the cells are hidden from VoiceOver and the whole group carries one spoken label ("3 minutes 34 seconds left"), set to update frequently so VoiceOver does not read every second.

List amounts and other numbers are not tabular and do not need cells; they are right-aligned.

## 6. Dynamic Type and Bold Text

- The app works at every size up to the largest accessibility size. Wrapping text wraps; pairs that sit side by side stack vertically at accessibility sizes (`dynamicTypeSize.isAccessibilitySize`).
- `label`, `badge` and `tabLabel` are capped at `.xxxLarge` (`.dynamicTypeSize(...DynamicTypeSize.xxxLarge)`), because they sit in fixed rows and the same words reappear in larger roles on the same screen.
- `timerDigits` is capped at `.accessibility2` so `H:MM:SS` fits the screen width; confirm on the CI screenshot at accessibility sizes.
- Bold Text: SwiftUI exposes it as `EnvironmentValues.legibilityWeight`, and the documentation does not say that custom fonts follow it, so the app maps it itself:

| role face | when Bold Text is off | when Bold Text is on |
|---|---|---|
| Kalam Light | Kalam Light | Kalam Regular |
| Kalam Regular | Kalam Regular | Kalam Bold |
| Kalam Bold | Kalam Bold | Kalam Bold |
| Patrick Hand | Patrick Hand | Patrick Hand, and `inkSoft` text becomes `ink` (the set has no bolder cut) |
| Caveat Brush | Caveat Brush | Caveat Brush |

## 7. Registration, licences and tests

Registration. The five `.ttf` files live in one group of the app target, `App/Resources/Fonts/`, and are copied to the bundle root. `project.yml` lists them under `info.properties.UIAppFonts` as bare file names (`PatrickHand-Regular.ttf`, `CaveatBrush-Regular.ttf`, `Kalam-Light.ttf`, `Kalam-Regular.ttf`, `Kalam-Bold.ttf`). Apple's rule is that each entry is the file's path relative to the bundle (read on 2026-11-28), so a folder reference would need `Fonts/<name>.ttf` instead. Whether XcodeGen flattens the group as assumed is `confirm` until the first build; `FontRegistrationTests` decides.

Tests (app-hosted, so the registered fonts exist):

| test | asserts |
|---|---|
| `FontRegistrationTests` | `UIFont(name:size:)` is non-nil for the five names; `lineHeight / size` is within 2 percent of the manifest's `line_height_em` for each |
| `RoleTableTests` | the 21 roles equal the table in section 3; every size is at least 14 except `tabLabel`; every Kalam Light role is at least 20; no role is missing a `relativeTo` |
| `DigitCellTests` | digit cell is at least the widest digit advance of Caveat Brush times the size; the colon cell is at least the colon advance |
| `LegibilityMappingTests` | the mapping in section 6 for each face |
| `LicensesScreenTests` | the three licence files exist in the bundle, are non-empty, and the page of S-13 shows each text byte for byte (A-13-8) |

Licences. OFL 1.1 conditions that apply here (from the three licence texts, read on 2026-11-27): the fonts may be bundled with software; they are not sold by themselves; the copyright notice and the licence text accompany every copy; the files are shipped unmodified, so the Reserved Font Name clause is not in play. The licence files are in `assets/fonts/licenses/`.

## 8. Where the mockup's roles went

A starting point; the surface specs assign a role to each element.

| mockup role (size) | FoodSafe role |
|---|---|
| status bar (10.5) | drawn by iOS, not by the app |
| page-title (22) | `screenTitle` |
| recipe-title (27) | `recipeTitle` |
| recipe-title-small (21), section-title (17) | `sectionTitle` |
| item-title (15), item-title-small (13), body-strong (15) | `itemTitle` |
| body-copy (14) | `body` |
| support (18) | `reading` |
| metadata (11.5), warning-metadata, swap-metadata | `metadata` with the variant colour |
| field-label (14), filter, category label | `label` |
| search text, text-field, picker, multiline-field | `field` |
| button-label (16) | `button` |
| secondary-action (14) | `secondaryAction` |
| tagline (22) | `tagline` |

Our sizes are larger than the mockup's by about 1.2 to 1.3 times for the same role. The mockup's lettering is looser and wider, so its nominal sizes read bigger than the same number in these fonts; the ratio comes from comparing renders, not from a formula (section 10).

## 9. Reference sketch

Unverified sketch: compile it on the CI runner first. The contract is sections 3 to 7; this code is one way to meet it.

```swift
import SwiftUI

enum FSFace: String, CaseIterable, Sendable {
    case patrickHand = "PatrickHand-Regular"
    case caveatBrush = "CaveatBrush-Regular"
    case kalamLight = "Kalam-Light"
    case kalamRegular = "Kalam-Regular"
    case kalamBold = "Kalam-Bold"

    var isKalam: Bool { self == .kalamLight || self == .kalamRegular || self == .kalamBold }
}

enum FSTextRole: CaseIterable, Sendable {
    case wordmarkHero, wordmark, screenTitle, recipeTitle, sectionTitle, itemTitle, button, secondaryAction
    case label, body, reading, field, metadata, caption, tabLabel, note, tagline, badge
    case amountDisplay, timerDigits, timerDigitsSmall

    var face: FSFace { /* section 3 */ .patrickHand }
    var size: CGFloat { /* section 3 */ 18 }
    var style: Font.TextStyle { /* section 3 */ .body }
    var font: Font { .custom(face.rawValue, size: size, relativeTo: style) }
}

struct FSText: View {
    let text: String
    let role: FSTextRole
    init(_ text: String, _ role: FSTextRole) {
        assert(!(role.face.isKalam && text.contains(where: \.isNumber)), "digits are never set in Kalam")
        self.text = text
        self.role = role
    }
    var body: some View {
        Text(verbatim: text)
            .font(role.font)
            .lineHeight(role.face.isKalam ? .multiple(factor: 1.25) : nil)
    }
}
```

`View.lineHeight(_:)` takes `AttributedString.LineHeight?` and is available from iOS 26.0 (Apple documentation, read on 2026-11-28); `.multiple(factor:)` is a constant height as a multiple of the point size and scales with Dynamic Type (nilcoalescing.com, "Adjusting line height in SwiftUI on iOS 26", read on 2026-11-28). `assert` is active in debug builds only, which is where the unit and UI tests run.

## 10. Open items (`confirm`)

1. `UIAppFonts` with bare file names after the first build (section 7).
2. Whether `.lineHeight(.multiple(factor: 1.25))` also trims a single-line Kalam row; neither source says. If single-line Kalam rows come out taller than Patrick Hand rows by more than 4 pt on the screenshot, trim with a negative vertical padding of (1.594 - 1.25) x size / 2.
3. Whether the iOS 26 tab bar takes a custom label font (`UITabBarItem.appearance().setTitleTextAttributes`). If it does not, `tabLabel` falls back to the system font for that one control and this page says so.
4. Bold Text mapping in section 6 on a device, with Patrick Hand's missing bold cut.
5. Rotated titles (the mockup tilts each screen title by a measured fraction of a degree) with Dynamic Type: no clipping at accessibility sizes.
6. The 1.2 to 1.3 size ratio against the mockup and the 14 pt floor: judged on the first device screenshots; the owner decides.
7. `@ScaledMetric` and `Font.custom(relativeTo:)` agreeing on the scale factor for the timer cells at accessibility sizes.
