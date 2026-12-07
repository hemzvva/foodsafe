# Surface specs

What each screen of FoodSafe shows, what each control does, what the screen says when there is nothing to show or something goes wrong, and the checks that prove it. This is the contract of the Features layer and of the UI tests. The rules behind a number or a sentence are in `01-PRODUCT/BUSINESS-RULES.md`, what is stored is in `01-PRODUCT/DATA-MODEL.md`, why a choice was made is in `01-PRODUCT/DECISIONS.md`, and how a surface looks and moves is in `02-DESIGN/`. This document decides what a surface contains and does, not how it is drawn.

**Authority.** If this text and a rule of BUSINESS-RULES disagree, the rule and its oracle are right and this text has a defect. If this text and the mockup disagree, this text is right: the mockup is a reference for the visual identity and the experience, not a specification (`00-READ-FIRST/MISSION.md`). Every place where the kit leaves the mockup is tagged with its decision, so the owner can find and veto it.

## 0. How to read this document

**Surfaces.** Seventeen surfaces carry the ids S-01 to S-09 and S-12 to S-19. The two numbers between S-09 and S-12 are not used: the mockup's screens 10 and 11 are merged into S-05 and S-06, and the kit's ids keep one meaning each. S-02 to S-07, S-12 and S-13 come from mockup screens of the same number (S-03 is the mockup's screen 03, S-12 its screen 12); S-08 and S-09 are mockup screens 08 and 09 as sheets; S-01 is screen 01; S-14 to S-19 are ours, except that S-17 is a card of S-02.

**Element tables.** Each surface has a table of its elements. The first column is the element's name, which is also the end of its accessibility identifier: the element `banner` of S-02 has the identifier `s02.banner`. A UI test finds an element by this identifier and nothing else (R-00-11). The second column says where the element comes from, with one tag:

- `[SHOWN: NN:element-id]` the mockup shows it on screen NN as that element (`tools/replica-texts.json` lists the ids). A string between guillemets is verbatim from the mockup.
- `[DERIVED: reason]` the mockup does not show it, and it follows from something the mockup shows or from a rule.
- `[NECESSARY: reason]` the platform or a rule needs it.
- `[DECISION D-NN-k]` the kit chose it and leaves the mockup; the decision is in DECISIONS.
- `[REMOVED D-NN-k]` the mockup shows it and the app does not build it.

**Strings.** A text between guillemets is a verbatim string of the mockup and is used as written. A text between backticks is final copy of this kit, used as written, with `{name}`, `{n}` and similar for the part that the app fills in. No text is shown that this document does not write, except the words of the system (the date picker, the share sheet, the system alarm and notification, the Mail composer). Every text of the app is defined once in the code (`03-ENGINEERING/ARCHITECTURE.md`), so that a reviewer can compare the list with this document.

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
| N-05 | The cooking flow is S-05, S-06, S-07, S-16 on the stack of the Recipes tab; the card `Cook next` and the card `Cooking now` of S-02 enter it from Home by switching to that tab and pushing the surface on its stack. S-08 and S-09 are sheets of S-06. |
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

- R-00-1 **Counts.** A count of things reads `{n} items`, and `1 item` for one (`0 items` for none). The banner and the header of S-12 read `1 item needs attention` for one and `{n} items need attention` for every other number (the mockup's «3 items need attention» is the case 3).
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

## 3. Surfaces

## S-01 Welcome

**Purpose.** The first screen of a new install: one moment of the brand and one button. It is shown once. **Reached from** launch (N-08). **Leads to** S-14.

| Element | Where from | Content and behaviour |
|---|---|---|
| `wordmark` | [SHOWN: 01:wordmark] | The name `FoodSafe`, as hand-lettered art and not as typed text. VoiceOver reads `FoodSafe`. |
| `tagline` | [SHOWN: 01:tagline-line-1, 01:tagline-line-2] | «Good food.» and «Less waste.» on two lines; one element for VoiceOver. |
| `promise` | [SHOWN: 01:support-copy-line-1, 01:support-copy-line-2, 01:support-copy-line-3] | «Your kitchen.» «Your ingredients.» «Better meals.», three short lines; one element for VoiceOver. |
| `art` | [SHOWN: 01:sun-doodle, 01:grocery-bag, 01:decorative-stars] | The sun, the grocery bag and the stars: decoration, hidden from VoiceOver. The art ids are in `02-DESIGN/`. |
| `get-started` | [SHOWN: 01:get-started-button, 01:get-started-label] | «Get Started». Marks the welcome as passed and shows S-14. It is the only control. |
| sign-in | [REMOVED D-X-81] | The mockup's «Sign In» (01:sign-in-label) is not built: the app has no account (D-X-81). |

**Rules.**

- R-01-1 S-01 shows when, and only when, `welcomeDone` of the settings record is false. `get-started` sets `welcomeDone` before S-14 shows, so a launch after that never shows S-01, even when the app was closed on S-14.
- R-01-2 S-01 has no other control: no skip, no link, no sign-in.
- R-01-3 If writing `welcomeDone` fails, E-06 shows under the button and the screen stays.

**Acceptance.**

- A-01-1 A fresh install, through the model: the launch route is S-01 and no tab is shown.
- A-01-2 After `get-started`, `welcomeDone` is true and the route is S-14; a new launch from that state routes to S-14, not S-01.
- A-01-3 The UI test finds exactly one button on S-01, `s01.get-started`, and no text «Sign In».
- A-01-4 With `welcomeDone` and `starterDone` both true, the launch route is Home and S-01 cannot be reached.

## S-14 Starter picker

**Purpose.** So that Home is not empty on the first day: the person marks what they already have, and each pick becomes a row with the typical amount and an estimated date (B-20). It also offers the daily reminder once, where it can be understood. **Reached from** S-01 and from launch (N-08). **Leads to** the tabs, on Home.

| Element | Where from | Content and behaviour |
|---|---|---|
| `title` | [DECISION D-14-1] | `What's in your kitchen?` |
| `subtitle` | [DECISION D-14-1] | `Tap what you already have. Amounts and dates are typical guesses; you can change any of them later.` |
| `section-{category}` | [SHOWN: 02:category-vegetables, 02:category-fruits, 02:category-dairy, 02:category-grains, 02:category-proteins, 02:category-others] | The category's plural name, as the mockup's tile names it; only categories that have a starter ingredient get a section. |
| `tile-{ingredient}` | [DECISION D-14-1] | The ingredient's art and name. A toggle: a tap selects, a second tap deselects; the selected tile shows a check. Nothing is selected at the start. |
| `reminder` | [DECISION D-14-2] | The row `Daily reminder` with a switch, off at the start, and the line `Each evening at {time}: what to use first.`, where `{time}` is the default time of B-17 written by the system's time format. |
| `reminder-note` | [NECESSARY: the system can refuse the permission, and the person must be told why the switch went back] | E-09, under the row, only after a refusal. |
| `add` | [DECISION D-14-1] | The primary button. `Add to my kitchen` and off while nothing is selected; `Add 1 item` for one pick; `Add {n} items` for more. |
| `skip` | [DECISION D-14-1] | `Skip`. Leaves without adding a row. |

**Rules.**

- R-14-1 The tiles are the ingredients of the catalog whose `isStarter` is true, grouped by category in the order of R-00-9, and within a group by name in lower case and then by id. A category without a starter has no section.
- R-14-2 `add` writes one row for every selected tile in one operation (`applyStarter`: the catalog's amount, unit and zone, the date `today` plus the shelf life, the estimate flag on; B-20), sets `starterDone`, and shows the tabs on Home.
- R-14-3 `skip` sets `starterDone` and writes no row.
- R-14-4 The switch starts off. Turning it on asks for the permission for notifications (R-00-10). When it is granted, `reminderEnabled` is stored at once with the default minute of B-17 and the schedule of B-17 is made after the rows are added. When it is refused, the switch goes back to off and the note of E-09 shows. The switch does not wait for `add`.
- R-14-5 Closing the app on S-14 shows S-14 at the next launch: `starterDone` is still false. The selected tiles are not kept.
- R-14-6 When `applyStarter` fails, E-06 shows above the buttons and the selection is kept.
- R-14-7 Any number of tiles may be selected, up to all of them.

**Acceptance.** The catalog is C1.

- A-14-1 The sections and tiles of C1 are: Vegetables: Carrots, Garlic, Onion, Potatoes, Spinach, Tomatoes; Grains: Pasta, Rice; Proteins: Chicken Breast, Eggs; Others: Olive Oil, Pepper, Salt. That is 13 tiles, in this order, and no Fruits or Dairy section.
- A-14-2 With Spinach and Eggs selected, `add` reads `Add 2 items`; applying writes Spinach 250 g in the fridge expiring `2026-04-23` and Eggs 6 pcs in the fridge expiring `2026-05-16`, both with the estimate flag on, and `starterDone` becomes true.
- A-14-3 With nothing selected, `add` is off and `skip` is on; `skip` writes no row and sets `starterDone`.
- A-14-4 The reminder switch with the permission `notDetermined` asks once; `authorized` leaves the switch on and stores it; `denied` returns the switch to off and shows the note of E-09.
- A-14-5 After `add` or `skip`, a new launch routes to Home and never to S-14.
- A-14-6 When `applyStarter` throws `saveFailed`, no row is stored, E-06 shows, the selection is kept and `add` is on again.

## S-02 Home

**Purpose.** An overview and a start: what needs attention, what to cook next, and the way into the rest. It is not a list of the kitchen; S-04 is. **Reached from** the Home tab and launch. **Leads to** S-12, S-13, S-05 (saved), S-06, S-07, the Inventory tab with a filter, and S-15.

| Element | Where from | Content and behaviour |
|---|---|---|
| `title` | [SHOWN: 02:page-title] | «My Kitchen». |
| `saved` | [SHOWN: 02:favorite-icon] [DECISION D-02-2] | The heart button, label `Saved recipes`. Pushes S-05 in its saved mode (R-02-6). |
| `settings` | [DECISION D-X-78] | The gear button, label `Settings`. Pushes S-13. |
| `art` | [SHOWN: 02:home-icon, 02:header-sparkle, 02:quick-overview-star] | Decoration of the header and the heading, hidden from VoiceOver. |
| `cooking-now` | [DECISION D-02-5] | The card of a cooking session (R-02-5). |
| `overview-heading` | [SHOWN: 02:quick-overview-heading] | «Quick Overview». |
| `banner` | [SHOWN: 02:attention-summary, 02:attention-summary-icon] | The count text of R-00-1, «3 items need attention» for three, and the line of names (R-02-2). A button that pushes S-12. |
| `calm` | [DERIVED: when no row needs attention the banner has nothing to say, and the mockup shows no such state] | The status card `Nothing needs attention` (E-05). Not a button. |
| `card-expiring` | [SHOWN: 02:expiring-soon-card, 02:expiring-soon-icon, 02:expiring-title, 02:expiring-sub] | «Expiring Soon» and the count `{n} items` (R-02-3). |
| `card-low` | [SHOWN: 02:low-stock-card, 02:low-stock-icon, 02:low-stock-title, 02:low-stock-sub] | «Low Stock» and the count. |
| `card-almost` | [SHOWN: 02:almost-empty-card, 02:almost-empty-icon, 02:almost-empty-title, 02:almost-empty-sub] | «Almost Empty» and the count. |
| `cook-next` | [DECISION D-X-88] | The card of the recipe to cook next (R-02-4). |
| `month` | [DECISION D-X-86] | The This-month card, S-17. |
| `add` | [DECISION D-X-79] | The round `+` button of N-03; label `Add ingredient`. Presents S-15. |
| `tabs` | [SHOWN: 02:bottom-navigation, 02:tab-home, 02:tab-inventory, 02:tab-recipes] | N-01. The mockup's fourth tab «More» (02:tab-more) is [REMOVED D-X-77]. |
| zones, search, categories | [REMOVED D-02-1] | The mockup repeats three things of other surfaces on Home: the zone chips (02:storage-fridge, 02:storage-pantry, 02:storage-freezer) and the search field (02:search-field) belong to S-04, and the category tiles (02:category-vegetables to 02:category-others, 02:category-leaves) belong to S-15. Home keeps the overview only (D-02-1). |
| `empty` | [DERIVED: a kitchen without rows has no overview, and the starter list can be skipped] | E-01. |

**Order, top to bottom.** The header (`title`, `saved`, `settings`); `cooking-now` when a session exists; `overview-heading`; `banner` or `calm`; the three cards; `cook-next` when B-21 gives a recipe; `month` when S-17 has something to show; the `add` button floats over the content. When the kitchen has no row, E-01 replaces everything between the header and the end.

**Rules.**

- R-02-1 The blocks, their order and their conditions are those of the paragraph above, and a block that is not shown leaves no gap and no placeholder.
- R-02-2 The banner shows when the alert set of B-02 holds at least one row. Its first line is the count text of R-00-1. Its second line is the names of the first three rows of the set, in the order of B-12, joined by `, `, followed by ` and {n} more` when the set holds more than three, where n is the count minus three. The names are the `alert_rows` of B-21; the suffix is this screen's. The banner is a button.
- R-02-3 The three cards show the counts of B-21 (expiring, low stock, almost empty) written as `{n} items` by R-00-1. A card with a count above zero is a button: it switches to the Inventory tab and sets the card filter `expiring`, `low` or `almost` of S-04. A card with a count of zero is quiet: no chevron, no pressed state, and VoiceOver does not announce it as a button (R-00-4). The mockup's «2 items · within 24h» keeps its count and drops the words after it: B-02 counts calendar days and includes rows already past their date, so those words would not be true, and a number of hours in the text would drift away from the policy (D-02-3).
- R-02-4 The `cook-next` card shows the recipe that B-21 returns first: its art, the label `Cook next`, the title, the time and servings as R-00-15 writes them with the servings chosen for that recipe (R-05-3), and below it the line of B-21. A tap pushes S-06 of that recipe on the Recipes tab. When B-21 returns no recipe, the card is not there.
- R-02-5 The `cooking-now` card shows when a cooking session exists: the label `Cooking now`, the recipe title, «Step 2 of 7» written as `Step {n} of {m}`, and, when a timer of the session is running or finished, the label of the timer that ends first (B-22: `03:42 left` or `Time's up`), refreshed every second while the card is on screen. A tap pushes S-07 on the Recipes tab, at the step that the session holds.
- R-02-6 The heart pushes S-05 in its saved mode (S-05, R-05-8). The gear pushes S-13. The `add` button presents S-15.
- R-02-7 Every count and text of the screen follows the kitchen at once: after an add, an edit, a removal, an Undo or a cook anywhere, the screen shows the new state without a refresh gesture (R-00-7 for the day).
- R-02-8 The states `empty` (no row), `calm` (rows, empty alert set) and the banner (rows, non-empty alert set) exclude each other.

**Acceptance.** Fixtures K1, K2, K5, K6 and the date `2026-04-18` unless a check says otherwise.

- A-02-1 K2: the banner reads `3 items need attention` and its names line reads `Ground Beef, Spinach, Mozzarella Cheese`.
- A-02-2 K1: the banner reads `4 items need attention` and its names line reads `Ground Beef, Spinach, Mozzarella Cheese and 1 more`.
- A-02-3 K6: there is no banner; the status card `Nothing needs attention` shows; the three cards read `0 items` and none is a button.
- A-02-4 A kitchen with no row: E-01 shows with the button `Add an ingredient`; there is no banner, no card, no `cook-next`.
- A-02-5 K5: `cook-next` shows Tomato Pasta, `15 min · 3 servings` and the line `All ingredients available`. K6: Lentil Soup, `40 min · 4 servings`, `Swap: chicken breast → lentils`. K1: no `cook-next`.
- A-02-6 K5 with the Tomatoes expiring on `2026-04-20`: the banner reads `1 item needs attention` with the names line `Tomatoes`, and the `cook-next` line reads `Uses your tomatoes` for Tomato Pasta.
- A-02-7 K2: the card `card-low` is a button; its tap sets the filter `low` on the Inventory tab, whose list is Chicken Breast, Eggs, Pasta, Olive Oil, in this order.
- A-02-8 The card counts of K2 are `2 items`, `4 items`, `2 items` (expiring, low stock, almost empty); those of K1 are `2 items`, `0 items`, `0 items`, and the last two cards are quiet.
- A-02-9 While K2 is shown, the clock moves from `2026-04-18` to `2026-04-19`: the banner reads `4 items need attention` and `card-expiring` reads `3 items`.
- A-02-10 A session of Tomato Pasta at step 2 with its step-2 timer of 480 seconds started 258 seconds ago: `cooking-now` shows `Tomato Pasta`, `Step 2 of 7` and `03:42 left`. With no session the card is not there.
- A-02-11 UI test: the heart opens S-05 in its saved mode, the gear opens S-13, `s02.add` opens S-15, and the banner opens S-12.
- A-02-12 UI test: the identifier `s02.add` exists on S-02 and `s04.add` on S-04, and no add button exists on S-05, S-06, S-07 or S-12.

## S-17 This-month card

**Purpose.** A small tally, so that the person sees what using food in time adds up to. It is a card of S-02, not a screen of its own, and has no action. The two numbers and the card are ours (D-X-86).

| Element | Where from | Content and behaviour |
|---|---|---|
| `title` | [DECISION D-X-86] | `This month`. |
| `used` | [DECISION D-X-86] | The number `usedInTime` of B-18 and the label `Used in time`. |
| `thrown` | [DECISION D-X-86] | The number `thrownAway` of B-18 and the label `Thrown away`. |
| `note` | [DECISION D-X-86] | `Nothing thrown away so far. Nice.`, only when `thrownAway` is 0 and `usedInTime` is at least 1. |

**Rules.**

- R-17-1 The card shows when `usedInTime` plus `thrownAway` is above zero, and is not there otherwise. It is not a button: no chevron, no pressed state.
- R-17-2 The numbers are those of B-18 for the calendar month of now, with the month taken in the calendar and time zone of the phone; the caller converts each event's instant first (B-18).
- R-17-3 The card changes when a removal or an Undo changes the numbers (R-00-5).

**Acceptance.**

- A-17-1 Four events in April, three `used` with days left 0, 1 and -1 and one `thrownAway`, and now in April: `used` reads 2 and `thrown` reads 1; the note is not shown.
- A-17-2 With only `used` events of days left 0 or more and no `thrownAway`, the note shows.
- A-17-3 With no event, or with only a `used` event whose days left are below 0, the card is not there.
- A-17-4 An event at the last second of April is counted in April, and one at the first instant of May is not counted when now is in April; the phone's time zone decides the date of an instant.

## S-04 Inventory

**Purpose.** The whole kitchen as one list that shows what is close to its date, what is running low, and where things are. **Reached from** the Inventory tab, and from the cards of S-02. **Leads to** S-03 (edit), S-15 through the `+` button.

| Element | Where from | Content and behaviour |
|---|---|---|
| `title` | [SHOWN: 04:page-title] | «Inventory». |
| `back` | [REMOVED D-04-1] | The mockup shows a back button (04:back-button) on a screen that is also a tab. A tab has nothing behind it, so it is not built (D-04-1). |
| `search` | [SHOWN: 04:search-field, 04:search-placeholder] | The field, with the placeholder «Search…». R-00-12. |
| `zone-all`, `zone-fridge`, `zone-pantry`, `zone-freezer` | [SHOWN: 04:filter-all, 04:filter-fridge, 04:filter-pantry, 04:filter-freezer] | The chips «All», «Fridge», «Pantry», «Freezer», one selected, «All» at the start. |
| `card-filter` | [DECISION D-04-2] | A chip with the name of the card that was tapped on S-02, «Expiring Soon», «Low Stock» or «Almost Empty», and the button `×` (label `Clear filter`). Shown only while a card filter is set. |
| `row` | [SHOWN: 04:tomato-row, 04:tomato-art, 04:tomato-name, 04:tomato-meta, 04:tomato-exp] | One row of the kitchen (R-04-2). |
| `date-badge` | [SHOWN: 04:tomato-expiry-pill, 04:tomato-soon] | The badge of B-03: «Soon» or `Expired`. |
| `stock-badge` | [DECISION D-04-4] | The state of B-11, «Low Stock» or «Almost Empty», when the row has one. A row can show both badges. |
| `estimate-note` | [DECISION D-X-87] | The footer of R-04-6. |
| `add` | [DECISION D-X-79] | The round `+` button of N-03; label `Add ingredient`. |
| `empty`, `no-match` | [DERIVED: a list needs a state for no row and for no match] | E-01a and E-02. |
| `tabs` | [SHOWN: 04:bottom-navigation, 04:tab-home, 04:tab-inventory, 04:tab-recipes] | The tab bar of N-01: «Home», «Inventory», «Recipes». |
| `tab-more` | [REMOVED D-X-77] | The mockup's fourth slot «More» is not built (N-01). |

**Rules.**

- R-04-1 The list is the rows of the kitchen in the order of B-12, kept by three filters that all must hold: the zone chip («All» keeps every zone), the card filter, and the search text (B-12: search keeps the order it is given). The card filters are `expiring` (the rows of the Expiring Soon card, B-02), `low` (state «Low Stock», B-11) and `almost` (state «Almost Empty»).
- R-04-2 A row shows, in this order: the art of its ingredient (an own item shows the generic item art of `02-DESIGN/`); the name; the line `{amount} · {Zone}` with the amount written by B-05 and the zone's name, as the mockup's «6 pcs · Fridge» and «1 L · Pantry»; the line of B-03 (`Exp: 2 days`, `Exp: ~5 days` for an estimate, `Expired 1 day ago`); the date badge of B-03 when it gives one; the stock badge of B-11 when it gives one.
- R-04-3 A tap on a row presents S-03 in edit mode for that row. A swipe on a row shows two actions, `Used up` and `Thrown away`, which do what the same buttons of S-03 do (B-18, R-03-7) without opening the sheet and show the Undo bar (R-00-5). VoiceOver offers the same two as actions of the row.
- R-04-4 A card of S-02 selects this tab and sets the card filter, and sets nothing else: the zone chip and the search text are left as they are. The filter is cleared by `×`, by `Clear filters` (E-02), and when another tab is selected.
- R-04-5 The zone chip and the search text are kept while the app runs, also when the person visits another tab, and are not kept across a launch.
- R-04-6 When at least one visible row is an estimate (B-19), the footer `~ means an estimated date. Open an item to set the real one.` shows under the list; otherwise it does not (D-X-87).
- R-04-7 The list follows the kitchen at once (R-02-7). A row that leaves is animated out (`02-DESIGN/MOTION-AND-HAPTICS.md`).
- R-04-8 With no row in the kitchen the screen shows E-01a. With rows and filters that show none, it shows E-02. The two never show together.

**Acceptance.** `2026-04-18`.

- A-04-1 K1: the list reads Ground Beef, Spinach, Mozzarella Cheese, Tomatoes, Chicken Breast, Eggs, Pasta, Olive Oil, in this order.
- A-04-2 K1 with the chip «Fridge»: Ground Beef, Spinach, Mozzarella Cheese, Tomatoes, Chicken Breast, Eggs. Pasta and Olive Oil are not there.
- A-04-3 K3, the six rows of mockup 04, in the order of B-12: Spinach `Exp: 1 day`, Tomatoes `Exp: 2 days`, Chicken Breast `Exp: 3 days`, Eggs `Exp: 5 days`, Pasta `Exp: 6 months`, Olive Oil `Exp: 1 year`. The badge «Soon» shows on Spinach, Tomatoes and Chicken Breast and on no other row. Eggs reads `6 pcs · Fridge` and Olive Oil `1 L · Pantry`. The mockup's own order (Tomatoes, Eggs, Spinach, Pasta, Olive Oil, Chicken Breast) is not the order of B-12; B-12 wins (D-04-5).
- A-04-4 K2: Eggs shows the badge «Low Stock» and no date badge; Ground Beef shows «Almost Empty» and «Soon».
- A-04-5 K2 lists 8 rows.
- A-04-6 K1 with the text `OIL` and the chip «Pantry»: one row, Olive Oil. The text is trimmed and lower-cased (B-12).
- A-04-7 K1, swipe `Used up` on Spinach: the row leaves; the Undo bar reads `Used up: Spinach`; one event is stored, `used`, source `manual`, Spinach, 250 g, days left 1. `Undo` brings the row back with the same id and the same values and removes that event.
- A-04-8 A kitchen with no row shows E-01a. K1 with the text `zzz` shows E-02, and `Clear filters` brings the list back.
- A-04-9 A row that S-14 added on `2026-04-18` for Spinach reads `Exp: ~5 days` and the footer of R-04-6 shows; after the person chooses a date for it in S-03, the row reads `Exp: 5 days` without `~` and the footer is gone.
- A-04-10 The chips are «All», «Fridge», «Pantry», «Freezer», in this order.
- A-04-11 The card filter `low` on K2 lists Chicken Breast, Eggs, Pasta, Olive Oil, in this order, and shows the chip «Low Stock»; selecting the Home tab and then the Inventory tab again shows no chip.
- A-04-12 UI test: the swipe on a row reveals `Used up` and `Thrown away`, and the row's VoiceOver actions include both.

## S-03 Item sheet

**Purpose.** One form for adding an item and for changing one. In its edit mode it also removes the item as used up, thrown away or deleted (B-18). **Reached from** S-15 (add; pushed inside the sheet), a missing line of S-06 (add; a sheet of its own), and a row of S-04 or S-12 (edit; a sheet). **Leads to** back to where it came from.

| Element | Where from | Content and behaviour |
|---|---|---|
| `title` | [SHOWN: 03:page-title] | Add mode: «Add Ingredient». Edit mode: `Edit Ingredient` (D-03-1). |
| `dismiss` | [SHOWN: 03:back-button] [DECISION D-03-1] | The control at the top left: `Back` when S-03 was pushed inside S-15, `Close` when it is a sheet of its own. R-03-8. |
| `art` | [SHOWN: 03:ingredient-image-frame, 03:leaf-doodle] | The ingredient's art in a frame; the generic item art for an own item. |
| `name` | [SHOWN: 03:ingredient-name] | A catalog ingredient: its name as text. An own item: a text field with the placeholder `Name`. |
| `category` | [SHOWN: 03:ingredient-category-chip] | The chip with the category's singular name (R-00-9), «Vegetable» for Tomatoes. Not shown for an own item. |
| `owned` | [DERIVED: the owned line of B-27 tells the person what the kitchen already holds before they add more] | Add mode only: `You have 450 g`, the text of B-27. Absent when the person owns none of it and for an own item. |
| `quantity` | [SHOWN: 03:quantity-label, 03:quantity-field] | The label «Quantity», a field with the decimal keypad, and the buttons `−` and `+` (R-03-4). |
| `unit` | [SHOWN: 03:unit-picker] | A menu of `g`, `ml`, `L`, `pcs`, `cloves`. |
| `zone` | [SHOWN: 03:storage-zone-label, 03:storage-pantry, 03:storage-fridge, 03:storage-freezer] | The label «Storage Zone» and a segmented control with «Fridge», «Pantry», «Freezer» in the order of R-00-9. The mockup lists Pantry first on this screen and Fridge first on S-02 and S-04; one order is used (D-X-92). |
| `date` | [SHOWN: 03:expiration-label, 03:expiration-picker] | The label «Expiration Date» and a date control that shows the day in the system's format, as the mockup's «Apr 20, 2026» does. While the estimate flag is on, under it: `Estimated from typical shelf life. Choose a date to set your own.` |
| `notes` | [SHOWN: 03:notes-label, 03:notes-optional, 03:notes-field, 03:notes-placeholder] | The label «Notes» followed by «(optional)», and a field with the placeholder «e.g. organic, fresh, etc.». |
| `save` | [SHOWN: 03:save-button, 03:save-label] | «Save». |
| `used-up`, `thrown-away`, `delete` | [DECISION D-X-86] | Edit mode only: three buttons under the form, `Used up`, `Thrown away`, `Delete` (R-03-7). |
| `removal-note` | [DECISION D-X-86] | Edit mode only, under the three buttons: `Used up and Thrown away count in This month. Delete does not.` |
| `error` | [NECESSARY: a write can fail and the person must see it where they pressed] | E-06 or E-07, under `save`. |

**Rules.**

- R-03-1 Add mode opens for a catalog ingredient or for an own item. Edit mode opens for an existing row, with the values it stores. The same form serves both.
- R-03-2 Add mode starts with the catalog's quantity, unit and zone for a catalog ingredient and with an expiry day of `today` plus the shelf life, the estimate flag on, and no note (B-19, B-20). An own item starts with the quantity 1, the unit `pcs`, the zone «Pantry», no date, and the name that was typed in S-15 (D-03-2).
- R-03-3 A date is required. `save` is off while the item has none; a catalog ingredient has its estimated day from the start and an own item gets one when the person chooses it. Choosing a date, also the one that is shown, clears the estimate flag, and nothing else clears it (B-19).
- R-03-4 The quantity is a number above 0 with at most two decimals, and not above the limit of `DATA-MODEL.md` §5. The typed text is prepared before it is read: a single `,` is read as `.`, a leading `.` gets a `0` in front of it, a trailing `.` is dropped; then `DecimalSupport.parseDecimal` reads it (CORE-API C-4). An unreadable text or a zero keeps `save` off and shows `Enter an amount above 0.`; more than two decimals shows `Use at most two decimals.`; a number above the limit shows `That amount is too large.`, all under the field. The buttons `−` and `+` change the amount by the step of B-24; `−` is off where B-24 gives no smaller value, and `+` is off where the next value would pass the limit. Changing the unit changes the unit and leaves the number as typed; nothing is converted.
- R-03-5 The name of an own item and the note are cleaned as `FieldText.clean` says (DATA-MODEL §5): control characters become spaces, the ends are trimmed, and the name is cut to 60 and the note to 200 scalars. `save` is off while the name of an own item is empty after cleaning.
- R-03-6 `save` in add mode stores the row with `add`. It returns to S-15 when S-03 was pushed there, and closes when S-03 is a sheet of its own, and shows no toast and no Undo bar. `save` in edit mode stores the changes with `update` and closes the sheet. A row's starting quantity follows DATA-MODEL (`update` raises it when the new quantity is higher, D-X-72).
- R-03-7 In edit mode the three buttons remove the row: `Used up` writes the outcome `used` with source `manual`, `Thrown away` writes `thrownAway` with source `manual`, `Delete` writes nothing (B-18). Each closes the sheet and shows the Undo bar of R-00-5 on the surface below: `Used up: {name}`, `Thrown away: {name}`, `Deleted: {name}`. The outcome takes the quantity and the days left of the row as it is stored; edits that were typed in the form and not saved are not used.
- R-03-8 With unsaved changes, that is when the form differs from its starting values, `dismiss` and a swipe down ask `Discard changes?` with the buttons `Discard` and `Keep editing`. With no change, they leave at once.
- R-03-9 When the kitchen already holds the most rows the store allows, `add` would fail with `full` (DATA-MODEL §6): `save` is off in add mode and E-07 shows. This is checked when the sheet opens and again when `save` is pressed.
- R-03-10 A write that fails shows E-06 under `save`, keeps the sheet open and keeps what the person typed (R-00-8).
- R-03-11 The owned line comes from `you_have_text` of B-27 over every row of the ingredient, expired rows included, and is shown in add mode only (D-03-3).

**Acceptance.** `2026-04-18`; catalog C1.

- A-03-1 Add mode for Tomatoes: title «Add Ingredient», chip «Vegetable», quantity `500`, unit `g`, zone «Fridge», date `2026-04-25`, estimate on, `save` on.
- A-03-2 Add mode for an own item `Zzz`: quantity `1`, unit `pcs`, zone «Pantry», no date, `save` off. Choosing `2026-05-01` turns `save` on, and the stored row has that day and no estimate flag.
- A-03-3 Tomatoes: choosing the day `2026-04-25` (the day shown) clears the estimate flag; changing the quantity from 500 to 510 does not clear it.
- A-03-4 The buttons follow B-24: 500 g goes to 510 g and 490 g; 1 g has no `−`; 1 L goes to 1.1 L; 1 pcs goes to 1.5 pcs; at 99,999.99 `+` is off.
- A-03-5 In `L`, the text `0,5` is read as 0.5 and is valid; `0` keeps `save` off with `Enter an amount above 0.`; `1.234` keeps it off with `Use at most two decimals.`; `100000` keeps it off with `That amount is too large.`; the text `.5` is read as 0.5 and `5.` as 5.
- A-03-6 The own-item name `  Zzz  ` is stored as `Zzz`; a name of 61 characters is cut to 60 and a note of 201 characters to 200.
- A-03-7 K1, edit mode on Tomatoes: `Used up` removes the row and stores `used`, `manual`, Tomatoes, 500 g, days left 2, and the bar reads `Used up: Tomatoes`; `Thrown away` stores `thrownAway` and the bar reads `Thrown away: Tomatoes`; `Delete` stores no event and the bar reads `Deleted: Tomatoes`. `Undo` restores the row in each case, and removes the event where there is one.
- A-03-8 K1, add mode for Eggs: the owned line reads `You have 6 pcs`. Add mode for Lentils: no owned line. Edit mode never shows the line.
- A-03-9 With the kitchen full, add mode shows E-07 and `save` is off; after one row is removed it is on.
- A-03-10 Edit mode with the quantity changed: `dismiss` asks `Discard changes?`; `Keep editing` stays; `Discard` closes and stores nothing. With no change, `dismiss` closes at once.
- A-03-11 When `update` throws `saveFailed`, E-06 shows under `save`, the sheet stays open and the typed values stay.
- A-03-12 Edit mode on a row that is an estimate shows the caption under the date; `save` without touching the date keeps the estimate flag on.
- A-03-13 UI test: `s03.save` exists on both modes, `s03.used-up`, `s03.thrown-away` and `s03.delete` exist in edit mode only.

## S-15 Add picker

**Purpose.** Finding the ingredient to add: by category when the person is browsing, by text when they know the name, and as an own item when it is not in the catalog. It stays open so that several items can be added one after the other. **Reached from** the `+` button of S-02 and S-04. **Leads to** S-03 in add mode.

| Element | Where from | Content and behaviour |
|---|---|---|
| `title` | [DECISION D-X-79] | `Choose Ingredient`. |
| `done` | [DECISION D-X-79] | `Done`, at the top right. Closes the sheet. |
| `search` | [SHOWN: 02:search-field, 02:search-placeholder] | The field with the placeholder «Search ingredients…», which is the mockup's Home field moved here. R-00-12. |
| `category-{id}` | [SHOWN: 02:category-vegetables, 02:category-fruits, 02:category-dairy, 02:category-grains, 02:category-proteins, 02:category-others] | A tile with the art and the plural name of a category. Shown when the search text is empty. |
| leaves tile | [REMOVED D-15-2] | The mockup's seventh tile «Leaves» (02:category-leaves) matches no category of the catalog: the catalog has six (D-15-2). |
| `row-{ingredient}` | [DECISION D-X-79] | A catalog row (R-15-3). |
| `added-mark` | [DECISION D-X-79] | The check and the word `Added` on a row that was added in this sheet. |
| `own-item` | [DERIVED: B-27 ends the search list with a row for an item that the catalog does not have] | The row `Add "{text}" as your own item`. |
| `no-match` | [DERIVED: a search can find nothing] | E-02a. |

**Rules.**

- R-15-1 With an empty text the sheet shows the six category tiles in the order of R-00-9. A tap on a tile shows the list of that category (B-27 `catalog_category`) under the title of the category's plural name, with a back control to the tiles.
- R-15-2 With a text the sheet shows the list of `catalog_search` (B-27) in its order, then the own-item row when B-27 offers it. Its text is the one `custom_item_name` gives.
- R-15-3 A catalog row shows the art, the name, the shelf text of B-27 (`about 5 days`), and below it the owned line of B-27 (`You have 500 g`) when the person owns some. A tap pushes S-03 in add mode for that ingredient. The own-item row pushes S-03 in add mode for an own item with the name filled in (S-03, R-03-2).
- R-15-4 After `save` in S-03 the sheet shows again as it was, with the search text or category it had, and the row that was added carries the `added-mark` and an updated owned line for as long as the sheet is open. The person can add another item or press `done` (D-X-79).
- R-15-5 `done` closes the sheet. A new opening starts with an empty text and the tiles.
- R-15-6 An ingredient is listed once in any list.

**Acceptance.** Catalog C1; kitchen K1 for the owned lines.

- A-15-1 The text `egg` finds Eggs.
- A-15-2 The empty text shows six tiles: Vegetables, Fruits, Dairy, Grains, Proteins, Others.
- A-15-3 The category Others lists Basil, Coconut Milk, Olive Oil, Pepper, Salt, Soy Sauce, Vegetable Broth, in this order.
- A-15-4 The text `  Zzz  ` finds nothing and offers the row `Add "Zzz" as your own item`; its tap opens S-03 with the name `Zzz`.
- A-15-5 The text `EGGS` offers no own-item row, because it equals a catalog name ignoring capital letters; the text `egg` offers the row beside Eggs.
- A-15-6 The text `mince` finds Ground Beef through its alias.
- A-15-7 K1: the row of Tomatoes shows `You have 500 g` and the row of Eggs `You have 6 pcs`; the row of Lentils shows no owned line.
- A-15-8 The shelf texts are `about 7 days` for Tomatoes, `about 5 days` for Spinach, `about 21 days` for Onion, `about 1 year` for Olive Oil and `about 2 years` for Salt.
- A-15-9 K1: after Tomatoes is saved from the sheet with its defaults, the picker shows the row with the `added-mark` and the owned line `You have 1000 g`, and the sheet is still open.
- A-15-10 `done` closes the sheet; opening it again shows the tiles and an empty field.

## S-12 Use First

**Purpose.** The rows that need to be used now, and a quick way to say that one is used. It is the mockup's «Expiration Priority» screen. **Reached from** the banner of S-02 and from the daily reminder (N-09). **Leads to** S-03 (edit), the Recipes tab.

| Element | Where from | Content and behaviour |
|---|---|---|
| `title` | [SHOWN: 12:page-title] | «Expiration Priority». |
| `header` | [SHOWN: 12:alert-card, 12:alert-icon] [DECISION D-12-1] | The count text of R-00-1, «3 items need attention» for three, in place of the mockup's «3 items need to be used within 24–48 hours» (D-12-1). |
| `row` | [SHOWN: 12:spinach-priority, 12:spinach-priority-art, 12:spinach-title, 12:spinach-exp] | One row of the alert set (R-12-2). |
| `check` | [SHOWN: 12:spinach-checkbox] [DECISION D-12-3] | The circle at the end of a row; label `Mark {name} as used up`. |
| `tips` | [SHOWN: 12:tips-card, 12:tips-icon, 12:tips-title, 12:tips-copy-line-1, 12:tips-copy-line-2] | The title «Tips» and the text «Use these ingredients first to reduce food waste!». |
| `find-recipes` | [DECISION D-12-2] | The button `Find recipes` in the Tips card. |
| `all-clear` | [DERIVED: the list can become empty while the screen is open] | E-05a. |

**Rules.**

- R-12-1 The list is the alert set of B-02 (the rows with 2 days left or fewer, rows past their date included), in the order of B-12.
- R-12-2 A row shows the art, the name, and the detail text of B-03 (`Expires in 1 day`, `Expires today`, `Expired 2 days ago`, `Expires in ~1 day` for an estimate), and the check.
- R-12-3 The check removes the row as `Used up`: the outcome `used`, source `manual`, with the quantity and the days left of the row (B-18), and shows the Undo bar (R-00-5). A tap on the rest of the row presents S-03 in edit mode, where `Thrown away` and `Delete` are. A swipe offers `Used up` and `Thrown away` as on S-04 (R-04-3).
- R-12-4 `find-recipes` selects the Recipes tab and leaves S-12 open on the stack of Home. The order of the recipes there already prefers those that use these rows (B-09).
- R-12-5 The header and the list follow the kitchen at once (R-02-7). When the last row leaves, the list is replaced by E-05a, and the Undo bar stays until its time is over.
- R-12-6 The mockup shows its three rows as Spinach, Ground Beef, Mozzarella Cheese. B-12 puts Ground Beef before Spinach (equal days, then the name); B-12 wins (D-12-4).

**Acceptance.** `2026-04-18`.

- A-12-1 K2: the first three lines read `Expires in 1 day` (Ground Beef), `Expires in 1 day` (Spinach), `Expires in 2 days` (Mozzarella Cheese).
- A-12-2 K1: four rows, Ground Beef `Expires in 1 day`, Spinach `Expires in 1 day`, Mozzarella Cheese `Expires in 2 days`, Tomatoes `Expires in 2 days`; the header reads `4 items need attention`.
- A-12-3 K2, the check of Spinach: the row leaves, the header reads `2 items need attention`, one event is stored, `used`, `manual`, Spinach, 250 g, days left 1, and the bar reads `Used up: Spinach`. `Undo` brings the row back and removes the event.
- A-12-4 When the last row of the alert set is removed, the list shows `All clear` and `Nothing is close to its date.`, and the Undo bar is still there.
- A-12-5 A row 2 days past its date reads `Expired 2 days ago` and is the first row; its check stores `used` with days left -2, which S-17 counts in neither number.
- A-12-6 A row that is an estimate reads `Expires in ~1 day` for one day left.
- A-12-7 `find-recipes` selects the Recipes tab and S-12 is still open when the Home tab is selected again.

## S-05 Recipe suggestions

**Purpose.** What the person can cook with what they have, grouped by how close each recipe is. It is the root of the Recipes tab and, in its saved mode, the list of the recipes that the person saved. It merges the mockup's screens 05 and 10. **Reached from** the Recipes tab, the heart of S-02 (saved mode) and the button `Find recipes` of S-12. **Leads to** S-06, and S-15 through the button of E-03.

| Element | Where from | Content and behaviour |
|---|---|---|
| `title` | [SHOWN: 05:page-title] | «Recipe Suggestions». The mockup's screen 10 titles the same list «Meal Suggestions» (10:page-title); one title is used (D-05-5). In saved mode the title reads `Saved recipes` (R-05-8). |
| `back` | [REMOVED D-X-77] | The mockup shows a back button (05:back-button) on a surface that is also a tab. A tab root has nothing behind it, so it is not built; saved mode is pushed and shows the system's back control. |
| `caption` | [SHOWN: 05:based-on, 05:based-on-label] | «Based on your kitchen». With no row in the kitchen E-01b shows instead. |
| `chip-ready`, `chip-almost`, `chip-swap` | [SHOWN: 10:ready-tab, 10:almost-tab, 10:swap-tab, 10:tab-ready, 10:tab-almost, 10:tab-smart] | The three tier chips, each written by B-09 with its count. «Ready Now (2)» is the mockup's example. |
| `chip-all` | [DECISION D-05-1] | The chip `All (n)`, n being the number of recipes of the content. |
| `section-heading` | [REMOVED D-05-1] | The heading «Ready Now» above the first card (05:ready-now-heading) is the job of the chips. |
| `for-you`, `by-ingredient`, `by-season` | [REMOVED D-05-1] | The mockup's three tabs «For You», «By Ingredient» and «By Season» (05:tab-for-you, 05:tab-by-ingredient, 05:tab-by-season). The tier chips are the split that the data supports. |
| `sort` | [REMOVED D-05-1] | «Sort: Best Match» (05:sort-picker, 05:sort-label). The list has one order, B-09. |
| `view-all` | [REMOVED D-05-1] | «View All Suggestions» (05:view-all-button, 05:view-all-label). The chip `All` does that job. |
| `card-{recipe}` | [SHOWN: 05:tomato-pasta-card, 05:tomato-pasta-thumb, 05:tomato-pasta-title, 05:tomato-pasta-meta] | One recipe (R-05-2). |
| `tier-{recipe}` | [SHOWN: 05:tomato-pasta-status, 05:chicken-status, 05:lentil-status] | The tier chip of the card: «Ready Now», «Almost Ready» or «Smart Swap». |
| `status-{recipe}` | [SHOWN: 05:chicken-missing, 05:lentil-swap-line, 10:meal-pasta-availability, 10:meal-curry-missing] | The status line of B-08. |
| `saved-mark` | [DECISION D-05-3] | A small heart on the card of a saved recipe. It is not a control. |
| `add` | [DERIVED: an empty tier needs a next step, and the button of E-03 presents the add picker] | The button `Add an ingredient` of E-03. |
| `empty` | [DERIVED: a chip, a kitchen and the saved list can each have nothing to show] | E-01b, E-03 and E-04. |

**Rules.**

- R-05-1 The list is the matches of `Matching.suggestions` over the rows of the kitchen, at the servings of R-05-3, in the order of B-09, kept by the selected chip: a tier chip keeps the recipes of its tier, and `All` keeps every recipe, those in no tier last.
- R-05-2 A card shows the recipe's hero art as a thumbnail, the tier chip (none for a recipe in no tier), the title, the time and servings of R-00-15 at the servings of R-05-3, and the status line of B-08 for those servings. A tap pushes S-06 for the recipe on the stack of the Recipes tab.
- R-05-3 The servings of a recipe are the number that the person chose for it in S-08, or its `baseServings` when none was chosen. The choice is kept while the app runs and not across a launch. Every surface that matches a recipe uses it: the cards here, the card `Cook next` of S-02 (R-02-4) and S-06.
- R-05-4 The chips scroll sideways when they do not fit. Exactly one is selected. A count follows the kitchen at once (R-02-7); the count of `All` is the number of recipes.
- R-05-5 The first selected chip is the first of Ready Now, Almost Ready and Smart Swap that has at least one recipe, and `All` when none has (D-05-2). It is worked out again each time the surface appears, until the person selects a chip; from then on the chip they selected stays selected while the app runs, also when its list becomes empty.
- R-05-6 A tier chip with no recipe shows its text of E-03 and the button `Add an ingredient`, which presents S-15. `All` is never empty, because the content has recipes.
- R-05-7 The caption «Based on your kitchen» shows when the kitchen has at least one row. With no row, E-01b shows in its place and every tier chip reads `(0)`. The surface follows the kitchen at once (R-02-7).
- R-05-8 **Saved mode** (D-05-3). The heart of S-02 pushes the surface on the stack of Home. The title reads `Saved recipes`, the system's back control shows, and there are no chips and no caption. The list is the saved recipes (`DATA-MODEL.md` §6, `saved()`), in the order of B-09 at the servings of R-05-3, each with the card of R-05-2. A saved id that the bundled content does not know is left out. With no saved recipe E-04 shows. A recipe leaves the list when the person removes the heart in S-06.

**Acceptance.** `2026-04-18`; catalog C1 (four recipes).

- A-05-1 K5: the chips read `Ready Now (2)`, `Almost Ready (0)`, `Smart Swap (0)` and `All (4)`, and Ready Now is selected. The list: Tomato Pasta (chip «Ready Now», `15 min · 3 servings`, `All ingredients available`), then Chicken Stir-fry (chip «Ready Now», `25 min · 2 servings`, `Missing: soy sauce (optional)`). The mockup lists the second recipe under «Almost Ready»; here a recipe that lacks only an optional line is Ready Now (D-X-69).
- A-05-2 K6: the chips read `Ready Now (0)`, `Almost Ready (0)`, `Smart Swap (1)` and `All (4)`, and Smart Swap is selected. The list: Lentil Soup (chip «Smart Swap», `40 min · 4 servings`, `Swap: chicken breast → lentils`). The mockup writes «Swap: chicken → lentils»; the line uses the catalog's name (D-X-96).
- A-05-3 K8: the chips read `Ready Now (1)`, `Almost Ready (1)`, `Smart Swap (0)`. Ready Now lists Chicken Stir-fry. Almost Ready lists Tomato Pasta (chip «Almost Ready», `15 min · 3 servings`, `Missing: pepper, basil (optional)`).
- A-05-4 The first selected chip: K5 Ready Now, K8 Ready Now, K6 Smart Swap, K1 `All`.
- A-05-5 K1, chip `All`: Tomato Pasta `Missing: garlic, salt, pepper`; Vegetable Curry `Missing: potatoes, onion, garlic`; Chicken Stir-fry `Missing: rice, broccoli, garlic`; Lentil Soup `Missing: onion, carrots, vegetable broth and 2 more`, in this order. No card has a tier chip.
- A-05-6 K5 with Tomato Pasta and Lentil Soup saved: saved mode reads `Saved recipes` and lists Tomato Pasta, then Lentil Soup; there are no chips. With nothing saved it shows E-04.
- A-05-7 K5, after the person chooses 4 servings for Tomato Pasta in S-08: the chips read `Ready Now (1)`, `Almost Ready (1)`, `Smart Swap (0)`, and the card of Tomato Pasta reads chip «Almost Ready», `15 min · 4 servings`, `Missing: tomatoes`. The card `Cook next` of S-02 then names Chicken Stir-fry.
- A-05-8 K6 with the chip `Ready Now (0)` selected: the list shows `Nothing is ready to cook yet.` and the button `Add an ingredient`.
- A-05-9 A kitchen with no row: the caption is replaced by `Add ingredients to see what you can cook.`, the three tier chips read `(0)`, the selected chip is `All (4)`, and the list is Vegetable Curry `Missing: potatoes, tomatoes, onion and 1 more`, Chicken Stir-fry `Missing: chicken breast, rice, broccoli and 2 more`, Tomato Pasta `Missing: pasta, tomatoes, olive oil and 3 more`, Lentil Soup `Missing: chicken breast, onion, carrots and 3 more`, in this order.
- A-05-10 UI test: `s05.chip-ready`, `s05.chip-almost`, `s05.chip-swap` and `s05.chip-all` exist, and a tap on `s05.card-tomato-pasta` shows S-06.

## S-06 Recipe detail

**Purpose.** One recipe: what it needs, what the kitchen has, how it is made, and the way to start. It merges the mockup's screens 06 and 11 (D-06-1). **Reached from** a card of S-05, the card `Cook next` of S-02. **Leads to** S-08, S-09, S-03 (add a missing line), S-07.

| Element | Where from | Content and behaviour |
|---|---|---|
| `hero` | [SHOWN: 06:hero-dish, 11:hero-dish] | The recipe's hero art (`heroArtId`) at the top. |
| `back` | [SHOWN: 06:back-button, 11:back-button] | The system's back control. |
| `heart` | [SHOWN: 06:favorite-button] | The heart. Label `Save recipe`; once saved, `Remove from saved`. R-06-7. |
| `share` | [DECISION D-06-5] | The button `Share missing ingredients` beside the heart. R-06-7. |
| `title` | [SHOWN: 06:recipe-title, 11:page-title] | The recipe's title. |
| `tier` | [SHOWN: 06:ready-now-chip, 06:ready-chip, 11:smart-swap-label, 11:smart-swap] | The tier chip of B-09: «Ready Now», «Almost Ready» or «Smart Swap». A recipe in no tier has no chip. |
| `status` | [DERIVED: the status line of B-08 says what is missing, as the cards of S-05 do] | The status line of B-08 for the servings shown, under the chip. |
| `meta` | [SHOWN: 06:time-meta, 06:time-servings, 11:time-meta] | The time and servings of R-00-15. |
| `servings` | [DECISION D-06-2] | The servings part of `meta` as a pill with a chevron; label `Servings: {n}. Change`. It presents S-08. |
| `tab-ingredients`, `tab-steps` | [SHOWN: 11:tab-ingredients, 11:tab-steps, 11:ingredients-tab, 11:steps-tab, 06:ingredients-heading] | A segmented control with «Ingredients» and «Steps»; «Ingredients» is selected on opening. |
| `add-symbol` | [REMOVED D-06-3] | The `+` beside the heading (06:add-ingredient-symbol). It would act on the whole list; the per-line `Add` replaces it. |
| `line-{ingredient}` | [SHOWN: 06:ingredient-list-container, 06:ingredient-pasta, 06:ingredient-pasta-art, 06:pasta-name, 06:pasta-amount] | One line of the recipe (R-06-2). |
| `add-{ingredient}` | [DECISION D-06-3] | The button `Add` on a line that is missing; label `Add {name} to your kitchen`. R-06-5. |
| `step-{n}` | [SHOWN: 11:step-1-number, 11:step-1-title, 11:step-1-copy] | One step (R-06-4). |
| `step-timer-{n}` | [DERIVED: a step with a timer shows its length so the person knows before they start] | The chip `Timer · 8 min` on a step that has a timer. It is not a control. |
| `start` | [SHOWN: 06:start-cooking-button, 06:chef-hat-icon, 06:start-cooking-label, 11:start-cooking-button, 11:start-cooking] | «Start Cooking», pinned at the bottom above the tab bar. R-06-6. |
| `start-over` | [DECISION D-06-4] | The button `Start over`, shown under `start` while a session of this recipe exists. |
| `error` | [NECESSARY: a write can fail and the person must see it where they pressed] | E-06 above `start`, for the heart and the start. |

**Rules.**

- R-06-1 On opening, the servings are those of R-05-3 and the person's swap choices are none, so every line shows what B-08 says. When a session of this recipe exists, the servings and the swaps are the session's (R-06-6).
- R-06-2 The lines are shown in the recipe's order. A line shows the ingredient's art, its catalog name (R-00-3), the amount for the servings (B-04, B-05) on the right, and the caption of R-00-16. A line that is available shows a check, label `In your kitchen`. The status of a line is the one of `Matching.match` for the servings, with the person's swap choices applied (R-06-3).
- R-06-3 A line whose B-08 status is `swap` shows the member that B-08 recorded until the person chooses in S-09 another member that the kitchen can supply, or `Don't Swap`. A line that is swapped, or that was declined, opens S-09 on a tap and shows a chevron. A declined line shows as missing (R-00-16) and Share lists it (B-23). A choice is kept for its ingredient while this surface is open and still holds when the servings change, as long as it can: a member that the kitchen can no longer supply (B-07) is replaced by the member of B-08, and a line whose B-08 status is no longer `swap` shows its own status. The tier chip and the status line are B-08's and do not follow the choices (D-09-1).
- R-06-4 The Steps tab lists the steps in order, each with its number, its title and its text, which are the ones S-07 shows. A step with a timer also shows the chip `Timer · ` and the length as B-22 writes it for an idle timer (`8 min`). The text of a step never depends on the servings.
- R-06-5 `Add` presents S-03 in add mode as a sheet of its own, for the ingredient of the line, with the catalog's defaults (R-03-2). When the sheet closes the lines, the chip and the status line are worked out again from the kitchen (R-02-7). A line that is optional and missing has `Add` too.
- R-06-6 `start` reads «Start Cooking» when no session exists. It stores a session with `startSession(recipeId:servings:swaps:now:)`, with the servings shown and, for each line that shows as swapped, the ingredient and its member, and pushes S-07 at step 1. It is allowed in every tier, and also when lines are missing, because the person may have what the kitchen does not record (D-06-4). When a session of this recipe exists, `start` reads `Continue Cooking` and pushes S-07 at the stored step; `start-over` asks `Start over?` with the message `Your progress and timers for {title} will be lost.` and the buttons `Start over` and `Cancel`, and on `Start over` ends the session (`endSession()`), after which `start` reads «Start Cooking» again. While a session of this recipe exists, the servings pill is not a control, a swap line opens nothing and has no chevron, and the servings and the swaps shown are the session's (D-06-6). When a session of another recipe exists (D-X-82), «Start Cooking» asks `Already cooking {other title}` with the message `Your progress and timers for {other title} will be lost.` and the buttons `Start this recipe` and `Cancel`; `Start this recipe` ends that session and then starts this one.
- R-06-7 The heart stores or removes the recipe with `setSaved`. It changes at once and goes back, with E-06 above `start`, when the write fails. `share` shows only when B-23 gives a text, that is when at least one line shows as missing or as missing optional, and hands that text to the system's share sheet.
- R-06-8 A write that fails when the person presses `start` shows E-06 above `start` and changes nothing (R-00-8).

**Acceptance.** `2026-04-18`; catalog C1.

- A-06-1 K5, Tomato Pasta: the chip is «Ready Now», `meta` reads `15 min · 3 servings`, the status line `All ingredients available`. The lines are Pasta 300 g, Tomatoes 400 g, Olive Oil 30 ml, Garlic 2 cloves, Basil 10 g (caption `Optional`), Salt 1 g, Pepper 2 g, each with the check. There is no `Add` button and no `share`. The mockup writes «Olive oil»; the line uses the catalog's name (D-X-96).
- A-06-2 K8, Tomato Pasta: the chip is «Almost Ready» and the status line `Missing: pepper, basil (optional)`. The Pepper line has the caption `Not in your kitchen` and `Add`; the Basil line has `Optional · Not in your kitchen` and `Add`; the other five lines have the check. `share` shows and hands over "For Tomato Pasta (3 servings):\n• Basil — 10 g (optional)\n• Pepper — 2 g".
- A-06-3 K5 with 4 servings chosen: the chip is «Almost Ready», `meta` reads `15 min · 4 servings`, the status line `Missing: tomatoes`. The lines are Pasta 400 g, Tomatoes 533 g (caption `Not enough`, with `Add`), Olive Oil 40 ml, Garlic 2.5 cloves, Basil 13 g, Salt 1.3 g, Pepper 2.7 g. The shared text is "For Tomato Pasta (4 servings):\n• Tomatoes — 533 g".
- A-06-4 K5 without its Tomatoes and Basil rows, 3 servings: the Tomatoes line reads `Not in your kitchen`, the Basil line `Optional · Not in your kitchen`, and the shared text is "For Tomato Pasta (3 servings):\n• Tomatoes — 400 g\n• Basil — 10 g (optional)".
- A-06-5 K6, Lentil Soup, 4 servings: the chip is «Smart Swap», `meta` reads `40 min · 4 servings`, the status line `Swap: chicken breast → lentils`. The Chicken Breast line reads 200 g with the caption `Swap: Lentils · 200 g`, a chevron, no check and no `Add`; the other five lines have the check (Onion 1 pcs, Carrots 2 pcs, Vegetable Broth 800 ml, Salt 2 g, Pepper 1 g). There is no `share`. After `Don't Swap` in S-09 the Chicken Breast line reads `Not in your kitchen` with `Add`, the chip is still «Smart Swap», and `share` hands over "For Lentil Soup (4 servings):\n• Chicken Breast — 200 g".
- A-06-6 The heart on a recipe that is not saved stores it and then reads `Remove from saved`; S-05 in saved mode lists the recipe. A second press removes it.
- A-06-7 K6, `Start Cooking` on Lentil Soup with the swap accepted: a session of `lentil-soup` is stored at step 1 with 4 servings and the swap chicken to lentils, `cook.start` is written, and S-07 shows.
- A-06-8 With a session of Tomato Pasta stored at step 3: S-06 of Tomato Pasta shows `Continue Cooking` and `Start over`, and the servings pill opens nothing. `Continue Cooking` shows S-07 at step 3. `Start over`, confirmed, removes the session and the button reads «Start Cooking».
- A-06-9 With a session of Tomato Pasta stored, «Start Cooking» on Lentil Soup asks `Already cooking Tomato Pasta`. `Cancel` changes nothing. `Start this recipe` replaces the session with one of Lentil Soup.
- A-06-10 K8, `Add` on the Pepper line of Tomato Pasta: S-03 opens in add mode for Pepper with the quantity `50`, the unit `g` and the zone «Pantry». After `Save` the sheet closes, the Pepper line has the check, the chip is «Ready Now» and the status line `Missing: basil (optional)`.
- A-06-11 The Steps tab of Tomato Pasta in C1 lists seven steps. Step 2 `Cook the pasta` has the chip `Timer · 8 min`; no other step has a chip.
- A-06-12 K1, Tomato Pasta (in no tier): there is no chip, the status line reads `Missing: garlic, salt, pepper`, and «Start Cooking» is enabled and stores a session.
- A-06-13 UI test: `s06.start` and `s06.heart` exist, `s06.line-tomato` exists, and `s06.servings` opens S-08.

## S-08 Servings sheet

**Purpose.** Choosing how many people the recipe is for and seeing what that does to every line and to what the kitchen can supply. It is the mockup's screen 08, as a sheet of S-06. **Reached from** the servings pill of S-06. **Leads to** back to S-06.

| Element | Where from | Content and behaviour |
|---|---|---|
| `title` | [SHOWN: 08:page-title] | «Portion Scaling». |
| `close` | [SHOWN: 08:back-button] [DECISION D-08-1] | `Close`. The mockup's back control becomes `Close`, because the surface is a sheet. |
| `summary` | [SHOWN: 08:recipe-summary-card, 08:recipe-summary-art, 08:recipe-summary-name] | The recipe's art and title; under the title the tier chip and the status line of B-08 for the draft servings. |
| `servings` | [SHOWN: 08:adjust-servings, 08:servings-label, 08:serving-1, 08:serving-2, 08:serving-3, 08:serving-4] [DECISION D-08-1] | The label «Adjust servings» and six pills, «1» «2» «3» «4» as in the mockup and `5` and `6`. One is selected. Labels `1 serving`, `2 servings`, up to `6 servings`. |
| `quantities-heading` | [SHOWN: 08:adjusted-quantities, 08:adjusted-quantities-heading] | «Adjusted Quantities». |
| `line-{ingredient}` | [SHOWN: 08:quantities-list, 08:qty-pasta, 08:qty-pasta-art, 08:pasta-name, 08:pasta-amount] | One line of the recipe (R-08-3). |
| `update` | [SHOWN: 08:update-recipe-button, 08:update-label] | «Update Recipe». |

**Rules.**

- R-08-1 The sheet opens with the draft equal to the recipe's current servings (R-05-3).
- R-08-2 A pill sets the draft. The amounts (B-04, B-05), the statuses (B-08), the tier chip and the status line are worked out again at once for the draft, with the same functions as S-06 and with the person's swap choices of S-06 applied (R-06-3).
- R-08-3 The list shows every line of the recipe in order, with art, name, the amount for the draft and the caption of R-00-16, and a check for a line that is available. It has no `Add` button and no chevron. The mockup's list leaves out Salt and Pepper; here every line shows (D-08-1).
- R-08-4 `update` stores the draft as the recipe's servings (R-05-3) and closes the sheet; S-06, S-05 and S-02 show the new servings at once. `close` and a swipe down leave the servings as they were.

**Acceptance.** `2026-04-18`; catalog C1.

- A-08-1 K5, Tomato Pasta, draft 3: pills `1` to `6` with 3 selected; the lines Pasta 300 g, Tomatoes 400 g, Olive Oil 30 ml, Garlic 2 cloves, Basil 10 g, Salt 1 g, Pepper 2 g; chip «Ready Now» and `All ingredients available`.
- A-08-2 The same, draft 4: Pasta 400 g, Tomatoes 533 g (caption `Not enough`), Olive Oil 40 ml, Garlic 2.5 cloves, Basil 13 g, Salt 1.3 g, Pepper 2.7 g; chip «Almost Ready» and `Missing: tomatoes`.
- A-08-3 The same, draft 1: Pasta 100 g, Tomatoes 133 g, Olive Oil 10 ml, Garlic 0.5 cloves, Basil 3.3 g, Salt 0.3 g, Pepper 0.7 g; chip «Ready Now».
- A-08-4 The same, draft 6: Pasta 600 g and Tomatoes 800 g, both with the caption `Not enough`; there is no chip; the status line reads `Missing: pasta, tomatoes`.
- A-08-5 `Update Recipe` with 4 selected closes the sheet and S-06 reads `15 min · 4 servings`; S-05 shows A-05-7.
- A-08-6 `Close` after selecting 5 leaves S-06 at 3 servings.
- A-08-7 K6, Lentil Soup, after `Don't Swap` at 4 servings: draft 5 shows the Chicken Breast line as `Not in your kitchen` and 250 g; the choice holds.

## S-09 Swap sheet

**Purpose.** Choosing what stands in for an ingredient the kitchen does not have, or keeping the recipe as it is. It is the mockup's screen 09, as a sheet of S-06. **Reached from** a line of S-06 that is swapped or whose swap was declined. **Leads to** back to S-06.

| Element | Where from | Content and behaviour |
|---|---|---|
| `title` | [SHOWN: 09:page-title] | «Ingredient Swaps». |
| `close` | [SHOWN: 09:back-button] [DECISION D-09-3] | `Close`. The mockup's back control becomes `Close`, because the surface is a sheet. |
| `intro` | [SHOWN: 09:intro] | «Try these swaps». |
| `original` | [SHOWN: 09:swap-lemon, 09:swap-lemon-art, 09:lemon-name, 09:swap-lemon-note, 09:lemon-sub] | The ingredient of the line: its art and catalog name, and the note «can be swapped with:». |
| `member-{ingredient}` | [SHOWN: 09:swap-lime, 09:swap-lime-art, 09:lime-name, 09:swap-lime-check, 09:swap-vinegar, 09:swap-vinegar-radio, 09:swap-orange-radio] | One member of the cluster, with a radio mark (R-09-2). |
| `decline` | [DECISION D-09-1] | The last row, `Don't swap`, with a radio mark. |
| `why` | [SHOWN: 09:why-heading, 09:why, 09:why-line-1, 09:why-1, 09:why-line-2, 09:why-2] | «Why?» and the cluster's two reason lines (R-09-5). |
| `use` | [SHOWN: 09:use-lime-button, 09:use-lime-label] | The button whose text is `Use {Member} Instead` for a selected member, as «Use Lime Instead» is in the mockup, and `Don't Swap` when the row `decline` is selected. |

**Rules.**

- R-09-1 The sheet lists the members of the cluster of the line's ingredient (`ContentBundle.clusterMembers`, in the authored order, the ingredient itself left out) that have a substitute amount (B-10), each with that amount for the servings shown, written by B-05.
- R-09-2 A member row shows the art, the catalog name, the substitute amount and a caption. A member that the kitchen can supply (B-07 on the substitute amount) shows the owned line of B-27, as `You have 500 g`. A member that it cannot supply shows `Not in your kitchen` or `Not enough` as R-00-16 chooses, is dimmed, and cannot be selected (D-09-2). Exactly one row is selected: a member or `decline`.
- R-09-3 The selected row on opening is the person's current choice for this line (R-06-3) and, with none, the member that B-08 recorded for the line.
- R-09-4 `use` stores the selected row as the choice for the line's ingredient (R-06-3) and closes the sheet. `close` and a swipe down leave the choice as it was.
- R-09-5 «Why?» shows the two reasons of the cluster, as the bundled content gives them (I-07); they are the same for every member of the cluster (D-X-95).

**Acceptance.** `2026-04-18`; catalog C1; kitchen K6.

- A-09-1 Lentil Soup, 4 servings, the Chicken Breast line: the sheet reads «Ingredient Swaps» and «Try these swaps»; the original row `Chicken Breast` with «can be swapped with:»; one member row, `Lentils`, with `200 g` and `You have 500 g`, selected; the row `Don't swap`; the button `Use Lentils Instead`.
- A-09-2 Selecting `Don't swap` changes the button to `Don't Swap`. Pressing it closes the sheet and S-06 shows the line as in A-06-5.
- A-09-3 «Why?» shows the two reasons of the cluster `protein` of C1: `Both are a main protein in this fixture.` and `Both cook in the same pot.`
- A-09-4 Through the model with an inline cluster of three members of which one has no usable row in the kitchen: that member's row reads `Not in your kitchen`, is dimmed, and a tap does not select it.
- A-09-5 `Close` after selecting `Don't swap` leaves the choice as it was.
- A-09-6 UI test: `s09.use` exists, and `s09.member-lentil` is selected on opening in K6.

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
- R-07-2 The step card shows the recipe's art, the recipe's title and `Step {n} of {m}`. The heading is the step's number, a full stop, a space and the step's title. The picture is the art of the step's picture id, one of five scenes (RC-13 of `01-PRODUCT/RECIPE-CONTENT-SPEC.md`); until the art of a scene exists, it is the recipe's own art, and the category art when the recipe has none. The text is the step's instruction, which never depends on the servings.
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

## S-13 Settings

**Purpose.** The few things the person can set or look up: the daily reminder, a way to report a problem, and facts about the app. The mockup's Settings has four rows, and three of them have no value in this app (D-X-81); what stays is the About row, and two rows of our own take the place of the others. **Reached from** the gear of S-02 (N-02). **Leads to** S-19 and the About page, both pushed on top of it.

| Element | Where from | Content and behaviour |
|---|---|---|
| `title` | [SHOWN: 13:page-title] | «Settings». |
| `reminder` | [DECISION D-13-1] | A row with the same look as the mockup's rows and the toggle drawn as the mockup draws its toggle: the title `Daily reminder`, the line `Each evening at {time}: what to use first.` (`{time}` is the stored time, written in the system's time format) and the switch. Same behaviour as in S-14 (R-14-4). |
| `reminder-time` | [DECISION D-13-1] | The row `Reminder time` with a compact time control. Shown only while the switch is on. |
| `reminder-note` | [NECESSARY: the system can refuse the permission, and the person must be told why the reminder will not ring] | E-09 under the row, with its button `Open Settings`. |
| `report` | [DECISION D-13-1] | A row with the title `Report a problem` and the line `Tell the developer what went wrong.` It pushes S-19. |
| `about` | [SHOWN: 13:about-row, 13:about-icon, 13:about-title, 13:about-sub, 13:about-subtitle] [DERIVED: the version text is read from the build and not typed, so that it stays right at every release] | The title «About» and the line `Version {x}`, where `{x}` is the short version of the build (R-13-6); the mockup's case is «Version 1.0.0». It pushes the About page. |
| `storage-zones` | [REMOVED D-X-81] | The mockup's row «Storage Zones» with «Pantry, Fridge, Freezer» (13:storage-zones-row, 13:storage-title, 13:storage-sub) is not built: the three zones are fixed and there is nothing to set. |
| `units` | [REMOVED D-X-81] | The mockup's row «Units» with «Grams, milliliters, pieces» (13:units-row, 13:units-title, 13:units-sub) is not built: the units are fixed by the rules (B-05) and nothing converts. |
| `offline` | [REMOVED D-X-81] | The mockup's row «Offline Mode» with «Works without internet» and its toggle (13:offline-row, 13:offline-toggle, 13:offline-title, 13:offline-sub) is not built: the app never needs a network, so the toggle would be a switch that changes nothing. |
| `tabs` | [SHOWN: 13:bottom-navigation, 13:tab-home, 13:tab-inventory, 13:tab-recipes] | The tab bar, shown (N-06), with Home as the selected tab. |
| `tab-more` | [REMOVED D-X-77] | The mockup's fourth tab «More» is not built (D-X-77). |
| `error` | [NECESSARY: a write can fail and the person must see where] | E-06, under the row whose control was used. |

**Rules.**

- R-13-1 The rows are, top to bottom: `reminder` (and `reminder-time` while the switch is on, and `reminder-note` when it applies), `report`, `about`. No other row exists.
- R-13-2 Turning `reminder` on asks for the permission for notifications when it is not decided (R-00-10). `authorized` stores `reminderEnabled` with the stored minute and replaces the daily requests (B-17). `denied` does not ask again: the switch returns to off and `reminder-note` shows. Turning it off stores `reminderEnabled` false, keeps the minute and removes the requests.
- R-13-3 `reminder-note` shows whenever the system's permission is `denied`, also when the switch is on (the person may have refused later, in the system's Settings). The screen reads the permission when it appears and each time the app becomes active, so the note disappears after the person allows notifications and returns.
- R-13-4 A change of `reminder-time` stores the new minute with `reminderEnabled` true and replaces the daily requests (B-17). The minute is a number from 0 to 1439; the control works with hours and minutes only.
- R-13-5 When a write throws `saveFailed`, the control goes back to its stored value and E-06 shows (R-00-8).
- R-13-6 `Version {x}` reads the key `CFBundleShortVersionString` of the app's Info.plist. When the key is missing the line reads `Version unknown`.
- R-13-7 The mockup's rows «Storage Zones», «Units» and «Offline Mode» do not appear, and the screen has no switch other than the reminder switch.

**The About page.** Pushed by `about`; title `About`.

| Element | Where from | Content and behaviour |
|---|---|---|
| `about-name` | [DECISION D-13-2] | The wordmark art of S-01 and the line `Version {x} ({build})`, where `{build}` is the key `CFBundleVersion`. |
| `about-line` | [DECISION D-13-2] | `Your kitchen stays on this phone. Nothing leaves it unless you send a report.` |
| `about-privacy` | [NECESSARY: Apple requires a link to the privacy policy inside the app (5.1.1(i))] | The row `Privacy policy`. Opens the address of the build value `FS_PRIVACY_URL` in the system's browser. |
| `about-support` | [NECESSARY: Apple requires an easy way to contact the developer (1.5)] | The row `Support`. Opens the address of the build value `FS_SUPPORT_URL` in the system's browser. |
| `about-licenses` | [NECESSARY: the licence of each bundled font asks that its text travels with the font] | The row `Licenses`. Pushes the Licenses page. |

**The Licenses page.** Pushed by `about-licenses`; title `Licenses`. It shows, for each of the three fonts in alphabetical order (Caveat Brush, Kalam, Patrick Hand), the font's name and then the full text of its licence file, as the file holds it (the file's first line is its copyright line). The files are the three of `assets/fonts/licenses/`, copied into the app bundle; the page reads them and types nothing of their text. A file that cannot be read shows the font's name and the line `This licence text could not be read.`, and the page still shows the others.

