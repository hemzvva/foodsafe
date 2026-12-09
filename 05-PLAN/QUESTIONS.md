# Questions and calls

Where the agent writes what it decided when the kit was silent, and what it challenges. The owner reads this file to see what changed and why. Newest entry last. Keep an entry short.

Format of an entry:

```text
### Q-nn <card> <short title>
Question or challenge: <one or two sentences; for a challenge the decision id, what is weak, the alternative, the evidence>
Chose: <what was built meanwhile>
Why: <one paragraph at most>
Would change if: <what would make the other choice better>
Status: open | settled | owner-needed
```

## Entries

| Id | Card | Question | Status |
|---|---|---|---|
| Q-01 | T-02, T-16 | A backup for a missed system alarm | open |
| Q-02 | T-01, T-12 | The system's glass tab bar on a flat paper app | open |
| Q-03 | T-00 | Package tests in the app scheme | settled |
| Q-04 | T-00 | One fixture source through a symlink | settled |
| Q-05 | T-00 | The skeleton's folders | settled |
| Q-06 | T-00, T-22 | The last uploaded build number in the release workflow | open |

### Q-01 T-02, T-16 A backup for a missed system alarm
Question or challenge: D-X-83 makes the system alarm the only alert of a timer. Developers report late, silent and lost AlarmKit alarms on iOS 26.0 to 27.0 that Apple has not said it fixed (`03-ENGINEERING/COOKING-TIMERS-AND-ALARMS.md` §7.1). A timer that does not ring is the one failure a cooking app cannot blame on the person. The alternative: also schedule a time-sensitive local notification at `endsAt` for each running timer, with the identifier `timer-` and the step position, removed when the timer is removed or when the app is open at zero.
Chose: the system alarm alone, behind a seam that leaves the notice a one-file addition. Nothing in Core changes, because the notice needs no plan: an identifier that is added again replaces the pending one.
Why: the rate for this app is unknown (the reports differ by a factor of a thousand) and the backup has costs the evidence does not remove: a second permission at the first timer, and two alerts when both work, because ending the notice at a stop needs code that does not always run (§7.3 of the alarms document). A phone test with the checks of TESTING §8 gives the first number for this app.
Would change if: one alarm in the checks of TESTING §8 is later than 10 seconds or silent, or a tester or a review reports a missed timer. Then the owner decides; the status is `owner-needed`. My recommendation then is to build it: the cost is one service and one permission, and the failure is the visible one.
Status: open

### Q-02 T-01, T-12 The system's glass tab bar on a flat paper app
Question or challenge: `02-DESIGN/COLOUR.md` rule 3 says no glass, and D-X-77 says the tab bar is the system's. On iOS 26 the system's tab bar and navigation bar are drawn in the glass material, so the two decisions meet in two bars (`02-DESIGN/DESIGN-SYSTEM.md` §5). The alternatives are the compatibility key, which Apple calls temporary and which stops working once the project links the iOS 27 SDK, or a bar the app draws, which loses the system's tab behaviour.
Chose: the system's bars as they come, tinted `greenDeep`, over a flat `paper` page; every surface the app draws stays flat.
Why: it keeps the native behaviour that D-X-77 chose the system's bar for, and the cream of the page shows through the glass, so the bars read as part of it. It is a judgement made without a screenshot.
Would change if: the first screenshot of Home on the simulator shows the bar fighting the paper (grey cast, unreadable labels, a selected capsule that clashes with the green). Then try the ladder of DESIGN-SYSTEM §5 in order and tell the owner which step was taken, with the screenshot.
Status: open

### Q-03 T-00 Package tests in the app scheme
Question or challenge: `BUILD-ENVIRONMENT.md` §3 says every test target is listed in the scheme's test action, but the four layer test targets live in the package, not in the Xcode project.
Chose: XcodeGen's `testTargets: - package: FoodSafeKit/<target>` entries; the generated scheme holds a `TestableReference` for each package target.
Why: it is the generator's supported way to put a local package test target in a scheme, and it keeps the four test targets where ARCHITECTURE §2 puts them.
Would change if: the first CI run shows that `xcodebuild` cannot run a package test target through the app scheme; then the layer tests move to Xcode test targets that depend on the package products, and ARCHITECTURE §2 changes in the same commit.
Status: settled

### Q-04 T-00 One fixture source through a symlink
Question or challenge: the card asks for the kit's fixtures in `FoodSafeCoreTests` "by a project resource rule and not by hand"; SwiftPM cannot declare a resource outside the package folder.
Chose: a committed symlink `Packages/FoodSafeKit/Tests/FoodSafeCoreTests/Fixtures` to `03-ENGINEERING/fixtures`, plus four `.copy("Fixtures/<name>.json")` rules, one per fixture. SwiftPM copies each file's bytes into the test bundle at its root.
Why: SwiftPM preserves a directory symlink rather than following it, so `.copy("Fixtures")` put a broken link in the bundle; listing the four files copies the bytes, and the test reads each one. One fixture file still serves the oracle and the tests.
Would change if: the Xcode build on the runner does not copy the four files; then CI gains a checked copy step.
Status: settled

### Q-05 T-00 The skeleton's folders
Question or challenge: the card asks for one file in every folder of ARCHITECTURE §2, and an empty file in each would be 29 placeholders with no code.
Chose: one compiling scaffold type at each target root, and one comment-only marker file in each folder, named after the folder. The markers hold no code and are replaced by the first real file of that folder.
Why: the card asks for the folder shape, and a marker keeps the shape visible without a fake type that a later card could import by accident. The root scaffold is the file each target needs to compile.
Would change if: a later card needs a folder marker to hold something real; then the marker becomes that file.
Status: settled

### Q-06 T-00, T-22 The last uploaded build number in the release workflow
Question or challenge: release check 6 compares the build number with the last uploaded one, and the first release has none; the App Store Connect query is part of T-22.
Chose: the release workflow passes `LAST_UPLOADED_BUILD=0` with a comment that T-22 replaces it with the number read from App Store Connect; the check still refuses a missing value.
Why: the archive job is scaffolding in T-00 and is not run; the check stays real rather than silently skipping its sixth rule.
Would change if: T-22's query lands; then 0 is removed and the check compares against the store.
Status: open
