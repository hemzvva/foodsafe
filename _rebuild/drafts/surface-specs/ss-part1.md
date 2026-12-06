# Surface specs

What each screen of FoodSafe shows, what each control does, what the screen says when there is nothing to show or something goes wrong, and the checks that prove it. This is the contract of the Features layer and of the UI tests. The rules behind a number or a sentence are in `01-PRODUCT/BUSINESS-RULES.md`, what is stored is in `01-PRODUCT/DATA-MODEL.md`, why a choice was made is in `01-PRODUCT/DECISIONS.md`, and how a surface looks and moves is in `02-DESIGN/`. This document decides what a surface contains and does, not how it is drawn.

**Authority.** If this text and a rule of BUSINESS-RULES disagree, the rule and its oracle are right and this text has a defect. If this text and the mockup disagree, this text is right: the mockup is a reference for the visual identity and the experience, not a specification (`00-READ-FIRST/MISSION.md`). Every place where the kit leaves the mockup is tagged with its decision, so the owner can find and veto it.

## 0. How to read this document

**Surfaces.** Seventeen surfaces carry the ids S-01 to S-09 and S-12 to S-19. The numbers S-10 and S-11 do not exist: the mockup's screens 10 and 11 are merged into S-05 and S-06, and the kit's ids keep one meaning each. S-02 to S-07, S-12 and S-13 come from mockup screens of the same number (S-03 is the mockup's screen 03, S-12 its screen 12, and so on); S-08 and S-09 are mockup screens 08 and 09 as sheets; S-01 is screen 01; S-14 to S-19 are ours, except that S-17 is a card of S-02.

**Element tables.** Each surface has a table of its elements. The first column is the element's name, which is also the end of its accessibility identifier: the element `banner` of S-02 has the identifier `s02.banner`. A UI test finds an element by this identifier and nothing else (R-00-11). The second column says where the element comes from, with one tag:

- `[SHOWN: NN:element-id]` the mockup shows it on screen NN as that element (`tools/replica-texts.json` lists the ids). A string between the angle quotes « » is verbatim from the mockup.
- `[DERIVED: reason]` the mockup does not show it, and it follows from something the mockup shows or from a rule.
- `[NECESSARY: reason]` the platform or a rule needs it.
- `[DECISION D-NN-k]` the kit chose it and leaves the mockup; the decision is in DECISIONS.
- `[REMOVED D-NN-k]` the mockup shows it and the app does not build it.

**Strings.** A text between « » is a verbatim string of the mockup and is used as written. A text between backticks is final copy of this kit, used as written, with `{name}`, `{n}` and similar for the part that the app fills in. No text is shown that this document does not write, except the words of the system (the date picker, the share sheet, the system alarm and notification, the Mail composer). Every text of the app is defined once in the code (`03-ENGINEERING/ARCHITECTURE.md`), so that a reviewer can compare the list with this document.

**Fixtures.** An acceptance check names a kitchen (K1 to K8) and the catalog C1 of `03-ENGINEERING/TESTING.md` §3.6, with the fixed date `2026-04-18`. A check runs against the model of the surface with fakes of the services and a fixed clock, never against the view (TESTING §4); the UI tests of TESTING §6 walk the flows. A check that says `through the model` needs no UI.

**Ids.** `S-nn` surfaces; `R-NN-k` rules of the surface NN (NN is 00 for rules that hold on every surface); `A-NN-k` acceptance checks of the surface NN; `E-nn` edge states (§2); `N-nn` navigation (§1); `J-n` journeys and `TB-n` their tap budgets (§4). A decision id is `D-X-nn` (cross-cutting) or `D-NN-k` (one surface).

**Words that the app never uses about itself.** The app does not say that food is safe or unsafe. It says how many days are left, as B-03 writes it. It does not promise that an alarm will ring (`03-ENGINEERING/COOKING-TIMERS-AND-ALARMS.md` §1) and does not say that a report was delivered (S-19).

## 1. Structure

The app has three tabs, a settings screen behind a gear, one add flow, and one cooking flow. The mockup's bar has five slots (Home, Inventory, a raised plus, Recipes, More); the kit uses three tabs and moves the other two jobs (D-X-77).

| Id | Navigation |
|---|---|
| N-01 | The tab bar has three tabs in this order: «Home» (S-02), «Inventory» (S-04), «Recipes» (S-05). It is the native tab bar of the system. «More» is not built (D-X-77). Each tab keeps its own navigation stack, and tapping the tab of the screen that is open returns to the root of that tab. |
| N-02 | Settings (S-13) is pushed on the stack of Home by the gear in the header of S-02 (D-X-78). The About page and S-19 are pushed on top of S-13. |
| N-03 | The add button is a round `+` at the bottom right, above the tab bar, on S-02 and S-04 and on no other surface. It presents S-15 as a sheet. S-03 is pushed inside that sheet and returns to S-15 when the item is saved (D-X-79). |
| N-04 | A row of S-04 or S-12 presents S-03 as a sheet in its edit mode. The sheet's `Close` or a successful action returns to the surface below. |
| N-05 | The cooking flow is S-05, S-06, S-07, S-16 on the stack of the Recipes tab; the card «Cook next» and the card `Cooking now` of S-02 enter it from Home by switching to that tab and pushing the surface on its stack. S-08 and S-09 are sheets of S-06. |
| N-06 | S-07 and S-16 hide the tab bar. Every other surface of the stacks shows it; sheets cover it. |
| N-07 | The banner of S-02 pushes S-12 on the stack of Home. The three cards of S-02 switch to the Inventory tab and set a filter there (S-04). The heart in the header pushes S-05 in its saved mode on the stack of Home. |
| N-08 | At launch the app shows exactly one of: S-18 when the data store or the content cannot be opened; S-01 when the welcome was not passed; S-14 when it was passed and the starter list was not answered; otherwise the tabs, on Home. A cooking session that exists is not entered by itself: S-02 offers it (S-02, `cooking-now`). |
| N-09 | A tap on the daily reminder (B-17) opens the app on S-12 when the alert set (B-02) holds at least one row, and on Home otherwise (D-X-91). |
| N-10 | The first Back of a pushed surface returns to the surface below it; the system's edge swipe does the same. S-07 is left by its back control without ending the session (S-07); S-16 has no back control, because the cook is finished. |

```text
Launch ─ S-18 (data problem) ─ S-19
       └ S-01 ─ S-14 ─ tabs
Home      S-02 ─ S-12 · S-13 ─ About · S-19 · (heart) S-05 saved · (cook next) S-06 · (cooking now) S-07
Inventory S-04 ─ S-03 (sheet) · (+) S-15 ─ S-03
Recipes   S-05 ─ S-06 ─ S-08 (sheet) · S-09 (sheet) · S-03 (add a missing line) · S-07 ─ S-16
```

## 2. Shared rules and edge states

### 2.1 Rules that hold on every surface

- R-00-1 **Counts.** A count of things reads `0 items`, `1 item`, `2 items` and so on. The banner and the header of S-12 read `1 item needs attention` for one and `{n} items need attention` for every other number (the mockup's «3 items need attention» is the case 3).
- R-00-2 **Texts come from the rules.** An amount is written by B-05, an expiry text by B-03, a status line by B-08, a timer by B-22, a share text by B-23, an owned line by B-27. A screen never rewrites, rounds or re-composes them.
- R-00-3 **Names.** A catalog ingredient shows the catalog's name as written (`Chicken Breast`); a row shows the name that it stores; a recipe shows its title. A name is lower-cased only where a rule says so (B-08, B-21).
- R-00-4 **No inert controls.** Every control does what its label says on real data. A card that does nothing has no chevron, no pressed state and is not announced as a button (D-X-85). A card with a count of zero is such a card.
- R-00-5 **The Undo bar.** When a row is removed by `Used up`, `Thrown away` or `Delete` (B-18), a bar shows at the bottom above the tab bar: `Used up: {name}`, `Thrown away: {name}` or `Deleted: {name}`, and a button `Undo`. `Undo` restores the row exactly as it was and removes the event that the removal wrote (`DATA-MODEL.md` §6: `restore`). The bar goes after 6 seconds. A second removal replaces the bar, and the first removal can no longer be undone. While VoiceOver is running the bar stays until it is used, replaced or the person leaves the surface (D-X-80). Adding an item has no Undo bar.
- R-00-6 **Toast.** A short message at the bottom for 2.5 seconds, announced to VoiceOver when it appears. The app has two: `Kitchen updated` (S-16) and `Copied` (S-19).
- R-00-7 **The day.** Every count, text and order that depends on `today` is computed again when the app becomes active and when the calendar day changes while the app is open (E-08). A surface never keeps a day-based text from before.
- R-00-8 **A write that fails.** When an operation of the Data layer throws `saveFailed`, the surface stays as it was, a sheet stays open, the person's input is kept, the text of E-06 shows in the place that S-nn names, and the same action can be tried again.
- R-00-9 **Order of the fixed lists.** Zones: «Fridge», «Pantry», «Freezer», on every surface (D-X-92). Categories: «Vegetables», «Fruits», «Dairy», «Grains», «Proteins», «Others». A category is named in the plural in S-14 and S-15 and in the singular on the chip of S-03: «Vegetable», `Fruit`, «Dairy», `Grain`, `Protein`, `Other`.
- R-00-10 **Permissions are asked where they are needed.** The permission for notifications is asked when the person turns the daily reminder on (S-13 or S-14). The permission for alarms is asked when the first timer is started (S-07). Nothing is asked at launch.
- R-00-11 **Identifiers and accessibility.** Every control, and every text that a test reads, has the identifier `sNN.<element>` of its table. Every control has an accessibility label that names what it does and a value or state where it has one. Dynamic Type, VoiceOver order, Bold Text, Reduce Motion and contrast are in `03-ENGINEERING/ACCESSIBILITY.md`.
- R-00-12 **Search fields.** The return key reads `Search`; a clear button shows while the field has text; the query is trimmed as `QUERY_TRIM` says (B-12, B-27); the list changes as the person types.
- R-00-13 **A row that cannot be read is not shown.** The Data layer leaves it out (`DATA-MODEL.md` §7); no surface shows or counts it, except the item count of the report (S-19).
- R-00-14 **Motion.** Every transition and animation named for a surface is specified in `02-DESIGN/MOTION-AND-HAPTICS.md`, with its Reduce Motion substitute. A surface never moves in a way that file does not list.
- R-00-15 **Servings.** A number of servings reads `{n} servings`, and `1 serving` for one. With the time of a recipe it reads `{m} min · {n} servings`; the mockup's «15 min · 3 servings» is the case of 15 minutes and 3 servings.
- R-00-16 **Recipe line captions.** Under the name of a recipe line, on S-06 and S-08, the caption is made of the parts below, in this order, joined by ` · `: `Optional` when the line is optional; then, by the status of the line (B-08), nothing for a line that is available, `Not in your kitchen` for a line that is missing when the kitchen has no row of the ingredient with 0 or more days left (`Availability.rows`, B-07), `Not enough` for a line that is missing otherwise, and `Swap: {Member} · {amount}` for a line that is swapped, with the member's catalog name and its substitute amount (B-10, B-05). An optional line is never swapped (B-08), so `Optional` never joins a `Swap:` part. A line with no part has no caption.

### 2.2 Edge states

Each edge state has one text, used wherever the state occurs. A state that shows art uses the art id that `02-DESIGN/` names for it.

| Id | State | Where | What the person sees |
|---|---|---|---|
| E-01 | The kitchen has no rows | S-02 | `Your kitchen is empty`, then `Add what you have. FoodSafe then shows what to use first and what you can cook.`, and the button `Add an ingredient` (opens S-15) |
| E-01a | The same, on the inventory | S-04 | `Nothing here yet`, then `Add your first ingredient.`, and the button `Add an ingredient` |
| E-01b | The same, on the recipes | S-05 | under the title: `Add ingredients to see what you can cook.`; the tabs read `(0)`, and the chip `All` lists every recipe with what it lacks |
| E-02 | A search or filter finds nothing | S-04 | `No items match.` and the button `Clear filters`, which clears the text, the zone and the card filter |
| E-02a | The same, in the picker | S-15 | `No ingredient matches “{text}”.`; the row `Add "{text}" as your own item` stays below it |
| E-03 | A tier has no recipe | S-05 | Ready Now: `Nothing is ready to cook yet.` Almost Ready: `Nothing is one ingredient away.` Smart Swap: `No swap makes a recipe possible right now.` Each with the button `Add an ingredient` |
| E-04 | No recipe is saved | S-05 saved mode | `Nothing saved yet.` and `Tap the heart on a recipe to keep it here.` |
| E-05 | Nothing needs attention | S-02 | the status card `Nothing needs attention` (not a button) |
| E-05a | The same, in the list | S-12 | `All clear` and `Nothing is close to its date.` |
| E-06 | A save failed | the surface of the failed action | `Couldn't save. Please try again.`, in the form or the footer that the surface names; the action stays enabled |
| E-07 | The kitchen is full | S-03 add mode | Save is off and the text `Your kitchen is full. Remove an item to add more.` shows under the button |
| E-08 | The day changed while the app is open | every surface with a day-based text | the texts, counts and orders are recomputed (R-00-7); nothing is announced |
| E-09 | Notifications are off in the system | S-13, S-14 | `Notifications are off for FoodSafe. Turn them on in Settings to get the daily reminder.` and the button `Open Settings`, which opens the app's page in the Settings app |
| E-09a | Alarms are off in the system | S-07 | `Alarms are off for FoodSafe, so nothing will ring when the app is closed. The countdown here still runs.` and the button `Open Settings` |
| E-09b | The alarm could not be set | S-07 | `The alarm could not be set. The countdown here is exact.` |
| E-10 | The data store or the content cannot be opened | the whole app | S-18 |
| E-11 | A cooking session was discarded after a long idle (B-22) | S-02 | no `Cooking now` card; the recipe's S-06 offers `Start Cooking` again |
| E-12 | Mail cannot be sent | S-19 | `Mail isn't set up on this phone.` with `Copy report` and the support address as text (S-19) |
