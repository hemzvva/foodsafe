# DOUBT-LOG: doubt-driven development for the FoodSafe Build Kit

## Protocol (owner instruction, in force)
1. Write the doubt before the claim: "I doubt that X, because Y".
2. Give it a test: run it, read a primary source, compile it, measure it. If no test is possible here, the claim stays `confirm` and says which test would close it.
3. Record the result below: `held` (the claim survived), `changed` (the test overturned it, the kit follows the test), `open` (carried as `confirm`), `rejected`.
4. A claim never leaves `confirm` without a recorded test. A claim from an AI, from the owner's other platform, from a friend, or from my own earlier work is a hypothesis until tested.
5. A doubt about code becomes a test in the kit (a vector, a unit test, a validator rule), not a sentence.
6. Distilled facts (with source and read-date) go to `FoodSafe-Build-Kit/03-ENGINEERING/FACTS-VERIFIED.md`; this log keeps the trail.

Provenance dates are "read on" dates only.

## Log
Columns: id, doubt, test, result, decision, status.

### Fonts and type
| id | doubt | test | result | decision | status |
|---|---|---|---|---|---|
| D-001 | the five fonts may not be embeddable in a free app | read the three OFL 1.1 texts in full; read `fsType` of each file | OFL 1.1; `fsType` 0 (installable); conditions: not sold by itself, copyright notice and licence travel with each copy, no Reserved Font Name declared, fonts shipped unmodified | ship unmodified; in-app Licences screen shows the three licences | held |
| D-002 | PostScript names in the test app may not match the files | read the `name` table | `PatrickHand-Regular`, `CaveatBrush-Regular`, `Kalam-Light`, `Kalam-Regular`, `Kalam-Bold` | unit test: `UIFont(name:size:)` is non-nil for all five; `UIAppFonts` registration works after the first build | held; device test `confirm` |
| D-003 | the fonts may lack characters the mockup copy uses (arrow, check, star, warning, thin space) | read the `cmap` of each file | missing in all five: U+2192, U+2713, U+2605, warning sign, thin space; present: middle dot, en dash, ellipsis, degree, one half (318 code points safe, listed in `fonts-manifest.json`) | drawn glyph icons for arrow, check, star; `validate_content.py` rejects UI strings with a character outside the safe set | changed |
| D-004 | digits in the five fonts may be proportional, so a countdown would jitter | measured the advance of digits 0 to 9 per font | Caveat Brush 348..470, Patrick Hand 363..495, Kalam 302..608 units | timers render each digit in a fixed cell (Caveat Brush 0.48 em, colon about 0.21 em) | changed |
| D-005 | Kalam's line box may break layouts built for the other fonts | read ascent, descent, line gap | line box: Kalam 1.594 em, Patrick Hand 1.354, Caveat Brush 1.260 | multi-line Kalam uses `.lineHeight(.multiple(factor: 1.25))` (D-035); align mixed rows on the first baseline; check on device | changed; device check `confirm` |
| D-006 | one point size per role may look uneven across three faces | measured x-height of each file | Patrick Hand 18 is about Kalam 16 is about Caveat Brush 20 within 3% | sizes in `TYPOGRAPHY.md` are x-height matched | held |
| D-007 | Kalam digits may be read as letters | rendered `1 I l |` in Kalam | the four are indistinguishable | digits, amounts, dates, counts and timers never in Kalam; Caveat Brush 20 or Patrick Hand | changed |
| D-008 | the test app's palette may fail contrast | WCAG matrix (`_rebuild/tools/contrast_matrix.py`) | its coral on card 4.25, amber 4.04, inkSoft on cardSunk 4.29: below 4.5 | accessible text tokens replace them | changed |
| D-009 | colour tokens of the mockup vary by source | median colour of all pixels of the 13 rectified screens | paper `#F6EAD7` (49% of pixels), card `#FAF1DE`, cardSunk `#EDE4D3`, green button fill about `#477459` | tokens follow the measurement; the earlier `#F7EEDC` and the test app's `#F3ECDC` are not used | changed |
| D-010 | the friend's text tokens may not pass on every surface they sit on | full matrix on measured surfaces | pass on paper, card, cardSunk and own wash; some other pairs fail (amberText on greenWash 4.43; blueText and greenDeep on `#CADBDA` 4.32 and 4.45) | allowed-pairs table and a unit test over the pairs; lighter blueWash `#DAE9EC` | changed |
| D-011 | the friend's title tilts may differ from the mockup | compared with the measured rotation of each title | differ by 0.05 to 0.45 degree | measured values stay | held |

