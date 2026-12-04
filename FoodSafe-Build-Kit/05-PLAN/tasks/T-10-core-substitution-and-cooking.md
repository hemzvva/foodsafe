# Task card T-10: Core substitution, matching, cooking and Home text

Swaps, availability matching, cook and deduct, Home counts and the share text.

| | |
|---|---|
| Layer | `FoodSafeCore` and its test target |
| Needs | T-09 done: types, support, content and the test harness |
| Rules | B-08, B-09, B-10, B-16, B-21, B-23 |
| Conventions | C-1 to C-13 of `03-ENGINEERING/CORE-API.md` |

## Read

1. `03-ENGINEERING/CORE-API.md`: §4.8 to §4.10, the `VectorText.swift` row of §5 and the T-10 list of §6.
2. `01-PRODUCT/BUSINESS-RULES.md`: B-08, B-09, B-10, B-16, B-21 and B-23.
3. `03-ENGINEERING/TESTING.md`: the call table of §3 for these rules.

## Build, in this order

1. `Quantity`, `LineStatus` and `Match`, then `Substitution.amount` as the one expression of B-10.
2. The matching of a recipe against the kitchen (B-08, B-09), with `LineStatus.vectorText` and `matchText` added to `VectorText.swift` (§5).
3. `Cooking`: `Proposal`, `OutcomeEvent` and `CookResult` (B-16).
4. `HomeCounts` and the share text (B-21, B-23).
5. The parameterized tests of the harness for these rules.

## Done when

The T-10 list of `03-ENGINEERING/CORE-API.md` §6 and the first paragraph of that section.

## Do not

- Divide a scaled amount before multiplying it by a factor, or split the expression of B-10 into rounded steps.
- Round anywhere but through `DecimalSupport.roundHalfUp` (C-3).
- Edit a vector, a fixture or the oracle. If you believe a vector is wrong, stop, write its rule id and arguments in `05-PLAN/QUESTIONS.md` and go on.
