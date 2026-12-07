# Recipe content spec

What is in `04-CONTENT/content.json`, how it was made, which numbers are sourced and which are not, and the art that still has to be made. The file is the content bundle of `03-ENGINEERING/CORE-API.md` §3: 57 ingredients, 30 recipes, 6 swap clusters and no swap factors. The app reads nothing else about food.

**Authority.** The rules of the app (`01-PRODUCT/BUSINESS-RULES.md`) decide what a line, a tier or a swap means; this page decides what the content may say. A food fact in the content that has no source below is a `confirm`: it is written because the app needs a number, and it is not a claim.

## 1. Where it came from

The first 22 recipes are the recipes of the test app (`reference-attachments/test-for-foodsafe/`, read for this kit). They were written by an AI tool, so they count as a hypothesis (`00-READ-FIRST/GROUND-RULES.md`). Every recipe was rewritten for this kit; what changed:

- Ids follow the art: the recipe `kale_white_bean_soup` is `kale-chickpea-soup`, because its dishes are chickpeas, and its art file is `dish-kale-chickpea-soup.jpg`.
- The test app's three roles (core, garnish, seasoning) became two: a required line and an optional line (D-X-69). Salt is required where the dish needs it; pepper, chili, finishing herbs and the like are optional.
- Garlic is counted in `cloves` and bread in `pcs` (slices), so that a row and a line compare (B-06, B-07). The test app counted both by weight.
- Every step is written again without a quantity that depends on the servings (RC-06) and without the name of an ingredient that can be swapped (RC-07).
- Safe-doneness lines were added where food safety asks for them (RC-10), and a rice cooling line to the fried rice.
- Eight recipes are new: `creamy-mushroom-pasta`, `chicken-fajitas`, `black-bean-rice-bowl`, `tomato-soup`, `zucchini-fritters`, `roasted-vegetables`, `apple-oat-crisp`, `orange-carrot-salad`. They use only ingredients of the catalog and give the three catalog items that no test recipe used (orange, vinegar, sugar) a recipe.

## 2. Rules for the content

| Id | Rule |
|---|---|
| RC-01 | The bundle is one file, `04-CONTENT/content.json`, with sorted keys, one space of indent and a final newline. A change to it is a change to what the app says about food, and it is reviewed as one. |
| RC-02 | Ids are lower-case words joined by hyphens (I-01). A recipe's id is the name of its dish art: `dish-<id>.jpg`. |
| RC-03 | Art ids have three groups: `ingredient.<id>` (the broth uses `ingredient.broth`), `dish.<recipe id>` and `scene.<name>`. The files are in `assets/art/`; the ids that have no file yet are in `04-CONTENT/art-pending.json` and are drawn as the placeholder of `assets/art/ART-README.md` until the art exists. |
| RC-04 | A line's unit has the kind of its ingredient's catalog unit (B-06). A row and a line of unlike kinds are only ever a presence (B-07), and a swap across kinds needs a factor (I-10): this bundle has none, so every line of a swappable ingredient is in the kind of its cluster. |
| RC-05 | A recipe's base is from 1 to 6 servings, and its amounts are for the base. At every number of servings from 1 to 6 no line reads `0` (B-05): a piece or a clove line is at least `0.25` at 1 serving, which the check `validate_content.py` computes. |
| RC-06 | A step's text holds no quantity that depends on the servings. It may hold a time, a temperature and a size of piece. The amounts are in the chips of the step (`01-PRODUCT/SURFACE-SPECS.md`, S-07). |
| RC-07 | A step never names an ingredient that is in a swap cluster, because the person may have swapped it. The step names its role: `the greens` (spinach, kale), `the herb` (basil, parsley, cilantro), `the citrus` (lemon, lime), `the cheese` (cheddar, mozzarella), `the beans` (chickpeas, black beans), `the milk or cream` (milk, cream). The chip of the step shows the name that is in use. A title does not name one either. |
| RC-08 | A line is optional when the dish can be cooked without it (D-X-69): a garnish, a finishing herb, a side that comes with the dish. A line is required when the dish is not that dish without it. |
| RC-09 | Every line appears in at least one step, and every id in a step is a line of its recipe. |
| RC-10 | Where the food needs it, a step states when it is done and says so with the temperature that the source gives (section 3). The temperature is written with both scales: `165°F (74°C)`. |
| RC-11 | A step has a timer only when the person waits for something. The timer is in seconds and is the time the step says; a timer of one hour or more is a whole number of minutes (I-19). |
| RC-12 | A step that touches a hazard that has no source below carries one plain sentence of warning and is a `confirm`: blending hot soup (fill the blender no more than halfway and hold the lid down with a towel) and removing the water from grated zucchini are the cases in this bundle. |
| RC-13 | A step's picture is one of five scenes: `scene.prep` (the board, the knife, the bowl), `scene.pan`, `scene.pot`, `scene.oven`, `scene.plate`. A scene never shows a particular ingredient, because the same scene serves every recipe. |
| RC-14 | Titles are in American English and in title case, at most 40 characters. A step's title is a short imperative. |

