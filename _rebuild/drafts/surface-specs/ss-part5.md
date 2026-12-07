
## S-07 Cooking

**Purpose.** One step at a time: the picture, the text, the ingredients of that step with the amounts for the chosen servings, a timer when the step needs one, and the way to the next step. It keeps the screen awake. It is the mockup's screen 07. **Reached from** S-06 (`Start Cooking`, `Continue Cooking`) and from the card `Cooking now` of S-02. **Leads to** S-16 (`Finish`), and back to S-06.

| Element | Where from | Content and behaviour |
|---|---|---|
| `title` | [SHOWN: 07:page-title] | «Cooking…». |
| `back` | [SHOWN: 07:back-button] [DECISION D-07-2] | The system's back control, label `Back to recipe`. It leaves the surface and keeps the session (R-07-9). |
| `menu` | [DECISION D-07-5] | A menu button at the top right, label `More`, with one item, `End cooking` (R-07-8). |
| `card` | [SHOWN: 07:recipe-step-card, 07:recipe-step-icon, 07:recipe-step-title, 07:recipe-step-count] | The recipe's art, its title and `Step {n} of {m}`; the mockup reads «Step 2 of 7». |
| `strip` | [DECISION D-07-4] | The timers of the other steps (R-07-6). |
| `picture` | [SHOWN: 07:hero-pan] | The step's picture. It is decorative: hidden from VoiceOver, because the text carries the meaning. |
| `heading` | [SHOWN: 07:step-heading] | `{n}. {title}` of the step; the mockup reads «2. Cook the pasta». |
| `instruction` | [SHOWN: 07:instruction-line-1, 07:instruction-line-2, 07:instruction-line-3, 07:instruction-line-4] | The step's text, as the content stores it, in one block that wraps. |
| `chip-{ingredient}` | [DECISION D-07-1] | One chip for each ingredient of the step (R-07-3). |
| `timer` | [SHOWN: 07:cooking-progress, 07:timer-text, 07:timer] | The ring and its label, for a step that has a timer (R-07-5). |
| `timer-start` | [DERIVED: B-22 gives a timer that has not started a start button that shows its length] | `Start timer · 8 min`. |
| `timer-plus` | [DERIVED: B-22 defines one more minute for a running timer] | `+1 min`, only while the timer runs. |
| `timer-cancel` | [DECISION D-07-3] | `Cancel timer`, only while the timer runs. |
| `timer-dismiss` | [DECISION D-07-3] | `Dismiss`, only when the timer has finished. |
| `notice` | [DERIVED: the alarm can be refused or fail, and the person has to know that the countdown here still runs] | E-09a or E-09b above or under the timer (R-07-7). |
| `banner` | [SHOWN: 07:scaled-banner, 07:scaled-label] | `Scaled for {n} servings`, with the servings of the session as R-00-15 writes them; the mockup reads «Scaled for 3 servings». |
| `previous` | [SHOWN: 07:back-button-bottom, 07:back-label] | «Back», to the step before. Not shown at step 1. |
| `next` | [SHOWN: 07:next-button, 07:next-label] | «Next», to the step after. At the last step it reads `Finish` (D-07-7). |
| `error` | [NECESSARY: a write can fail and the person must see it where they pressed] | E-06 above `previous` and `next`. |

**Rules.**

