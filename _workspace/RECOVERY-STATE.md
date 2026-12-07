> **Layout changed (2026-12-07).** The kit is now the root of this repository (`AGENTS.md`, `00-READ-FIRST/` … `tools/`, `design-package/`, `DOUBT-LOG.md`, `PROGRESS.md`, `OWNER-INPUTS.md`). Everything of mine that is not part of the kit is in `_workspace/` (this file, `OWNER-RULES.md`, `PLAN-REBUILD.md`, `_rebuild/`, `reference-attachments/`, `FoodSafe-Project/`). Where older text says `FoodSafe-Build-Kit/<path>`, read `<path>` at the repository root. The final zip is the repository root without `_workspace/`, `.git/` and `PROGRESS.md`'s working notes.
> **Scope change (owner, 2026-12-07 13:32).** Only the app structure is mine to write. S3 to S6 were cut down: the store pack, owner guides, performance doc and field prompts are tasks (T-17, T-20, T-21) that OpenCode runs. S2 to S6 are written; what remains is the final zip, the master prompt in chat and the final reply (see PLAN-REBUILD section 9, adjusted).

# FoodSafe Build Kit: state at the moment the workspace was lost

Written after the sandbox reset. It is the one file to read to continue the work. Everything here comes from the session summary; nothing in it was re-verified after the loss.

