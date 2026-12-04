# 0017 — Progress kept on disk and cleanup after the four playable variants

- **Status:** Verifying
- **Owner:** Valentina Maza
- **Branch / PR:** `fix/after-playable` · on top of #41
- **Requirements:** FR-06, FR-07, FR-08, FR-16
- **ADRs:** 0007

## Objective

The progress, the unlocked levels and the saved games survive closing the app, and the code left over from the preview is gone.

## Problem

The review of #41 found that the app opened `AppDatabase.inMemory()`: every best result, lock and saved game was lost when the app closed, against ADR-0007. It also found two tasks numbered 0014 and the preview of task 0013 (`PreviewGame`, `PreviewScreen`) no longer used by any screen.

## Scope

- **In scope:**
  - `AppDatabase.file(path)` in the adapters; `main` opens `hexablock.sqlite` in the app-support folder (`path_provider`). The tests keep the in-memory database.
  - Task `0014-how-to-play` renumbered to `0016-how-to-play`.
  - `preview_game.dart` and `preview_screen.dart` deleted; their test renamed to `level_play_test.dart`, since it goes through `GameScreen` now.
- **Out of scope:** schema migrations (the schema is still version 1).

## Specs

- **S1** (FR-06, ADR-0007): A best result saved in the database file is read back after the file is closed and opened again.
- **S2**: No file under `app/lib` is left unused by the preview.

## Allowed edit surfaces

- `packages/hexablock_adapters/lib/src/persistence/app_database.dart`, `packages/hexablock_adapters/test/persistence/**`
- `app/lib/main.dart`, `app/pubspec.yaml`, `app/lib/game/**`, `app/test/game/**`
- `odd/tasks/0013-game-views.md`, `odd/tasks/0016-how-to-play.md`, `odd/tasks/0017-after-playable-variants.md`, `AI_USAGE.md`

## Tasks

- [x] **T1** (S1) `AppDatabase.file` and its test; `main` opens the file.
- [x] **T2** (S2) Delete the preview; renumber the how-to-play task.
- [x] **T3** `log-ai-usage` entry.

## Verification

| Spec | Evidence | Verdict |
|---|---|---|
| S1 | `drift_persistence_test.dart` (`AppDatabase` group) | CI |
| S2 | `flutter analyze` and the widget tests | CI |

## Open questions

1. **Same order in two places.** `HexaFitModule.isBetter` and `HexaSortModule.isBetter` repeat the order of `FitLevelProgress` and `SortLevelProgress`, as the model allows (the sync needs it without a level). A test that checks both agree would keep them from drifting apart.

## Log

- 2026-12-04 — Valentina Maza (verbatim): "claro q mas podemos hacer??"
- 2026-12-04 — Valentina Maza with Claude: the in-memory database of #41 replaced by a file in the app-support folder; the preview deleted and the how-to-play task renumbered.
