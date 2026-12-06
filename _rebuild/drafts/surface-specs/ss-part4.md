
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
