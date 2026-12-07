# Task card T-23: Review and field drill

The last pass before the owner puts the app in front of people. Every card also obeys `05-PLAN/tasks/README.md`.

| | |
|---|---|
| Layer | the whole repository |
| Needs | T-22 |

## Read

1. `06-PROMPTS/review.md`.
2. `03-ENGINEERING/FIELD-QUALITY.md`: §6, §8, §10.
3. `01-PRODUCT/DECISIONS.md` and `05-PLAN/QUESTIONS.md`.

## Build

1. Run the review prompt three times with a different reader each time (spec compliance, architecture, art and craft). Write each finding as a row in `05-PLAN/QUESTIONS.md`, fix every finding that is a defect, and mark the rest settled with a reason.
2. Field drill: on the simulator, provoke a failure (a fake store failure, a failed alarm), produce a problem report by S-19 with the copy path, put the text into `field-inbox/` (git-ignored), run `06-PROMPTS/field-triage.md` on it and `06-PROMPTS/field-fix.md` on one ledger row, and check the loop end to end. Write what did not work in FIELD-QUALITY §10.
3. Go through every open `confirm` of the kit (`DOUBT-LOG.md`, the To-confirm tables) and list which are settled, which wait for a device, and which wait for the owner.
4. A last run of every check: the oracle, `kit_check.py`, the banned-API script, all tests, the UI runs, the release check.

## Done when

- No open defect finding; the list of what only a device can prove is in `05-PLAN/QUESTIONS.md`, ready for the owner's test on the phone (TESTING §8).
- The field loop worked once from a report to a fix with a failing test first.

## Do not

- Mark a `confirm` settled without a source, a build or a run.
