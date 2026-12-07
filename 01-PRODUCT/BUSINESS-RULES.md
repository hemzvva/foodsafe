# Business rules

The rules of FoodSafe that carry a number, an order or a piece of text: B-01 to B-27. A number or a sentence that a screen shows and that is not written here is not a rule.

**Authority.** `tools/rules_reference.py` (the oracle) is this document in executable form, and `03-ENGINEERING/fixtures/rules-vectors.json` holds the oracle's answers as test vectors. The Swift code must give the recorded answer for every vector. If this text and the oracle disagree, the oracle and the vectors are right and this text has a defect: correct the text and record the call in `05-PLAN/QUESTIONS.md`. To change a rule: change the oracle and its hand-checked cases first, regenerate with `--emit` and `--update-docs`, then change the Swift.

**Generated tables.** A table between the lines `BEGIN GENERATED TABLE <name>` and `END GENERATED TABLE <name>` is written from the oracle by `python3 tools/rules_reference.py --update-docs`. Never edit one by hand; `--check` fails when one differs from the oracle.

## Conventions

- `today` is a calendar day of the Gregorian calendar and `now` is an instant. Both are parameters: a rule never reads the clock, the locale or the time zone.
- Amounts are exact decimal numbers, and a rule never uses binary floating point (C-2). Timer seconds are the one exception (B-22). Every rounding is half up: a tie goes up.
- Units: `g`, `ml`, `L`, `pcs`, `cloves`. Zones: `pantry`, `fridge`, `freezer`. Categories: `vegetables`, `fruits`, `dairy`, `grains`, `proteins`, `others`.
- Every order is total: it ends with the id, so equal names or titles sort the same way on every device. Names and titles are compared in lower case. The vectors hold ASCII names only; how other characters lower-case follows the platform's Unicode mapping and no vector pins it (`confirm`).
- A text in backticks is written exactly as shown, with every space and symbol. A text between the angle quotes `«` and `»` is a verbatim string of the mockup. A text that a rule builds and the mockup does not show is ours.

## Terms

- **Row**: one stock entry the person owns: catalog ingredient (none for a custom item), name, quantity, starting quantity, unit, zone, expiry day, added-at instant and estimate flag (B-19). `01-PRODUCT/DATA-MODEL.md` defines the fields.
- **Line**: one ingredient line of a recipe: ingredient, amount for the recipe's base servings, unit and optional flag. A line that the recipe marks optional is an optional line; every other line is a required line.
- **Unit kind**: `g` is mass, `ml` and `L` are volume, `pcs` is piece, `cloves` is clove (B-06).
- **Swap cluster**: catalog ingredients that may stand in for each other, in authored order. **Factor**: the content's conversion of an amount between unlike unit kinds (B-10).
- **Use-first ingredient**: a catalog ingredient of which the person owns at least one row with 0 to 2 days left (B-02).

## Policy numbers

Every threshold and limit that the rules use, in one table. A threshold is never written as a literal anywhere else.

<!-- BEGIN GENERATED TABLE policy (python3 tools/rules_reference.py --print-rule-tables) -->

