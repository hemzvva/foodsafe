# Stage 1 stitch plan: how to assemble `FoodSafe-Build-Kit/tools/rules_reference.py`

The rule oracle was recovered in pieces after the workspace loss. Nothing is stitched or run yet. This file is the exact recipe.

## Pieces (all in this folder)
- `rec/oracle_partial.txt`: recovered lines of the old oracle. Every line starts with its ORIGINAL line number and a tab (`48<TAB>text`). Only some ranges survive. "REC a-b" below means: the lines whose original number is from a to b, with the number and tab removed.
- `rec/edits.txt`: edits that were made to the old file after the recovered lines were read. Format: `=== idx N Edit <old path> replace_all=False`, then `--- OLD:`, the text, `--- NEW:`, the text, a blank line. Parse with the regex `=== idx (\d+) Edit .*?\n--- OLD:\n(.*?)\n--- NEW:\n(.*?)\n\n(?==== idx|\Z)` (dot matches newline). Apply in index order to the stitched text; each OLD must match exactly once or the stitch is wrong.
- `rec/seg_header.py` and `segs/seg_header.py`: the file header (docstring, imports, constants). Same text.
- `rec/mutants_partial.txt`: recovered lines of the dropped mutation tool. Not used (the tool is dropped, PLAN section 2b); keep for reference only.
- `segs/seg_alarm.py`, `seg_alarm_md.py`, `seg_report.py`, `seg_selftest_mid.py`, `seg_selftest_tail.py`: rewritten sections (alarm planner and its document block, problem report, hand-checked self-test).

## Order of assembly
1. `segs/seg_header.py`
2. REC 48-713
3. `segs/seg_alarm.py`
4. REC 812
5. REC 815-840
6. `segs/seg_alarm_md.py`
7. REC 868-905
8. `segs/seg_report.py`
9. REC 1689-1873
10. `segs/seg_selftest_mid.py`
11. REC 1951-2269
12. `segs/seg_selftest_tail.py`
13. REC 2468-2764
14. NEW `segs/seg_vectors_tail.py` (to write): the B-25 and B-26 vector blocks and the line `    return V` that closes `vectors()`
15. REC 2775-2848
16. NEW `segs/seg_main.py` (to write): `update_docs`, `check_docs`, `main`
17. Apply `rec/edits.txt`, then the two replacements below.

Two replacements after the edits:
- In the B-05 hand-checked cases, replace `("1.75", "pcs", 3, 3)]:` with `("3.25", "g", 3, 3)]:  # the last: 3.25 x 3 / 3 is exactly 3.25, a tie that goes up to 3.3 g; dividing first or rounding half to even would give 3.2 g`.
- Rename `Recipe("garlic-pasta", "Garlic Pasta"` to `Recipe("garlic-pasta", "Wild Garlic Pasta"` (content C3 title).

## What `seg_vectors_tail.py` must contain
- B-26 vectors: UTC epochs `[0, 86399, 951782400, 1709164800, 1776504067, 4107542399, 4107542400, 253402300799, 253402300800, -1]`; detail cases; `event_line` cases; `eventCodes`; the log-keep rule with `max`; one limits vector.
- B-25 vectors: fact, note and attachment plans; `report_cases()` returning `{"kind": "report", "report": inp}` with expected `{"text": build_report(inp)}`.
- Closing line `    return V`.

## What `seg_main.py` must contain
- `update_docs()`: rewrite the generated blocks (through `doc_blocks()`) of `03-ENGINEERING/TESTING.md`, `03-ENGINEERING/COOKING-TIMERS-AND-ALARMS.md` and `03-ENGINEERING/FIELD-QUALITY.md`.
- `check_docs()`: compare those blocks with a fresh generation.
- `main()`: flags `--emit DIR`, `--check DIR`, `--update-docs`, `--print-fixtures`, `--print-alarm-cases`, `--print-report-example`, `--print-event-codes`; no flag runs the self-test.

## After assembly
1. `python3 -I tools/rules_reference.py` must pass. On any mismatch, derive the expected value by hand from the rule in `PLAN-REBUILD.md` section 7 before changing either side; never overwrite an expectation just to make the run green.
2. `--emit 03-ENGINEERING/fixtures`, then `--check 03-ENGINEERING/fixtures` (0 files differ).
3. Write `CORE-API.md`, `BUSINESS-RULES.md`, task cards T-09, T-10, T-10b.
4. `python3 -I tools/factcheck_kit.py` on the kit: 0 errors.
5. Update `FoodSafe-Build-Kit/PROGRESS.md`, commit, push, zip to the outputs folder, send the zip.

## Known follow-up (a logged, separate change)
B-09 currently has no tie-break for "soonest rescued ingredient"; add it afterwards with new vectors, not inside the stitch.


Note after the stitch: `_rebuild/tools/stitch_oracle.py` refuses to overwrite a file that exists unless `--force` is given. The oracle in `FoodSafe-Build-Kit/tools/rules_reference.py` is the source of truth now; it was changed after the stitch (rules added, tables generated, gaps closed), so a new stitch would bring back its first version.
