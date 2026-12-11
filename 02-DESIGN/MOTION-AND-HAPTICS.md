# Motion and haptics

Every movement and every haptic of the app, keyed by surface. The app is a paper kitchen notebook, so things move like paper and pencil marks: they slide, settle, get ticked off. Nothing bounces for show, nothing loops while a person reads, and nothing moves that this file does not list (R-00-14 of `01-PRODUCT/SURFACE-SPECS.md`). The owner's brief asks for meaningful animation, thoughtful transitions and delightful details; this file is the floor for that, not the ceiling.

**Adding a motion.** An agent that finds a place where a movement would make the app clearer or warmer adds a row here in the same commit as the code: id, surface, what moves, why it helps, the Reduce Motion substitute. It never ships a movement that has no row. A row is removed when its code is removed.

## 1. Principles

1. **A movement explains a change.** Something appears from where it came from, leaves toward where it went, or shows that a thing was done. Decoration that explains nothing is not built.
2. **Short and settled.** Most movements take between 0.18 and 0.5 seconds and end at rest. Nothing waits for an animation to finish before it accepts the next tap.
3. **One character.** Springs are soft and slightly damped (no overshoot beyond a few percent). The paper look is kept: soft shadows move with their card; no glow, no blur trail, no particles except M-12.
4. **Reduce Motion is a design, not a switch-off.** When the system asks for less motion, every movement is replaced by the substitute named in its row: a short cross-fade (0.15 s) or an instant change. Meaning is kept (a tick still appears), travel is dropped. Loops stop. Nothing flashes.
5. **Never at the cost of use.** Any movement can be interrupted by the next tap. While VoiceOver is running, a movement never delays an announcement.
6. **Cheap to draw.** Movements use opacity, offset, scale and rotation of views. No per-frame layout, no blur animated, no animation of a list's whole data.

## 2. Tokens

| Token | Value | Used for |
|---|---|---|
| `Motion.quick` | `0.18` seconds, ease out | taps, ticks, chips |
| `Motion.standard` | `0.32` seconds, ease in-out | most appearances and exits |
| `Motion.slow` | `0.5` seconds, ease out | hero and celebration pieces |
| `Motion.spring` | spring, response `0.4`, damping fraction `0.82` | cards and rows that settle |
| `Motion.fade` | `0.15` seconds, linear | every Reduce Motion substitute |

The values are defaults. They live in one file of `Design/`, and a surface uses the token, never a number. An agent may tune a value after trying it on the simulator and says why in the commit.

## 3. Motion catalogue