| Rule | Name | Value | Meaning |
|---|---|---|---|
| B-02 | `EXPIRING_SOON_CARD_MAX_DAYS` | 1 | days left at or below this: the item counts on the Home card `Expiring Soon` |
| B-02 | `ALERT_MAX_DAYS` | 2 | days left from 0 to this: the item is in the Home banner, in the daily reminder and in the use-first set of the recipe order |
| B-03 | `SOON_BADGE_MAX_DAYS` | 3 | days left from 0 to this: the row carries the badge `Soon`; below 0 it carries `Expired` |
| B-08 | `K_MISSING` | 1 | the most required lines that may be missing in an `Almost Ready` recipe |
| B-12, B-27 | `QUERY_TRIM` | space, tab, line feed, carriage return | the four characters trimmed from both ends of a typed query; no other white space is trimmed |
| B-17 | `DIGEST_DAYS` | 14 | the days, today included, that the daily reminder covers; one request for each day that has something to say |
| B-17 | `DEFAULT_REMINDER_MINUTE` | 1080 (18:00) | the minute of the day of the reminder of a new install |
| B-22 | `TIMER_EXTEND_SECONDS` | 60 | what `+1 min` adds to a timer |
| B-22 | `SESSION_IDLE_SECONDS` | 21600 (6 h) | a cooking session untouched for longer than this, with no running timer, is discarded |
| B-22 | `ALARM_SYNC_TOLERANCE_SECONDS` | 1 | a system alarm whose fire date is this far or farther from the end of its timer is stale |
| B-25 | `REPORT_ATTACHMENT_MAX_BYTES` | 262144 (256 KiB) | the most the report attaches |
| B-25 | `REPORT_EVENT_LINES` | 40 | the newest event lines a report carries |
| B-25 | `REPORT_NOTE_MAX` | 500 | the most scalars of the note |
| B-25 | `REPORT_FACT_MAX` | 60 | the most scalars of a fact |
| B-26 | `LOG_MAX_LINES` | 200 | the newest lines that the log on the phone keeps |
| B-26 | `EVENT_DETAIL_MAX` | 64 | the most scalars of the detail of an event |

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

| Days left | Badge | Row text | Row text, estimated | Detail text | Detail text, estimated |
|---|---|---|---|---|---|
| -30 | Expired | Expired 30 days ago | Expired 30 days ago | Expired 30 days ago | Expired 30 days ago |
| -3 | Expired | Expired 3 days ago | Expired 3 days ago | Expired 3 days ago | Expired 3 days ago |
| -2 | Expired | Expired 2 days ago | Expired 2 days ago | Expired 2 days ago | Expired 2 days ago |
| -1 | Expired | Expired 1 day ago | Expired 1 day ago | Expired 1 day ago | Expired 1 day ago |
| 0 | Soon | Exp: today | Exp: today | Expires today | Expires today |
| 1 | Soon | Exp: 1 day | Exp: ~1 day | Expires in 1 day | Expires in ~1 day |
| 2 | Soon | Exp: 2 days | Exp: ~2 days | Expires in 2 days | Expires in ~2 days |
| 3 | Soon | Exp: 3 days | Exp: ~3 days | Expires in 3 days | Expires in ~3 days |
| 4 | - | Exp: 4 days | Exp: ~4 days | Expires in 4 days | Expires in ~4 days |
| 5 | - | Exp: 5 days | Exp: ~5 days | Expires in 5 days | Expires in ~5 days |
| 29 | - | Exp: 29 days | Exp: ~29 days | Expires in 29 days | Expires in ~29 days |
| 30 | - | Exp: 30 days | Exp: ~30 days | Expires in 30 days | Expires in ~30 days |
| 59 | - | Exp: 59 days | Exp: ~59 days | Expires in 59 days | Expires in ~59 days |
| 60 | - | Exp: 2 months | Exp: ~2 months | Expires in 60 days | Expires in ~60 days |
| 89 | - | Exp: 2 months | Exp: ~2 months | Expires in 89 days | Expires in ~89 days |
| 90 | - | Exp: 3 months | Exp: ~3 months | Expires in 90 days | Expires in ~90 days |
| 179 | - | Exp: 5 months | Exp: ~5 months | Expires in 179 days | Expires in ~179 days |
| 364 | - | Exp: 12 months | Exp: ~12 months | Expires in 364 days | Expires in ~364 days |
| 365 | - | Exp: 1 year | Exp: ~1 year | Expires in 365 days | Expires in ~365 days |
| 729 | - | Exp: 1 year | Exp: ~1 year | Expires in 729 days | Expires in ~729 days |
| 730 | - | Exp: 2 years | Exp: ~2 years | Expires in 730 days | Expires in ~730 days |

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

A value below the first step reads `0`: 0.04 g reads `0 g`, 0.24 pcs reads `0 pcs`. `01-PRODUCT/RECIPE-CONTENT-SPEC.md` keeps every line above that at the smallest servings, so a person never reads it in a recipe.

Mockup: «300 g», «400 g», «30 ml», «2 cloves», «1 g», «2 g», «10 g».

