
## S-13 Settings

**Purpose.** The few things the person can set or look up: the daily reminder, a way to report a problem, and facts about the app. The mockup's Settings has four rows, and three of them have no value in this app (D-X-81); what stays is the About row, and two rows of our own take the place of the others. **Reached from** the gear of S-02 (N-02). **Leads to** S-19 and the About page, both pushed on top of it.

| Element | Where from | Content and behaviour |
|---|---|---|
| `title` | [SHOWN: 13:page-title] | «Settings». |
| `reminder` | [DECISION D-13-1] | A row with the same look as the mockup's rows and the toggle drawn as the mockup draws its toggle: the title `Daily reminder`, the line `Each evening at {time}: what to use first.` (`{time}` is the stored time, written in the system's time format) and the switch. Same behaviour as in S-14 (R-14-4). |
| `reminder-time` | [DECISION D-13-1] | The row `Reminder time` with a compact time control. Shown only while the switch is on. |
| `reminder-note` | [NECESSARY: the system can refuse the permission, and the person must be told why the reminder will not ring] | E-09 under the row, with its button `Open Settings`. |
| `report` | [DECISION D-13-1] | A row with the title `Report a problem` and the line `Tell the developer what went wrong.` It pushes S-19. |
| `about` | [SHOWN: 13:about-row, 13:about-icon, 13:about-title, 13:about-sub, 13:about-subtitle] [DERIVED: the version text is read from the build and not typed, so that it stays right at every release] | The title «About» and the line `Version {x}`, where `{x}` is the short version of the build (R-13-6); the mockup's case is «Version 1.0.0». It pushes the About page. |
| `storage-zones` | [REMOVED D-X-81] | The mockup's row «Storage Zones» with «Pantry, Fridge, Freezer» (13:storage-zones-row, 13:storage-title, 13:storage-sub) is not built: the three zones are fixed and there is nothing to set. |
| `units` | [REMOVED D-X-81] | The mockup's row «Units» with «Grams, milliliters, pieces» (13:units-row, 13:units-title, 13:units-sub) is not built: the units are fixed by the rules (B-05) and nothing converts. |
| `offline` | [REMOVED D-X-81] | The mockup's row «Offline Mode» with «Works without internet» and its toggle (13:offline-row, 13:offline-toggle, 13:offline-title, 13:offline-sub) is not built: the app never needs a network, so the toggle would be a switch that changes nothing. |
| `tabs` | [SHOWN: 13:bottom-navigation, 13:tab-home, 13:tab-inventory, 13:tab-recipes] | The tab bar, shown (N-06), with Home as the selected tab. |
| `tab-more` | [REMOVED D-X-77] | The mockup's fourth tab «More» is not built (D-X-77). |
| `error` | [NECESSARY: a write can fail and the person must see where] | E-06, under the row whose control was used. |

**Rules.**

- R-13-1 The rows are, top to bottom: `reminder` (and `reminder-time` while the switch is on, and `reminder-note` when it applies), `report`, `about`. No other row exists.
- R-13-2 Turning `reminder` on asks for the permission for notifications when it is not decided (R-00-10). `authorized` stores `reminderEnabled` with the stored minute and replaces the daily requests (B-17). `denied` does not ask again: the switch returns to off and `reminder-note` shows. Turning it off stores `reminderEnabled` false, keeps the minute and removes the requests.
- R-13-3 `reminder-note` shows whenever the system's permission is `denied`, also when the switch is on (the person may have refused later, in the system's Settings). The screen reads the permission when it appears and each time the app becomes active, so the note disappears after the person allows notifications and returns.
- R-13-4 A change of `reminder-time` stores the new minute with `reminderEnabled` true and replaces the daily requests (B-17). The minute is a number from 0 to 1439; the control works with hours and minutes only.
- R-13-5 When a write throws `saveFailed`, the control goes back to its stored value and E-06 shows (R-00-8).
- R-13-6 `Version {x}` reads the key `CFBundleShortVersionString` of the app's Info.plist. When the key is missing the line reads `Version unknown`.
- R-13-7 The mockup's rows «Storage Zones», «Units» and «Offline Mode» do not appear, and the screen has no switch other than the reminder switch.

**The About page.** Pushed by `about`; title `About`.

