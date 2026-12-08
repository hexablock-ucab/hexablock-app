# 0025 — Save and resume games in progress for all four variants

- **Status:** Verifying
- **Owner:** Eduard Velasco
- **Branch / PR:** `feat/save-all-variants` (base `main`) · linked API PR `feat/save-all-variants` (base `main`)
- **Requirements:** FR-16, FR-19, FR-45, FIT-5, NFR-04, NFR-05, C-20, C-22, C-24c, C-25
- **ADRs:** 0003, 0007, 0010, 0011, 0012

## Objective

Every variant (Hexa Lines, Hexa Fit, Hexa Sort, Hexa Merge) saves its own game in progress on the device — one saved game per variant, keeping the last level left for level-based variants — so the player can leave one variant mid-game, play another, and return to find the first game exactly as left (including its random sequence, timer, and undo/redo history where applicable).

## Problem

1. FR-16 previously applied only to Hexa Lines and Hexa Merge; `HexaFitModule` and `HexaSortModule` had `savesGames => false` and threw `UnsupportedError` on `resumeSession`.
2. `FitStateMapper` did not persist elapsed time or undo/redo history and guessed placed piece origins from occupied board cells; `SortStateMapper` did not persist the seeded random generator cursor (replaying a single repeating stack instead).
3. `ContinueGameUseCase` always resumed `lastPlayed` even when opening a different variant from the home screen, and `SavedGame` did not carry `levelId`.
4. `GameScreen` did not save when the app moved to the background (`AppLifecycleState.paused`).
5. Opening a variant with a saved game did not offer "Continue" vs "New game", and the home cards did not indicate when a variant had a saved game in progress.

## Scope

- **In scope:**
  - Update FR-16 and FR-19 identically in `docs/requirements.md` in both `hexablock-app` and `hexablock-api`.
  - Add domain restore support in `FitState`, `FitSnapshot`, `SortState`, `GameStopwatch`, `SnapshotHistory`, `RedoableSnapshotHistory`, and `HexaFitFactory` without introducing any variant conditional into the engine core.
  - Add `levelId` to `SavedGame` (and `saved_games` SQLite table with schema migration v1 -> v2), `gameId`/`levelId` to `StartResult`, `savedLevelId` to `GameSummary`, `hasSavedGame` to `LevelSummary`, `levelDocument` to `IVariantModule.resumeSession`, and per-variant `gameId` support to `IContinueGameUseCase` / `ContinueGameUseCase`.
  - Complete `FitStateMapper` (pieces with rotation, placements, moves, elapsed seconds, undo/redo history) and `SortStateMapper` (board, stacks, offered stack, goals, moves, score, seeded RNG cursor), wire `HexaFitModule` and `HexaSortModule` with `savesGames => true`, and update `CompositionRoot`.
  - Save on leave, on pause, and on `AppLifecycleState.paused` across all four variants; discard the saved game on victory, defeat, or starting a new game of that variant.
  - Show a saved-game badge on every home card that has a saved game; offer "Continue" or "New game" when entering a variant with a saved game (and a "Continue · Level N" card on level select for level-based variants).
  - Unit tests (codec round-trip including random sequence, stopwatch and history restore, use cases), SQLite integration tests (independent per-variant saves without overwriting each other), and widget tests (leaving one variant, playing another, returning to resume, lifecycle pause).
  - Update `docs/diagrams/class-model.json` and regenerate diagrams/D1 tables, `README.md`, and `AI_USAGE.md`.
- **Out of scope:** syncing in-progress saved games to the backend API (saved games remain local to the device, FR-16).

## Specs

- **S1** (FR-16, NFR-05): `FitStateMapper` round-trips a Hexa Fit state with placed and rotated pieces, move count, elapsed seconds, and undo/redo history.
- **S2** (FR-16, NFR-05): `SortStateMapper` round-trips a Hexa Sort state with board stacks, offered stack, goals, moves, score, and seeded generator cursor so subsequent tray draws match an uninterrupted game.
- **S3** (FR-16, C-22, C-24c): Saving one variant in SQLite does not overwrite another variant's saved game; for level-based variants, saving a new level replaces only that variant's previous saved level; winning or losing discards that variant's saved game.
- **S4** (FR-16, FIT-5): Leaving, pausing, or backgrounding (`AppLifecycleState.paused`) an ongoing game of any variant saves it; resuming a paused Hexa Fit game restores its elapsed time without counting background time.
- **S5** (FR-16, FR-19, C-25): Home cards indicate when a variant has a saved game; entering a variant with a saved game offers "Continue" or "New game" (and level select offers continuing the saved level), letting the player switch variants and resume each independently.
- **S6** (FR-16, FR-19): `docs/requirements.md` is updated identically in `hexablock-app` and `hexablock-api`.

## Allowed edit surfaces

- `docs/requirements.md` (and `../hexablock-api` branch `feat/save-all-variants`)
- `packages/hexablock_engine/**`
- `packages/hexablock_application/**`
- `packages/hexablock_adapters/**`
- `app/**`
- `docs/ui/l10n/**`, `docs/diagrams/class-model.json` (and generated outputs), `docs/domain-model.md`, `README.md`, `docs/EXTENSIBILITY.md`, `AI_USAGE.md`, `odd/tasks/0025-save-all-variants.md`