<!-- BEGIN GENERATED TABLE amounts (python3 tools/rules_reference.py --print-rule-tables) -->

| Exact value | In g | In ml | In L | In pcs | In cloves |
|---|---|---|---|---|---|
| 0.04 | 0 g | 0 ml | 0.04 L | 0 pcs | 0 cloves |
| 0.05 | 0.1 g | 0.1 ml | 0.05 L | 0 pcs | 0 cloves |
| 0.24 | 0.2 g | 0.2 ml | 0.24 L | 0 pcs | 0 cloves |
| 0.25 | 0.3 g | 0.3 ml | 0.25 L | 0.5 pcs | 0.5 cloves |
| 0.74 | 0.7 g | 0.7 ml | 0.74 L | 0.5 pcs | 0.5 cloves |
| 0.75 | 0.8 g | 0.8 ml | 0.75 L | 1 pcs | 1 clove |
| 0.994 | 1 g | 1 ml | 0.99 L | 1 pcs | 1 clove |
| 0.995 | 1 g | 1 ml | 1 L | 1 pcs | 1 clove |
| 1 | 1 g | 1 ml | 1 L | 1 pcs | 1 clove |
| 1.24 | 1.2 g | 1.2 ml | 1.24 L | 1 pcs | 1 clove |
| 1.25 | 1.3 g | 1.3 ml | 1.25 L | 1.5 pcs | 1.5 cloves |
| 9.94 | 9.9 g | 9.9 ml | 9.94 L | 10 pcs | 10 cloves |
| 9.95 | 10 g | 10 ml | 9.95 L | 10 pcs | 10 cloves |
| 10 | 10 g | 10 ml | 10 L | 10 pcs | 10 cloves |
| 10.4 | 10 g | 10 ml | 10.4 L | 10.5 pcs | 10.5 cloves |
| 10.5 | 11 g | 11 ml | 10.5 L | 10.5 pcs | 10.5 cloves |
| 99.5 | 100 g | 100 ml | 99.5 L | 99.5 pcs | 99.5 cloves |
| 250 | 250 g | 250 ml | 250 L | 250 pcs | 250 cloves |
| 1234.5 | 1235 g | 1235 ml | 1234.5 L | 1234.5 pcs | 1234.5 cloves |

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

A line that is both scaled (B-04) and substituted is one expression: line amount × servings × factor ÷ base, multiplied first and divided last as B-04 says, not a scaled amount that is then multiplied by the factor. A difference can show only on a rounding boundary of B-05; the order is stated so that the Swift code never depends on it.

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

## B-13, B-14, B-15 Unassigned

These three numbers carry no rule. They stay empty so that every id of the kit keeps one meaning and an old reference never points at a different rule. A reader who looks for what happens to a row that the person records by hand finds it in B-18. The limits of a field (the length of a name, the range of a quantity) are invariants of `01-PRODUCT/DATA-MODEL.md`. The next new rule takes the number after B-27.

## B-16 Cook and deduct

Oracle: `propose_deductions`, `apply_deductions`, `stock_line`. Vectors: `B-16`.

When the person finishes cooking (S-16), the app proposes what to take from the stock. Nothing changes until the person confirms.

**Proposals.** At most one proposal for each line of the recipe, in the recipe's order:

1. The ingredient is the line's own, or the member that the person chose in its place (B-10). A swapped line whose member has no amount (no factor, B-10) gets no proposal.
2. The amount is the line's amount for the chosen servings (B-04), or the substitute amount (B-10), as B-05 writes it (`displayed`), never the exact value: 4 servings of a 3-serving recipe with 400 g propose `533 g`.
3. The rows are the rows of that ingredient with 0 or more days left, in the order expiry day, added-at, id. An expired row is never proposed and never reduced. With no such row the line gets no proposal.
4. When one of those rows has a unit of another kind than the amount (B-06), the proposal is a **presence proposal**: it has no amount, it offers the first row of the order, and it is a choice that starts off. Garlic held as 1 `pcs` against a line of 2 `cloves` is a presence proposal.
5. Otherwise it is an **amount proposal**: the stock is the sum of the rows in the unit of the amount, and the proposed amount is the smaller of the amount and the stock.

