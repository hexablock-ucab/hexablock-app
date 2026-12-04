# 0015 — Playable four variants (B2)

- **Status:** Done
- **Owner:** Team
- **Branch / PR:** `feat/playable-four-variants`
- **Requirements:** FR-01, FR-02, FR-03, FR-04, FR-05, FR-06, FR-07, FR-08, FR-16, FR-17, FR-19, C-05, C-19, C-20, C-21, C-22, C-23a, C-24a, C-24c, C-25, C-31, C-32, NFR-01, NFR-02, NFR-03, NFR-05
- **ADRs:** ADR-0003, ADR-0006, ADR-0007, ADR-0009, ADR-0010, ADR-0011, ADR-0012

## Objective

Make all four variants (Hexa Fit, Hexa Sort, Hexa Lines, Hexa Merge) playable end-to-end through the Clean Architecture stack: Layer 2 game sessions and use cases, Layer 3 local persistence and variant modules, 4-variant Flutter game UI, and widget/integration tests.

## Problem

Layer 1 has all four variants implemented (`hexablock_engine`), and Layer 3 has the four variant presenters and level mappers (`hexablock_adapters`), but Layer 2 (`hexablock_application`) only contains preferences and a stub `ListGamesUseCase`. There is no `GameSession`, `SessionManager`, gameplay use cases, local persistence repositories, or unified 4-variant game screen wired to real sessions.

## Scope

- **In scope (B2 overall):**
  1. **Layer 2 (`packages/hexablock_application`):** `GameSession`, `SessionManager`, `CurrentPlayer`, `IPlayableSession`, expanded `IVariantModule`, output ports (`ISessionListener`, `IStateCodec`, `IProgressRepository`, `ILevelRepository`, `ISavedGameRepository`, `ISessionStore`), response/session models (`SessionUpdate`, `MoveResult`, `StartResult`, `LevelSummary`, `ProgressOwner`, `AuthSession`, records), and gameplay/level use cases (`StartGame`, `ContinueGame`, `RetryGame`, `PlayNextLevel`, `LeaveGame`, `ApplyMove`, `UndoMove`, `RedoMove`, `PauseGame`, `ResumeGame`, `ListLevels`, updated `ListGames`), with unit tests covering all 4 variants and undo/redo/reset/pause/resume/save/end-of-game.
  2. **Layer 3 persistence & variant modules (`packages/hexablock_adapters`):** drift/local repositories for progress, saved games, and bundled/downloaded levels, state codecs for Lines and Merge, and `IVariantModule` implementations for all 4 variants.
  3. **Layer 4 UI (`app/`):** real game screen backed by `GameViewModel` and `SessionManager`, level select with real unlock/best state, Continue on home screen, victory/defeat dialogs, and pause/reset/undo/redo controls for all 4 variants.
  4. **Tests:** Layer 2 unit tests, Layer 3 integration tests over `NativeDatabase.memory()`, and Flutter widget tests covering navigation and gameplay across all 4 variants.
- **Out of scope:** Backend HTTP sync, authentication screens, and global leaderboards (tracked separately).

## Specs

- **S1 (C-20, C-22, FR-03):** Given any of the four variants assembled into a `GameSession`, when `ApplyMoveUseCase.execute(intent)` receives a gesture the variant understands, then the engine applies the move, `ISessionListener` receives a `SessionUpdate` with the updated `SessionView` and effects, and unknown gestures are ignored without error.
- **S2 (C-21, FR-37, FR-45, FR-56, FR-66):** Given an active session, when `UndoMoveUseCase` / `RedoMoveUseCase` runs, then Fit undoes and redoes unlimited moves, Merge undoes one move and cannot redo, Lines and Sort cannot undo or redo, and no undo/redo succeeds while paused or after game over.
- **S3 (FR-06, FR-07, FR-08, LEVEL-1, RANK-1):** Given a finished game, when `ApplyMoveUseCase` evaluates end-of-game, then winning a level or finishing an endless game persists a new best when it beats the stored best (marking pending sync), discards any saved game, unlocks the next level in `ListLevelsUseCase`, and `RetryGameUseCase` / `PlayNextLevelUseCase` start a fresh session.
- **S4 (FR-16, FR-19, FIT-5, FIT-6):** Given a running game, when `PauseGameUseCase` or `LeaveGameUseCase` runs, then timed variants hide the board while paused (`boardHidden`) and halt the stopwatch until `ResumeGameUseCase`, saveable variants (Lines, Merge) persist a `SavedGame` restored by `ContinueGameUseCase`, and non-saveable variants restart their last played level on continue.
- **S5 (ADR-0007, ADR-0012, C-24a, C-24c):** Layer 3 drift repositories persist progress, saved games, and levels locally and pass integration tests on an in-memory database.
- **S6 (FR-01 to FR-08, C-25):** The Flutter UI plays all four variants through Layer 2 use cases and passes widget tests for navigation, level locking, and victory/defeat flows.

