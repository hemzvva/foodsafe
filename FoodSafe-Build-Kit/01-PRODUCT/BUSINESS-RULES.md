# Business rules

The rules of FoodSafe that carry a number, an order or a piece of text: B-01 to B-27. A number or a sentence that a screen shows and that is not written here is not a rule.

**Authority.** `tools/rules_reference.py` (the oracle) is this document in executable form, and `03-ENGINEERING/fixtures/rules-vectors.json` holds the oracle's answers as test vectors. The Swift code must give the recorded answer for every vector. If this text and the oracle disagree, the oracle and the vectors are right and this text has a defect: correct the text and record the call in `05-PLAN/QUESTIONS.md`. To change a rule: change the oracle and its hand-checked cases first, regenerate with `--emit` and `--update-docs`, then change the Swift.

**Generated tables.** A table between the lines `BEGIN GENERATED TABLE <name>` and `END GENERATED TABLE <name>` is written from the oracle by `python3 tools/rules_reference.py --update-docs`. Never edit one by hand; `--check` fails when one differs from the oracle.

## Conventions

- `today` is a calendar day of the Gregorian calendar and `now` is an instant. Both are parameters: a rule never reads the clock, the locale or the time zone.
- Amounts are exact decimal numbers, and a rule never uses binary floating point (C-2). Timer seconds are the one exception (B-22). Every rounding is half up: a tie goes up.
- Units: `g`, `ml`, `L`, `pcs`, `cloves`. Zones: `pantry`, `fridge`, `freezer`. Categories: `vegetables`, `fruits`, `dairy`, `grains`, `proteins`, `others`.
- Every order is total: it ends with the id, so equal names or titles sort the same way on every device. Names and titles are compared in lower case. The vectors hold ASCII names only; how other characters lower-case follows the platform's Unicode mapping and no vector pins it (`confirm`).
- A text in backticks is written exactly as shown, with every space and symbol. A text in «guillemets» is a verbatim string of the mockup. A text that a rule builds and the mockup does not show is ours.

## Terms

- **Row**: one stock entry the person owns: catalog ingredient (none for a custom item), name, quantity, starting quantity, unit, zone, expiry day, added-at instant and estimate flag (B-19). DATA-MODEL.md defines the fields.
- **Line**: one ingredient line of a recipe: ingredient, amount for the recipe's base servings, unit and optional flag. A line that the recipe marks optional is an optional line; every other line is a required line.
- **Unit kind**: `g` is mass, `ml` and `L` are volume, `pcs` is piece, `cloves` is clove (B-06).
- **Swap cluster**: catalog ingredients that may stand in for each other, in authored order. **Factor**: the content's conversion of an amount between unlike unit kinds (B-10).
- **Use-first ingredient**: a catalog ingredient of which the person owns at least one row with 0 to 2 days left (B-02).

## Policy numbers

Every threshold and limit that the rules use, in one table. A threshold is never written as a literal anywhere else.

<!-- BEGIN GENERATED TABLE policy (python3 tools/rules_reference.py --print-rule-tables) -->
<!-- END GENERATED TABLE policy -->

## B-01 Days left

Oracle: `days_left`. Vectors: `B-01`.

The days left of a row is the number of calendar days from `today` to its expiry day: 0 when it expires today, 1 when it expires tomorrow, -1 when it expired yesterday. It counts calendar days, never hours, so a time of day or a change of clocks cannot move it. `2026-04-20` is 2 days from `2026-04-18`; `2027-04-18` is 365 days from it.

## B-02 Alert thresholds

Oracle: `in_expiring_card`, `in_alert`, `use_first_ingredients`. Vectors: `B-02`.

Three tests on the days left d of a row, with the numbers of the policy table:

| Set | Test | Holds | Used by |
|---|---|---|---|
| Expiring card | d ≤ 1 | rows that expire tomorrow or sooner; expired rows are included | the Home card «Expiring Soon» (S-02) |
| Alert set | d ≤ 2 | rows that expire within two days; expired rows are included | the Home banner (S-02), the Use First list (S-12) |
| Use-first ingredients | 0 ≤ d ≤ 2 | ingredients of rows that expire today or within two days; expired rows are not included | B-08, B-09, B-17 |

An expired row needs the person's attention, so it is in the card and the alert set. It is never a reason to cook something, so it is not in the use-first set.

## B-03 Badges and expiry texts

Oracle: `badge`, `expiry_text`, `expires_in_text`. Vectors: `B-03` (`expLine`, `expiresIn`).

**Badge.** `Expired` when d < 0, `Soon` when 0 ≤ d ≤ 3, none when d ≥ 4. Mockup: «Soon».

**Row text** (one line under an inventory row), by days left d:

| d | Text |
|---|---|
| d < 0 | `Expired N days ago`, with `Expired 1 day ago` for 1 (N = -d) |
| 0 | `Exp: today` |
| 1 | `Exp: 1 day` |
| 2 to 59 | `Exp: N days` |
| 60 to 364 | `Exp: M months`, M = d ÷ 30 rounded down |
| 365 or more | `Exp: Y years`, Y = d ÷ 365 rounded down, with `Exp: 1 year` for 1 |