An optional line gets a proposal like any other line when the person owns the ingredient.

**Stock line.** Under each proposal S-16 shows what the person has. An amount proposal reads `You have ` and the stock in the unit of the line, written by B-05: 1 L of olive oil against a line in ml reads `You have 1000 ml`. A presence proposal reads what the rows hold in their own units, as B-27 does, over the rows of step 3: `You have 1 pcs`.

**Taking.** On confirm, every amount proposal takes its amount from the rows in the order of step 3: from each row the smaller of what is still to take and what the row holds, counted in the row's unit. A row's new quantity is the old one minus the part taken, rounded to two decimals; its starting quantity never changes (B-11). A row that reaches 0 is removed. A presence proposal that the person switched on removes its row, when the row is still there. A proposal never takes more than the rows hold.

Each row that is removed writes one event (B-18): `used`, source `cook`, with the quantity the row held before, its unit, its zone and its days left that day. A row that only shrinks writes nothing. The person may change an amount proposal with the stepper (B-24) before confirming.

## B-17 Daily reminder

Oracle: `digest_schedule`. Vectors: `B-17` (`kitchen`, `rows`, `defaults`).

The app gives the system one local notification for each day that has something to say, for the next 14 days (`DIGEST_DAYS`), today included. A notification fires at the reminder time of its day on the phone's clock. The person sets the time (S-13); a new install uses `DEFAULT_REMINDER_MINUTE`, which is 18:00. With the reminder switched off there are no requests. When the set of requests is replaced is fixed in `03-ENGINEERING/ARCHITECTURE.md`; this rule says what the set is.

For each day d, counted from today as k = 0 to 13:

1. The rows of the day are the rows whose days left on d (B-01, counted from d and not from today) are from 0 to 2 (`ALERT_MAX_DAYS`). A row is named on its expiry day and on the two days before it, and never after it.
2. A day without rows gets no request.
3. Today gets no request when the minute of the day now is at or after the reminder time. The reminder time itself counts as passed; one minute before it does not.
4. The names are sorted by days left on d, then name in lower case, then name as written. Names that are equal in lower case are one name, and the first of that order stays: `Milk` is written, not `milk`.

A request has the identifier `digest-` followed by the day, as `digest-2026-04-18`, the title `Use these first` and a body that depends on the number n of names:

| n | Body |
|---|---|
| 1 | `Close to its date: A.` |
| 2 | `Close to their date: A and B.` |
| 3 | `Close to their date: A, B and C.` |
| 4 or more | `Close to their date: A, B, C and N more.`, with N = n - 3 |

A row that expires on `2026-04-20` is named in the requests of `2026-04-18`, `2026-04-19` and `2026-04-20`: one row makes three requests. A row 15 days away is named only on the last planned day.

## B-18 Outcomes and the monthly tally

Oracle: `tally`. Vectors: `B-18`.

A row that leaves the stock because it was finished or thrown away is an outcome. Each outcome is one stored event: the outcome (`used` or `thrownAway`), its source (`cook` or `manual`), the ingredient (none for a custom item), the name, the quantity the row held, its unit, its zone and the days left on the day of the event (B-01).

Three things remove a row:

1. A confirmed cook (B-16) writes `used`, source `cook`, for each row that it empties or removes.
2. In the sheet of an existing row (S-03), `Used up` removes the row and writes `used`, source `manual`; `Thrown away` removes it and writes `thrownAway`, source `manual`. Both record the quantity as it stands.
3. `Delete` removes the row and writes nothing. It is for a row added by mistake and counts as neither outcome.

The three action names and the manual outcomes are ours; the mockup has neither.

**Monthly tally** (the This-month card, S-17), for the calendar month of now:

- Used in time: the number of `used` events of that month whose days left at the event is 0 or more.
- Thrown away: the number of `thrownAway` events of that month.

A `used` event with days left below 0 is in neither number. The month is the calendar month in the person's calendar and time zone: the caller converts each event's instant to the person's date and time first, and the rule compares year and month. An event at the last second of April belongs to April; one at the first instant of May belongs to May.