- R-13-8 The About page and the Licenses page have no control other than the three rows and the back control.
- R-13-9 (D-X-93) `about-privacy` and `about-support` show only when their build value is an address that starts with `https://`. The release check of `03-ENGINEERING/BUILD-ENVIRONMENT.md` fails the build when either value is empty, so a store build never lacks them.

**Acceptance.** A fresh install of version `1.0.0`, build `57`, permission for notifications not decided.

- A-13-1 The rows read: `Daily reminder` with the switch off, `Report a problem`, `About` with `Version 1.0.0`. There is no `reminder-time` row.
- A-13-2 Turning the switch on with the permission decided as `authorized` stores `reminderEnabled` true with minute 1080; the line reads `Each evening at 6:00 PM: what to use first.` in a phone set to the United States format; the `reminder-time` row shows.
- A-13-3 With the permission `denied`, turning the switch on leaves it off and shows E-09 with `Open Settings`. With the permission `notDetermined` the system asks once.
- A-13-4 Setting `reminder-time` to 07:30 stores minute 450 and keeps `reminderEnabled` true; the daily requests are replaced with the times of B-17.
- A-13-5 Turning the switch off and on again restores 07:30 (the minute is kept, DATA-MODEL §8).
- A-13-6 When `setReminder` throws `saveFailed`, the switch shows its stored value and E-06 shows.
- A-13-7 The About page shows `Version 1.0.0 (57)`, and the rows `Privacy policy` and `Support` when the build values are set and neither row when they are empty. The model test checks the address that the row would open; the UI test does not open the browser.
- A-13-8 The Licenses page holds the three font names and, for each, a text that equals the bundled file byte for byte (`LicensesScreenTests`).
- A-13-9 The UI test finds no text «Storage Zones», «Units» or «Offline Mode» on S-13 and exactly one switch.

