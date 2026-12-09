# Task card T-18: Art production

The pictures that the content needs and the bundle does not have yet, and the repairs the art notes list. Can run beside T-12 to T-17. Every card also obeys `05-PLAN/tasks/README.md`.

| | |
|---|---|
| Layer | `assets/art/`, `assets/art/art-manifest.json`, `04-CONTENT/art-pending.json`, the app icon |
| Needs | T-01 |
| Creates | the files named in `04-CONTENT/art-pending.json`, the app icon set |

## Read

1. `02-DESIGN/STYLE-LOCK.md`: all. It holds the style in words, the measured gates, the briefs and the checklist; a picture that fails a gate is generated again.
1b. `assets/art/ART-README.md`: all, including the prompt templates of §6.
2. `01-PRODUCT/RECIPE-CONTENT-SPEC.md`: §7 (what is still to make) and RC-13.
3. `04-CONTENT/art-pending.json`.
4. `02-DESIGN/COLOUR.md` and `design-package/screens/` for the look.

## Build

1. **Eight dishes** listed under `dish` in `art-pending.json`, in the style of the 22 existing dishes (three-quarter overhead watercolour on a wooden board, 960 by 717, JPEG), showing only the ingredients that the recipe lists as required or optional.
2. **Five cooking scenes** listed under `scene` (`scene.oven`, `scene.pan`, `scene.plate`, `scene.pot`, `scene.prep`): one small calm picture each, in the same watercolour style, no text, for the step pictures of S-07.
3. **The dish repairs** of RECIPE-CONTENT-SPEC §7: look at each of the eleven dishes at full size, and regenerate the ones that show an item the recipe does not list, or add the item to the recipe as an optional line (RC-13 says which choice is allowed).
4. **The six line-art cutouts** of ART-README §4 item 1 (milk, mozzarella, tofu, jar, feta, butter), regenerated with a filled interior.
5. **The app icon**: one 1024-point icon in the paper identity, original, with no text, no photograph and no Apple or other brand mark; the asset-catalog set the build needs.
6. Measure each new picture as `02-DESIGN/STYLE-LOCK.md` §3 says, in a throwaway script that is not committed, and keep it only if every number is inside its gate. Add each new file to `art-manifest.json` with the fields of the existing rows, the tool, the model and the prompt that made it and the measured numbers (`processing_note`), remove its id from `art-pending.json`, and run `python3 -I tools/validate_content.py`.

## Done when

- `art-pending.json` holds no id, `validate_content.py` passes, and `FoodSafeAppTests` resolves every art id of the content.
- Every new picture was looked at by an agent at full size, passes the gates of `02-DESIGN/STYLE-LOCK.md` §2 and the checklist of its §6, and was seen on a contact sheet beside six old dishes.
- The CI screenshot of the Recipes tab and a recipe page is saved as an artifact for the owner's eyes.
- `assets/art/ART-README.md` records the tool, its terms as the agent read them, and the owner action that remains (§2).

## Do not

- Paste or trace a crop of a mockup screen, a competitor's picture or a known brand's mark or character.
- Describe the art as hand-painted anywhere in the app or the store text.
- Use an emoji or an SF Symbol in place of a picture (ART-README §3 rule 7).
