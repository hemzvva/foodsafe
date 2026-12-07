# Task card T-00: Skeleton and CI

The empty but complete shape of the project: the package with its layers, the generated Xcode project, the app target, the workflows and the two scripts that guard the code. After this card, every later card adds files to a project that builds and tests on the runner. Every card also obeys `05-PLAN/tasks/README.md`.

| | |
|---|---|
| Layer | repository root, `Packages/FoodSafeKit/`, `App/`, `.github/workflows/`, `tools/` |
| Needs | nothing |
| Creates | `Packages/FoodSafeKit/Package.swift`, `project.yml`, `App/`, `.github/workflows/ci.yml`, `.github/workflows/release.yml`, `tools/check_banned_api.sh`, `tools/release_check.sh`, `README.md` |

## Read

1. `03-ENGINEERING/ARCHITECTURE.md`: §1, §2, §7.
2. `03-ENGINEERING/BUILD-ENVIRONMENT.md`: all.
3. `03-ENGINEERING/CODING-STANDARDS.md`: all.
4. `03-ENGINEERING/TESTING.md`: §1 and §5.
5. `00-READ-FIRST/MISSION.md`.

## Build, in this order

1. `Packages/FoodSafeKit/Package.swift` with the five library targets and four test targets of ARCHITECTURE §2, the Swift 6 language mode for every target, only the dependencies of ARCHITECTURE §1 and the platforms of ARCHITECTURE §2. Each test target holds one smoke test that passes.
2. The folders of ARCHITECTURE §2 inside each target, each with one file that the target needs to compile.
3. `project.yml`: the app target `FoodSafe` (iPhone only, portrait only, minimum system 26.1, light only), `FoodSafeAppTests`, `FoodSafeUITests`, the package reference, the resources by reference (`04-CONTENT/content.json`, `assets/art`, `assets/fonts`), the fonts registered for the app, the Info.plist values of BUILD-ENVIRONMENT §5 and §7 (with `NSAlarmKitUsageDescription` set to `FoodSafe sets an alarm when a cooking timer you start reaches zero, so that it can ring when the app is closed.`), the build settings for zero warnings, and a scheme that runs every test target. No entitlements file. No iCloud.
4. `App/Sources/FoodSafeApp.swift`: an app that opens one window with a plain text line. This is scaffolding; nothing is released from this stage.
5. `tools/check_banned_api.sh` with every row of CODING-STANDARDS §2, and a test script `tools/check_banned_api_selftest.sh` that feeds one file with each pattern and checks that each is found, and that a clean file passes.
6. `tools/release_check.sh` with the seven checks of BUILD-ENVIRONMENT §7. Run it once against an empty-variable build and see it fail on the first check.
7. `.github/workflows/ci.yml` and `release.yml` as BUILD-ENVIRONMENT §4 describes. The first step of each macOS job prints the Xcode, runtime and Swift versions.
8. Copy `03-ENGINEERING/fixtures/*.json` into the resources of `FoodSafeCoreTests` as byte-identical files, by a project resource rule and not by hand, so that a fixture change in the kit reaches the tests.
9. Replace every `confirm` of BUILD-ENVIRONMENT §9 and ARCHITECTURE §9 that this run settles with the real value, and write each settled doubt in `DOUBT-LOG.md`.
10. `README.md` at the root: three lines on what the repository is, where to start (`00-READ-FIRST/MISSION.md`) and how the checks run.

## Done when

- `ci.yml` is green: `checks`, `build-test` and `ui-tests` (the UI job may run no test yet and must still pass).
- The build has zero warnings with warnings as errors.
- The generated project builds from a clean checkout, and nothing generated is tracked by git.
- `bash tools/check_banned_api_selftest.sh` passes.
- The Release build holds the three Info.plist keys, the alarm key and no other usage-description key when the variables are set, and `release_check.sh` fails when one variable is empty.

## Do not

- Commit an `.xcodeproj`, a signing file or a key.
- Add a dependency that is not Apple's SDK.
- Write any rule, screen or storage code.