### Art
| id | doubt | test | result | decision | status |
|---|---|---|---|---|---|
| D-012 | the zip's image count and mapping may be wrong | counted files, viewed each, matched to the catalog | 93 images: 22 dishes, 58 ingredient cutouts (57 catalog ids + jar), 6 categories, 6 spots, 1 paper; every catalog id has art; the friend's 92 and 56 are wrong | stable ids and `art-manifest.json` | held |
| D-013 | cutouts may be drawn too small or too large | measured the fill ratio | honey, spinach and rice were drawn too small | re-fitted in `import_art.py` | changed |
| D-014 | cutouts may look wrong on coloured surfaces | rendered them on card and on a green tile | white subjects (milk, mozzarella, tofu, jar, feta, butter) have their interior keyed out and become outline-only; on a tinted tile the interior takes the tile colour | cutouts only on cream surfaces or a card-coloured disc; the six get regeneration prompts | changed |
| D-015 | display sizes may exceed the art | read pixel sizes | dishes 960 x 717 (320 pt at 3x); cutouts 360 px (120 pt at 3x) | dishes at most about 320 pt wide, a 393 pt hero accepts about 1.2x upscale; cutouts at most 120 pt | held; hero look `confirm` |
| D-016 | art may show ingredients the recipe lacks | compared art with recipe lists | extra shown items (cucumber, scallion, parmesan, thyme) | S2: add them as optional garnish or regenerate | open |
| D-017 | the paper texture may bring back the creased look the owner rejected | luma std of tile 3.6 vs 4.1 for paper pixels of the mockup; wrap seam 4.0 vs 2.5 | subtle and not creased, with a faint tiling seam | flat cream by default; texture only after a side-by-side and at most 0.35 opacity | held |
| D-018 | the art may be unusable commercially | read what the zip says about its source | made on the owner's other platform; platform terms and AI-art copyright not read | `confirm` before store submission; owner action | open |
| D-019 | cilantro and parsley, and the two apples, may be the same picture | viewed | near-identical pairs | owner looks at them | open |

### Test app and the friend's plan
| id | doubt | test | result | decision | status |
|---|---|---|---|---|---|
| D-020 | the friend's colours may be independent confirmation | searched the repo for each token | its base tokens are verbatim from our `FoodSafe-Project/design.md`; only the darkened text colours are new | not independent evidence | held |
| D-021 | the zip's recipes may contain wrong tokens or ids | parsed 22 recipes, the catalog, the 14 swap groups | 0 errors; soy sauce is core in all three stir-fries and fried rice | the friend's soy sauce example is wrong for the zip | held |
| D-022 | global swap groups may be unsafe | read `quick_protein`, `legumes` | chicken, shrimp, tofu and chickpeas swap 1:1 whatever the step says | per-line swap lists with cook-class check in the validator | changed |
| D-023 | step text may lack safe-doneness cues | read all 22 recipes | none gives an internal temperature; fried rice has no cooling limit | content spec: safe-doneness line per step that cooks raw meat, poultry, fish or eggs; rice cooling rule | changed |
| D-024 | the friend's rounding may be better than the oracle's | worst relative error over 0.05 to 1000 g | friend 20% at 12.5 g, shows 0 g under 0.5 g; oracle 4.8% at 10.5 g | oracle B-05 stays | held |
| D-025 | the friend's tier rule may match the mockup better | read the mockup strings and the oracle | the mockup shows `Missing: soy sauce (optional)` under Almost Ready; the friend labels cookable dishes "almost" | D-X-69 stays; optional lines show as a status line; owner veto item | held |
| D-026 | expiry windows may disagree with the mockup copy | read the strings | `within 24h` on Home and `within 24-48 hours` on Expiration Priority; oracle: card <= 1 day, alert <= 2, badge <= 3 | oracle stays; friend's "0 to 3 days" rejected | held |
| D-027 | the friend's contrast figures may be wrong | recomputed | all within 0.1 | adopted | held |

