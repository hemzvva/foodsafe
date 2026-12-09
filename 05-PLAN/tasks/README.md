# How a task card works

A card is one unit of work with one definition of done. Every card obeys this page and the four routines below. The order of the cards is in `05-PLAN/PLAN.md`; the status of each is kept in the table of that file.

## Reading a card

| Part | Meaning |
|---|---|
| Layer | the target or folder the work lives in (`03-ENGINEERING/ARCHITECTURE.md`) |
| Needs | cards that must be done first; a card never starts before them |
| Creates | files the card makes that other documents already name, so that no reference is left dangling |
| Read | the documents to read before writing code, in order; read all of a named section, not a summary of it |
| Build | what to build, in order |
| Done when | the checks that must pass; a card is not done until every line holds |
| Do not | what the card must leave alone |

The kit's documents decide behaviour. A card never repeats a rule; it points at it.

## The doubt rule

Before a claim that the card does not prove (an Apple API shape, a build setting, a number), write the doubt in one line in `DOUBT-LOG.md`, then settle it by a test, by a build, or by reading the source, and write the result next to it. A claim that is not settled is marked `confirm` where it appears, and a `confirm` is never built on silently: the card works around it, logs it in `05-PLAN/QUESTIONS.md`, and goes on. Content that came from an AI tool, from the owner or from a friend is a hypothesis until a source or a test supports it.

## The four routines

**Routine C: close a step.** After every step of a card: the build has zero warnings; the tests of the layer pass; `bash tools/check_banned_api.sh` is clean; `python3 -I tools/kit_check.py` prints `kit_check: OK`; one commit that says what changed and names the card; push. A step that leaves any of these red is not finished.

**Routine U: change a decision.** When the code needs something that a kit document decides differently, the agent changes the document, the oracle (`tools/rules_reference.py`), the vectors and the fixtures first (a rule change starts in the oracle, then `--emit`, then the Swift), then the code, then the tests, all in one commit, with the reason in one paragraph in `05-PLAN/QUESTIONS.md`. The kit and the code never disagree at a commit. The owner's brief allows this: it is how a better idea enters.

**Routine K: check the kit.** `python3 -I tools/kit_check.py` runs the fact check on every document, the oracle's self-test and `--check`, the content validator, and the colour check; it prints `kit_check: OK` on the last line or the first problem. Run it after any change to a document, a content file or a token.

**Routine A: when the kit is silent or unclear.** The agent decides from the documented default, writes the call in `05-PLAN/QUESTIONS.md` (card, question, what it chose, why, what would change it), and keeps going. It stops and writes to the owner only for what cannot be undone or cannot be verified from the kit: signing, an App Store submission, spending money, an owner input that is missing (`OWNER-INPUTS.md`), or a conflict between two owner decisions.

## Rules for every card

1. **Never edit a generated file.** `03-ENGINEERING/fixtures/`, `tools/replica-texts.json` and the blocks marked `GENERATED` are written by tools.
2. **Never weaken a test to pass.** A failing vector means the Swift is wrong, unless Routine U changes the rule first.
3. **Tests come with the code**, in the same step (`03-ENGINEERING/TESTING.md` §2).
4. **A surface is done only when its acceptance list passes** (`01-PRODUCT/SURFACE-SPECS.md`, the `A-NN-k` of the surface), its identifiers and labels exist (R-00-11), its motion rows exist (`02-DESIGN/MOTION-AND-HAPTICS.md`), and its components take their sizes, corners and tilt from `02-DESIGN/DESIGN-SYSTEM.md`.
5. **No inert controls, no placeholder handlers, no fake data in the release build** (R-00-4).
6. **Keep the doubt log honest.** An open doubt stays open until a test or a source closes it.
7. **Use whatever coordination your tools offer.** Split a card into steps, run steps in parallel where they do not touch the same files, and review your own work with a reviewer prompt (`06-PROMPTS/review.md`). The kit assumes no particular tool.
