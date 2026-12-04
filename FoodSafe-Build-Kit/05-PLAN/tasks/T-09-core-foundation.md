# Task card T-09: Core foundation

Types, support code, content decoding and the first rule families of `FoodSafeCore`. Every card also obeys `05-PLAN/tasks/README.md`.

| | |
|---|---|
| Layer | `FoodSafeCore` and its test target (`03-ENGINEERING/ARCHITECTURE.md` gives the paths) |
| Needs | the package, its test target and a CI job that runs the Core tests exist (the skeleton cards, in the order of `05-PLAN/PLAN.md`) |
| Rules | B-01, B-02, B-03, B-04, B-05, B-06, B-07, B-11, B-12, B-17, B-18, B-20, B-24, B-27 |
| Invariants | I-01 to I-10 and I-19, checked by `ContentBundle.decode` |
| Conventions | C-1 to C-13 of `03-ENGINEERING/CORE-API.md` |

## Read

1. `03-ENGINEERING/CORE-API.md`: §0 to §3, §4.1 to §4.7, §5 and the T-09 list of §6.
2. `01-PRODUCT/BUSINESS-RULES.md`: the rules above and the policy table.
3. `03-ENGINEERING/TESTING.md`: §2 (rules for every test) and §3 (the vector harness).
4. `03-ENGINEERING/CODING-STANDARDS.md`.
5. `03-ENGINEERING/fixtures/`: the generated files the tests read. Do not edit them.

## Build, in this order

1. `Policy`: every constant of the policy table, by literal. One test compares each with its row.
2. `CalendarDay`, `DecimalSupport`, `SortKey` and `TextSupport` (§2). Tests: the day-number table, the refused dates, `parseDecimal`, `roundHalfUp` and `scaledInt` of §6.
3. The enums and `Row` (§2).
4. The content types, `ContentBundle.decode` and `parse`, and `ContentError` (§3). Tests: `c1.json` decodes; changing it in one place for each invariant gives that invariant's error.
5. Test support (§5) and the harness of `03-ENGINEERING/TESTING.md` §3: one parameterized test for each rule kind of the rules above. The fixture files are byte copies of `03-ENGINEERING/fixtures/`.
6. The rule families of §4.1 to §4.7, one file for each, every rule function with `/// B-nn` (C-9). Run the vectors after each family.

## Done when

The T-09 list of `03-ENGINEERING/CORE-API.md` §6 and its first paragraph (zero warnings in Swift 6 mode, Foundation only, no banned API, CI green). `python3 tools/rules_reference.py --check <the folder of the fixture copy>` reports no difference.

## Do not

- Edit a vector, a fixture or the oracle. A vector that fails means the Swift is wrong. If you believe the vector is wrong, stop, write its rule id and arguments in `05-PLAN/QUESTIONS.md`, and go on with the next family.
- Write a screen, storage or service code, or import anything but Foundation.
- Give a symbol `public` that §2 to §4 do not list (C-12).
