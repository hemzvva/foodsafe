# Task card T-16: Cooking and cook complete

The step-by-step cooking screen with real timers and alarms, and the finish that updates the kitchen. Every card also obeys `05-PLAN/tasks/README.md`.

| | |
|---|---|
| Layer | `FoodSafeFeatures/Cooking/` |
| Needs | T-15, T-02 |
| Surfaces | S-07, S-16 |

## Read

1. `01-PRODUCT/SURFACE-SPECS.md`: S-07, S-16, and §2 (E-09a, E-09b, E-11).
2. `01-PRODUCT/BUSINESS-RULES.md`: B-16, B-18, B-22.
3. `03-ENGINEERING/COOKING-TIMERS-AND-ALARMS.md`: §1, §5.4, §6, §7.
4. `01-PRODUCT/DECISIONS.md`: D-07-*, D-16-*, D-X-82, D-X-83, D-X-89.
5. `02-DESIGN/MOTION-AND-HAPTICS.md`: M-11, M-12, H-02, H-03, H-05.
6. `03-ENGINEERING/ACCESSIBILITY.md`: §2 items 6 and 7.

## Build, in this order

1. The cooking model: the session from the store, step navigation (`setStep`), step timers (`startTimer`, `extendTimer`, `removeTimer`), the countdown from the real end date (never a counter that drifts), the alarm coordinator calls at every trigger of COOKING-TIMERS §5.4, the permission notice and the alarm-failed notice, `Time's up`, leaving without ending the session, stopping cooking.
2. The screen-awake switch on every entry and exit of S-07.
3. The cook-complete model: the proposed deductions (B-16), the person's edits, the confirm through `applyCook`, the toast, the outcomes.
4. Views, copy, identifiers, motion M-11 and M-12 with substitutes, haptics, the VoiceOver rules of ACCESSIBILITY §2.
5. The re-entry from Home (`Cooking now`) and the idle discard (E-11).

## Done when

- Every `A-NN-k` of S-07 and S-16 passes through the models with the fake alarm service, a fixed clock and K7 for the unit change (garlic in `pcs`, recipe in cloves).
- A timer survives the app being killed and reopened with the right time left (a model test with a stored session and a later fixed clock).
- A refusal of the alarm permission shows E-09a and the countdown still runs; a failed schedule shows E-09b.
- The UI test cooks Tomato Pasta to the finish with a timer under the fake alarm service and runs the audit on every screen.
- Zero warnings.

## Do not

- Play a sound of the app's own (D-X-83).
- Schedule an alarm from a view.
- Claim that an alarm will ring.
