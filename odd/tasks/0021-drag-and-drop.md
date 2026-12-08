# 0021 — Drag-and-drop piece placement, real-time preview, Fit relocation and full Fit tray

- **Status:** In progress
- **Owner:** Eduard Velasco
- **Branch / PR:** `feat/drag-and-drop` · base `fix/place-pieces`
- **Requirements:** FR-31, FR-32, FR-40, FR-41, FR-42, FR-43, FR-44, FR-45, C-20, C-22, C-23, C-25, NFR-01, NFR-07
- **ADRs:** 0003, 0004, 0007, 0010

## Objective

Enable real-time drag-and-drop with upward finger offset, magnetic snap, live valid/invalid board shading, animated bounce-back, atomic Hexa Fit piece relocation (`FIT-8`), and a full scrollable Hexa Fit tray with left/right 60° rotation buttons, while keeping `GameScreen` completely variant-agnostic.

## Problem

In Friday's playtest, tap-to-pick and tap-to-place gave the player no preview of where multi-cell pieces would land, and assignment §1.1 and FR-32 explicitly require dragging pieces onto free positions where they fit completely. In Hexa Fit, repositioning an earlier placed piece forced either two moves (remove + place) or undoing later moves, and the tray hid placed pieces and lacked left/right rotation buttons per piece. In Hexa Lines, placing all three pieces of a tray needed regression coverage and a unified tray without falling into the single-item Sort prompt.

## Scope

- **In scope:**
  - `docs/game-rules.md`: new rule `FIT-8 — Relocating a placed piece`, updated `FIT-2`, `FIT-4`, `FIT-5` and traceability table.
  - Layer 1 (`hexablock_engine`): `RelocateFitPiece`, `FitState.pieces`, `FitState.canRelocate`, `FitState.withRelocated`, signed non-zero steps in `RotateFitPiece` and `FitState.withRotated` (`±60°` each counting 1 move), `GameEngine.accepts` pure validation query, and `LinesState.canPlace` origin cleanup.
  - Layer 2 (`hexablock_application`): `IPlayableSession.accepts` / `GameSession.accepts`, `ICanApplyMoveUseCase` / `CanApplyMoveUseCase`, `PlayerIntent.rotate(slot, [steps])`, `PieceView` `isPlaced` and `canRotate` attributes.
  - Layer 3 (`hexablock_adapters`): `FitPresenter` presenting all level pieces (placed pieces marked `isPlaced`), translating `drop` of a placed piece to `RelocateFitPiece`, and passing signed rotation steps; `drop_anchor.dart` middle-cell and footprint helpers; `GameViewModel` intent-revealing fit/lift queries.
  - Layer 4 (`app/`) and `docs/ui/tokens.json`: `drop-valid`, `drop-valid-fill`, `drop-invalid`, `drop-invalid-fill` tokens (regenerated via `tool/generate-ui.mjs`); board preview shading in `HexBoardRenderer`; isolated `DraggedPiece` widget (`app/lib/game/dragged_piece.dart`); drag-and-drop from tray and from placed Fit board pieces with upward finger lift, short-radius magnetic snap to the nearest valid cell, animated return on invalid/off-board release, full scrollable Fit tray with 48 dp rotate-left and rotate-right buttons, and accessible tap fallback.
  - `docs/diagrams/class-model.json` and generated views/tables.
  - Unit tests (AAA) across engine, application, and adapters, plus widget tests with drag gestures (`tester.drag`, `timedDrag`) for placement, 3-piece Lines tray completion and refill, rejection bounce-back, Fit relocation, and Fit drag-off removal.
- **Out of scope:** Visual redesign of tile colors, backgrounds, or typography (scheduled separately; `DraggedPiece` is isolated in its own widget file for easy restyling).

## Specs

- **S1** (FR-32, FR-41, C-20): Given a tray piece in Hexa Lines or Hexa Fit, when the player drags it over the board, then the piece renders shifted above the pointer in a dedicated `DraggedPiece` widget, its landing footprint is computed from the piece's anchor with short-radius magnetic snap to the nearest valid cell, and the board shades the landing cells in real time using the `drop-valid` or `drop-invalid` design tokens according to the engine's fit query through the presenter and view model.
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
- `odd/tasks/0021-drag-and-drop.md`, `AI_USAGE.md`

## Tasks

- [x] **T1** (S3, S4) Document `FIT-8` and update `FIT-2`, `FIT-4`, `FIT-5` in `docs/game-rules.md`.
- [ ] **T2** (S1, S3, S4) TDD `RelocateFitPiece`, signed `RotateFitPiece`, `GameEngine.accepts`, and `LinesState.canPlace` in `hexablock_engine`.
- [ ] **T3** (S1, S3, S4, S6) TDD `CanApplyMoveUseCase`, `GameSession.accepts`, `PlayerIntent.rotate(slot, [steps])`, `PieceView` flags, `FitPresenter`, `drop_anchor.dart`, and `GameViewModel` queries.
- [ ] **T4** (S1, S6) Add preview tokens in `docs/ui/tokens.json`, regenerate UI constants, and update `docs/diagrams/class-model.json` and generated views.
- [ ] **T5** (S1, S2, S3, S4, S5, S6) Write failing widget test for 3-piece Lines drag placement, implement `DraggedPiece`, live preview shading, magnet snap, return animations, and full Fit tray in `app/`, and add drag widget tests.
- [ ] **T6** Run all verification gates, update `AI_USAGE.md`, commit, push, and open draft PR targeting `fix/place-pieces`.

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
| S1 | Pending | Pending |
| S2 | Pending | Pending |
| S3 | Pending | Pending |
| S4 | Pending | Pending |
| S5 | Pending | Pending |
| S6 | Pending | Pending |

## Open questions

None so far.

## Next step

Restyle `DraggedPiece` (`app/lib/game/dragged_piece.dart`) when the visual redesign branch lands.

## Log

- 2026-12-08 00:46 — Eduard Velasco (prompt, `N3-arrastrar-y-bandeja.md` + `00-comun.md`): requested drag-and-drop placement with finger offset, magnetic snap, real-time valid/invalid board shading from design tokens, animated bounce-back, atomic Hexa Fit relocation (`FIT-8`, 1 move, single-step undo/redo, 0 moves on invalid bounce-back, 1 move on drag-off removal), full scrollable Hexa Fit tray with left/right 60° rotation buttons, reproduction and verification of the 3-piece Hexa Lines tray issue, accessible tap fallback, isolated dragged-piece widget, and unit + drag widget tests.
