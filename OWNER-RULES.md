# OWNER-RULES: everything the owner has told me to do, with strength, status and where it is enforced

This is the ledger the kit's `GROUND-RULES.md` and `AGENTS.md` are derived from. When a rule here and another file disagree, this file wins; fix the other file.

## Honest limits of this ledger
- The owner's earliest prompts no longer exist verbatim. What survives: summaries of earlier work, the memory store, the notes in this repo (`RECOVERY-STATE.md` section 2, `PLAN-REBUILD.md`), and the later messages, which are quoted below. A rule marked (verbatim) is quoted from a message I still have; a rule marked (paraphrase) is rebuilt from notes and may differ in wording from what the owner wrote.
- Personal details are named here only as categories. No value of any kind is recorded in this repo's kit files.
- Strength: MUST and NEVER are binding; PREFER is a default that a better argument may beat (say why in the work).

## A. Process and delivery
| id | strength | rule | source | status | enforced by |
|---|---|---|---|---|---|
| OR-01 | NEVER | Do not launch sub-agents. "continue, but dint run agents, do it urself" (verbatim). Do the work directly. | owner message | in force | `PLAN-REBUILD.md` section 1; kit `AGENTS.md` (planned, S3) |
| OR-02 | MUST | The deliverable is ONE downloadable zip, "FoodSafe Build Kit", plus one master prompt for OpenCode delivered in chat, outside the zip. (paraphrase) | earliest prompts | in force | `PLAN-REBUILD.md` section 9 |
| OR-03 | MUST | OpenCode only writes code. Every decision, spec, test and prompt it needs is in the kit. (paraphrase) | earliest prompts | in force | `PLAN-REBUILD.md` section 2 |
| OR-04 | MUST | Push everything to the private GitHub repo `hemzvva/foodsafe`: "from now on, push everything there" (verbatim); push after each finished group of files. | owner message | in force | `PLAN-REBUILD.md` section 1 |
| OR-05 | MUST | Every zip the owner sends or I build also lives unzipped in the repo: "upload everything into github, with zip unzipped, and push everything u made till this point" (verbatim). | owner message | in force | `reference-attachments/`, `FoodSafe-Project/` |
| OR-06 | MUST | "for risks of the reset, push everything u have into github, everything" (verbatim). Scratch tools, renders and notes are kept in `_rebuild/`; raw chat transcripts are not pushed (they hold personal details). | owner message | done once; repeat before any long pause | `_rebuild/evidence/`, `_rebuild/notes/` |
| OR-07 | MUST | Lean scope, full quality: "i dont want u to act like ur creating a billion dollar company ... but there shouldnt be any sacrifices to the output quality" (verbatim). No company-sized machinery around the app; nothing the code needs is dropped. | owner message | in force | `PLAN-REBUILD.md` section 2b |
| OR-08 | MUST | The kit has no size limit; include what the coder needs. (paraphrase; reconciled with OR-07: no artificial cap, no padding) | earliest prompts | in force | `PLAN-REBUILD.md` section 2 |
| OR-09 | MUST | Be honest in every status line: say what is done, what is not, what is unverified. Keep the task list accurate; the owner watches it. (paraphrase) | earliest prompts | in force | `PLAN-REBUILD.md` section 1 |
| OR-10 | PREFER | Terse, direct, honest communication; critical assessment over flattery. | earliest prompts, memory | in force | memory preferences |
| OR-11 | MUST | Send each stage as a zip when it is finished, and the final zip with the final reply. (paraphrase) | earliest prompts | in force | `PLAN-REBUILD.md` sections 1, 5 |

## B. Quality and method
| id | strength | rule | source | status | enforced by |
|---|---|---|---|---|---|
| OR-20 | MUST | Be precise and fact-checked. No invention. Anything unverified is marked `confirm` and listed as an open item. (paraphrase) | earliest prompts | in force | `factcheck_kit.py`; `FACTS-VERIFIED.md` (planned) |
| OR-21 | MUST | Doubt-driven development: "resume with doubt driven development for better quality content" (verbatim). Write each doubt before the claim; give it a test (run it, read a primary source, compile it) or mark the claim `confirm`; log it in `DOUBT-LOG.md`; distilled results go to `FACTS-VERIFIED.md`; a claim never leaves `confirm` without a recorded test; a doubt about code becomes a test; claims from an AI, a friend or my own earlier work are hypotheses until tested. | owner message | in force | `DOUBT-LOG.md`; kit `GROUND-RULES.md` (planned) |
| OR-22 | MUST | Treat the friend's design and build plan as one source among others: "it can be wrong, it can be right, dont take it as the sole source of truth" (verbatim). | owner message | done; reconciled claim by claim | `_rebuild/review/FRIEND-PLAN-REVIEW.md` |
| OR-23 | PREFER | The two deep-research reports on AI "unslopping" are leads, not authority. (paraphrase) | earlier message | in force | `reference-attachments/` |
| OR-24 | MUST | Think critically, weigh alternatives, challenge weak choices instead of following instructions blindly; no fictional debates or roleplay. | the brief (verbatim) | in force | kit `MISSION.md`, `AGENTS.md` (planned) |
| OR-25 | PREFER | Research the work of top developers, papers and companies before deciding. (paraphrase) | earliest prompts | in force | `FACTS-VERIFIED.md` (planned) |
| OR-26 | NEVER | No dates, deadlines, day counts or time pressure inside the kit. A provenance line "read on <date>" for a verified fact is allowed. (paraphrase) | earliest prompts | in force | `factcheck_kit.py` (DATE and PRESSURE warnings) |
| OR-27 | MUST | Write for an AI coding agent: precise, structured, no ambiguity, no dependence on this chat. (paraphrase) | earliest prompts | in force | `PLAN-REBUILD.md` section 2 |
| OR-28 | MUST | Field quality: the app must handle errors, glitches, hangs and device problems, and the owner must be able to keep updating it "like big apps do". (paraphrase) | earlier message | in force | `PLAN-REBUILD.md` section 8; kit `FIELD-QUALITY.md` (planned) |

