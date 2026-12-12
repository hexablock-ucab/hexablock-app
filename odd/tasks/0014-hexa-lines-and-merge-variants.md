# 0014 — Hexa Lines and Hexa Merge variants and presenters (E3 and E6, part 1)

- **Status:** Ready for review
- **Owner:** Eduard Velasco
- **Branch / PR:** `feat/lines-and-merge` · #<n>
- **Requirements:** FR-03, FR-05, FR-09, FR-16, FR-30 to FR-37, FR-60 to FR-67, C-06, C-11a, C-19, C-19a to C-19f, C-20, C-21, C-23a, C-23b, C-23d to C-23g, C-32, C-33, NFR-01, NFR-03, NFR-04, NFR-05
- **ADRs:** 0003 (one package per layer), 0004 (grid topology), 0006 (board builder), 0010 (client without value objects), 0011 (seeded generator as an adapter)
- **Game rules:** LINES-1 to LINES-7, MERGE-1 to MERGE-4, SCORE-2, RANK-1

## Objective

Hexa Lines and Hexa Merge play end-to-end on the generic engine of #34 and expose their neutral views and intent mappings through `LinesPresenter` and `MergePresenter`, without adding a single variant-coupled line to `packages/hexablock_engine/lib/src/core/`.

## Problem

PR #34 closed the generic engine (`core/`: `GameEngine`, `Board`, `LineClearRule`, `SlideMergeRule`, `IMergeable`, `SnapshotHistory`, `SeededPieceSource`, `HighScoreProgress`), and PRs #36–#38 brought Hexa Sort, Hexa Fit and their presenters. Hexa Lines and Hexa Merge still have neither their domain classes in `packages/hexablock_engine/lib/src/variants/{hexa_lines,hexa_merge}/` nor their presenters in `packages/hexablock_adapters/lib/src/variants/{hexa_lines,hexa_merge}/`.

## Scope

- **In scope:**
  - `packages/hexablock_engine/lib/src/variants/hexa_lines/`: `LinesMove`, `TrayRefill`, `LinesPiece`, `CatalogRecipe`, `Tray`, `LinesState`, `LinesScoringPolicy`, `LinesCleared`, `HexaLinesRules`, `HexaLinesEngine` (`typedef`), `HexaLinesFactory`, exported in `hexablock_engine.dart`.
  - `packages/hexablock_adapters/lib/src/variants/hexa_lines/`: `LinesPresenter`, exported in `hexablock_adapters.dart`.
  - `packages/hexablock_engine/lib/src/variants/hexa_merge/`: `MergeMove`, `NumberTile` (`implements IMergeable<NumberTile>`), `TileSpawn`, `TileSpawnRecipe`, `MergeSnapshot` (`part of 'merge_state.dart'`), `MergeState` (`implements ISnapshotable<MergeState, MergeSnapshot>`), `MergeScoringPolicy`, `TilesMerged`, `TileSpawned`, `TargetReached`, `HexaMergeRules`, `HexaMergeEngine` (`typedef`), `HexaMergeFactory`, exported in `hexablock_engine.dart`.
  - `packages/hexablock_adapters/lib/src/variants/hexa_merge/`: `MergePresenter`, exported in `hexablock_adapters.dart`.
  - Unit tests in strict TDD (RED → GREEN → REFACTOR, `should_<result>_when_<condition>`, 3-block AAA with a single Act, Testing API + Object Mother).
  - `README.md` (*Generic Engine*, *Design Patterns*, *SOLID Principles* links/excerpts for the concrete variants) and `AI_USAGE.md`.
- **Out of scope (waits for `GameSession` / `IStateCodec` in E2 and E7):** `HexaLinesModule`, `AssetLinesCatalog`, `LinesStateMapper`, `HexaMergeModule`, `MergeStateMapper`, and wiring on `GameScreen`.

## Specs

### Hexa Lines

