# Task card T-11: Data layer

The SwiftData schema and `KitchenStore`: every stored record and every operation of the data model. Every card also obeys `05-PLAN/tasks/README.md`.

| | |
|---|---|
| Layer | `FoodSafeData` and `FoodSafeDataTests` |
| Needs | T-09, T-10, T-10b |
| Rules | B-16, B-18, B-22 (storage side), invariants I-11 to I-18 |

## Read

1. `01-PRODUCT/DATA-MODEL.md`: all.
2. `03-ENGINEERING/CORE-API.md`: §2.5, §4.7, §4.9, §4.11.
3. `03-ENGINEERING/TESTING.md`: §4 (Data).
4. `03-ENGINEERING/CODING-STANDARDS.md`.

## Build, in this order

1. `FoodSafeSchemaV1` with the six records, stored as DATA-MODEL §2 and §3 say (hundredths as `Int`, day numbers, raw-value strings, the swap text with its pure encoder and decoder), and the migration plan with no stages.
2. `FieldText.clean` and the limits of DATA-MODEL §5.
3. `KitchenStore` with every operation of DATA-MODEL §6: the write discipline (check, change, commit, rollback and `store.save.fail` on a failed commit), `WriteError`, `StoreError`, the `EventSink`, `makeId`, and `static open`.
4. The check of DATA-MODEL §7 with its once-per-launch reports.
5. `rowCount()` through `fetchCount`.
6. The tests of DATA-MODEL §10.

## Done when

- Every test of DATA-MODEL §10 passes on in-memory stores, plus the migration test of §9 with one stub step (a second schema in the test target only).
- A decimal comes back with the digits it went in with; every field comes back equal; a failed commit leaves the stored data as it was and the operation throws `saveFailed`.
- The doubt of DATA-MODEL §11 about `@Model` classes nested in a `VersionedSchema` is settled by the first build: if a warning appears, write its exact text in `05-PLAN/QUESTIONS.md` and stop that step; do not silence it.
- Zero warnings.

## Do not

- Import SwiftUI, UserNotifications or AlarmKit.
- Read the clock or make ids inside a function (they are arguments).
- Delete the data of a person for a reason that an update could fix (D-X-73).
- Use `UserDefaults`.
