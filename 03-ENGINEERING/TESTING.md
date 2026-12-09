# Testing

The tests are the proof that the app is right: the owner does not read Swift, and OpenCode writes all of it. This document fixes the test layers, the rules every test follows, the harness that runs the rule vectors against the Swift code, and the checks that only a phone can make. What each task's tests are is in its `Done when`: for Core in `03-ENGINEERING/CORE-API.md` §6, for every other task in its task card and in the acceptance lists of `01-PRODUCT/SURFACE-SPECS.md`.

**Authority.** The rules are proved by `03-ENGINEERING/fixtures/rules-vectors.json`, which `tools/rules_reference.py` writes from the rules of `01-PRODUCT/BUSINESS-RULES.md`. A fixture file is never edited by hand, never skipped and never loosened. When a vector and the Swift disagree, the Swift is wrong (CORE-API).

## 1. Layers

Each layer has its own test target, named after the layer, and a test target never imports a layer above its own (the layers are in `03-ENGINEERING/ARCHITECTURE.md`).

| Layer | Test target | Library | What it proves |
|---|---|---|---|
| Core | `FoodSafeCoreTests` | Swift Testing | every rule and type of CORE-API: the vectors (§3) and the hand tests of CORE-API §6 |
| Data | `FoodSafeDataTests` | Swift Testing | storage: a row, an outcome event, a cooking session and a setting survive a save and a load without losing a digit; a store that cannot open is reported, never hidden |
| Services | `FoodSafeServicesTests` | Swift Testing | the code that calls the system (alarms, notifications, calendar, diagnostics, mail) carries out the plans of Core and survives a refusal or an error of the system, tested through fakes (§4) |
| Features | `FoodSafeFeaturesTests` | Swift Testing | the model of each screen: what it shows and what it does in each state of its surface spec |
| App | `FoodSafeAppTests` | Swift Testing | the app bundle: the content loads, every picture and font resolves, no permission is asked for that the app does not use (§5) |
| UI | `FoodSafeUITests` | XCTest | the real app on a simulator: the main flows, the labels that VoiceOver reads, the accessibility audit (§6) |

