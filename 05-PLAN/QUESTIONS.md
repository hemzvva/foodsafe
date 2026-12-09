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