## C. Product and design
| id | strength | rule | source | status | enforced by |
|---|---|---|---|---|---|
| OR-30 | MUST | The brief, in full, goes into the kit's mission, ground rules, `AGENTS.md` and the master prompt. Its text is in `FoodSafe-Build-Kit/00-READ-FIRST/MISSION.md`. | the brief (verbatim) | in force | `MISSION.md` (done); the other three (planned) |
| OR-31 | MUST | Preserve the mockup's visual identity, but it is a reference, not an untouchable specification: code architecture, navigation and tabs, page hierarchy, button placement, functionality and interactions are open to improvement. | the brief (verbatim) | in force | `MISSION.md`; `02-DESIGN/` |
| OR-32 | NEVER | Production art is never a pasted crop of the mockup. | earliest prompts | in force | `assets/art/ART-README.md` |
| OR-33 | MUST | The app is alive: real data, about 30 recipes with step-by-step cooking, real timers and alarms, every feature real, App Store-ready. Features with no value are removed (Offline Mode toggle, sign-in, export and import, timer pause, use-by/best-before switch). (paraphrase) | earliest prompts | in force | `RECOVERY-STATE.md` section 3 |
| OR-34 | MUST | Use the five fonts the owner chose and show a variety of them: Patrick Hand Regular, Caveat Brush Regular, Kalam Regular, Kalam Light, Kalam Bold. "i would love to see a variety of these in the app, not just relying on only one font" (verbatim). | owner message | in force; roles written | `02-DESIGN/TYPOGRAPHY.md` |
| OR-35 | PREFER | Learn from the owner's test zip and use what is good in it: "i liked the things it generated so much, learn from it, use it if it u can or want" (verbatim). | owner message | done in part (art, fonts-driven UI kit ideas); recipes and code ideas in progress | `_rebuild/review/`, `assets/art/` |
| OR-36 | MUST | The screen background is a flat cream (the owner had the crumpled-paper background reverted). | design package (owner review) | in force | `02-DESIGN/COLOUR.md` rule 2 |
| OR-37 | MUST | Apple Design Award craft: intuitive, distinctive, fun, emotionally engaging, meaningful animation, thoughtful transitions, delightful details; reads as a cohesive indie app by someone with years of product experience. | the brief (verbatim) | in force | `MISSION.md`; motion docs (planned) |
| OR-38 | PREFER | Keep the handoff simple, not over-complicated. (paraphrase) | earlier message | in force | `PLAN-REBUILD.md` section 2b |

## D. The owner's private details
| id | strength | rule | source | status | enforced by |
|---|---|---|---|---|---|
| OR-40 | NEVER | Never write the owner's e-mail address, finances, country, name, studies or any other personal detail into a kit file. The app's support address is the build variable `FS_SUPPORT_EMAIL`. | earliest prompts | in force | `factcheck_kit.py` (EMAIL error); `kit_check.py` (planned) |
| OR-41 | NEVER | No e-mail-shaped string anywhere in the kit except the reserved examples (`example.com`, `example.org`, `example.net`, names ending `.invalid`, `.test`, `.example`) and image names such as `@2x`. One exemption, by exact path: the three OFL licence texts in `assets/fonts/licenses/`, which carry the font authors' addresses verbatim. | derived from OR-40 | in force | `factcheck_kit.py`; `kit_check.py` (planned) |

## E. Facts the owner gave about his setup
| id | strength | fact | status | used by |
|---|---|---|---|---|
| OR-50 | fact | The owner's Mac is a 2015 MacBook Air and cannot run current Xcode, so every build runs on a GitHub Actions macOS runner. | in force | `BUILD-ENVIRONMENT.md` (planned) |
| OR-51 | fact | The agent stack is OpenCode and Antigravity. | in force | `AGENTS.md`, `opencode.json` (planned) |
| OR-52 | open | The owner's iPhone model and iOS version are unknown. They decide whether iOS 26.1 is a safe minimum. Ask in the final reply. | open | `PLAN-REBUILD.md` section 9 |

## F. Owed to the owner
- The final reply corrects an earlier status message that overstated a food-waste study. The study's identity is lost; if it is cited, fetch it again and cite only what it says.
- The final reply lists the structural calls for the owner to veto, the honest risks, and the art that needs regenerating (`PLAN-REBUILD.md` section 9).

## G. Habits of mine, not owner rules
When the harness says the owner has not heard from me, send one short line and continue. Memory writes go only under the project's memory folder. Commits end with the attribution lines the session gives.
