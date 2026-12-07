# Accessibility

What every surface does so that the app works for a person who uses larger text, VoiceOver, Bold Text, Reduce Motion, Increase Contrast or one hand. It is part of each view's definition of done (CODING-STANDARDS rule 13), not a final pass. The checks are the accessibility audit of the UI tests and the device checks of `03-ENGINEERING/TESTING.md` §6 and §8.

## 1. Text size

1. Every text uses a Dynamic Type style through `Font.custom(_:size:relativeTo:)` with the style that `02-DESIGN/TYPOGRAPHY.md` gives for its role, so that all five typefaces scale. No fixed point size is used for text that carries meaning.
2. The layouts are built for the largest accessibility size from the start: a row that holds an icon, a name and a trailing value becomes a vertical stack when the text does not fit (`ViewThatFits` or a size-class switch on `dynamicTypeSize.isAccessibilitySize`). Text wraps and is never truncated except a recipe or ingredient name on a single-line chip, which truncates at the tail and whose full text is the accessibility label.
3. A control keeps a hit area of at least 44 by 44 points at every text size.
4. The cooking screen (S-07) is judged at the largest size first: the step text scrolls, and the controls `Back`, `Next` and the timer stay on the screen.

## 2. VoiceOver

1. Every control has a label that says what it does, and a value or a trait where it has a state: a chip is selected or not; a switch is on or off; a stepper has a value and adjustable actions.
2. Reading order follows the visual order and the order of the element tables of the surface specs. A decoration (a picture that only decorates, a divider, a background shape) is hidden from VoiceOver. A picture that tells something (a dish picture on a recipe card) is read with the recipe's name once, in the card's label, not twice.
3. A card or a row is one element with a combined label (`Spinach, 3 days left, fridge`), built from the same Core texts that the screen shows. Its actions (`Used up`, `Thrown away`, `Delete`) are custom actions on the element, so that a person is never forced to find a swipe.
4. A sheet moves the VoiceOver focus to its title when it opens; a closed sheet returns it to the control that opened it.
5. The toast and the Undo bar are announced when they appear (R-00-6, R-00-5). While VoiceOver runs, the Undo bar stays (D-X-80).
6. A change that happens without a tap (the day changes, a timer reaches zero) is announced once: a timer that is done announces `Time's up` and the step title.
7. A running timer is not announced every second. Its accessibility value is the remaining time and is read when the element is focused; it is announced at the start, with `+1 min`, and at zero. A countdown that updates a value every second is a defect.
8. The S-18 and S-19 focus rules are in their surface specs (R-18-5, S-19).

## 3. Colour and contrast

1. Text and control colours are the tokens of `02-DESIGN/COLOUR.md`, whose ratios are checked by `tools/kit_check.py` against `02-DESIGN/tokens.json`. A new colour is added to `tokens.json` first and must meet the ratio of the file for its role.
2. Colour is never the only sign. A badge says its words (`Expires today`, `3 days left`); a status says its words; a selected chip has a check or a heavier outline besides its colour.
3. Increase Contrast: borders and dividers use the token that the file names for it; a decorative fill is dropped, never the text on it.
4. The app is light only. It declares `UIUserInterfaceStyle` as `Light` and has no dark palette (`02-DESIGN/COLOUR.md`).

## 4. Motion, haptics, sound

1. Reduce Motion replaces every movement by its substitute (`02-DESIGN/MOTION-AND-HAPTICS.md`).
2. A haptic is never the only sign of a result, and a phone without haptics loses nothing.
3. The app plays no sound of its own. The alarm is the system's (`03-ENGINEERING/COOKING-TIMERS-AND-ALARMS.md` §1).

## 5. Input

1. Every action is reachable with one hand in the lower two thirds of the screen, as the floating `+` and the bottom controls of S-07 are placed (N-03).
2. A text field has the right keyboard (`decimalPad` for amounts, default for names), a return key of `Search` for a search field (R-00-12), and a visible clear control.
3. No gesture is the only way to do something: every swipe action has a button or a custom action.

## 6. Checks

| Check | Where | What it proves |
|---|---|---|
| Accessibility audit on every screen of the main flows | `FoodSafeUITests` (TESTING §6) | element description, hit region, contrast, clipped text, traits, Dynamic Type |
| Largest size, Bold Text and Reduce Motion runs | `FoodSafeUITests` | the layouts of §1 and the substitutes of §4 |
| Every control has an identifier and a label | `FoodSafeFeaturesTests`, per surface | R-00-11 |
| VoiceOver by hand on a phone | the owner or a tester (TESTING §8) | the order and the wording that an audit cannot judge |

An audit issue is fixed in the code. It is never ignored in the audit closure (TESTING §6).
