# Style lock: how new pictures stay in the style of the existing ones

The 22 dishes, the 58 ingredient cutouts, the 6 category cutouts and the 6 spots in `assets/art/` are the style. This page says what that style is, in words and in numbers, how each missing picture is briefed, and how a new picture is accepted or thrown away. It was written from looking at the files and from measuring them on `2026-12-09`. Nothing here asks for a new tool: the measurements are plain arithmetic on pixels (§3) that any agent can redo in a throwaway script, and the script is not part of the kit.

A picture that fails a gate is generated again. It is not retouched, because a retouched picture hides the drift instead of removing it. The one exception is a cutout whose background has to be keyed (§5).

## 1. The look in words

Seen on a contact sheet of 12 dishes and a sheet of 8 cutouts.

- **Dishes.** A watercolour-and-ink look. Loose brown ink outlines, soft wet washes that bleed past the lines, small ink and paint splatters on the paper. The food fills most of the frame. It sits on a rustic wooden board set on the diagonal, with dark grain and worn corners, and a folded linen napkin with fine woven lines lies beside it. A few raw ingredients are scattered on the board or the paper. The paper is warm off-white and shows at the edges: the scene runs to the edge but its border fades into paper, never into a frame or a solid colour. Steam is a few thin curled lines. There is no text, no logo and no hand.
- **Colour.** Warm and appetising. Reds and oranges are saturated and slightly translucent, greens are leafy and a little blue, whites are cream and grey-blue washes, shadows are brown, never black or grey. The ink is brown.
- **Cutouts and spots.** One subject, centred, on transparent paper, with a brown ink outline and a watercolour wash with white highlights, and no cast shadow. A subject fills about 89 % of the canvas on its long side. Spots are friendlier: the shopping bag has a small smiling face and rosy cheeks; they use the same ink and wash.
- **What the style never does.** Photographic textures, glossy 3D, hard black outlines, flat vector fills, gradients that look like a screen, drop shadows under cutouts, text of any kind, or a known character or brand.

## 2. What was measured

All 22 dishes (960 by 717, JPEG) and all 70 cutouts and spots (PNG with alpha), on `2026-12-09`. Luminance is `0.2126 R + 0.7152 G + 0.0722 B` on 0 to 1 values. Saturation is `(max − min) / max` per pixel. "Ink share" is the share of pixels with luminance below 0.25. "Edge share" is the share of pixels where the sum of the absolute luminance step to the pixel below and to the pixel on the right exceeds 0.15. "Border colour" is the mean colour of a strip of 5 % of the short side along all four edges. "Warm share" is the share of pixels where red is above blue.

### 2.1 Dishes

| Measure | Observed (22 dishes) | Gate for a new dish or scene |
|---|---|---|
| Size, format | 960 by 717, JPEG, no alpha, 191,648 to 249,125 bytes | 960 by 717, JPEG, no alpha, 150,000 to 320,000 bytes |
| Luminance, mean | 0.539 to 0.750 | 0.52 to 0.77 |
| Luminance, standard deviation | 0.247 to 0.324 | 0.24 to 0.33 |
| Saturation, mean | 0.253 to 0.451 | 0.23 to 0.47 |
| Ink share | 0.061 to 0.238 | 0.04 to 0.26 |
| Edge share | 0.202 to 0.292 | 0.19 to 0.30 |
| Warm share | 0.826 to 1.000 | at least 0.81 |
| Border colour, darkest channel of the 22 means | 153.6 | every channel at least 150 |
| Darkest 2 % of pixels | mean RGB between (12, 1, 0) and (44, 9, 4) | mean RGB with every channel under 60 |

The gates are the observed range widened by a tenth of its span on each side, rounded outward; the border and byte gates are rounded by hand. They are the kit's choice. They do not prove that a picture is good: they catch a picture that is washed out, too dark, too flat, too busy or on the wrong paper. The checklist of §6 catches the rest.

### 2.2 Cutouts and spots

| Measure | Observed | Gate for a new cutout |
|---|---|---|
| Size | ingredients and categories 360 by 360; spots 330, 654 or 720 square | the same as the file it replaces; a new ingredient 360 by 360 |
| Format | PNG, RGBA | PNG, RGBA |
| Long side of the subject, as a share of the canvas | ingredients 0.803 to 0.911; categories 0.892 to 0.900; spots 0.894 to 0.903 | 0.86 to 0.91, aiming at 0.89 |
| Smallest margin, as a share of the canvas | ingredients 0.036 to 0.083 | at least 0.045 |
| Subject luminance, mean | ingredients 0.422 to 0.864 | no gate: a white subject is light |
| Darkest 5 % of the subject, mean RGB | ingredients between (8, 4, 1) and (136, 85, 58); median (80, 44, 20) | a brown outline: red above blue, and every channel under 140 |
| Enclosed hole share | median 0.17 over the 70 files | at most 0.30 |

