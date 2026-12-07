# Task card T-22: Release pipeline

The first signed build in TestFlight. Every card also obeys `05-PLAN/tasks/README.md`.

| | |
|---|---|
| Layer | `.github/workflows/release.yml`, `tools/release_check.sh`, `ExportOptions.plist` |
| Needs | T-20, T-21, the owner inputs of `OWNER-INPUTS.md` |

## Read

1. `03-ENGINEERING/BUILD-ENVIRONMENT.md`: §3, §4, §6, §7, §8.
2. `OWNER-SETUP-GUIDE.md`.

## Build

1. Finish `release.yml` so that a manual run: runs `release_check.sh`, archives with symbols, signs by the path of BUILD-ENVIRONMENT §6, uploads, keeps the `.dSYM` files as an artifact and writes the build number to the run summary.
2. Try automatic signing with the API key first. Write what happened in BUILD-ENVIRONMENT §6 and §9 and in `DOUBT-LOG.md`. Use the manual path only if the first cannot work.
3. Stop and write to the owner (Routine A) when an owner input is missing; say which, and how to supply it by name, never asking for a value in chat.

## Done when

- A run of `release.yml` ends with a build that App Store Connect lists as processed and available in TestFlight, or with a log that names the exact blocker and the owner step that removes it.
- Nothing secret is in the repository or in a log.

## Do not

- Submit for App Review. That is the owner's act.
- Commit a certificate, profile or key.
