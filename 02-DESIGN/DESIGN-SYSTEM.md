# Design system: space, shape, components, tilt, chrome

`COLOUR.md` and `tokens.json` own the colours. `TYPOGRAPHY.md` owns the faces and sizes. `MOTION-AND-HAPTICS.md` owns movement. `STYLE-LOCK.md` owns pictures. This page owns the rest of what makes the mockup look like the mockup: how far things sit apart, how round they are, how tall a control is, how much each piece tilts, and what the system's own bars do. Every number comes from one of three places, and each row says which.

| Source tag | Meaning |
|---|---|
| `measured` | Recomputed (run date `2026-12-09`) from `design-package/SCREEN-COORDINATE-MASTER.json` (13 screens, 289 elements, boxes in points on a 390 by 844 canvas, tolerance about 6 pt across and 7 to 8 pt down, so a measured number is good to a few points and no better). |
| `prose` | Written in `design-package/design.md` §5 by the mockup's author. Not recovered from the picture. |
| `kit` | A decision of this kit, with its reason. |

**Precedence when two sources disagree:** the JSON, then the atlas (`design-package/SCREEN-MEASUREMENT-ATLAS.md`), then the prose of `design.md`, then this kit's decisions where `01-PRODUCT/DECISIONS.md` says so (three native tabs D-X-77, the gear D-X-78, the floating plus D-X-79, larger text D-X-84) and `TYPOGRAPHY.md` for faces. The three sources do disagree in places (the primary button is 50 to 71 pt tall in the JSON and 46 to 50 pt in the prose), and the rows below say which was taken. The mockup is a reference, not a specification (the owner's brief); where a row says `kit`, the reason is written and an agent may improve it by Routine U of `05-PLAN/tasks/README.md`.

## 1. Space

The mockup is compact and hand-composed. It is not widened to modern spacing.

