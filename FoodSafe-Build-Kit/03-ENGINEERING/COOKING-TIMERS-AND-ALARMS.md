# Cooking timers and alarms

How a step timer works, how the system alarm that rings it is kept equal to the running timers, what the person sees when the system refuses, and what cannot be promised. The numbers and the readings are B-22 (`01-PRODUCT/BUSINESS-RULES.md`), the types and signatures are in `03-ENGINEERING/CORE-API.md` §4, and the tests are in `03-ENGINEERING/TESTING.md`.

## 1. What the person gets

1. A step that has a timer shows `Start timer · 8 min` (B-22: the length of that step's timer).
2. After the start the step shows a ring, the label `mm:ss left` and a `+1 min` control. There is no pause.
3. When the time is up the label reads `Time's up`, and the system alarm alerts with the title `Cook the pasta · Tomato Pasta` (the step's title, a middle dot, the recipe's title) and a stop control that the system draws.
4. Several timers may run at once, one for each timed step, and each owns one alarm.
5. Closing the app or locking the phone changes nothing: every reading is computed from `endsAt` and the clock (B-22).
6. The app asks for the alarm permission when the first timer is started, never at launch: the plan of §5 puts the request first when the permission is `notDetermined` and an alarm is to be scheduled.
7. When the alarm permission is refused the timers still run in the app, and the cooking screen says that no alarm will ring.
8. The app plays no sound of its own for a timer: the alarm is the sound. In the foreground the screen changes to `Time's up` with the haptic of `02-DESIGN/MOTION-AND-HAPTICS.md`.
9. A timer that is removed from the session (stopped, or its session ended or was discarded by the six-hour rule) no longer owns its alarm, and the next plan cancels the alarm. Whether the screen offers a stop control is in the surface spec of the cooking screen.
10. No text of the app promises the alarm. The countdown in the app is exact; the alarm is the system's (§7).

## 2. The timer in the data

A timer lives in the cooking session and holds: `stepPosition` (1-based), `startedAt`, `duration`, `endsAt` and `alarmId`. The three times are seconds of the system clock as a `Double` (`Date.timeIntervalSince1970`); `alarmId` is the lower-case UUID text of the system alarm that the timer owns, or none (CORE-API §4.12). A step has at most one timer. The plan identifies a timer by its step position, so the app keeps one cooking session at a time (`01-PRODUCT/DATA-MODEL.md`).

The timer follows the wall clock, as the system alarm does. A time zone change moves nothing, because both are absolute instants. A date set by hand moves the readings, and the app does not guard against it.

No tick is stored and no tick is counted. A view that shows a running timer redraws once a second from the date it is given (`TimelineView` with a periodic schedule) and asks `Timers.label`, `Timers.fill` and `Timers.remaining` for its readings.

## 3. What Apple documents

Read on `2026-12-02` in the AlarmKit pages of developer.apple.com: the article "Scheduling an alarm with AlarmKit" and the symbol pages named below.

| Fact | Where |
|---|---|
| AlarmKit exists from iOS 26.0 (the article needs Xcode 26.0) | each page's availability |
| An alarm "overrides both a device's focus and silent mode, if necessary" | the article, overview |
| `NSAlarmKitUsageDescription` must be in `Info.plist` with a text; when the key is missing or its value is empty, apps cannot schedule alarms | the article |
| `AlarmManager.shared.requestAuthorization()` is `async throws` and returns an `AlarmManager.AuthorizationState` with the cases `authorized`, `denied` and `notDetermined`. Without the authorization an alarm "isn't scheduled and subsequently doesn't alert". When a person adds the first alarm, AlarmKit asks on the app's behalf | the article, `AlarmManager`, `AuthorizationState` |
| An alarm without a countdown "specifies only an alert state": `AlarmPresentation(alert:)` alone | the article, code comment |
| "AlarmKit expects a widget extension if an app supports a countdown presentation. Otherwise, the system may unexpectedly dismiss alarms and fail to alert." The app has no countdown presentation (§4); whether an alert-only alarm needs the extension is `confirm` (§8) | the article, Important note |
| `Alarm.Schedule.fixed(Date)` is "a one-shot alarm that fires at a specific time, not a time relative to the current time zone" | `Alarm.Schedule` |
| The current initializer is `AlarmPresentation.Alert(title:secondaryButton:secondaryButtonBehavior:)`, with `title` a `LocalizedStringResource` and "a system-provided stop control". The initializer with `stopButton:` is listed as deprecated. The article's sample still uses the deprecated one, so a copy of the sample would warn | `AlarmPresentation.Alert` |
| `AlarmAttributes(presentation:metadata:tintColor:)`; `metadata` is any `AlarmMetadata`, a protocol of `Codable`, `Hashable` and `Sendable` whose "implementation can be empty" | `AlarmAttributes`, `AlarmMetadata` |
| `AlarmManager` offers `schedule(id:configuration:) async throws -> Alarm`, `cancel(id:) throws`, `stop(id:) throws`, `alarms` ("all alarms from the daemon that belong to the current client"), `alarmUpdates`, `authorizationState` and `authorizationUpdates` | `AlarmManager` |
| "An Alarm that's not included in the `alarmUpdates` asynchronous stream is no longer scheduled with AlarmKit" | the article |
| `Alarm` has `id`, `state` and `schedule`; `Alarm.State` has `alerting` ("currently firing"), `countdown`, `paused` and `scheduled` | `Alarm`, `Alarm.State` |
| `AlarmManager.AlarmError.maximumLimitReached`: "A maximum number of alarms is already scheduled." The limit is not given | `AlarmError` |

## 4. Building the alarm

The Services layer holds the only code that calls AlarmKit, behind a seam with a fake (TESTING §4). The shape below is what the pages above support; the build decides the exact parameter set (§8).

```swift
import AlarmKit
import SwiftUI

struct TimerAlarmInfo: AlarmMetadata {}

/// Schedules one alert-only alarm at a fixed date and returns its lower-case id.
func scheduleAlarm(title: String, fireDate: Double, tint: Color) async throws -> String {
    let alert = AlarmPresentation.Alert(
        title: LocalizedStringResource("\(title)"),
        secondaryButton: nil,
        secondaryButtonBehavior: nil)
    let attributes = AlarmAttributes(
        presentation: AlarmPresentation(alert: alert),
        metadata: TimerAlarmInfo(),
        tintColor: tint)
    let configuration = AlarmManager.AlarmConfiguration(
        countdownDuration: nil,
        schedule: .fixed(Date(timeIntervalSince1970: fireDate)),
        attributes: attributes)
    let alarm = try await AlarmManager.shared.schedule(id: UUID(), configuration: configuration)
    return alarm.id.uuidString.lowercased()
}
```

- The alarm is alert-only: no countdown, no paused presentation, no widget extension and no Live Activity. The app has one target less to build and to sign, and the lock screen shows nothing until the alarm alerts; the countdown lives in the app.
- The alert uses the non-deprecated initializer, because the build has zero warnings.
- There is no secondary button and no intent: the system draws the stop control and handles it.
- `title` is the string of `Timers.alarmTitle(stepTitle:recipeTitle:)` and arrives in the plan as it is. The interpolation makes a dynamic text out of it; whether it shows unchanged is `confirm` (§8).
- `fireDate` is the plan's `fireDate`, in seconds since 1970.
- The `Info.plist` has `NSAlarmKitUsageDescription` with a text that says why the app sets alarms. The App target's test checks that it is present and not empty (TESTING §5).
- The tint is the accent colour of the design system.

## 5. The alarm plan

`AlarmPlanner.plan(timers:now:system:authorization:)` (CORE-API §4.12) takes the timers, the clock, the alarms of the system and the permission, and returns the calls that make the alarms equal the timers. It makes no call itself.

### 5.1 Inputs

- `timers`: for each timer of the session, its step position, `endsAt`, `alarmId` and the title `Timers.alarmTitle(stepTitle:recipeTitle:)`.
- `system`: for each alarm in `AlarmManager.shared.alarms`, its id (lower-case) and its fixed date in seconds since 1970, or none when its schedule is not `.fixed`.
- `authorization`: `authorized`, `denied` or `notDetermined`, from `AlarmManager.shared.authorizationState`.
- `now`: the clock.

### 5.2 Meaning

- A timer is **running** while `endsAt` is after `now`, and **finished** from `endsAt` on. A timer that ends exactly now is finished.
- A timer **owns** the alarm named by its `alarmId` when the system holds that alarm and no timer with a lower step position already owns it. When two timers name one alarm, the lower step keeps it.
- A running timer that owns an alarm with a fixed date less than `Policy.alarmSyncToleranceSeconds` from `endsAt` is **in sync**: no call.
- Any other running timer gets its owned alarm cancelled (if it owns one) and, unless the permission is `denied`, a new alarm scheduled at `endsAt` with the timer's title. When the permission is `denied`, no alarm is scheduled and the `alarmId` the timer carries, if any, is forgotten.
- A finished timer keeps the alarm it owns, because that alarm is alerting or about to. When its `alarmId` names no alarm of the system, the `alarmId` is forgotten.
- Every alarm of the system that no timer owns is cancelled.
- `requestAuthorization` is the first call, and only when the permission is `notDetermined` and at least one alarm is to be scheduled. A plan that only cancels never asks.

The calls come in a fixed order: `requestAuthorization`, then `cancel` by id in ascending order, then `forget` by step position in ascending order, then `schedule` by step position in ascending order.

### 5.3 What the caller does with the calls

1. `requestAuthorization`: call `AlarmManager.shared.requestAuthorization()` and write the event `alarm.auth` with the answer. When the answer is not `authorized`, or the call throws, the caller drops every `schedule` call of the plan and forgets the `alarmId` of those timers: no alarm will exist, and the cooking screen shows the notice of §1.
2. `cancel`: `AlarmManager.shared.cancel(id:)` with `UUID(uuidString:)` of the id; write `alarm.cancel` with `ok` or the error. A cancel that throws is logged and does not stop the later calls.
3. `forget`: clear the `alarmId` of the timer at that step position in the store.
4. `schedule`: build and schedule the alarm as in §4, store the returned id on the timer at that step position, and write `alarm.schedule` with `ok`. When it throws (`maximumLimitReached` or any other error), write `alarm.schedule` with the error, leave the timer without an `alarmId`, and let the cooking screen say that the alarm could not be set. The later calls still run.

The calls are carried out in the order given, one after the other, and each failure is local: it never stops the other calls and never stops the timer.

### 5.4 When the plan is made

Every trigger below makes the plan again from the store and from the system; nothing is remembered between runs.

- a timer is started, gets `+1 min`, is removed or is dismissed, or a session ends or is discarded;
- the app becomes active;
- the stream `alarmUpdates` emits;
- the stream `authorizationUpdates` emits.

Runs never overlap. A trigger that arrives while a run is going does not start a second run at once: it marks the work as pending, and when the run ends one more run follows with fresh inputs, however many triggers came in between. The plan is idempotent: after its calls are carried out, the next plan made from the result is empty. This holds for the oracle in every scenario that was tried (20 000 random combinations of timers, system alarms and permissions, with the answer to a permission request drawn at random), and it keeps the chain of runs from going on for ever: the calls of one run make the streams of the system emit, that triggers the next run, and the next run finds everything in sync.

### 5.5 Cases

The cases below are generated from the oracle by `python3 tools/rules_reference.py --update-docs` and are the cases of the vectors `alarmPlan` of B-22. Never edit them by hand.

<!-- BEGIN GENERATED ALARM CASES (python3 tools/rules_reference.py --print-alarm-cases) -->

Times are epoch seconds. Alarm ids are written A1 = `00000000-0000-4000-9000-000000000001`, A2 = `00000000-0000-4000-9000-000000000002` and A9 = `00000000-0000-4000-9000-000000000009`. A plan lists its calls in the order they are made; `-` is an empty list.

| # | Case | Now | Running timers: step, endsAt, alarm id | System alarms: id, fire date | Permission | Plan |
|---|---|---|---|---|---|---|
| 1 | nothing running and nothing scheduled | 1000 | - | - | authorized | - |
| 2 | a new timer gets an alarm at endsAt | 1000 | step 2, 1480, none | - | authorized | 1. schedule step 2 at 1480: Cook the pasta · Tomato Pasta |
| 3 | an alarm at endsAt needs no call | 1000 | step 2, 1480, A1 | A1, 1480 | authorized | - |
| 4 | an alarm half a second off is in sync | 1000 | step 2, 1480, A1 | A1, 1480.5 | authorized | - |
| 5 | an alarm one second late is stale | 1000 | step 2, 1480, A1 | A1, 1481 | authorized | 1. cancel A1<br>2. schedule step 2 at 1480: Cook the pasta · Tomato Pasta |
| 6 | an alarm one second early is stale | 1000 | step 2, 1480, A1 | A1, 1479 | authorized | 1. cancel A1<br>2. schedule step 2 at 1480: Cook the pasta · Tomato Pasta |
| 7 | one minute added: the old alarm is replaced | 1258 | step 2, 1540, A1 | A1, 1480 | authorized | 1. cancel A1<br>2. schedule step 2 at 1540: Cook the pasta · Tomato Pasta |
| 8 | the alarm is gone from the system: scheduled again | 1000 | step 2, 1480, A1 | - | authorized | 1. schedule step 2 at 1480: Cook the pasta · Tomato Pasta |
| 9 | an alarm without a fixed date is replaced | 1000 | step 2, 1480, A1 | A1, no fixed date | authorized | 1. cancel A1<br>2. schedule step 2 at 1480: Cook the pasta · Tomato Pasta |
| 10 | an alarm that no timer names is cancelled | 1000 | - | A9, 2000 | authorized | 1. cancel A9 |
| 11 | a finished timer whose alarm is gone forgets its alarm id | 1500 | step 2, 1480, A1 | - | authorized | 1. forget the alarm id of step 2 |
| 12 | a finished timer whose alarm is still there is left alone | 1500 | step 2, 1480, A1 | A1, 1480 | authorized | - |
| 13 | a timer that ends exactly now is finished | 1480 | step 2, 1480, none | - | authorized | - |
| 14 | a timer that ends exactly now with a lost alarm forgets its alarm id | 1480 | step 2, 1480, A1 | - | authorized | 1. forget the alarm id of step 2 |
| 15 | half a second before the end the timer still runs | 1479.5 | step 2, 1480, none | - | authorized | 1. schedule step 2 at 1480: Cook the pasta · Tomato Pasta |
| 16 | two timers: one in sync, one new | 1000 | step 2, 1480, A1<br>step 5, 2200, none | A1, 1480 | authorized | 1. schedule step 5 at 2200: Sauté · Lentil Soup |
| 17 | schedules are made in step order | 1000 | step 5, 2200, none<br>step 2, 1480, none | - | authorized | 1. schedule step 2 at 1480: Cook the pasta · Tomato Pasta<br>2. schedule step 5 at 2200: Sauté · Lentil Soup |
| 18 | cancels by id come before schedules | 1000 | step 1, 1300, none | A9, 5000<br>A2, 6000 | authorized | 1. cancel A2<br>2. cancel A9<br>3. schedule step 1 at 1300: Cook the pasta · Tomato Pasta |
| 19 | two timers name one alarm: the lower step keeps it | 1000 | step 2, 1480, A1<br>step 5, 2200, A1 | A1, 1480 | authorized | 1. schedule step 5 at 2200: Sauté · Lentil Soup |
| 20 | a finished and a running timer, both alarms in sync | 1500 | step 2, 1480, A1<br>step 5, 2200, A2 | A1, 1480<br>A2, 2200 | authorized | - |
| 21 | two timers of one recipe | 1000 | step 2, 1300, none<br>step 3, 2800, none | - | authorized | 1. schedule step 2 at 1300: Sauté · Lentil Soup<br>2. schedule step 3 at 2800: Add lentils & broth · Lentil Soup |
| 22 | denied: nothing is scheduled | 1000 | step 2, 1480, none | - | denied | - |
| 23 | denied: a stale alarm is cancelled and its alarm id forgotten | 1000 | step 2, 1540, A1 | A1, 1480 | denied | 1. cancel A1<br>2. forget the alarm id of step 2 |
| 24 | denied: cancels first, then forgets by step | 1000 | step 5, 2200, A2<br>step 2, 1540, A1 | A1, 1480<br>A9, 7000 | denied | 1. cancel A1<br>2. cancel A9<br>3. forget the alarm id of step 2<br>4. forget the alarm id of step 5 |
| 25 | not asked yet: ask first, then schedule | 1000 | step 2, 1480, none | - | notDetermined | 1. request the permission<br>2. schedule step 2 at 1480: Cook the pasta · Tomato Pasta |
| 26 | not asked yet and nothing to schedule: no question | 1000 | - | - | notDetermined | - |
| 27 | not asked yet and only a cancel: no question | 1000 | - | A9, 2000 | notDetermined | 1. cancel A9 |

The title of an alarm is the step title, ` · `, the recipe title:

| Step title | Recipe title | Alarm title |
|---|---|---|
| Cook the pasta | Tomato Pasta | Cook the pasta · Tomato Pasta |
| Sauté | Lentil Soup | Sauté · Lentil Soup |
| Add lentils & broth | Lentil Soup | Add lentils & broth · Lentil Soup |
| Simmer | Vegetable Curry | Simmer · Vegetable Curry |

<!-- END GENERATED ALARM CASES -->

## 6. What goes wrong and what the app does

| What goes wrong | What the app does | Event |
|---|---|---|
| The permission is `denied`, or the request throws | no alarm is scheduled; the timers run in the app; the cooking screen shows the notice, with the way to the system settings; when the app becomes active again the plan is made again, so a permission that was granted meanwhile schedules the alarms of the running timers | `alarm.auth` with the word read from `authorizationState` |
| `schedule` throws `maximumLimitReached` or another error | that timer has no alarm; the other timers are not affected; the cooking screen says the alarm could not be set and that the countdown is exact | `alarm.schedule` with the error domain, a colon and the error code |
| `cancel` throws | ignored; if the alarm is still there at the next plan, it is cancelled again | `alarm.cancel` with the error domain, a colon and the error code |
| The alarm of a running timer is gone from the system | the next plan schedules it again (the case "the alarm is gone from the system") | `alarm.schedule` |
| The app starts after a timer ended | the timer reads `Time's up`; its alarm stays until the system drops it; then the `alarmId` is forgotten | `timer.finish` is written when the app sees a timer reach zero |
| A session is discarded by the six-hour rule | its timers go with it and the next plan cancels their alarms | `cook.discard` |

The detail of an error event is the domain of the error, a colon and its code, read as `(error as NSError).domain` and `.code`, then cut and cleaned by B-26's detail rule. The list of event codes is in `03-ENGINEERING/FIELD-QUALITY.md`.

## 7. What cannot be promised

- **A late alarm.** A thread of Apple's developer forum reports alarms from AlarmKit that rang 20 seconds to over 4 minutes late on a locked iOS 26 phone. That is a report and not a verified fact, and Apple's pages say nothing about delivery times. The app shows the exact countdown in any case, and the owner's guide says that the alarm is the system's. `confirm` on a device (TESTING §8).
- **The number of alarms.** The system has a maximum and Apple does not give it. A recipe with a timer in each step is far below any plausible limit, and `maximumLimitReached` is handled (§6).
- **A phone that is off, or an app that is force-quit.** An alarm belongs to the system, so it should ring with the app closed, but the pages do not say what a force-quit or a restart does to it. `confirm` on a device.
- **A clock set by hand** (§2).

## 8. To confirm

Each item is `confirm` until the step named in the last column has run.

| Item | What is not known | Settled by |
|---|---|---|
| Configuration initializer | the parameter set of `AlarmManager.AlarmConfiguration` that compiles with `countdownDuration: nil` and a fixed schedule: Apple's `Alarm` page passes `countdownDuration`, `schedule`, `attributes`, `secondaryIntent` and `sound`, the article passes `stopIntent` and `secondaryIntent` and no `sound` | the first build of the alarm service |
| Title text | that `LocalizedStringResource("\(title)")` shows the title unchanged | the first build, then a device |
| Alert-only alarm | that an alarm without countdown presentation alerts reliably without a widget extension | a device (TESTING §8) |
| Force-quit and restart | that an alarm still rings after the app was force-quit or the phone restarted | a device |
| Alarm in the foreground | what the system shows at the fire time while the app is open | a device |
| Alerting alarm | whether `cancel(id:)` ends an alarm in the state `alerting`, or `stop(id:)` is needed; until then the caller calls `cancel` and, when the alarm is still in `alarms` after the next read and its state is `alerting`, `stop` | a device |
| `alarms` | that `AlarmManager.shared.alarms` lists an alarm in the state `alerting` | a device |
| Alarm limit | the maximum number of alarms | a device, or Apple's documentation when it says |
