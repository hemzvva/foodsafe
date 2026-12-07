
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
