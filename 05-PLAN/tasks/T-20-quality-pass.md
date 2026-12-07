# Task card T-20: Accessibility, performance and journeys

The tests that walk the real app, the accessibility runs and the performance budget. Every card also obeys `05-PLAN/tasks/README.md`.

| | |
|---|---|
| Layer | `App/UITests/`, `App/AppTests/`, `03-ENGINEERING/PERFORMANCE.md` |
| Needs | T-19 |
| Creates | `03-ENGINEERING/PERFORMANCE.md` |

## Read

1. `01-PRODUCT/SURFACE-SPECS.md`: §4 (journeys J-1 to J-8 and their tap budgets TB-1 to TB-8).
2. `03-ENGINEERING/TESTING.md`: §5, §6, §8.
3. `03-ENGINEERING/ACCESSIBILITY.md`: §6.
4. `03-ENGINEERING/FIELD-QUALITY.md`: §3 and §4 (what a report must show).

## Build

1. One UI test for each journey J-1 to J-8, counting taps and failing when a journey needs more than its budget.
2. The three accessibility runs of TESTING §6 (largest text size, Bold Text, Reduce Motion) over the main flows, settled by the first runs (the `confirm` of TESTING §9 about how settings reach a run).
3. `PERFORMANCE.md`: the budget (no main-run-loop stall longer than 250 ms in any flow, launch to first screen, scrolling of 500 rows, memory), how it is measured on the simulator (`XCTMetric` or the measures the Xcode 26.6 test framework offers; settle which), and the numbers that the runs give. A measured budget that fails is fixed in the code.
4. A scale test: 500 rows (the limit) in the store, Inventory scrolls and searches within the budget.
5. A test with a store that cannot open, a content file that fails and a failing save, each reaching the right screen and state (E-06, E-10).
6. The UI test of the daily-reminder tap target (N-09) through the fake notification service.
7. The acceptance coverage check: a script lists every `A-NN-k` of SURFACE-SPECS and the test that names it; an acceptance with no test is a failure (`tools/acceptance_coverage.py` and its self-test).

## Done when

- All journeys pass inside their budgets; all three accessibility runs pass with zero ignored issues.
- `acceptance_coverage.py` reports no uncovered acceptance.
- The performance numbers are in `PERFORMANCE.md` with the run they came from.
- Zero warnings.

## Do not

- Loosen a budget to pass.
- Add a screenshot comparison (TESTING §6).