## S-18 Data problem

**Purpose.** What the person sees when the data store or the bundled recipes cannot be opened, so that the app never opens to a blank or half-working screen. It explains in plain words, offers one more try and a report, and offers nothing that deletes data (D-X-74). The mockup has no such screen; the whole surface is ours (D-18-1). **Reached from** launch (N-08, E-10). **Leads to** the launch route again after `Try again`, and to S-19.

| Element | Where from | Content and behaviour |
|---|---|---|
| `title` | [DECISION D-18-1] | The store variant: `Your kitchen didn't open`. The recipe variant: `The recipes didn't open`. |
| `body` | [DECISION D-18-1] | The store variant: `FoodSafe couldn't open the list of what's in your kitchen. It has not deleted anything.` The recipe variant: `FoodSafe couldn't read its recipes. It has not changed anything in your kitchen.` |
| `art` | [DECISION D-18-1] | One calm picture from the art set, hidden from VoiceOver. |
| `retry` | [DECISION D-18-1] | The primary button `Try again`. While the app opens again, the button shows a spinner and is off. |
| `report` | [DECISION D-18-1] | The secondary button `Report a problem`. Pushes S-19. |
| `still` | [NECESSARY: after a second failure the person must know that the tap did something] | The line `Still not working. You can send a report.`, shown above the buttons after a `Try again` that failed. |