| Id | Surface | What moves | Why | Reduce Motion substitute |
|---|---|---|---|---|
| M-01 | S-01 Welcome | The picture settles in (small rise and fade, `Motion.slow`); the headline and the button follow after it by `Motion.quick`. Plays once per appearance. | The first second says "calm, handmade". | Everything appears at once with `Motion.fade`. |
| M-02 | S-14 Starter | A tapped ingredient is ticked: the check mark draws in (`Motion.quick`) and the row settles with `Motion.spring`. The counter in the button changes with a short vertical roll. | Shows that a tap counted and how many are chosen. | Check mark and counter change with `Motion.fade`. |
| M-03 | Tabs, every stack | Native push and pop of the system; the tab change is the system's cross-fade. Nothing is added. | The system's own movement is the one people know. | The system's. |
| M-04 | S-02 Home | On appearance the cards rise in one after another (offset 12 pt to 0, opacity, `Motion.standard`, 0.04 s apart, only on the first appearance of a launch). A count that changes rolls to its new value (`Motion.quick`). | The page feels put together, and a changed number is noticed. | No rise; counts change with `Motion.fade`. |
| M-05 | S-02 `banner` | The attention dot of an item that crosses a threshold pulses twice, once, when Home appears with a new alert since the last visit. | Draws the eye once to what changed, never again. | No pulse. |
| M-06 | S-04 Inventory | A row that leaves (used up, thrown away, deleted) slides out sideways and the list closes the gap with `Motion.spring`; an Undo puts it back the same way in reverse. A row that is added slides in at its place and its background washes once (`greenWash` to clear, `Motion.slow`). | The person sees where the thing went and where the new thing is. | Row disappears or appears with `Motion.fade`; no wash. |
| M-07 | S-03 Item sheet | The sheet is the system's. The stepper changes the value with a short vertical roll; the expiry text cross-fades when the date changes. | A number that changes is seen changing. | `Motion.fade` only. |
| M-08 | S-15 Picker | Chips and search results re-order with `Motion.quick` while the person types. After `Add`, the sheet closes and S-04 does M-06. | Typing feels live. | No re-order animation. |
| M-09 | S-05 Suggestions | Switching tab (Ready Now, Almost Ready, Smart Swap) slides the list a short distance toward the chosen tab (`Motion.standard`). A recipe card that moves tier after the kitchen changed slides between lists. | The three groups feel like pages of one notebook. | Cross-fade `Motion.fade`. |
| M-10 | S-06 Recipe | A line that changes status (after a swap or a servings change) cross-fades its caption; its amount rolls to the new value. The heart fills with a small pop (scale 1.0 to 1.2 to 1.0, `Motion.quick`) when saved. | Cause and effect are visible. | Caption and amount change with `Motion.fade`; the heart fills with no pop. |
| M-11 | S-07 Cooking | Next and Back move the step in the direction of travel (slide 24 pt and fade, `Motion.standard`). The progress dots fill with `Motion.quick`. A running timer's ring drains smoothly with the real remaining time (one animation from the real end date, never re-driven each second). When a timer is done the screen changes to `Time's up` with a single soft scale-in of the clock picture (`Motion.spring`). The ingredient chips of the step enter after the text. | The person always knows which step, how long is left and when to act. | No slide; ring changes in whole-second steps; `Time's up` appears with `Motion.fade`. |
| M-12 | S-16 Cook complete | The picture of the finished dish settles in; the lines that were used up are ticked one after another (`Motion.quick`, 0.08 s apart) and the toast `Kitchen updated` follows. The one celebration of the app: a few paper-coloured confetti pieces fall once, for at most 1.2 seconds, only when the cook finished with every required line used and nothing thrown away. | The end of a cook is the high point of the app, and the ticks show the kitchen being updated for real. | No confetti, no ticking sequence: all ticks appear at once with `Motion.fade`. |
| M-13 | S-17 This-month card | The two counts roll up from zero to their value once, when the card first appears in a launch (`Motion.slow`). | A small reward for the month's record. | Counts appear at their value. |
| M-14 | S-13 Settings | The reminder time row expands with `Motion.standard` when the switch turns on, and collapses when it turns off. | The row appears where it is needed. | `Motion.fade`. |
| M-15 | S-18 Data problem | The picture is still. The `still` line appears with `Motion.fade` after a failed retry. | A problem screen stays calm. | The same. |
| M-16 | The Undo bar and the toast (R-00-5, R-00-6) | They rise from the bottom edge (`Motion.standard`) and leave downward. | They are temporary and belong to the edge. | `Motion.fade`. |
| M-17 | Every card, row and chip that is a button | Pressed: scale to 0.97 while the finger is down (`Motion.quick`), back to 1.0 on release. | The press answers the finger before the action runs. | No scale; the selected state still shows. |
| M-18 | Scrolling lists (S-02, S-04, S-05, S-15) | A row or card fades and rises 8 pt as it enters the visible area (`scrollTransition`, `Motion.standard`). The screen title of S-02 and S-04 moves 4 pt against the scroll. | The page has depth as the person moves through it, like paper sliding under a finger. | No transition; the title stays still. |
| M-19 | S-06 and S-07 empty art, and the cooking timer ring while it is idle | A slow breath: the art scales between 1.0 and 1.02 over 4 seconds and the ring's pale track moves a few degrees. It runs only while the screen is on and visible, and stops when the app leaves the foreground. | The page is alive when nothing is pressed, and the drift is slow enough to read past. | Stopped at rest. |
| M-20 | S-02 cards and the wordmark (tilt) | The paper cards and the wordmark shift up to 3 pt with the phone's tilt, following the device's motion sensors. The shift is smoothed and clamped. The sensors run only while S-02 is on screen. | The paper feels like it sits on a real table that the phone is tilted over. | Off; the cards stay still. |
| M-21 | S-13 Settings, a page of its own: Level | A bubble level for a shelf. The bubble moves to the device's tilt, and a steady, centred bubble gives one light haptic (H-08). The reading in degrees is text for VoiceOver. | A shelf can be checked for a fridge or a pantry without a second app. | The bubble jumps to its position; no haptic loop. |
| M-22 | S-14 Starter and S-15 Picker: a ticked row | A pencil stroke draws through the name of an ingredient that is ticked off (`Motion.quick`). | The tick reads as a note taken on paper. | The strike appears at once. |
| M-23 | S-07 Cooking: the timer finishes | The sound `timer-done` plays once when a timer reaches zero while the app is open and the switch of Settings is on. The sound follows the silent switch. | A cook at the stove hears a timer that is out of sight. | Sound only, no change to motion. |
| M-24 | Sounds of actions: an item saved (S-03), an item removed (S-04), a cook finished (S-16) | The sounds `tick`, `chime` and `page` play once with the result, when the sound switch is on. They follow the silent switch. | Each sound confirms one result, never a tap. | Same sounds; they are not motion. |

