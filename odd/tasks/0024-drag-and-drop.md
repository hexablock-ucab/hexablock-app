# 0024 — Drag-and-drop piece placement, real-time preview, Fit relocation and full Fit tray

- **Status:** Verifying
- **Owner:** Eduard Velasco
- **Branch / PR:** `feat/drag-and-drop` · base `main`
- **Requirements:** FR-31, FR-32, FR-40, FR-41, FR-42, FR-43, FR-44, FR-45, C-20, C-22, C-23, C-25, C-31, NFR-01, NFR-05, NFR-07
- **ADRs:** 0003, 0004, 0007, 0010

## Objective

Enable real-time drag-and-drop with upward finger offset, magnetic snap, live valid/invalid board shading, animated bounce-back, atomic Hexa Fit piece relocation (`FIT-8`), and a full scrollable Hexa Fit tray with left/right 60° rotation buttons, while keeping `GameScreen` completely variant-agnostic.

## Problem

In Friday's playtest, tap-to-pick and tap-to-place gave the player no preview of where multi-cell pieces would land, and assignment §1.1 and FR-32 explicitly require dragging pieces onto free positions where they fit completely. In Hexa Fit, repositioning an earlier placed piece forced either two moves (remove + place) or undoing later moves, and the tray hid placed pieces and lacked left/right rotation buttons per piece. In Hexa Lines, placing all three pieces of a tray needed regression coverage and a unified tray without falling into the single-item Sort prompt.

## Scope

- **In scope:**
  - `docs/game-rules.md`: new rule `FIT-8 — Relocating a placed piece`, updated `FIT-2`, `FIT-4`, `FIT-5` and traceability table.
  - Layer 1 (`hexablock_engine`): `RelocateFitPiece`, `FitState.pieces`, `FitState.canRelocate`, `FitState.withRelocated` (with invariant check), signed non-zero steps in `RotateFitPiece` and `FitState.withRotated` (`±60°` each counting 1 move), `GameEngine.accepts` pure validation query, and `LinesState.canPlace` origin cleanup.
  - Layer 2 (`hexablock_application`): `IPlayableSession.accepts` / `GameSession.accepts`, `ICanApplyMoveUseCase` / `CanApplyMoveUseCase`, `PlayerIntent.rotate(slot, [steps])`, `PieceView` `isPlaced` and `canRotate` attributes.
  - Layer 3 (`hexablock_adapters`): `FitPresenter` presenting all level pieces (placed pieces marked `isPlaced`, rotatable only while off-board), translating `drop` of a placed piece to `RelocateFitPiece`, and passing signed rotation steps; topology-generic `dropMiddleCell` and `dropFootprint` in `drop_anchor.dart`; `GameViewModel` intent-revealing fit/lift queries (`pieceFitsAt`, `canLiftPieceAt`).
  - Layer 4 (`app/`) and `docs/ui/tokens.json`: `drop-valid`, `drop-valid-fill`, `drop-invalid`, `drop-invalid-fill` tokens (regenerated via `tool/generate-ui.mjs`); board preview shading in `HexBoardRenderer`; isolated `DraggedPiece` widget (`app/lib/game/dragged_piece.dart`); drag-and-drop from tray and from placed Fit board pieces with upward finger lift, short-radius magnetic snap to the nearest valid cell, animated return on invalid/off-board release, full scrollable Fit tray with 48 dp rotate-left and rotate-right buttons, and accessible tap fallback obeying `SessionView.trayUse`.
  - `docs/diagrams/class-model.json` and generated views/tables.
  - Unit tests (AAA, one Act per test) across engine, application, and adapters, plus widget tests with drag gestures (`tester.drag`, `timedDrag`, `startGesture`) and a deterministic `FixedClock` in `AppTestApi`.
- **Out of scope:** Visual redesign of tile colors, backgrounds, or typography (scheduled separately; `DraggedPiece` is isolated in its own widget file for easy restyling).

## Specs

- **S1** (FR-32, FR-41, C-20, C-31): Given a tray piece in Hexa Lines or Hexa Fit, when the player drags it over the board, then the piece renders shifted above the pointer in a dedicated `DraggedPiece` widget, its landing footprint is computed from the piece's anchor through `ITopology` with short-radius magnetic snap to the nearest valid cell, and the board shades the landing cells in real time using the `drop-valid` or `drop-invalid` design tokens according to the engine's fit query through the presenter, `CanApplyMoveUseCase`, and `GameViewModel`.
- **S2** (FR-32, FR-41): Given a tray piece being dragged, when the player releases it over a valid position, then the piece is placed; when released over an invalid position or outside the board, then it is not placed and animates back to its tray slot without counting a move.
- **S3** (FR-41, FR-44, FR-45, FIT-4, FIT-8): Given a placed piece in Hexa Fit, when the player drags it to another position on the figure where it fits (vacating its own cells), then `RelocateFitPiece` moves it in 1 atomic move, one undo restores its previous position in a single step, and one redo relocates it again; when released where it does not fit on the figure, it animates back to its previous board position with 0 moves; when released outside the figure or over the tray, it is removed back to the tray in 1 move.
- **S4** (FR-40, FR-42, FIT-2, FIT-4, FIT-7, NFR-07): Given a Hexa Fit level, when the game screen renders the tray, then all pieces of the level appear in a horizontally scrollable row with placed pieces attenuated and two 48 dp buttons per piece to rotate 60° left (`-1` step, 1 move) and right (`+1` step, 1 move) enabled only while the piece is off the board.
- **S5** (FR-31, FR-32): Given a Hexa Lines game, when the player drags and places the first two pieces and then drags the third piece onto a free position, then all three pieces place cleanly and the tray refills with three new pieces.
- **S6** (C-20, C-22, NFR-01): `GameScreen` contains zero conditionals on variant types or `gameId`, and `packages/hexablock_engine/lib/src/core/` contains zero variant references.