## B-19 Estimated dates

Oracle: `starter_item`, and for the texts `expiry_text`, `expires_in_text`. Vectors: `B-20`, `B-03`.

A row's expiry day is either a date that the person gave or an estimate that the app made from the catalog's shelf life. An estimate is flagged on the row, is shown with a `~` (B-03) and is not a date that the person confirmed. Estimates change no other rule: B-01 to B-09, B-16 and B-17 use the expiry day as it stands.

- The starter list (B-20) writes every row as an estimate.
- A row added from the picker (S-15) takes the catalog's values: quantity, unit, zone and an expiry day of `today` plus the shelf life in days. It is an estimate until the person chooses a date in S-03.
- A custom item (B-27) has no catalog shelf life and so no default date: S-03 asks for one and Save stays off until the person has set it. A custom item is never an estimate.
- Choosing a date in the date control of S-03 clears the flag, also when the chosen day is the one that was shown, and nothing sets it again. Changing the quantity, the zone or the notes leaves it as it is.

## B-20 Starter list

Oracle: `starter_item`. Vectors: `B-20`.

The catalog marks the ingredients that the first-start list offers (`starter` in the content, S-14). For each one that the person keeps, the app writes one row:

| Field | Value |
|---|---|
| Quantity and starting quantity | the catalog's default quantity, both the same |
| Unit and zone | the catalog's default unit and default zone |
| Expiry day | `today` plus the catalog's shelf life in days |
| Estimate | yes (B-19) |

On `2026-04-18` spinach (250 g, fridge, shelf life 5 days) becomes a row of 250 g in the fridge that expires on `2026-04-23`.

## B-21 Home

Oracle: `home_model`, `cook_next`, `cook_next_line`. Vectors: `B-21` (`counts`, `cookNext`, `cookNextRows`).

**Counts**, from the rows and `today`:

| Number | Counts | Used by |
|---|---|---|
| Alert count | the rows of the alert set (B-02), expired rows included | the banner «3 items need attention» (S-02) |
| Alert rows | the names of the first three rows of the alert set, in the order of B-12 | the names shown with the banner |
| Expiring | the rows of the expiring card set (B-02) | the card «Expiring Soon» |
| Low | the rows in the state `Low Stock` (B-11) | the card «Low Stock» |
| Almost empty | the rows in the state `Almost Empty` (B-11) | the card «Almost Empty» |

The banner counts every row of the alert set; only the names shown with it stop at three. Mockup: «Quick Overview», «2 items · within 24h». The wording of a count (`1 item`, `2 items`) belongs to S-02.

**Cook next.** The Home card that suggests what to cook is our own; the mockup has none. The recipe is the first one in the order of B-09 whose tier is `readyNow` or `smartSwap`, the two tiers that the person can cook now. A recipe of tier `almostReady` misses a required line and a recipe in no tier misses more, so neither is offered; when no recipe qualifies there is no card. The second line of the card:

- when the recipe rescues use-first ingredients (B-08): `Uses your a`, `Uses your a and b` or `Uses your a, b and N more`, with the names in lower case in the order of the recipe's lines and N the number of names after the first two;
- otherwise the status line of B-08.

## B-22 Timers

Oracle: `start_timer`, `plus_minute`, `remaining`, `fill`, `timer_label`, `idle_text`, `session_discarded`, `alarm_title`, `alarm_plan`. Vectors: `B-22` (`reading`, `idle`, `discard`, `alarmTitle`, `alarmPlan`).

A step of a recipe may carry a timer of a whole number of seconds. A timer that the person starts keeps three numbers, in seconds of the system clock: `startedAt`, `duration` and `endsAt`, which is `startedAt` plus `duration`. Every reading is computed from `endsAt` and the clock and never from a count of ticks, so a timer reads right after the app was closed or the phone slept.

**Reading.**