- R-07-1 S-07 shows the step that the session holds. From the card `Cooking now` the stack of the Recipes tab is made S-05, S-06 of the recipe, S-07, so that the back control shows S-06 (N-05). On appearing, S-07 calls `touch(now:)`. When no session exists on opening, or the session disappears while the surface is open, the surface returns to S-06.
- R-07-2 The step card shows the recipe's art, the recipe's title and `Step {n} of {m}`. The heading is the step's number, a full stop, a space and the step's title. The picture is the art of the step's picture id. The text is the step's instruction, which never depends on the servings.
- R-07-3 A step lists its ingredients as chips, in the step's order, each `{Name} {amount}`: the name and the amount of the recipe's line for the servings of the session (B-04, B-05). For a line that the session swapped, the chip shows the member's catalog name and the substitute amount (B-10). A step with no ingredient shows no chips. A chip is not a control.
- R-07-4 `previous` stores step n−1 with `setStep(_:now:)`; `next` stores step n+1. At the last step `next` reads `Finish` (D-07-7): with no timer running it pushes S-16; with a timer running it asks `A timer is still running.` with the buttons `Finish anyway` and `Keep cooking`, and `Finish anyway` pushes S-16. The session is not changed by `Finish`.
- R-07-5 A step that has a timer shows the timer area. **Idle:** `Start timer · {length}` with the length as B-22 writes it; it stores the timer with `startTimer(step:seconds:now:)` and starts the alarm plan of `03-ENGINEERING/COOKING-TIMERS-AND-ALARMS.md` §5; the first timer asks for the alarm permission (R-00-10) and the timer starts at once, without waiting for the answer. **Running:** the ring with the fill of B-22, the label `mm:ss left` or `h:mm:ss left`, `+1 min` (`extendTimer`) and `Cancel timer` (`removeTimer`, which makes the next plan cancel its alarm). **Finished:** the full ring, the label `Time's up` and `Dismiss` (`removeTimer`); the step then shows its idle state again. The label and the ring redraw once a second while the surface is on screen and are computed from `endsAt` and the clock only (B-22). The app plays no sound of its own, and when it sees a timer reach zero it changes the label and gives the haptic of `02-DESIGN/MOTION-AND-HAPTICS.md` (D-X-83). A step that has no timer shows no timer area.
- R-07-6 The strip lists the timers of the other steps, running or finished, in the order of the steps, each as a chip `{step title} · {label}` with the label of B-22 (`03:42 left` or `Time's up`). A tap on a chip stores that step with `setStep` and shows it. With no such timer the strip is not shown.
- R-07-7 E-09a shows above the timer area of a step that has a timer while the alarm permission is `denied`, with its button `Open Settings`. E-09b shows under the timer of a running timer whose alarm the last plan run could not schedule, and goes when a later run schedules it. In both the countdown keeps running and stays exact.
- R-07-8 `End cooking` asks `End cooking?` with the message `Your progress and timers for {title} will be lost. Nothing is taken out of your kitchen.` and the buttons `End cooking` and `Cancel`. On `End cooking` the session and its timers are removed with `endSession()`, the next alarm plan cancels the alarms, and the surface returns to S-06, which reads «Start Cooking» again.
- R-07-9 The back control leaves S-07 and keeps the session, its timers and their alarms (D-07-2). S-06 then shows `Continue Cooking` and S-02 shows the card `Cooking now`.
- R-07-10 While S-07 is visible the screen does not dim or lock by itself (D-X-89). The system's setting is put back when S-07 disappears.
- R-07-11 A write that fails shows E-06 above `previous` and `next`, and the action is not carried out (R-00-8).

**Acceptance.** `2026-04-18`; catalog C1; kitchen K5 unless a check says otherwise.

- A-07-1 A session of Tomato Pasta with 3 servings at step 2: the title is «Cooking…»; the card reads `Tomato Pasta` and `Step 2 of 7`; the heading reads `2. Cook the pasta`; the text is `Bring a large pot of salted water to a boil. Add pasta and cook for 8-10 minutes (or according to package instructions).`; the chips are `Pasta 300 g` and `Salt 1 g`; the banner reads `Scaled for 3 servings`; the timer button reads `Start timer · 8 min`; the bottom buttons are «Back» and «Next».
- A-07-2 `Start timer · 8 min` stores a timer of 480 seconds for step 2. 258 seconds later the label reads `03:42 left` and the fill is 0.5375. `+1 min` then makes the label `04:42 left` and the fill 258 ÷ 540. `timer.start` and `timer.extend` are written, each with the step number 2.
- A-07-3 At 480 seconds the label reads `Time's up` and `Dismiss` shows; `timer.finish` is written once; `Dismiss` removes the timer and the step reads `Start timer · 8 min` again.
- A-07-4 `Cancel timer` on a running timer removes it and the next alarm plan cancels its alarm; the step reads `Start timer · 8 min` again.
- A-07-5 With the timer of step 2 running and the person on step 4, the strip shows `Cook the pasta · 03:42 left` 258 seconds after the start, and a tap on it shows step 2.
- A-07-6 `Next` on step 2 shows step 3 and stores `currentStep` 3. «Back» returns to step 2. At step 1 «Back» is not shown. At step 7 `Next` reads `Finish`.
- A-07-7 `Finish` at step 7 with no timer running pushes S-16. With a timer running it asks `A timer is still running.`; `Keep cooking` stays on step 7 and `Finish anyway` pushes S-16.
- A-07-8 K6, a session of Lentil Soup with 4 servings and the swap chicken to lentils, step 2: the chip reads `Lentils 200 g`, there is no chip `Chicken Breast`, and the timer button reads `Start timer · 5 min`.
- A-07-9 `End cooking`, confirmed: the session and its timers are gone, no row of the kitchen changed, and S-06 reads «Start Cooking».
- A-07-10 The back control leaves S-07: S-06 reads `Continue Cooking`, S-02 shows `Cooking now`, and a running timer still runs.
- A-07-11 With the alarm permission `denied`, S-07 shows E-09a above the timer area on step 2, and `Start timer · 8 min` still starts a timer that counts down.
- A-07-12 When the plan run cannot schedule the alarm of a running timer, E-09b shows under that timer and the countdown stays exact.
- A-07-13 UI test: `s07.next` and `s07.timer-start` exist on step 2, `s07.previous` does not exist on step 1, and the screen's idle timer is disabled while S-07 is visible.

