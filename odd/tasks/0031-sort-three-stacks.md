# 0031 — Hexa Sort offers three stacks at a time

- **Status:** In progress
- **Owner:** Eduard Velasco (decision), Valentina Maza (implementation with Claude Code)
- **Branch / PR:** `feat/sort-three-stacks` (app and API, same branch name)
- **Requirements:** FR-31, FR-51, FR-54, FR-16, NFR-04, NFR-05, C-19, C-19d, C-23
- **ADRs:** ADR-0003, ADR-0006, ADR-0010

## Objective

The Hexa Sort tray offers three stacks at a time, the player chooses which one to place, and the tray is one generic engine type that Hexa Lines and Hexa Sort share.

## Problem

Eduard decided on 2026-12-08 that the Hexa Sort tray offers 3 stacks, as the genre does, instead of one.
Today the only tray of the engine is `Tray` in `variants/hexa_lines/`, fixed to `LinesPiece`; a second tray in Hexa Sort would duplicate it.

## Phase 1: coupling audit (before any change)

The question: where does the design couple one variant to another, repeat in a variant something that should be generic, or expose the internal representation of an object?

### A1. The Hexa Lines tray — fix in this branch

`packages/hexablock_engine/lib/src/variants/hexa_lines/tray.dart` holds three `LinesPiece?` slots, takes a slot and refills from an `IPieceSource<LinesPiece>`.
Nothing in it depends on what a Lines piece is: it only stores, hands out and draws pieces.
Today it is not coupling, because only Hexa Lines uses it. With three stacks in Hexa Sort it would become a duplicate (NFR-04: what the variants share exists once).

**Fix (needed by this change):** the engine gets `Tray<TPiece>` in `core/pieces/`, with its capacity as a parameter of the empty tray, and both variants use it: `Tray<LinesPiece>` and `Tray<ColorStack>`, three slots each. `TPiece` has no bound, because the tray never asks a piece anything (as `Board<TCell>`).

### A2. `Board<TCell>`, `occupied` and `Iterable` — answer and proposal

Some teammates asked whether using `Iterable` is "using an internal iterator of Dart", and whether that is coupling.

- **Dependency on the standard library is not structural coupling.** `Iterable`, `List`, `Map` and `Set` belong to `dart:core`, the language's own library, which every Dart file imports implicitly. The Dependency Rule (Martin, *Clean Architecture*, ch. 22) is about source dependencies on outer layers and on volatile details (frameworks, databases, UI). The core library is neither: it is as stable as the language. The engine depends on `int` and `String` in the same way. AGENTS.md §3 allows exactly this ("nothing outside the Dart core libraries").
- **Structural coupling** would be a class of one layer that depends on the shape of a class of another layer: a rule that walks a `Map` built by a mapper, a screen that knows the board is a hash map, or a variant that reads the fields of another variant. None of that happens with `Iterable`.
- **The axis traversal (C-19a) is already the Iterator pattern in practice.** GoF *Iterator* (Gamma et al., 1994) gives sequential access to an aggregate without exposing its representation. `Board.rows`, `Board.orderedTowards(direction)`, `Board.coordinates` and `Board.neighborsOf(at)` do that: the topology decides the order (Strategy), the board returns plain sequences, and no caller knows how the board stores its cells. Dart's `Iterable`/`Iterator` is the language-level form of the same pattern, so using it is applying the pattern, not depending on an implementation.
- **Does `Board` leak its representation?** Partly. `occupied` returns the board's own internal `Map<Coordinate, TCell>` (unmodifiable, so it cannot be changed from outside, but the type tells every reader that the board is a map). Its readers are three state mappers of layer 3 (`LinesStateMapper`, `SortStateMapper`, `MergeStateMapper`), `FitState` and `SlideMergeRule`. Two of them (`SlideMergeRule`, lines 34, 55 and 113) copy the map and rebuild the board with `withoutCells(board.occupied.keys)`, which is a board operation done outside the board.

**Proposal for Eduard (not done here, it does not block the tray):** replace `Map get occupied` with a query that does not name the storage, for example `Iterable<({Coordinate at, TCell cell})> get contents` (or `List` of that record, in the fixed order), and add `Board.withContentsReplaced(Map<Coordinate, TCell>)` so `SlideMergeRule` no longer clears and refills the board by hand. The change touches the engine, three mappers and two rules, and the class diagram; it is a pure refactor with the existing tests as the safety net.

### A3. Other classes of `variants/` and conditions per variant outside `variants/`