## Allowed edit surfaces

- `docs/game-rules.md`
- `docs/ui/tokens.json`, `docs/ui/src/tokens.css`, `app/lib/theme/design_tokens.g.dart`
- `docs/diagrams/class-model.json`, `docs/diagrams/class-diagram*.puml`, `docs/diagrams/class-explorer.html`, `docs/domain-model.md`
- `packages/hexablock_engine/lib/src/core/engine/game_engine.dart`
- `packages/hexablock_engine/lib/src/variants/hexa_fit/**`, `packages/hexablock_engine/lib/src/variants/hexa_lines/lines_state.dart`
- `packages/hexablock_engine/test/**`
- `packages/hexablock_application/lib/**`, `packages/hexablock_application/test/**`
- `packages/hexablock_adapters/lib/**`, `packages/hexablock_adapters/test/**`
- `app/lib/composition_root.dart`, `app/lib/screen_keys.dart`, `app/lib/game/**`, `app/lib/rendering/**`
- `app/test/**`
- `odd/tasks/0024-drag-and-drop.md`, `AI_USAGE.md`

## Tasks

- [x] **T1** (S3, S4) Document `FIT-8` and update `FIT-2`, `FIT-4`, `FIT-5` in `docs/game-rules.md`.
- [x] **T2** (S1, S3, S4) TDD `RelocateFitPiece`, signed `RotateFitPiece`, `GameEngine.accepts`, and `LinesState.canPlace` in `hexablock_engine`.
- [x] **T3** (S1, S3, S4, S6) TDD `CanApplyMoveUseCase`, `GameSession.accepts`, `PlayerIntent.rotate(slot, [steps])`, `PieceView` flags, `FitPresenter`, `drop_anchor.dart`, and `GameViewModel` queries.
- [x] **T4** (S1, S6) Add preview tokens in `docs/ui/tokens.json`, regenerate UI constants, and update `docs/diagrams/class-model.json` and generated views.
- [x] **T5** (S1, S2, S3, S4, S5, S6) Write failing widget test for 3-piece Lines drag placement, implement `DraggedPiece`, live preview shading, magnet snap, return animations, and full Fit tray in `app/`, and add drag widget tests.
- [x] **T6** Merge `origin/main`, renumber ODD task to `0024`, run all verification gates, update `AI_USAGE.md`, push, and open draft PR targeting `main`.

## Verification

Commands, run exactly as written:

```bash
dart format --output=none --set-exit-if-changed .
flutter analyze --fatal-infos
node tool/run-tests.mjs
node tool/check-architecture.mjs
node tool/check-test-names.mjs
node tool/generate-ui.mjs --check
node tool/check-coverage.mjs
node tool/class-model/generate.mjs --check
```

| Spec | Evidence | Verdict |
|---|---|---|
| S1 | `DraggedPiece` (`app/lib/game/dragged_piece.dart`), `HexBoardRenderer.paintPreview` (`drop-valid`/`drop-invalid` tokens), `dropMiddleCell`/`dropFootprint` over `ITopology`, `GameEngine.accepts` → `GameSession.accepts` → `CanApplyMoveUseCase` → `GameViewModel.pieceFitsAt`; unit tests in `game_engine_test.dart`, `gameplay_use_cases_test.dart`, `game_view_model_test.dart`, `presenters_test.dart`; widget test `should_show_floating_piece_while_dragging_and_return_when_dropped_off_board`. | Pass |
| S2 | Widget tests `should_show_floating_piece_while_dragging_and_return_when_dropped_off_board` and `should_reject_and_animate_back_to_tray_when_piece_is_dragged_onto_occupied_cells` in `app/test/game/drag_and_drop_test.dart`. | Pass |
| S3 | `RelocateFitPiece` and `FitState.canRelocate`/`withRelocated` in `packages/hexablock_engine/lib/src/variants/hexa_fit/`; unit tests in `hexa_fit_game_test.dart`, `fit_state_test.dart`, `presenters_test.dart`; widget tests `should_relocate_placed_piece_in_one_move_and_undo_in_one_step_when_dragged_in_hexa_fit`, `should_keep_position_without_counting_move_when_placed_piece_is_dropped_where_it_does_not_fit`, and `should_remove_placed_piece_to_tray_in_one_move_when_dragged_off_board_onto_tray`. | Pass |
| S4 | `FitPresenter.present` returns all `state.pieces` with `isPlaced` and `canRotate`; `_PieceTile` attenuates placed pieces (`opacity: 0.3`) and renders two 48×48 dp `IconButton`s (`trayRotateLeft`, `trayRotateRight`); widget test `should_show_all_level_pieces_and_rotate_left_and_right_when_playing_hexa_fit` checks 48 dp minimum size and disabled state when placed. | Pass |
| S5 | Widget test `should_place_all_three_pieces_and_refill_tray_when_dragged_in_hexa_lines` (verified RED before UI drag implementation, GREEN after, and deterministic via `FixedClock` in `AppTestApi`); engine test `should_place_a_piece_near_the_edge_when_its_cells_fit_even_if_its_origin_is_off_board`. | Pass |
| S6 | `node tool/check-architecture.mjs` passes (4 of 4 rules); `GameScreen` branches only on `SessionView.trayUse`, `PieceView.isPlaced`/`canRotate`, and `GameViewModel` queries (`pieceFitsAt`, `canLiftPieceAt`). | Pass |