- Remaining: `endsAt` minus now, never below 0.
- Label: `Time's up` when nothing remains. Otherwise the remaining time rounded up to whole seconds, written `mm:ss left` below one hour and `h:mm:ss left` from one hour; the table shows the edges. Mockup: «03:42 left».
- Fill of the ring: (now minus `startedAt`) divided by `duration`, held between 0 and 1. 258 s into a timer of 480 s it is 0.5375.
- `+1 min` adds `TIMER_EXTEND_SECONDS` (60 s) to `duration` and to `endsAt`. The fill is then read against the new duration, so the ring moves back.

<!-- BEGIN GENERATED TABLE timer-label (python3 tools/rules_reference.py --print-rule-tables) -->

| Seconds left (exact) | Label |
|---|---|
| 0 | Time's up |
| 0.5 | 00:01 left |
| 1 | 00:01 left |
| 59 | 00:59 left |
| 59.5 | 01:00 left |
| 60 | 01:00 left |
| 61 | 01:01 left |
| 599 | 09:59 left |
| 3599 | 59:59 left |
| 3600 | 1:00:00 left |
| 3601 | 1:00:01 left |
| 7200 | 2:00:00 left |

<!-- END GENERATED TABLE timer-label -->

Seconds are the one place where binary floating point is allowed (C-2), because the clock gives a `Double`. The vectors use whole seconds, halves and quarters of a second, which a `Double` holds exactly. A test compares `fill` with an absolute tolerance of 0.000000001 and every other reading exactly.

**Idle text.** A step's timer that has not started shows its length on its start button: `Start timer · 8 min` (the words `Start timer` are ours). Below one minute the length reads `N sec`. From one minute to one hour it reads `M min`, with ` S sec` added when seconds remain. From one hour it reads `H h`, with ` M min` added when minutes remain. A timer of one hour or more is a whole number of minutes (I-19), so a length never carries seconds next to hours.

<!-- BEGIN GENERATED TABLE idle (python3 tools/rules_reference.py --print-rule-tables) -->

| Seconds | Text |
|---|---|
| 0 | 0 sec |
| 1 | 1 sec |
| 59 | 59 sec |
| 60 | 1 min |
| 61 | 1 min 1 sec |
| 119 | 1 min 59 sec |
| 120 | 2 min |
| 3599 | 59 min 59 sec |
| 3600 | 1 h |
| 3660 | 1 h 1 min |
| 7140 | 1 h 59 min |
| 7200 | 2 h |
| 86400 | 24 h |

<!-- END GENERATED TABLE idle -->

**Session.** A cooking session records when the person last touched it. It is discarded when more than `SESSION_IDLE_SECONDS` (6 h) have passed since then and no timer of the session ends after now (D-07-6). At exactly 6 h it stays, and a running timer keeps it.

**System alarm.** A running timer also owns one system alarm at its `endsAt`, so that it rings with the app closed. The title of the alarm is the step's title, a space, a middle dot, a space and the recipe's title: `Cook the pasta · Tomato Pasta`. `alarm_plan` takes the running timers, the alarms that the system holds, the clock and the alarm permission, and returns the calls that make the alarms equal the timers, in a fixed order: ask for the permission, cancel, forget, schedule. An alarm whose fire date is less than `ALARM_SYNC_TOLERANCE_SECONDS` from `endsAt` is in sync and needs no call. The full semantics and every case are in `03-ENGINEERING/COOKING-TIMERS-AND-ALARMS.md`. Whether the system alarm rings reliably in the field is `confirm`: only a device test can settle it.

## B-23 Share text

Oracle: `share_text`. Vectors: `B-23`.

The Share action of a recipe (S-06) hands the system a plain-text list of what the person still lacks for it:

```text
For Tomato Pasta (3 servings):
• Garlic — 2 cloves
• Basil — 10 g (optional)
```

- First line: `For `, the recipe's title, ` (`, the number of servings, ` serving` or ` servings` (one serving is singular) and `):`.
- Then one line for each recipe line that the screen shows as missing or as missing optional, in the recipe's order: `• ` (a bullet and a space), the ingredient's catalog name as the catalog writes it, ` — ` (an em dash with a space on each side), the amount for the chosen servings as B-05 writes it and, for a missing optional line, ` (optional)`.
- A line that the screen shows as available or as swapped is not listed. A line whose swap the person declined shows as missing, and it is listed.
- With no line to list there is nothing to share and no text.