- **S1** (FR-31, LINES-4, LINES-5, LINES-7, C-32): `LinesPiece` keeps a `Shape` of 1 to 5 cells and a `TileColor` without rotating, and refuses a shape of more than 5 cells with `InvalidValueError` (`lines-piece-size`). `CatalogRecipe` refuses an empty catalog (`catalog-empty`) and draws entries uniformly from an `IRandomSource`. `Tray` enforces exactly 3 slots (`tray-slots`), leaves taken slots empty until all 3 are used, and `refilled` draws 3 new pieces in order.
- **S2** (FR-32, LINES-7, C-32): `LinesState` checks its creation invariants (`score >= 0`, `streak >= 0`, `0 <= cellsPlacedLastMove <= 5`, `linesClearedLastMove >= 0`). `HexaLinesRules.validate` accepts a `LinesMove` when the slot holds a piece and every cell of `piece.cellsAt(at)` is on the board and empty, placing the piece's `TileColor` with no gravity; otherwise it refuses with reason `'hexa-lines-does-not-fit'` and changes nothing.
- **S3** (FR-33, LINES-1, LINES-2, LINES-7, C-06, C-23b): Completing one or more rows along any of the topology's 3 axes (short edge rows included, regardless of tile colors) clears every completed row simultaneously through `LineClearRule<TileColor>`, clears crossing cells once while counting every completed line toward `L`, and publishes `LinesCleared` (`kind == 'lines-cleared'`) only when at least one line clears.
- **S4** (FR-34, FR-05, LINES-3): `LinesScoringPolicy` awards `cellsPlaced + 10 * L * L * streak` points per move, where `streak` increments on consecutive line-clearing moves and resets to `0` on a move that clears no line (exact `LINES-3` four-move sequence totals `12 + 183 + 4 + 41 = 240`).
- **S5** (FR-30, FR-31, FR-35, FR-36, FR-37, LINES-6, RANK-1, NFR-05, C-21): `HexaLinesFactory` builds a regular board of configured radius (`4` -> 61 hex cells), `HexaLinesRules`, initial `LinesState` with 3 drawn pieces from a seeded `SeededPieceSource`, `CapabilitySet.none()` (no undo), and `HighScoreProgress`. Taking the 3rd piece refills the tray; when no offered piece fits anywhere on the board, `evaluate` returns `GameEnd.lost` with `outcomeOf` reporting `'score'`. Two games with the same seed and moves produce identical trays, boards, and scores.
- **S6** (C-20, FR-32, FR-34): `LinesPresenter` understands only `Gesture.drop`, converts it to `LinesMove`, and presents occupied board cells by color name, remaining tray pieces with their slot, cells and color name, and `'statScore'` and `'statStreak'` statistics.

### Hexa Merge

- **S7** (FR-60, FR-62, C-19a, C-19f, C-32, ADR-0010): `NumberTile` implements `IMergeable<NumberTile>`, refuses any value that is not a power of 2 at least 2 (`tile-value`), merges only with an equal `NumberTile` into double its value, and reports `reaches(target)` when `value >= target.value`. `TileSpawn` refuses values other than 2 or 4 (`spawn-tile`) or a `slotDraw` outside `0 .. 2^32 - 1` (`spawn-slot-draw`) and selects `empty[slotDraw % empty.length]`. `TileSpawnRecipe` refuses `fourPerHundred` outside `0 .. 100` (`spawn-odds`) and draws a `4` with `fourPerHundred` chances in 100, else `2`, plus a raw slot draw.
- **S8** (FR-61, FR-62, FR-63, MERGE-2, MERGE-3, C-23b): `MergeState.start` spawns 2 initial tiles on an empty board. `HexaMergeRules.validate` accepts a `MergeMove` only when `0 <= direction < board.directionCount` and `SlideMergeRule.changes` is true; otherwise it refuses with `'hexa-merge-nothing-moves'`, spawns no tile, and preserves any existing undo snapshot. On a valid swipe, tiles compact toward `direction`, equal neighbors merge once per tile starting nearest the edge (`2, 2, 4 -> _, 4, 4` and `2, 2, 2 -> _, 2, 4`), one new tile spawns in an empty cell, `TilesMerged` (`'tiles-merged'`) is emitted when merges occurred, and `TileSpawned` (`'tile-spawned'`) is emitted at the spawned cell.
- **S9** (FR-65, SCORE-2): `MergeScoringPolicy` awards the sum of the values produced by every merge in that move; newly spawned tiles add 0 points.
- **S10** (FR-64, FR-67, MERGE-1, RANK-1): Merging into the target tile (`2048`) sets `targetReached = true`, emits `TargetReached` (`'target-reached'`) on the first occurrence only, and leaves the game in `PhaseKind.playing` so play continues. Only when `SlideMergeRule.canSlide` is false does `evaluate` return `GameEnd.lost` with `outcomeOf` reporting `'score'` for `HighScoreProgress`.
- **S11** (FR-66, MERGE-4, SCORE-2, NFR-05, C-21): `HexaMergeFactory` configures `SnapshotHistory<MergeState, MergeSnapshot>` with limit `1` (undo 1 move, no redo, no timer). Undoing restores the board, score, `IPieceSource` cursor, and `targetReached` flag: a second consecutive undo returns `false`, repeating the undone swipe spawns the exact same tile in the exact same cell, and undoing the move that first created `2048` clears `targetReached` so reaching `2048` again emits `TargetReached` again. Two games with the same seed and swipes produce identical boards and scores.
- **S12** (C-20, FR-61, FR-64, FR-65): `MergePresenter` understands only `Gesture.swipe`, converts it to `MergeMove`, and presents occupied cells with `'merge-<value>'` fills and `'<value>'` labels, an empty tray, `'statScore'`, and the `'mergeTarget'` notice when `state.targetReached` is true.