## 3. Food safety lines

Each is a line the content states, with the page it comes from. The pages were read on the date in the line; none states a date of change except where shown.

| What the content says | Source | Read on |
|---|---|---|
| Poultry is done at `165°F (74°C)`. Used in `chicken-stir-fry` and `chicken-fajitas`. | foodsafety.gov, "Cook to a Safe Minimum Internal Temperature", last reviewed `2024-11-21` | `2026-12-06` |
| Ground beef is done at `160°F (71°C)`. Used in `beef-tacos`. | the same page | `2026-12-06` |
| Fish is done at `145°F (63°C)`, or when the flesh is opaque and separates easily with a fork. Used in `lemon-salmon`. | the same page | `2026-12-06` |
| Eggs are cooked until the yolk and the white are firm. An egg dish such as a frittata reaches `160°F (71°C)`. Used in `spinach-egg-skillet`, `shakshuka`, `potato-frittata`, `fried-rice`, `omelette` and the others that cook eggs. | the same page | `2026-12-06` |
| Leftovers and reheated rice reach `165°F (74°C)`. Used in `fried-rice`. | the same page, and the FSIS page "Leftovers and Food Safety" | `2026-12-06`, `2026-12-07` |
| Cooked rice is cooled fast and refrigerated within 1 hour; rice that has sat out for more than 2 hours is thrown away. The sources say 2 hours, or 1 hour when the room is 90°F or hotter; the content uses the shorter time so that no condition has to be read. Used in `fried-rice`. | the FSIS page "Leftovers and Food Safety" (shows no date) and the University of Maine Cooperative Extension article "Is Your Leftover Rice Safe?" of `2026-03-05` | `2026-12-07` |
| Shrimp are cooked until pink and opaque. Used in `garlic-shrimp-pasta`. | No source was read for this line. It carries no temperature. | `confirm` |

The app does not tell anyone that food is safe to eat or that it has spoiled. It shows a number of days that comes from a typical shelf life (section 4).

## 4. The catalog

57 ingredients, as in the bundle. `Days` is `typicalShelfDays`: it fills the starting date of a new row, which the person can change, and the row shows it as an estimate (D-X-87). 21 ingredients are starters.

**Source of the days.** The USDA FoodKeeper data, in a copy that a third party keeps (the repository `jelera/food-shelflife-db`, commit `a7bf41f2a07823039e9169b538f0c42a29336eb7` of `2019-06-28`), read on `2026-12-07`. The USDA's own file `foodkeeper.json` could not be fetched on that day (the shell's proxy refused the host and the fetch tool failed), so the numbers are the USDA's of 2019 through a copy, and the first step of any later review is to read the current file. A number marked `FoodKeeper copy` is the lower bound of the range that the copy gives for how the item is bought and kept, with a week as 7 days, a month as 30 and a year as 365. A number marked `confirm` has no range in the copy: it is an estimate of this kit.

