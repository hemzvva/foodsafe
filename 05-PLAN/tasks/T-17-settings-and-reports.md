# Task card T-17: Settings, About and the problem report

The settings screen, the pages behind it, and the problem report with its fake-able mail and diagnostics. Every card also obeys `05-PLAN/tasks/README.md`.

| | |
|---|---|
| Layer | `FoodSafeFeatures/Settings/`, `FoodSafeFeatures/Problems/` (S-19), `App/Sources/MailComposerView.swift`, `field/` |
| Needs | T-12, T-02 |
| Surfaces | S-13, S-19 |
| Creates | `field/LEDGER.md`, `06-PROMPTS/field-triage.md`, `06-PROMPTS/field-fix.md` (from the prompts' description in FIELD-QUALITY §6.4) |

## Read

1. `01-PRODUCT/SURFACE-SPECS.md`: S-13 and S-19, and §2 (E-09, E-12).
2. `01-PRODUCT/BUSINESS-RULES.md`: B-17, B-25, B-26.
3. `03-ENGINEERING/FIELD-QUALITY.md`: all of §3, §6, §7, §8.
4. `02-DESIGN/TYPOGRAPHY.md` (the Licenses page) and `assets/fonts/licenses/`.
5. `01-PRODUCT/DECISIONS.md`: D-13-*, D-19-1, D-X-90 to D-X-93.

## Build, in this order

1. The settings model: the reminder switch and time (`setReminder`), the permission flow and E-09, the digest plan after every change, `Report a problem`, `About`.
2. The About page (version and build, `Privacy policy`, `Support`, `Licenses`) with the three values from the Info.plist, and the Licenses page showing the three bundled font licenses.
3. The S-19 model: the facts through `FactReader`, the text through `ProblemReport.build`, the note field with its counter, the diagnostic attachment up to its size limit, the mail seam results and the four result lines, `Copy report`.
4. `MailComposerView` in the App target.
5. `field/LEDGER.md` as the table of FIELD-QUALITY §6.3 and the two prompts of §6.4.
6. Views, copy, identifiers, motion M-14, haptics.

## Done when

- Every `A-NN-k` of S-13 and S-19 passes through the models with the fakes of FIELD-QUALITY §8, including mail unavailable and a store that did not open (`Items: unknown`, `Reminder: unknown`).
- The report text for a fixed set of facts equals the oracle's output for B-25.
- `LicensesScreenTests` shows the three texts.
- The UI test turns the reminder on with the fake permission service and opens S-19 from Settings, with the audit.
- Zero warnings.

## Do not

- Send anything without the person's tap in the composer.
- Put an ingredient name, recipe title or anything typed in the log (B-26) or the facts (B-25).
- Build an erase or reset (D-X-74).
