# Task card T-10c: Core problem report and event log

The text of the problem report and of a log line, as pure functions. Reading the system, writing the log file, MetricKit and the mail composer are not part of this card.

| | |
|---|---|
| Layer | `FoodSafeCore` (`Field/`) and its test target |
| Needs | T-09 done |
| Rules | B-25, B-26 |
| Conventions | C-1 to C-13 of `03-ENGINEERING/CORE-API.md` |

## Read

1. `03-ENGINEERING/CORE-API.md`: §4.13 and the T-10c list of §6.
2. `01-PRODUCT/BUSINESS-RULES.md`: B-25 and B-26.
3. `03-ENGINEERING/FIELD-QUALITY.md`: §3.3 (what each field of `ReportRecord` is read from) and §4 (the closed list of codes).
4. `03-ENGINEERING/TESTING.md`: the B-25 and B-26 rows of the call table in §3.

## Build, in this order

1. `EventCode` with the 21 codes in the order of the table of `03-ENGINEERING/FIELD-QUALITY.md` §4, each case named in lower camel case (`store.open.fail` is `storeOpenFail`).
2. `EventLog`: `utcText`, `detailText`, `line` and `keep`.
3. `ReportChannel`, `AttachmentState`, `AttachmentPlan`, `ReportRecord` and `ProblemReport`: `factText`, `noteText`, `attachmentPlan`, `build` and `firstLine`.
4. The parameterized tests for the B-25 kinds (`fact`, `note`, `attachment`, `limits`, `report`) and the B-26 kinds (`utc`, `detail`, `eventLine`, `eventCodes`, `logKeep`, `limits`).

## Done when

The T-10c list of `03-ENGINEERING/CORE-API.md` §6 and the first paragraph of that section.

## Do not

- Add, rename or reorder a code. A code is added in the oracle first (`03-ENGINEERING/FIELD-QUALITY.md` §4).
- Read the file system, the clock or the system. The functions build text from their arguments.
- Write `EventLogStore`, the readers, the MetricKit source or the mail sheet here; they belong to the field card of the Services and Features layers.
- Edit a vector, a fixture or the oracle. If you believe a vector is wrong, stop, write its rule id and arguments in `05-PLAN/QUESTIONS.md` and go on.
