# 0010 — Core of the generic engine

- **Status:** Ready for review
- **Owner:** Eduard Velasco (with Claude Code in T1–T8, Google Antigravity — Gemini 4 in T9)
- **Branch / PR:** `feat/engine-core` · PR #34, base `main`
- **Requirements:** C-19 (a–f), C-20, C-21, C-23 (c, d, e, f, g), C-06, C-31, C-32, NFR-01, NFR-02, NFR-03, NFR-04, NFR-05, FR-03, FR-33, FR-44, FR-45, FR-62, FR-66
- **ADRs:** ADR-0003, ADR-0004, ADR-0006, ADR-0010, ADR-0011
- **Game rules:** LINES-1, LINES-2, MERGE-2, FIT-5, FIT-6, RANK-1, LEVEL-1

## Objective

The `core/` of `hexablock_engine` and the `Mulberry32` adapter exist, follow `docs/diagrams/class-model.json` class by class and operation by operation, and are covered by behavior tests that use a test cell type of no variant.

## Problem

The model of task 0009 (#30) is final, but no engine code exists: the variants (phase 3) and the use cases cannot start until the board, the cycle, the phases, the history, the events, the piece sources, the progress model and the seeded generator exist and are tested. The model also still says that a locked level is an `InvalidValueError`; Eduard decided on 2026-12-02 that a locked level is not an invalid value.

## Scope

- In scope: every class of the model with package `hexablock_engine` and scope `generic` (the `core/` folders: geometry, board, errors, engine, rules, phases, events, capabilities, memento, random, pieces, time, progress, levels) and its named records; `Mulberry32` in `hexablock_adapters/random` with the shared test vector; the locked-level correction in `class-model.json` and `docs/domain-model.md`.
- Out of scope: the variants (`variants/<id>/`), the level builders and mappers (task 0007, #32), the use cases and services of layer 2, `SystemClock`, the screens.

## Design notes (how the model is written in Dart)

Every note follows the model; where Dart forces a choice, the choice is the one below.

1. **Queries are getters** when they take no parameter (`board.coordinates`, `engine.phase`); queries with parameters are methods (`coordinate.component(i)`, `outcome.stat(key)`). Attributes are private fields with the same name (`_state`).
2. **Library-private constructors (`~`).** `Board` and `BoardBuilder` share one library (`part`/`part of`); `Board._(…)` is the constructor of the model. No `package:meta` (the domain has no dependency).
3. **Absent values.** The model writes no `?`; the Dart code declares nullable only where the summary says a value may be absent: the capabilities of `CapabilitySet`, the `limit` of `SnapshotHistory` (absent = unlimited), the `startedAt` of `GameStopwatch` (absent = not running).
4. **`InvalidValueError(message, check)`**: both required, as the model says; every refusal names its check (`coordinate-empty`, `shape-empty`, `shape-disconnected`, `board-empty`, `board-cell`, `board-content`, `board.topology`, `L1`, `stat-key`, `stat-value`, …).
5. **Preconditions of queries** that the summary states (`cellAt` only on an occupied cell, `next()` only while not exhausted, `nextAfter` only where `hasNextAfter`, a direction out of range) raise Dart's `StateError` or `ArgumentError`: a broken precondition is a bug of the caller, not a refused value, so it is not an `InvalidValueError` and nobody catches it.
6. **Records** are `typedef`s with named fields, generic where the model is (`typedef Resolution<TState> = ({TState state, List<GameEvent> events});`).
7. **Protected constructor of `GameEvent` (`#`)**: an abstract class with a generative constructor; only subclasses can call it.
8. **File names** drop the interface prefix (`topology.dart` holds `ITopology`, as in #32).
9. **`BoardBuilder.regular(radius)`** asks the topology for its regular shape; a negative radius gives no cell, and `build()` refuses a board without cells (`board-empty`), which is how the invariant "radius >= 0" is checked at `build()` (model updated).
10. **Restore while not playing.** `GameEngine.restore` is accepted only while the phase accepts moves (domain-model §5). `IUndoable.undo()` returns `bool` (`true` only when the engine took the restore); when it does not, the history keeps the snapshot and answers `false`, and `CapabilitySet.undo()` forwards that real `bool`.

## Specs

- **S1** (C-19a, ADR-0004, C-31): Given the hexagonal topology, when a board of radius 4 is built, then it has 61 cells, 3 axes with 9 rows each (lengths 5, 6, 7, 8, 9, 8, 7, 6, 5 on each axis), every interior cell has 6 neighbors on the board, and one rotation step maps `[q, r]` to `[-r, q + r]` (six steps return the cell).
- **S2** (C-32, ADR-0010): Given a value out of range, when a coordinate, shape, board, outcome, state change, capability set, history, fixed piece source, header or catalog is created, then `InvalidValueError` names the check, and no object exists. Examples: an empty coordinate → `coordinate-empty`; two cells that do not touch → `shape-disconnected`; a content outside the board → `board-content`; a level id `hexa-fit-002` with number 3 → `L1`; an unregistered topology `square` → `board.topology`.
- **S3** (FR-33, LINES-1, LINES-2): Given a board where one piece completes a 5-cell edge row and a 9-cell row that cross at one cell, when the full rows are cleared, then two lines are reported and 13 cells become empty.
- **S4** (FR-62, MERGE-2, C-19f): Given a row that slides towards its edge, when it is compacted and its collisions merge, then `2, 2, 4` ends `_, 4, 4` and `2, 2, 2` ends `_, 2, 4`; a swipe that moves and merges nothing does not change the board, and a board where no direction changes anything cannot slide.
- **S5** (C-19c, C-20, C-23c, FR-03): Given the engine instantiated with a test cell type of no variant, when a valid move is submitted, then the engine validates, applies, resolves, evaluates and notifies one change with cause `moveApplied`, the variant's events and the phase after; an invalid move changes nothing and notifies `moveRejected` with the reason; a paused or finished game refuses moves without notifying.
- **S6** (C-19c, FIT-5, FIT-6): Given a game in play, when it is paused, resumed, won or lost, then the phase follows the table of domain-model §5 (Playing ↔ Paused, Playing → Won/Lost, terminal phases accept nothing), and each pause and resume is notified once.
- **S7** (FR-45, FR-66, C-21): Given a game with a snapshot history, when moves are undone and redone, then the state comes back as the snapshot kept it, what the snapshot leaves out stays as it is, a limited history keeps only its last snapshots, a new move clears redo, and a game without the capability answers false to undo and redo.
- **S8** (FR-44, FIT-5): Given a timed game and a fake clock, when the first move is made at t = 0, the game runs 40.6 s, is paused 30 s, resumed and won 20.7 s later, then the elapsed time is 61 s; the outcome carries it as the statistic `seconds`.
- **S9** (C-19d, NFR-05): Given a seeded piece source and a fixed piece source, when pieces are drawn, then the same seed gives the same pieces, a source restored at a cursor gives the pieces it would have given, and a fixed source is exhausted after its last piece.
- **S10** (NFR-05): Given the same seed and the same moves, when a game of the test variant is played twice, then both games end in the same board, score and phase.
- **S11** (C-19e, RANK-1, P-1): Given the high-score progress model, when an outcome becomes a result, then the result keeps the statistic `score` and the date in UTC, a higher score is better and an equal score keeps the earlier date; an outcome answers 0 for a statistic it does not measure.
- **S12** (C-20, C-21): Given a factory, when the assembler builds a new or resumed game, then it answers the engine, the capabilities that observe that engine and the progress model, without naming a variant.
- **S13** (LEVEL-1, FR-14): Given a bundled and a downloaded catalog of one game, when they merge, then the higher version of each level wins, levels are in number order, level 1 is unlocked and each level unlocks when the one before is completed.
- **S14** (NFR-05, ADR-0011, MD-10): Given `Mulberry32`, when seeded with 0 and with 1001, then its first five outputs and its state match the shared vector of domain-model §9, and the three stacks of `hexa-sort-001` (seed 1001, colors red, cyan, green, sizes 1–4) are `[red] · [cyan, red, red] · [cyan, red]` with state 3599191430.
- **S15** (C-05, NFR-01, NFR-03): `node tool/check-architecture.mjs` passes, `core/` names no variant, and line coverage of `hexablock_engine/lib` is above 90 %.
- **S16** (LEVEL-1, decision of 2026-12-02): In the model, a use case that opens a level reports a locked level in its response model, and no operation of those use cases raises `InvalidValueError` for it; `generate.mjs --check` passes.

## Allowed edit surfaces

- `packages/hexablock_engine/lib/**`, `packages/hexablock_engine/test/**`
- `packages/hexablock_adapters/lib/**`, `packages/hexablock_adapters/test/random/**`, `packages/hexablock_adapters/test/support/**`
- `docs/diagrams/class-model.json` and the files `generate.mjs` writes from it; `docs/domain-model.md` (hand-written sections); `docs/EXTENSIBILITY.md` if a name changes
- `README.md` (Generic engine, patterns), `AI_USAGE.md`, this document

## Tasks

- [x] **T1** (S1, S2) Geometry, board, errors: `Coordinate`, `ITopology`, `HexTopology`, `TopologyRegistry`, `Shape`, `TileColor`, `Board`, `BoardBuilder`, `InvalidValueError` (from #32, adapted to the model). Commit 1d9e18c.
- [x] **T2** (S3, S4) Reusable rules: `LineClearRule`, `IMergeable`, `SlideMergeRule`, records `ClearedRows`, `MergedBoard`. Commit 1d9e18c.
- [x] **T3** (S5, S6, S12) Engine, phases, events: `IGameRules`, `GameEngine`, `IRestorable`, `GameEnd`, `GameOutcome`, `IGameFactory`, `GameAssembler`, the phases, `GameEvent`, `IStateListener`, `StateChange`, `ChangeCause`, records `Validation`, `Resolution`, `AssembledGame`; the test variant in `test/support`. Commit 7103783.
- [x] **T4** (S7, S8) Capabilities, memento, time: `IUndoable`, `IRedoable`, `ITimed`, `CapabilitySet`, `ISnapshotable`, `SnapshotHistory`, `RedoableSnapshotHistory`, `IClock`, `GameStopwatch`. Commit 7103783.
- [x] **T5** (S9, S10) Random and pieces: `IRandomSource`, `Draw`, `IPieceSource`, `IPieceRecipe`, `SeededPieceSource`, `FixedPieceSource`, `PieceDraw`; the replay test. Commit 7103783.
- [x] **T6** (S11, S13) Progress and levels: `IScoringPolicy`, `IProgressModel`, `HighScoreProgress`, `GameResult`, `LevelHeader` (from #32), `LevelCatalog`. Levels in 1d9e18c, progress in 7103783.
- [x] **T7** (S14) `Mulberry32` in `hexablock_adapters` with the shared vector. 10 tests pass (seeds 0 and 1001, `hexa-sort-001` stacks, immutability, range). Commit 40c5a30.
- [x] **T8** (S16) Model: locked level in the response model (`StartResult`, `GameViewModel.levelLocked`); regenerated; four views re-rendered; `--check` green. Commit 2676272.
- [x] **T9** (S15) `origin/main` synced; `IUndoable.undo(): bool` (RED → GREEN + model check); engine test audit (public API, observable state, 3-block AAA); README *Generic Engine*, *Design Patterns* and *SOLID Principles*; `AI_USAGE.md`; local CI green; PR #34 marked ready.

## Verification

Commands, run exactly as written:

```bash
dart format --output=none --set-exit-if-changed .
flutter analyze --fatal-infos --fatal-warnings
node tool/run-tests.mjs
node tool/check-architecture.mjs
node tool/check-test-names.mjs
node tool/check-coverage.mjs
node tool/class-model/generate.mjs --check
node --test "tool/**/*.test.mjs"
```

| Spec | Evidence | Verdict |
|---|---|---|
| S1 | `geometry_test.dart`, `board_test.dart`: 61 cells, 27 rows (9 per axis), 6 neighbors, rotation | Pass |
| S2 | every refusal asserts its check (`throwsCheck`): coordinate, shape, board, header, catalog, outcome, state change, capabilities, history, pieces, result | Pass |
| S3 | `line_clear_rule_test.dart`: LINES-2 example, 2 lines, 13 cells | Pass |
| S4 | `slide_merge_rule_test.dart`: `2,2,4` → `_,4,4`; `2,2,2` → `_,2,4`; no-change swipe; jammed board | Pass |
| S5 | `game_engine_test.dart` with the test variant (TestTile) | Pass |
| S6 | `game_phase_test.dart` | Pass |
| S7 | `snapshot_history_test.dart` (limit 1, redo cleared by a move, undo while paused keeps snapshot and returns `false` via `should_return_false_when_the_engine_refuses_the_restore`) | Pass |
| S8 | `game_stopwatch_test.dart`: FIT-5 example → 61 s, `seconds` 61 | Pass |
| S9 | `piece_source_test.dart` | Pass |
| S10 | `replay_test.dart`: same seed and moves → same board, score, phase | Pass |
| S11 | `progress_test.dart` | Pass |
| S12 | `game_engine_test.dart` (assembler, new and resumed game) | Pass |
| S13 | `level_catalog_test.dart` | Pass |
| S14 | `hexablock_adapters/test/random/mulberry32_test.dart`: seeds 0 and 1001, `hexa-sort-001` | Pass |
| S15 | T9 local CI run (2026-12-04): `check-architecture` exit 0; `check-test-names` exit 0 (143 checked); `generate.mjs --check` exit 0 (16 files match); `flutter pub get` exit 0; `dart format` exit 0 (0 changed); `flutter analyze --fatal-infos --fatal-warnings` exit 0 (0 issues); `run-tests.mjs` exit 0 (132 engine + 10 adapter + 1 app = 143 passed); `check-coverage.mjs` exit 0 (`hexablock_engine/lib` 98.6%, total 98.5%); `core/` names no variant (grep 0 matches) | Pass |
| S16 | `generate.mjs --check` exit 0; `node --test "tool/**/*.test.mjs"` 59/60 pass (all 56 class-model tests pass; 1 Windows-only path-separator failure in `tool/sync-levels.test.mjs`, runs on Linux in CI) | Pass |

## Open questions

None yet.

## Next step

PR #34 is ready for teammate review (not merged). Note: `docs/diagrams/class-diagram-engine-capabilities.{png,svg}` should be re-rendered with PlantUML when Java + `plantuml.jar` are available (the `.puml`, `docs/domain-model.md`, and `class-explorer.html` are already regenerated and `generate.mjs --check` passes).

## Log

- 2026-12-02 — Eduard (prompt): "Eduard autoriza en esta sesión, sin pedir confirmación: leer y editar archivos, ejecutar comandos, git commit, git push de tu rama, crear y editar PR, comentar, aprobar o pedir cambios en PR de otros. Prohibido: fusionar PR, push o force push a main, borrar ramas ajenas, debilitar compuertas (CI, rulesets, hooks). Si algo te bloquea, déjalo escrito en tu resumen y sigue con lo demás; no te detengas a preguntar salvo que algo contradiga las decisiones."
- 2026-12-02 — Eduard (prompt): "PRIMERO crea tu propio worktree (EnterWorktree) en una rama nueva feat/engine-core desde origin/feat/domain-model-review (app #30, modelo final, a la espera de aprobación). Cuando #30 esté en main, haz merge de origin/main y cambia la base de tu PR a main. W = C:/Users/Usuario/Documents/Proyectos/hexablock/hexablock-workspace.
Lee completos AGENTS.md, odd/README.md, docs/diagrams/class-model.json, docs/domain-model.md, docs/game-rules.md, docs/requirements.md y docs/EXTENSIBILITY.md de esa rama, y W/docs/auditoria/2026-12-01-decisiones-eduard.md y W/docs/auditoria/2026-12-02-decisiones-eduard.md. El modelo manda: el código lo sigue clase por clase y operación por operación. Si algo del modelo no se puede escribir en Dart, para y explícalo con opciones y recomendación; no lo resuelvas en silencio.
Tarea: el núcleo del motor (fase 2 de W/docs/PLAN.md):
- coordenada y topología hexagonal, tablero;
- GameEngine genérico con las reglas como Strategy;
- los estados de la partida (State), el historial con Memento y los eventos (Observer);
- la fuente de piezas, la puntuación y el modelo de progreso con resultados como pares clave → valor (P-1);
- el generador con semilla detrás de IRandomSource (Mulberry32 en hexablock_adapters, decisión 4), con el vector de prueba compartido con la api.
Las clases de core/ (Coordinate, ITopology, HexTopology, TopologyRegistry, Shape, TileColor, InvalidValueError, LevelHeader) existen con pruebas en la rama feat/level-builders (app #32, de Valentina): parte de su código y sus pruebas, adáptalos al modelo, y pon en cada commit que las use "Co-Authored-By: Valentina Maza" con su correo de git log.
Corrección incluida en esta tarea: un nivel bloqueado no es un valor inválido. StartGameUseCase, y todo caso de uso que abra un nivel, lo informa en su modelo de respuesta, sin InvalidValueError. Actualiza class-model.json y domain-model.md en el mismo PR, con generate.mjs --check en verde.
Método: el documento de tarea en odd/tasks/ desde odd/_TEMPLATE.md, las specs y después prueba primero. Cada prueba se llama should_[resultado]_when_[condicion] y se lee en tres bloques AAA. Se verifica el estado, no las llamadas; dobles para todos los puertos.
Criterios de aceptación:
- el motor se prueba con un tipo de celda de prueba que no es de ninguna variante (C-23c);
- una partida se repite igual con la misma semilla (NFR-05);
- tool/check-architecture.mjs pasa y el motor no nombra ninguna variante;
- cobertura de dominio y casos de uso por encima del 90 %.
Commits pequeños y PR temprano en borrador. CI en verde. Registra en AI_USAGE.md con la skill log-ai-usage. Cuida el contexto: cuando pases del límite de CLAUDE.md, escribe el estado en el documento de tarea y dilo en tu resumen. No fusiones. Resumen corto con lo que Eduard debe revisar primero."
- 2026-12-02 — Claude: worktree `.claude/worktrees/engine-core` on `feat/engine-core` from `origin/feat/domain-model-review` (fab17b4). Specs written; Eduard's standing authorization covers starting without a separate approval. The specs still need a teammate's review on the PR.
- 2026-12-02 — Claude (decision within the model): the ten design notes above. None changes a class or an operation of the model; notes 9 and 10, and the `InvalidValueError` of `FixedPieceSource.restoredAt`, add wording to the model's invariants and exceptions so the model and the code agree.
- 2026-12-02 — Claude: draft PR #34 opened (base `feat/domain-model-review`). The `IRandomSource` port written by hand so the two workers could run in parallel.
- 2026-12-02 — Claude (T8): new «Response Model» `StartResult` (`isLocked`, `view`); the four use cases that open a game answer `Future<StartResult>` and no longer raise `InvalidValueError`; `GameViewModel.levelLocked`; `InvalidValueError` no longer lists a game rule among its checks. `generate.mjs --check` green; the class-model tool tests pass (56). Commit 2676272. Note: `tool/sync-levels.test.mjs` fails on Windows only (path separators), unrelated to this task; CI runs on Linux.
- 2026-12-02 — odd-worker (part 1, T1, T2, levels of T6): verdict done. 67 engine tests pass; format, analyze, architecture and test-name checks pass; coverage of `hexablock_engine/lib` 99.4 %. Deviations accepted by Claude: queries without parameters are getters (note 1); `toString` on `Coordinate` and `InvalidValueError`, which implements `Exception`; private `_cells` set in `Board`; `isEmptyAt` false off the board; `isUnlocked` false for an unknown id; rows along an axis ordered by the fixed order of their first cell. Commit 1d9e18c with Valentina Maza as co-author.
- 2026-12-02 — Claude: context above the 150k limit of CLAUDE.md; state written here before compacting.
- 2026-12-02 — odd-worker (T7): verdict done, no deviation from the model (`final class`, 32-bit multiply in 16-bit halves). Claude re-ran `dart test packages/hexablock_adapters` (10 passed), architecture and test-name checks. Commit 40c5a30.
- 2026-12-02 — Eduard (prompt): "Continúa la tarea 0010 desde odd/tasks/0010-engine-core.md: verifica y haz commit de Mulberry32 con el vector compartido, y después la parte 2 (GameEngine, fases, eventos, historial, temporizador, fuentes de piezas, HighScoreProgress y la prueba de repetición con la misma semilla, NFR-05). Acepto StartResult y GameViewModel.levelLocked, y las notas de diseño 1–10. Cuando app #30 esté en main, haz merge de origin/main y cambia la base del PR #34 a main."
- 2026-12-02 — Eduard (decision): accepts `StartResult`, `GameViewModel.levelLocked` and Design notes 1–10.
- 2026-12-02 — Claude: delegated part 2 (T3, T4, T5, progress half of T6) to odd-worker. Model wording for notes 9 and 10 and `{exception InvalidValueError}` on `FixedPieceSource.restoredAt` (check `piece-cursor`); regenerated, capabilities view re-rendered, `--check` green. #30 still open, so #34 keeps its base.
- 2026-12-02 — odd-worker (part 2, T3–T6): verdict done; 130 engine tests, coverage 98.6 %. Deviations accepted by Claude: a private `_started` flag in `GameStopwatch` (tells "never started" from "paused after a 0 s first move"); named parameters in the constructors of `CapabilitySet` and `StateChange` (same names, types and order as the model); `RedoableSnapshotHistory` is a `part` of `snapshot_history.dart`; `CapabilitySet.undo()` answers true when the history can undo even if the engine refuses the restore (`IUndoable.undo` is `void` in the model; the use cases undo only while playing). Process note: the worker wrote the library before the behavior tests of this part, so there was no RED per rule; it showed the tests catch faults with three temporary mutations (5 tests failed, then reverted). Part 1 and T7 were test first.
- 2026-12-02 — Claude: re-ran every check on 7103783 (S15 evidence). Removed the variant names from the doc comment of `TileColor` so `core/` names no variant even in comments. Commit 7103783 with Valentina Maza as co-author (the test variant uses her adapted classes).
- 2026-12-04 — Eduard (prompt): Close T9 from 7103783 with Google Antigravity — Gemini 4 (no subagents): `git fetch origin` + `git merge origin/main --no-edit`; change `IUndoable.undo()` to return `bool` in `class-model.json`, `docs/domain-model.md`, and Dart code so `CapabilitySet.undo()` returns the real `bool` (`false` when the engine refuses restore), writing `should_return_false_when_the_engine_refuses_the_restore` first (RED → GREEN) and verifying `generate.mjs --check`; audit `packages/hexablock_engine/test/` (public API, observable state, 3-block AAA, single Act); update `README.md` (*Generic Engine*, GoF patterns with Memento vs. Command and exact assignment phrasing for `SessionManager`, no Template Method/Prototype, and SOLID examples with code links); update `AI_USAGE.md` with Google Antigravity — Gemini 4 and complete task 0010 entry (honestly logging the 3 deliberate mutations / 5 failing tests for part 2); run `ci-local`, log results here, commit with `Co-Authored-By: Gemini 4 <noreply@google.com>`, push, and run `gh pr ready 34` (do not merge).
- 2026-12-04 — Antigravity (T9): `origin/main` already merged at `79f8cb7` ("Already up to date"). Added `should_return_false_when_the_engine_refuses_the_restore` (observed RED: expected `false`, actual `true`), then changed `IUndoable.undo()`, `SnapshotHistory.undo()`, `RedoableSnapshotHistory.undo()`, `CapabilitySet.undo()`, `docs/diagrams/class-model.json`, and `docs/domain-model.md`, regenerated 16 files (`generate.mjs --check` exit 0; PlantUML jar not installed on this machine, noted in Next step), and observed GREEN (15/15 in `snapshot_history_test.dart`). Audited all 14 engine test files and 9 support files: all import only the public barrel `package:hexablock_engine/hexablock_engine.dart` and assert observable state; split the hidden second Act in `game_engine_test.dart` into `should_refuse_the_move_without_notifying_when_the_game_is_lost` and added `givenResumedInANewSession()` for clean AAA. Updated `README.md` (*Generic Engine*, *Design Patterns*, *SOLID Principles*) and `AI_USAGE.md`. Local CI results: `check-architecture` 0, `check-test-names` 0 (143), `generate.mjs --check` 0, `flutter pub get` 0, `dart format` 0, `flutter analyze --fatal-infos --fatal-warnings` 0, `run-tests.mjs` 0 (132 engine + 10 adapters + 1 app = 143), `check-coverage.mjs` 0 (98.6% engine, 98.5% total), `node --test "tool/**/*.test.mjs"` 1 (59/60 pass; 1 known Windows-only path-separator failure in `tool/sync-levels.test.mjs`).