## S-16 Cook complete

**Purpose.** After cooking, offering to take what was used out of the kitchen, so that the kitchen stays right without typing. Nothing changes until the person confirms. The mockup has no such screen; the whole surface is ours (D-16-1). **Reached from** S-07, with `Finish`. **Leads to** S-05 as the root of the Recipes tab.

| Element | Where from | Content and behaviour |
|---|---|---|
| `title` | [DECISION D-16-1] | `Update your kitchen`. |
| `header` | [DECISION D-16-1] | The recipe's art, the line `Enjoy your {title}!` and the text `Take what you used out of your kitchen, so it stays right.` |
| `row-{ingredient}` | [DECISION D-16-1] | One proposal of B-16 (R-16-2, R-16-3). |
| `include-{ingredient}` | [DECISION D-16-3] | The check at the start of an amount row; label `Take {name} out of your kitchen`. |
| `step-{ingredient}` | [DECISION D-16-2] | The `−` and `+` of an amount row (B-24). |
| `used-up-{ingredient}` | [DECISION D-16-2] | The switch `Used up?` of a presence row, off at the start. |
| `update` | [DECISION D-16-1] | `Update my kitchen`. |
| `skip` | [DECISION D-16-1] | `Skip`, a text button under `update`. |
| `empty` | [DERIVED: a kitchen can hold none of the recipe's ingredients, and the surface needs a way out] | `Nothing to take out of your kitchen.`, the text `None of this recipe's ingredients are in it.` and the button `Done`. |
| `error` | [NECESSARY: a write can fail and the person must see it where they pressed] | E-06 under `skip`. |
| `toast` | [DECISION D-16-1] | The toast `Kitchen updated` (R-00-6), shown on S-05 after `update` succeeded. |

**Rules.**

- R-16-1 S-16 shows the proposals of `Cooking.propose(recipe:servings:swaps:rows:content:today:)` for the recipe, the servings and the swaps of the session, over the rows that the kitchen holds when the surface opens, in the recipe's order (B-16). A line that the session swapped is proposed for the member (B-16); a swapped line whose member has no amount gets no row. Nothing changes until `update` is pressed.
- R-16-2 An amount row shows the check `include`, the art, the name of the ingredient that is taken, the amount in the unit of the line with `−` and `+`, and the stock line of `Cooking.stockLine` (B-16), as `You have 500 g`. The amount starts at the proposed amount. `+` goes to the smaller of the next value of B-24 and the stock, and is disabled when the amount is the stock; `−` goes to the next lower value of B-24 and is disabled where B-24 gives none (D-16-2). A row whose check is off hides its stepper, shows `Not taken` in its place and is dimmed (D-16-3).
- R-16-3 A presence row shows the art, the name, the stock line (`You have 1 pcs`) and the switch `Used up?`, off at the start (B-16, D-16-2). On, the row of the proposal leaves the kitchen when `update` is pressed, and an event is written (B-16).
- R-16-4 `update` is enabled when at least one amount row has its check on or at least one presence switch is on. It passes the included proposals, with the amounts as the person set them, and the rows whose switch is on to `Cooking.apply(_:presenceOn:to:today:)`, and stores the result with `applyCook(_:from:at:today:)` in one save, which also removes the session and its timers and writes `cook.finish`. On success the surface is replaced by S-05 as the root of the Recipes tab, with the toast `Kitchen updated`, and the next alarm plan cancels any alarm that is left.
- R-16-5 `skip` calls `endSession()` and shows S-05 as the root of the Recipes tab, with no toast and no row changed.
- R-16-6 When `propose` gives no row, `empty` shows in place of the list and `update` and `skip`, and `Done` calls `endSession()` and shows S-05.
- R-16-7 A write that fails shows E-06 under `skip`, leaves the surface and the person's amounts as they are, and leaves the session stored (R-00-8).
- R-16-8 S-16 has no back control, and the edge swipe is off, because the cooking is finished (N-10); it hides the tab bar (N-06). Leaving the app leaves the session stored at the last step, and S-02 offers it as `Cooking now`.

**Acceptance.** `2026-04-18`; catalog C1.

- A-16-1 K7, Tomato Pasta, 3 servings: the rows are Pasta 300 g (`You have 500 g`), Tomatoes 400 g (`You have 450 g`), Olive Oil 30 ml (`You have 1000 ml`), Garlic with `Used up?` off (`You have 1 pcs`), Basil 10 g (`You have 20 g`), Salt 1 g (`You have 500 g`), Pepper 2 g (`You have 50 g`). `Update my kitchen` leaves Pasta 200 g, Tomatoes 50 g, Olive Oil 0.97 L, Garlic 1 pcs, Basil 10 g, Salt 499 g and Pepper 48 g. No event is written, the starting quantity of Pasta is still 500, `cook.finish` carries `used=6`, and S-05 shows with the toast `Kitchen updated`.
- A-16-2 With Tomatoes at 300 g in the kitchen, the line asks 400 g and the stock is 300 g, so the proposal is 300 g (`You have 300 g`). `Update my kitchen` removes the Tomatoes row and writes one event: `used`, source `cook`, 300 g.
- A-16-3 With two Tomatoes rows, 200 g expiring `2026-04-20` and 250 g expiring `2026-04-25`, and a recipe line of 300 g: `Update my kitchen` removes the 200 g row, reduces the other to 150 g and writes one event, `used`, 200 g.
- A-16-4 With only an expired Tomatoes row (450 g, expiring `2026-04-17`) there is no Tomatoes row on S-16, and the expired row is not changed.
- A-16-5 K7: on Tomatoes (400 g, stock 450 g) five presses of `+` show 410 g, 420 g, 430 g, 440 g and 450 g, and then `+` is disabled; `−` from 400 g shows 390 g. On Salt (1 g) `−` is disabled and `+` shows 2 g. On Pasta (300 g) `−` shows 290 g.
- A-16-6 K7: turning the check of Basil off hides its stepper and shows `Not taken`; `Update my kitchen` leaves Basil 20 g, and `cook.finish` carries `used=5`.
- A-16-7 K7: turning `Used up?` of Garlic on and pressing `Update my kitchen` removes the Garlic row and writes one event: `used`, source `cook`, Garlic, 1 pcs, days left 25.
- A-16-8 K6, Lentil Soup, 4 servings, with the swap chicken to lentils: the rows are Lentils 200 g (`You have 500 g`), Onion 1 pcs (`You have 2 pcs`), Carrots 2 pcs (`You have 4 pcs`), Vegetable Broth 800 ml (`You have 1000 ml`), Salt 2 g (`You have 500 g`), Pepper 1 g (`You have 50 g`). There is no Chicken Breast row.
- A-16-9 `Skip` removes the session and its timers, changes no row, shows S-05 and shows no toast.
- A-16-10 When `applyCook` throws `saveFailed`, E-06 shows under `Skip`, the amounts stay, the session is still stored, and pressing `Update my kitchen` again can succeed.
- A-16-11 A kitchen that holds none of the recipe's ingredients shows `Nothing to take out of your kitchen.`; `Done` removes the session and shows S-05.
- A-16-12 `Update my kitchen` is disabled when every check is off and no `Used up?` switch is on.
- A-16-13 UI test: `s16.update` and `s16.skip` exist, and S-16 has no back control and no tab bar.
