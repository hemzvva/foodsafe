# Task card T-21: Store pack and owner guides

Everything the store and the owner need besides the app. The agent writes these from the facts of the kit and from Apple's pages, and marks what it could not read as `confirm`. Every card also obeys `05-PLAN/tasks/README.md`.

| | |
|---|---|
| Layer | `04-APP-STORE/`, `App/Resources/PrivacyInfo.xcprivacy`, root guides |
| Needs | T-17 |
| Creates | `04-APP-STORE/`, `OWNER-SETUP-GUIDE.md`, `OWNER-FIELD-GUIDE.md`, `App/Resources/PrivacyInfo.xcprivacy` |

## Read

1. `00-READ-FIRST/MISSION.md`, `OWNER-INPUTS.md`.
2. `03-ENGINEERING/FIELD-QUALITY.md`: §7, §9, §10, §12.
3. `03-ENGINEERING/BUILD-ENVIRONMENT.md`: all.
4. `01-PRODUCT/DECISIONS.md`: D-X-93, D-X-95.
5. `assets/art/ART-README.md`: §2.
6. Apple's current pages on App Privacy details, privacy manifests and required-reason APIs, App Review Guidelines (5.1.1 and 1.5 in particular), and TestFlight. Read them; do not answer from memory.

## Build

1. `PrivacyInfo.xcprivacy` from the APIs the code really uses (search the code for the categories of required-reason APIs; the disk-space reason code that FIELD-QUALITY §12 carries over; no tracking). It matches the App Privacy answers.
2. `04-APP-STORE/`: the App Privacy answers (two sets if the mailed report changes them: with and without a person sending a report), a privacy policy text that says what the app does (no network, no account, nothing leaves the phone unless the person sends a report by mail), a store listing draft (name, subtitle, promotional text, description, keywords, category, age rating answers, review notes that explain the alarm permission and the no-account design), the support and privacy page sources as plain pages the owner can host, a release checklist, and a short note on how the silent switch affects the alarm. The support page says that timers need the alarm permission and cannot ring for an app that is hidden or locked behind a passcode or Face ID (`03-ENGINEERING/COOKING-TIMERS-AND-ALARMS.md` §3.1, §7.2), and that the countdown in the app is always exact.
3. `OWNER-SETUP-GUIDE.md`: plain numbered steps for the owner to create the Apple developer account, the app record, the App Store Connect API key, the repository variables and secrets of `OWNER-INPUTS.md`, the first TestFlight build and how to invite a tester, written for someone who does not know GitHub, with no dates, no country or card wording, and a section on what the app cannot promise (alarms, crash data, the mailed report).
4. `OWNER-FIELD-GUIDE.md`: how the owner runs the loop of FIELD-QUALITY §6 from reading a mailed report to asking the agent for a fix and shipping it, in plain steps.
5. The review of the current USDA FoodKeeper file against the shelf-life numbers of `04-CONTENT/content.json` that RECIPE-CONTENT-SPEC §4 marks `confirm`: replace each number that the file gives, with its source, and keep `confirm` where it gives none.
6. Run `python3 -I tools/kit_check.py`.

## Done when

- Every statement about Apple's rules cites the page and the read, and none is from memory.
- The App Privacy answers, the privacy manifest and the policy text agree with each other and with the code.
- `release_check.sh` item 3 passes.
- The owner can follow the guides without asking what a word means; every term is explained the first time.

## Do not

- Write a date, a day count or a price.
- Put a value of an owner input in a file.
- Say the app keeps food safe (SURFACE-SPECS §0).