The long side of the subject is measured on pixels with alpha above 16. The smallest margin is the smallest distance from that bounding box to an edge. The enclosed hole share is the area of transparent pixels (alpha 128 or less) that cannot be reached from the border through other transparent pixels, divided by that area plus the opaque area (alpha above 128). It measures whether the inside of a subject was keyed out.

**A finding.** `assets/art/ART-README.md` §4 names six outline-only cutouts. The measurement agrees for `mozzarella` (0.892), `milk` (0.858), `tofu` (0.535) and `jar` (0.504), but `feta` and `butter` are below 0.36. It adds more cutouts that are hollow in the same way: `sugar` (0.618), `garlic` (0.575), `cream` (0.540), `chicken-breast` (0.540), `coconut-milk` (0.429), `oats` (0.402), `salt` (0.388), `tortilla` (0.376), `yogurt` (0.360) and the spots `welcome` (0.530) and `done` (0.356). A hollow white subject looks right on the paper and on a card, which are the only places the art rules allow (ART-README §3 rule 2), so none of them needs a fix first; they are the first candidates for a regeneration with a filled interior.

## 3. How to measure (a procedure, not a tool)

1. Load the file with an imaging library, convert to RGB (dishes) or RGBA (cutouts).
2. Compute each number of §2 as written there.
3. Compare with the gate column. A number outside its gate fails the picture.
4. Write the numbers in the `processing_note` of the manifest row, next to the tool, the model name and the prompt (T-18 step 6).

The numbers of §2.1 and §2.2 are `confirm` for any later change of the existing art: whoever replaces a file measures the set again.

## 4. How a generation is run so that the set stays together

1. **One template.** Every dish and scene uses the dish template of `assets/art/ART-README.md` §6 unchanged, with `{s}` replaced by the subject of §7 below. Every cutout uses the cutout template of the same section. Do not reword the template: its words are what the 22 dishes were made with.
2. **Anchors.** When the tool accepts reference images, attach the anchors named in §7 with the instruction "same paper, same ink, same board, same napkin". When it does not, the template and the subject are all that is given.
3. **A fixed list.** The subject block names the items that may appear and ends with "No other food." Props are free (board, napkin, bowl, pan, spoon, fork, tray); food is not (ART-README §3 rule 6).
4. **Four candidates per picture.** Pick the one that passes the gates of §2, then the checklist of §6. If none passes, change the subject block and run four more; do not change the template.
5. **A contact sheet.** Put the new picture beside six old dishes at 320 pixels wide in a 4 by 3 grid and look at it: it must not stand out in paper tone, ink weight, board colour or napkin. This is the check that the numbers cannot do.
6. **Record.** Add the tool, the model name, the prompt, the number of candidates and the measured numbers to the manifest row (`processing_note`).

The tool and its terms are the owner's action (`assets/art/ART-README.md` §2); some sessions have image tools of Figma that may use paid credits, and nothing in this kit assumes them.

## 5. Cutouts that need a background removed

The cutout template asks for a plain cream paper background. A subject that is white or cream loses its inside when the background is keyed by colour distance. For these, change the background to a flat pale blue-grey in the prompt and key by flood fill from the border (ART-README §6). Run it once on `milk` and measure the enclosed hole share: the gate is 0.30 or less. If it fails, the flood fill is wrong; fix the key, not the picture.

## 6. The checklist for every new picture

Look at it at full size, then at 120 points wide.

1. It shows the right dish or scene, and a stranger would name it.
2. It shows only the food that the recipe lists (§7 says which); nothing from another recipe, no garnish that the recipe does not have.
3. It reads at 120 points wide: the main shape is clear.
4. Paper, ink, wash, board and napkin match the 22 dishes on the contact sheet.
5. The numbers of §2 are inside their gates.
6. No text, letter, number, logo, watermark or hand, and no face unless the spot it replaces has one (the shopping bag of `spot-welcome` does).
7. Utensils and food make physical sense: a spoon has one bowl, a fork has tines in a row, a pan has one handle.
8. No known character, brand or product pack.
9. A scene shows no particular ingredient (RC-13).

