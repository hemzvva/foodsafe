# Task card T-14: Inventory, item sheet and add picker

The Inventory tab, the sheet that adds and edits an item, and the picker that chooses what to add. Every card also obeys `05-PLAN/tasks/README.md`.

| | |
|---|---|
| Layer | `FoodSafeFeatures/Inventory/`, `Item/`, `Picker/` |
| Needs | T-12 |
| Surfaces | S-04, S-03, S-15 |

## Read

1. `01-PRODUCT/SURFACE-SPECS.md`: S-04, S-03, S-15, and §2 (R-00-5, E-01a, E-02, E-02a, E-06, E-07).
2. `01-PRODUCT/BUSINESS-RULES.md`: B-01, B-03, B-05, B-06, B-11, B-12, B-18, B-19, B-24, B-27.
3. `01-PRODUCT/DATA-MODEL.md`: §5 (limits and cleaning), §6 (`add`, `update`, `remove`, `restore`).
4. `01-PRODUCT/DECISIONS.md`: D-03-*, D-04-*, D-15-2, D-X-79, D-X-86, D-X-87.
5. `02-DESIGN/MOTION-AND-HAPTICS.md`: M-06, M-07, M-08, H-01 to H-04.

## Build, in this order

1. The Inventory model: the zones in fixed order, sort (B-12), search, the card filter from Home, the footer for estimated dates, the row actions as buttons and custom actions, the Undo bar through `restore`.
2. The item sheet model: add and edit modes, the stepper (B-24), the unit and zone choices, the expiry with the `~` estimate (B-19), the full-kitchen state, a failed save keeping the input (R-00-8).
3. The add picker model: search and chips (B-27), the "add as your own item" row, staying open after a save (D-X-79).
4. Views, copy, identifiers, motion rows M-06 to M-08 with substitutes, haptics.

## Done when

- Every `A-NN-k` of S-04, S-03 and S-15 passes through the models.
- A removal and its Undo restore the row exactly and remove the outcome; a failed save keeps the sheet open with the person's input (fake store that throws).
- The UI test adds an item through the picker and finds it in Inventory, with the audit on each screen.
- Zero warnings.

## Do not

- Write a second sort, search or amount format.
- Let a view call `KitchenStore` directly.
