# Review of the friend's plan (design.md and "complete build plan, A to Z")

Method: doubt-driven. Each claim got a doubt, then a test (a script run, a file read, a primary source read) or the mark `confirm`. The friend's documents are a lead, not a source (owner instruction). Raw copies: `reference-attachments/friend-plan/`. Scripts: `_rebuild/tools/contrast_matrix.py`, `_rebuild/tools/art_pale_check.py`; sampling helpers are described in `DOUBT-LOG.md`.

Verdicts: **ADOPT** (take as written), **ADAPT** (take the idea, change the rule), **REJECT** (tested, wrong or worse), **CONFIRM** (cannot be tested here; carried as `confirm` with the test named), **SAME** (we already decided the same).

## 0. How independent is it?
The friend's colour table is not independent evidence. Its base tokens (paper, ink, inkSoft, greenDeep, the five washes, orangeAccent) appear verbatim in our own `FoodSafe-Project/design.md`, which the friend's file names as its source. Only the darkened text colours (green `#47705A`, coralText, amberText, blueText) and cardSunk are new. Treat everything below as the friend's reading of our package plus some new ideas.

## 1. Facts about the owner's test zip
| # | Claim | Test | Result | Verdict |
|---|---|---|---|---|
| F-01 | "92 ZIP images" | counted `IMG_*` in the unzipped copy; range 0478..0570 | 93 files, contiguous | REJECT (off by one) |
| F-02 | "56 ingredient cutouts + empty jar" | counted art files; matched to the 57 catalog ids | 57 + jar = 58; every catalog id has art | REJECT (off by one) |
| F-03 | "catalog 57 items" | parsed the catalog source | 57 unique ids | SAME |
| F-04 | "milk, mozzarella, tofu and empty jar are very pale" | opaque-pixel count and render on card and on a green tile (`_rebuild/review` contact sheet) | true, and wider: interiors were keyed out with the white background, so milk, mozzarella, tofu, jar, feta and butter are outline-only; on a tinted tile the interior turns tile-coloured (mozzarella looks green) | ADAPT: the rule "cutouts only on cream surfaces or a card-coloured disc" already covers it; the six get regeneration prompts |
| F-05 | recipes "solid, a few errors"; "in the stir-fry, soy sauce is the glaze so it can't be optional" | parsed the 22 recipes, tokens, catalog, swaps (script) | 0 token or catalog errors; soy sauce is already **core** in all three stir-fries and fried rice. The friend's example is wrong for the zip. Real issues found by reading: no safe-doneness cues for poultry, beef, fish, eggs; fried rice tells the cook to cool rice with no time limit | ADAPT: content spec adds a safe-doneness line to every step that cooks raw meat, poultry, fish or eggs (sources below) and a cooling rule for rice |
| F-06 | swap groups "very good idea" | read the 14 groups | the portion-factor model is good; the groups are global, which is unsafe: `quick_protein` swaps chicken, shrimp, tofu and chickpeas at 1:1, so a recipe whose step says 3 minutes (shrimp) could be cooked with chicken; `legumes` swaps dry lentils for cooked beans | ADAPT: factors authored per recipe line (allowlist), validator rejects a swap across cook classes |
| F-07 | rename `kale_white_bean_soup` | read recipe and art | the dish is chickpeas | SAME (already `kale-chickpea-soup`) |
| F-08 | paper texture "in reserve" | luma std of the tile 3.6 vs 4.1 for paper pixels of the mockup; wrap seam 4.0 vs 2.5 typical neighbour step | subtle, not creased; tiles with a faint seam | SAME: flat cream by default (owner rule); if ever used, at most 0.35 opacity and only after a side-by-side |