## B-24 Stepper

Oracle: `stepper_up`, `stepper_down`. Vectors: `B-24`.

The plus and minus controls of an amount (the quantity of S-03 and each amount proposal of S-16) change it by one step:

| Unit | Up | Down |
|---|---|---|
| `g`, `ml` | 10 when the value is 10 or more, otherwise 1 | 10 when the value is above 10; 1 when it is above 1 and at most 10; none at 1 or below |
| `L` | 0.1 | 0.1; none when the result would be below 0.1 |
| `pcs`, `cloves` | 0.5 | 0.5; none when the result would be below 0.5 |

`L`, `pcs` and `cloves` round the result to two decimals. A value above 10 steps down by 10 whatever that leaves: 11 g goes to 1 g and 10.5 g to 0.5 g. Where there is no step down, the control is disabled.

<!-- BEGIN GENERATED TABLE stepper (python3 tools/rules_reference.py --print-rule-tables) -->

| Unit | Value | Up | Down |
|---|---|---|---|
| g | 1 | 2 | none |
| g | 2 | 3 | 1 |
| g | 9 | 10 | 8 |
| g | 10 | 20 | 9 |
| g | 10.5 | 20.5 | 0.5 |
| g | 11 | 21 | 1 |
| g | 20 | 30 | 10 |
| g | 500 | 510 | 490 |
| ml | 1 | 2 | none |
| ml | 10 | 20 | 9 |
| ml | 11 | 21 | 1 |
| L | 0.1 | 0.2 | none |
| L | 0.2 | 0.3 | 0.1 |
| L | 1 | 1.1 | 0.9 |
| pcs | 0.5 | 1 | none |
| pcs | 1 | 1.5 | 0.5 |
| pcs | 1.5 | 2 | 1 |
| cloves | 0.5 | 1 | none |
| cloves | 1 | 1.5 | 0.5 |

<!-- END GENERATED TABLE stepper -->

## B-25 Problem report

Oracle: `build_report`, `fact_text`, `note_text`, `attachment_plan`. Vectors: `B-25` (`fact`, `note`, `attachment`, `limits`, `report`).

S-19 lets the person send a problem report by mail. The report is plain text: facts about the app and the phone, the newest event lines (B-26) and the person's note. It holds no ingredient name, no recipe title, no location and no account data (the app has no account); about the kitchen it says only the number of rows. How the app reads each fact from the system is described in `03-ENGINEERING/FIELD-QUALITY.md`, which also holds a full example generated from the oracle; this rule fixes the text only.

One fact per line, in this order. A value that is missing, or outside what its line accepts, reads `unknown`.

| The line | Reads |
|---|---|
| `FOODSAFE-REPORT 1` | the format number; always the first line |
| `App:` | the version and, in brackets, the build: `1.0.0 (57)` |
| `Channel:` | `appstore`, `testflight` or `development` |
| `Device:` | the model identifier |
| `System:` | `iOS`, the version and, in brackets, the build |
| `Calendar:` | the identifier of the calendar |
| `Time zone:` | the offset from UTC as `UTC+01:00`, for -720 to 840 minutes |
| `Notifications:`, `Alarms:` | `authorized`, `denied` or `notDetermined` |
| `Reminder:` | `off` when the record holds no reminder time, or `on 18:00` for a reminder time of 0 to 1439 minutes; any other time reads `unknown` |
| `Text size:` | the size category |
| `Reduce Motion:`, `Low Power Mode:` | `on` or `off` |
| `Storage free:` | whole megabytes: `812 MB` |
| `Items:` | the number of rows |
| `Diagnostics:` | `none`, `included (2 files, 27432 bytes)` or `too large (300000 bytes)` |
| `Events:` | `Events: 3`, or `Events: 40 of 55` when the log holds more lines than the report carries |
| the event lines | the newest 40 lines of the log (`REPORT_EVENT_LINES`), in the order of the log |
| `Note:` | the person's note, or `none` |

How a value is cleaned (a scalar is a Unicode scalar, not a character):