Both libraries may sit in one target and even in one file (Apple's migration guide, read on `2026-12-02`). The UI target uses XCTest because `XCUIApplication` and its audit are XCTest API.

## 2. Rules for every test

1. **Fixed inputs.** A test reads no real clock, calendar, locale, time zone, random number or network, and no file outside its own temporary folder. Core takes `today` and `now` as arguments (C-6); the layers above take a clock and a calendar through a seam, and the test supplies fixed ones. The fixed day of the fixtures is `2026-04-18`.
2. **No waiting.** A test never sleeps and never waits for real time: it moves a fake clock forward or awaits the call. For an event that arrives later, Swift Testing has `confirmation`, which records an issue when the event does not come (migration guide).
3. **Independent.** Swift Testing runs tests in parallel by default (parameterized guide), so a test shares no state with another. A suite that has to share a store or a fake is marked `.serialized` (migration guide), with the reason in a comment.
4. **Literal expectations.** The expected value is a literal, a vector, or a row of a table of this kit. A test never computes its expectation with the code under test or with a copy of its logic.
5. **No trap.** A test uses `try #require(...)` where it would force-unwrap, and never `!`, `try!` or an unchecked index: a trap kills the test process and hides every later result.
6. **One library per test.** A Swift Testing test uses `#expect`, `#require` and `Issue.record`; an XCTest test uses the XCTAssert family. Neither calls the assertions of the other: on a toolchain below 6.4 the default interoperability mode is `none`, which ignores the issue of the other library, so the test would pass when it should fail (migration guide).
7. **Main actor.** Swift Testing runs a test function on an arbitrary task, where XCTest runs a synchronous test method on the main actor (migration guide). A test of main-actor code is marked `@MainActor`.
8. **Names carry the id.** The display name of a test starts with the id of what it proves: `@Test("B-05 300 g in a recipe for 3, cooked for 4")`; a hand test uses `I-nn` or the acceptance id of its surface. A search for an id finds the rule, its code (C-9) and its test.
9. **Numbers within a tolerance.** Swift Testing has no counterpart of `XCTAssertEqual(_:_:accuracy:)` (migration guide). A test that needs a tolerance writes `abs(actual - expected) <= tolerance` with the tolerance of this document; the only one is the `fill` tolerance of §3.4. Apple points to swift-numerics for this, which the app does not use.
10. **A failing test is never loosened.** The code is fixed, not the test, the vector or the tolerance. If a vector seems wrong, the agent writes the case, the line of the oracle and the Swift result in `05-PLAN/QUESTIONS.md` and leaves that task not done.
11. **Test code obeys the coding standards.** The same language mode and zero warnings (`03-ENGINEERING/CODING-STANDARDS.md`).

## 3. The rules harness (Core)

### 3.1 Shape

The test target holds the support files of CORE-API §5 (`Fixtures.swift`, `JSONValue.swift`, `VectorText.swift`) and one parameterized test for each rule that has vectors (each key of `rules` in the file). Each element of the argument collection is run as a test case of its own (parameterized guide), so a failure names its vector. The guide allows `try` and `await` in the `arguments:` expression, so a file that cannot be loaded is reported as an error of the test, not as a crash.

```swift
struct Vector: Sendable {
    let rule: String, name: String, input: JSONValue, expected: JSONValue
    var label: String { "\(rule) \(name)" }
}

@Test("B-01 days left", arguments: try Fixtures.vectors(of: "B-01"))
func b01(_ vector: Vector) throws {
    let expiry = try vector.day("expiry")
    let today = try vector.day("today")
    let want = try vector.expected.int()
    #expect(Expiry.daysLeft(expiry: expiry, today: today) == want, "\(vector.label)")
}
```

The snippet shows the shape and is not final code. `JSONValue` has the strict accessors `int()`, `double()`, `string()`, `bool()`, `array()`, `object()`, `isNull` and `subscript(_ key: String)`; each throws when the value has another case, so a vector with a value of the wrong type is a failure, never a coercion. Three tests guard the harness itself:

- the file has `schema` 1;
- the rule ids of the file equal the rule ids that the harness handles, and each has at least one vector, so a rule that is added to the file later cannot be ignored;
- a `kind` that a rule's test does not know records an issue (`default:` of the `switch`), so no vector is skipped silently.

### 3.2 Reading a vector

- **Day.** A day text is read with `CalendarDay(iso:)`. `today` is the vector's own `today`, or the `today` of the file when the vector has none.
- **Kitchen.** `kitchen` names a key of `kitchens.json` (`K1`, `K2`, ...); its rows are read as below.
- **Row.** `id` as it is; `ingredientId` (text or `null`); `quantity` and `startingQuantity` with `parseDecimal`; `unit` and `zone` by raw value; `expiryDate` with `CalendarDay(iso:)`; `expiryIsEstimate` is `isEstimate`; `addedAt` (a UTC instant such as `2026-04-10T08:01:00Z`) becomes epoch seconds by integer arithmetic on `CalendarDay.dayNumber`, with no `Date` and no formatter; `name` is `customName` when `ingredientId` is `null`, and otherwise the catalog name of the ingredient in the vector's content. `notes` is ignored (no rule reads it).
- **Content.** The vector's `content` when it has one, else the content of `c1.json`. `c1.json` is read with `ContentBundle.decode`; an inline content is read with `ContentBundle.parse`, because two of the five inline contents break I-10 on purpose (a swap cluster without factors, which B-08 needs). A separate test reads the five with `decode`: three load, two throw `missingFactor` (CORE-API §6).
- **Recipe.** `recipeId` names a recipe of the content. The B-16 vectors give `lines` and `baseServings` instead: the harness builds a recipe from them with the title `Vector`, `totalMinutes` 1 and one step (title `Step`, instruction `Step`, picture id `step.vector`, no ingredients, no timer).
- **Enumerations.** By raw value. A raw value that does not exist fails the vector.
- **Numbers.** Amounts and quantities are strings read with `parseDecimal`; every other number is a JSON number read through `JSONValue`. A JSON `true` or `1.5` where an integer is expected fails the vector. The one lenient reading is a field of the `report` object of B-25 (§3.3): a value of the wrong type there is `nil`, because the vectors test exactly that.
- **Instants of B-18.** A text such as `2026-04-03T00:00:00` has no zone: the harness takes its first ten characters as the day and converts nothing.

### 3.3 Which call each vector tests

`kind` is the field of the vector's `input`; `–` means the vector has none. Every symbol is the one of CORE-API §4. `rows`, `today`, `content` and `servings` are read as in §3.2.

| Rule | Kind | Call | Compared with `expected` |
|---|---|---|---|
| B-01 | – | `Expiry.daysLeft(expiry:today:)` | the integer |
| B-02 | – | `Expiry.isInAlert`, `Expiry.badge(daysLeft:)` (raw value), `Expiry.isInExpiringCard` | `alert`, `badge` (`null` is no badge), `expiringSoonCard` |
| B-03 | `expLine` | `Expiry.expiryText(daysLeft:isEstimate:)`, `isEstimate` from `estimate` | the text |
| B-03 | `expiresIn` | `Expiry.expiresInText(daysLeft:isEstimate:)` | the text |
| B-05 | `text` | `Amounts.amountText(_:unit:)` of `Amounts.scaled(amount, servings:, base: baseServings)` | the text |
| B-05 | `displayed` | `Amounts.displayed(_:unit:)` of the same scaled amount | the number |
| B-06 | `comparable` | `Amounts.isComparable(a, b)` | the Boolean |
| B-06 | `convert` | `Amounts.convert(quantity, from:, to:)` | the number |
| B-07 | `kitchen` | `Availability.isAvailable(ingredientId:amount:unit:rows:today:)` with `amount` as it is | the Boolean |
| B-07 | `rows` | the same call with `Amounts.scaled(line.amount, servings:, base: baseServings)` | the Boolean |
| B-08 | `kitchen`, `inline` | `Matching.match(_:servings:rows:content:today:)`, then `statuses` as `vectorText`, `tier` (raw value or `nil`), `rescued.count`, `Matching.statusLine(_:content:)` | `lines`, `tier`, `rescueCount`, `statusLine` |
| B-09 | `kitchen`, `inline` | `Matching.suggestions(content:rows:today:servings:)` with an empty dictionary; the recipe ids in order | the list |
| B-09 | `tierTitles` | for each of `MatchTier.allCases`, `Matching.tierTitle(_:)` | the list of `tier` and `title` |
| B-09 | `tierTab` | `Matching.tierTabText(_:count:)` | the text |
| B-10 | – | `Substitution.amount(of:servings:base:substituteId:content:)` with `servings` 1, `base` 1 and a required line of `fromIngredientId`, `amount`, `fromUnit` | `amount` as a number and `unit`; `null` is `nil` |
| B-11 | – | `StockRules.state(quantity:startingQuantity:)` (raw value) | the text or `null` |
| B-12 | `order`, `orderRows` | `StockRules.sorted(_:today:)`, the row ids in order | the list |
| B-12 | `search` | `StockRules.search(_:text:zone:)`, the row ids; a `zone` of `null` is `nil` | the list |
| B-16 | – | `Cooking.propose(recipe:servings:swaps:rows:content:today:)`, then `Cooking.apply(_:presenceOn:to:today:)`, and `Cooking.stockLine(for:rows:today:)` of each proposal with the rows as they were before | `proposals`, `after`, `events` (below) |
| B-17 | `kitchen`, `rows` | `DailyReminder.requests(rows:today:nowMinute:reminderMinute:)` with `nowMinuteOfDay` and `reminderMinuteOfDay` | the list of `identifier`, `title`, `body` |
| B-17 | `defaults` | `Policy.defaultReminderMinute` | `reminderMinuteOfDay` |
| B-18 | – | `Outcomes.tally(_:today:)` | `usedInTime`, `thrownAway` |
| B-20 | – | `StarterList.row(for:today:id:addedAt:)` (any id and instant) | `quantity`, `startingQuantity`, `unit`, `zone`, `expiryDate`, `expiryIsEstimate` |
| B-21 | `cookNext`, `cookNextRows` | `HomeRules.cookNext(_:)` of `Matching.suggestions(...)`, then `HomeRules.cookNextLine(_:content:)` | `null`, or `recipeId` and `line` |
| B-21 | `counts` | `HomeRules.counts(rows:today:)` | `alertCount`, `alertRows`, `expiringSoon`, `lowStock`, `almostEmpty` |
| B-22 | `idle` | `Timers.idleText(seconds:)` | the text |
| B-22 | `reading` | `Timers.start(now: startedAt, seconds: durationSeconds)`, `plusMinute` as many times as `plusMinutes`, then `remaining`, `label` and `fill` at `now` | `remaining` and `label` exactly, `fill` within the tolerance of §3.4 |
| B-22 | `discard` | `Timers.isSessionDiscarded(now:lastTouchedAt:timerEnds:)` with `[timerEndsAt]`, or `[]` when it is `null` | the Boolean |
| B-22 | `alarmTitle` | `Timers.alarmTitle(stepTitle:recipeTitle:)` | the text |
| B-22 | `alarmPlan` | `AlarmPlanner.plan(timers:now:system:authorization:)`; a call is written as `op` (`requestAuthorization`, `cancel`, `forget`, `schedule`) with `id`, or `stepPosition`, or `stepPosition`, `fireDate`, `title` | the list of calls |
| B-23 | – | `ShareText.text(recipe:servings:shown:content:)` | the text or `null` |
| B-24 | – | `StepperRules.up(_:unit:)` and `StepperRules.down(_:unit:)` | `up` and `down` as numbers; `null` is `nil` |
| B-25 | `fact`, `note` | `ProblemReport.factText(_:)`, `ProblemReport.noteText(_:)`; `raw` is a text or `null` | the text |
| B-25 | `attachment` | `ProblemReport.attachmentPlan(sizes:limit:)` | `state` (raw value), `files`, `bytes` |
| B-25 | `limits` | `Policy.reportAttachmentMaxBytes`, `ReportChannel.allCases`, `Policy.reportEventLines`, `Policy.reportFactMax`, `ProblemReport.firstLine`, `Policy.reportNoteMax`, `PermissionState.allCases` (raw values) | `attachmentMaxBytes`, `channels`, `eventLines`, `factMax`, `firstLine`, `noteMax`, `permissionWords` |
| B-25 | `report` | `ProblemReport.build(_:)` of a `ReportRecord` read from `report` | `text` |
| B-26 | `utc` | `EventLog.utcText(epoch:)` | the text |
| B-26 | `detail` | `EventLog.detailText(_:)` | the text |
| B-26 | `eventLine` | `EventCode(rawValue: code)`; when it is `nil` the expected value is `null`, otherwise `EventLog.line(epoch:code:detail:)` | the text or `null` |
| B-26 | `eventCodes` | `EventCode.allCases` (raw values) | the list |
| B-26 | `logKeep` | `EventLog.keep(_:newest:)` with `max` | the list |
| B-26 | `limits` | `Policy.eventDetailMax`, `Policy.logMaxLines` | `detailMax`, `logMaxLines` |
| B-27 | `search` | `AddPicker.search(_:in:)` | the ingredient ids in order |
| B-27 | `category` | `AddPicker.category(_:in:)` | the ingredient ids in order |
| B-27 | `custom` | `AddPicker.customName(for:in:)` | the text or `null` |
| B-27 | `about` | `AddPicker.aboutText(shelfDays:)` | the text |
| B-27 | `owned` | `AddPicker.youHave(rows:ingredientId:)` | the text or `null` |

**B-16 in detail.** `swaps` is a list of `ingredientId` and `substituteId` pairs; the harness makes it the dictionary of `Cooking.propose`. `presenceOn` is the set of row ids. A proposal is compared on `line` (its `lineIndex`), `kind`, `unit`, `amount` as a number, and `youHave` (the stock line); an `amount` of `null` stands for a presence proposal, which the harness expects to have kind `presence` and amount 0. `after` lists `id`, `quantity`, `startingQuantity`, `unit` of the rows in order. An event is compared on `outcome`, `source`, `ingredientId`, `quantity` as a number, `unit` and `daysLeftAtEvent`.

**B-25 `report` in detail.** The record is read field by field from the JSON object. A text field is the text; `channel`, `notifications` and `alarms` are read by raw value, and a word that is not in the list is `nil`; an integer field (`tzOffsetMinutes`, `reminderMinute`, `freeMB`, `items`) is the number when the JSON value is an integer and `nil` when it is a boolean or a fraction, which the types of `ReportRecord` cannot hold; `reduceMotion` and `lowPower` are Booleans; `diagnosticSizes` and `eventLines` are lists. A missing key is `nil`, or empty for the two lists. That `nil` reads `unknown` is B-25's rule and the test of it.

### 3.4 Comparing

- Text, integers, Booleans and lists are compared exactly, and a list in order: every order of the rules is total.
- A JSON `null` is `nil`; a missing optional is not a `null`.
- A decimal that the vector writes as a text (`displayed`, `convert`, B-10, B-16, B-24) is compared as a number: `parseDecimal(expected) == actual`, so `"2"` equals `2.00`.
- Seconds are `Double` (C-2): `remaining` and everything else is compared exactly, and `fill` with the absolute tolerance of 0.000000001 given in B-22.
- Each test compares the whole value (an object, a list) in one `#expect`, so a failure shows both sides, and its comment is `vector.label`.

### 3.5 What the vectors prove, and what they do not

They prove that the Swift gives the answers of the oracle on every case the oracle lists, and that every threshold of the policy table is pinned (§7). They do not prove that the oracle says what the product wants: that is the work of the hand-checked cases inside the oracle, of the worked examples of BUSINESS-RULES and of the owner's reading of the rules. A rule that BUSINESS-RULES changes is changed in the oracle first, the fixtures are generated again, and the Swift follows the vectors.

### 3.6 Fixtures

The fixture files in the test target are byte copies of `03-ENGINEERING/fixtures/`. CI runs `python3 -I tools/rules_reference.py --check <the folder of the copy>`, which fails when a file is missing or differs from a fresh run of the oracle. The tables below are generated from the oracle by `python3 tools/rules_reference.py --update-docs` and are never edited by hand.

<!-- BEGIN GENERATED FIXTURES (python3 tools/rules_reference.py --print-fixtures) -->

Fixed test date: `2026-04-18`. Row ids are `00000000-0000-4000-8000-` followed by the number `#` padded to twelve digits.

#### K1: the six rows of mockup 04 plus Ground Beef and Mozzarella Cheese; every quantity equals its starting quantity

| # | Ingredient id | Name | Quantity | Starting | Unit | Zone | Expiry | Days left |
|---|---|---|---|---|---|---|---|---|
| 1 | `tomato` | Tomatoes | 500 | 500 | g | fridge | `2026-04-20` | 2 |
| 2 | `egg` | Eggs | 6 | 6 | pcs | fridge | `2026-04-23` | 5 |
| 3 | `spinach` | Spinach | 250 | 250 | g | fridge | `2026-04-19` | 1 |
| 4 | `pasta` | Pasta | 500 | 500 | g | pantry | `2026-10-15` | 180 |
| 5 | `olive-oil` | Olive Oil | 1 | 1 | L | pantry | `2027-04-18` | 365 |
| 6 | `chicken` | Chicken Breast | 400 | 400 | g | fridge | `2026-04-21` | 3 |
| 7 | `ground-beef` | Ground Beef | 300 | 300 | g | fridge | `2026-04-19` | 1 |
| 8 | `mozzarella` | Mozzarella Cheese | 125 | 125 | g | fridge | `2026-04-20` | 2 |

#### K2: K1 with Tomatoes at 4 days left and six reduced quantities (the kitchen of the Home examples)

| # | Ingredient id | Name | Quantity | Starting | Unit | Zone | Expiry | Days left |
|---|---|---|---|---|---|---|---|---|
| 1 | `tomato` | Tomatoes | 500 | 500 | g | fridge | `2026-04-22` | 4 |
| 2 | `egg` | Eggs | 2 | 6 | pcs | fridge | `2026-04-23` | 5 |
| 3 | `spinach` | Spinach | 250 | 250 | g | fridge | `2026-04-19` | 1 |
| 4 | `pasta` | Pasta | 200 | 500 | g | pantry | `2026-10-15` | 180 |
| 5 | `olive-oil` | Olive Oil | 0.4 | 1 | L | pantry | `2027-04-18` | 365 |
| 6 | `chicken` | Chicken Breast | 100 | 400 | g | fridge | `2026-04-21` | 3 |
| 7 | `ground-beef` | Ground Beef | 50 | 300 | g | fridge | `2026-04-19` | 1 |
| 8 | `mozzarella` | Mozzarella Cheese | 20 | 125 | g | fridge | `2026-04-20` | 2 |

#### K3: exactly the six rows of mockup 04, for the look of the row

| # | Ingredient id | Name | Quantity | Starting | Unit | Zone | Expiry | Days left |
|---|---|---|---|---|---|---|---|---|
| 1 | `tomato` | Tomatoes | 500 | 500 | g | fridge | `2026-04-20` | 2 |
| 2 | `egg` | Eggs | 6 | 6 | pcs | fridge | `2026-04-23` | 5 |
| 3 | `spinach` | Spinach | 250 | 250 | g | fridge | `2026-04-19` | 1 |
| 4 | `pasta` | Pasta | 500 | 500 | g | pantry | `2026-10-15` | 180 |
| 5 | `olive-oil` | Olive Oil | 1 | 1 | L | pantry | `2027-04-18` | 365 |
| 6 | `chicken` | Chicken Breast | 400 | 400 | g | fridge | `2026-04-21` | 3 |

#### K5: Tomato Pasta complete; only soy sauce is missing for Chicken Stir-fry

| # | Ingredient id | Name | Quantity | Starting | Unit | Zone | Expiry | Days left |
|---|---|---|---|---|---|---|---|---|
| 1 | `pasta` | Pasta | 500 | 500 | g | pantry | `2027-04-18` | 365 |
| 2 | `tomato` | Tomatoes | 450 | 450 | g | fridge | `2027-04-18` | 365 |
| 3 | `olive-oil` | Olive Oil | 1 | 1 | L | pantry | `2027-04-18` | 365 |
| 4 | `garlic` | Garlic | 2 | 2 | pcs | pantry | `2027-04-18` | 365 |
| 5 | `basil` | Basil | 20 | 20 | g | fridge | `2027-04-18` | 365 |
| 6 | `salt` | Salt | 500 | 500 | g | pantry | `2027-04-18` | 365 |
| 7 | `pepper` | Pepper | 50 | 50 | g | pantry | `2027-04-18` | 365 |
| 8 | `chicken` | Chicken Breast | 400 | 400 | g | fridge | `2027-04-18` | 365 |
| 9 | `rice` | Rice | 500 | 500 | g | pantry | `2027-04-18` | 365 |
| 10 | `broccoli` | Broccoli | 300 | 300 | g | fridge | `2027-04-18` | 365 |

#### K6: Lentil Soup is possible only by swapping chicken for lentils

| # | Ingredient id | Name | Quantity | Starting | Unit | Zone | Expiry | Days left |
|---|---|---|---|---|---|---|---|---|
| 1 | `lentil` | Lentils | 500 | 500 | g | pantry | `2027-04-18` | 365 |
| 2 | `onion` | Onion | 2 | 2 | pcs | pantry | `2027-04-18` | 365 |
| 3 | `carrot` | Carrots | 4 | 4 | pcs | fridge | `2027-04-18` | 365 |
| 4 | `vegetable-broth` | Vegetable Broth | 1000 | 1000 | ml | pantry | `2027-04-18` | 365 |
| 5 | `salt` | Salt | 500 | 500 | g | pantry | `2027-04-18` | 365 |
| 6 | `pepper` | Pepper | 50 | 50 | g | pantry | `2027-04-18` | 365 |

#### K7: the cook-and-deduct kitchen: garlic is held in pcs while the recipe asks cloves

| # | Ingredient id | Name | Quantity | Starting | Unit | Zone | Expiry | Days left |
|---|---|---|---|---|---|---|---|---|
| 1 | `pasta` | Pasta | 500 | 500 | g | pantry | `2026-05-13` | 25 |
| 2 | `tomato` | Tomatoes | 450 | 450 | g | fridge | `2026-05-13` | 25 |
| 3 | `olive-oil` | Olive Oil | 1 | 1 | L | pantry | `2026-05-13` | 25 |
| 4 | `garlic` | Garlic | 1 | 1 | pcs | pantry | `2026-05-13` | 25 |
| 5 | `basil` | Basil | 20 | 20 | g | fridge | `2026-05-13` | 25 |
| 6 | `salt` | Salt | 500 | 500 | g | pantry | `2026-05-13` | 25 |
| 7 | `pepper` | Pepper | 50 | 50 | g | pantry | `2026-05-13` | 25 |

#### K8: K5 without pepper and without basil: Tomato Pasta misses one required line and one optional line; Chicken Stir-fry is still Ready Now

| # | Ingredient id | Name | Quantity | Starting | Unit | Zone | Expiry | Days left |
|---|---|---|---|---|---|---|---|---|
| 1 | `pasta` | Pasta | 500 | 500 | g | pantry | `2027-04-18` | 365 |
| 2 | `tomato` | Tomatoes | 450 | 450 | g | fridge | `2027-04-18` | 365 |
| 3 | `olive-oil` | Olive Oil | 1 | 1 | L | pantry | `2027-04-18` | 365 |
| 4 | `garlic` | Garlic | 2 | 2 | pcs | pantry | `2027-04-18` | 365 |
| 6 | `salt` | Salt | 500 | 500 | g | pantry | `2027-04-18` | 365 |
| 8 | `chicken` | Chicken Breast | 400 | 400 | g | fridge | `2027-04-18` | 365 |
| 9 | `rice` | Rice | 500 | 500 | g | pantry | `2027-04-18` | 365 |
| 10 | `broccoli` | Broccoli | 300 | 300 | g | fridge | `2027-04-18` | 365 |

#### C1: the catalog

| Id | Name | Category | Unit | Zone | Shelf days | Default quantity | Starter | Cluster |
|---|---|---|---|---|---|---|---|---|
| `tomato` | Tomatoes | vegetables | g | fridge | 7 | 500 | yes | none |
| `spinach` | Spinach | vegetables | g | fridge | 5 | 250 | yes | none |
| `onion` | Onion | vegetables | pcs | pantry | 21 | 3 | yes | none |
| `carrot` | Carrots | vegetables | pcs | fridge | 21 | 5 | yes | none |
| `broccoli` | Broccoli | vegetables | g | fridge | 7 | 300 | no | none |
| `potato` | Potatoes | vegetables | g | pantry | 30 | 1000 | yes | none |
| `garlic` | Garlic | vegetables | pcs | pantry | 30 | 2 | yes | none |
| `egg` | Eggs | proteins | pcs | fridge | 28 | 6 | yes | none |
| `chicken` | Chicken Breast | proteins | g | fridge | 3 | 400 | yes | protein |
| `lentil` | Lentils | proteins | g | pantry | 365 | 500 | no | protein |
| `ground-beef` | Ground Beef | proteins | g | fridge | 2 | 300 | no | none |
| `mozzarella` | Mozzarella Cheese | dairy | g | fridge | 14 | 125 | no | none |
| `pasta` | Pasta | grains | g | pantry | 365 | 500 | yes | none |
| `rice` | Rice | grains | g | pantry | 365 | 500 | yes | none |
| `olive-oil` | Olive Oil | others | L | pantry | 365 | 1 | yes | none |
| `salt` | Salt | others | g | pantry | 730 | 500 | yes | none |
| `pepper` | Pepper | others | g | pantry | 730 | 50 | yes | none |
| `basil` | Basil | others | g | fridge | 7 | 20 | no | none |
| `soy-sauce` | Soy Sauce | others | ml | pantry | 365 | 250 | no | none |
| `coconut-milk` | Coconut Milk | others | ml | pantry | 365 | 400 | no | none |
| `vegetable-broth` | Vegetable Broth | others | ml | pantry | 365 | 1000 | no | none |

#### C1: the recipes (`*` marks an optional line)

| Recipe | Base servings | Minutes | Lines |
|---|---|---|---|
| Tomato Pasta (`tomato-pasta`) | 3 | 15 | 300 g `pasta`; 400 g `tomato`; 30 ml `olive-oil`; 2 cloves `garlic`; 10 g `basil` *; 1 g `salt`; 2 g `pepper` |
| Chicken Stir-fry (`chicken-stir-fry`) | 2 | 25 | 300 g `chicken`; 150 g `rice`; 200 g `broccoli`; 2 cloves `garlic`; 15 ml `olive-oil`; 30 ml `soy-sauce` * |
| Vegetable Curry (`vegetable-curry`) | 3 | 35 | 400 g `potato`; 300 g `tomato`; 1 pcs `onion`; 2 cloves `garlic`; 200 ml `coconut-milk` * |
| Lentil Soup (`lentil-soup`) | 4 | 40 | 200 g `chicken`; 1 pcs `onion`; 2 pcs `carrot`; 800 ml `vegetable-broth`; 2 g `salt`; 1 g `pepper` |

#### C1: the steps

| Recipe | # | Title | Timer (s) | Ingredient ids |
|---|---|---|---|---|
| `tomato-pasta` | 1 | Prep the ingredients | none | `garlic`, `tomato`, `basil` |
| `tomato-pasta` | 2 | Cook the pasta | 480 | `pasta`, `salt` |
| `tomato-pasta` | 3 | Warm the oil | none | `olive-oil` |
| `tomato-pasta` | 4 | Cook the garlic | none | `garlic` |
| `tomato-pasta` | 5 | Simmer the tomatoes | none | `tomato`, `salt` |
| `tomato-pasta` | 6 | Toss together | none | `pasta` |
| `tomato-pasta` | 7 | Season and serve | none | `pepper`, `basil` |
| `chicken-stir-fry` | 1 | Cook the rice | 720 | `rice` |
| `chicken-stir-fry` | 2 | Brown the chicken | none | `chicken`, `olive-oil` |
| `chicken-stir-fry` | 3 | Add the vegetables | none | `broccoli`, `garlic` |
| `chicken-stir-fry` | 4 | Finish | none | `soy-sauce`, `rice` |
| `vegetable-curry` | 1 | Prep vegetables | none | `potato`, `onion`, `tomato` |
| `vegetable-curry` | 2 | Soften the onion | none | `onion`, `garlic` |
| `vegetable-curry` | 3 | Simmer | 1500 | `potato`, `tomato`, `coconut-milk` |
| `lentil-soup` | 1 | Prep vegetables | none | `onion`, `carrot` |
| `lentil-soup` | 2 | Sauté | 300 | `chicken` |
| `lentil-soup` | 3 | Add lentils & broth | 1500 | `vegetable-broth` |
| `lentil-soup` | 4 | Season | none | `salt`, `pepper` |

#### C1: the swap cluster

| Cluster | Members in authored order |
|---|---|
| `protein` | `chicken`, `lentil` |

#### C2: the swap content that C1 cannot show (inline in the cases of B-08, B-10 and B-16; test content, never shipped)

| Id | Name | Unit | Cluster |
|---|---|---|---|
| `lemon` | Lemons | pcs | acid |
| `lime` | Limes | pcs | acid |
| `vinegar` | White Vinegar | ml | acid |
| `milk` | Milk | L | milk |
| `oat-drink` | Oat Drink | ml | milk |
| `garlic` | Garlic | pcs | garlic |
| `garlic-powder` | Garlic Powder | g | garlic |
| `pasta` | Pasta | g | none |
| `salt` | Salt | g | none |

| Cluster | Members in authored order |
|---|---|
| `acid` | `lemon`, `lime`, `vinegar` |
| `milk` | `milk`, `oat-drink` |
| `garlic` | `garlic`, `garlic-powder` |

| Swap factor (from, unit, to) | Meaning |
|---|---|
| `lemon`, `pcs`, `vinegar` | 1 pcs `lemon` = 15 ml `vinegar` |
| `lime`, `pcs`, `vinegar` | 1 pcs `lime` = 10 ml `vinegar` |
| `garlic`, `cloves`, `garlic-powder` | 1 cloves `garlic` = 0.5 g `garlic-powder` |

One recipe, `lemon-pasta` (2 servings, 20 minutes): 200 g `pasta`; 2 pcs `lemon`; 1 g `salt`. The factors are fixture numbers and make no cooking claim. A case that needs no factor uses the same content with the factor list empty (the situation that invariant I-10 forbids in shipped content).

<!-- END GENERATED FIXTURES -->

## 4. Data, Services and Features

What each task tests is in its card. Every task of these layers also obeys the following.

**Data.** A test opens a store that lives in memory only (`ModelConfiguration(isStoredInMemoryOnly: true)`, which exists from iOS 17, Apple's page read on `2026-12-02`), so a test leaves nothing on disk. Each test of a record checks that every field comes back equal, and that a decimal comes back with the digits it went in with (`0.97` is `0.97`). The rows of the fixture kitchens go in through the Data writer and come out as the `Row`s that the harness builds, equal field by field.

**Services.** Each system service sits behind a seam (a protocol) that has a fake in the test target: the alarm service, the notification service, the clock and calendar, the diagnostics source, the mail composer, the screen-awake switch. A fake records its calls in order, can be told to fail at any call, can be made to wait until the test releases it, and reports a permission as one of the three words of B-22 (`authorized`, `denied`, `notDetermined`). The alarm service has a test that feeds it the plans of `03-ENGINEERING/COOKING-TIMERS-AND-ALARMS.md` §5 and checks the calls the fake received, in order; a test where one call fails and the later ones still run; a test where the permission request is answered `denied` and the `schedule` calls are dropped and the alarm ids forgotten; and a test that carries out a plan on a fake system and checks that the next plan made from the result is empty (§5.4 of that document). The calendar has a test where the same instant gives different days in a time zone at UTC−11 and at UTC+14 (B-18).

**Field log.** For each code of the closed list in `03-ENGINEERING/FIELD-QUALITY.md` that a fake can provoke, a test provokes it and finds its line in the log; a code that only a device can provoke is in §8.

**Features.** A model is tested with fakes of the services and fixed data. A test checks the strings and the flags that the screen shows for each state its surface spec lists (empty, normal, error) and what each action does, through the model and not through the view. Features never read the clock: a test supplies a fixed one.

## 5. The app bundle

`FoodSafeAppTests` runs inside the app as its host. It checks:

1. the bundled content loads with `ContentBundle.decode` and has no error;
2. every art id of the content, and every art id that the app names in code, resolves to an image through the one function the app uses to load art;
3. every font of the type table loads: `UIFont(name:size:)` is not `nil` for each PostScript name (a wrong name silently falls back to the system font, so only this test finds it);
4. the keys of the app's `Info.plist` that end in `UsageDescription` are exactly `NSAlarmKitUsageDescription`, and its value is not empty: AlarmKit requires the key and cannot schedule an alarm when the value is empty (Apple's article "Scheduling an alarm with AlarmKit", read on `2026-12-02`); any other key means a permission that the privacy answers of `04-APP-STORE/` do not cover;
5. the bundle contains the privacy manifest that `04-APP-STORE/` describes.

## 6. UI tests and the accessibility audit

The app has a debug launch argument that starts it with fixed demo data, a fixed clock and fakes for the alarm and notification services, so that a UI test never meets a system permission dialog and never depends on the real date (the name of the argument is in `03-ENGINEERING/ARCHITECTURE.md`). The release build contains none of this.

- One UI test walks each main flow: the first launch to the starter picker and Home; adding an item; opening a recipe and cooking it with a timer to the completion screen; the settings. At each screen it calls `XCUIApplication.performAccessibilityAudit(for:_:)`. Apple says that the call audits the current screen the way Accessibility Inspector does, and that the test fails by itself when it finds an issue (Apple's article on accessibility audits, read on `2026-12-02`). The audit types of Accessibility Inspector on iOS are element description, hit region, contrast, element detection, clipped text, traits and Dynamic Type. An issue is never ignored in the closure; the code is fixed.
- A run of the same flows uses the largest accessibility text size, a second one has Bold Text on, and a third has Reduce Motion on, so that the three settings are tested on every screen of the flows. How the settings are given to the run is `confirm` (§9).
- The same article says that an audit without issues does not guarantee an accessible app and that VoiceOver has to be tried: that is the device check of §8.
- Every flow saves a screenshot of each screen as a CI artifact for the owner's eyes. A screenshot is never an assertion: no test compares pixels.

## 7. Do the tests have teeth?

A test suite that passes proves little if it would also pass with a wrong number in the code. The vectors were checked against the policy table of BUSINESS-RULES: the oracle was run once with each constant changed by one step, and its vectors were compared with the committed file. The table counts the vectors whose input is unchanged and whose expected value changes, so each of them fails for sure in a Swift code that takes the changed constant (more may fail; none fewer). After T-09, T-10 and T-10c pass, the agent repeats this on the Swift side for `alertMaxDays`, `kMissing`, `timerExtendSeconds` and `reportNoteMax`: change the constant in `Policy`, run the Core tests, see at least that many failures, and restore it. A count that is lower means the harness skips something.

| `Policy` constant | Changed to | Vectors that fail at least | In which rules |
|---|---|---|---|
| `alertMaxDays` | 3 | 14 | B-02 1, B-08 3, B-09 1, B-17 7, B-21 2 |
| `expiringSoonCardMaxDays` | 2 | 3 | B-02 1, B-21 2 |
| `soonBadgeMaxDays` | 4 | 1 | B-02 |
| `kMissing` | 2 | 3 | B-08 |
| `digestDays` | 13 | 1 | B-17 |
| `defaultReminderMinute` | 1081 | 1 | B-17 |
| `timerExtendSeconds` | 61 | 7 | B-22 |
| `sessionIdleSeconds` | 21601 | 1 | B-22 |
| `alarmSyncToleranceSeconds` | 2 | 2 | B-22 |
| `reportAttachmentMaxBytes` | 262145 | 2 | B-25 |
| `reportEventLines` | 41 | 2 | B-25 |
| `reportNoteMax` | 501 | 4 | B-25 |
| `reportFactMax` | 61 | 4 | B-25 |
| `logMaxLines` | 201 | 1 | B-26 |
| `eventDetailMax` | 65 | 3 | B-26 |
| `queryTrim` without the carriage return | the three other characters | 5 | B-12 2, B-27 3 |

The counts were measured on the committed vectors. A change to the vectors or to the oracle makes them stale, and whoever makes it measures again: run the oracle with one constant changed, compare its vectors with `fixtures/rules-vectors.json`, and count the vectors whose input is the same and whose expected value differs.

## 8. What only a phone can prove

CI cannot show these. They are checks of the owner on a TestFlight build, written as steps in `OWNER-FIELD-GUIDE.md`, and each result is recorded as a field note, never as a pass of CI.

| Check | Steps | Pass when |
|---|---|---|
| Alarm with the app closed | start a one-minute timer in a cooking step, lock the phone, wait; do it five times in a row | every alarm rings within 10 seconds of the end; each delay is written down, because the support forum reports alarms late by 20 seconds to over 4 minutes, or silent until the phone is tapped, on locked iOS 26 phones (`03-ENGINEERING/COOKING-TIMERS-AND-ALARMS.md` §7.1), and the in-app countdown is always the true one. One miss moves Q-01 to `owner-needed` |
| Alarm after a long wait | start a 15-minute timer, lock the phone and leave it untouched | the alarm rings within 10 seconds of the end |
| Two alarms close together | start a one-minute and a two-minute timer on two steps, lock the phone and do not touch it | both alarms alert; the report that a later alarm stays silent while an earlier one rings (845563) is not seen |
| Silent switch and Focus | repeat with the silent switch on, then with a Focus on | Apple's page says an alarm overrides both when necessary; this confirms it for this app |
| Permission refused | refuse the alarm permission, start a timer | the countdown still runs in the app and a notice says that the alarm will not ring |
| Daily reminder | set the reminder two minutes ahead with an item that expires today | the reminder arrives with the text of B-17; tapping it opens the app |
| Fonts | open Home, a recipe with a long step text, and cooking | all three fonts show; the lines of the tall font are not clipped; with Bold Text on the weights change |
| Large text | set the largest accessibility size and open every main screen | no text is cut off and every button can be pressed |
| VoiceOver | with the screen off, add an item, cook a recipe to the end | every control is announced with a meaningful name, in a sensible order |
| Reduce Motion | turn it on and use the app | the substitutes of `02-DESIGN/MOTION-AND-HAPTICS.md` replace the movement |
| Problem report | send a report from Settings on a phone with a mail account | the mail has the report text of FIELD-QUALITY and the diagnostics attached |
| Update over a previous build | install the new build over the old one with data in it | nothing is lost |

## 9. To confirm

Each item is `confirm` until the step named in the last column has run.

| Item | What is not known | Settled by |
|---|---|---|
| Test destination | the exact scheme name that `xcodebuild -list` prints for the Core package and the simulator name on the CI image | the first CI run, then `03-ENGINEERING/BUILD-ENVIRONMENT.md` |
| Vector as a test argument | that `Vector` needs to be `Sendable` and nothing else for `@Test(arguments:)` (the guide does not say) | the first build of T-09 |
| Snippets | that the code of this document compiles as written | the first build of T-09 |
| Audit API names | the Swift names of the audit types and of the issue closure of `performAccessibilityAudit(for:_:)`; Apple's article names the method, not its parameters | the first UI test run |
| Text size in a UI run | whether a launch argument sets the content size category, or whether the run needs `xcrun simctl ui <device> content_size` | the first UI test run |
| Fonts in the test host | that `UIFont(name:size:)` finds the registered fonts when the tests run inside the app | the first run of `FoodSafeAppTests` |
