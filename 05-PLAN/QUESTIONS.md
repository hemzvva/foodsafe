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
| Q-03 | T-00 | How the kit's fixtures reach the Core tests | open |
| Q-04 | T-00 | The release workflow before T-21 and T-22 | open |
| Q-05 | T-00 | CI skips documents-only pushes | settled |
| Q-06 | T-00 | Package tests outside the app scheme | open |
| Q-07 | T-00 | The owner's phone and the minimum system | open |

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


### Q-03 T-00 How the fixtures reach the Core tests
Question or challenge: T-00 step 8 asks for the kit's fixtures in the Core test resources "by a project resource rule". SwiftPM resources must sit inside their target folder, and the fixtures sit outside the package.
Chose: CI copies `03-ENGINEERING/fixtures/*.json` into `Packages/FoodSafeKit/Tests/FoodSafeCoreTests/Fixtures` before any package build. That folder is git-ignored and declared as a resource of `FoodSafeCoreTests`. The oracle's `--check` runs on the copy.
Why: a copy made by a script on each run is the only way that reaches the fixtures without a second, hand-kept copy in git. A fixture change in the kit reaches the tests on the next run.
Would change if: a resource rule that reads outside the package is verified on the runner. Then the copy goes.
Status: open

### Q-04 T-00 The release workflow before T-21 and T-22
Question or challenge: `release.yml` (BUILD-ENVIRONMENT §4) has archive, symbols, export and upload jobs that do not exist yet. Its release check cannot pass on T-00's app: there is no privacy manifest (check 3) and no last uploaded build number (check 6).
Chose: `release.yml` builds the Release configuration without signing and runs `tools/release_check.sh`. It is manual, so it does not turn CI red.
Why: it proves the Release wiring now and shows the missing pieces at their own checks.
Would change if: T-21 or T-22 finds that the manual job cannot stay as the first step of the release.
Status: open

### Q-05 T-00 CI skips documents-only pushes
Question or challenge: none. BUILD-ENVIRONMENT §2 asks that documents-only commits do not run the macOS jobs, to save runner minutes on a private repository.
Chose: `paths-ignore` in `ci.yml` for Markdown and for the kit folders that hold no code (`00-READ-FIRST`, `01-PRODUCT`, `05-PLAN`, `06-PROMPTS`, `_workspace`, `design-package`). The checks job skips them too.
Why: the kit already decides this; the list follows it.
Would change if: a kit document turns out to drive a build or a check, then it leaves the list.
Status: settled


### Q-06 T-00 Package tests outside the app scheme
Question or challenge: BUILD-ENVIRONMENT §3 says the scheme's test action lists every test target, including the four package test targets. XcodeGen can list the app's test targets, but it does not run the test targets of a local package from the scheme.
Chose: the four package test targets run with `swift test --package-path Packages/FoodSafeKit` on the runner (build-test job). The scheme runs `FoodSafeAppTests` and, in the UI job, `FoodSafeUITests`.
Why: the package tests are plain Swift tests and need no simulator. The scheme alone would silently skip them.
Would change if: the first CI run shows that `swift test` on the runner cannot run the Core tests (BUILD-ENVIRONMENT §9); then the fallback of ARCHITECTURE §2 applies and the card notes it here.
Status: open


### Q-07 T-00 The owner's phone and the minimum system
Question or challenge: D-028 makes the minimum system (iOS 26.1) an owner veto item and says the owner's phone model decides it. The owner supplied the phone: iPhone 16e, iOS 27.2.1.
Chose: the minimum system stays 26.1. The phone satisfies it with room to spare.
Why: the owner's device is the input D-028 asked for, and nothing in it forces a higher minimum. A higher minimum would only cut off other people's phones sooner.
Would change if: the owner later names an older phone as the reference device, or a store requirement forces the iOS 27 SDK before submission.
Status: open