## 7. The briefs

Items, anchors and the subject block. The subject text is the one of `01-PRODUCT/RECIPE-CONTENT-SPEC.md` §7, which stays the source of the wording; this page adds the list of food allowed and the anchors. Scatter on the board is limited to the allowed food.

### 7.1 Dishes

| Dish | Food allowed (the recipe's lines) | Anchors (existing files) |
|---|---|---|
| `creamy-mushroom-pasta` | pasta, mushrooms, cream, garlic, butter, parsley; salt and pepper need not be drawn | `dish-garlic-shrimp-pasta` |
| `chicken-fajitas` | chicken, bell pepper, onion, tortillas, lime, cilantro, avocado | `dish-beef-tacos`, `dish-chicken-stir-fry` |
| `black-bean-rice-bowl` | rice, black beans, tomato, avocado, lime, cilantro | `dish-chickpea-salad`, `dish-fried-rice` |
| `tomato-soup` | tomatoes, onion, garlic, cream, basil | `dish-broccoli-cheddar-soup`, `dish-lentil-soup` |
| `zucchini-fritters` | zucchini, egg, flour, feta, parsley | `dish-banana-oat-pancakes` (a stack on a board) |
| `roasted-vegetables` | potatoes, carrots, zucchini, onion, parsley | `dish-chicken-stir-fry` (board and metal pan), `dish-kale-chickpea-soup` |
| `apple-oat-crisp` | apples, oats, butter, sugar, flour | `dish-banana-oat-pancakes` (oats and fruit), `dish-broccoli-cheddar-soup` (ceramic) |
| `orange-carrot-salad` | carrots, oranges, parsley | `dish-chickpea-salad` |

A baking tray (`roasted-vegetables`) and a baking dish (`apple-oat-crisp`) have no anchor in the set. Paint the tray like the pan of `dish-chicken-stir-fry` and the dish like the bowl of `dish-broccoli-cheddar-soup`: the same ink and wash, only the shape is new. Judge these two with extra care on the contact sheet.

### 7.2 Cooking scenes

Each is a dish-template picture at 960 by 717 that passes §2.1, with the subject of the spec §7 and no food that identifies a recipe (RC-13). Anchor on the board, napkin and wash of any three dishes.

| Scene | Show | Must not show |
|---|---|---|
| `scene.prep` | a cutting board, a chef's knife, a mixing bowl, a few unnamed chopped pieces | a recognisable vegetable |
| `scene.pan` | a pan on a stove, steam or sizzle lines, a wooden spoon | a recognisable food in the pan |
| `scene.pot` | a pot on a stove, rising steam, a ladle | a recognisable soup |
| `scene.oven` | an open oven, a tray of golden food, oven mitts | a recognisable dish |
| `scene.plate` | a finished plate on a wooden table, a fork, a linen napkin | a recognisable dish |

"Unnamed" means shapes with no identifying colour or form: pale and golden blobs, not a carrot or a tomato.

### 7.3 Dish repairs

The eleven dishes that may show an item that the recipe does not list are in `01-PRODUCT/RECIPE-CONTENT-SPEC.md` §7. Look at each at full size first (the list came from a contact sheet). Then add the item to the recipe as an optional line, or generate the dish again with the §4 method.

### 7.4 Line-art cutouts

The six of ART-README §4 item 1 (`milk`, `mozzarella`, `tofu`, `jar`, `feta`, `butter`) with the subjects of ART-README §6 and the method of §5 above. Gate: enclosed hole share 0.30 or less, long side 0.86 to 0.91. After them, the cutouts listed in the finding of §2.2 if the first screenshot shows a problem.

### 7.5 App icon

One 1024 by 1024 PNG with no alpha channel, opaque to every corner, composed from the paper tone and the watercolour-and-ink look of `spot-welcome`, with no text, no photograph and no brand mark. Keep the subject inside the central 80 % so that the rounded corners cut nothing (the kit's choice). Check it on the contact sheet next to `spot-welcome`; its gates are those of §2.1 for luminance, saturation and warm share, with no board or napkin.

## 8. What stays open

- The terms of the tool and the copyright status of the art: `assets/art/ART-README.md` §2, the owner's action.
- Whether the gates are too tight or too loose is `confirm` until three new pictures have been through them and the owner has looked at the result.
