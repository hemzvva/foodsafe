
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