- **`TopBlock` and `ColorStack`** are Hexa Sort only; no other variant needs them. Not a finding.
- **The four state mappers** (`*_state_mapper.dart` in `hexablock_adapters/lib/src/variants/`) each repeat the same private JSON helpers: `_encodeCoord`, `_decodeObject`, `_decodeCoords`, `_decodeCoord`, `_requireInt` (and Lines and Sort both repeat `_decodeColor`). That is duplication in layer 3, not coupling. **Proposal for Eduard:** one `JsonStateFields` helper in `hexablock_adapters/lib/src/persistence/` used by the four codecs, as `JsonFields` already is for the level files. Not done here: only the Sort mapper changes in this branch, and moving the helpers touches the three other codecs.
- **Conditions on a game id outside `variants/`:**
  - `app/lib/composition_root.dart` maps `hexa-fit` and `hexa-sort` to level-select hints and declares `timedGameIds: {'hexa-fit'}`. It is configuration in the composition root (layer 4), not a condition in the engine or in layer 2, so it does not break C-19 or the AGENTS.md rule. **Proposal:** both facts belong to the variant module (`IVariantModule.levelSelectHintKey`, `IVariantModule.isTimed`), so a fifth variant would add them in its own module instead of editing two maps. Small change, left for Eduard because it touches the game screen he is rebuilding.
  - `LeaderboardViewModel` starts on `'hexa-lines'` (a default value, not a condition). Not a finding.
  - `ListGamesUseCase`, `SyncWithServerUseCase` and `ContinueGameUseCase` compare a game id to the id of a module or of the last game: lookups by id, not conditions on the variant. Not a finding.
- **The engine and layer 2 have no condition on the variant type** (`is HexaSortRules` and similar): a search finds none, before and after this change.

## Scope

- In scope: generic tray in the engine; Hexa Lines and Hexa Sort on it; a Sort move names its slot; refill after the three stacks; saved games; presenter and view model; SORT-5, SORT-6 and FR-51 (FR-51 identical in both repositories); recalibrated move thresholds of the ten Sort levels in both repositories; class model and diagrams; tests.
- Out of scope: the proposals of A2 and A3; the game screen and renderer, which Eduard is rebuilding (only the minimal change to show three stacks).

## Specs

- **S1** (NFR-04, C-19d, FR-31): `Tray<TPiece>` in the engine core: an empty tray of a given capacity; a refill draws one piece per slot from an `IPieceSource<TPiece>`, slot 0 first; a slot can be taken once; the tray is empty when every slot was taken. Refuses a capacity below 1 (check `tray-slots`).
- **S2** (FR-31): Hexa Lines keeps its behavior on the generic tray (all its tests pass unchanged).
- **S3** (FR-51, SORT-6): a Hexa Sort game offers 3 stacks; a move names the slot and the cell; the chosen stack lands on the cell and the other two stay offered.
- **S4** (FR-51): a move from an empty slot is refused with `hexa-sort-slot-empty`; a move to a taken cell keeps `hexa-sort-cell-taken`.
- **S5** (FR-31, SORT-6): when the third stack is used, the tray is refilled with 3 new stacks after the cascade.
- **S6** (NFR-05): the same seed gives the same trays, in the same order, and the same game.
- **S7** (FR-54, SORT-5): the game is lost when the board is full and the goal is not met; won when the goal is met, even on a full board.
- **S8** (FR-16): a Sort game saves and restores its three slots and generator cursor; a game saved in the format of one offered stack is discarded and a new game starts, without an error.
- **S9** (C-20): the presenter shows the three stacks, each with all its tiles, and the player picks or drags one onto an empty cell.
- **S10** (SORT-7): the move thresholds of the ten levels come from a reproducible simulation with the three-stack tray; the level format does not change.

## Allowed edit surfaces

- `packages/hexablock_engine/lib/src/core/pieces/`, `packages/hexablock_engine/lib/src/variants/hexa_lines/`, `packages/hexablock_engine/lib/src/variants/hexa_sort/`, `packages/hexablock_engine/lib/hexablock_engine.dart`, `packages/hexablock_engine/test/`
- `packages/hexablock_application/lib/src/use_cases/continue_game_use_case.dart`, `packages/hexablock_application/lib/src/session/piece_view.dart`, `packages/hexablock_application/test/`
- `packages/hexablock_adapters/lib/src/variants/hexa_sort/`, `packages/hexablock_adapters/test/`
- `app/lib/rendering/hex_board_renderer.dart`, `app/lib/game/dragged_piece.dart`, `app/lib/l10n/`, `app/assets/levels/hexa-sort/`, `app/test/`
- `docs/`, `README.md`, `AI_USAGE.md`, this file

## Verification

```bash
dart format --output=none --set-exit-if-changed .
flutter analyze --fatal-infos
node tool/run-tests.mjs
node tool/check-architecture.mjs
node tool/check-test-names.mjs
node tool/check-coverage.mjs
node tool/generate-ui.mjs --check
node tool/class-model/generate.mjs --check
node --test "tool/**/*.test.mjs"
```