- **Fact.** Every control scalar (below U+0020, and U+007F) becomes a space, spaces are trimmed from both ends, at most 60 scalars (`REPORT_FACT_MAX`) remain, and an empty fact reads `unknown`.
- **Note.** CRLF and CR become LF, then space, tab, LF and CR are trimmed from both ends, then at most 500 scalars (`REPORT_NOTE_MAX`) remain. An empty note reads `none`.
- **Count** (`Items:`, free megabytes). A whole number of 0 or more. A boolean, a fraction or a negative number reads `unknown`.
- **Diagnostics.** The diagnostic files saved on the phone are attached newest first while their total stays within `REPORT_ATTACHMENT_MAX_BYTES` (262144 bytes). The first file that does not fit ends the selection, so an older and smaller file never takes the room of a newer one. The line reads `none` without files, `too large` with the size of the newest file when that file alone does not fit, and otherwise `included` with the number of files and their total.

## B-26 Event log

Oracle: `event_line`, `utc_text`, `detail_text`, `log_keep`, `EVENT_CODES`. Vectors: `B-26` (`utc`, `detail`, `eventLine`, `eventCodes`, `logKeep`, `limits`).

The app keeps a small log of what happened on the phone, so that a report (B-25) can tell what led to a problem. The log is a file on the phone and leaves it only inside a report that the person sends.

A log line is the instant in UTC as `2026-04-18T09:21:07Z`, a space, the code and, when the detail is not empty, a space and the detail: `2026-04-18T09:21:07Z alarm.schedule ok`.

- **Instant.** Epoch seconds from 0 to 253402300799, the last second of the year 9999. Any other value reads `unknown`.
- **Code.** One code of the closed list in `03-ENGINEERING/FIELD-QUALITY.md`, a table generated from the oracle: each code, when it is written and what its detail holds. A code outside the list writes nothing.
- **Detail.** ASCII letters, digits and the five characters `.`, `_`, `:`, `=` and `-` are kept, every other scalar becomes `-`, and at most 64 scalars (`EVENT_DETAIL_MAX`) remain. A detail holds codes, counts and error numbers. It never holds a name, a title, a note or any other text that the person typed.
- **Length.** The log keeps its newest 200 lines (`LOG_MAX_LINES`).

## B-27 Add picker and owned text

Oracle: `catalog_search`, `catalog_category`, `custom_item_name`, `you_have_text`, `about_text`. Vectors: `B-27` (`search`, `category`, `custom`, `about`, `owned`).

**Search** (S-15). The typed text is trimmed and lower-cased as in B-12. An empty text finds nothing here: the screen shows the categories instead. A catalog ingredient is found in the first of three groups that fits it, and the groups are listed in this order:

1. its name in lower case starts with the text;
2. its name in lower case contains the text;
3. one of its aliases in lower case contains the text.

Inside a group the order is the name in lower case, then the id in lower case. An alias finds its ingredient: `mince` finds Ground Beef.

**Category** (S-15). The ingredients of one category, in the order name in lower case, then id in lower case.

**Own item.** The last row of the search list reads `Add "{text}" as your own item`, where text is the trimmed text with its capital letters. It is not offered when the text is empty or equals, ignoring capital letters, the name or an alias of a catalog ingredient: that ingredient is the row to take. It is offered beside other matches.

**Shelf text.** The hint of a catalog row: `about 1 day`, `about 5 days` up to 59 days; `about 2 months` from 60 to 364 days, with the months being the days divided by 30 and rounded down; `about 1 year` from 365 days, with the years being the days divided by 365 and rounded down. A value below 1 is read as 1. These are the thresholds of B-03.

**Owned text** (S-03, S-15). What the person owns of an ingredient, as `You have 450 g`.

- Every row of the ingredient counts, expired rows too: the line says what is in the kitchen.
- Rows are grouped by unit kind (B-06). The unit of a group is the unit of its first row in the order expiry day, added-at, id, and the total of the group is converted to that unit.
- The groups are joined as `A`, `A and B` or `A, B and C`: `You have 450 g and 2 pcs`.
- A person who owns no row of the ingredient gets no line.