| Id | Name | Category | Starts at | Zone | Days | Source | Starter | Cluster |
|---|---|---|---|---|---|---|---|---|
| `tomato` | Tomatoes | vegetables | 500 g | fridge | 7 | `confirm` | yes | none |
| `spinach` | Spinach | vegetables | 250 g | fridge | 3 | FoodKeeper copy | yes | `leafy-greens` |
| `kale` | Kale | vegetables | 200 g | fridge | 3 | FoodKeeper copy | no | `leafy-greens` |
| `broccoli` | Broccoli | vegetables | 300 g | fridge | 3 | FoodKeeper copy | no | none |
| `carrot` | Carrots | vegetables | 5 pcs | fridge | 14 | FoodKeeper copy | yes | none |
| `celery` | Celery | vegetables | 6 pcs | fridge | 7 | FoodKeeper copy | no | none |
| `onion` | Onion | vegetables | 3 pcs | pantry | 30 | FoodKeeper copy | yes | none |
| `garlic` | Garlic | vegetables | 10 cloves | pantry | 30 | FoodKeeper copy | yes | none |
| `potato` | Potatoes | vegetables | 1000 g | pantry | 30 | FoodKeeper copy | yes | none |
| `bell-pepper` | Bell Peppers | vegetables | 3 pcs | fridge | 4 | FoodKeeper copy | no | none |
| `zucchini` | Zucchini | vegetables | 2 pcs | fridge | 7 | FoodKeeper copy | no | none |
| `mushroom` | Mushrooms | vegetables | 250 g | fridge | 3 | FoodKeeper copy | no | none |
| `peas` | Peas | vegetables | 500 g | freezer | 240 | `confirm` | no | none |
| `ginger` | Ginger | vegetables | 100 g | fridge | 14 | FoodKeeper copy | no | none |
| `avocado` | Avocados | fruits | 2 pcs | fridge | 3 | FoodKeeper copy | no | none |
| `apple` | Apples | fruits | 6 pcs | fridge | 28 | FoodKeeper copy | yes | none |
| `banana` | Bananas | fruits | 5 pcs | pantry | 3 | `confirm` | yes | none |
| `lemon` | Lemons | fruits | 3 pcs | fridge | 10 | FoodKeeper copy | yes | `citrus` |
| `lime` | Limes | fruits | 3 pcs | fridge | 10 | FoodKeeper copy | no | `citrus` |
| `orange` | Oranges | fruits | 4 pcs | fridge | 10 | FoodKeeper copy | no | none |
| `milk` | Milk | dairy | 1000 ml | fridge | 7 | `confirm` | yes | `milk-cream` |
| `cream` | Cream | dairy | 250 ml | fridge | 10 | FoodKeeper copy | no | `milk-cream` |
| `yogurt` | Yogurt | dairy | 500 g | fridge | 7 | FoodKeeper copy | yes | none |
| `butter` | Butter | dairy | 250 g | fridge | 30 | FoodKeeper copy | yes | none |
| `cheddar` | Cheddar Cheese | dairy | 200 g | fridge | 21 | FoodKeeper copy | yes | `melting-cheese` |
| `mozzarella` | Mozzarella Cheese | dairy | 125 g | fridge | 14 | `confirm` | no | `melting-cheese` |
| `feta` | Feta Cheese | dairy | 200 g | fridge | 7 | `confirm` | no | none |
| `egg` | Eggs | proteins | 12 pcs | fridge | 21 | FoodKeeper copy | yes | none |
| `chicken-breast` | Chicken Breast | proteins | 500 g | fridge | 1 | FoodKeeper copy | yes | none |
| `ground-beef` | Ground Beef | proteins | 500 g | fridge | 1 | FoodKeeper copy | no | none |
| `salmon` | Salmon | proteins | 300 g | fridge | 1 | FoodKeeper copy | no | none |
| `shrimp` | Shrimp | proteins | 250 g | fridge | 1 | FoodKeeper copy | no | none |
| `tofu` | Tofu | proteins | 400 g | fridge | 7 | FoodKeeper copy | no | none |
| `lentils` | Lentils | proteins | 500 g | pantry | 365 | FoodKeeper copy | no | none |
| `chickpeas` | Chickpeas | proteins | 400 g | pantry | 730 | FoodKeeper copy | no | `canned-beans` |
| `black-beans` | Black Beans | proteins | 400 g | pantry | 730 | FoodKeeper copy | no | `canned-beans` |
| `rice` | Rice | grains | 1000 g | pantry | 730 | FoodKeeper copy | yes | none |
| `pasta` | Pasta | grains | 500 g | pantry | 730 | FoodKeeper copy | yes | none |
| `bread` | Bread | grains | 10 pcs | pantry | 14 | FoodKeeper copy | yes | none |
| `tortilla` | Tortillas | grains | 8 pcs | pantry | 90 | FoodKeeper copy | no | none |
| `oats` | Oats | grains | 500 g | pantry | 120 | FoodKeeper copy | no | none |
| `flour` | Flour | grains | 1000 g | pantry | 180 | FoodKeeper copy | no | none |
| `olive-oil` | Olive Oil | others | 500 ml | pantry | 180 | FoodKeeper copy | yes | none |
| `salt` | Salt | others | 500 g | pantry | 1825 | `confirm` | yes | none |
| `black-pepper` | Black Pepper | others | 50 g | pantry | 730 | FoodKeeper copy | yes | none |
| `sugar` | Sugar | others | 500 g | pantry | 540 | FoodKeeper copy | no | none |
| `honey` | Honey | others | 350 g | pantry | 730 | FoodKeeper copy | no | none |
| `vinegar` | Vinegar | others | 500 ml | pantry | 730 | FoodKeeper copy | no | none |
| `soy-sauce` | Soy Sauce | others | 250 ml | pantry | 1095 | FoodKeeper copy | no | none |
| `vegetable-broth` | Vegetable Broth | others | 1000 ml | pantry | 365 | `confirm` | no | none |
| `coconut-milk` | Coconut Milk | others | 400 ml | pantry | 730 | FoodKeeper copy | no | none |
| `curry-paste` | Curry Paste | others | 100 g | pantry | 365 | `confirm` | no | none |
| `cumin` | Cumin | others | 50 g | pantry | 1095 | FoodKeeper copy | no | none |
| `chili-flakes` | Chili Flakes | others | 30 g | pantry | 730 | FoodKeeper copy | no | none |
| `basil` | Basil | others | 30 g | fridge | 10 | FoodKeeper copy | no | `fresh-herbs` |
| `parsley` | Parsley | others | 30 g | fridge | 2 | FoodKeeper copy | no | `fresh-herbs` |
| `cilantro` | Cilantro | others | 30 g | fridge | 14 | FoodKeeper copy | no | `fresh-herbs` |

