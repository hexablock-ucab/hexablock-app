# 0014 — How to play (FR-17)

- **Status:** Verifying
- **Owner:** Valentina Maza
- **Branch / PR:** `feat/how-to-play` · #<n>
- **Requirements:** FR-17, FR-10, NFR-07
- **ADRs:** 0003

## Objective

Every game explains how it is played in a short modal, in Spanish and English, as mockups 19 to 19d draw it.

## Problem

The strings of the four variants (`howTo…`) and the pause option exist since E1, but no screen opens the modal: the pause menu's How to play only resumes the game.

## Scope

- **In scope:**
  - `showHowToPlay` and `HowToPlayButton` in `app/lib/common/`: one layout for every game (title, game name in its color, numbered steps, the stars rule when the game has one, the paused-clock chip when the modal stops a clock, Got it). They know no game: the composition root passes one `HowToPlay` per game.
  - The button in the app bar of the level select (Fit, Sort) and of the entry screen of the endless games (Lines, Merge).
  - Pause → How to play in the game preview; closing it returns to the pause menu, with the game still paused (the Fit board stays hidden, FIT-6).
- **Out of scope:** opening the modal by itself the first time a game is played (it needs a stored flag per game; it comes with the game screen of E2); the step pictures of the mockups.

## Specs

- **S1** (FR-17): The level select of Fit and Sort and the entry screen of Lines and Merge open how to play from the app bar.
- **S2** (FR-17, FIT-6): Only Hexa Fit shows the paused-clock chip and the stars rule.
- **S3** (FR-17): Pause → How to play opens the modal over the paused game; Got it returns to the pause menu.

## Allowed edit surfaces

- `app/lib/common/**`, `app/lib/game/**`, `app/lib/home/game_entry_screen.dart`, `app/lib/composition_root.dart`, `app/lib/hexablock_app.dart`, `app/lib/screen_keys.dart`, `app/test/**`
- `odd/tasks/0014-how-to-play.md`, `AI_USAGE.md`

## Tasks

- [x] **T1** (S1, S2) The modal and the button, with one `HowToPlay` per game in the composition root.
- [x] **T2** (S3) Pause → How to play in the preview.
- [x] **T3** `log-ai-usage` entry.

## Verification

```bash
dart format --output=none --set-exit-if-changed .
flutter analyze --fatal-infos --fatal-warnings
node tool/run-tests.mjs
node tool/check-architecture.mjs
node tool/check-test-names.mjs
node tool/generate-ui.mjs --check
```

| Spec | Evidence | Verdict |
|---|---|---|
| S1, S2 | `how_to_play_test.dart` (Fit, Sort, Lines) | CI |
| S3 | `how_to_play_test.dart` (pause) | CI |

## Open questions

1. **First time a game is played.** The mockup opens the modal by itself the first time. Proposal: `GameScreen` (E2) opens it when a flag per game is not stored yet, through the preferences store.

## Next step

Move the button and the pause option onto `GameScreen` when E2 brings it.

## Log

- 2026-12-03 — Valentina Maza (verbatim, picking among the options): "Hacer 'Cómo jugar'"
- 2026-12-03 — Valentina Maza with Claude: the modal of mockups 19 to 19d for the four games, from the level select, the entry screen and the pause menu. The local progress was set aside: ADR-0007 keeps progress in drift, not in the key-value store first proposed, and that work belongs with E7.