## 1. What the project is
FoodSafe: a 13-screen iPhone app (from the owner's mockup). The deliverable is ONE zip, "FoodSafe Build Kit", for an AI coding agent (OpenCode). The agent only codes; the kit holds every decision, spec, task card and prompt. A short master prompt is delivered in chat, outside the zip.

Surviving inputs (in this repo): `FoodSafe-Project/` (design package of Oct 25, 211 files) and `reference-attachments/` (design.md, three text files, the mockup PNG). Published pages: "FoodSafe UI Replica Spec" and "FoodSafe Replica Check".

## 2. Owner rules (all still in force)
- No sub-agents; do the work directly.
- No dates, deadlines or time pressure in the kit. No size limit. Include everything, no compressing.
- Be precise and fact-checked. Mark anything unverified as "confirm". Do not invent.
- Brief: preserve the mockup's visual identity but treat it as a reference; architecture, tabs, hierarchy, button placement, functionality and interactions may be improved. Aim for Apple Design Award craft: intuitive, distinctive, fun, meaningful animation. Think critically; no roleplay.
- Production art must never be pasted crops of the mockup.
- Never write the owner's e-mail, finances, country or other personal details into the kit. The support address is a build variable `FS_SUPPORT_EMAIL`.
- The owner's Mac is a 2015 MacBook Air and cannot run current Xcode. Builds run on a GitHub Actions macOS runner.
- Terse, direct, honest communication. Push every stage to this repo and send a zip.

## 3. Decisions in force
iPhone only; iOS 26.1 minimum; portrait; light only; English only; free; no network, accounts or third-party code. SwiftUI + SwiftData; AlarmKit for timers; UserNotifications for one daily digest only; XcodeGen; Swift 6 with zero warnings. Banned: `DispatchQueue.main.async`, `Task.detached`.
Layers: `FoodSafeCore <- Data <- Services <- Features <- App`.
Three tabs: Home, Inventory, Recipes. Settings is a gear sheet.
Surfaces: S-01 Welcome, S-14 Starter picker, S-02 Home, S-17 This-month card, S-04 Inventory, S-03 Item sheet, S-15 Add picker, S-12 Use First, S-05 Recipe suggestions, S-06 Recipe detail, S-08 Servings, S-09 Swaps, S-07 Cooking, S-16 Cook-complete, S-13 Settings, S-18 Data problem, S-19 Report a problem.
Features: about 30 recipes with step-by-step cooking and real timers/alarms; cook-and-deduct from stock; used/thrown-away log; starter picker; optional daily reminder; accessible text colours and Dynamic Type; Apple-only diagnostics; user-sent problem report; privacy label answers. Removed as valueless: Offline Mode toggle, sign-in, export/import, timer pause, use-by/best-before switch.
Other calls: optional ingredients never change a recipe's tier (D-X-69); report retention 90 days; attachment limit 256 KiB; empty values read `unknown`.

## 4. Rule semantics to re-derive (B-01..B-27)
Key ones: B-08 per recipe line: available -> have; else optional -> missingOptional; else first available cluster member (authored order, skip self, skip members with no swap factor) -> swap; else missing. Tier is computed over required lines only. B-09 sort key: tier, more rescued ingredients, fewer missing, minutes, lower-case title, id. B-16 cook-and-deduct: proposals use the amount shown on screen; deduct from the soonest-to-expire row (ties by addedAt then id); starting quantity never changes; zero removes the row. B-17 digest covers 14 days; a row is listed on days where days-left is 0..2. B-18 monthly tally by calendar month and year. B-22 timer label rounds seconds up. B-24 steppers have a smallest step per unit. B-27 catalog search: starts-with, then contains, then alias-contains.
Conventions: value types, no decimal literals with a point, one rounding helper (half up), no clock or locale reads inside Core, total orderings, no traps.

## 5. Planned kit layout
00-READ-FIRST, 01-PRODUCT (surface specs, business rules, data model, decisions, recipe content spec), 02-DESIGN (design system, motion, art brief), 03-ENGINEERING (architecture, Core API, testing, field quality, coding standards, accessibility, performance), 04-APP-STORE, 05-PLAN (plan + 33 task cards T-00..T-26 with sub-cards), 06-PROMPTS (master, phase prompts, reviewers), tools (rule oracle, test vectors, mutation check, fact-check scripts), `design-package/`.

## 6. Progress at the time of loss
Done: toolchain; mockup segmentation; per-screen docs; cross-screen docs; information architecture and surface specs; rules/data-model/decisions update; platform facts; rule oracle with 571 hand-checked cases; test vectors; mutation tool (144 mistakes, all caught); task cards T-00, T-01, T-02, T-03, T-03b, T-03c.
Not started or unfinished: task cards T-04..T-26 (T-09, T-10, T-10b next); mission, ground rules, glossary; owner setup guide; root README/AGENTS.md/opencode.json; motion and delight docs; contrast audit, art brief, style lock; accessibility, coding standards, performance, slop-prevention, research basis; App Store docs; planning working files; prompts; lint/check tools; final review, zip and master prompt.

## 7. Simplified rebuild order (each stage: commit, push, send zip)
1. Core: rules + oracle + vectors + mutation check; task cards T-09, T-10, T-10b.
2. Product: business rules, data model, surface specs, recipe content spec.
3. Plan: task cards T-04..T-26, PLAN, AGENTS.md, opencode.json, README.
4. Engineering and design docs (architecture, testing, motion, accessibility, coding standards).
5. App Store docs and owner guide.
6. Prompts, checks, final zip, master prompt.
Keep it lean: one precise doc per topic, no duplicated rules, every id defined once.

## 8. State after the rebuild began (read this too)

**The owner's rules are in `OWNER-RULES.md` (repo root): the ledger, with strength, status and where each is enforced. Read it before acting.** The method rule is doubt-driven development: `DOUBT-LOG.md` (repo root) holds each doubt, its test and result.

### Done and pushed
- Stage 0 (intake, checker, read-first skeleton).
- The owner's test zip ("test_for_foodsafe.zip", made on another iOS app-builder platform) unzipped in `reference-attachments/test-for-foodsafe/`; it is mostly art (22 watercolour dishes, 64 cutouts, a paper texture) plus 7 text files of SwiftUI and Python. Review notes: `_rebuild/review/`.
- Art imported into the kit with stable ids: `assets/art/` (93 files, manifest, `ART-README.md` with provenance, rules of use and open items).
- Five OFL fonts in `assets/fonts/` with licences and `fonts-manifest.json`; the mockup font is replaced.
- The friend's design and build plan reviewed claim by claim: `_rebuild/review/FRIEND-PLAN-REVIEW.md` (its tokens came from our own `design.md`; counts, tiers, rounding and tilts were wrong; text-colour darkening, numerals rule, screen-awake, contextual notification ask, CI screenshots and a validator checklist were adopted).
- `02-DESIGN/tokens.json` and `COLOUR.md` (green fill `#47705A` because the mockup's `#527B5E` gives 4.40:1 against its label), `02-DESIGN/TYPOGRAPHY.md` (21 roles over five faces; rules TY-01..TY-13).
- `DOUBT-LOG.md`, `OWNER-RULES.md`, `_rebuild/STAGE1-STITCH-PLAN.md`, `_rebuild/evidence/` (renders and scratch tools behind the decisions).

### Decisions made in this phase
- Typography: Patrick Hand for reading and metadata, Kalam Bold for titles, item names and buttons, Kalam Regular for labels, Kalam Light (20 pt or larger only) for notes and tagline, Caveat Brush for wordmark, badges, big amounts and timer digits. Digits are never set in Kalam. Timers draw fixed-width digit cells. Kalam multi-line text uses `.lineHeight(.multiple(factor: 1.25))` (iOS 26.0+).
- Colour: flat cream `#F6EAD7`; 41 allowed text/surface pairs, all at 4.5:1 or better; pairs live in component variants.
- Art: the owner's generated set is production art v1 (terms of the other platform and AI-art copyright are `confirm`); cutouts only on cream surfaces; six line-art cutouts need regeneration; eight new recipes have no dish art yet; cooking scene and app icon not made.
- Test-app ideas adopted: seeded-wobble `SketchRect` and `SketchCircle`, a press style (scale 0.97), `.sensoryFeedback(.selection)`, a code-drawn `Glyph` set (46 glyphs; weak: gear, reset, cutlery, offline), per-recipe-line swap lists with a cook-class check, 22 recipes as the base of the 30-recipe database (they need safe-doneness lines per step, a rice cooling rule, and `kale-white-bean` renamed `kale-chickpea`).
- Platform facts checked against sources (see `DOUBT-LOG.md` D-028..D-034): iOS 26.1 minimum (reach figures there), AlarmKit with fixed-date alert-only alarms (reliability open), macOS 26 runner with Xcode 26.6 and the iOS 26.5 simulator, food-safe temperatures and the rice rule.

### Next steps, in order
1. Stage 1 (task S1): assemble and run the oracle by `_rebuild/STAGE1-STITCH-PLAN.md`; then `CORE-API.md`, `BUSINESS-RULES.md`, task cards T-09, T-10, T-10b.
2. Kit documents that still must carry this phase's decisions: a reference copy of the test-app code with its review; `FACTS-VERIFIED.md`; the 13 mockup screens (candidate folder `02-DESIGN/reference/mockup/`, 1.6 MB); update `02-DESIGN/preview/type-system.html` (quantity role, titles, measured palette); add the `TY-nn` id family to the plan (section 4 of `PLAN-REBUILD.md`).
3. `kit_check.py` must exempt by exact path the three OFL licence texts from the e-mail scan (they carry the font authors' addresses); `validate_content.py` must check: strings inside the font-safe character set, no digit in recipe titles and ingredient names, ingredients exist, tokens both ways, swap ids exist, art exists for every id, unit matches the dimension, swap cook-class.
4. Stages 2 to 6 of `PLAN-REBUILD.md` section 5. The kit docs must reflect: multi-font typography, adopted test-app ideas, verified and rejected friend-plan items, a CI screenshot job, a demo-data launch argument (debug only), safe-doneness and rice rules, per-line swaps, favourites, screen-awake while cooking, an Undo bar, the contextual notification ask.
5. Facts still to verify with sources: FoodKeeper shelf-life data (else `confirm`), App Store Connect upload and the Xcode SDK requirement, silent-switch behaviour of notifications, AI-art terms. Device tests that only a phone can close: AlarmKit reliability, `UIAppFonts` registration, Kalam line box, custom tab-label font.

### Task list to rebuild after a reset (TaskCreate, by name)
S1 Core rules and proof (in progress); S2 product docs; S3 plan and agent files; S4 engineering and design docs; S5 store pack and owner guide; S6 prompts, kit_check, final zip and reply. Finished: owner-rules ledger; friend-plan review; DOUBT-LOG, TYPOGRAPHY and ART-README. In progress: test zip and fonts review (remaining: the type preview fix and the kit copy of the test-app review).

### Additions to the final reply (beyond `PLAN-REBUILD.md` section 9)
- Ask for the owner's iPhone model and iOS version; they decide the minimum iOS (26.1 reaches 79% of all devices and 86% of devices from the last four years in Apple's published figures; iOS 18 is the owner-veto alternative, which would need a second timer path).
- Veto items: native three tabs against the mockup's five-slot bar; the optional-ingredient rule and tier meaning; Add-button placement; type sizes about 1.2 to 1.3 times the mockup's.
- Art: the line-art cutouts to regenerate, the eight dishes still missing, the cilantro and parsley and two-apple pairs for the owner's eyes, the AI-art terms to read.
- The correction owed about the food-waste study.