**Rules.**

- R-18-1 The store variant shows when the container cannot be built or a read fails after it was built (`store.open.fail`); the recipe variant shows when the bundled recipes fail to load or to validate (`content.load.fail`). When both fail the store variant shows, because nothing else of Data runs after a store failure (DATA-MODEL §7).
- R-18-2 S-18 has no tab bar, no other button and no way to erase or reset the data (D-X-74). A failed store is never repaired by deleting it.
- R-18-3 `retry` opens again with the same steps as a launch. On success the route is the one of N-08 (S-01, S-14 or Home); on failure the screen stays and `still` shows.
- R-18-4 `report` pushes S-19 with a back control. The report built there reads `Items: unknown` and `Reminder: unknown` (FIELD-QUALITY §3.1), and its events hold the line that made S-18 show.
- R-18-5 VoiceOver focus starts on `title` when the screen appears and moves to `title` again after `still` shows.

**Acceptance.**

- A-18-1 With a store that cannot be opened (a fake that throws), the launch route is S-18 in its store variant, with exactly two buttons: `Try again` and `Report a problem`. No other control exists.
- A-18-2 With a content bundle that fails validation, the route is S-18 in its recipe variant and the event `content.load.fail` is written with the name of the failure.
- A-18-3 With the fake store fixed, `Try again` leads to the route of N-08. With the fake still failing, the screen stays and `still` shows.
- A-18-4 From S-18, `Report a problem` opens S-19; the report text contains `Items: unknown` and `Reminder: unknown`.

