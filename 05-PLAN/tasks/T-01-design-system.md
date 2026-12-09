# Task card T-01: Design system

Tokens, fonts, art loading, shared components, motion and haptic helpers, the copy and identifier infrastructure. Every surface card builds on this one. Every card also obeys `05-PLAN/tasks/README.md`.

| | |
|---|---|
| Layer | `FoodSafeFeatures/Design/`, `FoodSafeFeatures/Copy/`, tests in `FoodSafeFeaturesTests` and `FoodSafeAppTests` |
| Needs | T-00 |
| Creates | `Packages/FoodSafeKit/Sources/FoodSafeFeatures/Design/`, `.../Copy/`, a debug-only design gallery |

## Read

1. `02-DESIGN/COLOUR.md`, `02-DESIGN/TYPOGRAPHY.md`, `02-DESIGN/tokens.json`, `02-DESIGN/preview/type-system.html` (open it to see the type table), and `02-DESIGN/DESIGN-SYSTEM.md` completely (space, radii, strokes, component sizes, tilt, the system bars). `02-DESIGN/STYLE-LOCK.md` is for T-18, not here.
2. `02-DESIGN/MOTION-AND-HAPTICS.md`: §1, §2, §4, §6.
3. `03-ENGINEERING/ACCESSIBILITY.md`: §1, §3, §4.
4. `assets/art/ART-README.md` and `assets/art/art-manifest.json`.
5. `01-PRODUCT/SURFACE-SPECS.md`: §2.1 (R-00-1 to R-00-16) and the element tables, to see which components recur.
6. `design-package/screens/`: look at all 13 images before drawing anything.

## Build, in this order

1. **Tokens.** Swift constants for every colour of `tokens.json`, and for every space, radius, stroke, component minimum and tilt of the tables of `DESIGN-SYSTEM.md` §1 to §4 (`tokens.json` holds colours only); a test that parses `tokens.json` and compares each colour, and `DesignSystemTests` (DESIGN-SYSTEM §6) for the rest.
2. **Fonts.** Loading by PostScript name for the five files of `assets/fonts/` with the roles and scaling of TYPOGRAPHY (`Font.custom(_:size:relativeTo:)`). The App test of TESTING §5 item 3 checks every name.
3. **Art loader.** One function from an art id to an image with the fallback chain of ART-README §3 rule 1 and the surface specs; a missing art id writes `state.invalid` and shows the category art, never a blank. A test resolves every id of `04-CONTENT/content.json` and of `art-manifest.json` and `04-CONTENT/art-pending.json` (pending ids resolve to their fallback).
4. **Components.** Sizes, corners and tilt from DESIGN-SYSTEM §3 and §4 (tilt shell separate from the unrotated hit area). Card, section header, chip, row, primary and secondary button styles, badge (text from Core, colours from the token of the badge), stepper, the Undo bar and the toast with their motion (M-16) and announcements, the empty-state view, the paper background. Each takes content and a model value, never a rule.
5. **Motion and haptics.** `Motion` tokens, one place that reads Reduce Motion, helper modifiers for the catalogue rows, and the `Haptics` seam calls. A test sets Reduce Motion on and checks that every token resolves to a fade or to none.
6. **Copy and identifiers.** `Copy/` as in ARCHITECTURE §6 (empty for now except the shared strings of §2 of SURFACE-SPECS) and the identifier helper with a constant per element.
7. **Design gallery.** (Also at the largest accessibility size, tilt on and off, DESIGN-SYSTEM §6.) A debug-only screen (`#if DEBUG`, reached by the launch argument `-FoodSafeGallery`) that shows every component in every state, so that one CI screenshot shows the look. The UI job saves it as an artifact.

## Done when

- The tests above pass, with zero warnings.
- The gallery screenshot is in the CI artifacts and every component can be compared with the mockup screens for the look of the paper identity.
- No view or component contains a literal colour, size or font name (checked by a search that the card adds to `tools/check_banned_api.sh` as rule X-16, with its self-test row).

## Do not

- Draw a screen of the app.
- Paste a crop of a mockup screen as a picture.
- Add a colour that is not in `tokens.json`; add it there first, with its ratio (`02-DESIGN/COLOUR.md`).
