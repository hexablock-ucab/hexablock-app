# Extensibility Guide

How to extend HexaBlock Suite **without modifying the engine** (NFR-01, NFR-02). This guide is a deliverable (C-12) and the script for the live demonstration in the defense.

Every name in this guide is a class of the domain model ([`docs/domain-model.md`](domain-model.md), [`docs/diagrams/class-model.json`](diagrams/class-model.json)); once the code of a class exists, the class carries the same name. The names the assignment uses (`HexBoard<TCell>`, `HexCoord`, `IRandomSeeded`, …) map to the model's in [`docs/domain-model.md` §3.4](domain-model.md#34-names-of-the-assignment-and-names-of-the-model).

Packages follow ADR-0003 and the folders of `docs/domain-model.md` §2: in `hexablock_engine` the generic engine lives under `core/` and each variant under `variants/<id>/`; `hexablock_application` is generic; in `hexablock_adapters` only `variants/<id>/` belongs to one variant; `app/` is generic except the composition root, which wires the variants. Each section lists the files to **create**, the files to **configure** and the files that must **not change**.

## Extension points

[![The generic engine and its numbered extension points in the center, two variants on each side with the class that fills each point, and a fifth variant below](diagrams/extensibility.png)](diagrams/extensibility.svg)

The diagram numbers the generic classes that a class of a variant realizes, specializes or binds. The table adds the dimensions that change by configuration or outside a variant.

Each dimension of variability of the assignment (§1.5) has its place; `docs/domain-model.md` §3.3 shows how each variant fills it.

| Extension point | Interface | Existing implementations | Created or registered by | Source |
|---|---|---|---|---|
| Variant (the whole game) | `IVariantModule` (layer 2; `savesGames()` says whether `resumeSession` applies) | `HexaLinesModule`, `HexaFitModule`, `HexaSortModule`, `HexaMergeModule` | `CompositionRoot`, into `VariantRegistry` | C-20 |
| Variant engine | `GameEngine<TCell, TMove, TState>`, bound by a typedef (`«bind»`), never subclassed | `HexaLinesEngine`, `HexaFitEngine`, `HexaSortEngine`, `HexaMergeEngine` | the variant's typedef | C-19c |
| Variant family | `IGameFactory<TCell, TMove, TState>` (Abstract Factory) | `HexaLinesFactory`, `HexaFitFactory`, `HexaSortFactory`, `HexaMergeFactory` | the variant's module | §3.3 |
| Game rules (resolution, end of game) | `IGameRules<TCell, TMove, TState>` | `HexaLinesRules`, `HexaFitRules`, `HexaSortRules`, `HexaMergeRules` | the variant's factory | C-19b |
| Cell content | type argument `TCell`; `IMergeable<T>` when cells merge | `TileColor`, `int`, `ColorStack`, `NumberTile` | the variant's typedef (`«bind»`) | C-19a, C-19f |
| Scoring | `IScoringPolicy<TState>` (Strategy) | `LinesScoringPolicy`, `SortScoringPolicy`, `MergeScoringPolicy` | the variant's factory, into its rules | C-19e |
| Progress | `IProgressModel` (Strategy) | `HighScoreProgress`, `FitLevelProgress`, `SortLevelProgress` | the variant's factory | C-19e |
| Result | the statistics of `GameOutcome` and `GameResult`, key → value | `score`; `stars`, `moves`, `seconds` | the variant's rules (`outcomeOf`) and progress model | P-1, NFR-01 |
| Piece source | `IPieceSource<TPiece>`, `IPieceRecipe<TPiece>`; `Tray<TPiece>` when the player chooses among several offered pieces | `SeededPieceSource` with `CatalogRecipe`, `StackRecipe`, `TileSpawnRecipe`; `FixedPieceSource`; `Tray<LinesPiece>` and `Tray<ColorStack>` of 3 slots | the variant's factory or level; the state holds its tray | C-19d, FR-31 |
| State that can be undone | `ISnapshotable<TSelf, TSnapshot>` (Memento originator), only when the variant offers undo | `FitState`, `MergeState` | the variant's state | C-21 |
| Events of one variant | subclasses of `GameEvent` (Observer) | `LinesCleared`; `StackTransferred`, `BlockRemoved`; `TilesMerged`, `TileSpawned`, `TargetReached` | the variant's rules, which return them | §3.3 |
| Undo, redo, timer | `IUndoable`, `IRedoable`, `ITimed` in a `CapabilitySet` | `SnapshotHistory`, `RedoableSnapshotHistory`, `GameStopwatch` | the variant's factory (`createCapabilities`) | C-21 |
| Intents, views and notices of one variant | `IVariantPresenter<TMove, TState>` (layer 2 port): `understands`/`toMove`, `present` (the `SessionView` with its `TrayUse` and `hintKeys`), `noticeOf` (its own events → `Notice`); a variant with levels implements `ILevelPresenter<TLevel, TMove, TState>` (layer 3), whose `forLevel` gives the presenter that also tells how the game goes against its level | `LinesPresenter`, `FitPresenter`, `SortPresenter`, `MergePresenter` | the variant's module, into its `GameSession` | C-20, C-22 |
| Saved game in progress | `IStateCodec<TState>` (layer 2 port) | `LinesStateMapper`, `FitStateMapper`, `SortStateMapper`, `MergeStateMapper` | the variant's module | FR-16 |
| Level file | a level entity and its builder (GoF Builder) | `FitLevel` with `FitLevelBuilder`, `SortLevel` with `SortLevelBuilder`, directed by `FitLevelMapper`, `SortLevelMapper` | the variant's module; `DriftLevelRepository` finds the files of every game in `assets/levels/<gameId>/` through `IAssetReader.pathsIn` | ADR-0006, FR-04 |
| Lines piece catalog | configuration asset `app/assets/catalogs/hexa-lines.json` | read by `AssetLinesCatalog` (checks 1–5 cells and a known color) | `CompositionRoot`, which loads it once and gives it to `HexaLinesModule` | LINES-5 |
| Cell shape | `ITopology` (Strategy) and `IBoardRenderer` | `HexTopology`, `HexBoardRenderer` | `CompositionRoot`, into `TopologyRegistry` | ADR-0004, C-31 |
| Random algorithm | `IRandomSource` | `Mulberry32` (layer 3) | `CompositionRoot` | ADR-0011 |
| Persistence, network, audio, connectivity | the output ports of layers 2 and 3 | `Drift…Repository`, `KeyValuePreferencesRepository`, `SecureSessionStore`, `AudioManager` and the plugin drivers (`Http…Gateway`, `ConnectivityPlusMonitor`) | `CompositionRoot` | ADR-0007, ADR-0012, NFR-02 |