## S-19 Report a problem

**Purpose.** Sending the developer a report of a problem by mail, with the facts that help to find it and nothing that the person did not see. The whole text is shown before anything is sent, and nothing leaves the phone until the person taps send in the system's mail composer (FIELD-QUALITY §3.1). The mockup has no such screen; the whole surface is ours (D-19-1). **Reached from** S-13 and S-18. **Leads to** the system's mail composer, and back.

| Element | Where from | Content and behaviour |
|---|---|---|
| `title` | [DECISION D-19-1] | `Report a problem`. |
| `intro` | [DECISION D-19-1] | `Tell the developer what went wrong. Nothing is sent until you tap Send in Mail.` |
| `disclosure` | [NECESSARY: the person must know before sending where the report goes, what it holds and that it is read and may be analyzed with AI tools (FIELD-QUALITY §6.5)] | The heading `What the report holds` and the text `Facts about FoodSafe and this phone, the latest things the app did, and your note. It does not list what is in your kitchen, only how many items there are. It can show which recipes you started cooking. It goes to the developer's support address. The developer reads it and may use AI tools to analyze it.` |
| `note` | [DECISION D-19-1] | A multi-line field with the label `What happened? (optional)` and, under it, the line `Please don't write passwords or personal details here.` It stops at 500 characters; from 400 characters on, the line `{n} of 500` shows at its end. A `Done` button above the keyboard closes the keyboard. |
| `report-text` | [DECISION D-19-1] | The complete text of the report, as `ProblemReport.build` makes it (B-25), in a block that cannot be edited but whose text can be selected, in the `metadata` role of `02-DESIGN/TYPOGRAPHY.md`. It is made again at each change of the note. |
| `loading` | [NECESSARY: the facts are read asynchronously and the person must not send half of them] | While the facts are read, a spinner and the line `Getting your report ready…` replace `report-text`, and `send` is off. |
| `send` | [DECISION D-19-1] | The primary button `Send report`. Presents the mail composer (R-19-3), or shows `unavailable` (R-19-4). |
| `result` | [NECESSARY: the person must be told what happened to the mail, in no more words than the system gives] | One line under `send`, after the composer closed: `sent`: `Queued in Mail. Mail sends it when it can.` `saved`: `Saved as a draft in Mail. It has not been sent.` `cancelled`: `Nothing was sent.` `failed`: `Mail could not queue the message. You can try again or copy the report.` |
| `unavailable` | [NECESSARY: some phones have no mail account, and the person needs another way to send the report] | E-12: `Mail isn't set up on this phone.`, then the button `Copy report` and the line `You can send it from another app to:` followed by the support address as text that can be selected. |
| `copy` | [DECISION D-19-1] | The button `Copy report`. Puts the exact text of `report-text` on the pasteboard and shows the toast `Copied` (R-00-6). Also shown after a `failed` result. |

