# FoodSafe

The repository of FoodSafe, a free iPhone app that answers one question: what can I cook with what I have, and what should I use up first? The kit is in the numbered folders; the code is `Packages/FoodSafeKit` (the four layers) and `App` (the app target).

Start with `00-READ-FIRST/MISSION.md`, then `05-PLAN/PLAN.md` for the order of the work.

The checks run with `python3 -I tools/kit_check.py` and `bash tools/check_banned_api.sh`; the app is generated with `xcodegen generate` and built and tested with the commands of `03-ENGINEERING/BUILD-ENVIRONMENT.md` §3 on a macOS runner. `.github/workflows/ci.yml` runs all of them.