## The engine never changes

These classes are written once and serve every variant. No step below edits them (NFR-01; the CI rule `engine-has-no-variant-conditionals` forbids a variant name in `core/`):

- **Domain, `core/`:** `GameEngine`, `IGameRules`, `IGameFactory`, `GameAssembler`, `Board`, `BoardBuilder`, `Coordinate`, `ITopology`, `TopologyRegistry`, `Shape`, the phases (`GamePhase` and its four phases), `GameEvent`, `StateChange`, `IStateListener`, `CapabilitySet`, the histories, `GameStopwatch`, `IRandomSource`, the piece sources, `IScoringPolicy`, `IProgressModel`, `GameOutcome`, `GameResult`, `LevelHeader`, `LevelCatalog`, `LineClearRule`, `SlideMergeRule`.
- **Use cases:** every input port and use case, `SessionManager`, `CurrentPlayer`, `GameSession`, `IPlayableSession`, `IVariantModule`, `VariantRegistry`, the output ports, the request and response models.
- **Adapters and app:** the repositories (including `DriftLevelRepository`: it lists the level folder of any game id), gateways, view models and controllers, the screens (`HomeScreen`, `LevelSelectScreen`, `GameScreen`: it draws the tray, the hint and the notices from the `SessionView`, `SessionUpdate` and `GameViewModel`, and never names a variant), `IBoardRenderer`, `HexBoardRenderer`, `FlutterAssetReader`.

## 1. Add a fifth variant (for example Hexa Fill)

Hexa Fill (assignment §3.1): paint cells under constraints. Say its cell holds a paint color, its move paints one cell, and it is level-based with stars.

**Create** (`<id>` = `hexa_fill`, game id `"hexa-fill"`):