## Tasks

- [x] **T1** (S6) Update `docs/requirements.md` identically in app and API.
- [x] **T2** (S1, S2, S4) Add restore constructors/queries in Layer 1 (`FitState`, `FitSnapshot`, `SortState`, `GameStopwatch`, `SnapshotHistory`, `RedoableSnapshotHistory`, `HexaFitFactory`) with unit tests.
- [x] **T3** (S3, S5) Extend Layer 2 (`SavedGame`, `StartResult`, `GameSummary`, `LevelSummary`, `IVariantModule`, `ContinueGameUseCase`, `StartGameUseCase`, `ListGamesUseCase`, `ListLevelsUseCase`) with unit tests.
- [x] **T4** (S1, S2, S3) Upgrade `FitStateMapper`, `SortStateMapper`, `HexaFitModule`, `HexaSortModule`, `AppDatabase`, `DriftSavedGameRepository`, `GameViewModel`, and `LevelSelectViewModel` with codec round-trip and SQLite integration tests.
- [x] **T5** (S4, S5) Add `AppLifecycleState.paused` handling, Resume/New game dialog, Home card saved badges, Level Select continue card, bilingual ARB strings, and widget tests.
- [x] **T6** Update `docs/diagrams/class-model.json`, regenerate diagrams/D1, update `README.md`, `docs/EXTENSIBILITY.md`, and `AI_USAGE.md`, verify all CI checks, and open linked draft PRs against `main`.

## Verification

| Spec | Evidence | Verdict |
|---|---|---|
| S1 | `packages/hexablock_engine/test/variants/hexa_fit/hexa_fit_game_test.dart`, `game_stopwatch_test.dart`, `snapshot_history_test.dart`, and `packages/hexablock_adapters/test/variants/state_codecs_and_modules_test.dart` (`FitStateMapper` round-trip of placed/rotated pieces, moves, elapsed seconds, undo/redo stacks) — all pass (`node tool/run-tests.mjs`: 550/550). | PASS |
| S2 | `packages/hexablock_engine/test/variants/hexa_sort/hexa_sort_game_test.dart` and `packages/hexablock_adapters/test/variants/state_codecs_and_modules_test.dart` (`SortStateMapper` round-trip including `sourceCursor` and identical subsequent tray draws) — all pass. | PASS |
| S3 | `packages/hexablock_adapters/test/persistence/drift_persistence_test.dart`, `state_codecs_and_modules_test.dart` (all 4 variants saved and resumed independently in SQLite without overwriting each other), and `packages/hexablock_application/test/use_cases/gameplay_use_cases_test.dart` — all pass. | PASS |
| S4 | `app/test/game/save_all_variants_test.dart` (`should_pause_and_save_on_background_and_resume_on_foreground_when_lifecycle_changes`) and `app/lib/game/game_screen.dart` (`WidgetsBindingObserver` + `_baseSeconds` timer handling) — all pass. | PASS |
| S5 | `app/test/game/save_all_variants_test.dart` (Home card saved badges, Level Select Continue card, Resume vs. New game dialog, switching variants and resuming independently) — all pass (`app`: 63/63). | PASS |
| S6 | SHA-256 comparison of `docs/requirements.md` in `hexablock-app` and `hexablock-api` (`feat/save-all-variants`) matches identically (`3432415662C437EF64922157786C7044B4A260AE4C7DEF420FCD3B8516EB6EEA`). | PASS |

All CI gates verified clean on `feat/save-all-variants` after merging `origin/main`:
- `dart format --output=none --set-exit-if-changed .` (313 files, 0 changed)
- `flutter analyze --fatal-infos --fatal-warnings` (0 issues)
- `node tool/check-architecture.mjs` (4/4 rules OK)
- `node tool/check-test-names.mjs` (550 tests checked, OK)
- `node tool/generate-ui.mjs --check` (OK)
- `node tool/class-model/generate.mjs --check` (16 generated files OK)
- `node tool/run-tests.mjs` (550 tests ran, 0 failed)
- `node tool/check-coverage.mjs` (engine 97.9%, application 99.1%, total 91.6%)

## Log

- 2026-12-08 — Eduard Velasco (session prompt N4): decided all four variants save their own in-progress game independently, with `FitStateMapper` and `SortStateMapper` persisting full state (including Fit time and undo/redo history, and Sort seeded RNG state), saving on leave/pause/background, and offering Continue/New game and Home card indicators.
- 2026-12-08 — Review before the merge (Claude Code, Claude Sonnet 5.5). Fixed: (1) the saved Fit game now keeps the whole time (`elapsedMicroseconds`), so only the final total is truncated (FIT-5); (2) a save of a level that left the catalog now falls back to the first level; (3) `FitSnapshot` has no public queries again: the mapper saves each snapshot as the state `FitState` restores from it. Added the upgrade test from database version 1. Verdict: S1 to S6 PASS after the fixes.
