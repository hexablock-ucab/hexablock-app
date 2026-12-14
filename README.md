# HexaBlock Suite — Four games, one engine

[![CI](https://github.com/hexablock-ucab/hexablock-app/actions/workflows/ci.yml/badge.svg)](https://github.com/hexablock-ucab/hexablock-app/actions/workflows/ci.yml)
![Tests](https://img.shields.io/badge/tests-unit%20%7C%20integration%20%7C%20widget-blue)
[![License: MIT](https://img.shields.io/badge/License-MIT-green.svg)](LICENSE)

> Semester project — *Desarrollo de Software*, Universidad Católica Andrés Bello (UCAB), 2026-2.
> Team: Valentina Maza · Ali Dahouk · Eduard Velasco — see [Team](#team).

> **Project status:** all four variants (Hexa Lines, Hexa Fit, Hexa Sort, Hexa Merge) are playable end-to-end across all four Clean Architecture layers with local SQLite persistence (drift), offline-first progress synchronization, user accounts, global and per-level leaderboards, incremental level downloads, and unit, integration, contract, and widget test suites.

## Contents

- [Description](#description)
- [Documentation](#documentation)
- [Demo / Screenshots](#demo--screenshots)
- [Architecture](#architecture)
- [Generic Engine](#generic-engine)
- [Design Patterns](#design-patterns)
- [SOLID Principles](#solid-principles)
- [AOP](#aop)
- [Offline play and sync](#offline-play-and-sync)
- [Levels](#levels)
- [Getting Started](#getting-started)
- [Running Tests](#running-tests)
- [AI Usage Documentation](#ai-usage-documentation)
- [Contributing](#contributing)
- [Team](#team)
- [Credits](#credits)
- [License](#license)

## Description

HexaBlock Suite is a mobile app with four casual puzzle games played on a hexagonal board — **Hexa Lines**, **Hexa Fit**, **Hexa Sort** and **Hexa Merge** — built on **one generic game engine**. Each game is an instantiation of the engine, not a copy: adding a fifth variant means adding classes or configuration, never editing the engine.

Stack: Flutter and Dart ([ADR-0002](docs/adr/0002-flutter-and-dart.md)). Progress, leaderboards and level definitions sync with the [HexaBlock API](https://github.com/hexablock-ucab/hexablock-api).

## Documentation

| Document | Holds |
|---|---|
| [docs/requirements.md](docs/requirements.md) | Requirement catalog: constraints, functional and non-functional requirements with stable IDs |
| [docs/adr/](docs/adr/) | Architecture Decision Records |
| [docs/EXTENSIBILITY.md](docs/EXTENSIBILITY.md) | How to add a fifth variant without touching the engine |
| [docs/domain-model.md](docs/domain-model.md) | Domain model (D1): every class of the engine, the variants and the layers, with its role, invariant and traces |
| [docs/diagrams/](docs/diagrams/) | Class, Clean layers and extensibility diagrams, each as a high-resolution image (PNG and SVG) and an editable draw.io source, all generated from the class model. [How to view the model](docs/diagrams/README.md#how-to-view-the-model) lists every format |
| [odd/](odd/) | One document per substantial task: specs, verification and log |
| [AGENTS.md](AGENTS.md) | Rules every contributor and AI agent follows |

## Demo / Screenshots

The app running on an iPhone, in its dark theme and Spanish locale.

| Hexa Lines | Hexa Fit | Hexa Sort | Hexa Merge |
|---|---|---|---|
| <img src="docs/screenshots/hexa-lines.jpg" width="190" alt="Hexa Lines"> | <img src="docs/screenshots/hexa-fit.jpg" width="190" alt="Hexa Fit"> | <img src="docs/screenshots/hexa-sort.jpg" width="190" alt="Hexa Sort"> | <img src="docs/screenshots/hexa-merge.jpg" width="190" alt="Hexa Merge"> |

| Home | Level select | Victory | Defeat |
|---|---|---|---|
| <img src="docs/screenshots/home.jpg" width="190" alt="Home"> | <img src="docs/screenshots/level-select.jpg" width="190" alt="Level select"> | <img src="docs/screenshots/victory.jpg" width="190" alt="Victory"> | <img src="docs/screenshots/defeat.jpg" width="190" alt="Defeat"> |

The UI mockups the screens follow are in [docs/ui/](docs/ui/).

## Architecture

Three diagrams show the design. They are generated from the [class model](docs/diagrams/class-model.json), and CI fails when one of them no longer matches it. Click an image to open its SVG and zoom in.

**Class diagram.** Every class with its members, one band per layer, the GoF patterns and the `«bind»` of each variant to the generic engine. Its text can be searched in the SVG. Editable source: [class-diagram.drawio](docs/diagrams/class-diagram.drawio).

[![UML class diagram: one band per Clean Architecture layer, from the domain at the top to the frameworks at the bottom, with every class, its members and its relations](docs/diagrams/class-diagram.png)](docs/diagrams/class-diagram.svg)

**Clean Architecture layers.** The main classes of each layer, the ports between layers with the class that calls or implements each one, and the tests as the outer ring. Editable source: [clean-architecture.drawio](docs/diagrams/clean-architecture.drawio).

[![Clean Architecture layers: the domain in the center, then the use cases, the interface adapters and the frameworks, with the tests outside; every dependency points to the center](docs/diagrams/clean-architecture.png)](docs/diagrams/clean-architecture.svg)

**Extensibility.** The generic engine with its numbered extension points, the class of each variant that fills each point, and what a fifth variant implements ([guide](docs/EXTENSIBILITY.md)). Editable source: [extensibility.drawio](docs/diagrams/extensibility.drawio).

[![Extensibility: the generic engine and its extension points in the center, two variants on each side and a fifth variant below](docs/diagrams/extensibility.png)](docs/diagrams/extensibility.svg)

### Layers

Each ring depends only on the rings inside it:

1. **Entities** are the generic engine and the four variants: board, topology, rules, phases, undo history, progress models. Pure Dart, with no I/O.
2. **Use cases** run a game for the player: start, move, undo, pause, save, rank and keep the best result. They talk to the outside only through ports.
3. **Interface adapters** implement those ports: drift repositories, level mappers, the presenters of each variant and the view models of the screens.
4. **Frameworks & drivers** are Flutter: the screens, the board renderer, the platform drivers (assets, preferences, secure storage, audio) and `CompositionRoot`, which wires everything.

The project follows Clean Architecture (Martin, 2017): four concentric layers whose dependencies point inward only. Each layer is a separate Dart package with its own dependency list ([ADR-0003](docs/adr/0003-clean-architecture-as-dart-packages.md)). CI rejects an import that breaks the rule: the analyzer lint `depend_on_referenced_packages` and `tool/check-architecture.mjs`.

| Layer | Package | Contents | Must not depend on |
|---|---|---|---|
| Entities | `hexablock_engine` | Generic `Board<TCell>`, `ITopology` / `HexTopology`, `GameEngine`, `GameAssembler`, `GamePhase`, `SnapshotHistory`, `GameStopwatch`, reusable rules (`LineClearRule`, `SlideMergeRule`), and the four variant domains (`hexa_lines`, `hexa_fit`, `hexa_sort`, `hexa_merge`). | Any other package; Flutter, `dart:io`, storage or network libraries. The random generator and the clock come in through ports (`IRandomSource`, `IClock`); the algorithm is an adapter ([ADR-0011](docs/adr/0011-seeded-generator-as-an-adapter.md)). |
| Use cases | `hexablock_application` | One class per use case: playing (`StartGameUseCase`, `ContinueGameUseCase`, `RetryGameUseCase`, `PlayNextLevelUseCase`, `LeaveGameUseCase`, `ApplyMoveUseCase`, `CanApplyMoveUseCase`, `PreviewRowsUseCase`, `UndoMoveUseCase`, `RedoMoveUseCase`, `PauseGameUseCase`, `ResumeGameUseCase`), catalogs and preferences (`ListGamesUseCase`, `ListLevelsUseCase`, `GetPreferencesUseCase`, `ChangePreferencesUseCase`), account, sync and ranking (`RegisterUseCase`, `SignInUseCase`, `SignOutUseCase`, `GetAccountUseCase`, `SyncWithServerUseCase`, `GetLeaderboardUseCase`). Shared services (`SessionManager`, `CurrentPlayer`, `GameStarter`, `GameKeeper`, `GameClosing`, `BestResults`, `LevelCatalogs`, `ServerSync`, `LevelDownloader`, `GuestProgressMigration`, `GameProgressSync`), `GameSession`, `IPlayableSession`, `IVariantModule`, and the output ports: repositories, `ISessionStore`, `ISessionListener`, `IStateCodec`, `IVariantPresenter`, `IConnectivity`, `ISyncListener`, `IAudioOutput` and the gateways (`IAccountGateway`, `IProgressGateway`, `ILevelGateway`, `ILeaderboardGateway`). | `hexablock_adapters`, `app`; Flutter, `dart:io`, storage or network libraries |
| Interface adapters | `hexablock_adapters` | Drift local database (`AppDatabase`, `DriftProgressRepository`, `DriftSavedGameRepository`, `DriftLevelRepository`), `KeyValuePreferencesRepository`, `SecureSessionStore`, the HTTP gateways of the backend (`HttpAccountGateway`, `HttpProgressGateway`, `HttpLevelGateway`, `HttpLeaderboardGateway`), `SyncController`, `Mulberry32`, saved-state codecs (`LinesStateMapper`, `FitStateMapper`, `SortStateMapper`, `MergeStateMapper`), presenters and `IVariantModule` implementations for all 4 variants, level mappers, and plain-Dart view models (`HomeViewModel`, `LevelSelectViewModel`, `GameViewModel`, `SettingsViewModel`, `AccountViewModel`, `LeaderboardViewModel`). | `app` |
| Frameworks & drivers | `app` | `CompositionRoot`, unified 4-variant `GameScreen`, `HomeScreen` (with Continue card), `LevelSelectScreen`, `SettingsScreen`, `CreditsScreen`, `LicensesScreen`, `AccountScreen`, `LeaderboardScreen`, `GameEntryScreen`, the splash screen, the presentation of each variant (`variants/`), how to play, `HexBoardRenderer`, `AudioManager`, and Flutter platform drivers (the `drift_flutter` database opener, `FlutterAssetReader`, `SharedPreferencesStore`, `FlutterSecureStore`, `ConnectivityPlusMonitor`, `PhoneVibration`, `SystemClock`, `AudioplayersEffectsPlayer`). | — (outermost layer) |

Placements that are not obvious:

- **Composition root:** `app/` is the only place that creates concrete classes and wires them to ports (ADR-0003).
- **Repository implementations and storage drivers:** every repository is an adapter in `hexablock_adapters`, behind a port of `hexablock_application`: over drift for progress, levels and the saved game, and over two small ports of its own for the preferences and the token, which the `shared_preferences` and `flutter_secure_storage` drivers of `app/` implement ([ADR-0007](docs/adr/0007-local-data-and-view-models.md), [ADR-0012](docs/adr/0012-repositories-in-the-adapters-layer.md)).

### Application Layer (Layer 2) — Sessions and Use Cases

`packages/hexablock_application` coordinates gameplay without knowing concrete variant types or storage technologies:

- **`GameSession<TCell, TMove, TState>`** adapts a typed `AssembledGame` + `IVariantPresenter` + optional `IStateCodec` into the untyped `IPlayableSession` interface, translating `PlayerIntent` gestures into domain moves, projecting immutable `SessionView` snapshots, and publishing `SessionUpdate` notifications to `ISessionListener`.
- **`SessionManager`** (single-scoped service) holds the active `IPlayableSession`, tracks the current game/level identity, and bridges `StartGameUseCase`, `ContinueGameUseCase`, `RetryGameUseCase`, `PlayNextLevelUseCase`, `LeaveGameUseCase`, `ApplyMoveUseCase`, `UndoMoveUseCase`, `RedoMoveUseCase`, `PauseGameUseCase`, and `ResumeGameUseCase`.
- **Progress and Continue:** `ApplyMoveUseCase` hands a finished game to `GameClosing`, which discards its saved game and keeps the result only when it is a new personal best, through `BestResults` and `IProgressRepository` (the use-case services never let a worse result replace a stored one). `ListLevelsUseCase` unlocks the next level from the stored completions. `LeaveGameUseCase` and `PauseGameUseCase` save in-progress games for all four variants (Hexa Lines, Hexa Fit, Hexa Sort, Hexa Merge) via `ISavedGameRepository` — one saved game per owner (guest or account) and variant, keeping the last level left for level-based variants — so `ContinueGameUseCase` restores any variant independently on demand (`FR-16`).

### Local Persistence (Layer 3) — Drift Repositories

`packages/hexablock_adapters` implements local persistence in plain Dart over SQLite (`drift`, [ADR-0007](docs/adr/0007-local-data-and-view-models.md), [ADR-0012](docs/adr/0012-repositories-in-the-adapters-layer.md)):

- **`AppDatabase`** defines tables for progress, saved games, and downloaded/cached levels, and receives its executor: integration and widget tests pass `NativeDatabase.memory()` (C-24a, C-24c), and `app/lib/platform/database_opener.dart` opens, with `drift_flutter`, a SQLite file on a phone or SQLite on WebAssembly in a browser.
- **`DriftProgressRepository`** persists level completions, stars, best moves/time, and endless high scores with pending-sync tracking; which result replaces a stored one is decided by the services that call it.
- **`DriftSavedGameRepository`** stores and restores encoded snapshots produced by `LinesStateMapper`, `FitStateMapper`, `SortStateMapper`, and `MergeStateMapper` — one row per `gameId` with its `levelId` (`AppDatabase` schema v2) so variants never overwrite each other (`FR-16`).
- **`DriftLevelRepository`** merges bundled levels (read through `IAssetReader`) with locally stored levels and builds domain level objects through `FitLevelMapper` and `SortLevelMapper`.

### Playable 4-Variant UI (Layer 4)

`app/` renders all four variants through one generic `GameScreen` backed by `GameViewModel` (C-20, C-22):

- **Home & Continue:** `HomeScreen` lists all registered games from `HomeViewModel`, shows a saved-game indicator on every variant card that has a saved game in progress, displays a Continue card for the last played game (`FR-19`), and prompts "Continue" or "New game" when entering a saved variant (`FR-16`).
- **Level Select:** `LevelSelectScreen` displays real unlock progression, earned stars, and a "Continue · Level N" card (plus a saved-level marker) from `ListLevelsUseCase` for level-based variants (Hexa Fit, Hexa Sort).
- **Unified `GameScreen`:** handles tray pick/rotate/drop/lift (Fit, Lines, Sort), and 6-direction swipes (Merge) via `HexBoardRenderer`; displays variant stats, undo/redo/rotate controls, timed pause with hidden board (`FIT-6`), automatic pause-and-save on background (`AppLifecycleState.paused`, `FR-16`), how-to-play modals (`FR-17`), and victory/defeat result panels (`FR-06` to `FR-08`).

## Generic Engine

The core of `hexablock_engine` is parameterized by cell content (`TCell`), player move (`TMove`), immutable game state (`TState`), piece (`TPiece`), and undo snapshot (`TSnapshot`). Every variant is an instantiation of the same engine rather than a copy; adding a fifth variant requires new classes or configuration only and never modifies the engine. Full step-by-step guide: [docs/EXTENSIBILITY.md](docs/EXTENSIBILITY.md).

`TCell`, `TMove`, and `TState` carry **no bound** in `Board`, `GameEngine`, `IGameRules`, and `IGameFactory`: the board only stores and returns cell contents, and the engine only passes moves and states between the rules and the listeners. A type bound is introduced **only where a generic class calls an operation on the type parameter** (assignment §3.1, C-19f):

| Bounded generic class | Type parameter & bound | Why the bound is needed |
|---|---|---|
| [`SlideMergeRule`](packages/hexablock_engine/lib/src/core/rules/slide_merge_rule.dart#L34) | `TCell extends IMergeable<TCell>` | The rule merges colliding cells during a slide, so it calls `canMergeWith` and `mergedWith` on the cell content. Hexa Merge uses [`NumberTile`](packages/hexablock_engine/lib/src/variants/hexa_merge/number_tile.dart) instead of a raw `int` because Dart's `int` cannot implement [`IMergeable`](packages/hexablock_engine/lib/src/core/rules/mergeable.dart#L7) ([ADR-0010](docs/adr/0010-client-without-value-objects.md)). |
| [`SnapshotHistory`](packages/hexablock_engine/lib/src/core/memento/snapshot_history.dart#L20-L23) | `TState extends ISnapshotable<TState, TSnapshot>` | The history captures a snapshot before each move via `toSnapshot()` and rebuilds the state on undo via `restoredFrom(snapshot)`; both operations require [`ISnapshotable`](packages/hexablock_engine/lib/src/core/memento/snapshotable.dart#L8). |
| [`RedoableSnapshotHistory`](packages/hexablock_engine/lib/src/core/memento/redoable_snapshot_history.dart#L8-L13) | `TState extends ISnapshotable<TState, TSnapshot>` | Same bound as `SnapshotHistory`, which it extends to add redo support. |

Core generic types and how the four variants instantiate them:

| Generic type | Type parameters | Bound | Lines | Fit | Sort | Merge |
|---|---|---|---|---|---|---|
| [`Board`](packages/hexablock_engine/lib/src/core/board/board.dart#L15) & [`BoardBuilder`](packages/hexablock_engine/lib/src/core/board/board_builder.dart#L11) | `TCell` | none | `TileColor` | `int` (piece id) | `ColorStack` | [`NumberTile`](packages/hexablock_engine/lib/src/variants/hexa_merge/number_tile.dart) |
| [`IGameRules`](packages/hexablock_engine/lib/src/core/engine/game_rules.dart#L20) | `TCell, TMove, TState` | none | [`HexaLinesRules`](packages/hexablock_engine/lib/src/variants/hexa_lines/hexa_lines_rules.dart) (`TileColor, LinesMove, LinesState`) | `int, FitMove, FitState` | `ColorStack, SortMove, SortState` | [`HexaMergeRules`](packages/hexablock_engine/lib/src/variants/hexa_merge/hexa_merge_rules.dart) (`NumberTile, MergeMove, MergeState`) |
| [`GameEngine`](packages/hexablock_engine/lib/src/core/engine/game_engine.dart#L19) & [`IGameFactory`](packages/hexablock_engine/lib/src/core/engine/game_factory.dart#L13) | `TCell, TMove, TState` | none | [`HexaLinesFactory`](packages/hexablock_engine/lib/src/variants/hexa_lines/hexa_lines_factory.dart) (`HexaLinesEngine`) | `int, FitMove, FitState` | `ColorStack, SortMove, SortState` | [`HexaMergeFactory`](packages/hexablock_engine/lib/src/variants/hexa_merge/hexa_merge_factory.dart) (`HexaMergeEngine`) |
| [`IPieceSource`](packages/hexablock_engine/lib/src/core/pieces/piece_source.dart#L11) | `TPiece` | none | `SeededPieceSource<`[`LinesPiece`](packages/hexablock_engine/lib/src/variants/hexa_lines/lines_piece.dart)`>` ([`CatalogRecipe`](packages/hexablock_engine/lib/src/variants/hexa_lines/catalog_recipe.dart)) | `FixedPieceSource<FitPiece>` | `SeededPieceSource<ColorStack>` | `SeededPieceSource<`[`TileSpawn`](packages/hexablock_engine/lib/src/variants/hexa_merge/tile_spawn.dart)`>` ([`TileSpawnRecipe`](packages/hexablock_engine/lib/src/variants/hexa_merge/tile_spawn_recipe.dart)) |
| [`Tray`](packages/hexablock_engine/lib/src/core/pieces/tray.dart#L16) | `TPiece` | none: the tray only stores and hands out pieces | `LinesPiece` (3 slots) | — | `ColorStack` (3 slots) | — |
| [`IScoringPolicy`](packages/hexablock_engine/lib/src/core/progress/scoring_policy.dart#L7) | `TState` | none | [`LinesScoringPolicy`](packages/hexablock_engine/lib/src/variants/hexa_lines/lines_scoring_policy.dart) | — | `SortScoringPolicy` | [`MergeScoringPolicy`](packages/hexablock_engine/lib/src/variants/hexa_merge/merge_scoring_policy.dart) |
| [`IProgressModel`](packages/hexablock_engine/lib/src/core/progress/progress_model.dart#L10) | — | — | [`HighScoreProgress`](packages/hexablock_engine/lib/src/core/progress/high_score_progress.dart#L10) | `FitLevelProgress` | `SortLevelProgress` | [`HighScoreProgress`](packages/hexablock_engine/lib/src/core/progress/high_score_progress.dart#L10) |
| [`LineClearRule`](packages/hexablock_engine/lib/src/core/rules/line_clear_rule.dart#L33) | `TCell` | none | `TileColor` (via [`HexaLinesRules`](packages/hexablock_engine/lib/src/variants/hexa_lines/hexa_lines_rules.dart)) | — | — | — |
| [`SlideMergeRule`](packages/hexablock_engine/lib/src/core/rules/slide_merge_rule.dart#L34) | `TCell` | `IMergeable<TCell>` | — | — | — | [`NumberTile`](packages/hexablock_engine/lib/src/variants/hexa_merge/number_tile.dart) (via [`HexaMergeRules`](packages/hexablock_engine/lib/src/variants/hexa_merge/hexa_merge_rules.dart)) |
| [`SnapshotHistory`](packages/hexablock_engine/lib/src/core/memento/snapshot_history.dart#L20) / [`RedoableSnapshotHistory`](packages/hexablock_engine/lib/src/core/memento/redoable_snapshot_history.dart#L8) | `TState, TSnapshot` | `ISnapshotable<TState, TSnapshot>` | — | `FitState, FitSnapshot` (redoable) | — | [`MergeState`](packages/hexablock_engine/lib/src/variants/hexa_merge/merge_state.dart), [`MergeSnapshot`](packages/hexablock_engine/lib/src/variants/hexa_merge/merge_snapshot.dart) (limit 1) |

### Hexa Lines and Hexa Merge — Rules, Capabilities, and Presenters

Both endless high-score variants instantiate the generic engine without modifying `packages/hexablock_engine/lib/src/core/` (NFR-01):

- **Hexa Lines** ([`variants/hexa_lines/`](packages/hexablock_engine/lib/src/variants/hexa_lines/)): [`HexaLinesFactory`](packages/hexablock_engine/lib/src/variants/hexa_lines/hexa_lines_factory.dart) assembles a regular hexagonal board (default radius 4, 61 cells), [`HexaLinesRules`](packages/hexablock_engine/lib/src/variants/hexa_lines/hexa_lines_rules.dart), an initial [`LinesState`](packages/hexablock_engine/lib/src/variants/hexa_lines/lines_state.dart) with a 3-slot [`Tray<LinesPiece>`](packages/hexablock_engine/lib/src/core/pieces/tray.dart) fed by `SeededPieceSource<LinesPiece>` and [`CatalogRecipe`](packages/hexablock_engine/lib/src/variants/hexa_lines/catalog_recipe.dart), `CapabilitySet.none()` (no undo), and `HighScoreProgress`. `HexaLinesRules` validates non-rotating `LinesPiece` placements (1–5 cells), clears completed rows along all three axes simultaneously via `LineClearRule<TileColor>`, emits [`LinesCleared`](packages/hexablock_engine/lib/src/variants/hexa_lines/lines_events.dart), scores `cellsPlaced + 10 * L * L * streak` via [`LinesScoringPolicy`](packages/hexablock_engine/lib/src/variants/hexa_lines/lines_scoring_policy.dart), refills the tray once all 3 pieces are used, and ends lost when no offered piece fits. [`LinesPresenter`](packages/hexablock_adapters/lib/src/variants/hexa_lines/lines_presenter.dart) maps `Gesture.drop` to `LinesMove` and projects board tiles, remaining tray pieces, `statScore`, and `statStreak` into neutral view data.
- **Hexa Merge** ([`variants/hexa_merge/`](packages/hexablock_engine/lib/src/variants/hexa_merge/)): [`HexaMergeFactory`](packages/hexablock_engine/lib/src/variants/hexa_merge/hexa_merge_factory.dart) assembles a regular hexagonal board, [`HexaMergeRules`](packages/hexablock_engine/lib/src/variants/hexa_merge/hexa_merge_rules.dart), an initial [`MergeState`](packages/hexablock_engine/lib/src/variants/hexa_merge/merge_state.dart) with 2 spawned tiles from `SeededPieceSource<TileSpawn>` and [`TileSpawnRecipe`](packages/hexablock_engine/lib/src/variants/hexa_merge/tile_spawn_recipe.dart), `SnapshotHistory<MergeState, MergeSnapshot>` with limit `1` (1-move undo restoring board, score, piece-source cursor, and `targetReached`, with no redo), and `HighScoreProgress`. `HexaMergeRules` compacts and merges equal [`NumberTile`](packages/hexablock_engine/lib/src/variants/hexa_merge/number_tile.dart) cells along any of the 6 directions via `SlideMergeRule<NumberTile>`, spawns one tile per valid swipe, emits [`TilesMerged`](packages/hexablock_engine/lib/src/variants/hexa_merge/merge_events.dart), [`TileSpawned`](packages/hexablock_engine/lib/src/variants/hexa_merge/merge_events.dart), and [`TargetReached`](packages/hexablock_engine/lib/src/variants/hexa_merge/merge_events.dart) (once on reaching 2048 while continuing play), scores the sum of merged tile values via [`MergeScoringPolicy`](packages/hexablock_engine/lib/src/variants/hexa_merge/merge_scoring_policy.dart), and ends lost when no direction can slide. [`MergePresenter`](packages/hexablock_adapters/lib/src/variants/hexa_merge/merge_presenter.dart) maps `Gesture.swipe` to `MergeMove` and projects `merge-<value>` cells, `statScore`, and the `mergeTarget` notice into neutral view data.

## Design Patterns

The participants of every pattern across all four layers are generated in [docs/domain-model.md §13](docs/domain-model.md#13-patterns). Each pattern has a code excerpt below. `LineClearRule` and `SlideMergeRule` are reusable rules with a single implementation, so they are not Strategies; the variants' `IGameRules` use them.

| Pattern | Category | Where | Why here |
|---|---|---|---|
| Strategy | Behavioral | [`IGameRules`](packages/hexablock_engine/lib/src/core/engine/game_rules.dart) ([`HexaLinesRules`](packages/hexablock_engine/lib/src/variants/hexa_lines/hexa_lines_rules.dart), [`HexaMergeRules`](packages/hexablock_engine/lib/src/variants/hexa_merge/hexa_merge_rules.dart)), [`IScoringPolicy`](packages/hexablock_engine/lib/src/core/progress/scoring_policy.dart) ([`LinesScoringPolicy`](packages/hexablock_engine/lib/src/variants/hexa_lines/lines_scoring_policy.dart), [`MergeScoringPolicy`](packages/hexablock_engine/lib/src/variants/hexa_merge/merge_scoring_policy.dart)), [`IProgressModel`](packages/hexablock_engine/lib/src/core/progress/progress_model.dart), [`IPieceRecipe`](packages/hexablock_engine/lib/src/core/pieces/piece_recipe.dart) ([`CatalogRecipe`](packages/hexablock_engine/lib/src/variants/hexa_lines/catalog_recipe.dart), [`TileSpawnRecipe`](packages/hexablock_engine/lib/src/variants/hexa_merge/tile_spawn_recipe.dart)), [`ITopology`](packages/hexablock_engine/lib/src/core/geometry/topology.dart), `IVariantPresenter` ([`LinesPresenter`](packages/hexablock_adapters/lib/src/variants/hexa_lines/lines_presenter.dart), [`MergePresenter`](packages/hexablock_adapters/lib/src/variants/hexa_merge/merge_presenter.dart)), `IBoardRenderer` | Everything that varies per variant or grid geometry sits behind an interface, so the engine never asks which variant it runs (C-20). Required by §3.3. |
| Abstract Factory | Creational | [`IGameFactory`](packages/hexablock_engine/lib/src/core/engine/game_factory.dart) & [`GameAssembler`](packages/hexablock_engine/lib/src/core/engine/game_assembler.dart); [`HexaLinesFactory`](packages/hexablock_engine/lib/src/variants/hexa_lines/hexa_lines_factory.dart), `HexaFitFactory`, `HexaSortFactory`, [`HexaMergeFactory`](packages/hexablock_engine/lib/src/variants/hexa_merge/hexa_merge_factory.dart) | Each variant creates a coherent family of objects: board, rules with their scoring policy, initial state with its piece source, capabilities, and progress model. Required by §3.3. |
| Builder | Creational | [`BoardBuilder`](packages/hexablock_engine/lib/src/core/board/board_builder.dart), `FitLevelBuilder`, `SortLevelBuilder` | Boards and levels are assembled step by step from configuration or a level file and validated once at `build()` ([ADR-0006](docs/adr/0006-board-and-level-builder-in-the-domain.md)). |
| Singleton (or dependency injection with a single scope) | Creational | [`AudioManager`](app/lib/platform/audio_manager.dart), [`SessionManager`](packages/hexablock_application/lib/src/services/session_manager.dart) | Single-lifecycle managers such as `AudioManager` or `SessionManager`, created once by the composition root with no static accessor (assignment §3.3). |
| Adapter | Structural | [`GameSession`](packages/hexablock_application/lib/src/session/game_session.dart); the repositories, gateways and plugin drivers | `GameSession` adapts each typed engine to the untyped `IPlayableSession` the use cases call; the adapters wrap the database, HTTP and the Flutter plugins behind ports. |
| Facade | Structural | [`AudioManager`](app/lib/platform/audio_manager.dart) behind [`IAudioOutput`](packages/hexablock_application/lib/src/ports/output/audio_output.dart) | The use cases trigger sound through one small interface and never see the audio players. |
| State | Behavioral | [`GamePhase`](packages/hexablock_engine/lib/src/core/phases/game_phase.dart) and [`PlayingPhase`](packages/hexablock_engine/lib/src/core/phases/playing_phase.dart), [`PausedPhase`](packages/hexablock_engine/lib/src/core/phases/paused_phase.dart), [`WonPhase`](packages/hexablock_engine/lib/src/core/phases/won_phase.dart), [`LostPhase`](packages/hexablock_engine/lib/src/core/phases/lost_phase.dart) | Encodes whether moves are accepted and which phase follows a pause, resume, or end without conditionals in [`GameEngine`](packages/hexablock_engine/lib/src/core/engine/game_engine.dart). |
| Observer | Behavioral | [`GameEngine`](packages/hexablock_engine/lib/src/core/engine/game_engine.dart) → [`IStateListener`](packages/hexablock_engine/lib/src/core/events/state_listener.dart) ([`SnapshotHistory`](packages/hexablock_engine/lib/src/core/memento/snapshot_history.dart), [`GameStopwatch`](packages/hexablock_engine/lib/src/core/time/game_stopwatch.dart)); `GameSession` → `ISessionListener`; `ViewModel` → screens; [`GameFeedback`](app/lib/platform/game_feedback.dart) → `IMomentListener` ([`GameSounds`](app/lib/platform/game_sounds.dart), [`PhoneVibration`](app/lib/platform/phone_vibration.dart)) | The engine, session and view models broadcast changes to their listeners without knowing who listens. |
| Memento | Behavioral | [`ISnapshotable`](packages/hexablock_engine/lib/src/core/memento/snapshotable.dart), [`SnapshotHistory`](packages/hexablock_engine/lib/src/core/memento/snapshot_history.dart), [`RedoableSnapshotHistory`](packages/hexablock_engine/lib/src/core/memento/redoable_snapshot_history.dart), [`IRestorable`](packages/hexablock_engine/lib/src/core/engine/restorable.dart); [`MergeState`](packages/hexablock_engine/lib/src/variants/hexa_merge/merge_state.dart) & [`MergeSnapshot`](packages/hexablock_engine/lib/src/variants/hexa_merge/merge_snapshot.dart) | Undo and redo capture and restore only what each variant specifies (FR-45, FR-66), keeping the snapshot opaque to the caretaker. |

**Why Memento and not Command.** §3.3 offers Command for history, undo and redo. The game states are immutable, and undoing a Hexa Merge move must also bring back the random source, so the next tile is the same (MERGE-4). A Command's `undo` would therefore have to keep the whole state before the move, which is exactly what a Memento is. So undo and redo are a Memento kept by a history, and the moves are plain data (Lines, Sort, Merge) or classes that validate and apply themselves (Fit), with no `execute` or `undo` ([docs/domain-model.md §8](docs/domain-model.md#8-undo-snapshots-memento)). The behavioral patterns of the project are Strategy, Observer, State and Memento.

### Strategy — `IGameRules`, `ITopology`, and reusable rules

The four variants share one move cycle but differ in placement validation, resolution (line clearing, cascade transfer, collision merge), end conditions, and board geometry. `GameEngine` delegates every variant-specific step to `IGameRules<TCell, TMove, TState>`, and `Board<TCell>` delegates grid math to `ITopology`, so neither class branches on the variant or hard-codes hexagons.

Excerpt from [`game_engine.dart#L55-L63`](packages/hexablock_engine/lib/src/core/engine/game_engine.dart#L55-L63):

```dart
    final validation = _rules.validate(_state, move);
    if (!validation.accepted) {
      _notify(_change(_state, ChangeCause.moveRejected, validation.reason));
      return false;
    }
    final before = _state;
    final resolution = _rules.resolve(_rules.apply(before, move));
    _phase = _phase.ended(_rules.evaluate(resolution.state));
    _state = resolution.state;
```

### Abstract Factory — `IGameFactory` and `GameAssembler`

Every variant requires a matching family of objects (board shape, rules, initial state, optional capabilities, and progress model) that cannot be mixed across games. `IGameFactory<TCell, TMove, TState>` creates the whole family for one variant, and `GameAssembler` wires both new and resumed games without naming any variant.

Excerpt from [`game_assembler.dart#L32-L42`](packages/hexablock_engine/lib/src/core/engine/game_assembler.dart#L32-L42):

```dart
  AssembledGame<TCell, TMove, TState> _assemble<TCell, TMove, TState>(
    IGameFactory<TCell, TMove, TState> factory,
    TState state,
  ) {
    final engine = GameEngine(factory.createRules(), state);
    return (
      engine: engine,
      capabilities: factory.createCapabilities(engine),
      progressModel: factory.createProgressModel(),
    );
  }
```

### Builder — `BoardBuilder`

Boards can be regular hexagons of a configured radius or arbitrary figures loaded cell by cell from a level file, optionally with initial contents. `BoardBuilder<TCell>` accumulates cells and contents step by step and invokes `Board`'s library-private constructor in `build()`, checking all invariants in one place ([ADR-0006](docs/adr/0006-board-and-level-builder-in-the-domain.md)).

Excerpt from [`board_builder.dart#L24-L38`](packages/hexablock_engine/lib/src/core/board/board_builder.dart#L24-L38):

```dart
  BoardBuilder<TCell> cells(Iterable<Coordinate> cells) {
    _cells
      ..clear()
      ..addAll(cells);
    return this;
  }

  /// Puts [cell] on [at].
  BoardBuilder<TCell> withCell(Coordinate at, TCell cell) {
    _contents[at] = cell;
    return this;
  }

  /// The board, once its invariant holds.
  Board<TCell> build() => Board._(_topology, _cells.toList(), _contents);
```

### State — `GamePhase`

A game moves through explicit lifecycle phases (`PlayingPhase`, `PausedPhase`, `WonPhase`, `LostPhase`) that govern whether moves and restores are accepted and which transitions are valid. Representing each phase as a subclass of `GamePhase` eliminates status conditionals inside `GameEngine` and ensures terminal phases cannot transition back to play.

Excerpt from [`playing_phase.dart#L25-L36`](packages/hexablock_engine/lib/src/core/phases/playing_phase.dart#L25-L36):

```dart
  @override
  GamePhase paused() => const PausedPhase();

  @override
  GamePhase resumed() => this;

  @override
  GamePhase ended(GameEnd end) => switch (end) {
    GameEnd.ongoing => this,
    GameEnd.won => const WonPhase(),
    GameEnd.lost => const LostPhase(),
  };
```

### Observer — `GameEngine` and `IStateListener`

Undo histories, the Fit stopwatch, and the game session all react to moves, pauses, resumes, and restores, while the engine must stay unaware of optional capabilities or UI concerns. `GameEngine` broadcasts one `StateChange<TState>` per transition to every registered `IStateListener<TState>`, iterating over a defensive copy so listeners can unsubscribe safely.

Excerpt from [`game_engine.dart#L133-L138`](packages/hexablock_engine/lib/src/core/engine/game_engine.dart#L133-L138):

```dart
  // Over a copy, so a listener may add or remove listeners while notified.
  void _notify(StateChange<TState> change) {
    for (final listener in List.of(_listeners)) {
      listener.onStateChanged(change);
    }
  }
```

### Memento — `ISnapshotable`, `SnapshotHistory`, and `RedoableSnapshotHistory`

Each undoable state acts as the originator (`ISnapshotable<TSelf, TSnapshot>`), deciding which fields revert and which survive undo (for example, keeping Fit's move count and clock). `SnapshotHistory` (and its subclass `RedoableSnapshotHistory`) acts as the caretaker, storing opaque snapshots and restoring them into `GameEngine` through `IRestorable<TState>` only when the current phase permits it.

Excerpt from [`snapshot_history.dart#L86-L97`](packages/hexablock_engine/lib/src/core/memento/snapshot_history.dart#L86-L97):

```dart
  @override
  bool undo() {
    if (!canUndo) {
      return false;
    }
    final snapshot = _past.removeLast();
    if (!_restored(snapshot)) {
      _past.add(snapshot);
      return false;
    }
    return true;
  }
```

### Singleton by injection — `AudioManager` and `SessionManager`

The app needs exactly one audio manager (one music player, one effects player) and one session manager, but a static `instance` would hide the dependency and make tests share state. So `CompositionRoot` creates each once and passes the same object to everyone who needs it; tests pass their own (assignment §3.3 accepts dependency injection with a single scope).

Excerpt from [`composition_root.dart#L143-L147`](app/lib/composition_root.dart#L143-L147) and [`#L229`](app/lib/composition_root.dart#L229):

```dart
    return AudioManager(
      AudioplayersEffectsPlayer(),
      AudioplayersMusicPlayer(AudioPlayer()),
      'audio/music_loop.wav',
    );
  // ...
    final sessionManager = SessionManager(const []);
```

### Adapter — `GameSession`

Each engine is typed by its variant (`GameEngine<NumberTile, MergeMove, MergeState>`), but the use cases must run any game without naming it. `GameSession<TCell, TMove, TState>` adapts a typed engine to the untyped `IPlayableSession`: the presenter turns the player's gesture into the variant's move, and the engine plays it.

Excerpt from [`game_session.dart#L141-L150`](packages/hexablock_application/lib/src/session/game_session.dart#L141-L150):

```dart
  @override
  bool submit(PlayerIntent intent) {
    if (!_presenter.understands(intent)) {
      return false;
    }
    final move = _presenter.toMove(intent, _engine.state);
    final accepted = _engine.submit(move);
    _hasMoves = _hasMoves || accepted;
    return accepted;
  }
```

### Facade — `AudioManager`

Sound involves the loaded players of the effects, the player of the music, the effects and music switches and whether the app is in the foreground. The preferences use cases see one operation of `IAudioOutput`, and the sounds of the game two of `IGameAudio`.

Excerpt from [`audio_manager.dart#L56-L64`](app/lib/platform/audio_manager.dart#L56-L64):

```dart
  @override
  void prepare(Set<String> assets) => _effects.prepare(assets);

  @override
  void play(String asset) {
    if (_effectsOn && _inForeground) {
      _effects.play(asset);
    }
  }
```

## SOLID Principles

Every principle is applied in the engine core and its adapter boundary; each example below links directly to the implementation.

### S — Single Responsibility Principle (SRP)

Grid geometry ([`HexTopology`](packages/hexablock_engine/lib/src/core/geometry/hex_topology.dart)), immutable board storage ([`Board`](packages/hexablock_engine/lib/src/core/board/board.dart)), and line-clearing logic ([`LineClearRule`](packages/hexablock_engine/lib/src/core/rules/line_clear_rule.dart)) are separate classes with distinct reasons to change. `Board<TCell>` never computes axial coordinates itself; it delegates row traversal, directions, and slide ordering to its injected `ITopology`.

Excerpt from [`board.dart#L99-L110`](packages/hexablock_engine/lib/src/core/board/board.dart#L99-L110):

```dart
  List<List<Coordinate>> get rows => List.unmodifiable([
    for (var axis = 0; axis < _topology.axisCount; axis++)
      for (final row in _topology.rowsAlong(axis, _cells))
        List<Coordinate>.unmodifiable(row),
  ]);

  /// The number of directions of the topology.
  int get directionCount => _topology.directionCount;

  /// The board's cells, nearest the edge in direction [towards] first.
  List<Coordinate> orderedTowards(int towards) =>
      List.unmodifiable(_topology.orderedTowards(towards, _coordinates));
```

### O — Open/Closed Principle (OCP)

[`GameEngine`](packages/hexablock_engine/lib/src/core/engine/game_engine.dart) is closed for modification and open for extension: adding a fifth puzzle variant or a new board shape means implementing [`IGameRules`](packages/hexablock_engine/lib/src/core/engine/game_rules.dart) or [`ITopology`](packages/hexablock_engine/lib/src/core/geometry/topology.dart), never editing the engine's move cycle.

Excerpt from [`game_engine.dart#L51-L63`](packages/hexablock_engine/lib/src/core/engine/game_engine.dart#L51-L63):

```dart
  bool submit(TMove move) {
    if (!_phase.acceptsMoves) {
      return false;
    }
    final validation = _rules.validate(_state, move);
    if (!validation.accepted) {
      _notify(_change(_state, ChangeCause.moveRejected, validation.reason));
      return false;
    }
    final before = _state;
    final resolution = _rules.resolve(_rules.apply(before, move));
    _phase = _phase.ended(_rules.evaluate(resolution.state));
    _state = resolution.state;
```

### L — Liskov Substitution Principle (LSP)

Any [`IGameFactory`](packages/hexablock_engine/lib/src/core/engine/game_factory.dart) and [`IGameRules`](packages/hexablock_engine/lib/src/core/engine/game_rules.dart) implementation can replace another inside [`GameAssembler`](packages/hexablock_engine/lib/src/core/engine/game_assembler.dart) and [`GameEngine`](packages/hexablock_engine/lib/src/core/engine/game_engine.dart) without type checks or behavioral surprises. Likewise, [`SeededPieceSource`](packages/hexablock_engine/lib/src/core/pieces/seeded_piece_source.dart) and [`FixedPieceSource`](packages/hexablock_engine/lib/src/core/pieces/fixed_piece_source.dart) are fully substitutable behind [`IPieceSource`](packages/hexablock_engine/lib/src/core/pieces/piece_source.dart), and the engine test suite instantiates the engine with a variant-independent `TestTile` (C-23c).

Excerpt from [`game_assembler.dart#L22-L30`](packages/hexablock_engine/lib/src/core/engine/game_assembler.dart#L22-L30):

```dart
  AssembledGame<TCell, TMove, TState> newGame<TCell, TMove, TState>(
    IGameFactory<TCell, TMove, TState> factory,
  ) => _assemble(factory, factory.createInitialState(factory.createBoard()));

  /// A resumed game: the same as [newGame], but from a saved [state].
  AssembledGame<TCell, TMove, TState> resumeGame<TCell, TMove, TState>(
    IGameFactory<TCell, TMove, TState> factory,
    TState state,
  ) => _assemble(factory, state);
```

### I — Interface Segregation Principle (ISP)

Optional game capabilities are split into three minimal interfaces — [`IUndoable`](packages/hexablock_engine/lib/src/core/capabilities/undoable.dart), [`IRedoable`](packages/hexablock_engine/lib/src/core/capabilities/redoable.dart), and [`ITimed`](packages/hexablock_engine/lib/src/core/capabilities/timed.dart) — composed inside [`CapabilitySet`](packages/hexablock_engine/lib/src/core/capabilities/capability_set.dart). Hexa Merge supports undo without redo, Hexa Fit supports all three, and Hexa Lines and Hexa Sort support none; no variant implements empty methods it does not need.

Excerpt from [`capability_set.dart#L70-L80`](packages/hexablock_engine/lib/src/core/capabilities/capability_set.dart#L70-L80):

```dart
  /// Whether the game can undo a move now.
  bool get canUndo => _undoable?.canUndo ?? false;

  /// Undoes the last move when the game can; answers whether it was restored.
  bool undo() {
    final undoable = _undoable;
    if (undoable == null || !undoable.canUndo) {
      return false;
    }
    return undoable.undo();
  }
```

### D — Dependency Inversion Principle (DIP)

High-level domain classes never depend on concrete random generators or system clocks. [`SeededPieceSource`](packages/hexablock_engine/lib/src/core/pieces/seeded_piece_source.dart) depends on the domain output port [`IRandomSource`](packages/hexablock_engine/lib/src/core/random/random_source.dart) and [`GameStopwatch`](packages/hexablock_engine/lib/src/core/time/game_stopwatch.dart) depends on [`IClock`](packages/hexablock_engine/lib/src/core/time/clock.dart); the concrete [`Mulberry32`](packages/hexablock_adapters/lib/src/random/mulberry32.dart) algorithm lives in `hexablock_adapters` and depends inward on `IRandomSource` ([ADR-0011](docs/adr/0011-seeded-generator-as-an-adapter.md)).

Excerpt from [`seeded_piece_source.dart#L24-L32`](packages/hexablock_engine/lib/src/core/pieces/seeded_piece_source.dart#L24-L32):

```dart
  @override
  PieceDraw<TPiece> next() {
    final draw = _recipe.draw(_random);
    return (piece: draw.value, rest: SeededPieceSource(draw.next, _recipe));
  }

  @override
  IPieceSource<TPiece> restoredAt(int cursor) =>
      SeededPieceSource(_random.atState(cursor), _recipe);
```

## AOP

The app implements no aspect: C-08 requires one only in the backend. The API wraps its generic use cases with decorators for authorization, logging and resilience; its README explains the strategy in [AOP](https://github.com/hexablock-ucab/hexablock-api#aop).

## Offline play and sync

The game is fully playable as a guest and without a network connection ([FR-11](docs/requirements.md), [FR-15](docs/requirements.md), [ADR-0009](docs/adr/0009-offline-sync.md)). All bundled levels ship inside the app (`app/assets/levels/`), local progress is stored in SQLite (`DriftProgressRepository`) keyed by `ProgressOwner` (`guest` or `userId`) with a per-`(owner, gameId)` pending-sync queue, the Bearer JWT is stored exclusively via `ISessionStore` (`SecureSessionStore` → `flutter_secure_storage`), and device preferences and saved in-progress games stay strictly local. Saved games and the last game played are keyed by the same owner, so accounts that share a phone never see each other's games ([ADR-0009 §6](docs/adr/0009-offline-sync.md)).

**Base URL configuration:** the app talks to the deployed API, `https://hexablock-api-200z.onrender.com/api/v1`, with no option needed. To develop against a local `hexablock-api`, run or build with `--dart-define=API_BASE_URL=http://localhost:3000/api/v1`. Every remote gateway uses a 60-second request timeout so background sync survives free-tier cold starts without blocking play.

**When synchronization runs (`SyncWithServerUseCase` & `SyncController`):**

1. **On launch** (`HomeViewModel.load`), non-blocking in the background (downloads new/updated levels even for guests; syncs progress if signed in).
2. **Immediately after registration or sign-in** (`RegisterUseCase`, `SignInUseCase`), syncing all registered variants so offline guest progress merges with the account at once.
3. **On connectivity recovery** (`SyncController` subscribed to `IConnectivity.whenOnline` via `ConnectivityPlusMonitor`).
4. **After finishing a level or endless game** (`GameViewModel.apply`), silently in the background.
5. **On demand** from the Account screen or the Home sync status chip.

| Situation | What the app does |
|---|---|
| No connection | All four variants remain playable offline; improvements save to SQLite under the active owner and stay queued in `pending_sync`. `SyncWithServerUseCase` returns `SyncStatus.offline` without touching local data; the leaderboard shows a non-blocking offline notice. |
| The API is unreachable or returns an error | Transport timeouts and `5xx` responses keep local records and pending marks intact so the next sync retries automatically. `401 UNAUTHORIZED` clears **only** the stored session in `ISessionStore`, keeps every local record and pending mark untouched, and invites the player to sign in again. Permanent `400`/`404` rejections for a single level entry omit only the offending item from the outbound retry while keeping it on the device. |
| The player is not signed in | Guest progress is stored under `ProgressOwner.guest()`. Public incremental level sync (`GET /levels?updatedAfter=...`) still runs when online; progress sync runs once the player registers or signs in, moving guest records into the signed-in account without touching any other account's local progress. |
| A level is new or changed on the server | `HttpLevelGateway` downloads levels updated since the stored server `syncedAt` cursor. Each level is validated individually through its variant's domain builder (`FitLevelBuilder` / `SortLevelBuilder`) before being stored in SQLite; malformed levels are discarded individually, valid ones merge with bundled assets by highest `version`, and the server's `syncedAt` becomes the next cursor. |
| The same progress changed on two devices | `PUT /progress/sync` delegates cross-device merge to the API (highest score / union of completed levels / best `RANK-1` result per level, commutative and idempotent). When the response returns, `GameProgressSync` reconciles it against current local storage with `IVariantModule.isBetter` so any better record achieved while the request was in flight is preserved and kept pending for the next sync — a record is never worsened ([FR-12](docs/requirements.md)). |

## Levels

The levels have one source: the `levels/` folder of [hexablock-api](https://github.com/hexablock-ucab/hexablock-api), one JSON file per level in `<gameId>/`, following the level schema published there. The app bundles a copy in `app/assets/levels/` so it plays offline:

```bash
node tool/sync-levels.mjs            # copy the levels of hexablock-api main into app/assets/levels
node tool/sync-levels.mjs --check    # compare only; exit 1 and list every difference
```

The script writes only level files and records the commit it copied in `source.json`; once the copy exists, CI fails when it differs from the API.

How the app reads a level ([ADR-0006](docs/adr/0006-board-and-level-builder-in-the-domain.md)):

1. `FlutterAssetReader` (`app/lib/platform/`) reads the file from the bundle.
2. `LevelMapper` (`hexablock_adapters`) turns the JSON into a `LevelDto` and a `LevelHeader`, which checks `L1`.
3. `FitLevelMapper` or `SortLevelMapper` hands the raw values to `FitLevelBuilder` or `SortLevelBuilder`. The builder resolves the topology and refuses a cell outside it (`L2`); `FitLevel` and `SortLevel` check their own rules (`F1`–`F4`, `S1`, `S2`, as in the level format of the API repository) and refuse with `InvalidValueError` and the code of the failed check. A color outside the palette or an unknown topology is refused too; a field the format does not define is ignored.

The same path checks every level downloaded from the API (ADR-0009). Hexa Fit has at least 15 levels and Hexa Sort at least 10, designed by hand with progressive difficulty. The tests build every bundled level, check that each invalid fixture of the API fails at the same check, play the solution of every Fit level (`F5`), and draw the shared tray vector from `hexa-sort-001`. The Sort thresholds come from a simulation tool of the API repository, which plays each level with the same generator as the app.

To add or change a level: change it in hexablock-api (with its `version` raised), merge there, then run `node tool/sync-levels.mjs` here and commit the copy.

## Getting Started

Prerequisites, with the versions the team uses (CI pins the same Flutter version):

| Tool | Version |
|---|---|
| Flutter (stable channel) | 3.47.8, pinned until the defense ([ADR-0002](docs/adr/0002-flutter-and-dart.md)) |
| Dart (bundled with Flutter) | 3.13.7 |
| Node.js (git hooks and quality gates only) | 22 or newer |
| Android Studio or the Android SDK | for Android builds |
| A Mac with macOS 14 or newer, Xcode and CocoaPods | for iOS builds ([ADR-0008](docs/adr/0008-ios-install-from-a-mac.md)) |

The repository is a Dart pub workspace with one package per Clean Architecture layer ([ADR-0003](docs/adr/0003-clean-architecture-as-dart-packages.md)):

| Folder | Layer |
|---|---|
| `packages/hexablock_engine` | 1. Entities (pure Dart) |
| `packages/hexablock_application` | 2. Use cases and ports (pure Dart) |
| `packages/hexablock_adapters` | 3. Interface adapters (plain Dart) |
| `app/` | 4. Flutter app and composition root |

Material widgets come from the `material_ui` package (`import 'package:material_ui/material_ui.dart'`), not from `package:flutter/material.dart`, which Flutter deprecates ([ADR-0002](docs/adr/0002-flutter-and-dart.md)).

```bash
npm install          # once after cloning: git hooks (commit message and pre-push checks)
flutter pub get      # at the repository root: resolves every package of the workspace
cd app
flutter run          # on a connected device or emulator
```

### Install on a phone

- **Android:** download the APK from the latest [GitHub Release](https://github.com/hexablock-ucab/hexablock-app/releases/latest).
- **iOS:** installed directly from a Mac with Xcode, without TestFlight ([ADR-0008](docs/adr/0008-ios-install-from-a-mac.md)). Open `app/ios/Runner.xcworkspace`, choose your own Apple ID as the signing team, connect the iPhone and run. With a free account:
  - A bundle identifier can be registered by one Apple ID only. If `ve.edu.ucab.hexablock.hexablockApp` is taken by a teammate's account, change it locally to a unique one and do not commit that change.
  - Never commit `DEVELOPMENT_TEAM`: the signing team is personal, so `project.pbxproj` keeps none.
  - An installation signed with a free account expires after 7 days; run it again from Xcode to renew it.

### Preview on your phone (Windows, no Mac)

Two ways, both from a Windows PC and an iPhone. Run the commands at the repository root, after `flutter pub get`.

**1. In the browser, in seconds** (to work on the look). The PC and the iPhone are on the same Wi-Fi.

```powershell
powershell -ExecutionPolicy Bypass -File tool/serve-lan.ps1          # development, with hot reload
powershell -ExecutionPolicy Bypass -File tool/serve-lan-release.ps1  # optimized build, to judge speed and animations
```

- The script prints the address for the iPhone. The first time it asks for administrator rights to open that port in Windows Firewall, for private networks only.
- In development, open `http://localhost:8081` on the PC and the printed address on the iPhone, **one tab each**. Save a file, then press `r` in the terminal: both reload and keep their state (`R` restarts the app, `q` quits). Each browser has its own Flutter server, because Flutter 3.47.8 loses hot reload when two browsers share one.
- In Safari, *Share > Add to Home Screen* opens it full screen with the HexaBlock icon.
- The web version is a preview, not a delivery. Each address keeps its own progress in the browser, apart from the phone app. Browsers hold the music back until you interact (switch it off and on in Settings), and signing in will not work over the plain HTTP of the local network, because the secure storage needs HTTPS.

**2. As an installed app** (to check the real thing): GitHub builds an unsigned IPA and Sideloadly installs it with a free Apple ID. See [docs/ios-sideload.md](docs/ios-sideload.md).

The web build runs SQLite as WebAssembly: `app/web/sqlite3.wasm` and `app/web/drift_worker.js` are the released files of [sqlite3.dart](https://github.com/simolus3/sqlite3.dart/releases) and [drift](https://github.com/simolus3/drift/releases) for the versions of `pubspec.lock`. After upgrading either package, run `node tool/fetch-web-sqlite.mjs`; a test of the tools fails in CI until you do. From `app/`, `flutter test tool/draw_app_icons.dart` redraws the icons and the launch images of every platform.

## Running Tests

Run every check of the CI from the repository root:

```bash
dart format --output=none --set-exit-if-changed .
flutter analyze --fatal-infos --fatal-warnings
node tool/run-tests.mjs              # flutter test --coverage in each package; fails if a package with code runs no test
node tool/check-coverage.mjs         # 90% line coverage minimum in the engine and the use cases
node tool/check-architecture.mjs     # Clean Architecture import rules
node tool/check-test-names.mjs       # should_<result>_when_<condition>
node tool/check-readme.mjs           # README excerpts, links and paths
node --test "tool/**/*.test.mjs"     # tests of the tools themselves
node tool/generate-ui.mjs --check    # generated texts and colors match docs/ui
node tool/sync-levels.mjs --check    # bundled levels match hexablock-api
node tool/check-openapi-sync.mjs     # the contract copy matches hexablock-api
node tool/class-model/generate.mjs --check   # the diagrams match the class model, and the model follows the UML rules
dart run tool/model_check/bin/check.dart     # the class model and the Dart code say the same, in both directions
```

To test one package only, run `flutter test` inside its folder.

## AI Usage Documentation

How the team uses AI tools, with the prompts, results, corrections and a critical evaluation: [AI_USAGE.md](AI_USAGE.md).

## Contributing

Conventional Commits, branch naming, quality gates and the pull request process: [CONTRIBUTING.md](CONTRIBUTING.md).

## Team

| Member | GitHub | Main areas |
|---|---|---|
| Eduard Velasco | [Eduardvs13](https://github.com/Eduardvs13) | Generic engine, Hexa Lines, client architecture |
| Valentina Maza | [valenmaza](https://github.com/valenmaza) | User interface, Hexa Fit, Hexa Sort, level design |
| Ali Dahouk | [AS18DC](https://github.com/AS18DC) | API: authentication, progress, leaderboards, levels, deployment |

The areas follow the current work plan and say who leads each part; every member can explain any part of the project.

## Credits

Third-party code, algorithms, tools and assets: [THIRD_PARTY_NOTICES.md](THIRD_PARTY_NOTICES.md).

## License

[MIT](LICENSE) © 2026 Valentina Maza, Ali Dahouk, Eduard Velasco.