## Open questions

- Confirm UX tuning parameters on physical devices during the visual redesign pass:
  1. Upward finger-lift offset (`44 dp` in `_GameScreenState._fingerLift`).
  2. Short magnetic snap radius (`1.45 * cellSize`, strictly below adjacent hex center spacing `sqrt(3) * cellSize`).
  3. Attenuating placed pieces in the Hexa Fit tray at `0.3` opacity (keeping slot positions stable) vs hiding them completely (both allowed by the prompt).

## Next step

Restyle `DraggedPiece` (`app/lib/game/dragged_piece.dart`) when the visual redesign branch lands.

## Log

- 2026-12-08 00:46 — Eduard Velasco (prompt, `N3-arrastrar-y-bandeja.md` + `00-comun.md`): requested drag-and-drop placement with finger offset, magnetic snap, real-time valid/invalid board shading from design tokens, animated bounce-back, atomic Hexa Fit relocation (`FIT-8`, 1 move, single-step undo/redo, 0 moves on invalid bounce-back, 1 move on drag-off removal), full scrollable Hexa Fit tray with left/right 60° rotation buttons, reproduction and verification of the 3-piece Hexa Lines tray issue, accessible tap fallback, isolated dragged-piece widget, and unit + drag widget tests.
- 2026-12-08 14:15 — Verification (RED → GREEN): wrote `app/test/game/drag_and_drop_test.dart` first and confirmed RED (`PUNTAJE` remained `0` on drag before UI drag handlers existed), then implemented `DraggedPiece`, `HexBoardRenderer.paintPreview`, and `GameScreen` drag-and-drop + full Fit tray and verified GREEN across all widget tests. Injecting `FixedClock` into `AppTestApi` eliminated non-determinism from `SystemClock` seeding in Hexa Lines widget tests.
- 2026-12-08 14:53 — Eduard Velasco (prompt): "Aviso: toda la pila de PR ya está fusionada en main. Tu rama ya no debe partir de fix/place-pieces: 1. Haz git merge origin/main en tu rama (sin rebase). Resuelve conflictos conservando todas las entradas de AI_USAGE.md y el código que ya está en main (allí entraron correcciones en FitState, en la bandeja y en dropAnchor; adapta tu trabajo a ellas, no las deshagas). 2. Renumera tu tarea ODD: odd/tasks/0021-drag-and-drop.md pasa a 0024 (actualiza toda referencia). En main ya existen 0021 y 0022; la 0023 y la 0025 son de otras ramas. 3. Corre todos los chequeos (flutter analyze, tests, check-architecture, generate-ui --check, check-coverage, class-model --check) y haz push. 4. Abre o reapunta tu PR contra main (borrador), con las preguntas abiertas para Eduard en la descripción."
- 2026-12-08 15:19 — Merged `origin/main` without rebase (`04db547`), preserving `FitState` transition invariants, topology-generic `dropAnchor(ITopology, ...)`, `SessionView.trayUse` / `hintKeys`, and all `AI_USAGE.md` entries; adapted `dropMiddleCell` and `dropFootprint` to `ITopology`, adapted `GameScreen` to `TrayUse`, and renumbered this task document to `0024-drag-and-drop.md`.
- 2026-12-08 — Review before the merge (Claude Code, Claude Sonnet 5.5). Proved FIT-8 with tests: relocation counts 1 move and undoes and redoes in one step; an overlapping or off-figure target is refused and counts nothing; releasing away from the figure or over the tray removes the piece for 1 move. Fixed: (1) `anyPieceFits` tries every origin that puts a piece cell on the board; (2) the board drag starts from the pointer-down point; (3) a cancelled pointer discards the drag; (4) the screen receives `ITopology` and `IBoardRenderer` from `CompositionRoot`, and `check-architecture` enforces it. Verdict: PASS after the fixes.