**Detail text** (the Use First list): `Expired N days ago` (as above), `Expires today` for 0, and `Expires in N days` for every d ≥ 1 (`Expires in 1 day` for 1). It counts days at any size: `Expires in 90 days`.

**Estimates.** When the row's date is an estimate (B-19) the number takes a `~` in front: `Exp: ~5 days`, `Exp: ~2 months`, `Expires in ~5 days`. `today` and the expired texts never take it.

Mockup: «Exp: 1 day», «Exp: 2 days», «Exp: 3 days», «Exp: 5 days», «Exp: 6 months», «Exp: 1 year», «Expires in 1 day», «Expires in 2 days». The texts for 0 days and for expired rows, and every text with `~`, are ours.

<!-- BEGIN GENERATED TABLE expiry (python3 tools/rules_reference.py --print-rule-tables) -->
<!-- END GENERATED TABLE expiry -->

## B-04 Scaling

Oracle: `scaled`. Tested inside `B-05`, whose vectors carry a base and a number of servings.

The amount of a line for n servings is the line's amount × n ÷ base, where base is the recipe's servings. Multiply first, divide last, and keep the result exact. Dividing first rounds a third too early: 3.25 g for 3 servings of a 3-serving recipe must stay 3.25 g and be written `3.3 g`, while in 38-digit decimal arithmetic dividing first gives 3.2499…9, which is written `3.2 g`. 400 g of a 3-serving recipe for 4 servings is 533.33… g and is written `533 g`.

## B-05 Writing an amount

Oracle: `number_text`, `amount_text`, `displayed`. Vectors: `B-05` (`text`, `displayed`).

| Unit | The number |
|---|---|
| `g`, `ml` | v ≥ 10: a whole number; v < 10: one decimal, with a final `.0` dropped |
| `L` | two decimals, with trailing zeros dropped |
| `pcs`, `cloves` | the nearest half; a whole number has no decimals |

The number and the unit are joined by one space: `300 g`, `1.5 pcs`, `0.97 L`. The decimal separator is always `.` and there is no thousands separator: `1235 g`. `pcs` is an abbreviation and stays `pcs` for 1. Exactly one clove is singular: `1 clove`; `0.5 cloves` and `1.5 cloves` stay plural.

`displayed` is the number that the text states, as a number. B-07 and B-16 compare and deduct with it, so what the screen says and what the app decides never disagree.

A value below the first step reads `0`: 0.04 g reads `0 g`, 0.24 pcs reads `0 pcs`. RECIPE-CONTENT-SPEC.md keeps every line above that at the smallest servings, so a person never reads it in a recipe.

Mockup: «300 g», «400 g», «30 ml», «2 cloves», «1 g», «2 g», «10 g».

<!-- BEGIN GENERATED TABLE amounts (python3 tools/rules_reference.py --print-rule-tables) -->
<!-- END GENERATED TABLE amounts -->

## B-06 Units

Oracle: `comparable`, `convert`. Vectors: `B-06` (`comparable`, `convert`).

Two units are comparable when they have the same kind. `ml` and `L` compare with each other (1 L is 1000 ml); `g`, `pcs` and `cloves` compare with themselves only. There is no conversion between kinds: not `g` to `ml` (that needs a density), not `pcs` to `g`, not `pcs` to `cloves`. A line and a row of unlike kinds are never added: B-07 treats them as presence, and B-10 crosses kinds only with a factor of the content.

## B-07 Availability

Oracle: `rows_of`, `available`. Vectors: `B-07` (`kitchen`, `rows`).

Is a line available? The input is an ingredient, an amount and a unit (a line, scaled by B-04) and the person's rows.

1. Take the rows of that catalog ingredient with 0 or more days left (B-01). An expired row never counts; a row that expires today does. A custom row never matches, whatever its name.
2. No such row: not available.
3. Any of those rows has a unit of another kind than the line's: available, whatever the amounts. The person has it, and the app cannot compare a count with a weight. `100 g` and `2 pcs` against a line of 300 g make the line present.
4. Otherwise add the quantities of the rows, converted to the line's unit (B-06), and compare the total with the amount as B-05 writes it (`displayed`): available when the total is at least that number.

Step 4 compares with the written amount, not the exact one. A line that reads `10 g` is met by 10 g although the exact need is 10.4 g, and a line that reads `11 g` is not met by 10 g although the exact need is 10.5 g.

## B-08 Matching a recipe

Oracle: `match_recipe`, `status_line`. Vectors: `B-08` (`kitchen`, `inline`).