### Architecture and Quality

- **S13** (NFR-01, C-20): `git diff origin/feat/engine-core -- packages/hexablock_engine/lib/src/core` is completely empty (zero variant-coupled edits in `core/`), coverage in `packages/hexablock_engine` and `packages/hexablock_application` exceeds 90%, and every local CI check exits 0.

## Allowed edit surfaces

- `packages/hexablock_engine/lib/hexablock_engine.dart`
- `packages/hexablock_engine/lib/src/variants/hexa_lines/**`
- `packages/hexablock_engine/lib/src/variants/hexa_merge/**`
- `packages/hexablock_engine/test/support/**`
- `packages/hexablock_engine/test/variants/hexa_lines/**`
- `packages/hexablock_engine/test/variants/hexa_merge/**`
- `packages/hexablock_adapters/lib/hexablock_adapters.dart`
- `packages/hexablock_adapters/lib/src/variants/hexa_lines/lines_presenter.dart`
- `packages/hexablock_adapters/lib/src/variants/hexa_merge/merge_presenter.dart`
- `packages/hexablock_adapters/test/support/**`
- `packages/hexablock_adapters/test/variants/**`
- `odd/tasks/0014-hexa-lines-and-merge-variants.md`
- `README.md`
- `AI_USAGE.md`

## Tasks

- [x] **T1** (S1–S5) Implement Hexa Lines domain (`variants/hexa_lines/`) test-first with `LinesMother` and `LinesTestApi`.
- [x] **T2** (S6) Implement `LinesPresenter` test-first in `hexablock_adapters`.
- [x] **T3** (S7–S11) Implement Hexa Merge domain (`variants/hexa_merge/`) test-first with `MergeMother` and `MergeTestApi`.
- [x] **T4** (S12) Implement `MergePresenter` test-first in `hexablock_adapters`.
- [x] **T5** (S13) Verify empty diff in `core/`, >90% coverage, update `README.md` and `AI_USAGE.md`, and pass full `ci-local`.
- [x] **T6** Push `feat/lines-and-merge` and open PR targeting `feat/how-to-play` without merging.

## Verification

```bash
dart format --output=none --set-exit-if-changed .
flutter analyze --fatal-infos --fatal-warnings
node tool/run-tests.mjs
node tool/check-coverage.mjs
node tool/check-architecture.mjs
node tool/check-test-names.mjs
node tool/class-model/generate.mjs --check
node tool/generate-ui.mjs --check
```

| Spec | Evidence | Verdict |
|---|---|---|
| S1–S5 | `packages/hexablock_engine/test/variants/hexa_lines/` | Pass |
| S6 | `packages/hexablock_adapters/test/variants/presenters_test.dart` | Pass |
| S7–S11 | `packages/hexablock_engine/test/variants/hexa_merge/` | Pass |
| S12 | `packages/hexablock_adapters/test/variants/presenters_test.dart` | Pass |
| S13 | `git diff origin/feat/engine-core -- packages/hexablock_engine/lib/src/core` (empty) & local checks | Pass |

## Open questions