The nine values marked `confirm` are `tomato`, `banana`, `milk`, `mozzarella`, `feta`, `salt`, `peas`, `vegetable-broth` and `curry-paste`. Salt has 1825 days because the number must be at least 1 and a salt row should not show an expiry that means anything.

## 5. Swap clusters

A swap is allowed between members of one cluster, 1 to 1 in the same unit (B-10). A cluster whose members are in unlike kinds would need a factor of the content; none of these does. The clusters are culinary judgement and have no source. None of them touches food safety: the protein of chicken and tofu was left out because the doneness line of the step would be wrong after the swap.

| Cluster | Members | Reason 1 | Reason 2 |
|---|---|---|---|
| `leafy-greens` | `spinach`, `kale` | Both are leafy greens that cook down in a pan or a pot. | Kale needs a few minutes longer than spinach. |
| `fresh-herbs` | `basil`, `parsley`, `cilantro` | Each is a fresh herb that goes in at the end. | Each has its own flavor, so the dish will taste different. |
| `citrus` | `lemon`, `lime` | Both give the dish a sour, fresh juice. | The taste is close but not the same. |
| `melting-cheese` | `cheddar`, `mozzarella` | Both melt smoothly when they are heated. | Mozzarella is milder than cheddar. |
| `canned-beans` | `chickpeas`, `black-beans` | Both are cooked beans that only need heating through. | They look and taste different, so the dish will change. |
| `milk-cream` | `milk`, `cream` | Both add a smooth, milky body to a dish. | Cream is richer, so the dish will be richer with it. |