## 3a. Sound

Sound is a decision that overturns D-X-83 for the four UI sounds of M-23 and M-24 only, and is off by default. The owner's choice of 2026-12 is recorded in `05-PLAN/QUESTIONS.md`. Sounds are short bundled files (`.caf`), played through `AVAudioSession` with the `ambient` category, so the silent switch mutes them and they never interrupt music. The alarm of a timer stays the system's alarm (COOKING-TIMERS-AND-ALARMS). The switch is one small file, `sound-preference.json`, in `Application Support/FoodSafe/` (ARCHITECTURE §8), not in the store, so the data model does not change (`DATA-MODEL.md` §1 still holds). `UserDefaults` is not used (X-08).

## 4. Haptics

Haptics are given with the system's sensory feedback of SwiftUI and are never repeated on a hold. The haptic of an action is given when the action's result is shown, not when the finger lands. A phone with no haptic engine gets nothing. A haptic is never the only sign of a result.

| Id | Haptic | Where |
|---|---|---|
| H-01 | `selection` | choosing a chip, a tab of S-05, a stepper tick, ticking a starter row |
| H-02 | `impact` (light) | a step change in S-07, a sheet opening, `Used up` |
| H-03 | `success` | an item saved, a cook finished (with M-12), an Undo done |
| H-04 | `warning` | an item thrown away; a save that failed (E-06) |
| H-05 | `impact` (medium) | a timer reaches zero while the app is open (`Time's up`) |
| H-06 | `impact` (light) | a button press lands (M-17) |
| H-07 | `selection` | a row is ticked with the pencil stroke (M-22) |
| H-08 | `impact` (soft) | the level bubble settles centred (M-21) |
| H-09 | `selection` | a shelf-tilt edge is reached in the level (M-21) |

No haptic accompanies scrolling, typing text, or any movement that needs no decision from the person.

## 5. Delight beyond motion

Motion is one way to make the app feel loved; the others are small and cost nothing to build. Each is a decision of this kit, and an agent may add more under the rule of the first paragraph.

- **Copy with warmth.** Texts that the surface specs leave to the app (empty states, toasts) keep the voice of the mockup: short, plain, a little handwritten. No exclamation marks except on S-16.
- **The month tally says something kind** and never shames: the copy of S-17 only counts.
- **The dish pictures** of the mockup are the app's pictures, so a recipe is something to look at, not a row of text (`assets/art/ART-README.md`).
- **The cooking screen keeps the phone awake** and keeps its text large, so that a person with floury hands can read it from an arm's length away.

## 6. Tests

A model test cannot see a movement. Two checks exist: the motion helpers of `Design/` read `accessibilityReduceMotion` in one place and a test sets it to true and checks that every token resolves to `Motion.fade` or to no animation; and the UI run with Reduce Motion on (TESTING §6) walks the flows. The look of a movement is judged by an agent on the simulator and described in the commit, and by the owner on the device.
