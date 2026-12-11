# FoodSafe Handover

Internal engineering handover only; keep this file out of every shipped app bundle.

## Instruction and scope

The user's latest project instruction was to stop working on the project and write handover notes for another instance. This file is the only project change made for that request. Do not continue implementation, run builds, upload, or reorganize anything unless the user explicitly re-authorizes it. Keep all changes uncommitted.

## Product decisions and guardrails

- Preserve the warm-paper, hand-lettered look and bundled illustrations. Keep the app offline; do not add photography or third-party dependencies.
- Keep Home, Inventory and Recipes as the three tabs. Settings stays behind the Home gear; add actions stay separate from the tab bar.
- The user chose closing spec gaps and adding derived sections, splitting work into per-surface files and regenerating the project, and keeping local notifications for cooking timers. Do not switch timers to AlarmKit.
- Sounds are off by default and persisted. Use ambient audio behavior so the silent switch is respected. There are no bundled sound files; current playback synthesizes small WAV data in memory, with bundled CAF lookup as a fallback.
- Motion should be useful and restrained, respect Reduce Motion, and be scoped to visible surfaces. Home tilt and the Settings level tool were in scope.
- Do not commit, push, create branches or open pull requests unless explicitly asked. A prior request to upload everything to GitHub remains pending; do not act on it while the stop instruction is in force.
- The user also asked to organize the work and rename folders. The intended names/layout were never clarified. Do not rename repository roots or restructure them without asking.

## Repositories and current working tree

The project contains two separate repositories; the top-level project folder is not a repository.

### `FoodSafe App/`

- Branch `main`; last status check showed it up to date with `origin/main`. Remote: `https://github.com/hemzvva/foodsafe-app.git`. Last known base commit: `211ce6c` (`Initial FoodSafe app`).
- Modified: `.gitignore`, `App/AppTests/AppBundleTests.swift`, `App/Sources/CookingAndDetailScreens.swift`, `App/Sources/FirstRunScreens.swift`, `App/Sources/FoodSafeApp.swift`, `App/Sources/FoodSafeArt.swift`, `App/Sources/FoodSafeModel.swift`, `App/Sources/HomeSupplementScreens.swift`, `App/UITests/FoodSafeUITests.swift`, `README.md`, and `project.yml`.
- Untracked: `App/Info.plist`, `App/Sources/Shared/`, and `FoodSafe.xcodeproj/`.
- The Run-button fix adds XcodeGen configuration, `App/Info.plist`, and a checked-in Xcode project. Preserve this work. `project.yml` includes `App/Sources`. Do not hand-edit `FoodSafe.xcodeproj/project.pbxproj`; regenerate with XcodeGen when authorized and available.
- Shared UI declarations such as `FloatingAddButton`, `NotebookSearchField`, and `paperCard` are at the end of `App/Sources/FoodSafeApp.swift`. A separate `FoodSafeComponents.swift` was deleted after the generated project failed to include it.

### `foodsafe/`

- Branch `main`; last status check showed it up to date with `origin/main`. Remote: `https://github.com/hemzvva/foodsafe`. Last known base commit: `dd621fe`.
- Modified: `02-DESIGN/MOTION-AND-HAPTICS.md`.
- Untracked: `HANDOVER.md` (this file).
- The signed-in GitHub account was identified as `@hemzvva`; no organizations were listed. “Your own GitHub repo” cannot mean an assistant-owned account. Both repos already have remotes under the user's account. No commits, pushes, branches, PRs, or folder renames have occurred.

## Work already done

- Fixed the FreeMilk Run setup by adding an XcodeGen project configuration, `App/Info.plist`, and `FoodSafe.xcodeproj/`.
- Redesigned Home, Inventory, Recipes, recipe detail, add-item picker/form, Settings, item editing and cooking screens. Recipe artwork has an ingredient-category fallback. Cooking uses a single-step flow with progress and a pinned footer; the final-step action opens the finish confirmation. Starter selection respects Reduce Motion.
- Added UI tests for tabs/tier filters, Settings navigation, add-picker form navigation and cooking completion.
- Added shared motion utilities and modifiers: animation tokens, press feedback, scroll entry, breathing art, tilt shift and rolling count. Breathing is gated by visibility, scene phase and Reduce Motion. Home tilt uses the motion reader; the level screen has accessibility readout, centered haptics, edge feedback and pure level/edge helpers.
- Added a persisted sound preference at `Application Support/FoodSafe/sound-preference.json`; sound playback uses the ambient audio category. `TimerCompletionTracker` exists but is not connected to `CookingScreen` yet. No sound assets exist.
- Added/updated derived surfaces including This Month, Undo and Use First. `FoodSafeModel.remove(_:kind:)` now returns `Bool`.
- Updated `foodsafe/02-DESIGN/MOTION-AND-HAPTICS.md` with M-17–M-24, H-06–H-09 and the sound policy, but it should be reconciled with the actual synthesized-sound behavior and implemented motion surfaces.

## Known incomplete work if the user authorizes resuming

1. Finish Add Picker behavior: wire added-state sets to `AddItemDetails` save callbacks; after save, return to the still-open picker, show the pencil tick/“Added” state and update the owned line, while keeping rows tappable for repeat adds. Picker search/category/custom-name logic and `.scrollEntry()` are present, but the added-row state is not yet wired. Add a UI test.
2. Finish sound wiring: remove the tick played when sound is enabled; only play sounds after successful add/edit/remove/cook actions. Item-detail Used up, Thrown away and Delete actions, plus Inventory removal, still lack removal sound. Connect `TimerCompletionTracker` to timer expiry while active and add timer haptics. Add focused tests for timer tracking and generated sound data.
3. Finish the M-19 idle-cooking gap: remove breathing from cooking hero art and implement the intended idle timer-ring behavior. Keep animation limited to relevant idle/empty surfaces.
4. Reconcile `02-DESIGN/MOTION-AND-HAPTICS.md` and this handover against the current source once authorized.
5. When a build path is available, regenerate the project with XcodeGen, verify source inclusion, then run package/app checks and visual QA. The current changes have not been verified by a build.

## Verification history and blockers

- Before the latest motion/sound work, the simulator app build, `xcodebuild build-for-testing`, Swift package tests, fixture oracle, content validation and banned-API checks passed. UI tests compiled but were not run because the remote Mac had no simulators. No post-redesign or post-motion screenshots/visual QA exist.
- A later build-machine command (`xcodegen generate && xcodebuild -list -json`) failed with `Could not establish connection to build machine`; previous attempts also returned HTTP 404. No build or tests ran after the latest motion/sound changes, so current code correctness is unverified. Do not retry build-machine calls in the stopped conversation.
- Swift package tests previously needed ignored fixtures copied from `foodsafe/03-ENGINEERING/fixtures/*.json` to `FoodSafe App/Packages/FoodSafeKit/Tests/FoodSafeCoreTests/Fixtures/`. An earlier run failed when that directory was absent; avoid committing generated fixture copies unless intended.