| Layer | File (folder `variants/hexa_fill/`) | What it is |
|---|---|---|
| 1 | `fill_state.dart` | `FillState`: the board, what the level demands, the moves; its transitions (`withPainted`) and questions (`isSolved()`); immutable, it checks its invariants in its constructor |
| 1 | `fill_move.dart` | `typedef FillMove = ({Coordinate at, TileColor color});`: the cell to paint and the color (a record; `HexaFillRules.validate` checks it) |
| 1 | `hexa_fill_rules.dart` | `HexaFillRules implements IGameRules<TileColor, FillMove, FillState>`: validate, apply, resolve, evaluate, and `outcomeOf` with the statistics the variant measures (for example `moves` and a new `painted`) |
| 1 | `hexa_fill_factory.dart` | `HexaFillFactory implements IGameFactory<TileColor, FillMove, FillState>`: board from the level, rules, initial state, `CapabilitySet` (for example undo with a `SnapshotHistory` if the state implements `ISnapshotable`), progress model |
| 1 | `hexa_fill_engine.dart` | `typedef HexaFillEngine = GameEngine<TileColor, FillMove, FillState>;` (the `«bind»`) |
| 1 | `fill_level.dart`, `fill_level_builder.dart`, `fill_level_progress.dart` | the level entity (its checks, its empty board, its stars), its builder (assembles a level file) and its `IProgressModel` (which statistics earn stars, and its RANK-1 order) |
| 3 | `hexa_fill_module.dart` | `HexaFillModule implements IVariantModule`: maps the level document, builds the factory, `GameAssembler().newGame(factory)`, wraps the engine in a `GameSession` with its presenter; `checkLevel` runs its level builder; `isBetter` is its progress model's order |
| 3 | `fill_presenter.dart` | `FillPresenter implements IVariantPresenter<FillMove, FillState>`: understands a tap (`Gesture.tap`) and turns it into a `FillMove`; the state → `SessionView` (fills, labels, stats, how the tray is used as a `TrayUse` literal, and the translation keys of the hint under the board); `noticeOf` turns its own events into a `Notice` (key and values) or answers an empty key |
| 3 | `fill_level_mapper.dart` | `FillLevelMapper`: level document → `FillLevel` through `FillLevelBuilder` |
| ui | entries in `docs/ui/l10n/app_es.arb` and `app_en.arb`, then `node tool/generate-ui.mjs` | its name and rules (`nameKey`, `rulesKey`), one label per new statistic key, its hint and notice keys, its How to play steps and, for a level game, its level-select hint |
| ui | `--variant-fill` in both themes of `docs/ui/src/tokens.css`, then `node tool/generate-ui.mjs`, which rewrites `docs/ui/tokens.json` and the Dart constants | the color of its card, How to play and Continue (`DesignColors.gameColor` reads `variant-<name>` for `hexa-<name>`) |
| data | `levels/hexa-fill/*.json` in `hexablock-api`, copied to `app/assets/levels/hexa-fill/` by `node tool/sync-levels.mjs` | its levels, with `"gameId": "hexa-fill"` (a new value in the API level schema) |
| tests | `test/variants/hexa_fill/…` | rule tests through `GameEngine` with a seeded fake source; a level-loading test with the real files |

**Configure** (additions only):

- `app/lib/composition_root.dart`: register the module in `VariantRegistry`, with the scoring policy and resolution rule it is built with.
- `app/lib/variants/fill_presentation.dart` (new) and one line in `variant_presentations.dart`: everything the screens need to show it — How to play, the thumbnail of its card, its ranking miniature, its sounds, its renderer if it draws tiles its own way, the sample board of its entry or the look of its level select, what it says when it is lost, and whether its ranking is timed (`VariantPresentation`). No screen changes.
- `app/pubspec.yaml`: for a level game, declare its folder `assets/levels/hexa-fill/` under `flutter: assets:` (Flutter bundles only the folders listed there, one level deep). Nothing else names its levels: `DriftLevelRepository` lists that folder.
- `app/lib/rendering/board_palette.dart`: only if the presenter emits a fill key that is not a tile color, `piece-<id>` or `merge-<value>`.
- A kind of motion the screen does not have yet: an `EffectAnimator` in `app/lib/game/effects/` and one line in `StandardAnimators` (`composition_root.dart`). It plays what the effects of a move report, after a drop or a swipe, through `IAnimationHost`; `GameScreen` does not change.
- Audio: the sounds of one pitch play for any variant. If it needs a run of pitches (`land`, `pop`, `merge`), the `soundRuns` of its presentation entry has them ready when the game opens.
- Idle hint (FR-70): a variant whose pieces are picked from the tray, or that is played by swipes, has it with no code: `HintPlan` finds a valid first move by asking which moves the rules accept.

**An endless fifth variant** follows the same steps without a level entity, level mapper, level folder or level-select hint. Any variant (endless or level-based) that saves games in progress (FR-16) adds a codec `implements IStateCodec<TState>` in `variants/<id>/` and answers `savesGames` true; Continue, pausing, leaving and background saves then work through `ContinueGameUseCase`, `PauseGameUseCase` and `LeaveGameUseCase` unchanged. Its configuration (a radius, a target) is a value the composition root passes to its module.

**Do not change:** everything in *The engine never changes*, the other variants, `GameScreen` and `GameViewModel` (they render the neutral `SessionView`, the `Notice` of each `SessionUpdate` and the game and level each `StartResult` names), `DriftLevelRepository` and the use cases (they reach the variant only through `IVariantModule` and `IPlayableSession`).