## Allowed edit surfaces

- `packages/hexablock_application/**`
- `packages/hexablock_adapters/**` (Layer 3 phase; test fake update only in Layer 2 phase)
- `app/**` (Layer 4 phase; `ListedGame` scaffolding stub update only in Layer 2 phase)
- `odd/tasks/0015-playable-four-variants.md`

## Tasks

- [x] **T1** (S1–S4) Implement Layer 2 (`GameSession`, `SessionManager`, `CurrentPlayer`, ports, models, and gameplay/level use cases) with unit tests covering Fit, Sort, Lines, Merge, undo/redo, retry/reset, pause/resume, save/continue, and end-of-game.
- [x] **T2** (S5) Implement Layer 3 persistence repositories, state codecs, and the 4 `IVariantModule` implementations with integration tests.
- [x] **T3** (S6) Wire Layer 4 Flutter UI for all 4 variants with `GameViewModel` and widget tests.
- [x] **T4** Update `README.md`, `docs/EXTENSIBILITY.md`, and `AI_USAGE.md` once B2 completes.

## Verification

```bash
node tool/check-architecture.mjs
node tool/check-test-names.mjs
node --test "tool/**/*.test.mjs"
node tool/class-model/generate.mjs --check
node tool/generate-ui.mjs --check
flutter pub get
dart format --output=none --set-exit-if-changed .
flutter analyze --fatal-infos --fatal-warnings
node tool/run-tests.mjs
node tool/check-coverage.mjs
```

| Spec | Evidence | Verdict |
|---|---|---|
| S1 | Layer 2 session & move unit tests (4 variants) | Pass |
| S2 | Layer 2 undo/redo capability tests | Pass |
| S3 | Layer 2 end-of-game, progress, retry, next-level tests | Pass |
| S4 | Layer 2 pause/resume, save/leave, continue tests | Pass |
| S5 | Layer 3 persistence integration tests | Pass |
| S6 | Layer 4 4-variant widget tests (`app/test/game/playable_variants_test.dart`, `preview_screen_test.dart`) | Pass |

## Open questions

None.

## Next step

Review and merge PR targeting `feat/lines-and-merge`.

## Log

- 2026-12-04 13:22 — User (prompt): Requested merging `origin/feat/lines-and-merge`, creating this ODD task file for B2, and implementing Layer 2 (`GameSession`, `SessionManager`, use cases, and missing ports) with unit tests across all 4 variants without touching Layer 3 persistence or Flutter UI yet.
- 2026-12-04 13:50 — Implemented T2 (Layer 3 drift repositories with never-worsen progress semantics, `SecureSessionStore` + `ISecureStorage` + `FlutterSecureStore`, `IStateCodec` and `IVariantModule` implementations for all 4 variants, wired in `CompositionRoot`, with unit and in-memory SQLite integration tests).
- 2026-12-04 14:02 — Wired Layer 4 Flutter UI for all 4 variants (`GameViewModel`, `LevelSelectViewModel`, unified `GameScreen` with tap/drop/lift/rotate/6-direction swipe, undo/redo/pause/resume/retry/next-level/continue, real `LevelSelectScreen` locking & stars, and `HomeScreen` Continue card). Full new widget test suite and docs updates follow in the next micro-session.
- 2026-12-04 14:35 — Completed T3/T4 closure: added end-to-end 4-variant widget tests (`app/test/game/playable_variants_test.dart`), updated `README.md` and `AI_USAGE.md`, ran `flutter test --reporter compact` in `app/` and full local CI checks, and opened PR targeting `feat/lines-and-merge`.
