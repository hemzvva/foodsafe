# Facts verified, and what is still open

The distilled result of the doubt log (`DOUBT-LOG.md`, which holds every doubt, its test and its result). This page says what the kit may rely on and what a card has to settle. A fact here was read from a source or tested by a script; everything else is a hypothesis. Content that came from an AI tool, the owner or a friend is a hypothesis until a source or a test supports it.

## Held (rely on it)

| Area | Fact | Where it is used |
|---|---|---|
| Rules | the oracle `tools/rules_reference.py` holds B-01 to B-27 (24 written, 3 unassigned), 652 vectors and 1311 hand-checked cases; every policy constant fails a vector when changed; the mutation runs found no unexplained gap | CORE-API, TESTING |
| Alarms | an alert-only fixed-date alarm needs no Live Activity or widget extension according to the WWDC25 text; Apple's engineer says alarms are expected to persist after restart, force quit and crash, that hidden or passcode-locked apps silently fail, and that the number of alarms has no set limit | COOKING-TIMERS-AND-ALARMS §3, §3.1 |
| Rules | the alarm plan settles in one pass in 20,000 random scenarios | COOKING-TIMERS-AND-ALARMS §5 |
| Content | the 30-recipe bundle passes the invariants and the content rules; with the 21 starters it gives 4 Ready Now, 5 Almost Ready and 1 Smart Swap | RECIPE-CONTENT-SPEC §8 |
| Food | the safe temperatures of the recipes are the foodsafety.gov values: poultry 165°F (74°C), ground beef 160°F (71°C), fish 145°F (63°C), egg dishes 160°F (71°C), leftovers 165°F (74°C) | RECIPE-CONTENT-SPEC §3 |
| Food | cooked rice: cool within 1 hour when it is 90°F or hotter, and no recipe states a number of days | RECIPE-CONTENT-SPEC §3 |
| Build | the `macos-26` image has Xcode 26.6 by default and simulators 26.2, 26.4 and 26.5 | BUILD-ENVIRONMENT §1 |
| Build | the owner's phone is an iPhone 16e on iOS 27.2.1, so the minimum system of iOS 26.1 stands (D-028, Q-07) | OWNER-INPUTS, QUESTIONS Q-07 |
| Design | every text colour pair passes 4.5 to 1 and is recomputed by `kit_check.py`; light appearance only | COLOUR |
| Design | the five fonts are open-licence (OFL) and ship unmodified with their licences shown in the app | TYPOGRAPHY, S-13 |
| Store | the guidelines ask for an in-app privacy-policy link (5.1.1) and easy contact information (1.5) | S-13 |
| Fields | what crash data reaches the owner without Xcode: mailed report, TestFlight feedback, the App Store Connect API, a mailed device log | FIELD-QUALITY §2 |

## Open (a card settles it, a device shows it, or the owner decides)

| Open item | Settled by |
|---|---|
| The pipeline has no iOS 27 simulator (the runner tops out at iOS 26.5), so how the app behaves on iOS 27 is confirmed on the owner's phone only | the owner's phone, once a TestFlight build exists (signing is deferred by the owner) |
| AlarmKit alarms are reported late, silent or lost by several developers on iOS 26.0 to 27.0 with no fix announced; the rate for this app is not known; Q-01 holds a backup notification | the owner's phone (TESTING §8, D-089, D-091) |
| The default values of `AlarmManager.AlarmConfiguration.alarm(...)`; whether the title shows unchanged | T-02 on the simulator (D-029) |
| `NSDecimalRound` with `.plain` rounding every tie up; typed throws in Core | the first Swift test run of T-09 (D-063) |
| `@Model` classes nested in a `VersionedSchema` without a warning in Swift 6 mode; bit-exact `Double` and `Int` round trips; `save()` atomicity | the first CI runs of T-11 (D-074, D-077) |
| Whether `MXMetricManager` gives a deprecation warning on Xcode 26.6 | the first build of T-02 (D-044) |
| The privacy-manifest reason code for reading free storage | T-21, from Apple's page (D-047) |
| Whether TestFlight can be told from the App Store at run time | T-02 and T-22 (D-046) |
| Shelf-life numbers of `banana`, `vegetable-broth` and `curry-paste` have no source; the current USDA FoodKeeper file could not be read (the others rest on a 2019 copy, an extension chart or the maker) | T-21 (D-034, D-094) |
| Hot-soup wording follows the Vitamix manual and a Breville page; shrimp doneness follows the FDA page; the zucchini step is a technique with a recipe source (D-095) | held; a later review reads the pages again |
| Swap clusters: `citrus` is supported by one page; `leafy-greens`, `melting-cheese` and `milk-cream` are supported in part; `fresh-herbs` and `canned-beans` were not checked (D-087, D-096) | the owner tasting |
| The look of eleven dish pictures at full size; cilantro versus parsley and the two apples | T-18 and the owner (D-016, D-019) |
| The terms of the tool that made the art and the copyright status of generated art | the owner (D-018) |
| Automatic signing through the API key on a runner; upload through `exportArchive` | T-22 (BUILD-ENVIRONMENT §6) |
| Increase Contrast mapping; Kalam single-line height; font scaling on a device | the owner's phone (D-005, D-035, D-036) |
| Non-Western numerals in the decimal pad | the owner's phone or a simulator setting (D-083) |
| The order of suggestions when two rescued ingredients expire on the same day | a later change with its own vectors (D-061) |