## 2. Colour and type
| # | Claim | Test | Result | Verdict |
|---|---|---|---|---|
| F-09 | contrast figures 12.1, 5.3, 5.1, 4.8, 4.9, 4.9, 5.0 | recomputed WCAG ratios (`contrast_matrix.py`) | all within 0.1 of the claim | ADOPT |
| F-10 | "mockup's #527B5E measured 4.4:1" | sampled the real mockup | #527B5E is our own representative token; the mockup's median button fill over 13 screens is `#477459` (4.90:1 with `#FBF4E5`) | ADAPT: use green `#47705A` (5.14:1), inside the sampled range `#437359`..`#55795B` |
| F-11 | paper `#F7EEDC`, card `#FAF2E1`, cardSunk `#EEE4CE` | median of all 13 rectified screens | paper `#F6EAD7` (49% of pixels), card `#FAF1DE`, sunk `#EDE4D3`; the friend is within 5 levels | ADAPT: measured values become the tokens |
| F-12 | the darkened text tokens pass on their wash | full matrix, measured surfaces | pass 4.5:1 on paper, card and cardSunk; fail on some other washes (amberText on greenWash 4.43; on the mockup's own Smart Swap pill `#CADBDA` blueText 4.32 and greenDeep 4.45) | ADOPT with an allowed-pairs table and a unit test over the pairs; use the friend's lighter blueWash `#DAE9EC` |
| F-13 | per-screen title tilts (home -1.0, add +0.85, expiry -0.8 ...) | compared with `SCREEN-COORDINATE-MASTER.json` rotation of each title | differ by 0.05 to 0.45 degree (add +0.4 measured, expiry -0.4, settings +0.45) | REJECT the friend's numbers; measured values stay |
| F-14 | type sizes 24/28/18/16-17 | measured roles in the master are 22/27/17/14-15 for the mockup font; the five fonts differ in x-height | sizes must be matched by x-height, not copied | ADAPT: `TYPOGRAPHY.md` |
| F-15 | roles: Caveat Brush brand only; Kalam titles; Patrick Hand body and amounts; Kalam Light unused | numerals test: Kalam `1`, `I`, `l`, `|` are indistinguishable | amounts and digits belong to Patrick Hand or Caveat Brush (agrees with the friend); the owner asked for variety, so Kalam Light keeps a narrow role | ADAPT |
| F-16 | "no bundled font has an arrow" | `cmap` of the five files | true for U+2192; also missing: check mark, star; present: middle dot, en dash, ellipsis, degree, one half | ADOPT (drawn arrow glyph) |
| F-17 | Purisa stays as fallback | owner replaced the mockup font with the five fonts | not needed; Purisa is not one of the owner's fonts | REJECT |
| F-18 | 50 drawn glyphs incl. `offline` | 46 in the test app; four weak | `offline` is not needed | ADAPT |

## 3. Product rules
| # | Claim | Test | Result | Verdict |
|---|---|---|---|---|
| F-19 | iOS 18 minimum; iOS 26 would "cut out many phones" | Apple, App Store usage page, measured 7 Jun 2026: 79% of all devices and 86% of devices from the last four years run iOS 26 | 21% of devices were below iOS 26 at that date; by now more have moved, but the page gives no newer figure | CONFIRM: kit keeps iOS 26.1 (one timer path); owner veto item; the owner's own iPhone model is unknown and decides it |
| F-20 | local notifications are enough for timers | Apple AlarmKit sample page: an alarm "overrides both a device's focus and silent mode"; needs `NSAlarmKitUsageDescription`; iOS 26.0+ | notifications obey the silent switch (source to read before the kit says so: `confirm`) | ADAPT: keep AlarmKit, add an honest limits note |
| F-21 | (not in the plan, found while testing) AlarmKit reliability | Apple Developer Forums thread 825427 (May and June 2026): late alarms of 20 s to 4+ min on locked iOS 26.x devices, up to 26.5, no Apple reply on the page | real risk for "real alarms" | CONFIRM on a device; kit: alert-only fixed-date alarms (no countdown presentation, so no widget extension is expected, Apple's sample says the extension is expected for countdown presentations); in-app timer always shown; kit tells the cook that timers are aids and a thermometer decides doneness |
| F-22 | five-slot custom tab bar over a hidden TabView | cost review, no device here | custom bars cost VoiceOver tab semantics, state restoration, keyboard and iPad behaviour; the system bar can carry custom icons; a raised + cannot be native | REJECT as default (three native tabs, gear sheet); `confirm`: custom label font in the iOS 26 tab bar |
| F-23 | "Try a sample kitchen" instead of Sign In | read | duplicates the starter picker and puts fake food into the real inventory, then needs "Reset sample data" | REJECT for users; ADAPT: demo data behind a launch argument in debug and UI-test builds only (screenshots) |
| F-24 | "Always offline" fixed row | read | a row that does nothing | ADAPT: one sentence in About ("Works without internet. Your food stays on this phone.") |
| F-25 | tiers: Ready Now needs every garnish; Almost Ready = garnish missing; Smart Swap when a core line has a swap; one missing core line with no swap is not suggested | read the mockup strings and the oracle | the mockup does show `Missing: soy sauce (optional)` under Almost Ready, so the friend reads it literally; but a dish that can be cooked now would be labelled "almost"; ours (D-X-69): optional never changes the tier, Almost Ready = a required line missing; the mockup sentence stays as a status line | REJECT (owner veto item "optional-ingredient rule") |
| F-26 | Expiring Soon = 0 to 3 days; "Within 24h shows for today and tomorrow" | mockup strings: `2 items · within 24h` (Home) and `3 items need to be used within 24-48 hours` (Expiration Priority) | the friend's 3 days contradicts its own banner; the oracle uses card <= 1 day, alert and use-first <= 2 days, Soon badge <= 3 days | REJECT |
| F-27 | Low Stock <= 40%, Almost Empty <= 15% | no ground truth | oracle uses 50% and 20% with 571 hand-checked cases built on them | SAME (tunable constants in one place) |
| F-28 | rescue points 5/4/3/2 by days left | compared with B-09 | counts of distinct rescued ingredients are simpler to explain; weights are arbitrary | ADAPT: after the baseline oracle is green, add a tie-break "soonest rescued ingredient first" (one key element, new vectors) |
| F-29 | amounts round to 1 g (<10), 5 g (10-100), 10 g (>=100); pieces round up to half | measured worst relative error over 0.05..1000 g | friend: 20% at 12.5 g and 0 g shown for amounts under 0.5 g; oracle B-05: 4.8% at 10.5 g (>= 10 g) | REJECT (the oracle's rule stays) |
| F-30 | piece weights (tomato about 120 g) for unit conversion | no sourced data in hand | 57 numbers to verify; presence rule already covers mixed units | BACKLOG (BL, needs sources) |
| F-31 | "may need a few more minutes" note when doubling | cooking logic | boil and simmer times do not scale; blanket note is wrong for many steps | REJECT; recipe authors may write the caveat into a step where true |
| F-32 | servings above the possible are disabled with "Limited by tomatoes, 500 g left" | read B-08 and `status_line` | the oracle already reports `Missing: tomatoes` for a servings count the stock cannot cover | SAME (the hint reuses the status line) |
| F-33 | cook-and-deduct from the soonest batch, Undo bar, cook log with rescued count | compared with B-16 and B-18 | same rules; the Undo bar needs a place in S-16 | SAME; ADOPT the Undo bar in the S-16 spec |
| F-34 | screen stays awake while cooking | Apple API `isIdleTimerDisabled` | cheap and useful for a kitchen | ADOPT in S-07 |
| F-35 | ask notification permission after the first near-expiry item or in Settings, never on first launch | read | consistent with the opt-in decision | ADAPT: Settings toggle plus a one-time card on Home when something is within the alert window |
| F-36 | "By Season" with hemisphere | read | needs a hemisphere setting, low value | REJECT |
| F-37 | Favourites screen | read the mockup: heart on Home and on recipe detail | a heart that does nothing is a dead control | ADOPT as a toggle on S-06 plus a "Saved" filter on S-05 (no new surface); S2 settles where the Home heart goes |
| F-38 | Storage Zones (reorder, hide) and Units (US display) rows | read | each needs a real effect or is removed | OPEN for S2 (US display is a large feature: cups need densities) |
| F-39 | `validate_content.py` checks: ingredients exist, tokens match, swap ids exist, art exists, units match dimensions | the same checks pass on the test data | all pass; the script already needed these | ADOPT |
| F-40 | twelve stages A to L, four owner checkpoints "in the simulator" | the owner's Mac cannot run current Xcode | checkpoints by simulator are impossible for the owner | REJECT; ADAPT Stage L: CI job builds on a macOS runner (Xcode 26.6 default, iOS 26.5 simulators, read 28 Nov 2026 from the runner image list), takes one screenshot per surface and publishes them beside the mockup crop |

## 4. Sources read for this review
- Apple, "Scheduling an alarm with AlarmKit" (documentation sample, availability iOS 26.0+).
- Apple Developer Forums, thread 825427 (AlarmKit late alarms).
- Apple, App Store "iOS and iPadOS usage" (measured 7 June 2026).
- foodsafety.gov, safe minimum internal temperatures: poultry 165 F (74 C); ground beef, pork, sausage 160 F (71 C); steaks, roasts, chops 145 F (63 C) with 3 minutes rest; fish 145 F (63 C) or until opaque and flaking; shrimp, lobster, crab, scallops until opaque and pearly white; egg dishes 160 F (71 C); leftovers and casseroles 165 F (74 C).
- Food Standards Scotland, cooked rice: cool within 1 hour, refrigerate promptly, eat within 24 hours, reheat until steaming hot, reheat only once (reason: *Bacillus cereus* spores survive cooking).
- GitHub actions/runner-images, macOS 26 readme (image 20261123): Xcode 26.6 default, 26.0.1 to 26.5 present, simulators iOS 26.2, 26.4, 26.5; Xcode 27 announced as public preview.

## 5. What the friend got right that the kit lacked
Verified text-colour darkening; numerals not in Kalam; screen awake while cooking; contextual notification ask; heart made real; screenshots as proof of fidelity; the validator checklist. What it got wrong: three counts, the soy sauce example, global tilt and tier rules, rounding, simulator checkpoints, the sample kitchen.