### Platform
| id | doubt | test | result | decision | status |
|---|---|---|---|---|---|
| D-028 | iOS 26.1 may cut off too many phones | Apple App Store usage page, measured 7 Jun 2026 | 79% of all devices and 86% of devices from the last four years on iOS 26 | keep 26.1 (one timer path); owner veto item; the owner's phone model decides it | open |
| D-029 | AlarmKit may not do what the kit needs | Apple's AlarmKit sample page | iOS 26.0+; overrides Focus and silent mode; `NSAlarmKitUsageDescription` required or no alarm can be scheduled; authorisation requested explicitly or on the first schedule; a widget extension is expected when a countdown presentation is used | kit uses fixed-date, alert-only alarms; no widget extension planned | held; device test `confirm` |
| D-030 | AlarmKit may be unreliable | Apple Developer Forums thread 825427 (May and June 2026) | alarms 20 s to 4+ min late on locked iOS 26.x devices, up to 26.5; no Apple reply on the page | in-app countdown always shown; honest limits note; thermometer decides doneness; reproduce on a device | open |
| D-031 | the CI runner may not build or test an iOS 26.1 target | read the runner image list (macos-26, image 20261123) | Xcode 26.6 default, 26.0.1 to 26.5 installed; simulators iOS 26.2, 26.4, 26.5 (no 26.0, 26.1); Xcode 27 announced as public preview | build with Xcode 26.6, deployment target 26.1, test on the 26.5 simulator; pin the Xcode path | held |
| D-032 | safe temperatures in the content must be right | read foodsafety.gov chart | poultry 165 F (74 C); ground beef, pork, sausage 160 F (71 C); steaks, roasts, chops 145 F (63 C) + 3 min rest; fish 145 F (63 C) or opaque and flaking; shrimp, lobster, crab, scallops opaque and pearly white; egg dishes 160 F (71 C); leftovers and casseroles 165 F (74 C) | used verbatim in the recipe content spec | held |
| D-033 | rice cooling advice must be right | read Food Standards Scotland (cooked rice) | cool as fast as possible, ideally within 1 hour; refrigerate; eat within 24 hours; reheat until steaming hot; reheat once | used in fried rice and any rice step | held |
| D-034 | shelf-life numbers of the test catalog may be wrong | not yet tested; try the USDA FoodKeeper data first | none yet | every number carries a source or `confirm` | open |

### Typography and colour, second pass
| id | doubt | test | result | decision | status |
|---|---|---|---|---|---|
| D-035 | Kalam's tall line box may need negative `lineSpacing` | read Apple's `View.lineHeight(_:)` page and a worked article (nilcoalescing.com), read on 2026-11-28 | `lineHeight(_:)` exists from iOS 26.0 and takes `AttributedString.LineHeight?`; `.multiple(factor:)` is a constant height as a multiple of the point size and scales with Dynamic Type; neither source says whether a single line is trimmed; negative `lineSpacing` was not tested | multi-line Kalam sets `.lineHeight(.multiple(factor: 1.25))` (TY-09) | held for multi-line; single line `confirm` on a device |
| D-036 | custom fonts may load, scale and follow Bold Text by themselves | read Apple's "Applying custom fonts to text" and "Accessible appearance", read on 2026-11-28 | the name must be the PostScript name; `UIAppFonts` entries are bundle-relative paths; a wrong name silently falls back to the system font; `Font.custom` scales relative to `body` unless `relativeTo` is given; SwiftUI does not synthesise bold or italic; `legibilityWeight` is "the font weight to apply to text" and the page does not say custom fonts follow it | `FontRegistrationTests` (TY-12); explicit Bold Text mapping (TY-10); no `.bold()` on these fonts (TY-02) | changed; device check `confirm` |
| D-037 | the mockup's button green may give its label enough contrast | computed WCAG ratios for every text token on every surface (`_rebuild/tools/colour_calc.py`) | `#527B5E` with `#FBF4E5` gives 4.40, under 4.5; `#47705A` gives 5.14; 41 text and surface pairs reach 4.5; `amberText` on `greenWash` (4.49) and on `coralWash` (4.41) do not | `green #47705A`; pairs live in component variants; the two failing pairs are banned (`tokens.json`, `COLOUR.md`) | changed |
| D-038 | one title face (Caveat Brush) may suit every screen title | rendered the Inventory screen with Caveat Brush 34, Kalam Regular 28 and Kalam Bold 26 to 30 beside the mockup (`_rebuild/evidence/typeab/`) | Caveat Brush is heavy and narrow at title size; Kalam Regular is thin; Kalam Bold matches the mockup's title weight; Patrick Hand is the closest to the mockup's upright body lettering | roles in `TYPOGRAPHY.md` section 3 | changed; a judgement on renders, device `confirm` |
| D-039 | amounts may look best in Caveat Brush inside cards | rendered amounts in Caveat Brush 20 and in Patrick Hand 16 | Caveat Brush amounts were heavier than the item names and jarring inside a metadata line | amounts in metadata lines use the metadata face in `ink`; Caveat Brush only for large amounts | changed |
| D-040 | the kit may hold e-mail-shaped strings outside the licence texts | scanned the kit | the fonts manifest repeated font authors' addresses (copyright lines); `factcheck_kit.py` wrote two test addresses out | manifest regenerated without them (`copyright_email_omitted`); test addresses built from parts; the three licence texts are exempt by exact path | changed |

## Tests that exist as scripts
`_rebuild/tools/contrast_matrix.py`, `colour_calc.py`, `art_pale_check.py`, `ddd_fonts_art_checks.py`, `font_probe.py`, `import_art.py`, `make_fonts_manifest.py`. The kit's own tools (`rules_reference.py`, `factcheck_kit.py`, `validate_content.py`, `kit_check.py`) carry the doubts that must keep passing.
