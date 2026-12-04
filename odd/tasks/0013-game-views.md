# 0013 — Game views, presenters, hex renderer and a playable preview (E4 and E5, part 2)

- **Status:** Verifying
- **Owner:** Valentina Maza
- **Branch / PR:** `feat/game-views` · #<n>
- **Requirements:** FR-03, FR-18, FR-41, FR-42, FR-44, FR-51, FR-54, C-14, C-20, C-22, C-31, NFR-01, NFR-02
- **ADRs:** 0003, 0004 (grid topology), 0010

## Objective

Hexa Fit and Hexa Sort can be played on the phone: the board is drawn as hexagons, taps become moves, and the header shows the moves, the goals, the score and the time.

## Problem

#36 and #37 bring the rules. The game session of E2 (`GameSession`, the game use cases, `GameViewModel`, `GameScreen`) does not exist yet, and the milestone of 2026-12-04 asks for a working version.

## Scope

- **In scope:**
  - Application (`session/`, `ports/output/`): `Gesture`, `PlayerIntent`, `CellView`, `BoardView`, `PieceView`, `SessionView` and `StatLine`, and the port `IVariantPresenter`, as the model of #30 draws them.
  - Adapters: `SortPresenter` and `FitPresenter`.
  - App: `IBoardRenderer` and `HexBoardRenderer` (pointy hexagons, layers, labels and the symbols of FR-18), `BoardPalette`, `SystemClock`.
  - **Scaffolding**, to be replaced by E2: `PreviewGame` (`EnginePreviewGame`) and `PreviewScreen`, which play level 1 of Fit and Sort through the engine and the presenters. The composition root opens them from the game cards.
- **Also in scope (2026-12-03):** the level select of Fit (15 levels) and Sort (10 levels), the end-of-level panel (stars of a win, next level, retry, levels) and the pause menu in the game (resume, restart, quit).
- **Out of scope:** `GameSession`, `IPlayableSession`, the game use cases, `GameViewModel`, `GameScreen` (E2); saving progress, locks and stars on the level select (progress repository, E7); the sounds.

## Specs

- **S1** (C-20): `PlayerIntent` keeps the values of each gesture and refuses a negative slot or direction.
- **S2** (FR-51): `SortPresenter` turns a tap into a placement and presents the stacks bottom to top with the size of the top block, the offered stack and the goals, score and moves.
- **S3** (FR-41, FR-42): `FitPresenter` turns drop, rotate and lift into place, rotate and remove; it presents the covered cells by piece and the free pieces in their orientation; a lift on an empty cell is refused by the rules.
- **S4** (ADR-0004): `HexBoardRenderer` finds each cell from its centre, misses outside the board, and maps a swipe to one of the six directions of `HexTopology`.
- **S5** (FR-03, FR-04): From the home screen, a level game opens its level select; level 1 of Sort places the first stack with a tap in the middle (1 move); a Fit level opens with 0 moves.
- **S6** (FIT-3, SORT-7): A won level shows its stars, Next level (except on the last), Retry and Levels; a lost level shows Board full, Retry level and Levels.
- **S7**: Pause opens the pause menu; Quit returns to the level select and Restart starts the level again.

## Allowed edit surfaces

- `packages/hexablock_application/lib/**` (session and the presenter port), `packages/hexablock_application/test/session/**`
- `packages/hexablock_adapters/lib/src/variants/**/{sort,fit}_presenter.dart`, `packages/hexablock_adapters/lib/hexablock_adapters.dart`, `packages/hexablock_adapters/test/variants/**`
- `app/lib/{rendering,game}/**`, `app/lib/platform/system_clock.dart`, `app/lib/composition_root.dart`, `app/lib/hexablock_app.dart`, `app/lib/screen_keys.dart`, `app/test/**`
- `odd/tasks/0013-game-views.md`, `AI_USAGE.md`

## Tasks

- [x] **T1** (S1) The neutral views and `PlayerIntent`.
- [x] **T2** (S2, S3) The two presenters.
- [x] **T3** (S4) The hex renderer and the palette.
- [x] **T4** (S5) The preview game and screen, wired in the composition root.
- [x] **T5** `log-ai-usage` entry.
- [x] **T6** (S5–S7) Level select, end-of-level panel and pause menu.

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
| S1 | `player_intent_test.dart`, `session_view_test.dart` | Pass |
| S2, S3 | `presenters_test.dart` | Pass |
| S4 | `hex_board_renderer_test.dart` | CI |
| S5, S7 | `preview_screen_test.dart` | CI |
| S6 | In the simulator | Manual |

## Open questions

1. **Who replaces the scaffolding.** When E2 brings `GameSession` and `GameScreen`, the composition root registers `HexaFitModule` and `HexaSortModule` with these presenters and the renderer, and `PreviewGame` and `PreviewScreen` are deleted. Proposal: Valentina writes the two modules on top of E2's session.

## Next step

Move the level select and the panels onto `GameScreen` and the progress of E7 when they exist: locks, saved stars and the best result.

## Log

- 2026-12-02 — Valentina Maza (verbatim): "aja y esto q propones, hagamoslo de una vez no??"
- 2026-12-02 — Valentina Maza with Claude: the neutral views and the presenter port as #30 draws them, the two presenters, the hex renderer, and a preview that plays level 1 of each game from the home screen. The Flutter code was analyzed in the workspace against the Flutter 3.47.8 sources; the widget tests run in CI.
- 2026-12-03 — Valentina Maza (verbatim): "hola"
- 2026-12-03 — Valentina Maza with Claude: no game session from E2 yet, so the preview grew a level select, an end-of-level panel with the stars of the progress model, and the pause menu. Every level is open until the progress repository exists.
- 2026-12-04 — Valentina Maza with Claude: #41 brought `GameSession` and `GameScreen`; the preview was deleted in task 0017.
