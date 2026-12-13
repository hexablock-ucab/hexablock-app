# 0037 — Ónix UI: remaining screens, defeat, icon and loading screen, Merge colors

- **Status:** Done (in review)
- **Owner:** Eduard Velasco
- **Branch / PR:** `feat/onix-screens` (from `feat/onix-f`, #63)
- **Requirements:** FR-06, FR-08, FR-13, FR-14, FR-17, FR-18, FR-19, FR-43, NFR-05, NFR-07
- **ADRs:** ADR-0002, ADR-0004

## Objective

Every screen of the app follows the approved Ónix design, a lost game says why before its result, HexaBlock has its own icon and loading screen, and each large Merge value can be told apart.

## Scope

- **In scope:** level select, game entry, settings, credits, licenses, ranking and account (step 21b); the defeat sequence (21c); the icon of every platform and the loading screen (21d); the colors of the Merge values from 128.
- **Out of scope:** the rules of the games, the API and the saved data.

## Specs

- **S36** (FR-14): a level game shows its levels as tiles on a board; tapping one opens its detail and Play. A locked level does not start.
- **S37** (FR-16, FR-19): Hexa Lines and Hexa Merge open an entry screen that shows the saved game and offers to continue it or start again.
- **S38** (FR-18, NFR-07): settings show a sample of the symbols; credits open the licenses of the game and of its packages.
- **S39** (FR-13): the ranking shows a podium, a table and, for level games, a board of levels; the player's own place stays on screen.
- **S40** (FR-12, NFR-07): the account screen shows the password when asked.
- **S41** (FR-06, FR-43): a lost game darkens from the centre out, says why over the board and raises the sheet at 1700 ms; a tap after 250 ms skips; with reduced motion all darkens at once. Hexa Fit has no defeat.
- **S42** (NFR-07): the app opens on its loading screen for 1300 ms, longer while it still loads; the native launch image repeats its first frame; with reduced motion the mark stands still.
- **S43** (NFR-05): Merge values 2 to 64 keep their colors; from 128 each has its own, with at least 4.5:1 for its number and 3:1 against the well.
- **S44** (FR-12, FR-15): signed in, the progress of the account reaches a device that holds none of it when the app starts, on returning home and when the connection returns; a level select that is open shows it.

## Allowed edit surfaces

- `app/lib/**`, `app/test/**`, `app/tool/**`, `app/android/**`, `app/ios/**`, `app/web/**`
- `packages/hexablock_adapters/**`, `docs/adr/0009-offline-sync.md`, `docs/EXTENSIBILITY.md` (S44)
- `docs/ui/**`, `docs/diagrams/**`, `docs/domain-model.md`, `tool/generate-app-icons.mjs` (removed), `README.md`, `AI_USAGE.md`, this document

## Tasks

- [x] **T1** (S36) Level select.
- [x] **T2** (S37) Game entry.
- [x] **T3** (S38) Settings, credits and licenses.
- [x] **T4** (S39, S40) Ranking and account.
- [x] **T5** (S41) Defeat.
- [x] **T6** (S42) Icon and loading screen.
- [x] **T7** (S43) Merge colors; the scale waits for the team's approval in the pull request.
- [x] **T8** Class model, `AI_USAGE.md` and pull request.
- [x] **T9** (S44) Found in the test on an iPhone: only the games with something to send were synced after sign-in (on `main` since #46).

## Verification

```bash
dart format --output=none --set-exit-if-changed .
flutter analyze --fatal-infos
node tool/run-tests.mjs
node tool/check-architecture.mjs
node tool/check-test-names.mjs
node tool/class-model/generate.mjs --check
node tool/generate-ui.mjs --check
node --test "tool/**/*.test.mjs"
```

The golden images of the painters are compared pixel by pixel on Linux. The new one of the Merge tiles was rendered on a Linux runner; on Windows the images of the Merge, Sort and plate painters differ by anti-aliasing.

The icons and launch images are written by `flutter test tool/draw_app_icons.dart` (from `app/`). The PNG and SVG class diagrams were not rendered again: PlantUML is not on the machine used.

Not checked on a device: the icon and launch image on iOS and Android, the sounds and the haptics.

## Prompts

Paraphrase of the task given to the agent session, in Spanish: program steps 21b, 21c and 21d of the implementation specification (remaining screens, defeat, icon and loading screen), in that order and test first, on a new branch from `feat/onix-f` with its own pull request and without merging; then give the Merge tiles from 128 their own, more intense colors of the same family, with their ring and checked contrast, without touching 2 to 64, and leave the full scale in the pull request for approval.