**A new kind of result needs no new field (P-1).** A finished game reports its statistics as key → value pairs (`GameOutcome`, `GameResult`, `MoveResult`, `LevelSummary`). Its progress model decides what they are worth, and its module says which figure the game card shows (`IVariantModule.headlineOf`). The screens and use cases know only the four names of `StatFigures` (stars, moves, score, seconds); a variant that measures something new (cells painted, a combo) adds its key, a getter there if a screen shows it apart, and a label. `GameOutcome`, `GameResult`, the response models and the progress repository stay as they are.

**What reaches outside the variant, and only as an addition:**
- A gesture that is not a tap, a drop, a swipe, a rotate or a lift adds a `Gesture` literal and a named constructor of `PlayerIntent` (layer 2), and its recognition in `GameScreen` (layer 4). It touches no class of the engine: a gesture is user interface, and the changes the assignment lists for the defense (§3.1: board size, scoring, piece shape) do not include one. The five gestures cover the four variants and Hexa Fill (decision P-2 of 2026-12-02). The other presenters do not understand the new gesture, so they are untouched (`docs/domain-model.md` §10).
- A cell content the engine must merge implements `IMergeable` and reuses `SlideMergeRule`.
- Something a variant shows on a cell besides its content (an obstacle, a constraint) travels as a key in `CellView.marks`; the renderer needs a symbol for the new key, nothing else.

## 2. Changes the jury may ask for (§3.1)

| Change | Where | What changes | What does not |
|---|---|---|---|
| A new board size | `CompositionRoot` (the `radius` of `HexaLinesModule` or `HexaMergeModule`) or the level file (`board` of Fit or Sort) | one value of configuration | every class |
| A different scoring policy | a new class `implements IScoringPolicy<LinesState>` (or another state) in `variants/<id>/` | one line in `CompositionRoot`, the argument of that variant's module | the factory, the rules, the engine, the use cases |
| A new piece shape | Lines: a new entry `{"color": "<tile color>", "cells": [[q, r], …]}` in `app/assets/catalogs/hexa-lines.json` (LINES-5; `AssetLinesCatalog` refuses a shape outside 1–5 cells or an unknown color when the app starts); Fit: the level file | data only | every class |
| Another resolution rule (clearing, merging, cascade) | a new `implements ILineClearRule<TileColor>`, `ISlideMergeRule<NumberTile>` or `ICascadeRule` | the argument of that variant's module in `CompositionRoot`: one line for Merge and Sort, two for Lines, whose `LinesPresenter` receives the clear rule too | the factory, the rules class, the engine, the use cases |
| A new spawn rule in Merge | a new `IPieceRecipe<TileSpawn>` | one line in `HexaMergeFactory` (`_createPieceSource`) | `SeededPieceSource`, `MergeState` |

## 3. Change a low-level detail (C-31, NFR-02)

| Detail | Create | Configure | Do not change |
|---|---|---|---|
| Square cells instead of hexagons | `SquareTopology implements ITopology` (id `"square"`), `SquareBoardRenderer implements IBoardRenderer` | register the topology in `TopologyRegistry` and pick the renderer in `CompositionRoot`; the value `"square"` in the API level schema | rules, states, use cases, `GameScreen`, `Board` |
| Another database | a new adapter for each repository port (`IProgressRepository`, `ISavedGameRepository`, `ILevelRepository`), or another `AppDatabase` opener | `CompositionRoot` (a new opener: `app/lib/platform/database_opener.dart`) | the use cases and the domain |
| Another key-value or secure store | a new driver for `IKeyValueStore` or `ISecureStorage` (layer 4) | `CompositionRoot` | the repositories (layer 3), the use cases and the domain |
| Another backend | new gateways for `IProgressGateway`, `ILeaderboardGateway`, `IAccountGateway`, `ILevelGateway` | `CompositionRoot` | the use cases and the domain |
| Another random algorithm | a class `implements IRandomSource` in `hexablock_adapters` | `CompositionRoot` | factories, recipes, states; but the levels of Sort were tuned on Mulberry32, so their thresholds must be checked again (`docs/domain-model.md` §9) |
| Another user interface | new widgets and renderer in `app/` | `CompositionRoot` | the view models and everything inward |
| New levels | level files (API `levels/`, then `node tool/sync-levels.mjs`, which copies them to `app/assets/levels/<gameId>/`) | none for an existing game: the folder is already declared and `DriftLevelRepository` lists it (a level 016 of Fit is found as is) | every class |

## 4. Checklist for the demonstration

1. Show the typedef of one variant and its `«bind»` in the [class diagram](diagrams/class-diagram.svg).
2. Show `GameEngine.submit` and that `core/` has no variant name (`node tool/check-architecture.mjs`).
3. Walk section 1 for Hexa Fill: list the files to create, then the files that do not change.
4. For a jury change, point at the row of section 2 and at the class to add.