| Element | Where from | Content and behaviour |
|---|---|---|
| `about-name` | [DECISION D-13-2] | The wordmark art of S-01 and the line `Version {x} ({build})`, where `{build}` is the key `CFBundleVersion`. |
| `about-line` | [DECISION D-13-2] | `Your kitchen stays on this phone. Nothing leaves it unless you send a report.` |
| `about-privacy` | [NECESSARY: Apple requires a link to the privacy policy inside the app (5.1.1(i))] | The row `Privacy policy`. Opens the address of the build value `FS_PRIVACY_URL` in the system's browser. |
| `about-support` | [NECESSARY: Apple requires an easy way to contact the developer (1.5)] | The row `Support`. Opens the address of the build value `FS_SUPPORT_URL` in the system's browser. |
| `about-licenses` | [NECESSARY: the licence of each bundled font asks that its text travels with the font] | The row `Licenses`. Pushes the Licenses page. |

**The Licenses page.** Pushed by `about-licenses`; title `Licenses`. It shows, for each of the three fonts in alphabetical order (Caveat Brush, Kalam, Patrick Hand), the font's name and then the full text of its licence file, as the file holds it (the file's first line is its copyright line). The files are the three of `assets/fonts/licenses/`, copied into the app bundle; the page reads them and types nothing of their text. A file that cannot be read shows the font's name and the line `This licence text could not be read.`, and the page still shows the others.

- R-13-8 The About page and the Licenses page have no control other than the three rows and the back control.
- R-13-9 `about-privacy` and `about-support` show only when their build value is an address that starts with `https://`. The release check of `03-ENGINEERING/BUILD-ENVIRONMENT.md` fails the build when either value is empty, so a store build never lacks them.

**Acceptance.** A fresh install of version `1.0.0`, build `57`, permission for notifications not decided.

- A-13-1 The rows read: `Daily reminder` with the switch off, `Report a problem`, `About` with `Version 1.0.0`. There is no `reminder-time` row.
- A-13-2 Turning the switch on with the permission decided as `authorized` stores `reminderEnabled` true with minute 1080; the line reads `Each evening at 6:00 PM: what to use first.` in a phone set to the United States format; the `reminder-time` row shows.
- A-13-3 With the permission `denied`, turning the switch on leaves it off and shows E-09 with `Open Settings`. With the permission `notDetermined` the system asks once.
- A-13-4 Setting `reminder-time` to 07:30 stores minute 450 and keeps `reminderEnabled` true; the daily requests are replaced with the times of B-17.
- A-13-5 Turning the switch off and on again restores 07:30 (the minute is kept, DATA-MODEL §8).
- A-13-6 When `setReminder` throws `saveFailed`, the switch shows its stored value and E-06 shows.
- A-13-7 The About page shows `Version 1.0.0 (57)`, and the rows `Privacy policy` and `Support` when the build values are set and neither row when they are empty. The model test checks the address that the row would open; the UI test does not open the browser.
- A-13-8 The Licenses page holds the three font names and, for each, a text that equals the bundled file byte for byte (`LicensesScreenTests`).
- A-13-9 The UI test finds no text «Storage Zones», «Units» or «Offline Mode» on S-13 and exactly one switch.

## S-18 Data problem

**Purpose.** What the person sees when the data store or the bundled recipes cannot be opened, so that the app never opens to a blank or half-working screen. It explains in plain words, offers one more try and a report, and offers nothing that deletes data (D-X-74). The mockup has no such screen; the whole surface is ours (D-18-1). **Reached from** launch (N-08, E-10). **Leads to** the launch route again after `Try again`, and to S-19.

| Element | Where from | Content and behaviour |
|---|---|---|
| `title` | [DECISION D-18-1] | The store variant: `Your kitchen didn't open`. The recipe variant: `The recipes didn't open`. |
| `body` | [DECISION D-18-1] | The store variant: `FoodSafe couldn't open the list of what's in your kitchen. It has not deleted anything.` The recipe variant: `FoodSafe couldn't read its recipes. It has not changed anything in your kitchen.` |
| `art` | [DECISION D-18-1] | One calm picture from the art set, hidden from VoiceOver. |
| `retry` | [DECISION D-18-1] | The primary button `Try again`. While the app opens again, the button shows a spinner and is off. |
| `report` | [DECISION D-18-1] | The secondary button `Report a problem`. Pushes S-19. |
| `still` | [NECESSARY: after a second failure the person must know that the tap did something] | The line `Still not working. You can send a report.`, shown above the buttons after a `Try again` that failed. |

**Rules.**

