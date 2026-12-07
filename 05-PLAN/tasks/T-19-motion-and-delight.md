# Task card T-19: Motion, haptics and delight

The movement and the small details of every surface, built from the catalogue and judged on a simulator. This is where the app earns the craft of the owner's brief. Every card also obeys `05-PLAN/tasks/README.md`.

| | |
|---|---|
| Layer | all surfaces of `FoodSafeFeatures`, `02-DESIGN/MOTION-AND-HAPTICS.md` |
| Needs | T-13, T-14, T-15, T-16, T-17 |

## Read

1. `02-DESIGN/MOTION-AND-HAPTICS.md`: all.
2. `00-READ-FIRST/MISSION.md`: the owner's brief, in full.
3. `design-package/screens/` and the CI screenshots of every surface.
4. `03-ENGINEERING/ACCESSIBILITY.md`: §4.
5. `03-ENGINEERING/PERFORMANCE.md` once T-20 has made it; before that, rule 6 of MOTION-AND-HAPTICS §1.

## Build

1. Check that every row M-01 to M-16 and H-01 to H-05 is built on its surface, with its Reduce Motion substitute, and that nothing moves that has no row.
2. For each surface, find at least one place where a movement or a detail would make the app clearer, warmer or more fun than the catalogue gives, using the principles of MOTION-AND-HAPTICS §1; build it and add its row in the same commit. Examples of the kind of thing (not a list to copy): a ticked ingredient that the cooking screen crosses out with a pencil stroke, a recipe card that lifts when pressed, the empty states with a small idle detail that is still when Reduce Motion is on.
3. Tune the values of `Motion` on the simulator; describe in the commit what each change felt like.
4. Run the UI flows with Reduce Motion on and check that the substitutes keep the meaning.

## Done when

- Every motion in the code has a row and every row has code, checked by a script that lists `Motion` helper uses against the ids of the file (the card adds `tools/check_motion_rows.py` and its self-test).
- The Reduce Motion test of T-01 and the UI run with Reduce Motion pass.
- The app keeps every tap responsive during animations (a model test cannot show this; the UI flow taps through a transition and the audit passes).
- The owner's eyes: the CI screenshots plus a short screen recording are saved as artifacts; the agent lists in `05-PLAN/QUESTIONS.md` the three movements it is least sure about.

## Do not

- Animate layout per frame, loop while a person reads, or delay an action for an animation.
- Add sound.
