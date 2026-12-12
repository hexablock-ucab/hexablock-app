# 0020 — Place pieces where the player taps, the last one too

- **Status:** Verifying
- **Owner:** Valentina Maza
- **Branch / PR:** `fix/place-pieces` · on top of #44
- **Requirements:** FR-32, FR-42, FR-52
- **ADRs:** 0003

## Objective

A piece lands where the player taps, centered on that cell, and the last piece of the tray is placed by tapping the board, like the others.

## Problem

Found playing in the simulator: (1) with one piece left in Hexa Lines or Hexa Fit, tapping an empty cell did nothing, because `GameScreen` sent a tray of one as a tap, which only Hexa Sort understands; (2) a piece was anchored by its origin, one of its end cells, so it landed shifted from the tapped cell and was often refused where it looked like it fit.

## Scope

- **In scope:**
  - `GameScreen` treats the only tray piece as picked (and shows it so); the board tap drops it, or lifts a covered cell.
  - `SortPresenter` also understands the drop and lift of its offered stack.
  - `dropAnchor`: the anchor that puts the middle cell of the piece on the tapped cell; used by `LinesPresenter` and `FitPresenter`.
- **Out of scope:** a preview of where the piece would land; dragging pieces.

## Specs

- **S1** (FR-32, FR-42): The last tray piece is placed by tapping an empty cell, without picking it first.
- **S2** (FR-32, FR-42): A dropped piece covers the tapped cell with its middle cell.
- **S3** (FR-52): Hexa Sort still places its stack on the tapped cell and refuses an occupied one.

## Allowed edit surfaces

- `app/lib/game/game_screen.dart`
- `packages/hexablock_adapters/lib/src/variants/**`, `packages/hexablock_adapters/lib/hexablock_adapters.dart`, `packages/hexablock_adapters/test/variants/presenters_test.dart`
- `odd/tasks/0020-place-pieces.md`, `AI_USAGE.md`

## Tasks

- [x] **T1** (S1, S3) The lone tray piece is picked; Sort understands drop and lift.
- [x] **T2** (S2) `dropAnchor` in the Lines and Fit presenters, with tests.
- [x] **T3** `log-ai-usage` entry.

## Verification

| Spec | Evidence | Verdict |
|---|---|---|
| S1 | Manual, in the simulator; the widget tests of `playable_variants_test.dart` still tap the middle of the board | CI, manual |
| S2 | `presenters_test.dart` (`dropAnchor`, Fit drop and lift) | CI; checked with the real presenters in the workspace |
| S3 | `presenters_test.dart` (`SortPresenter gestures`) | CI |

## Open questions

1. **A preview of the landing cells** would show the player where the piece goes before tapping; it fits the mockups of the game screen and can follow.

## Log

- 2026-12-05 — Valentina Maza (verbatim, after playing in the simulator): "creo q el juego falla con el hecho de colocar las figuras, nos iempre deja cuando deberia, al final cuando es la ultima de las que te ofrece no hace nada cuando tocas una celda vacia"
- 2026-12-05 — Valentina Maza with Claude: the lone piece is picked by itself and pieces land centered on the tapped cell.