- R-18-1 The store variant shows when the container cannot be built or a read fails after it was built (`store.open.fail`); the recipe variant shows when the bundled recipes fail to load or to validate (`content.load.fail`). When both fail the store variant shows, because nothing else of Data runs after a store failure (DATA-MODEL §7).
- R-18-2 S-18 has no tab bar, no other button and no way to erase or reset the data (D-X-74). A failed store is never repaired by deleting it.
- R-18-3 `retry` opens again with the same steps as a launch. On success the route is the one of N-08 (S-01, S-14 or Home); on failure the screen stays and `still` shows.
- R-18-4 `report` pushes S-19 with a back control. The report built there reads `Items: unknown` and `Reminder: unknown` (FIELD-QUALITY §3.1), and its events hold the line that made S-18 show.
- R-18-5 VoiceOver focus starts on `title` when the screen appears and moves to `title` again after `still` shows.

**Acceptance.**

- A-18-1 With a store that cannot be opened (a fake that throws), the launch route is S-18 in its store variant, with exactly two buttons: `Try again` and `Report a problem`. No other control exists.
- A-18-2 With a content bundle that fails validation, the route is S-18 in its recipe variant and the event `content.load.fail` is written with the name of the failure.
- A-18-3 With the fake store fixed, `Try again` leads to the route of N-08. With the fake still failing, the screen stays and `still` shows.
- A-18-4 From S-18, `Report a problem` opens S-19; the report text contains `Items: unknown` and `Reminder: unknown`.

## S-19 Report a problem

**Purpose.** Sending the developer a report of a problem by mail, with the facts that help to find it and nothing that the person did not see. The whole text is shown before anything is sent, and nothing leaves the phone until the person taps send in the system's mail composer (FIELD-QUALITY §3.1). The mockup has no such screen; the whole surface is ours (D-19-1). **Reached from** S-13 and S-18. **Leads to** the system's mail composer, and back.

| Element | Where from | Content and behaviour |
|---|---|---|
| `title` | [DECISION D-19-1] | `Report a problem`. |
| `intro` | [DECISION D-19-1] | `Tell the developer what went wrong. Nothing is sent until you tap Send in Mail.` |
| `disclosure` | [NECESSARY: the person must know before sending where the report goes, what it holds and that it is read and may be analyzed with AI tools (FIELD-QUALITY §6.5)] | The heading `What the report holds` and the text `Facts about FoodSafe and this phone, the latest things the app did, and your note. It does not list what is in your kitchen, only how many items there are. It can show which recipes you started cooking. It goes to the developer's support address. The developer reads it and may use AI tools to analyze it.` |
| `note` | [DECISION D-19-1] | A multi-line field with the label `What happened? (optional)` and, under it, the line `Please don't write passwords or personal details here.` It stops at 500 characters; from 400 characters on, the line `{n} of 500` shows at its end. A `Done` button above the keyboard closes the keyboard. |
| `report-text` | [DECISION D-19-1] | The complete text of the report, as `ProblemReport.build` makes it (B-25), in a block that cannot be edited but whose text can be selected, in the `metadata` role of `02-DESIGN/TYPOGRAPHY.md`. It is made again at each change of the note. |
| `loading` | [NECESSARY: the facts are read asynchronously and the person must not send half of them] | While the facts are read, a spinner and the line `Getting your report ready…` replace `report-text`, and `send` is off. |
| `send` | [DECISION D-19-1] | The primary button `Send report`. Presents the mail composer (R-19-3), or shows `unavailable` (R-19-4). |
| `result` | [NECESSARY: the person must be told what happened to the mail, in no more words than the system gives] | One line under `send`, after the composer closed: `sent`: `Queued in Mail. Mail sends it when it can.` `saved`: `Saved as a draft in Mail. It has not been sent.` `cancelled`: `Nothing was sent.` `failed`: `Mail could not queue the message. You can try again or copy the report.` |
| `unavailable` | [NECESSARY: some phones have no mail account, and the person needs another way to send the report] | E-12: `Mail isn't set up on this phone.`, then the button `Copy report` and the line `You can send it from another app to:` followed by the support address as text that can be selected. |
| `copy` | [DECISION D-19-1] | The button `Copy report`. Puts the exact text of `report-text` on the pasteboard and shows the toast `Copied` (R-00-6). Also shown after a `failed` result. |

**Rules.**

