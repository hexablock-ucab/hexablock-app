# 0011 — Hexa Sort rules on the engine (E5, part 1)

- **Status:** Verifying
- **Owner:** Valentina Maza
- **Branch / PR:** `feat/hexa-sort` · #<n>
- **Requirements:** FR-50 to FR-56, SCORE-1, C-19, C-19a, C-19c, C-19e, C-23a, NFR-05
- **ADRs:** 0003 (one package per layer), 0010 (client without value objects), 0011 (generator as an adapter)
- **Game rules:** SORT-1 to SORT-8, RANK-1

## Objective

Hexa Sort plays on the generic engine of #34: a stack from the tray goes on an empty cell, the cascade moves and removes blocks, the score and the goals grow, and the game is won or lost as SORT-5 says.

## Problem

#32 gives the level, the stacks and the tray. Nothing turns a placement into a new state, and the engine has no Hexa Sort rules, factory or progress model. The game session, the presenter and the screen (part 2) need these first.

## Scope

- **In scope (`hexablock_engine`, `variants/hexa_sort`):** `SortMove`, `SortState`, `CascadeTransferRule` and `Cascade`, `StackTransferred` and `BlockRemoved`, `HexaSortRules`, `HexaSortEngine`, `SortScoringPolicy`, `SortLevelProgress`, `HexaSortFactory`, and their tests.
- **Out of scope (part 2):** `HexaSortModule`, `SortPresenter` and the game screen. They need the game session of the application layer (`IVariantModule.startSession`, `IPlayableSession`, `GameSession`), which E2 brings.

## Specs

- **S1** (SORT-1): Given two neighbors with top blocks of the same color, when the cascade runs, then the smaller block moves onto the larger one.
- **S2** (SORT-2): Given two equal blocks, when one of the stacks is the one changed last, then the block moves onto it; otherwise onto the lower cell in the fixed order.
- **S3** (SORT-3): Given several eligible pairs, when one touches the stack changed last, then it runs first, the one whose other cell is lowest; the cascade repeats until nothing moves.
- **S4** (SORT-4, SCORE-1): Given a top block that reaches 10 or more tiles, when the transfer ends, then the whole block is removed, counts one goal and scores 10 points per tile; the tiles below stay and the cascade goes on.
- **S5** (FR-51): Given a cell that holds a stack, when the player places there, then the move is refused with `hexa-sort-cell-taken`. Given an empty cell, the move counts, the stack lands there and the tray offers the next one.
- **S6** (SORT-5): Given the goal met, the game is won even with a full board; given a full board and the goal not met, it is lost.
- **S7** (SORT-6, NFR-05): Given the same level and the same moves, when the game is played twice, then both end on the same board, score and offered stack.
- **S8** (SORT-7, RANK-1): Only a won game earns a result, with the stars of the level, the moves and the score; a result is better by stars, then fewer moves, then the earlier date. A date that is not UTC is refused.

## Allowed edit surfaces

- `packages/hexablock_engine/lib/hexablock_engine.dart` (exports)
- `packages/hexablock_engine/lib/src/variants/hexa_sort/**`
- `packages/hexablock_engine/test/variants/hexa_sort/**`, `packages/hexablock_engine/test/support/sort_mother.dart`
- `odd/tasks/0011-hexa-sort-rules.md`, `AI_USAGE.md`

## Tasks

- [x] **T1** (S1–S4) `CascadeTransferRule`, its events and its tests.
- [x] **T2** (S5, S6) `SortState`, `HexaSortRules` and `SortScoringPolicy`.
- [x] **T3** (S7) `HexaSortFactory` and the replay test through `GameAssembler`.
- [x] **T4** (S8) `SortLevelProgress`.
- [x] **T5** `log-ai-usage` entry.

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
| S1–S4 | `cascade_transfer_rule_test.dart`: seven cases, the SORT examples included | Pass |
| S5, S6 | `hexa_sort_game_test.dart`: refused cell, placed move, win on a full board, loss on a full board | Pass |
| S7 | `hexa_sort_game_test.dart`: the same five moves on two engines | Pass |
| S8 | `hexa_sort_game_test.dart`: earned results, stars, order, UTC | Pass |

## Open questions

1. **The cell of the last placement.** `HexaSortRules.resolve(state)` must start the cascade at the placed cell, but the model of `SortState` does not hold it. This code keeps it in `SortState` (`lastPlaced`), set by `withStackPlaced`. Proposal: add `-lastPlaced: Coordinate` and `+lastPlaced() : Coordinate` to the model.

## Next step

Part 2: `HexaSortModule`, `SortPresenter` and the game screen, once the game session of E2 exists.

## Log

- 2026-12-02 — Valentina Maza (verbatim): "sip todo checked, que hacemos para seguir?"
- 2026-12-02 — Valentina Maza with Claude: the rules, the cascade, the state, the factory, the scoring and the progress of Hexa Sort, on top of #32 and the engine of #34, with the tests above. One open question on the model (`lastPlaced`).