| Token | Points | Source and use |
|---|---:|---|
| `inset` | 18 | `measured`: the median left edge and the median right margin of 80 cards, rows, fields and buttons are both 18 pt. `design.md` says 14 to 17. Side margin of every content screen. |
| `insetWelcome` | 24 | `prose` (20 to 24 in the atlas). Welcome only. |
| `rhythm.1` to `rhythm.7` | 3, 5, 8, 11, 14, 18, 24 | `measured` and `kit`: the gaps between stacked cards and rows on the 13 screens are 0 to 27 pt with a median of 6 and the common values 1, 3, 5 and 8; `design.md` lists 5, 7, 9, 11, 14, 18. The kit keeps one scale so that no view writes a bare number. |
| `gap.stack` | 8 | `kit`: gap between stacked cards and rows (the mockup's own are 3 to 8; 8 keeps rotated neighbours from touching, since a card tilted 0.45° moves a 360 pt wide edge by about 1.4 pt). |
| `gap.tight` | 5 | `measured`: label above a field, chip to chip. |
| `gap.tile` | 8 | `prose` (8 to 9): between category tiles. |
| `section` | 18 | `kit`: space above a section heading. |

A view takes a token, never a number. Values live in one file of `Design/` next to the colour constants, and a unit test reads the table of this page and compares (the same pattern as `PaletteContrastTests`).

## 2. Shape and line

All radii and strokes below are `prose`: the JSON records boxes, not corner radii or line widths, so they cannot be checked against the picture to better than a point or two. Corners are drawn with `UnevenRoundedRectangle` or a path, deterministic, so a card may have corners that differ by 1 to 2 pt (`design.md` §5.3). Edges never animate.

| Token | Value | Used by |
|---|---|---|
| `radius.card` | 15 | general card, recipe card, meal card, alert |
| `radius.row` | 14 | inventory row, swap row, settings row, priority row |
| `radius.tile` | 16 | category tile |
| `radius.input` | 13 | field, note field |
| `radius.search` | 21 | search field |
| `radius.hero` | 4 | recipe hero picture, top corners only |
| capsule | full | chips, pills, buttons |
| `stroke.hair` | 0.8 | field, chip, search, secondary button, capsule edge |
| `stroke.card` | 1.0 | card and row outlines |

Colours of lines are `lineSoft` for card outlines and dividers and `lineStrong` for anything the person must find (`COLOUR.md` rule 5). Shadow: none, or one downward shadow of at most 2 pt (`COLOUR.md` rule 3). The inner top highlight of `design.md` §5.3 is not built (it needs a gradient, and COLOUR rule 3 says none).

## 3. Components

Heights are minimums. The text is set 1.2 to 1.3 times larger than the mockup (D-X-84) and grows with Dynamic Type, so a component grows in height and never clips. A control's tap area is at least 44 by 44 pt even when its drawing is smaller.

| Component | Measured range (median) | Minimum in the app | Notes |
|---|---|---|---|
| Primary button | 159 to 356 wide, 50 to 71 high (62) | 56 high, full width | `green` fill, `greenStroke` edge at `stroke.hair`, `onGreen` label. Press: darker fill, down 1 pt (`prose`). A pair (Back and Next) shares one height. |
| Secondary button | atlas 42 to 46 | 48 high | `card` fill, `lineStrong` edge, `ink` label. |
| Field | 127 to 355 wide, 42 to 70 high (54) | 48 high | note field 72 high or more. `card` fill, `lineStrong` edge. |
| Search field | atlas 40 to 44 | 44 high | |
| Chip | 45 to 137 wide, 35 to 70 high (46) | 40 high drawn, 44 tap | selected: `green` and `onGreen`; unselected: `card`, `ink`, `lineSoft` edge (COLOUR rule 5). |
| Status pill | 39 to 126 wide, 25 to 37 high (29) | 28 high | variants of `COLOUR.md` §3 only. |
| Category tile | 72 to 88 wide, 79 to 82 high (82) | 82 high | picture and caption turn as one unit. |
| Inventory row | 360 wide, 61 high | 64 high | picture 48 to 54 pt (`prose`). |
| Recipe card | 360 wide, 140 to 180 high (151) | 140 high | thumb at left, title and metadata at right. |
| Meal card | 365 wide, 137 to 160 high (156) | 137 high | |
| Swap row | 354 wide, 65 high | 65 high | |
| Priority row | 362 wide, 71 high | 71 high | |
| Settings row | 357 wide, 75 high | 64 high | the mockup's 75 holds a two-line subtitle; a one-line row may be shorter but never under 64. |
| Alert banner | 354 to 366 wide, 40 to 75 high (58) | 56 high | `expiring` variant. |
| Icon button | 31 to 49 wide, 37 to 51 high (34 by 39) | drawn 34, tap 44 | unrotated hit area (section 4). |
| Checkbox | 18 by 18 | drawn 22, tap 44 | the mockup's 18 is under the 44 pt rule. |
| Step number | 26 by 28 | 30 | |
| Progress trough | 242 by 17 | 242 by 17 | `cardSunk` trough, `green` fill. |
| Toggle | 44 by 26 | the system `Toggle`, tinted `green` | `kit`: the system control brings VoiceOver, Switch Control and the right size for free; the mockup's drawing is not reproduced. |
| Add button (floating) | the mockup's centre button is about 42 | 56 round | `kit` (D-X-79): `green` fill, `onGreen` plus, 18 pt from the right edge and 12 pt above the tab bar, with the shadow of section 2. |

## 4. Tilt

The mockup's tilt is part of its identity, and the owner's brief says to keep the visual identity. Tilt is static (it is not motion, so Reduce Motion does not touch it).

**Rules.**

1. Deterministic. A tilt is a value of a table indexed by a stable key (surface id, item index). No random number is ever used while drawing.
2. The shell turns, the hit area does not. The tap area is an unrotated `contentShape` of the full frame; only the visible child gets `rotationEffect`. A UI test taps the four corners of the unrotated frame of every tilted control.
3. Text wrappers turn, glyphs do not. Only screen titles and section headings turn. Body copy and every line on the cooking surface stay level (`design.md` §5.1).
4. Tilt is off from `DynamicTypeSize.accessibility1` upward. A turned block of large text can clip its neighbours, and the cost of a clipped line is higher than the gain of a wobble. `kit`, reasoned and not tested (`TYPOGRAPHY.md` §10 item 5 is the open check).
5. Nothing overlaps because of a tilt and no row changes height because of it.

**Values.** Positive is clockwise. The caps are the largest absolute rotation measured per element type in the JSON.

| Piece | Rule | Cap measured | Source |
|---|---|---:|---|
| Screen title | pool of the mockup's twelve values: -1.0, +0.85, -0.65, +0.8, -0.85, +0.75, -0.95, +0.8, -0.65, +0.9, -0.8, +0.65; a surface takes the value of its mockup screen, a new surface takes the next value of the pool in order | 1.0 | `prose` |
| Section heading | alternate -0.8 and +0.65 by order on the screen | 0.9 | `prose` |
| Primary button | -0.65 | 1.1 | `prose`, cap `measured` |
| Secondary button | +0.55 | 1.1 | `prose` |
| Chip | item 1 -0.7, item 2 +0.55, item 3 -0.35, then repeat | 0.6 | `prose` |
| Category tile | -0.45, +0.55, -0.35, +0.8, +0.3, -0.6, +0.55, then repeat | 0.8 | `prose` |
| Card and row | alternate -0.45 and +0.55 by position in the list; a list longer than ten rows stops tilting after the tenth, so that a long scroll stays calm | 0.45 | `prose`, cap `measured` (the largest measured card tilt is 0.45, so +0.55 is capped at 0.45 in the app) |
| Field | -0.25 to +0.25 | 0.25 | `measured` |
| Picture thumbnail inside its frame | alternate -0.7 and +0.7 | 0.7 | `prose` |
| Tab bar, navigation bar, status area | none | 0 | `measured` (navigation tilt is 0 on all 3 screens that show it) |
| Welcome wordmark | -4.5, tagline -1.2 | 4.5 | `prose` |

The pieces measured at 3 to 8 degrees in the JSON (illustrations, icons, icon buttons, the brand art) are single drawings whose angle belongs to the drawing. They are exported with their angle in the picture, not turned in code.

## 5. System chrome

| Item | Decision | Source |
|---|---|---|
| Tab bar | The system's, three tabs (N-01). Tint `greenDeep` for the selected tab. Not the mockup's five-slot bar. | `kit` D-X-77 |
| Navigation bar | The system's, inline title, back chevron at the leading edge. The title is the app's own view (for the tilt) with the header trait for VoiceOver; the system title is not shown. `confirm` that the two bars then agree on the back-swipe and on the large-title behaviour. | `kit` |
| Status bar | The system's. The mockup's drawn status row is a picture of a phone and is not built. | `measured`, `kit` |
| Floating add button | Section 3. | `kit` D-X-79 |
| Sheets | System sheets (S-15, S-03). Background `paper`. | `kit` |
| Home indicator and safe areas | Respected everywhere. A bottom-anchored button sits above the safe area. | `prose` |

**Liquid Glass.** An iPhone app linked against the iOS 26 SDK draws the system tab bar and navigation bar in the glass material of iOS 26, and `COLOUR.md` rule 3 says "no glass" for the app's own surfaces. These do not collide in the app's content, which is flat everywhere, but they do collide in the two system bars. The decision of this kit: **accept the system's material on the two bars and keep every surface the app draws flat.** The glass takes the cream of the paper behind it, so the bars read as part of the page. This is a judgement made without a screenshot, so it is `confirm` and it is Q-02 in `05-PLAN/QUESTIONS.md`. Facts that bear on the fallback (pages read on `2026-12-09`):

| Fact | Source |
|---|---|
| The key `UIDesignRequiresCompatibility` exists from iOS 26, and with `YES` the system runs the app "using a compatibility mode" that "displays the app as it looks when built against previous versions of the SDKs"; Apple labels it a temporary measure. | Apple documentation page of the key |
| The system ignores the key when the app is linked against the iOS 27 SDK or later. An app linked against the iOS 26 SDK keeps the key honoured on a device running iOS 27. | the page above; Apple DTS reply in forum thread 832543 (Jun 2026) |
| Apple has not named the date from which the iOS 27 SDK is required. The requirement in force is Xcode 26 with the iOS 26 SDK (listed since `2026-04-28`). | Apple "Upcoming requirements" page |

Fallback ladder, used only if the first screenshot of the bar looks wrong: (1) tint and background of the system bar through SwiftUI (what works on iOS 26.1 is `confirm`; forum threads report glitches with custom bar backgrounds, for example 834761 and 807633, none with an Apple fix statement); (2) the key set to `YES` while the project links the iOS 26 SDK, with a note in the card that the day the project moves to the iOS 27 SDK the key stops working and the bar changes; (3) a bar drawn by the app, which loses the system's tab behaviour (state per tab, scroll to top, VoiceOver tab traits) and so needs its own tests. The owner decides on seeing the screenshot.

## 6. Tests and gallery

- `DesignSystemTests` reads the tables of sections 1 to 4 (the first column and the number) and checks each constant of `Design/` against them, as `PaletteContrastTests` does for colour.
- Every tilt of section 4 is under its cap, and every tilted control's hit frame is at least 44 by 44.
- The design gallery of T-01 shows every component of section 3 at the default size and at the largest accessibility size, with tilt on and off.

## 7. Open (`confirm`)

1. The glass bars against the paper look (section 5, Q-02).
2. Whether a custom font reaches the tab labels (`TYPOGRAPHY.md` §10 item 3).
3. Radii and strokes are `prose`; judge on the first gallery screenshot against the rectified screens in `design-package/rectified/`.
4. Tilt turned off from `accessibility1` upward is a kit choice that no test has judged.
5. The system `Toggle` against the mockup's drawn one: judged on the first screenshot.
