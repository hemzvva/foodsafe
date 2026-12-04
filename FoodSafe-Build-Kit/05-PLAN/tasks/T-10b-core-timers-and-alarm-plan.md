# Task card T-10b: Core timers and the alarm planner

The pure part of cooking timers: what a timer reads, when a session is idle or discarded, the alarm title, and the plan of calls that makes the system alarms match the timers.

| | |
|---|---|
| Layer | `FoodSafeCore` and its test target |
| Needs | T-09 done |
| Rules | B-22 |
| Conventions | C-1 to C-13 of `03-ENGINEERING/CORE-API.md` |

## Read

1. `03-ENGINEERING/CORE-API.md`: §4.11, §4.12 and the T-10b list of §6.
2. `01-PRODUCT/BUSINESS-RULES.md`: B-22.
3. `03-ENGINEERING/COOKING-TIMERS-AND-ALARMS.md`: §5 (the plan, its meaning and its cases). The `alarmPlan` vectors are those cases.

## Build, in this order

1. `Timers` (`reading`, `idle`, `discard`, `alarmTitle`, `fill`) and `TimerTimes`.
2. `PlannedTimer`, `SystemAlarm`, `AlarmCall` and `AlarmPlanner.plan(timers:now:system:authorization:)`.
3. The parameterized tests for `reading`, `idle`, `discard`, `alarmTitle` and `alarmPlan`. `fill` is compared with the absolute tolerance of B-22, everything else exactly.

## Done when

The T-10b list of `03-ENGINEERING/CORE-API.md` §6 and the first paragraph of that section.

## Do not

- Import AlarmKit, UserNotifications or SwiftUI. The plan performs no call; it returns a list. The code that carries it out is the alarm service of the Services layer, with its own card.
- Read the clock: `now` is an argument (C-6).
- Edit a vector, a fixture or the oracle. If you believe a vector is wrong, stop, write its rule id and arguments in `05-PLAN/QUESTIONS.md` and go on.
