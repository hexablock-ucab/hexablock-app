# 0007 — Level builders and level mappers (E10)

- **Status:** Verifying — rebuilt on the engine core of #34 and the final model of #30
- **Owner:** Valentina Maza
- **Branch / PR:** `feat/level-builders` · #<n>
- **Requirements:** FR-04, FR-14, FR-40, FR-43, FR-50, C-23a, C-23d, C-23f, C-32, NFR-02, NFR-03
- **ADRs:** 0003 (one package per layer), 0004 (grid topology), 0006 (board and level builder in the domain), 0007 (local data), 0010 (client without value objects)

## Objective

The app reads every bundled level file of Hexa Fit and Hexa Sort into a checked `FitLevel` or `SortLevel`. It refuses an invalid file with an `InvalidValueError` whose `check` names the failed check of the level format.

## Problem

The 25 levels are JSON files in `hexablock-api/levels/`. `tool/sync-levels.mjs` copies them into `app/assets/levels/` (task 0004). Nothing in the app reads them yet. E4 (Hexa Fit) and E5 (Hexa Sort) need the levels to start, and FR-04 asks for them to load from files.

The classes are fixed in `docs/domain-model.md` as task 0009 (#30) rebuilt it without value objects. This task writes them as code.

## Scope

- **In scope:**
  - **Domain (`hexablock_engine`):**
    - `core/levels`: `LevelHeader`.
    - `variants/hexa_fit`: `FitLevel`, `FitPiece`, `FitLevelBuilder`.
    - `variants/hexa_sort`: `SortLevel`, `SortLevelBuilder`.
  - **Adapters (`hexablock_adapters`):**
    - `levels`: `LevelDto`, `LevelMapper`, `IAssetReader`.
    - `variants/hexa_fit`: `FitLevelMapper`.
    - `variants/hexa_sort`: `SortLevelMapper`.
  - **App:** `FlutterAssetReader` in `app/lib/platform/`, and the `assets/levels/` folders in `app/pubspec.yaml`.
  - **Tests:** one test over the bundled levels and one over the invalid fixtures of the API.
- **Out of scope:**
  - `LevelCatalog`, `LocalLevelRepository` and the downloaded levels: E4 and E7.
  - The game rules of Fit and Sort, and the tray generator (`StackRecipe`, `Mulberry32`): E2, E4 and E5.
  - `HttpLevelGateway`: E8.
- **Needs from E2:**
  - `Coordinate`, `ITopology`, `HexTopology`, `TopologyRegistry`, `Shape`, `TileColor` and `InvalidValueError`, as `docs/domain-model.md` defines them (open question 1).

## Specs

**Bundled levels**

- **S1** (FR-04, FR-40, FR-50): Given the files in `app/assets/levels/hexa-fit/` and `app/assets/levels/hexa-sort/`, when `FitLevelMapper.toLevel` or `SortLevelMapper.toLevel` reads each one, then 15 `FitLevel` and 10 `SortLevel` are built with no error. Each `header` equals the file's `levelId`, `gameId`, `number`, `version` and `difficulty`.
- **S2** (FR-43, check F5): Given each bundled Fit level whose file has a `solution`, when every piece is turned by its `rotation` and moved to its `at`, then the pieces cover the figure exactly, with no gap and no overlap. Only the test checks this; the builder does not read `solution` (domain model, `FitLevelBuilder`).

**Each check of the level format refuses a level**

- **S3** (ADR-0006, C-32): Given a builder that receives one invalid part, while every other part of the level is valid, when `build()` runs, then it raises `InvalidValueError` whose `check` is the code in the table.

  | `check` | Invalid part | Builder |
  |---|---|---|
  | `L1` | `id` `hexa-fit-002` with `number` 3, or `gameId` `hexa-sort` with `id` `hexa-fit-001` | `LevelHeader` |
  | `L2` | a cell that is not a valid coordinate of the topology | both |
  | `board.topology` | a topology id that `TopologyRegistry` does not hold, for example `"square"` | both |
  | `F1` | a figure of two separate parts, and a ring of six cells around an empty one | Fit |
  | `F2` | a piece of two cells that are not neighbors | Fit |
  | `F3` | pieces with 1 cell more in total than the figure | Fit |
  | `F4` | `withPar(moves: 2, …)` with 3 pieces | Fit |
  | `S1` | `withTray(…, minStackSize: 5, maxStackSize: 3)` | Sort |
  | `S2` | `withThresholds(first: 20, second: 30)` | Sort |

- **S4** (ADR-0006, C-23d): Given the 10 invalid fixtures of `hexablock-api/tool/fixtures/invalid-levels/`, copied into `packages/hexablock_adapters/test/fixtures/invalid-levels/`, when each one is mapped, then each fails in the same place as the API validator:

  | Fixture | Expected |
  |---|---|
  | `fit-area-mismatch.json` | `InvalidValueError` F3 |
  | `fit-ring-hole.json` | `InvalidValueError` F1 |
  | `gameid-mismatch.json` | `InvalidValueError` L1 |
  | `sort-min-gt-max.json` | `InvalidValueError` S1 |
  | `sort-thresholds-ascending.json` | `InvalidValueError` S2 |
  | `unknown-topology.json` | `InvalidValueError` board.topology |
  | `sort-unknown-color.json` | `InvalidValueError`: `pink` is not a `TileColor` |
  | `not-json.json` | `FormatException` from `LevelMapper.parse` |
  | `fit-bad-solution.json` | builds; the S2 check rejects it |
  | `fit-unknown-field.json` | builds; see *Open questions* 2 |

**Identity, values and boundaries**

- **S5** (FIT-2): Given a Fit level with two pieces of the same shape, when it is built, then they are two `FitPiece` with different `id`.
- **S6** (FR-04): Given a document without a common field (`levelId`, `gameId`, `number`, `version`, `difficulty`, `board.topology`), or with one of the wrong type, when `LevelMapper.parse` reads it, then it raises `FormatException`, and the message names the field.
- **S7** (NFR-03, C-05): The engine and adapter classes import no Flutter and no `dart:io`. The tests read the level files with `dart:io`; only the app reads assets, through `FlutterAssetReader`. `node tool/check-architecture.mjs` passes.
- **S8** (C-23a, C-23f): Every class of the scope has unit tests named `should_<result>_when_<condition>`, written as Arrange – Act – Assert. `node tool/check-coverage.mjs` stays at or above 90% in the engine.

## Allowed edit surfaces

- `packages/hexablock_engine/lib/hexablock_engine.dart` (exports)
- `packages/hexablock_engine/lib/src/core/levels/**`
- `packages/hexablock_engine/lib/src/variants/hexa_fit/{fit_level,fit_piece,fit_level_builder}.dart`
- `packages/hexablock_engine/lib/src/variants/hexa_sort/{sort_level,sort_level_builder}.dart`
- `packages/hexablock_engine/test/**`
- `packages/hexablock_adapters/lib/hexablock_adapters.dart` (exports)
- `packages/hexablock_adapters/lib/src/levels/{level_dto,level_mapper,asset_reader,json_fields}.dart`
- `packages/hexablock_adapters/lib/src/variants/hexa_fit/fit_level_mapper.dart`, `packages/hexablock_adapters/lib/src/variants/hexa_sort/sort_level_mapper.dart`
- `packages/hexablock_adapters/test/**`
- `app/lib/platform/flutter_asset_reader.dart`, `app/pubspec.yaml` (the `assets:` list), `app/assets/levels/**` (copied by `tool/sync-levels.mjs`), `app/test/**`
- The `core/` classes of open question 1 (option b): `packages/hexablock_engine/lib/src/core/{errors,geometry,board}/**`
- `odd/tasks/0007-level-builders.md`, `AI_USAGE.md`, README *Levels* section

## Tasks

- [x] **T1** (S3) `LevelHeader` and its L1 check, test first (in #34).
- [x] **T2** (S3, S5) `FitLevelBuilder`, `FitLevel` and `FitPiece`.
- [x] **T3** (S3) `SortLevelBuilder` and `SortLevel`.
- [x] **T4** (S6) `LevelDto` and `LevelMapper`.
- [x] **T5** (S1, S4) `FitLevelMapper`, `SortLevelMapper`, the test over the bundled levels and the test over the fixtures.
- [x] **T6** (S2) Test of the solutions of the bundled Fit levels.
- [x] **T7** (S7) `FlutterAssetReader` and the assets in `app/pubspec.yaml`.
- [x] **T8** README *Levels* section.
- [x] **T9** `log-ai-usage` entry.

## Verification

Commands, run exactly as written, from the repository root:

```bash
flutter pub get
dart format --output=none --set-exit-if-changed .
flutter analyze --fatal-infos --fatal-warnings
node tool/run-tests.mjs
node tool/check-coverage.mjs
node tool/check-architecture.mjs
node tool/check-test-names.mjs
node tool/sync-levels.mjs --check
```

| Spec | Evidence | Verdict |
|---|---|---|
| S1 | `bundled_levels_test.dart`: 15 Fit and 10 Sort levels built, headers equal to the files | Pass |
| S2 | `bundled_levels_test.dart`: every Fit solution covers its figure exactly | Pass |
| S3 | `fit_level_builder_test.dart`, `sort_level_builder_test.dart`, `level_header_test.dart`: one test per check | Pass |
| S4 | `invalid_fixtures_test.dart`: the 10 fixtures fail or build as the table says | Pass |
| S5 | `fit_level_builder_test.dart`: two equal shapes, ids 0 and 1 | Pass |
| S6 | `level_mapper_test.dart`: missing `version`, mistyped `number`, wrong board kind | Pass |
| S7 | `node tool/check-architecture.mjs` OK; only the tests and the app read files | Pass |
| S8 | 34 tests named by the rule; `node tool/check-coverage.mjs` run before the PR | Pass |

## Open questions

1. **Who writes the `core/` classes E10 needs from E2?** These are `Coordinate`, `ITopology`, `HexTopology`, `TopologyRegistry`, `Shape`, `TileColor` and `InvalidValueError`. There are two options:
   - (a) E10 waits until E2 has merged them.
   - (b) E10 writes only the ones E2 has not written yet, exactly as the domain model defines them, and E2 reuses them.

   With the complete version due on 2026-12-04 (C-17), the proposal is (b), agreed in the group first so no class is written twice.
2. **Fields the format does not define (`fit-unknown-field.json`).** The JSON Schema of the API refuses them, but the app has no schema check. The proposal is that `LevelMapper` ignores them, because every level reaches the app already checked by the API: the bundled ones in CI, the downloaded ones by the server. The fixture test then records that the level builds.

## Next step

A teammate approves S1–S8 and answers the two open questions in the PR. Then T1 starts on a branch from `main` once #25 and #30 are merged.

## Log

- 2026-11-28 — Valentina Maza (verbatim): "ok perfect, nada continuemos sigamos avanzando TODO lo q pueda y me avisas cuando terminemos de hacer todo todo, y hago lo de la mac de mi papa"
- 2026-11-28 — Valentina Maza with Claude (Opus 5.5, claude.ai): draft of the task from `docs/domain-model.md` §15, the level format of the API (`docs/level-format.md`, checks L1, L2, F1–F5, S1, S2) and its invalid fixtures. Specs only; no code until they are approved.
- 2026-12-01 — Valentina Maza (verbatim): "hola, hay q revisar todo, y ver que podemos ir haciendo"
- 2026-12-01 — Valentina Maza with Claude: specs rewritten for the model of #30 (ADR-0010). `InvalidValueError` with `check` replaces `InvalidLevelError`, and `LevelMapper` replaces `LevelHeaderMapper`. The builders take integers, so S1 and S2 reach them, and the old S7 and open question 3 are gone. `TileColor` refuses `pink`, so `sort-unknown-color.json` now fails.
- 2026-12-01 — Valentina Maza with Claude: code written on `feat/level-builders`, stacked on #25, following option (b) of open question 1 for the `core/` classes it needs (`Coordinate`, `ITopology` with only the members reading a level uses, `HexTopology`, `TopologyRegistry`, `Shape`, `TileColor`, `InvalidValueError`). E2 adds the rest of `ITopology`.
- 2026-12-01 — Valentina on the MacBook Neo: analyze clean and 34 tests green after one correction (a name clash in `SortLevelBuilder` and missing braces).
- 2026-12-02 — Eduard answered the first draft on #27, before #30. Question 1: option (a), with the `core/` classes in a short E2 pull request that goes first. Question 2: ignore the unknown field but refuse a color outside the palette, which this branch already does (`sort-unknown-color.json`). Old question 3: the builder gets the raw values and gives S1 and S2, as here. The `core/` classes are already written in this branch exactly as §15 of #30 defines them, so the proposal to the team is to move them to that E2 pull request instead of writing them again.
- 2026-12-02 — Reviews of Ali and Eduard on #32. Done: rebased on `main` after #27 (this branch's 0007 kept); levels copied again from api `main` 41eec01, after api #30 retuned the 10 Hexa Sort levels; README *Levels* written (T8). Waiting: the final model of #30 (private attributes, `FitLevel`, `SortLevel` and `FitPiece` with their own behavior), and the short pull request with only `core/` that goes first, agreed by Eduard on #32.
- 2026-12-02 — Valentina Maza (verbatim): "han hecho mas pr, veamos para aceptar, comentar y continuar"
- 2026-12-02 — Valentina Maza with Claude: #34 brought the engine core (E2) with the `core/` classes, so this branch drops its own and sits on top of it. `FitLevel`, `FitPiece`, `SortLevel` and the builders follow the final model of #30: private attributes; the level checks its own rules (F1 holes, F3, F4; S1, S2) and the builder only resolves the topology, refuses cells outside it (L2) and turns a `Shape` refusal into F1 or F2; `emptyBoard`, `pieceSource`, `trayFrom`, `isGoalMet`, `starsFor`. `ColorStack`, `TopBlock` and `StackRecipe` came in because `trayFrom` needs them. A new adapters test draws the shared tray vector from the bundled `hexa-sort-001`. The branch is merged with #34 instead of rebased, because `AGENTS.md` §6 forbids a force push.