Input: a recipe, a number of servings (the recipe's base until the person changes it), the rows and `today`.

**Status of each line**, in the recipe's order, with the line's amount scaled to the servings (B-04):

1. `have`: the line is available (B-07).
2. `missingOptional`: the line is not available and is optional. An optional line is never swapped.
3. `swap`: the line is not available, is required, and a member of its swap cluster can stand in. Take the members in the cluster's authored order, skip the ingredient itself, skip a member for which B-10 gives no amount, and take the first member whose substitute amount is available (B-07). The line records that member.
4. `missing`: none of the above.

**Tier**, from the required lines only (D-X-69: an optional line never changes the tier):

| Tier | When | Mockup tab |
|---|---|---|
| `readyNow` | no required line is `missing` and none is `swap` | «Ready Now» |
| `almostReady` | exactly one required line is `missing` (`K_MISSING` of the policy table) | «Almost Ready» |
| `smartSwap` | no required line is `missing` and at least one is `swap` | «Smart Swap» |
| none | two or more required lines are `missing` | no tab |

The mockup lists a recipe that misses only an optional line under Almost Ready. Here that recipe is Ready Now, and its status line names the missing optional line (D-X-69).

**Rescued ingredients.** The distinct ingredients behind the `have` lines (the line's ingredient) and the `swap` lines (the member that stands in), in line order, that are use-first ingredients (B-02). A match carries them as its `rescue`; B-09 and B-21 use them.

**Status line**, the second line of a suggestion card, with ingredient names in lower case:

| Tier | Text |
|---|---|
| `readyNow` | `All ingredients available`; when optional lines are missing, `Missing: a (optional), b (optional)` instead |
| `smartSwap` | `Swap: a → b, c → d`: one pair for each swapped line, in line order |
| `almostReady` | `Missing: ` and the missing required names, then the missing optional names each followed by ` (optional)`, separated by `, ` |
| none | `Missing: a, b, c` for up to three missing required names; for more, `Missing: a, b, c and N more`, where N is the number of names after the first three |

Mockup: «All ingredients available», «Missing: soy sauce (optional)», «Swap: chicken → lentils».

## B-09 Order of suggestions and the three tabs

Oracle: `order_matches`, `tier_title`, `tier_tab_text`. Vectors: `B-09` (`kitchen`, `inline`, `tierTitles`, `tierTab`).

Suggestions are ordered by this key; every part sorts ascending unless it says otherwise.

1. Tier: `readyNow`, `almostReady`, `smartSwap`, none.
2. Rescued ingredients (B-08): more first.
3. Missing lines: the `missing` lines plus the `missingOptional` lines; for a recipe in no tier, the `missing` lines only.
4. Minutes.
5. Title in lower case.
6. Recipe id.

The Suggestions screen has three tabs in the order Ready Now, Almost Ready, Smart Swap. A tab's label is its heading, a space and the number of recipes of that tier in brackets: `Ready Now (2)`, `Almost Ready (1)`, `Smart Swap (12)`. A count of 0 reads `(0)`. A recipe in no tier is in no tab and has no heading. Mockup: «Ready Now», «Almost Ready», «Smart Swap», «Ready Now (2)».

## B-10 Substitute amount

Oracle: `substitute_amount`. Vectors: `B-10`.

When a member m of a swap cluster stands in for a line (ingredient a, amount x, unit u), the amount of m is:

- x in u, unchanged, when the kind of u equals the kind of m's catalog unit: 300 g of chicken is 300 g of lentils, and 1 L stays 1 L for a member whose catalog unit is `ml`;
- otherwise x multiplied by the factor of the content for (a, u, m), written in the factor's unit: with a factor of 15 ml per `pcs`, 1 lemon is 15 ml of vinegar; with a factor of 0.5 g per clove, 2 cloves of garlic are 1 g of garlic powder;
- with unlike kinds and no factor, no amount: the member is not offered (B-08) and its line gets no deduction (B-16). Valid content has a factor wherever the kinds differ, so this case does not occur (I-10).

The amount is exact and is not rounded; B-07 compares it as B-05 writes it.

## B-11 Stock state

Oracle: `stock_state`. Vectors: `B-11`.

Compare the quantity q of a row with its starting quantity s, the quantity the row had when it was added. Cooking never changes s (B-16).

- `Almost Empty` when q ≤ s ÷ 5.
- Otherwise `Low Stock` when q ≤ s ÷ 2.
- Otherwise no state.

A row has at most one state. Both names are mockup words: «Almost Empty», «Low Stock». The Home cards count the rows of each state (B-21).

## B-12 Inventory order and search

Oracle: `sort_items`, `search_items`. Vectors: `B-12` (`order`, `orderRows`, `search`).

**Order.** Rows sort by days left (fewest first, so expired rows come first), then name in lower case, then added-at (earlier first), then id.

**Search.** The typed text is trimmed of space, tab, line feed and carriage return at both ends (`QUERY_TRIM` of the policy table; nothing else is trimmed, so a no-break space or a form feed stays) and then lower-cased. An empty result matches every row. Otherwise a row matches when its name in lower case contains the text. An optional zone filter keeps only the rows of that zone. Search filters; it keeps the order of the list it is given, and the inventory gives it the list in the order above. Mockup: «Search ingredients…».