None.

## Next step

Once E2 (`GameSession`, `IPlayableSession`, `IStateCodec`) lands, add `HexaLinesModule`, `AssetLinesCatalog`, `LinesStateMapper`, `HexaMergeModule`, and `MergeStateMapper`, and register both variants in `CompositionRoot`.

## Log

- 2026-12-04 08:13 — Eduard Velasco (prompt, verbatim): "/goal Autorización total de Eduard: trabajar en este worktree (C:/Users/Usuario/Documents/Proyectos/hexablock/hexablock-app-lines-merge, rama feat/lines-and-merge ya creada desde origin/feat/how-to-play), integrar origin/feat/engine-core, editar archivos aquí, correr pruebas y análisis, hacer commits con pie \"Co-Authored-By: Gemini 4 Carbon <noreply@google.com>\", git push y abrir PR. Prohibido: fusionar PR, push a main, modificar core/ del motor para una variante (NFR-01) o invocar subagentes (invoke_subagent prohibido: haz todo en este hilo principal). W = C:/Users/Usuario/Documents/Proyectos/hexablock/hexablock-workspace. 1. Ejecuta `git fetch origin` y `git merge origin/feat/engine-core --no-edit` (resolviendo cualquier cruce a favor del modelo/motor cerrado en #34, p. ej. `bool undo()`). 2. Lee AGENTS.md, docs/game-rules.md (LINES-1..7, MERGE-1..4, SCORE-*), docs/EXTENSIBILITY.md, W/context/proyecto/ENUNCIADO_HexaBlockSuite_v1.0.md (§1.1, §1.4, §1.5, §3.1–§3.3, §7.2), extrae con un script corto de node solo las clases de hexa_lines y hexa_merge desde docs/diagrams/class-model.json, y revisa Hexa Fit, Hexa Sort, FitPresenter y SortPresenter como referencia. 3. Crea odd/tasks/0014-hexa-lines-and-merge-variants.md con specs S# trazadas a requisitos. 4. En TDD estricto (RED → GREEN → REFACTOR, nombres should_<result>_when_<condition>, 3 bloques AAA con un solo Act, Testing API + Object Mother): a) Implementa Hexa Lines completo en packages/hexablock_engine/lib/src/variants/hexa_lines/ y LinesPresenter en packages/hexablock_adapters/lib/src/variants/hexa_lines/ siguiendo exactamente class-model.json y LINES-1..7. b) Implementa Hexa Merge completo en packages/hexablock_engine/lib/src/variants/hexa_merge/ (NumberTile implements IMergeable<NumberTile>) y MergePresenter en packages/hexablock_adapters/lib/src/variants/hexa_merge/ siguiendo exactamente class-model.json y MERGE-1..4 (incluyendo deshacer 1 movimiento con Memento restaurando tablero, puntaje, semilla/azar y aviso de 2048). c) Verifica que `git diff origin/feat/engine-core -- packages/hexablock_engine/lib/src/core` no añada ni una línea acoplada a una variante (NFR-01) y que la cobertura supere el 90%. 5. Actualiza las secciones correspondientes de README.md (.claude/skills/document-pattern/SKILL.md) y AI_USAGE.md (.claude/skills/log-ai-usage/SKILL.md, declarando Google Antigravity — Gemini 4 Carbon High), corre completo .claude/skills/ci-local/SKILL.md hasta dejar 0 errores, haz `git push -u origin feat/lines-and-merge` y abre PR hacia `feat/how-to-play`. No fusiones."
- 2026-12-04 08:17 — Eduard Velasco with Google Antigravity (Gemini 4 Carbon High): Merged `origin/feat/engine-core` into `feat/lines-and-merge`, keeping both branches' `AI_USAGE.md` entries and verifying `flutter analyze --fatal-infos` and `node tool/class-model/generate.mjs --check` with 0 issues (`8bc403d`).
- 2026-12-04 13:18 — Eduard Velasco with Google Antigravity (Gemini 4 Neon): Documented Hexa Lines and Hexa Merge (variants, rules, presenters) in `README.md`, logged Gemini 4 Neon and Claude Sonnet in `AI_USAGE.md`, verified empty `core/` diff, class-model check, formatting, and static analysis, and prepared PR targeting `feat/how-to-play`.
