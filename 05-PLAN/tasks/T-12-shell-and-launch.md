# Task card T-12: App shell, launch and first run

The composition root, the launch route, the three-tab shell with its navigation, the data-problem screen and the two first-run screens. Every card also obeys `05-PLAN/tasks/README.md`.

| | |
|---|---|
| Layer | `App/Sources/`, `FoodSafeFeatures/Shell/`, `Welcome/`, `Starter/`, `Problems/` (S-18 only; S-19 is T-17) |
| Needs | T-01, T-02, T-11 |
| Surfaces | S-01, S-14, S-18, navigation N-01 to N-10 |

## Read

1. `03-ENGINEERING/ARCHITECTURE.md`: §3, §5, §6, §7.
2. `01-PRODUCT/SURFACE-SPECS.md`: §1, §2, and S-01, S-14, S-18.
3. `01-PRODUCT/BUSINESS-RULES.md`: B-20, B-17 (the permission step of S-14).
4. `01-PRODUCT/DECISIONS.md`: D-01-1, D-14-1, D-14-2, D-18-1, D-X-77, D-X-78, D-X-79.
5. `03-ENGINEERING/FIELD-QUALITY.md` §4 (the launch events).

## Build, in this order

1. `CompositionRoot`: the real services, and under `#if DEBUG` the fakes and the launch arguments of ARCHITECTURE §7 (`-FoodSafeUITest`, `-FoodSafeKitchen <name>`), where the kitchen names are K1 to K8 of `03-ENGINEERING/fixtures/kitchens.json` and `empty`.
2. The content loader (bytes of `04-CONTENT/content.json` from the bundle into `ContentBundle.decode`) and the launch sequence of ARCHITECTURE §5, with the events it names.
3. `LaunchRouter` by N-08, and the scene-active work of ARCHITECTURE §5 step 6.
4. `RootTabs`, one navigation stack per tab with the typed `Route` enum, `AppRouter` for the cross-tab moves of N-05, N-07 and N-09, and the tab roots as plain titled containers until T-13, T-14 and T-15 fill them.
5. S-18 in both variants, with its retry.
6. S-01 and S-14 with the starter list from Core (B-20) written through `applyStarter`, the reminder permission step and E-09.
7. The copy and identifiers of these surfaces.

## Done when

- Every `A-NN-k` of S-01, S-14 and S-18 passes through the models with fakes and a fixed clock.
- The router tests cover every case of N-08 and N-09.
- The UI test walks first launch, the welcome, the starter picker with 21 starters chosen, to Home on the tab shell, and runs the accessibility audit on each screen.
- Zero warnings.

## Do not

- Build Home, Inventory or Recipes content here.
- Show anything that is not in the surface specs.
- Ask a permission at launch (R-00-10).
