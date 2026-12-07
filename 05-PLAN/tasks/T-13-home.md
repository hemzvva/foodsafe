# Task card T-13: Home, This month, Use First

The Home tab and the list of what needs attention. Every card also obeys `05-PLAN/tasks/README.md`.

| | |
|---|---|
| Layer | `FoodSafeFeatures/Home/`, `FoodSafeFeatures/UseFirst/` |
| Needs | T-12 |
| Surfaces | S-02, S-17, S-12 |

## Read

1. `01-PRODUCT/SURFACE-SPECS.md`: S-02, S-17, S-12, and §2.
2. `01-PRODUCT/BUSINESS-RULES.md`: B-02, B-03, B-18, B-21, B-09 (the order of the cook-next card).
3. `01-PRODUCT/DECISIONS.md`: D-02-*, D-12-*, D-17-1, D-X-85, D-X-86, D-X-88.
4. `02-DESIGN/MOTION-AND-HAPTICS.md`: M-04, M-05, M-13.
5. `03-ENGINEERING/ACCESSIBILITY.md`: §2.

## Build, in this order

1. The Home model: the banner, the three cards with their counts and filters, `Cook next`, `Cooking now`, the This-month card, the empty and all-clear states, the recompute on day change (R-00-7).
2. The Use First model and list (S-12), the entry from the banner and from the daily reminder (N-09).
3. The views for S-02, S-17 and S-12 from the tokens and components of T-01, with identifiers.
4. Their copy, and their motion rows M-04, M-05, M-13 with Reduce Motion substitutes.

## Done when

- Every `A-NN-k` of S-02, S-17 and S-12 passes against K1 to K8 and the catalog C1 through the models, with the fixed date of the specs.
- A card with a count of zero is not a button (D-X-85), checked by an accessibility-trait test.
- The UI test of Home on K2 runs the audit at the largest text size.
- Zero warnings.

## Do not

- Compute a count, a text or an order in a view (CODING-STANDARDS rule 7).
- Add a card or a control that SURFACE-SPECS does not list; propose it in `05-PLAN/QUESTIONS.md`.