## 6. The recipes

| Id | Title | Servings | Minutes | Lines | Optional | Steps | Timers | Dish art |
|---|---|---|---|---|---|---|---|---|
| `tomato-pasta` | Tomato Pasta | 3 | 25 | 7 | 2 | 6 | 2 | exists |
| `chicken-stir-fry` | Chicken Stir-fry | 2 | 35 | 10 | 2 | 5 | 3 | exists |
| `lentil-soup` | Lentil Soup | 4 | 45 | 10 | 1 | 5 | 2 | exists |
| `vegetable-curry` | Vegetable Curry | 3 | 40 | 10 | 1 | 5 | 3 | exists |
| `spinach-egg-skillet` | Spinach & Egg Skillet | 2 | 20 | 9 | 3 | 5 | 2 | exists |
| `chickpea-salad` | Chickpea Salad | 2 | 10 | 8 | 2 | 3 | 1 | exists |
| `mushroom-risotto` | Mushroom Risotto | 3 | 45 | 9 | 2 | 5 | 3 | exists |
| `fried-rice` | Egg Fried Rice | 2 | 30 | 8 | 1 | 6 | 3 | exists |
| `beef-tacos` | Beef Tacos | 3 | 25 | 10 | 3 | 5 | 2 | exists |
| `omelette` | Cheese Omelette | 1 | 10 | 7 | 2 | 3 | 1 | exists |
| `banana-oat-pancakes` | Banana Oat Pancakes | 2 | 25 | 6 | 1 | 4 | 2 | exists |
| `minestrone` | Minestrone | 4 | 50 | 13 | 2 | 5 | 3 | exists |
| `lemon-salmon` | Lemon Garlic Salmon | 2 | 30 | 8 | 1 | 5 | 2 | exists |
| `shakshuka` | Shakshuka | 3 | 40 | 11 | 3 | 5 | 3 | exists |
| `garlic-shrimp-pasta` | Garlic Shrimp Pasta | 2 | 25 | 8 | 2 | 4 | 2 | exists |
| `potato-frittata` | Potato Frittata | 4 | 45 | 6 | 1 | 5 | 3 | exists |
| `bean-quesadillas` | Bean Quesadillas | 2 | 20 | 9 | 3 | 4 | 1 | exists |
| `broccoli-cheddar-soup` | Broccoli Cheddar Soup | 4 | 40 | 9 | 1 | 5 | 2 | exists |
| `yogurt-parfait` | Yogurt Parfait | 2 | 5 | 5 | 1 | 2 | 0 | exists |
| `caprese-toast` | Caprese Toast | 2 | 10 | 7 | 2 | 3 | 1 | exists |
| `tofu-stir-fry` | Crispy Tofu Stir-fry | 2 | 35 | 10 | 1 | 5 | 3 | exists |
| `kale-chickpea-soup` | Kale & Chickpea Soup | 4 | 40 | 10 | 2 | 5 | 3 | exists |
| `creamy-mushroom-pasta` | Creamy Mushroom Pasta | 2 | 30 | 8 | 2 | 4 | 3 | pending |
| `chicken-fajitas` | Chicken Fajitas | 3 | 30 | 10 | 3 | 5 | 2 | pending |
| `black-bean-rice-bowl` | Black Bean Rice Bowl | 2 | 30 | 9 | 2 | 4 | 2 | pending |
| `tomato-soup` | Tomato Soup | 4 | 45 | 9 | 3 | 5 | 2 | pending |
| `zucchini-fritters` | Zucchini Fritters | 3 | 35 | 8 | 3 | 5 | 2 | pending |
| `roasted-vegetables` | Roasted Vegetables | 3 | 50 | 8 | 2 | 5 | 1 | pending |
| `apple-oat-crisp` | Apple Oat Crisp | 4 | 55 | 6 | 1 | 5 | 2 | pending |
| `orange-carrot-salad` | Orange Carrot Salad | 2 | 15 | 7 | 2 | 4 | 0 | pending |