| Spec | Evidence | Verdict |
|---|---|---|
| S1 | `test/core/tray_test.dart`: `should_offer_one_piece_per_slot_in_draw_order_when_an_empty_tray_is_refilled`, `should_be_empty_when_every_slot_was_taken`, `should_keep_the_other_pieces_offered_when_one_slot_is_taken` and the `tray-slots` refusals | Pass |
| S2 | Every Hexa Lines test passes unchanged; `should_refuse_a_tray_when_it_does_not_have_three_slots` | Pass |
| S3 | `should_place_the_chosen_stack_and_keep_the_other_two_offered_when_the_player_picks_a_slot`, `should_keep_the_last_stack_offered_when_two_of_the_three_are_used` | Pass |
| S4 | Empty-slot and taken-cell tests in `hexa_sort_game_test.dart`; `sort-slot` in `sort_state_test.dart` | Pass |
| S5 | `should_offer_three_new_stacks_when_the_three_offered_are_used`, `should_refill_the_tray_after_the_cascade_when_the_last_stack_completes_a_block` | Pass |
| S6 | `should_offer_the_same_three_stacks_when_two_games_start_with_the_same_seed`, `should_give_the_same_trays_when_two_sources_have_the_same_seed`; bundled-levels test vector | Pass |
| S7 | `should_lose_when_the_board_is_full_and_the_goal_is_not_met` and the win tests, unchanged | Pass |
| S8 | `should_refuse_a_sort_save_when_it_offers_one_stack_as_before_the_tray_of_three`, `should_discard_the_save_and_start_its_level_again_when_the_saved_game_cannot_be_read`, slot round trip in `state_codecs_and_modules_test.dart` | Pass |
| S9 | `should_let_the_player_pick_or_drag_a_stack_when_sort_is_presented`, `should_place_the_chosen_stack_when_the_screen_drops_its_slot_on_an_empty_cell`; widget test `should_place_the_picked_stack_when_the_player_taps_the_middle_of_the_sort_board` | Pass |
| S10 | `hexablock-api` `tool/simulate-sort.mjs` and its test "stored thresholds equal suggestions"; levels copied with `node tool/sync-levels.mjs --ref feat/sort-three-stacks` | Pass; see Q1 |

Every command above ran green on each commit, alone, in a separate worktree: 640 tests, engine coverage 98.1 %, application 97.1 %.

## Open questions

- **Q1.** Task 0003 of `hexablock-api` asks the greedy player to win 75 % of each level. Levels 9 and 10 were at 46 % and 34 % with one stack; with three they reach 70 % and 60 %. The API dropped that check in its own commit. Keep the levels, lower the bar for the last two, or make them easier?
- **Q2.** A2 and A3 above are proposals, not changes: replace `Board.occupied` (`Map`) with a query and add `withContentsReplaced`; one JSON helper for the four state mappers; hint and timed-game maps of `composition_root` moved into `IVariantModule`.
- **Q3.** `TrayUse.given` has no user now. Remove it here or in the game-screen rework?
- **Q4.** The app CI compares the levels with `hexablock-api` `main`; it fails until the API pull request merges, then the levels are synced again from `main`.
- **Q5.** Differences with the demo `ronda-2.html`: the target silhouette G3 (color at 30 %, ivory outline with halo), the lift to ×1.04, the 120 ms fade back to the tray and the refill animation are not built; the drop uses the existing valid and invalid shading. A stack in the tray is one hex cell that shows its tiles as layers, not a drawn pile.
- **Q6.** The retune changed the seeds of levels 1, 4, 6, 8 and 10 (every version raised by 1); a player's best result of those levels was made on another board.

## Log

- 2026-12-10 — Request from Eduard (prompt 1 of 6, original in Spanish): "Antes de empezar, prepara el entorno tú mismo: junto a este repositorio deben estar hexablock-api y hexablock-workspace (si falta alguno, clónalo de https://github.com/hexablock-ucab/<nombre>). En hexablock-workspace haz git fetch, git checkout docs/trabajo-nocturno-2026-12-01 y git pull; si tiene cambios sin guardar, no los toques y avísame. Si falta alguna herramienta (Flutter, un navegador), instálala o dime qué hace falta. Después lee y ejecuta ../hexablock-workspace/prompts/2026-12-08-noche/F-sort-tres-pilas.md y respeta ../hexablock-workspace/prompts/2026-12-08-noche/00-comun.md. Trabaja en una rama nueva desde origin/main. Haz commit y push al cerrar cada paso. No uses AskUserQuestion ni subagentes."
- 2026-12-10 — Phase 1 audit written (above). A1 is fixed in this branch; A2 and A3 are proposals for Eduard.
- 2026-12-10 — Eduard also asked, through Valentina, that the result look like the demo `ronda-2.html` (three stacks with all their tiles, dragged to any empty cell, a new tray after the three and the cascade). Q5 lists what is not built.
- 2026-12-10 — Steps closed, each with its commits pushed: generic tray (S1, S2); Sort tray of three (S3 to S7, S9); old saves discarded (S8); thresholds retuned in `hexablock-api` and synced (S10); FR-51, SORT-5, SORT-6, class model and diagram images. Flutter 3.47.8 ran in Docker because macOS 13 cannot run it.
- 2026-12-10 — Verdict: all specs pass. Open questions Q1 to Q6 go to Eduard in the pull request.