- R-19-1 When S-19 opens, the code writes the event `report.open`, asks whether mail can be sent, and reads the facts (FIELD-QUALITY §3.3). The report therefore carries `report.open` as its newest event line.
- R-19-2 When mail cannot be sent, the report is built with no diagnostic files, so its `Diagnostics:` line reads `none`.
- R-19-3 `send` with mail available configures the composer before it is shown: the recipient is the support address (the build value `FS_SUPPORT_EMAIL`), the subject is `FoodSafe problem report`, the body is the text of `report-text` at that moment as plain text, and the attachments are the diagnostic files of the plan (FIELD-QUALITY §3.5). When the composer closes, the event `report.mail` is written with the word of the result, and `result` shows.
- R-19-4 `send` with mail unavailable writes `report.mail unavailable` and shows `unavailable`; `send` stays on.
- R-19-5 The screen never says that a report was delivered or received by the developer. Its strongest word is `Queued in Mail`.
- R-19-6 The support address is never typed in this document or in a screen's text: it is the build value, shown as read.
- R-19-7 The report holds what B-25 lists and nothing else; the screen adds no fact of its own to the text, and the text that is shown is the text that is sent.
- R-19-8 The note is not kept after S-19 closes.

**Acceptance.** The fakes of FIELD-QUALITY §8 for the mail seam and the fact reader.

- A-19-1 On opening, `report.open` is written, and the first line of `report-text` is `FOODSAFE-REPORT 1`; with an empty note the last line is `Note: none`.
- A-19-2 Typing `The timer did not ring.` in `note` makes the last line `Note: The timer did not ring.`.
- A-19-3 A note of 600 characters stops at 500; `500 of 500` shows.
- A-19-4 With mail unavailable, `send` writes `report.mail unavailable`, shows `Mail isn't set up on this phone.`, `Copy report` and the address as selectable text; the report's `Diagnostics:` line reads `none`.
- A-19-5 With a fake composer returning `sent`, `saved`, `cancelled` and `failed` in turn, the events are `report.mail sent`, `report.mail saved`, `report.mail cancelled` and `report.mail failed`, and `result` shows the line of its row. Any result outside these four maps to `failed`.
- A-19-6 The composer is configured with the support address, the subject `FoodSafe problem report`, a body equal to the text shown at the moment of the tap, and the attachments that `attachmentPlan` gives.
- A-19-7 `Copy report` puts the exact text on the pasteboard and shows `Copied`.
- A-19-8 No text of S-19 contains the words `delivered` or `received`.

## 4. Journeys and tap budgets

A journey is what a person does to reach a result; its budget is the most taps that the result may cost. A tap is one touch on a control, and a swipe action on a row counts as one. Typing, the system's own prompts (permissions, the mail composer's Send) and a scroll are not counted. A UI test performs each journey on the simulator and counts the taps it needed; a journey that needs more taps than its budget fails the test.

| Id | The journey |
|---|---|
| J-1 | A new person gets to Home with the items they already have. |
| J-2 | The person adds one ingredient to the kitchen. |
| J-3 | The person marks an ingredient that expires soon as used up. |
| J-4 | The person cooks the recipe on the Home card, from the card to the updated kitchen. |
| J-5 | The person finds a recipe for what must be used first. |
| J-6 | The person removes an ingredient from the kitchen as used up. |
| J-7 | The person turns the daily reminder on. |
| J-8 | The person sends a problem report. |

| Id | Budget | How it is counted |
|---|---|---|
| TB-1 | `n + 2` taps for `n` items, and 2 taps for none | `Get Started`, one tap for each starter tile, `Add n items`; or `Get Started`, `Skip`. |
| TB-2 | 5 taps by category, 4 by search; 2 more for each further item of the same list | `+`, the category tile (not by search), the ingredient row, `Save`, `Done`; each further item is its row and `Save`. |
| TB-3 | 2 taps for the first item, 1 more for each further one | The banner of Home, then the check of a row. |
| TB-4 | `m + 3` taps for a recipe of `m` steps | The `Cook next` card, `Start Cooking`, `Next` `m - 1` times, `Finish`, `Update my kitchen`. A timer that the person starts is not part of this journey. |
| TB-5 | 3 taps to reach a recipe's detail | The banner of Home, `Find recipes`, the recipe's card. |
| TB-6 | 2 taps by the row's swipe action, 3 through the sheet | The Inventory tab and the swipe action `Used up`; or the tab, the row and `Used up`. |
| TB-7 | 2 taps | The gear and the switch. Choosing a different time is not part of this budget. |
| TB-8 | 3 taps in the app | The gear, `Report a problem`, `Send report`; Mail's own Send is not counted. |
