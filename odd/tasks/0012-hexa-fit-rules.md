# 0012 — Hexa Fit rules on the engine (E4, part 1)

- **Status:** Verifying
- **Owner:** Valentina Maza
- **Branch / PR:** `feat/hexa-fit` · #<n>
- **Requirements:** FR-40 to FR-46, C-19, C-19a, C-19c, C-19e, C-21, C-23a, NFR-05
- **ADRs:** 0003 (one package per layer), 0010 (client without value objects)
- **Game rules:** FIT-1 to FIT-7, RANK-1

## Objective

Hexa Fit plays on the generic engine of #34: the player places, removes and turns pieces until they cover the figure, with unlimited undo and redo, a move count and a stopwatch.

## Problem

#32 gives the level and its pieces. Nothing turns a move into a new state, and the engine has no Hexa Fit rules, moves, memento, factory or progress model. The game session, the presenter and the screen (part 2) need these first.

## Scope

- **In scope (`hexablock_engine`, `variants/hexa_fit`):** `FitState`, `FitSnapshot`, the sealed `FitMove` with `PlaceFitPiece`, `RemoveFitPiece` and `RotateFitPiece`, `HexaFitRules`, `HexaFitEngine`, `FitLevelProgress`, `HexaFitFactory` (undo, redo and the stopwatch as capabilities), and their tests; in the adapters, a test that plays the solution of every bundled level through the engine.
- **Out of scope (part 2):** `HexaFitModule`, `FitPresenter` and the game screen. They need the game session of the application layer, which E2 brings.

## Specs

- **S1** (FR-41, FR-43): Given the pieces placed so they cover the figure, then the game is won; a Fit level is never lost.
- **S2** (FR-41): A placement that overlaps a piece or leaves the figure is refused with `hexa-fit-cannot-place`; removing a free piece is refused with `hexa-fit-not-placed`.
- **S3** (FIT-7): Turning a piece on the board is refused with `hexa-fit-rotate-off-board`; a rotation of fewer than 1 step is refused when built (`rotation-steps`).
- **S4** (FIT-4): Place, remove and each rotation step add 1 move; undo and redo add nothing.
- **S5** (FR-45): Undo brings back the board, the placements and the orientations; redo replays them.
- **S6** (FIT-5, FIT-6): The time starts at the first move, stops while paused and on victory, is counted in whole seconds, and the board hides while paused.
- **S7** (FIT-3, RANK-1): A covered figure earns a result with the stars of the level, the moves and the seconds; better by stars, then moves, then seconds, then date. A date that is not UTC is refused.
- **S8** (FR-43, F5): The solution of every bundled level, played through the engine, wins.

## Allowed edit surfaces

- `packages/hexablock_engine/lib/hexablock_engine.dart` (exports)
- `packages/hexablock_engine/lib/src/variants/hexa_fit/**`
- `packages/hexablock_engine/test/variants/hexa_fit/**`
- `packages/hexablock_adapters/test/levels/fit_solutions_play_test.dart`
- `odd/tasks/0012-hexa-fit-rules.md`, `AI_USAGE.md`

## Tasks

- [x] **T1** (S2–S5) `FitState`, `FitSnapshot` and the three moves.
- [x] **T2** (S1) `HexaFitRules`.
- [x] **T3** (S5, S6) `HexaFitFactory` with the history and the stopwatch.
- [x] **T4** (S7) `FitLevelProgress`.
- [x] **T5** (S8) The solutions of the bundled levels played through the engine.
- [x] **T6** `log-ai-usage` entry.

## Verification

```bash
dart format --output=none --set-exit-if-changed .
flutter analyze --fatal-infos --fatal-warnings
node tool/run-tests.mjs
node tool/check-coverage.mjs
node tool/check-architecture.mjs
node tool/check-test-names.mjs
```

| Spec | Evidence | Verdict |
|---|---|---|
| S1–S6 | `hexa_fit_game_test.dart` | Pass |
| S7 | `hexa_fit_game_test.dart`, group `FitLevelProgress` | Pass |
| S8 | `fit_solutions_play_test.dart`: the 15 bundled levels | Pass |

## Open questions

None.

## Next step

Part 2: `HexaFitModule`, `FitPresenter` and the game screen, once the game session of E2 exists.

## Log

- 2026-12-02 — Valentina Maza (verbatim): "sigamos"
- 2026-12-02 — Valentina Maza with Claude: the state, the moves, the memento, the rules, the factory and the progress of Hexa Fit on the engine of #34, with the tests above. The example of FIT-4 in the rules ends in a covered figure with the default test level, so the test of S4 plays a shorter sequence that does not win.
