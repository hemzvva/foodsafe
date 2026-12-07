# Task card T-02: Services

Every call to the system, behind a seam with a fake: the clock and day, the event log, diagnostics, the problem-report facts, mail availability, alarms, the daily digest, haptics and screen-awake. Every card also obeys `05-PLAN/tasks/README.md`.

| | |
|---|---|
| Layer | `FoodSafeServices`, `FoodSafeFakes`, tests in `FoodSafeServicesTests` |
| Needs | T-09, T-10, T-10b, T-10c, T-11 |
| Rules | B-17, B-22, B-25, B-26 |

## Read

1. `03-ENGINEERING/ARCHITECTURE.md`: §4.
2. `03-ENGINEERING/COOKING-TIMERS-AND-ALARMS.md`: all.
3. `03-ENGINEERING/FIELD-QUALITY.md`: §1, §3.3, §4, §5, §8, §11.
4. `01-PRODUCT/BUSINESS-RULES.md`: B-17, B-22, B-25, B-26.
5. `03-ENGINEERING/CORE-API.md`: §4.11 to §4.13.
6. `03-ENGINEERING/TESTING.md`: §4 (Services and Field log).
7. `03-ENGINEERING/CODING-STANDARDS.md`: §1 rule 5 and §5.

## Build, in this order

1. `AppClock`, `SystemClock`, `DayCalendar` (the only reader of the system calendar and time zone), the day-change stream; the fake with a settable clock.
2. `EventLogStore` (actor) and its file under `Application Support/FoodSafe/`; the fake sink that records events.
3. `AlarmService` over AlarmKit, `AlarmCoordinator` (actor) that makes the plan from Core's planner, carries the calls out in order, never overlaps two runs and runs once more when work arrived meanwhile; `FoodSafeFakes` alarm service that records calls, fails on demand, waits on demand and reports the three permission words.
4. `DigestService` over UserNotifications with the plan of B-17 (one request per day that has something to say, replaced as a whole) and its fake.
5. `DiagnosticsSource`, `MetricKitDiagnosticsSource` (the one `@unchecked Sendable` if the compiler needs it), `DiagnosticsStore` (actor), `FactReader` with its fake, `MailService` with its fake.
6. `Haptics` and `ScreenAwake` with fakes.
7. Every fake is wrapped in `#if DEBUG` from its first line to its last.

## Done when

- The Services and Field-log tests of TESTING §4 pass: the planner's cases of COOKING-TIMERS §5.5 through the fake alarm service in order; one failing call does not stop the later calls; a permission refusal drops the schedule calls and forgets the ids; two runs never overlap; every event code that a fake can provoke is found in the log.
- The done-when list of FIELD-QUALITY §8 holds for the Services part.
- Zero warnings; no banned API; `AlarmKit` and `MetricKit` appear only in `FoodSafeServices`.
- Every Apple name that CORE-API §7, TESTING §9 and COOKING-TIMERS §8 mark `confirm` and that this card settles is replaced with the fact, and the doubt is logged.

## Do not

- Import SwiftUI.
- Read the real clock or time zone outside `SystemClock` and `DayCalendar`.
- Add a Live Activity, a widget or a second target.
- Retry or alert on a failed log write (CODING-STANDARDS §1 rule 5).
