# Decisions

Every choice of this kit that is not written in the mockup, or that departs from it, with the reason. `01-PRODUCT/SURFACE-SPECS.md` cites these ids; `01-PRODUCT/BUSINESS-RULES.md` and `01-PRODUCT/DATA-MODEL.md` cite the ones that touch rules and storage. Nothing here is a secret from the owner: the column `Owner call` says which ones the owner may overturn.

**How to read it.** The mockup is the reference for the look and the words of the app (`00-READ-FIRST/MISSION.md`), not a specification of its behaviour. Where the mockup shows something that cannot work, contradicts itself or has no value in this app, the kit decides, and the decision is here. An agent that meets a conflict between the mockup and a decision of this page follows the decision. An agent that thinks a decision is wrong does not change it alone: it writes the doubt in `05-PLAN/QUESTIONS.md` and builds what this page says.

**Owner call.** `veto invited` means the decision changes what the person sees or does in a way the owner may want otherwise, and is listed again in the hand-over. `closed` means it follows from the facts (a rule, a platform limit, the mockup's own contradiction) and has no alternative worth offering.

## 1. Cross-cutting decisions

| Id | Decision | Why | Owner call |
|---|---|---|---|
| D-X-69 | An optional ingredient line never changes a recipe's tier. A recipe that lacks only an optional line is Ready Now, and its status line names the missing optional line. | Optional means the dish can be cooked without it. Almost Ready would then be a promise that one more ingredient is needed, which is not true. The mockup puts such recipes under Almost Ready (MI-04, MI-05). | veto invited |
| D-X-70 | Outcomes (used in time, thrown away) have no end: they are kept for as long as the app is installed and are never pruned. | The tally of a month reads only that month's records, found by a range on the day, so old records are never loaded. A record is a few small fields, and a prune is code that can lose a person's history. | closed |
| D-X-71 | An outcome's `dayNumber` is the person's calendar day when the outcome was written, and never changes afterwards. | A later change of time zone or of the phone's clock must not move an outcome into another month. | closed |
| D-X-72 | When an item is updated to a higher quantity, its starting quantity rises to the new quantity; a lower quantity leaves the starting quantity as it was. | The states Low Stock and Almost Empty compare the quantity with the starting quantity (B-11). After a restock the new amount is what `full` means for that row. | closed |
| D-X-73 | A stored row that breaks an invariant is left out of every list and count and is never deleted by the app. | The person's data is never removed for a reason that an update of the app could fix. The row stays in the store, and a fixed reader shows it again. | closed |
| D-X-74 | S-18 has no erase and no reset. A store that does not open is never repaired by deleting it. | A deleted kitchen cannot be brought back. The person can try again, send a report, or reinstall; nothing the app does is irreversible. | veto invited |
| D-X-75 | The kitchen holds at most 500 rows (`maxRows`). | A bound keeps every list and every count small enough to need no paging, and the limit is one number checked in one place (I-14). | closed |
| D-X-76 | The swaps of a cooking session are stored as one sorted text of `ingredientId=memberId` pairs joined by `;`. | An id has neither `=` nor `;` (I-01), so the text has one meaning, and a pure encoder carries a test. A dictionary attribute needs storage behaviour that no page of Apple which this work read describes (`01-PRODUCT/DATA-MODEL.md` §2, §11). | closed |
| D-X-77 | The app has three native tabs: Home, Inventory, Recipes. The mockup's «More» is not built, and the tab roots have no back button. | The mockup's bar has five slots, one of them a raised plus. «More» held only Settings, which is a gear on Home (D-X-78), and the plus is a floating button (D-X-79). Three tabs are what the system's tab bar does best. | veto invited |
| D-X-78 | Settings is reached by a gear in the header of Home and is pushed on the stack of Home. | Settings holds three rows. A tab for them would give a person a fourth place to look for nothing. | veto invited |
| D-X-79 | A floating round `+` on Home and Inventory presents the add picker S-15. S-15 stays open after an item is saved, so that several items can be added one after the other. There is no Undo for an add. | Adding is the action that keeps the kitchen alive, so it is one tap from the two places where a person looks at the kitchen. Closing after each item would make a shopping bag of ten things cost twenty extra taps. An add is undone by editing or deleting the row. | veto invited |
| D-X-80 | The Undo bar stays for 6 seconds, and stays while VoiceOver is reading it. | Six seconds is long enough to read the bar and tap, and short enough not to cover the tab bar for long. A bar that vanishes under VoiceOver cannot be used by a person who needs it. | closed |
| D-X-81 | These things of the mockup are not built because they have no value in this app: «Sign In» (no account exists), «Offline Mode» (the app never needs a network), the «Storage Zones» row and the «Units» row of Settings (the zones and units are fixed), export and import, a pause for timers, and a switch between use-by and best-before. | A control that does nothing, or that changes nothing a person can see, is worse than none (R-00-4). Each has a reason in the surface that would have held it. | veto invited |
| D-X-82 | One cooking session exists at a time. Starting another recipe while one is open asks the person to continue the first or to start the new one. | Two sessions would need two sets of timers, two cards on Home and a rule for which alarm is whose. A kitchen is cooked in one pot at a time by one person. | veto invited |
| D-X-83 | The app plays no sound of its own and shows no countdown on the lock screen. A timer's alarm is the system's alarm (`03-ENGINEERING/COOKING-TIMERS-AND-ALARMS.md`). | A custom sound is a second source of truth about whether a timer rang. A lock-screen countdown needs a Live Activity, which this kit does not build (the owner asked for a lean scope). | veto invited |
| D-X-84 | Text is set about 1.2 to 1.3 times larger than the mockup's sizes. | The mockup's text is small for a phone held at arm's length over a stove. `02-DESIGN/TYPOGRAPHY.md` holds the sizes; Dynamic Type scales them further. | veto invited |
| D-X-85 | No card or row that looks like a button does nothing. A card with a count of zero is quiet: no chevron, no pressed state, and VoiceOver does not announce it as a button. | The mockup's cards invite a tap whatever their count. A tap that does nothing teaches the person that the app is broken. | closed |
| D-X-86 | The manual removals `Used up`, `Thrown away` and `Delete`, and the This-month tally (S-17) are our design. `Used up` and `Thrown away` count in the tally; `Delete` does not. | Without them an item that was eaten or thrown away has no honest way out of the list, and the app's reason to exist (less waste) has no number. The mockup has neither. | veto invited |
| D-X-87 | A date that was estimated from a typical shelf life is marked with `~` (`Exp: ~5 days`), and a footer under the list explains it while such a row is visible. | The starter list and the add picker fill dates from typical shelf lives, and a guess must not look like a fact. | veto invited |
| D-X-88 | Home has a `Cook next` card that shows the recipe to cook first (B-21). | The mockup's Home is a set of counts and has no way into cooking. This card is the shortest way from the kitchen to a meal. | veto invited |
| D-X-89 | The screen stays awake while cooking (S-07). | A person with wet hands should not have to touch the phone to see the next step. The system's setting is put back when the screen is left. | closed |
| D-X-90 | A permission is asked in the place where its reason is understood: notifications when the daily reminder is turned on, alarms when the first timer is started. Nothing is asked at launch. | A refused system prompt cannot be asked again, so it is asked only when the person has seen why. | closed |
| D-X-91 | A tap on the daily reminder opens the Use First screen (S-12) when the alert set holds at least one row, and Home otherwise. | The reminder says what to use first. A tap that lands elsewhere breaks that promise, and a tap that lands on an empty list wastes it. | closed |
| D-X-92 | The zones are listed in the order Fridge, Pantry, Freezer on every surface. | The mockup uses two orders (MI-08). One order lets a person find a zone without reading. | closed |
| D-X-93 | The About page links to a privacy policy and to support, both from build values, and opens them in the system's browser. | Apple's guideline 5.1.1(i) asks for a link to the privacy policy inside the app, and 1.5 asks for an easy way to contact the developer. The links are read from the build so that the owner changes them without touching code. | closed |
| D-X-95 | A swap cluster has two reason lines, and they are the same for every member of the cluster. | The reasons explain why the group can stand in for each other, not why one member can replace another. Two lines per cluster keep the content small and each line checkable (I-07). | closed |
| D-X-96 | A catalog name is shown as the catalog writes it. The mockup's «Olive oil» becomes `Olive Oil`; «Swap: chicken → lentils» becomes `Swap: chicken breast → lentils`. | One name per ingredient everywhere is what lets a person match the shelf, the recipe line and the swap. The mockup uses three spellings (MI-03, MI-07). | closed |

## 2. Decisions of one surface

| Id | Decision | Why | Owner call |
|---|---|---|---|
| D-01-1 | S-01 has one control, `Get Started`. | The mockup's second control is «Sign In», which is not built (D-X-81). | closed |
| D-02-1 | Home drops the mockup's zone chips, search field and category tiles. | They belong to S-04 (zones, search) and S-15 (categories). Home keeps the overview. | veto invited |
| D-02-2 | The heart in the header of Home opens the saved recipes. | The mockup shows the heart and no destination for it. Saved recipes are the one place a heart can lead. | closed |
| D-02-3 | The first card keeps its count and drops the time words after it: the mockup's «2 items · within 24h» becomes `2 items`. | The count of B-02 is in calendar days and includes rows past their date, so the time words would not be true; a number of hours in the text would also drift away from the policy. | closed |
| D-02-5 | A cooking session has a `Cooking now` card on Home. | A person who leaves S-07 must find the way back at once. | closed |
| D-03-1 | The sheet's title is «Add Ingredient» when adding and `Edit Ingredient` when changing. | The mockup has the first only; the same form serves both. | closed |
| D-03-2 | A new item starts with the catalog's quantity, unit and zone and a typical expiry. | Adding an item should be a tap, not a form. Every start value can be changed. | closed |
| D-03-3 | The owned line (`You have 450 g`) shows in add mode only. | It tells the person what the kitchen already holds before more is added. In edit mode the row is the thing being edited. | closed |
| D-04-1 | The mockup's back button on the Inventory tab is not built. | A tab root has nothing behind it (MI-01). | closed |
| D-04-2 | A card tapped on Home sets a filter on Inventory, shown as a chip with a button that clears it. | Without a visible filter a person sees a short list and does not know why. | closed |
| D-04-4 | A row shows the stock badge of B-11, Low Stock or Almost Empty, beside the expiry badge when both apply. | The two states are independent facts about one row. | closed |
| D-04-5 | Inventory is ordered by B-12, not by the order of the mockup. | The mockup's order has no rule behind it (MI-02). | closed |
| D-05-1 | The recipe list has a fourth chip, `All`, with the number of recipes. | A recipe that fits no tier would otherwise appear nowhere, and a person who wants to browse has no list to browse. | veto invited |
| D-05-2 | The chip selected at the start is the first tier that has a recipe, and `All` when none has. It follows the kitchen until the person selects a chip. | A person should land on something to cook, and not on an empty tab. | closed |
| D-05-3 | A saved recipe shows a small heart on its card; it is not a control. | The heart on S-06 is the control. A second one on the card would be a second place to make the same decision. | closed |
| D-05-5 | The surface is titled «Recipe Suggestions». | The mockup's two screens use «Recipe Suggestions» and «Meal Suggestions» for one list (MI-06). | closed |
| D-06-1 | S-06 merges the mockup's recipe screens 06 and 11. | They are one recipe in two states of the same page. | closed |
| D-06-2 | The servings are a pill that opens S-08. | A pill makes the way to change the servings visible on the recipe itself. | closed |
| D-06-3 | The `+` beside the ingredient heading is not built; each missing line has its own `Add`. | A single `+` would act on the whole list, and the person would not know on what. | closed |
| D-06-4 | `Start Cooking` is allowed in every tier and with lines missing. A session in progress shows `Continue Cooking` and a `Start over` button. | A person may have what the kitchen does not record. Blocking would make the app wrong in the exact case where it is least sure. | veto invited |
| D-06-5 | A `Share missing ingredients` button shows when something is missing. | A shopping list is what a missing line is for. | closed |
| D-06-6 | The servings and the swap choices are fixed when a session starts. | A pot of food in progress cannot change from three servings to four. | closed |
| D-07-1 | Each step shows a chip for each ingredient it uses, with the amount for the servings. | The person cooking needs the number at the moment of the step, not on another page. | closed |
| D-07-2 | The back control keeps the session. | Leaving to look at something must not lose the cook. | closed |
| D-07-3 | A running timer has `Cancel timer`; a finished one has `Dismiss`. | A timer started by a tap must be stoppable by a tap. The kit has no pause (D-X-81). | closed |
| D-07-4 | A strip shows the timers of the other steps. | Two steps can run timers at once, and the person must see both. | closed |
| D-07-5 | A menu at the top right holds `End cooking`. | Ending is rare and destructive, so it is not a button on the step. | closed |
| D-07-6 | A cooking session that nobody touched for 6 hours is discarded, unless a timer of the session ends after that moment. | A forgotten session would otherwise show on Home for ever. The rule is B-22. | closed |
| D-07-7 | At the last step `Next` reads `Finish`. With a timer still running, it asks first. | The last step ends the cook, and a running timer is the one thing a person may not want to lose. | closed |
| D-08-1 | S-08 is a sheet with `Close`. Its pills run from 1 to 6, and every line of the recipe is listed, salt and pepper included. | The mockup has pills 1 to 4 and leaves out two lines, so its list would not add up to the dish (MI-11). | closed |
| D-09-1 | A swap choice holds across a change of servings while it can; a decline holds too. The tier chip and the status line ignore the choices. | A choice the person made should not be undone by a pill. The chip speaks for the kitchen, not for the choice. | closed |
| D-09-2 | A member that the kitchen cannot supply is shown dimmed, with its reason, and cannot be selected. | A swap that cannot be cooked is not a swap. | closed |
| D-09-3 | S-09 is a sheet with `Close`. | The mockup's back button has nothing behind it on a sheet. | closed |
| D-12-1 | The header of S-12 reads «3 items need attention» (the count text), not «3 items need to be used within 24–48 hours». | The alert set counts calendar days and includes rows past their date; a number of hours would be false. | closed |
| D-12-2 | A `Find recipes` button sits in the Tips card. | The tip says to use these ingredients first; the button is the way to do it. | closed |
| D-12-3 | The circle at the end of a row marks it as used up. | The mockup shows the circle and no action for it. | closed |
| D-12-4 | S-12 follows B-12's order, not the mockup's (MI-09). | The mockup's order has no rule behind it. | closed |
| D-13-1 | Settings holds the daily reminder (switch and time), `Report a problem` and `About`, and nothing else. | These are the only settings that change something a person can see (D-X-81). | veto invited |
| D-13-2 | The About page holds the name and version, one line about where the data lives, the privacy and support links, and the licenses of the fonts. | A store build needs the links (D-X-93) and the fonts' licences ask that their text travels with them. | closed |
| D-14-1 | S-14 is a starter picker: tap what you have, and it becomes rows with typical amounts and dates. | An empty Home on the first day shows nothing of what the app does. | veto invited |
| D-14-2 | S-14 offers the daily reminder once. | A reminder is understood best where the person has just told the app what they have. | closed |
| D-15-2 | The mockup's seventh tile «Leaves» is not built. | The catalog has six categories and «Leaves» matches none (MI-10). | closed |
| D-16-1 | S-16 exists: after cooking, the app offers to take the used ingredients out of the kitchen, and changes nothing until the person confirms. | Without it the kitchen drifts from the shelf after every meal. The mockup has no such screen. | veto invited |
| D-16-2 | An amount row has a stepper (`−`, `+`) that cannot go above the stock; a presence row has a `Used up?` switch. | The person may have used less than the recipe says; and a pinch of salt is not an amount. | closed |
| D-16-3 | Each amount row has a check that includes or leaves out the whole line. | A person may have used the chicken and not the rice. Without the check the only way to leave a line out is to bring its stepper to zero. | veto invited |
| D-17-1 | S-17 is a card on Home with no action. | The tally is a fact to read, not a place to go. | closed |
| D-18-1 | S-18 explains in plain words which of the two things failed, offers `Try again` and `Report a problem`, and nothing else. | See D-X-74. | closed |
| D-19-1 | S-19 shows the whole report before anything is sent, and sends only through the system's mail composer. | A person must see what leaves the phone and must tap the final send themselves (`03-ENGINEERING/FIELD-QUALITY.md` §3). | closed |

## 3. What the mockup shows and the app does not build

| Id | The mockup's element | Why it is not built |
|---|---|---|
| RM-1 | «Sign In» on the welcome screen | No account exists (D-X-81). |
| RM-2 | «Offline Mode» row and toggle | The app never needs a network (D-X-81). |
| RM-3 | «Storage Zones» row | The zones are fixed (D-X-81). |
| RM-4 | «Units» row | The units are fixed (D-X-81). |
| RM-5 | Tab «More» | Replaced by three tabs and a gear (D-X-77, D-X-78). |
| RM-6 | Back buttons on tab roots | A tab root has nothing behind it (D-04-1). |
| RM-7 | Tile «Leaves» | Matches no category (D-15-2). |
| RM-8 | The `+` beside the ingredient heading of a recipe | Replaced by one `Add` for each missing line (D-06-3). |
| RM-9 | The time words of «2 items · within 24h» on a Home card | Not what the rule counts (D-02-3). |

## 4. Where the mockup contradicts itself

| Id | The contradiction | What the kit does |
|---|---|---|
| MI-01 | Screens 04 and 05 show a back button on a screen that is also a tab. | Not built (D-04-1, D-X-77). |
| MI-02 | The rows of screen 04 are not in the order of B-12. | B-12 wins (D-04-5). |
| MI-03 | Screens 05 and 10 write «Swap: chicken → lentils»; the catalog's name is `Chicken Breast`. | `Swap: chicken breast → lentils` (D-X-96). |
| MI-04 | Screen 05 puts Chicken Stir-fry, which lacks only an optional line, under «Almost Ready». | It is Ready Now (D-X-69). |
| MI-05 | Screen 10 puts Vegetable Curry, which lacks only an optional ingredient, under «Almost Ready». | It is Ready Now (D-X-69). |
| MI-06 | Screen 05 is titled «Recipe Suggestions» and screen 10 «Meal Suggestions». | «Recipe Suggestions» (D-05-5). |
| MI-07 | Screens 06 and 08 write «Olive oil»; screen 04 writes «Olive Oil». | `Olive Oil` (D-X-96). |
| MI-08 | Screens 02 and 04 list Fridge, Pantry, Freezer; screens 03 and 13 list Pantry, Fridge, Freezer. | Fridge, Pantry, Freezer (D-X-92). |
| MI-09 | Screen 12 lists Spinach before Ground Beef; B-12 puts Ground Beef first. | B-12 wins (D-12-4). |
| MI-10 | Screen 02 has a seventh category tile, «Leaves». | Not built (D-15-2). |
| MI-11 | Screen 08's list of quantities leaves out Salt and Pepper, which the recipe has. | Every line is listed (D-08-1). |
| MI-12 | Screen 03's category chip reads «Vegetable» (singular) where the tiles read «Vegetables». | The chip is singular and the tiles plural (R-00-9). |
| MI-13 | Screen 13 shows the tab «More». | Not built (D-X-77). |