The full text of each recipe is in the bundle. `Dish art` says whether the file exists in `assets/art/dishes/`.

## 7. Art still to make

The style, the sizes and the regeneration prompts are in `assets/art/ART-README.md`, section 6. The subjects below are for the dish template and the cutout template of that section.

| Id | Subject |
|---|---|
| `dish.creamy-mushroom-pasta` | a plate of spaghetti in a creamy white sauce with sliced golden mushrooms and chopped parsley, a few raw mushrooms and garlic cloves beside it |
| `dish.chicken-fajitas` | three flour tortillas filled with strips of seared chicken, charred bell pepper strips and onion, with lime wedges and fresh cilantro, a cast-iron pan beside them |
| `dish.black-bean-rice-bowl` | a bowl of white rice topped with black beans, diced tomato, sliced avocado, a lime wedge and cilantro |
| `dish.tomato-soup` | a rustic bowl of smooth red tomato soup with a swirl of cream and a few basil leaves, fresh tomatoes on the board |
| `dish.zucchini-fritters` | a stack of golden zucchini fritters with crumbled feta and chopped parsley, grated zucchini and half a zucchini on the board |
| `dish.roasted-vegetables` | a baking tray of roasted potato chunks, carrot pieces, zucchini slices and onion wedges, golden brown, with parsley |
| `dish.apple-oat-crisp` | a baking dish of apple oat crisp with a golden crumb topping, sliced apples on the board |
| `dish.orange-carrot-salad` | a bowl of grated carrot and orange segments with a light dressing and parsley |
| `scene.prep` | a cutting board with a chef's knife, chopped vegetables and a mixing bowl, seen from above |
| `scene.pan` | a pan on a stove with food sizzling in it and a wooden spoon |
| `scene.pot` | a pot on a stove with steam rising and a ladle resting on it |
| `scene.oven` | an open oven with a tray of golden food and oven mitts beside it |
| `scene.plate` | a finished plate on a wooden table with a fork and a linen napkin |

A scene uses the dish template with the aspect 4:3. Until a scene exists, S-07 shows the recipe's own art in its place, and the category art when the recipe has none (R-07-2).

**Dishes whose art shows something the recipe does not list** (the art rule 6). Found by looking at a contact sheet of the 22 dishes at 480 pixels wide, so each entry is a `confirm` until someone looks at the file at full size. An extra that is a catalog ingredient is fixed by adding an optional line and a mention in a step; the others by regenerating the dish without the extra, or by accepting it.

| Dish | What looks extra | The extra is a catalog ingredient |
|---|---|---|
| `chickpea-salad` | cucumber | no |
| `fried-rice` | scallion | no |
| `minestrone` | parmesan, cucumber or zucchini slice | parmesan: no |
| `mushroom-risotto` | parmesan, thyme | no |
| `omelette` | chives | no |
| `tomato-pasta` | parmesan | no |
| `potato-frittata` | parsley | yes |
| `vegetable-curry` | squash, pumpkin seeds, lime | lime: yes |
| `lemon-salmon` | thyme or rosemary | no |
| `kale-chickpea-soup` | rosemary | no |
| `tofu-stir-fry` | scallion | no |

## 8. Checks

`tools/validate_content.py` (written with the engineering documents) runs I-01 to I-10 and I-19, then RC-04, RC-05, RC-06 (digits that are not times or temperatures), RC-07, RC-09 and RC-13, and checks that each art id is either a file of the manifest or in `04-CONTENT/art-pending.json`. The first full run is part of the first CI run. Until it exists, the bundle was checked by the invariant checker of `_rebuild/tools/inv_check.py` and by a script that applied the rules above; both reported no problem on the day the bundle was written.

With the 21 starters in the kitchen, the oracle of `tools/rules_reference.py` puts four recipes in Ready Now (`potato-frittata`, `omelette`, `tomato-pasta`, `spinach-egg-skillet`), five in Almost Ready and one in Smart Swap, and with an empty kitchen none of the 30 is in a tier. A person who adds the starters on the first day therefore sees something to cook at once.