**Rules.**

- R-19-1 When S-19 opens, the code writes the event `report.open`, asks whether mail can be sent, and reads the facts (FIELD-QUALITY §3.3). The report therefore carries `report.open` as its newest event line.
- R-19-2 When mail cannot be sent, the report is built with no diagnostic files, so its `Diagnostics:` line reads `none`.
- R-19-3 `send` with mail available configures the composer before it is shown: the recipient is the support address (the build value `FS_SUPPORT_EMAIL`), the subject is `FoodSafe problem report`, the body is the text of `report-text` at that moment as plain text, and the attachments are the diagnostic files of the plan (FIELD-QUALITY §3.5). When the composer closes, the event `report.mail` is written with the word of the result, and `result` shows.
- R-19-4 `send` with mail unavailable writes `report.mail unavailable` and shows `unavailable`; `send` stays on.
- R-19-5 The screen never says that a report was delivered or received by the developer. Its strongest word is `Queued in Mail`.
- R-19-6 The support address is never typed in this document or in a screen's text: it is the build value, shown as read.
- R-19-7 The report holds what B-25 lists and nothing else; the screen adds no fact of its own to the text, and the text that is shown is the text that is sent.
- R-19-8 The note is not kept after S-19 closes.

**Acceptance.** The fakes of FIELD-QUALITY §8 for the mail seam and the fact reader.

