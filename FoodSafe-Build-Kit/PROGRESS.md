# Kit build log

How the FoodSafe Build Kit is being rebuilt, stage by stage. Format: stage | result | evidence | gaps | questions.
Results are `done`, `done-with-gaps` or `not started`. No dates.

| stage | result | evidence | gaps | questions |
|---|---|---|---|---|
| S0 intake | done | `tools/replica-texts.json` built from the measured text runs (163 allowed strings, 13 screens, 231 text runs); 4 corrections checked by eye against the rectified screens; `tools/factcheck_kit.py --self-test` OK | 6 mockup strings are illegible at source size (amounts on Inventory, two counts on Meal Suggestions); the old "UI Replica Spec" page was an empty outline, so nothing was taken from it | none |
| S1 core rules and proof | done-with-gaps | `tools/rules_reference.py` (27 rule numbers of which 24 are written and 3 unassigned, 652 vectors, 1311 hand-checked cases, `--check` finds the fixtures and every generated block equal to a fresh run); BUSINESS-RULES, CORE-API, TESTING, COOKING-TIMERS-AND-ALARMS and FIELD-QUALITY written; task cards T-09, T-10, T-10b and T-10c; three mutation runs of about 1500 small mistakes each, the 141 that no vector notices read one by one (4 real gaps, closed by a hand test); every one of the 16 policy constants fails at least one vector when changed; 20,000 random alarm-plan scenarios settle in one pass; four orders of scale, divide and swap tried in 38-digit decimals | Swift rounding of ties and 38-digit results, the late alarms of AlarmKit and the Apple names listed in CORE-API §7, TESTING §9 and FIELD-QUALITY §11 are `confirm` until a device or a build shows them; B-09 has no tie-break on the soonest-expiring rescued ingredient; the screen, data and action ids that these documents cite are defined by stages S2 to S4 | the iPhone model and iOS version of the owner decide whether the minimum system stays 26.1 |
| S2 product docs | not started | | | |
| S3 plan and agent files | not started | | | |
| S4 engineering and design docs | not started | | | |
| S5 store pack and owner guide | not started | | | |
| S6 prompts, checks, final zip | not started | | | |
