# Owner inputs

What only the owner can supply. Names only: a value is never written in this repository. Repository variables and secrets are set in the repository's settings on GitHub (Settings, then Secrets and variables, then Actions). The agent writes the step-by-step guide for each in `OWNER-SETUP-GUIDE.md` (card T-21) and never asks for a value in chat.

## Repository variables

| Name | What it is | Used by |
|---|---|---|
| `APPLE_TEAM_ID` | the team id of the Apple developer account | signing |
| `BUNDLE_ID` | the app's bundle identifier | the build |
| `FS_SUPPORT_EMAIL` | the address that S-19 sends reports to | the app (Info.plist key `FSSupportEmail`) |
| `FS_PRIVACY_URL` | the address of the privacy policy page | About page (`FSPrivacyURL`) |
| `FS_SUPPORT_URL` | the address of the support page | About page (`FSSupportURL`) |
| `BUILD_NUMBER_OFFSET` | a number added to the run number so build numbers never repeat | the build |

## Secrets

| Name | What it is | Used by |
|---|---|---|
| `ASC_KEY_ID` | the id of an App Store Connect API key | signing and upload |
| `ASC_ISSUER_ID` | the issuer id of the same key | signing and upload |
| `ASC_PRIVATE_KEY` | the contents of the key file | signing and upload |

Only for the manual signing path of `03-ENGINEERING/BUILD-ENVIRONMENT.md` §6: `DIST_CERT_P12_BASE64`, `DIST_CERT_PASSWORD`, `DIST_PROFILE_BASE64`.

## Decisions and facts the owner supplies

| What | Why |
|---|---|
| The iPhone model and its iOS version | decides whether the minimum system stays 26.1 (`05-PLAN/QUESTIONS.md`); supplied: iPhone 16e, iOS 27.2.1 (Q-07) |
| A paid Apple developer account | needed for TestFlight and the App Store; deferred by the owner, so the app is finished and proven unsigned first |
| The owner's reading of the terms of the image tool that made the art | `assets/art/ART-README.md` §2 |
| A privacy policy page and a support page, at addresses the owner controls | the store listing and the About page |
| The owner's eyes on the first screenshots | `05-PLAN/PLAN.md` |