- A-19-1 On opening, `report.open` is written, and the first line of `report-text` is `FOODSAFE-REPORT 1`; with an empty note the last line is `Note: none`.
- A-19-2 Typing `The timer did not ring.` in `note` makes the last line `Note: The timer did not ring.`.
- A-19-3 A note of 600 characters stops at 500; `500 of 500` shows.
- A-19-4 With mail unavailable, `send` writes `report.mail unavailable`, shows `Mail isn't set up on this phone.`, `Copy report` and the address as selectable text; the report's `Diagnostics:` line reads `none`.
- A-19-5 With a fake composer returning `sent`, `saved`, `cancelled` and `failed` in turn, the events are `report.mail sent`, `report.mail saved`, `report.mail cancelled` and `report.mail failed`, and `result` shows the line of its row. Any result outside these four maps to `failed`.
- A-19-6 The composer is configured with the support address, the subject `FoodSafe problem report`, a body equal to the text shown at the moment of the tap, and the attachments that `attachmentPlan` gives.
- A-19-7 `Copy report` puts the exact text on the pasteboard and shows `Copied`.
- A-19-8 No text of S-19 contains the words `delivered` or `received`.

## 4. Journeys and tap budgets

A journey is what a person does to reach a result; its budget is the most taps that the result may cost. A tap is one touch on a control, and a swipe action on a row counts as one. Typing, the system's own prompts (permissions, the mail composer's Send) and a scroll are not counted. A UI test performs each journey on the simulator and counts the taps it needed; a journey that needs more taps than its budget fails the test.

