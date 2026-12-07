# Task card T-15: Recipes, recipe detail, servings and swaps

The Recipes tab with its three tiers and saved mode, the recipe page, and the two sheets that change a recipe. Every card also obeys `05-PLAN/tasks/README.md`.

| | |
|---|---|
| Layer | `FoodSafeFeatures/Recipes/`, `FoodSafeFeatures/Recipe/` |
| Needs | T-13, T-14 |
| Surfaces | S-05, S-06, S-08, S-09 |

## Read

1. `01-PRODUCT/SURFACE-SPECS.md`: S-05, S-06, S-08, S-09, and §2 (R-00-15, R-00-16, E-01b, E-03, E-04).
2. `01-PRODUCT/BUSINESS-RULES.md`: B-04, B-05, B-07, B-08, B-09, B-10, B-23.
3. `01-PRODUCT/RECIPE-CONTENT-SPEC.md`: §2 (RC-01 to RC-14).
4. `01-PRODUCT/DECISIONS.md`: D-05-*, D-06-*, D-08-1, D-09-*, D-X-69, D-X-75, D-X-76, D-X-96.
5. `02-DESIGN/MOTION-AND-HAPTICS.md`: M-09, M-10, H-01, H-03.

## Build, in this order

1. The Recipes model: tiers and counts by B-08 and B-09, the `All` chip, saved mode, search if the spec has it, the empty states.
2. The recipe model: servings, swaps chosen on screen (not stored), line captions by R-00-16, the share text (B-23), the heart (`setSaved`), `Start Cooking` and the one-session rule (D-X-82), adding a missing line through S-03.
3. The servings sheet and the swap sheet models.
4. Views, copy, identifiers, motion rows M-09 and M-10, haptics.
5. The recipe art through the loader of T-01 with the fallbacks of the specs.

## Done when

- Every `A-NN-k` of S-05, S-06, S-08 and S-09 passes through the models against K5, K6, K8 and the catalog C1.
- Running the real bundle (`04-CONTENT/content.json`) with the 21 starters in the kitchen shows 4 recipes in Ready Now, 5 in Almost Ready and 1 in Smart Swap, through the model.
- The UI test opens a recipe, changes servings and swaps, and saves it, with the audit at the largest text size.
- Zero warnings.

## Do not

- Copy a recipe into the store (DATA-MODEL §1).
- Rewrite a status text; use Core's.