| Id | The journey |
|---|---|
| J-1 | A new person gets to Home with the items they already have. |
| J-2 | The person adds one ingredient to the kitchen. |
| J-3 | The person marks an ingredient that expires soon as used up. |
| J-4 | The person cooks the recipe on the Home card, from the card to the updated kitchen. |
| J-5 | The person finds a recipe for what must be used first. |
| J-6 | The person removes an ingredient from the kitchen as used up. |
| J-7 | The person turns the daily reminder on. |
| J-8 | The person sends a problem report. |

| Id | Budget | How it is counted |
|---|---|---|
| TB-1 | `n + 2` taps for `n` items, and 2 taps for none | `Get Started`, one tap for each starter tile, `Add n items`; or `Get Started`, `Skip`. |
| TB-2 | 5 taps by category, 4 by search; 2 more for each further item of the same list | `+`, the category tile (not by search), the ingredient row, `Save`, `Done`; each further item is its row and `Save`. |
| TB-3 | 2 taps for the first item, 1 more for each further one | The banner of Home, then the check of a row. |
| TB-4 | `m + 3` taps for a recipe of `m` steps | The `Cook next` card, `Start Cooking`, `Next` `m - 1` times, `Finish`, `Update my kitchen`. A timer that the person starts is not part of this journey. |
| TB-5 | 3 taps to reach a recipe's detail | The banner of Home, `Find recipes`, the recipe's card. |
| TB-6 | 2 taps by the row's swipe action, 3 through the sheet | The Inventory tab and the swipe action `Used up`; or the tab, the row and `Used up`. |
| TB-7 | 2 taps | The gear and the switch. Choosing a different time is not part of this budget. |
| TB-8 | 3 taps in the app | The gear, `Report a problem`, `Send report`; Mail's own Send is not counted. |
