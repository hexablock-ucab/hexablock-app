# Domain model (D1)

The classes of the generic engine, of the four variants and of the layers around them: what each class holds, what it does, which requirement or game rule it serves, its layer and its pattern.
It is the base of the class diagram (D7) and of the code.

- **Source of truth.** [`docs/diagrams/class-model.json`](diagrams/class-model.json) holds the model as data. The diagrams in `docs/diagrams/` and the sections of this document marked *generated* come from it; the rest is written by hand. Change the model and regenerate; never edit a generated section. `node tool/class-model/generate.mjs --check`, which CI runs, also fails when the model breaks a rule of section 1.
- **Traces.** Each class cites requirement IDs (`docs/requirements.md`), game rules (`docs/game-rules.md`), ADRs or, where a class exists because of a finding of the domain-model reviews (task 0009), that finding (`MD-nn`).
- **Status.** The layout follows ADR-0003, ADR-0004, ADR-0006, ADR-0007 as amended by ADR-0012, ADR-0010 (the client has no value objects) and ADR-0011 (the generator implementation is an adapter). The model itself says how many classes and records it has: the class reference (section 15) lists every one.

## 1. Conventions

- **Immutable game state.** Every state, board and game value is immutable: an operation returns a new object (`board.withCell(at, cell)`). Only a few holders change over time, and only through their own operations: `GameEngine` (the current state and phase), `GameSession`, the undo histories, the stopwatch, the registries, the builders, `SessionManager` (the active game) and the view models.
- **Private attributes, queries where they are read.** Every attribute is private (`-`). A value that another class needs (a screen, a mapper, a use case) is read through a query named after what the reader needs, only where some class reads it: `score() : int`, `isCovered() : bool`. In Dart it is a getter. There is no `{readOnly}`, no derived attribute (a computed value is a query) and no mechanical `getX()` or setter. A state's codec reads the whole state, so the states answer every value they hold; a snapshot is read only by its originator, through package (`~`) queries (GoF Memento's wide interface). The data classes of the boundaries (`«DTO»`, `«Request Model»`, `«Response Model»`, `«Event»`, `«Memento»`, `«Error»`) answer one query per value another class reads, named like the field (decision D-2 of 2026-12-02).
- **Interfaces have operations only**, and draw no association: their operations show the types they use. Every interface is named `I` + a capital (`IGameRules`, `IClock`, `IVariantModule`), like the assignment's.
- **Behavior with the data.** The game rules live in the domain, next to the data they protect. Each variant's state owns its transitions (`LinesState.withPiecePlaced`, `SortState.withCascade`, `MergeState.withSlideApplied`) and the questions about itself (`FitState.canPlace`, `SortState.canPlaceAt`); each level owns its rules (`FitLevel.starsFor`, `SortLevel.trayFrom`); each Fit piece turns itself (`FitPiece.rotated`). The variant's rules orchestrate them in the steps of the engine's cycle. The use cases hold the application rules (section 12) and decide no game rule.
- **No value objects (C-32, ADR-0010).** A single value is a Dart primitive or core type (`int`, `String`, `DateTime`); a closed set is an `enum` (`TileColor`, `PhaseKind`, `ThemeChoice`); a small group of values without behavior is a record. A class with behavior stays a class even when it holds one value (`NumberTile` carries the merge capability, `Coordinate` is the key of the board, `ProgressOwner` tells the guest from an account). Section 14 lists where each invariant is checked.
- **Invariants at creation, exceptions on the operation.** A constructor, named constructor or builder refuses a value out of range with `InvalidValueError`, whose `check` names what failed (a level-format code, `board.topology`, or the broken invariant). A state the player can reach is never an error: a locked level is an answer of the use case (`StartResult.isLocked()`), not an `InvalidValueError`. The operation that raises it says so in its property string, `{exception InvalidValueError}` (Larman, *Applying UML and Patterns*, 7.6); `InvalidValueError` is drawn once, in the view of the core, with no line to it (D-1). An invariant names only what the constructor can check from its arguments; how a state evolves (a score that only grows) is kept by its transitions and written in the summary.
- **Library-private constructors.** `Board`, `FitLevel`, `SortLevel` and `StackRecipe` have a constructor drawn with `~`: only `BoardBuilder`, `FitLevelBuilder`, `SortLevelBuilder` and `SortLevel` call them. Dart has no package visibility, so each class and its caller share one library (`part` files), or the constructor is marked `@internal`.
- **Entities.** Every class of layer 1 is an entity in the sense of Clean Architecture: it holds critical business rules (Martin, ch. 20). No class carries an `«Entity»` stereotype; the layer already says it. Three of them also have an identity the content does not give, and compare by it (`operator ==` on the id): `FitLevel` and `SortLevel` keep their id across versions, and two equal Fit pieces are still two pieces (FIT-2).
- **Data without behavior.** A class whose only operations read its values shows why with its stereotype: `«DTO»` (layer 3), `«Request Model»` and `«Response Model»` (the data a use case takes and answers, Martin, ch. 22), `«Event»` (the engine's notifications), `«Memento»` (undo snapshots) and `«Error»`. Any other group of values without behavior is a named record (section 14.1). The data that leaves layer 2 outward (response models, DTOs, view models) holds no domain class: primitives, enums, records of them and other response models only (Martin, ch. 20 and 22); a cell travels as the numbers of its `Coordinate` (`List<int>`).
- **No aggregates, domain services or domain events.** No invariant spans several objects that must be loaded and saved as one unit, and the engine's events are Observer notifications that live during one game.
- **Constructors.** Every concrete class shows its unnamed constructor with what it receives, so the diagram shows what is injected where (DIP, assignment §3.2): an operation named like the class, with its parameters, without return type and without stereotype (`+GameEngine(rules : IGameRules<TCell, TMove, TState>, initial : TState)`). The named constructors are static operations that return the class (`LinesState.start(board, source) : LinesState`, `Credentials.forRegistration(…) : Credentials`). Every other operation shows its return type, `void` included. An operation that is generic on its own shows its type parameters (`GameAssembler.newGame<TCell, TMove, TState>(…)`, an operation template).
- **Relations.** Generalization, realization, association, aggregation, composition and `«bind»`; no dependency (decision 13 of 2026-12-01). An association says that an instance keeps a link to the other or collaborates with it steadily (Larman 7.4): the collaborations of the patterns (a factory and what it creates, a builder and its product), and a class that calls operations of another; its label says how when it is not a held reference (`creates`, `uses`, `directs`). A type that only appears in a signature, the bound of a generic, a raised exception and an enum (a data type, shown as the type of an attribute) get no line (D-1). Aggregation and composition carry the diamond on the side of the whole.
- **Types.** A type is written alone, without `?` and without `[0..1]` (`score : int`). Where the absence of a value is a rule, an operation with a business name answers it (`IProgressModel.earnsResult`, `IPlayableSession.canBeSaved`, `IVariantModule.savesGames`, `Board.hasNeighborTowards`, `ISavedGameRepository.hasLastPlayed`), and the operation that reads the value is called only after it (D-3); elsewhere the summary says when a value is empty. A group of values is a named record (`Validation`, `Draw<T>`), never an inline `({…})` in a signature. `List`, `Set`, `Map`, `Future` and `Stream` are the Dart core types; the types of external packages are listed in section 14.2.
- **Use cases.** One class per use case, named after it, with one operation `execute(…)`, implementing the input port `I<Name>UseCase` (D-5 of 2026-12-02; assignment §3.4 and §3.5: `ApplyMoveUseCase.execute()`). Section 12 lists them.

The rules that a program can check, `generate.mjs --check` checks: `docs/diagrams/README.md` lists them.

## 2. Layers and packages

| Layer | Package (ADR-0003) | Folders | Holds |
|---|---|---|---|
| 1. Domain | `hexablock_engine` | `core/geometry`, `core/board`, `core/errors`, `core/engine`, `core/rules`, `core/phases`, `core/events`, `core/capabilities`, `core/memento`, `core/random`, `core/pieces`, `core/time`, `core/progress`, `core/levels`; `variants/<id>/` | The generic engine and, per variant, its factory, rules, states, moves, levels, builders and events. Pure Dart. |
| 2. Use cases | `hexablock_application` | `ports/input`, `use_cases`, `services`, `ports/output`, `variants`, `session` | The input ports and one class per use case; the services several use cases share (`SessionManager`, `CurrentPlayer`); the output ports; the variant contract (`IVariantModule`, `IPlayableSession`); the generic `GameSession`; the request and response models. Pure Dart. |
| 3. Interface adapters | `hexablock_adapters` | `levels`, `persistence`, `remote`, `system`, `random`, `presentation`, `controllers`, `variants/<id>/` | Repositories (with the database and the stores they write to), gateways, DTOs, mappers, the clock, the generator, the view models, the sync controller and, per variant, its module, presenter and codec or level mapper. Pure Dart. |
| 4. Frameworks and drivers | `app/` | `game`, `home`, `levels`, `settings`, `account`, `leaderboard`, `rendering`, `platform`, `composition` | The screens, the board renderer, the audio facade, the Flutter-plugin drivers (database opener, assets, key-value store, secure storage, connectivity) and the composition root. |

Dependencies point inward only (C-05). The ports the domain calls (`IClock`, `IRandomSource`) and the interfaces it uses internally (`ITopology`, `IPieceSource`) live in the domain; the ports the use cases call live in layer 2. Layer 3 declares `IAssetReader`, `IKeyValueStore` and `ISecureStorage` for its own adapters, and the Flutter plugins implement them in layer 4, so every repository is in layer 3 (assignment §3.4) and `hexablock_adapters` stays pure Dart (ADR-0012).

## 3. The generic engine

`GameEngine<TCell, TMove, TState>` is a concrete class. It runs the same cycle for every move of every variant (C-19c) and delegates each step that varies to the variant's `IGameRules` (Strategy):

1. **Accept.** The current `GamePhase` says whether it accepts moves; a paused or finished game refuses them.
2. **Validate.** `rules.validate(state, move)` returns a `Validation`: accepted, or refused with a translation key. A refused move changes nothing; the engine notifies a change with cause `moveRejected` and the key in `rejection`.
3. **Apply.** `rules.apply(state, move)` returns the new state (place the piece, compact the tiles, count the move).
4. **Resolve.** `rules.resolve(state)` runs the resolution rule of §1.5 (lines, cascade, merge) and returns a `Resolution`: the settled state and the variant's events. **Every variant scores here:** its rules call their `IScoringPolicy` in resolve, after the consequences are known, so the engine has no scoring step. In Merge, apply compacts the tiles and merges the collisions (`SlideMergeRule.compact`, then `SlideMergeRule.mergeCollisions`), because the merge is part of the slide; resolve scores the merges, records the first target tile and spawns a new tile.
5. **Evaluate.** `rules.evaluate(state)` returns a `GameEnd`: ongoing, won or lost.
6. **Transition.** `phase.ended(end)` gives the next phase.
7. **Notify.** The engine sends its listeners one `StateChange`: the state before and after, the cause `moveApplied`, the variant's events and the phase after.

The engine never asks which variant it runs (C-20). A variant enters through `IGameFactory` (Abstract Factory, assignment §3.3): `GameAssembler` asks the factory for the board, the rules and the initial state, builds the engine, and then asks the factory for the `CapabilitySet` that observes that engine and for the `IProgressModel` of this game.

### 3.1 Type parameters

| Parameter | Meaning | Lines | Fit | Sort | Merge |
|---|---|---|---|---|---|
| `TCell` | Content of an occupied board cell (§1.5) | `TileColor` (color) | `int` (piece id) | `ColorStack` (stack of colors) | `NumberTile` (integer) |
| `TMove` | One player move | `LinesMove` (record) | `FitMove` (place, remove, rotate; each validates and applies itself) | `SortMove` (record) | `MergeMove` (record) |
| `TState` | The whole immutable state of a game | `LinesState` | `FitState` | `SortState` | `MergeState` |

`TCell`, `TMove` and `TState` have no bound in `GameEngine`, `IGameRules`, `IGameFactory` or `Board`: the engine only passes them between the rules and the listeners, and the board only stores and returns contents. A bound appears only where a class calls an operation of the type (C-19f); the README must justify each one. Merge's cell is a class, not an `int`, because `SlideMergeRule` bounds it by `IMergeable` and Dart's `int` cannot implement an interface (ADR-0010).

<!-- BEGIN GENERATED BOUNDS -->
<!-- Generated from docs/diagrams/class-model.json. Edit the model, not this section. -->

| Class | Type parameter | Bound | Why the bound is needed |
|---|---|---|---|
| `SlideMergeRule` | `TCell` | `IMergeable<TCell>` | The rule merges two colliding cells; it can only ask canMergeWith and mergedWith of a content that implements IMergeable (assignment §3.1, C-19f). |
| `ISlideMergeRule` | `TCell` | `IMergeable<TCell>` | The rule merges two colliding cells; it can only ask canMergeWith and mergedWith of a content that implements IMergeable (assignment §3.1, C-19f). |
| `SnapshotHistory` | `TState` | `ISnapshotable<TState, TSnapshot>` | The history calls toSnapshot on the state before each move and restoredFrom on the current state; both need ISnapshotable. |
| `RedoableSnapshotHistory` | `TState` | `ISnapshotable<TState, TSnapshot>` | Same bound as SnapshotHistory, which it extends. |

<!-- END GENERATED BOUNDS -->

Every generic class of the model:

<!-- BEGIN GENERATED TYPE-PARAMETERS -->
<!-- Generated from docs/diagrams/class-model.json. Edit the model, not this section. -->

| Class | Type parameters |
|---|---|
| `Board` | `TCell` |
| `BoardBuilder` | `TCell` |
| `IGameRules` | `TCell`, `TMove`, `TState` |
| `GameEngine` | `TCell`, `TMove`, `TState` |
| `IRestorable` | `TState` |
| `IGameFactory` | `TCell`, `TMove`, `TState` |
| `IMergeable` | `T` |
| `SlideMergeRule` | `TCell extends IMergeable<TCell>` |
| `ISlideMergeRule` | `TCell extends IMergeable<TCell>` |
| `LineClearRule` | `TCell` |
| `ILineClearRule` | `TCell` |
| `IStateListener` | `TState` |
| `StateChange` | `TState` |
| `ISnapshotable` | `TSelf`, `TSnapshot` |
| `SnapshotHistory` | `TState extends ISnapshotable<TState, TSnapshot>`, `TSnapshot` |
| `RedoableSnapshotHistory` | `TState extends ISnapshotable<TState, TSnapshot>`, `TSnapshot` |
| `IPieceSource` | `TPiece` |
| `IPieceRecipe` | `TPiece` |
| `SeededPieceSource` | `TPiece` |
| `FixedPieceSource` | `TPiece` |
| `GameStopwatch` | `TState` |
| `IScoringPolicy` | `TState` |
| `Tray` | `TPiece` |
| `IVariantPresenter` | `TMove`, `TState` |
| `IStateCodec` | `TState` |
| `GameSession` | `TCell`, `TMove`, `TState` |
| `ILevelPresenter` | `TLevel`, `TMove`, `TState` |

<!-- END GENERATED TYPE-PARAMETERS -->

### 3.2 How each variant binds the engine

Each variant declares a Dart typedef that binds the template (UML `«bind»` with three concrete arguments of that variant); it adds no code. Its rules, factory, scoring policy and presenter realize the generic interfaces with the same arguments.

<!-- BEGIN GENERATED BINDS -->
<!-- Generated from docs/diagrams/class-model.json. Edit the model, not this section. -->

| Variant | Bound engine | TCell | TMove | TState |
|---|---|---|---|---|
| hexa-lines | `HexaLinesEngine` = `GameEngine<TileColor, LinesMove, LinesState>` | `TileColor` | `LinesMove` | `LinesState` |
| hexa-fit | `HexaFitEngine` = `GameEngine<int, FitMove, FitState>` | `int` | `FitMove` | `FitState` |
| hexa-sort | `HexaSortEngine` = `GameEngine<ColorStack, SortMove, SortState>` | `ColorStack` | `SortMove` | `SortState` |
| hexa-merge | `HexaMergeEngine` = `GameEngine<NumberTile, MergeMove, MergeState>` | `NumberTile` | `MergeMove` | `MergeState` |

<!-- END GENERATED BINDS -->

### 3.3 Each dimension of variability and its extension point

Every row of the table of assignment §1.5 has a named place where a variant plugs in, so a fifth variant, or a change of one dimension, adds classes or configuration and leaves the engine as it is (NFR-01).

| Dimension (§1.5) | Extension point | Lines | Fit | Sort | Merge |
|---|---|---|---|---|---|
| Cell content | type argument `TCell` of `GameEngine`, `Board`, `IGameRules` (with the bound `IMergeable` where cells merge) | `TileColor` | `int` | `ColorStack` | `NumberTile` |
| Board shape | `ITopology` (cell shape) and `BoardBuilder` (regular radius or a set of cells), chosen by the factory or the level | radius 4 | the level's figure | the level's radius (2) | radius 2 |
| Move type | type argument `TMove`, and `IVariantPresenter.understands` / `toMove` from the neutral `PlayerIntent` | `LinesMove` | `FitMove` | `SortMove` | `MergeMove` |
| Resolution rule | `IGameRules.resolve`, with the reusable `LineClearRule`, `SlideMergeRule` or a rule of the variant | `LineClearRule` | none | `CascadeTransferRule` | `SlideMergeRule` |
| Piece source | `IPieceSource<TPiece>`: `SeededPieceSource` with an `IPieceRecipe`, or `FixedPieceSource` | `CatalogRecipe` | `FixedPieceSource` (from `FitLevel.pieceSource()`) | `StackRecipe` (from `SortLevel.trayFrom`) | `TileSpawnRecipe` |
| End of game | `IGameRules.evaluate` → `GameEnd` → `GamePhase` | no piece fits | figure covered | goal (`SortLevel.isGoalMet`) / board full | no move changes the board |
| Progress model | `IProgressModel`, created by the factory | `HighScoreProgress` | `FitLevelProgress` | `SortLevelProgress` | `HighScoreProgress` |
| Undo | `CapabilitySet` with `IUndoable` / `IRedoable` (`SnapshotHistory` over an `ISnapshotable` state) | none | unlimited, with redo | none | one move |
| Scoring (§3.1) | `IScoringPolicy<TState>`, created by the factory | `LinesScoringPolicy` | none | `SortScoringPolicy` | `MergeScoringPolicy` |
| Result (P-1) | statistics of `GameOutcome` and `GameResult`, key → value, that only the variant's progress model and the screen's labels read | `score` | `stars`, `moves`, `seconds` | `stars`, `moves`, `score` | `score` |

The changes the jury may ask for (§3.1) land in the same places: a new board size is a radius in the composition root or a level file; a different scoring policy is a new `IScoringPolicy` class and one line in the variant's factory; a new piece shape is a catalog entry (Lines, LINES-5) or a level file (Fit).

### 3.4 Names of the assignment and names of the model

The assignment says its names are indicative (§3.1). A reader of the assignment finds each one here:

| Assignment | Model | Why the name differs |
|---|---|---|
| `HexBoard<TCell>` (§3.1, §3.4) | `Board<TCell>` with a `HexTopology` (`ITopology`) | The board does not know hexagons: its geometry is a Strategy (ADR-0004), so square cells are a new topology, not a new board (C-31). Neighbors, rows along the axes and the order of a slide are `Board` operations; rotation is `ITopology.rotate`, used by `Shape` and `FitPiece`. |
| `HexCoord` (§3.4) | `Coordinate` | A list of integers that the topology interprets; `HexTopology` reads it as axial `[q, r]`. |
| `Piece` (§3.4) | `LinesPiece`, `FitPiece`, `ColorStack`, `TileSpawn` | Each variant has its own kind of piece; `IPieceSource<TPiece>` is generic in it. |
| `IGameRules`, `GameEngine`, `IPieceSource`, `IScoringPolicy`, `IProgressModel`, `IMergeable` | the same names | — |
| `IUndoable`, `ITimed` (§3.2) | the same names, with `IRedoable` | Redo is its own capability, because Merge undoes but does not redo (ISP). |
| `IRandomSeeded` (§3.2) | `IRandomSource` | The seed is a parameter of the factories; what the domain needs is the generator, immutable and replayable (NFR-05). Nothing would read a separate `IRandomSeeded` (MD-19). |
| `StartGameUseCase`, `ApplyMoveUseCase`, `UndoMoveUseCase` (§3.4) | the same names, with `execute` | — |
| `SaveProgressUseCase` (§3.4) | a step of `ApplyMoveUseCase` | Deciding when a result is saved is an application rule of the end of a game; a separate use case called by the screen left it in layer 3. |
| `SyncLeaderboardUseCase` (§3.4) | `SyncWithServerUseCase` and `GetLeaderboardUseCase` | Syncing the progress and reading a ranking are two intentions of the player. |
| `GetLeaderboardUseCase` (§3.5) | the same name | — |
| `MenuState`, `PlayingState`, `ResolvingState`, `PausedState`, `GameOverState`, `VictoryState` (§3.3) | `PlayingPhase`, `PausedPhase`, `LostPhase`, `WonPhase` (`GamePhase`) | Menus belong to the interface, not to a game; resolving is a step of `submit`, which runs at once (section 5). |
| `LineCleared`, `StackMerged`, `TileMerged`, `GameOver` (§3.3) | `LinesCleared`, `StackTransferred`, `TilesMerged`; the end is the phase of `StateChange` | The names follow the glossary of the rules (a stack transfers its top block; one event carries every merge of a move). |
| `HexaLinesFactory`, … (§3.3) | the same names | — |
| `AudioManager`, `SessionManager` (§3.3) | the same names | — |
| `GameServiceFacade`, `TimedRulesDecorator`, `BonusMultiplierDecorator` (§3.3) | not used | Examples of the assignment; Facade is `AudioManager`, and no requirement asks for a decorated rule. |
| `HexGeometry`, `BoardRenderer`, `ProgressRepository` (§3.2) | `ITopology`, `IBoardRenderer`, `IProgressRepository` | Interfaces carry the `I` prefix in the whole model. |

## 4. Geometry and board

- **Coordinates.** `Coordinate` holds a list of integers and compares by content (it is the key of the board's map). The topology defines how many there are and checks them (`ITopology.isValid`). `HexTopology` reads them as axial `[q, r]` (Red Blob Games, cited in the class). Only the topology and the board renderer of the same topology interpret the numbers (`component(index)`, `dimension()`); the layer-3 mappers copy them to and from JSON and into the views as `List<int>`.
- **Board.** `Board<TCell>` is generic only in its content; it receives its topology when it is built, and it is the Strategy context of `ITopology`: it answers the geometry the rules need (neighbors, rows along every axis, the number of directions, the order of a slide, the fixed order of cells), so no rule holds the topology. The assignment's `HexBoard<TCell>` is a `Board<TCell>` built with a `HexTopology`. `BoardBuilder` builds a regular board (`regular(radius)`) or an arbitrary one (a Fit figure) and checks it (ADR-0006); the factories and the levels direct it (Builder: director).
- **Rows and order.** `rowsAlong(axis, cells)` gives the maximal straight rows of a set of cells (LINES-1), `inFixedOrder` the order of the game rules (SORT-3, Merge spawn), `orderedTowards(direction, cells)` the order of a slide (MERGE-2).
- **Where the topology comes from.** Each level file names its topology in `board.topology`. The composition root creates one `TopologyRegistry`, registers `HexTopology` (id `"hex"`) and injects the registry into the level mappers; the level builders resolve the name and refuse a level whose topology is not registered. Hexa Lines and Hexa Merge have no level file: the composition root injects the topology of their mode into their modules and codecs (ADR-0004, ADR-0006, FR-04).
- **Changing the shape (C-31, NFR-02).** Square cells need a `SquareTopology` (`ITopology`, id `"square"`) registered by the composition root, a `SquareBoardRenderer` (`IBoardRenderer`) and the value `"square"` in the level schema of the API. No rule, state, use case or screen changes.

## 5. Game phases (State)

`GamePhase` is the State pattern; `GameEngine` is its context. Each phase answers whether it accepts moves and which phase follows a pause, a resume or an end (C-19c).

| Phase | Accepts moves | `paused()` | `resumed()` | `ended(won)` / `ended(lost)` | Who enters it | Traces |
|---|---|---|---|---|---|---|
| `PlayingPhase` | yes | Paused | itself | Won / Lost | start, resume | C-19c, FR-03 |
| `PausedPhase` | no | itself | Playing | itself | pause (background, pause button, How to play) | FIT-5, FIT-6, FR-17 |
| `WonPhase` | no | itself | itself | itself | Fit: figure covered; Sort: goal reached | FR-06, FR-43, FR-54 |
| `LostPhase` | no | itself | itself | itself | Lines: no tray piece fits; Sort: board full without the goal; Merge: no direction changes the board | FR-07, FR-35, FR-54, MERGE-1 |

- `restore` (undo, redo) is accepted only while playing; a finished game cannot be rewound.
- In Lines and Merge, the endless games, `LostPhase` is the end of the game: its result is the score, shown on the defeat screen with the option to play again (FR-07, FR-36, FR-67).
- **No "resolving" and no "menu" phase.** Resolving is step 4 of `submit`, which runs synchronously; menus belong to the interface.
- **Reaching the target is a notice, not a phase** (MERGE-1, FR-64). The target is 2048 unless `HexaMergeFactory` is given another; `MergePresenter.noticeOf` turns the event `target-reached` into the `Notice` `mergeReachedTitle` with the configured value, so the screen shows whatever the variant tells it.
- **Pause hides the board when the game is timed.** The rule is the variant's: `HexaFitFactory` builds the `CapabilitySet` that answers true to `hidesBoardWhilePaused()`, and `GameSession` copies it into `SessionView.boardHidden` while the phase is paused, so the player cannot study a Fit level with the clock stopped (FIT-6). The screen only obeys the flag (MD-22).

## 6. Observer, at three levels

**The engine.** `GameEngine` is the subject (a concrete subject without an abstract one: there is one kind). Listeners register as `IStateListener<TState>` and receive one `StateChange` per change of the game (C-06): the state before and after, its `cause`, the variant's events, the phase after and, for a refused move, the translation key. What the engine itself reports travels as cause and phase; the events are only the variant's, and they are the message of the pattern, not a participant.

| Cause | When | `SnapshotHistory` | `GameStopwatch` | `GameSession` | Traces |
|---|---|---|---|---|---|
| `moveApplied` | a move passed validation and was applied | keeps `before.toSnapshot()`; clears the redo stack | starts on the first one | sends an update | C-19c, FIT-4, FIT-5, FR-45 |
| `moveRejected` | validation refused the move | — | — | sends an update with the rejection | C-19c, FR-41 |
| `restored` | undo or redo replaced the state | refreshes `latest` only | — | sends an update | FR-45, FR-66 |
| `paused` | the game was paused | — | pauses | sends an update (board hidden if the variant asks) | FIT-5, FIT-6 |
| `resumed` | the game was resumed | — | resumes | sends an update | FIT-5 |

| Event (`kind`) | Published by | When | `cells` | `amount` | Traces |
|---|---|---|---|---|---|
| `LinesCleared` (`lines-cleared`) | `HexaLinesRules` | a move cleared lines | the cleared cells | the cleared lines | FR-33 |
| `StackTransferred` (`stack-transferred`) | `CascadeTransferRule` | a top block moved | `[from, to]` | the tiles moved | FR-52, SORT-1 |
| `BlockRemoved` (`block-removed`) | `CascadeTransferRule` | a block of 10 or more left the board | `[at]` | the tiles removed | FR-53, SORT-4 |
| `TilesSlid` (`tiles-slid`) | `HexaMergeRules` | a swipe moved tiles | pairs of the cell left and the cell reached | the tiles moved | FR-61 |
| `TilesMerged` (`tiles-merged`) | `HexaMergeRules` | a swipe merged tiles | the cells of the merged tiles | 0 | FR-62 |
| `TileSpawned` (`tile-spawned`) | `HexaMergeRules` | a new tile appeared | `[at]` | 0 | FR-63 |
| `TargetReached` (`target-reached`) | `HexaMergeRules` | 2048 appeared for the first time | the cells whose merged tile reached the target on that move | 0 | FR-64, MERGE-1 |

Each event class answers its own `kind()` and passes to `GameEvent`'s constructor the cells it affects and, when a screen animates it unit by unit, how many units it moved or removed (`amount`; a Sort transfer or removal reports its block size). It keeps nothing else, because no listener reads more than the kind, the cells and the amount. These are the LineCleared, StackMerged and TileMerged of assignment §3.3; its GameOver is the phase change to won or lost, which `GameSession` turns into an effect (`game-won` or `game-lost`).

**The session.** `GameSession` turns each `StateChange` into a `SessionUpdate` (the view, one `Effect` per event, the rejection) and sends it to its `ISessionListener`s: `GameViewModel` redraws. The screen then plays the effects one by one and gives each moment, when the player sees it, to the `IMomentListener`s: `GameSounds` plays its sound and `PhoneVibration` its touch (assignment §3.3: UI and audio as observers; MD-16). Nobody checks the class of an event, so a new variant's events need no new code in any listener.

**The screens.** `ViewModel` is the subject of its screen (ADR-0007: the widgets listen to the view models): each view model calls `notifyListeners` after its state changes, and each screen (`HomeScreen`, `LevelSelectScreen`, `GameScreen`, `SettingsScreen`, `AccountScreen`, `LeaderboardScreen`) is its observer.

## 7. Optional capabilities

Some games can undo, redo or measure time; others cannot (FR-37, FR-45, FR-56, FR-66). Each capability is a small interface (ISP, C-21), and the variant's factory builds a `CapabilitySet` with the ones its game has.

| Capability | Lines | Fit | Sort | Merge | Implemented by |
|---|---|---|---|---|---|
| `IUndoable` | — (FR-37) | yes (FR-45) | — (FR-56) | yes, one step (FR-66) | `SnapshotHistory`, `RedoableSnapshotHistory` |
| `IRedoable` | — | yes (FR-45) | — | — | `RedoableSnapshotHistory` |
| `ITimed` | — | yes (FR-44, FIT-5) | — | — | `GameStopwatch` |

`IRandomSeeded` is not modeled: no class would read it (MD-19). C-21 cites it as an example; the seed is a parameter of the factories, and replay comes from `IRandomSource` (NFR-05).

How a capability reaches the use cases and the screen without a type check (C-20, C-21):

1. `IGameFactory.createCapabilities(engine)` builds the histories and the stopwatch, registers them as listeners of that engine, and returns the `CapabilitySet`.
2. The variant module hands it to `GameSession`, which keeps it and never gives it away.
3. `UndoMoveUseCase` tells the active session to undo (`IPlayableSession.undo()`) while the game is in progress; the session tells its `CapabilitySet`, which answers for the capability it may lack: without an undo history it does nothing and answers false (tell, don't ask).
4. `GameSession` puts `canUndo()`, `canRedo()` and `elapsedSeconds()` in every `SessionView`, next to the `trayUse()` and `hintKeys()` the presenter decides; `GameViewModel` and `GameScreen` show the buttons, the tray, the hint and the timer from the view and never see the session (the use cases answer views, not sessions). The screen never infers a capability from the number of tray pieces or from a variant id: a lone Fit piece can still be picked and turned because its view says `pickAndRotate`.
5. When the game is timed, `GameSession` adds the seconds to the rules' `GameOutcome` (`withSeconds`), so the time reaches the progress model inside layer 2 (MD-02).

## 8. Undo snapshots (Memento)

The originator is the state: it creates the snapshot (`toSnapshot`) and is the only reader of it (`restoredFrom`, through package queries, the wide interface). The engine is restored with the state the originator rebuilds (`IRestorable.restore`): an adaptation of GoF's Memento to immutable states, where the object that changes is the engine and the object that knows what to save is the state. The history is the caretaker: it keeps snapshots and never reads them.

| Variant | Snapshot | Keeps | Leaves out | Limit | Redo | Traces |
|---|---|---|---|---|---|---|
| Hexa Fit | `FitSnapshot` | board, placements, the pieces in their orientation | move count, clock | none | yes | FR-45, FIT-4 |
| Hexa Merge | `MergeSnapshot` | board, score, the cursor of the tile source, target notice | — | 1 | no | FR-66, SCORE-2, MERGE-4 |

1. The history listens to the engine and refreshes `latest` on every change. When the cause is `moveApplied`, it also keeps `before.toSnapshot()`, dropping the oldest beyond its limit; a new move clears the redo stack.
2. `undo()` takes the last snapshot, asks `latest` for `restoredFrom(snapshot)`, gives the result to the engine through `IRestorable.restore`, and answers whether the engine took it (`false` when nothing can be undone or the phase refuses restores). What the snapshot leaves out stays as it is: Fit's move count keeps growing (FIT-4) and the clock keeps running.
3. **Redo (Fit).** `undo()` pushes the snapshot of the state before the undo onto the redo stack; `redo()` restores it and answers whether the engine took it (`false` when nothing can be redone or the phase refuses restores); a new move clears it.
4. In Merge a swipe that changes nothing is refused by `validate`, so it never reaches the history. The snapshot holds the cursor of the tile source and the state rebuilds its source at it (`restoredAt`), so undo brings back the same next tile (MERGE-4), and `targetReached`, so undoing the move that reached 2048 shows the notice again when it is reached again (FR-64).

**Why Memento and not Command.** §3.3 offers Command for "history, undo and redo". The states are immutable, and undoing a Merge move must also bring back the random source (MERGE-4): a Command's `undo` would have to keep the whole state before the move, which is exactly a Memento. So undo and redo are Memento, no class claims Command, and the moves are records (Lines, Sort, Merge) or classes that validate and apply themselves (Fit), without `execute` or `undo` (team decision 14 of 2026-11-24; confirmed on 2026-12-02).

## 9. The seeded generator

- **Port and implementation.** The domain depends on `IRandomSource`, an immutable generator whose draws return the value and the next source (`Draw<T>`, NFR-05). Its implementation, `Mulberry32`, lives in `hexablock_adapters` (ADR-0011): assignment §3.2 asks that the use cases depend on abstractions and not on "concrete random generators", and an algorithm with a technical name is such a detail. The composition root creates one `Mulberry32`; factories and codecs call `seeded(seed)` and `atState(state)` on it to get sources of the same algorithm without naming it. Tests inject a fake source.
- **Algorithm.** Mulberry32, by Tommy Ettinger (2017, public domain, CC0): <https://gist.github.com/tommyettinger/46a874533244883189143505d203312c>. Its state is one 32-bit word; each draw adds `0x6D2B79F5` to the state and mixes it with three xor-shift-multiply steps. Dart integers are 64-bit, so every operation is masked to 32 bits. It is not equidistributed (about a third of the 32-bit values never appear), which does not matter for small game ranges.
- **The state is part of the contract (MD-08).** `IRandomSource.state()` answers a 32-bit `int`, because the level format fixes the algorithm: a Sort level's seed and its move thresholds were tuned against this sequence (SORT-6, SORT-8). An opaque state would add an abstraction without a second implementation.
- **Ranges.** `nextBelow(bound)`: let `limit = floor(2^32 / bound) × bound`; draw until the value is below `limit`; answer `value mod bound`. A stack (SORT-8): `size = min + nextBelow(max − min + 1)`, then each tile, bottom first, `colors[nextBelow(colors.length)]`.
- **Shared test vector (MD-10).** A test of the app checks these values, and the API's level format quotes them so a level designer can reproduce a sequence without the app:

| Input | Expected |
|---|---|
| seed 0, first five outputs | 1144304738, 1416247, 958946056, 627933444, 2007157716 (state after them: 567894473) |
| seed 1001, first five outputs | 606341916, 1148489751, 477154826, 1429770400, 2821583145 (state after them: 567895474) |
| `hexa-sort-001` of the API schema examples (seed 1001, colors red, cyan, green, sizes 1–4): first three stacks, bottom to top | [red] · [cyan, red, red] · [cyan, red] (state after them: 3599191430) |

- **Pieces.** `SeededPieceSource` turns draws into pieces with a recipe (`IPieceRecipe`: `CatalogRecipe`, `StackRecipe`, `TileSpawnRecipe`). Its `cursor()` is the generator state; `restoredAt(cursor)` rebuilds it. States hold `IPieceSource<TPiece>`, the abstraction, so the codecs save and restore it, and the Merge snapshot keeps its cursor, without a cast (MD-07).
- **Seeds.** Sort takes the seed of its level (`SortLevel.trayFrom`, SORT-6). Lines and Merge take the seed `StartGameUseCase` gives every new session: the clock's microseconds masked to 32 bits; the clock is injected, so a test fixes it (NFR-05, MD-15). Fit draws nothing.
- **Saving a game in progress (FR-16).** `GameSession.save()` asks the variant's `IStateCodec` (`LinesStateMapper`, `FitSessionCodec` over `FitStateMapper`, `SortStateMapper`, `MergeStateMapper`, layer 3) to encode the whole state, source cursor included (Fit adds the time played and the undo and redo stacks, FIT-5, FR-45); `IVariantModule.resumeSession` decodes it (only for a variant that `savesGames()`) and calls `GameAssembler.resumeGame`. The resumed game draws exactly the pieces it would have drawn.

## 10. The boundary between the engine and a variant

The rest of the app sees a variant only through `IVariantModule`, which has no type parameters (C-20). Inside, the module builds its factory, assembles its typed `GameEngine<TCell, TMove, TState>` and wraps it in a `GameSession<TCell, TMove, TState>`, which implements the untyped `IPlayableSession` (Adapter: the engine is the adaptee, the session the adapter, the use cases the clients). `GameSession` lives in layer 2 (MD-02): it is written once, holds the application rules of a running game (the time of the outcome, the result and its comparison through the progress model, the hidden board) and calls the variant through output ports that layer 3 implements (`IVariantPresenter`, `IStateCodec`), as Martin's interactor calls its presenter through an output boundary (*Clean Architecture*, ch. 22). The screen sends neutral `PlayerIntent`s and draws a neutral `SessionView`. The same use cases and one `GameScreen` serve every variant (C-22).

| Part | Owner | Layer | Classes |
|---|---|---|---|
| Cycle, phases, events, histories, board, topology and registry, piece sources | engine | 1 | `core/` |
| Rules, states, moves, levels, factory, scoring, recipes, progress model, level builder, events | variant | 1 | `variants/<id>/` |
| The running game, untyped | use cases | 2 | `GameSession`, `IPlayableSession` |
| Registration, intents and views, saved-game codec or level mapper | variant | 3 | `<Variant>Module`, `<Variant>Presenter`, `<Variant>StateMapper` or `<Variant>LevelMapper` |
| Wiring, sounds | app | 4 | `CompositionRoot`, the only place that names the variants |

**Type checks, and why they are acceptable (MD-17).** `PlayerIntent` is one request model with a `Gesture` (tap, drop, swipe, rotate, lift) and a named constructor per gesture. Each presenter answers which gestures it `understands` and turns only those into its move, so a new gesture leaves the other variants untouched. The three kinds of `FitMove` (a sealed class) each validate and apply themselves (`validate(state)`, `applyTo(state)`), so `HexaFitRules` delegates to the move and has no switch. The engine has no type check at all (C-20).

How to add a fifth variant, and what it does not touch: [`docs/EXTENSIBILITY.md`](EXTENSIBILITY.md).

## 11. The four variants

| | Hexa Lines | Hexa Fit | Hexa Sort | Hexa Merge |
|---|---|---|---|---|
| Board | radius 4, 61 cells (FR-30) | the level's figure (FR-40) | the level's radius, 2 (FR-50) | radius 2, 19 cells (FR-60) |
| Move | place a tray piece (FR-32) | place, remove, rotate (FR-41, FR-42) | place one of the three offered stacks (FR-51, SORT-6) | swipe in 6 directions (FR-61) |
| Resolve | clear full lines on 3 axes, score, refill the tray (LINES-1..3) | nothing | cascade, remove blocks of 10, score, refill the tray (SORT-1..4, SORT-6, SCORE-1) | merge the collisions, score, spawn one tile, notice the target (FR-62..65, SCORE-2) |
| End | lost when no tray piece fits (FR-35, LINES-6) | won when covered; never lost (FR-43) | won at the goal, else lost on a full board (SORT-5) | lost when no swipe changes the board (MERGE-1) |
| Pieces | `SeededPieceSource<LinesPiece>` with `CatalogRecipe` (LINES-4..6) | `FixedPieceSource<FitPiece>`, from the level | `SeededPieceSource<ColorStack>` with `StackRecipe`, from the level (SORT-6, SORT-8) | `SeededPieceSource<TileSpawn>` with `TileSpawnRecipe` (FR-63) |
| Scoring | `LinesScoringPolicy`: cells + 10 × L × L × streak (LINES-3) | none | `SortScoringPolicy`: 10 per tile removed (SCORE-1) | `MergeScoringPolicy`: sum of merged values (SCORE-2) |
| Progress | `HighScoreProgress` (FR-36) | `FitLevelProgress`: stars from the level, by moves and time (FIT-3) | `SortLevelProgress`: stars from the level, by thresholds (SORT-7) | `HighScoreProgress` (FR-67) |
| Capabilities | none | undo, redo, timer | none | undo (1 step) |
| Saves a game in progress | yes (FR-16) | no | no | yes (FR-16) |

`GameOutcome` carries what a finished game measured, as statistics keyed by name that the engine never reads (P-1): the score (Lines, Sort, Merge), the moves (Fit, Sort) and the seconds (Fit, added from the timer). What a level demands (par, thresholds) belongs to the level, which its progress model asks (`starsFor`). Scoring per move (`IScoringPolicy<TState>`) and the result per game (`IProgressModel`) are separate, because Fit has no points and Lines has no stars (ISP, C-19e).

| Variant | Questions and transitions of the state (and level) | The rules call them in |
|---|---|---|
| Hexa Lines | `canPlace(slot, at)`, `anyPieceFits()`, `withPiecePlaced`, `withLinesCleared`, `withPointsAdded`, `withTrayRefilled` | validate, evaluate, apply, resolve |
| Hexa Fit | `canPlace(piece, at)`, `isPlaced(piece)`, `isCovered()`, `withPlaced`, `withLifted`, `withRotated` (which asks `FitPiece.rotated`) | the Fit moves (`validate`, `applyTo`), which validate and apply delegate to; evaluate |
| Hexa Sort | `canPlaceAt(at)`, `hasEmptyCell()`, `withStackPlaced`, `withCascade`, `withPointsAdded`; `SortLevel.isGoalMet(goals)` | validate, evaluate, apply, resolve |
| Hexa Merge | `withSlideApplied`, `withPointsAdded`, `targetReachedCellsLastMove()`, `withTargetReached`, `withTileSpawned` | apply, resolve |

## 12. Use cases

A use case holds the **application rules**: it orchestrates entities and ports, decides what happens at each step of the flow and answers with its own response model; it does not forward to an adapter and holds no rule of a variant (Martin, *Clean Architecture*, ch. 20 and 22). There is **one class per use case**, named after it, with one operation `execute(…)`; it implements its input port `I<Name>UseCase` and receives only the collaborators it uses (D-5 of 2026-12-02; assignment §3.4 and §3.5). The names the assignment cites are kept (`StartGameUseCase`, `ApplyMoveUseCase`, `UndoMoveUseCase`, `GetLeaderboardUseCase`); the others are named after the intention. Two services hold what several use cases share: `SessionManager`, the one active game (§3.3: "Singleton, or dependency injection with a single scope: SessionManager"), and `CurrentPlayer`, who plays and whether the session is valid. Each use case answers three questions:

| Use case | Intention of the player | Application rule it decides | Behavior test that shows it |
|---|---|---|---|
| `ListGamesUseCase` | see the games on the home screen | games in registration order, each with the current player's best result, whether that player has a saved game and whether it is the last one that player played (ADR-0009 §6) | `should_mark_the_game_with_a_saved_game_when_one_is_stored` |
| `ListLevelsUseCase` | choose a level | the bundled and downloaded catalogs merged (higher version wins), each level locked until the previous one is completed (LEVEL-1); answers `LevelSummary`, no domain object | `should_lock_level_3_when_only_level_1_is_completed` |
| `StartGameUseCase` | play a game or a level | a locked level is answered, not raised: `StartResult.isLocked()` and no session (LEVEL-1, MD-13; a locked level is a state of the player's progress, not an invalid value); a fresh seed from the clock; the document of the level version that won; the session activated with the caller's output boundary and the audio; the result of the saved game it replaces, through `BestResults` (RANK-4); the answer is a `StartResult` with the first view, never the session | `should_answer_locked_and_start_nothing_when_the_level_is_locked` |
| `ContinueGameUseCase` | Continue (FR-19) | for the game it is given and the current player: resume that player's saved game when its variant saves games and one is stored (FR-16), else start again its last level played when it is the last game played, a new game when it is endless, or its first level otherwise; the answer names the game and the level that started | `should_resume_the_saved_lines_game_when_merge_was_played_after_it` |
| `RetryGameUseCase` | retry, new game (FR-06, FR-07) | the same game and level again, with a new seed | `should_start_a_new_game_of_the_same_level_when_retrying` |
| `PlayNextLevelUseCase` | next level (FR-06) | the next level of the catalog, answered as locked (`StartResult.isLocked()`) while it is | `should_start_level_2_when_level_1_was_just_won` |
| `LeaveGameUseCase` | leave the game screen | save a game in progress when its variant can (FR-16), for whoever opened it even if the account changed meanwhile (ADR-0009 §6); discard it when the game is over; close the active session | `should_save_the_game_when_leaving_an_unfinished_merge_game` |
| `ApplyMoveUseCase` | play one move | when the move ends the game: a result only if the session earns one (a lost level does not: SORT-7, LEVEL-1), kept only if it beats the current player's best (RANK-1), the game marked pending sync, the saved game discarded, the next level offered | `should_keep_the_old_best_when_the_new_score_is_lower` |
| `UndoMoveUseCase` | undo (FR-45, FR-66) | only while the game is in progress; false where the variant cannot (FR-37, FR-56) | `should_answer_false_when_the_game_is_over` |
| `RedoMoveUseCase` | redo (FR-45) | only while the game is in progress; false where the variant cannot | `should_answer_false_when_the_game_has_no_redo` |
| `PauseGameUseCase` | pause (background, pause button, How to play) | pausing also saves a game in progress when its variant can, so an app closed in the background loses nothing (FR-16); the board is hidden when the variant asks (FIT-6) | `should_save_the_game_when_a_merge_game_is_paused` |
| `ResumeGameUseCase` | resume | only a paused game that is not over | `should_show_the_board_again_when_a_timed_game_is_resumed` |
| `SyncWithServerUseCase` | keep the device up to date (FR-12, FR-14, FR-15) | offline: nothing changes; levels since the stored cursor, each one checked by its variant's builder before it is kept (ADR-0009 §4); with a valid session: the guest's results move to the account, each pending game goes up and the answer is reconciled with `IVariantModule.isBetter`, so a better local record survives; a refused token forgets the session; answers synced, pending or offline | `should_keep_the_local_result_when_it_beats_the_merged_answer` |
| `GetLeaderboardUseCase` | see a ranking | one page of the game's or the level's board, the signed-in player's row marked | `should_mark_the_player_entry_when_signed_in` |
| `RegisterUseCase` | create an account | credentials checked (password 12–128, username pattern), session kept, sync at once (FR-12) | `should_sync_the_offline_progress_when_the_account_is_created` |
| `SignInUseCase` | sign in | session kept and sync at once, so the guest's progress merges with the account | `should_merge_the_guest_progress_when_signing_in` |
| `SignOutUseCase` | sign out | session forgotten, local progress kept (FR-11) | `should_keep_the_local_progress_when_signing_out` |
| `GetAccountUseCase` | see the account | signed in only while the token is valid; an expired session reads as signed out (ADR-0009 §5) | `should_show_signed_out_when_the_token_expired` |
| `GetPreferencesUseCase` | open the app, open the settings | the first launch takes the phone's language when it is Spanish or English, else Spanish (decision P2 of 2026-12-02); the sound preferences applied at once | `should_choose_spanish_when_the_phone_language_is_neither_spanish_nor_english` |
| `ChangePreferencesUseCase` | change sound, language, theme, symbols | stored, and the sound applied at once (FR-09) | `should_mute_the_music_when_it_is_switched_off` |

What changed and why (task 0009): `GameSessionService` implemented seven input ports with eleven operations and held the active game; the services `CatalogService`, `SyncService`, `LeaderboardService`, `AccountService` and `PreferencesService` implemented the rest (Martin, ch. 20: "a use case is an object"). Each use case is now its own class, and the active game is `SessionManager`'s. The old `SaveProgressUseCase` is a step of `ApplyMoveUseCase` (section 3.4).

The ports follow the API contract (`hexablock-api/docs/openapi.yaml`, MD-05): registration with a username, a password of 12 to 128 characters, progress synced per game id with the merged progress as the answer, levels fetched since a stored cursor (`syncedAt`), leaderboards paginated. Local progress belongs to an owner (`ProgressOwner`: the guest or an account) with a pending-sync mark per owner and game; the saved game of each variant and the last game played belong to an owner too, stay on the device and are never merged (ADR-0009 §6); and `IConnectivity` tells the `SyncController` when the connection returns (ADR-0009, FR-15).

## 13. Patterns

| Pattern | Category | Why here |
|---|---|---|
| Strategy | behavioral | Everything that varies per variant or per detail sits behind an interface: rules (context `GameEngine`), scoring (context: each variant's rules), progress (context `GameSession`), piece recipes (context `SeededPieceSource`), topology (context `Board`), the variant's presenter (context `GameSession`), board renderer (context `GameScreen`) (C-06, C-20, C-31). Required by §3.3. |
| Abstract Factory | creational | Each variant creates a family of objects that must match: board, rules with their scoring policy, state with its piece source, capabilities and progress model, the members §3.3 names. The concrete factories show the creation of the scoring policy and the piece source as their own operations; `GameAssembler` is the client that never names the variant. Required by §3.3. |
| Builder | creational | Boards and levels are built step by step and checked once (ADR-0006). `BoardBuilder` is directed by the factories and the levels; `FitLevelBuilder` and `SortLevelBuilder` by the level mappers, which read the file; `Board`, `FitLevel` and `SortLevel` are the products. There is no common builder interface: each director drives one builder, and an interface nobody calls would be an abstraction without a client (`AGENTS.md` §3). |
| Singleton | creational | By injection with a single scope, as §3.3 allows: `AudioManager` (one audio output) and `SessionManager` (one active game) are created once by the composition root; there is no static accessor. Other classes that happen to exist once (the registries, the generator) claim no pattern. |
| Adapter | structural | `GameSession` adapts every typed `GameEngine` (adaptee) to the untyped `IPlayableSession` (target) for the use cases (clients). The repositories adapt `AppDatabase` and the stores to the ports of layer 2; the gateways adapt the HTTP client; the platform drivers adapt the Flutter plugins (external adaptees, section 14.2). |
| Facade | structural | `AudioManager` hides the audio players behind `IAudioOutput` for the preferences use cases and `IGameAudio` for the sounds of the game (FR-09). |
| State | behavioral | The phases decide what a game accepts without conditionals in the engine (C-19c). |
| Observer | behavioral | Three levels (section 6): the engine notifies histories, stopwatch and session; the session notifies the game view model; each view model notifies its screen, and the game screen notifies the sound and the vibration (C-06). |
| Memento | behavioral | Undo restores what each variant needs, and only that (FR-45, FR-66, FIT-4); section 8 says why it replaces Command. |

The behavioral patterns are Strategy, Observer, State and Memento (decision of 2026-12-02).

Participants by pattern (generated):

<!-- BEGIN GENERATED PATTERNS -->
<!-- Generated from docs/diagrams/class-model.json. Edit the model, not this section. -->

| Pattern | Participants (role) |
|---|---|
| Strategy | `ITopology` (strategy), `HexTopology` (concrete strategy), `Board` (context), `IGameRules` (strategy), `GameEngine` (context), `ISlideMergeRule` (strategy), `ILineClearRule` (strategy), `IPieceRecipe` (strategy), `SeededPieceSource` (context), `IScoringPolicy` (strategy), `IProgressModel` (strategy), `HighScoreProgress` (concrete strategy), `CatalogRecipe` (concrete strategy), `HexaLinesRules` (concrete strategy), `HexaLinesRules` (context), `LinesScoringPolicy` (concrete strategy), `HexaFitRules` (concrete strategy), `FitLevelProgress` (concrete strategy), `HexaSortRules` (concrete strategy), `HexaSortRules` (context), `ICascadeRule` (strategy), `StackRecipe` (concrete strategy), `SortScoringPolicy` (concrete strategy), `SortLevelProgress` (concrete strategy), `HexaMergeRules` (concrete strategy), `HexaMergeRules` (context), `TileSpawnRecipe` (concrete strategy), `MergeScoringPolicy` (concrete strategy), `IVariantPresenter` (strategy), `GameSession` (context), `ILevelPresenter` (strategy), `LinesPresenter` (concrete strategy), `FitPresenter` (concrete strategy), `SortPresenter` (concrete strategy), `MergePresenter` (concrete strategy), `GameScreen` (context), `MergeSwipeAnimator` (concrete strategy), `FitSnapAnimator` (concrete strategy), `LineClearAnimator` (concrete strategy), `StackCascadeAnimator` (concrete strategy), `EffectAnimator` (strategy), `IAnimatorCatalog` (context), `IBoardRenderer` (strategy), `HexBoardRenderer` (concrete strategy), `ILevelTileLook` (strategy), `FlatLevelTileLook` (concrete strategy), `StackLevelTileLook` (concrete strategy), `IGameMiniature` (strategy), `RowMiniature` (concrete strategy), `PieceMiniature` (concrete strategy), `PileMiniature` (concrete strategy), `GoalMiniature` (concrete strategy), `ITileLook` (strategy), `StackTileLook` (concrete strategy), `NumberTileLook` (concrete strategy), `OutlineTileLook` (concrete strategy) |
| Builder | `BoardBuilder` (builder), `HexaLinesFactory` (director), `FitLevel` (product), `FitLevel` (director), `FitLevelBuilder` (builder), `SortLevel` (product), `SortLevel` (director), `SortLevelBuilder` (builder), `HexaMergeFactory` (director), `FitLevelMapper` (director), `SortLevelMapper` (director) |
| State | `GameEngine` (context), `GamePhase` (state), `PlayingPhase` (concrete state), `PausedPhase` (concrete state), `WonPhase` (concrete state), `LostPhase` (concrete state) |
| Observer | `GameEngine` (concrete subject), `IStateListener` (observer), `SnapshotHistory` (concrete observer), `GameStopwatch` (concrete observer), `ISessionListener` (observer), `ISyncListener` (observer), `GameSession` (concrete observer), `GameSession` (concrete subject), `ViewModel` (subject), `HomeViewModel` (concrete subject), `LevelSelectViewModel` (concrete subject), `GameViewModel` (concrete observer), `GameViewModel` (concrete subject), `LeaderboardViewModel` (concrete subject), `SettingsViewModel` (concrete subject), `AccountViewModel` (concrete subject), `SyncAnnouncer` (concrete observer), `SyncAnnouncer` (concrete subject), `GameScreen` (concrete observer), `HexaBlockApp` (concrete observer), `HomeScreen` (concrete observer), `LevelSelectScreen` (concrete observer), `SettingsScreen` (concrete observer), `AccountScreen` (concrete observer), `LeaderboardScreen` (concrete observer), `IMomentListener` (observer), `GameFeedback` (concrete subject), `GameSounds` (concrete observer), `PhoneVibration` (concrete observer) |
| Adapter | `GameEngine` (adaptee), `ApplyMoveUseCase` (client), `SessionManager` (client), `IPlayableSession` (target), `GameSession` (adapter), `DriftLevelRepository` (adapter), `DriftProgressRepository` (adapter), `DriftSavedGameRepository` (adapter), `AppDatabase` (adaptee), `KeyValuePreferencesRepository` (adapter), `SecureSessionStore` (adapter), `HttpProgressGateway` (adapter), `HttpLeaderboardGateway` (adapter), `HttpAccountGateway` (adapter), `HttpLevelGateway` (adapter), `AudioplayersEffectsPlayer` (adapter), `AudioplayersMusicPlayer` (adapter), `FlutterAssetReader` (adapter), `SharedPreferencesStore` (adapter), `FlutterSecureStore` (adapter), `ConnectivityPlusMonitor` (adapter), `PackageHttpClient` (adapter) |
| Abstract Factory | `IGameFactory` (abstract factory), `GameAssembler` (client), `HexaLinesFactory` (concrete factory), `HexaFitFactory` (concrete factory), `HexaSortFactory` (concrete factory), `HexaMergeFactory` (concrete factory) |
| Memento | `ISnapshotable` (originator), `SnapshotHistory` (caretaker), `RedoableSnapshotHistory` (caretaker), `FitState` (originator), `FitSnapshot` (memento), `MergeState` (originator), `MergeSnapshot` (memento) |
| Facade | `GetPreferencesUseCase` (client), `ChangePreferencesUseCase` (client), `IAudioOutput` (facade interface), `IGameAudio` (facade interface), `AudioManager` (facade), `IEffectsPlayer` (subsystem), `IMusicPlayer` (subsystem) |
| Singleton | `SessionManager` (singleton), `AudioManager` (singleton) |
| Null Object | `SilentAudioOutput` (null object) |

<!-- END GENERATED PATTERNS -->

## 14. Invariants checked at creation (C-32, ADR-0010)

The client has no value objects. Each value that a wrapper class used to check is now an `int`, a `String`, an enum or a record, and the class that creates the object that holds it checks it. Every class lists its own invariant in section 15, and the operations that refuse a value declare `{exception InvalidValueError}`.

| Value | Type now | Checked by | Was |
|---|---|---|---|
| score, moves, seconds, goals, streak | `int` | the state that holds them (`LinesState`, `MergeState`), `GameOutcome`, the progress model that creates a `GameResult` | `Score`, `MoveCount`, `ElapsedTime`, `GoalCount`, `Streak` |
| stars (1–3) | `int` (a statistic of `GameResult`) | the progress model that creates a `GameResult`, with the stars of the level (`FitLevel.starsFor`, `SortLevel.starsFor`) | `StarCount` |
| game id, level id, level number, version, difficulty | `String`, `int` | `LevelHeader` (check L1 and ranges) | `GameId`, `LevelId`, `LevelNumber`, `LevelVersion`, `Difficulty` |
| par, thresholds | `int` | the level that holds them (`FitLevel`: F4; `SortLevel`: S2); nobody copies them | `LevelPar`, `MoveThresholds` |
| radius | `int` | `BoardBuilder.build`, `SortLevel` | `Radius` |
| direction, axis, rotation steps | `int` | the board and the topology, `HexaMergeRules.validate` (a swipe), `RotateFitPiece`, `PlayerIntent.swipe` | `Direction`, `Axis`, `RotationSteps` |
| seed, generator state | `int` | `Mulberry32`, `SortLevel` | `Seed`, `GeneratorState` |
| tray slot, piece id | `int` | `HexaLinesRules.validate` and `Tray` (a slot), `FitPiece` (an id), `PlayerIntent` (a slot) | `TraySlot`, `PieceId`, `PieceRef` |
| color | `enum TileColor` | the enum itself, and the level mapper that parses it | `ColorId`, `ColorToken` |
| topology id | `String` | `TopologyRegistry.resolve` | `TopologyId` |
| history limit (none: unlimited) | `int` | `SnapshotHistory` | `HistoryCapacity` |
| stack size range, colors of a tray, spawn odds | `int`, `List<TileColor>` | `SortLevel` (S1), `TileSpawnRecipe` | `StackSizeRange`, `TrayParams`, `SpawnOdds` |
| email, username, password | `String` | `Credentials.forRegistration`, `Credentials.forSignIn` | `Email`, `Password` |
| user id, token, language, theme | `String`, `enum Language`, `enum ThemeChoice` | `AuthSession`, `ProgressOwner.account`, the enums | `UserId`, `AccessToken`, `LanguageCode` |
| rejection reason, event kind, statistic key | `String` (translation, sound or statistic key) | the rules and events that create them; nothing in the core branches on them | `RejectionReason`, `EventKind` |

Classes that stay classes, without a stereotype, because they have behavior or the engine needs them: `Coordinate` (map key, compared by content), `Shape`, `Board`, `NumberTile` (`IMergeable`), `ColorStack`, `TopBlock`, `TileSpawn`, `LinesPiece`, `Tray`, the states, the Fit moves, `GameOutcome`, `LevelHeader`, `LevelCatalog`, `CapabilitySet`, `Preferences` (its first-launch rule and its copies), `ProgressOwner` (guest or account), and the entities with identity `FitLevel`, `SortLevel` and `FitPiece`. The snapshots, the events, the request and response models, the DTOs and `InvalidValueError` stay classes with the stereotype that says why they have no behavior (section 1).

### 14.1 Named records

Every group of values without behavior is a named record (a Dart `typedef` with named fields, ADR-0010), and the signatures use its name. The class that creates each one checks its values.

<!-- BEGIN GENERATED RECORDS -->
<!-- Generated from docs/diagrams/class-model.json. Edit the model, not this section. -->

| Record | Fields | Layer · folder | Checked by | What it is | Traces |
|---|---|---|---|---|---|
| `Validation` | `({bool accepted, String reason})` | domain · `core/engine` | `IGameRules.validate` and the Fit moves: `reason` is a translation key when the move is refused and empty when it is accepted | The answer of a validation: whether the move is accepted and, when it is not, why. | C-19c, FR-41 |
| `Resolution<TState>` | `({TState state, List<GameEvent> events})` | domain · `core/engine` | `IGameRules.resolve`: the events are the variant's, in the order they happened | The settled state after a move and the variant events it produced. | C-19c, C-06 |
| `AssembledGame<TCell, TMove, TState>` | `({GameEngine<TCell, TMove, TState> engine, CapabilitySet capabilities, IProgressModel progressModel})` | domain · `core/engine` | `GameAssembler`: the capabilities observe this engine | A game put together from a factory: its engine, the capabilities that observe it and its progress model. | C-20, C-21 |
| `ClearedRows<TCell>` | `({Board<TCell> board, List<List<Coordinate>> lines, Set<Coordinate> cleared})` | domain · `core/rules` | `LineClearRule.clearFullRows`: a cell on two full rows is in `cleared` once | The board after the full rows were emptied, the rows, and the emptied cells. | FR-33, LINES-1, LINES-2 |
| `MergedBoard<TCell>` | `({Board<TCell> board, Map<Coordinate, TCell> merged, Map<Coordinate, Coordinate> moves})` | domain · `core/rules` | `SlideMergeRule.mergeCollisions`: each content merges once per move (MERGE-2) | The board after the collisions of a slide merged, and each merged content keyed by the cell where it lies. | FR-62, MERGE-2 |
| `Draw<T>` | `({T value, IRandomSource next})` | domain · `core/random` | `IRandomSource` and the recipes that draw | One draw: the value and the source that gives the next one (the source is immutable, NFR-05). | NFR-05 |
| `PieceDraw<TPiece>` | `({TPiece piece, IPieceSource<TPiece> rest})` | domain · `core/pieces` | `IPieceSource.next`, called only while `isExhausted()` is false | One piece and the source that gives the pieces after it. | C-19d |
| `GameResult` | `({Map<String, int> stats, DateTime achievedAt})` | domain · `core/progress` | the `IProgressModel` that creates it (`HighScoreProgress`, `FitLevelProgress`, `SortLevelProgress`): the keys of its variant, no negative value, 1 ≤ "stars" ≤ 3 and "moves" ≥ 1 when the result has stars (the contract's `LevelProgressItem`), `achievedAt` in UTC; `ProgressRowMapper` checks the same when it reads a row | The result of one game as it is saved, synced and ranked: the statistics its progress model keeps ("score"; or "stars" with "moves" and, in Fit, "seconds"), keyed by name so a new kind of result adds a key and no field (P-1), and when it was reached. | FR-08, FR-12, RANK-1, RANK-2 |
| `LinesMove` | `({int slot, Coordinate at})` | domain · `variants/hexa_lines` | `HexaLinesRules.validate`: the slot holds a piece and the piece fits at the cell (refused with a translation key, not an error) | Place the piece of one tray slot with its origin at a cell. | FR-32 |
| `TrayRefill<TPiece>` | `({Tray<TPiece> tray, IPieceSource<TPiece> source})` | domain · `core/pieces` | `Tray.refilled` | A refilled tray and the piece source after its draws, one per slot. | FR-31, SORT-6 |
| `SortMove` | `({int slot, Coordinate at})` | domain · `variants/hexa_sort` | `HexaSortRules.validate`: the slot holds a stack and the cell is on the board and empty | Place the stack of one tray slot on an empty cell. | FR-51, SORT-6, SORT-7 |
| `Cascade` | `({Board<ColorStack> board, List<TopBlock> removed, List<GameEvent> events})` | domain · `variants/hexa_sort` | `CascadeTransferRule.resolveFrom` | The board after a cascade, the blocks it removed and its events in order. | FR-52, FR-53, SORT-1, SORT-4 |
| `MergeMove` | `({int direction})` | domain · `variants/hexa_merge` | `HexaMergeRules.validate`: the direction is below `Board.directionCount()` and the swipe changes the board (`SlideMergeRule.changes`) | Swipe in one of the topology's directions. | FR-61 |
| `SpawnedState` | `({MergeState state, Coordinate at})` | domain · `variants/hexa_merge` | `MergeState.withTileSpawned`: `at` was an empty cell before the spawn and holds the new tile in `state` | The state after one tile spawned and the cell where it appeared. The Dart code writes this record inline as the return type of withTileSpawned. | FR-63 |
| `SavedGame` | `({String gameId, String levelId, String payload})` | application · `session` | `GameSession.save` (a non-empty payload from the codec) | A game in progress exported by its variant: the game id, the level id (empty for endless variants) and an opaque payload only that variant's codec reads. | FR-16 |
| `ProgressRecord` | `({String gameId, String levelId, GameResult best})` | application · `session` | `ApplyMoveUseCase` when it records a result, `SyncWithServerUseCase` when it stores the server's, and `ProgressRowMapper` when it reads a row: `levelId` is empty (an endless game) or starts with `gameId` | The best result of a game (empty `levelId`) or of one of its levels, for one owner (the repository keys it by `ProgressOwner`, ADR-0009). | FR-08, FR-12, FR-21 |
| `LastPlayed` | `({String gameId, String levelId})` | application · `session` | `StartGameUseCase` when it remembers the game | The last game played and its level (empty for an endless game), for Continue. | FR-19 |
| `LevelDocument` | `({LevelHeader header, String document})` | application · `session` | the level mapper that reads the header from the document (`LevelMapper.toHeader`) | A level definition in the API level format, with its header read. | FR-04, FR-14 |
| `LevelPage` | `({List<LevelDocument> levels, DateTime syncedAt})` | application · `session` | `HttpLevelGateway`: `syncedAt` is the time the server returned | The levels changed since a cursor and the new cursor (`GET /levels?updatedAfter`, ADR-0009 §4). | FR-14, FR-23 |
| `SyncAnswer` | `({bool authorized, List<ProgressRecord> merged})` | application · `session` | `HttpProgressGateway`: `authorized` is false when the API refuses the token (401), and then `merged` is empty | What the server answered to a progress sync: whether it accepted the session and, if so, the merged progress of the game. | FR-12, FR-21 |
| `StatLine` | `({String labelKey, String value, FigureShape shape, int total, int clockLimit, String noteKey, Map<String, Object> noteArgs})` | application · `session` | the presenter that builds the view, through HudFigure | One figure of the HUD (spec 6.3): the translation key of its label, its value as text, its shape, the total of a goal, the clock seconds after which a stars figure loses one star (0 for none) and the note under it (a translation key and its values; an empty key for none). | C-20 |
| `ResultSummary` | `({String titleKey, String leadKey, Map<String, Object> leadArgs, String retryKey, int score, List<StatLine> lines})` | application · `session` | the presenter that builds the view once the game is won or lost; `score` is null for a game without points | What the result sheet of a finished game says: its title, its lead, the button that plays again, the score to count up and its rows, read like the figures of the HUD. | FR-06, FR-07, FR-08, C-20 |
| `Effect` | `({String kind, List<List<int>> cells, int amount})` | application · `session` | `GameSession`, from the kind, the cells and the amount of each event | One effect to animate and to sound: the event kind, the positions of its cells (the numbers of each `Coordinate`) and how many units it moved or removed (0 when it counts none). | FR-09, C-20 |
| `Notice` | `({String key, Map<String, Object> args})` | application · `session` | the presenter of the variant that builds it (`IVariantPresenter.noticeOf`) | A message the variant tells the player once, after a move: the translation key and the values of its placeholders; an empty key means none (Hexa Merge: `mergeReachedTitle` with its configured target). | FR-64, MERGE-1, C-20 |
| `RemoteErrorDetail` | `({String field, String issue})` | application · `session` | Http*Gateway error parser from the FR-25 error envelope | One field-level validation or domain failure detail returned by the API. | FR-25, FR-11, FR-12 |
| `HttpRequest` | `({String method, Uri uri, Map<String, String> headers, String body, Duration timeout})` | adapters · `remote` | Http*Gateway adapters when sending a REST request | Outbound HTTP request passed to IHttpClient (body is empty when omitted). | NFR-02, FR-25 |
| `HttpResponse` | `({int statusCode, String body, Map<String, String> headers})` | adapters · `remote` | IHttpClient implementations returning an HTTP response | Inbound HTTP response parsed by the layer-3 remote gateways. | NFR-02, FR-25 |
| `DecodedFitSession` | `({FitState state, Duration elapsed, List<FitSnapshot> past, List<FitSnapshot> future})` | adapters · `variants/hexa_fit` | `FitStateMapper.decodeSession` and `FitState.restore` | A decoded Hexa Fit saved session: board state, elapsed time and undo/redo stacks (FR-16, FR-45, FIT-5). | FR-16, FR-45, FIT-5 |
| `HowToPlay` | `({String gameId, String nameKey, List<HowToSection> sections, bool stopsClock})` | frameworks · `common` | `showHowToPlay`, which shows it as given | How to play one game: its name, its sections and whether the sheet stops a clock. The composition root builds one per game. | FR-17 |
| `ApplicationGraph` | `({IApplyMoveUseCase applyMove, ICanApplyMoveUseCase canApplyMove, IConnectivity connectivity, IContinueGameUseCase continueGame, AppDatabase database, IGetAccountUseCase getAccount, IGetLeaderboardUseCase getLeaderboard, ILeaveGameUseCase leaveGame, ILevelRepository levels, IListGamesUseCase listGames, IListLevelsUseCase listLevels, IPauseGameUseCase pauseGame, IPlayNextLevelUseCase playNextLevel, CurrentPlayer player, IPreviewRowsUseCase previewRows, IProgressRepository progress, IRedoMoveUseCase redoMove, IRegisterUseCase register, IResumeGameUseCase resumeGame, IRetryGameUseCase retryGame, ISavedGameRepository savedGames, SessionManager sessionManager, ISessionStore sessions, ISignInUseCase signIn, ISignOutUseCase signOut, IStartGameUseCase startGame, ISyncWithServerUseCase syncWithServer, IUndoMoveUseCase undoMove, VariantRegistry variants})` | frameworks · `lib` | `CompositionRoot.buildGraph`, which creates every member | Everything CompositionRoot.buildGraph wires, handed to HexaBlockApp and to the tests in one value: the database, the registry, the repositories, the player, the session manager and the use cases. | ADR-0003, ADR-0012 |
| `DefeatWords` | `({String titleKey, String reasonKey})` | frameworks · `game` | Nothing to check: the keys come from the composition root | What a lost game says over its board, as translation keys; the composition root gives one per game that can be lost. | FR-06 |
| `LicensedPackage` | `({String name, List<LicenseEntry> entries})` | frameworks · `settings` | LicenseGroups, which builds them | A package and the license entries it appears in. | NFR-07 |
| `HowToSection` | `({String headingKey, String textKey, String levelTextKey, Map<String, String> levelFigures})` | frameworks · `common` | Nothing to check: the keys come from the composition root | One section of how to play: its heading and text, and the text to show while a level is played with the HUD figure each placeholder reads. | FR-17 |
| `LevelSelectLook` | `({String hintKey, String bestKey, ILevelTileLook tile})` | frameworks · `game` | Nothing to check: the composition root builds it | How the level select of one game draws and describes its levels. | FR-02, C-31 |
| `MergeTile` | `({Color color, int lap, double numberSize})` | frameworks · `rendering/onix` | OnixColors, which derives it | The face of a numbered tile: its color, how many times the color cycle repeated and the size of its number. | FR-60 |
| `TileSprite` | `({Image image, Rect box})` | frameworks · `rendering/onix` | TileSpriteCache, which records it | A recorded tile: its image and where that image goes around the anchor. | NFR-07 |
| `LeaderboardSnapshot` | `({List<LeaderboardEntry> entries, DateTime loadedAt, bool isStale})` | application · `session` | `GetLeaderboardUseCase.execute` | One loaded ranking page, when the server gave it and whether it is the remembered one. | FR-13 |
| `SheenFrame` | `({List<List<int>> cells, String fill, double progress})` | frameworks · `game/effects` | Nothing to check: FitSnapAnimator builds it | The sheen over a placed piece and how far it has crossed it. | FIT-4 |
| `MotionCue` | `({Duration at, CueKind kind, List<List<int>> cells, int level, String fill, int step, int amount})` | frameworks · `game` | Nothing to check: each motion builds its own | One moment of a motion and what it is about. | FR-09 |
| `StackFrame` | `({BoardView board, List<FlyingTile> flights, List<LooseTile> loose})` | frameworks · `game` | Nothing to check: StackCascade and LineClearAnimator build it | What the board shows at one moment of a cascade. | HS-3 |
| `FlyingTile` | `({String fill, List<int> from, int fromLevel, List<int> to, int toLevel, int peakFrom, int peakTo, double progress})` | frameworks · `game` | Nothing to check: StackCascade builds it | One tile in the air between two stacks. | HS-3 |
| `LooseTile` | `({String fill, List<int> at, int level, double light, double scale, double opacity})` | frameworks · `game` | Nothing to check: StackCascade and LineClearAnimator build it | One tile drawn apart from its stack. | HS-3, HL-5 |
| `MergeFrame` | `({BoardView board, List<SlidingTile> tiles, List<MergeRing> rings})` | frameworks · `game` | Nothing to check: MergeSlide builds it | What the board shows at one moment of a swipe. | NFR-07 |
| `SlidingTile` | `({List<int> from, List<int> to, String label, double progress, double stretch, double scale, double light, double opacity, String oldLabel, double labelScale, double labelOpacity})` | frameworks · `game` | Nothing to check: MergeSlide builds it | One tile of a swipe in movement. | NFR-07 |
| `MergeRing` | `({List<int> at, double progress})` | frameworks · `game` | Nothing to check: MergeSlide builds it | A ring that widens around a great merge. | NFR-07 |
| `LineCell` | `({List<int> at, String fill, double scale, double light, double opacity})` | frameworks · `game` | Nothing to check: LineClear builds it | One cell of a placement drawn apart while it plays. | HL-5 |
| `LineFrame` | `({BoardView board, List<LineCell> cells, Offset shake})` | frameworks · `game` | Nothing to check: LineClear builds it | What the board shows at one moment of a placement. | HL-5 |
| `LabelFrame` | `({double opacity, double scale, double rise})` | frameworks · `game` | Nothing to check: LineClear builds it | Where the combo label is at one moment. | HL-5 |
| `WaveCell` | `({double lift, double light})` | frameworks · `game` | Nothing to check: FitWave builds it | How high and how lit a cell is at one moment of the wave. | FIT-4 |
| `PlacedSheen` | `({List<List<int>> cells, String fill})` | frameworks · `game/effects` | Nothing to check: FitSnapAnimator builds it | The piece the sheen crosses. | FIT-4 |
| `ComboLabel` | `({String text, String sub})` | frameworks · `game/effects` | Nothing to check: LineClearAnimator builds it | What the label over a clear says. | HL-5 |

<!-- END GENERATED RECORDS -->

### 14.2 External types

The types of external packages that the model names. They are adaptees or subsystems of the classes that use them, not classes of the project, so they are not drawn as boxes.

<!-- BEGIN GENERATED EXTERNAL-TYPES -->
<!-- Generated from docs/diagrams/class-model.json. Edit the model, not this section. -->

| Type | From | Used by |
|---|---|---|
| `Client` | `package:http` (HTTP client) | PackageHttpClient (Adapter: adaptee behind IHttpClient) |
| `QueryExecutor` | `package:drift` (ADR-0007) | `AppDatabase`: tests pass `NativeDatabase.memory()`, the app the native opener of `drift_flutter` |
| `SharedPreferencesAsync` | `package:shared_preferences` (ADR-0007) | `SharedPreferencesStore` (Adapter: adaptee) |
| `FlutterSecureStorage` | `package:flutter_secure_storage` (ADR-0007) | `FlutterSecureStore` (Adapter: adaptee) |
| `Connectivity` | `package:connectivity_plus`, added with the sync task (ADR-0009) | `ConnectivityPlusMonitor` (Adapter: adaptee) |
| `AudioPlayer` | `audioplayers` (FR-09) | `AudioplayersEffectsPlayer`, `AudioplayersMusicPlayer` (Adapter: adaptee) |
| `Canvas` | `dart:ui` | `IBoardRenderer` |
| `Offset` | `dart:ui` | `IBoardRenderer` |
| `Size` | `dart:ui` | `IBoardRenderer`: the space a board has to fit in |
| `Color` | `dart:ui` | `IBoardRenderer` |
| `BuildContext` | `package:flutter/widgets.dart` | the screens |
| `Widget` | `package:flutter/widgets.dart` | the screens |
| `Path` | `dart:ui` (Flutter engine) | the renderer and the licenses screen |
| `LicenseEntry` | `package:flutter/foundation.dart` | LicenseGroups and the licenses screens |
| `StreamSubscription` | `dart:async` | `ConnectivityPlusMonitor`: the changes of the network it listens to |
| `ConnectivityResult` | `package:connectivity_plus` (ADR-0009) | `ConnectivityPlusMonitor` |
| `Rect` | `dart:ui` | the board renderer, the sprite cache and the tray painter |
| `BlendMode` | `dart:ui` | `TileSpriteCache` |
| `Image` | `dart:ui` | `TileSpriteCache` |
| `AnimationController` | `package:flutter/animation.dart` | the effect animators of the game screen |
| `TickerProvider` | `package:flutter/scheduler.dart` | the effect animators of the game screen |
| `Listenable` | `package:flutter/foundation.dart` | the effect animators of the game screen |
| `TargetPlatform` | `package:flutter` (foundation) | `CompositionRoot`: which haptics and launch screen the device has |

<!-- END GENERATED EXTERNAL-TYPES -->

## 15. Class reference

Every class of the model, grouped by package, scope and folder (generated).

<!-- BEGIN GENERATED CLASS-REFERENCE -->
<!-- Generated from docs/diagrams/class-model.json. Edit the model, not this section. -->

### Generic engine (`hexablock_engine`, `core/`)

**Folder `core/geometry`**

#### `Coordinate` — class

domain · `hexablock_engine` · `core/geometry` · Traces: ADR-0004, C-31, ADR-0010

A cell position as a list of integers. Immutable and compared by content, because Board keys its cells by it (ADR-0010). Only the topology and the board renderer of the same topology interpret the numbers, through component(index) and dimension(); the layer-3 mappers copy them to and from JSON and into the views (List<int>); rules ask the topology.

- **Invariant:** At least one component (check coordinate-empty). The topology that receives it checks the length and the range (ITopology.isValid).
- **Attributes:** `-components: List<int>`
- **Operations:** `+Coordinate(components : List<int>) {exception InvalidValueError}`, `+component(index : int) : int`, `+dimension() : int`, `+operator ==(other : Object) : bool`, `+hashCode() : int`

#### `ITopology` — interface

domain · `hexablock_engine` · `core/geometry` · Strategy (strategy) · Traces: ADR-0004, C-31, NFR-02, game-rules Terms

The grid geometry: neighbors, the directions (0 .. directionCount - 1), the axes (0 .. axisCount - 1), rotation by steps, and the fixed order of cells. The board, the rules and the shapes depend on it, never on hexagons. id is the name a level file gives in board.topology.

- **Operations:** `+id() : String`, `+directionCount() : int`, `+axisCount() : int`, `+isValid(at : Coordinate) : bool`, `+neighborsOf(at : Coordinate) : List<Coordinate>`, `+step(from : Coordinate, towards : int) : Coordinate`, `+translate(cell : Coordinate, by : Coordinate) : Coordinate`, `+rotate(cell : Coordinate, steps : int) : Coordinate`, `+rowsAlong(axis : int, cells : Set<Coordinate>) : List<List<Coordinate>>`, `+inFixedOrder(cells : Iterable<Coordinate>) : List<Coordinate>`, `+orderedTowards(towards : int, cells : Iterable<Coordinate>) : List<Coordinate>`, `+regularShape(radius : int) : Set<Coordinate>`

#### `HexTopology` — class

domain · `hexablock_engine` · `core/geometry` · Strategy (concrete strategy) · Traces: ADR-0004, FR-30, FR-50, FR-60, FIT-2

Hexagonal topology on axial coordinates [q, r]. Rotation by one step maps [q, r] to [-r, q + r]; six steps make a full turn. Fixed order: r ascending, then q ascending. Its id is "hex". Adapted from Red Blob Games, "Hexagonal Grids" (Amit Patel), https://www.redblobgames.com/grids/hexagons/. The composition root registers one instance in the TopologyRegistry.

- **Attributes:** `-unitDirections: List<Coordinate>`
- **Operations:** `+HexTopology()`, `+id() : String`, `+directionCount() : int`, `+axisCount() : int`, `+isValid(at : Coordinate) : bool`, `+neighborsOf(at : Coordinate) : List<Coordinate>`, `+step(from : Coordinate, towards : int) : Coordinate`, `+translate(cell : Coordinate, by : Coordinate) : Coordinate`, `+rotate(cell : Coordinate, steps : int) : Coordinate`, `+rowsAlong(axis : int, cells : Set<Coordinate>) : List<List<Coordinate>>`, `+inFixedOrder(cells : Iterable<Coordinate>) : List<Coordinate>`, `+orderedTowards(towards : int, cells : Iterable<Coordinate>) : List<Coordinate>`, `+regularShape(radius : int) : Set<Coordinate>`
- **Relations:** realization `ITopology`

#### `TopologyRegistry` — class

domain · `hexablock_engine` · `core/geometry` · Traces: ADR-0004, C-31, NFR-02, FR-04

The topologies the app knows, keyed by id. The composition root registers them; the level builders resolve the topology a level declares here. It implements the "factory" through which ADR-0004 resolves the topology of a level: a lookup by id of the instances the composition root registered, because a topology has no per-level state to build.

- **Invariant:** one topology per id: register refuses a repeated id, and resolve refuses an id that is not registered (check board.topology).
- **Attributes:** `-topologies: Map<String, ITopology>`
- **Operations:** `+TopologyRegistry()`, `+register(topology : ITopology) : void {exception InvalidValueError}`, `+isRegistered(id : String) : bool`, `+resolve(id : String) : ITopology {exception InvalidValueError}`
- **Relations:** aggregation `ITopology` [*] topologies

#### `Shape` — class

domain · `hexablock_engine` · `core/geometry` · Traces: FR-31, FR-40, FIT-2, LINES-5, FIT-1

A set of cells relative to the origin: a piece outline or a Fit figure. It moves and rotates through its topology. hasHoles answers whether the set encloses cells that are not in it, looking at the unbounded grid (FIT-1: a figure has none).

- **Invariant:** At least one cell (check shape-empty), all valid in the topology, connected through neighbors (check shape-disconnected).
- **Attributes:** `-cells: Set<Coordinate>`, `-topology: ITopology`
- **Operations:** `+Shape(cells : Set<Coordinate>, topology : ITopology) {exception InvalidValueError}`, `+cells() : Set<Coordinate>`, `+size() : int`, `+placedAt(anchor : Coordinate) : Set<Coordinate>`, `+rotated(steps : int) : Shape`, `+hasHoles() : bool`
- **Relations:** association `ITopology` [1] topology; aggregation `Coordinate` [*] cells

**Folder `core/board`**

#### `TileColor` — enum

domain · `hexablock_engine` · `core/board` · Traces: FR-31, FR-50, LINES-7, ADR-0010

The palette shared by Hexa Lines pieces and Hexa Sort tiles: the closed set of colors of the API level format ($defs/color). It is the Color of assignment §1.5 for Hexa Lines. The presenters and the painter map each value to a screen color and a symbol.

- **Literals:** `red`, `orange`, `yellow`, `green`, `cyan`, `violet`

#### `Board<TCell>` — class

domain · `hexablock_engine` · `core/board` · Strategy (context) · Traces: C-19, C-19a, ADR-0004, NFR-04

The immutable board: the coordinates of one topology and the content of the occupied ones. Every change returns a new board. The HexBoard<TCell> of the assignment is Board<TCell> with a HexTopology; its rotation is the topology's (ITopology.rotate, used by Shape). TCell has no bound: the board only stores and returns contents. Strategy context of ITopology: it answers the geometry the rules need (neighbors, rows along every axis, the number of directions, the order of a slide and the fixed order of cells), so no rule holds the topology. cellAt answers only for an occupied cell (isEmptyAt first) and neighborTowards only where hasNeighborTowards. Its constructor is library-private: BoardBuilder calls it, and the with… operations return boards that keep the invariant.

- **Invariant:** Every coordinate is valid in the topology; contents only on board coordinates.
- **Attributes:** `-topology: ITopology`, `-coordinates: List<Coordinate>`, `-contents: Map<Coordinate, TCell>`, `-cells: Set<Coordinate>`
- **Operations:** `~Board(topology : ITopology, coordinates : List<Coordinate>, contents : Map<Coordinate, TCell>) {exception InvalidValueError}`, `+coordinates() : List<Coordinate>`, `+contains(at : Coordinate) : bool`, `+cellAt(at : Coordinate) : TCell`, `+isEmptyAt(at : Coordinate) : bool`, `+isFull() : bool`, `+emptyCoordinates() : List<Coordinate>`, `+occupied() : Map<Coordinate, TCell>`, `+neighborsOf(at : Coordinate) : List<Coordinate>`, `+neighborTowards(from : Coordinate, towards : int) : Coordinate`, `+hasNeighborTowards(from : Coordinate, towards : int) : bool`, `+rows() : List<List<Coordinate>>`, `+directionCount() : int`, `+orderedTowards(towards : int) : List<Coordinate>`, `+inFixedOrder(cells : Iterable<Coordinate>) : List<Coordinate>`, `+canPlace(cells : Set<Coordinate>) : bool`, `+withCell(at : Coordinate, cell : TCell) : Board<TCell> {exception InvalidValueError}`, `+withCells(cells : Map<Coordinate, TCell>) : Board<TCell> {exception InvalidValueError}`, `+withoutCells(cells : Iterable<Coordinate>) : Board<TCell>`
- **Relations:** association `ITopology` [1] topology; aggregation `Coordinate` [*] coordinates

#### `BoardBuilder<TCell>` — class

domain · `hexablock_engine` · `core/board` · Builder (builder) · Traces: ADR-0006, NFR-01, NFR-05

Builds a valid Board step by step: a regular board of a radius (configuration: 4 for Lines, 2 for Sort and Merge) or an arbitrary set of cells (a Fit figure), then initial contents. A radius below 0 or a content outside the board raises InvalidValueError.

- **Invariant:** at least one cell (a radius below 0 gives none, so build() refuses it: check board-empty); every cell valid in the topology; contents only on board cells.
- **Attributes:** `-topology: ITopology`, `-cells: Set<Coordinate>`, `-contents: Map<Coordinate, TCell>`
- **Operations:** `+BoardBuilder(topology : ITopology)`, `+regular(radius : int) : BoardBuilder<TCell>`, `+cells(cells : Iterable<Coordinate>) : BoardBuilder<TCell>`, `+withCell(at : Coordinate, cell : TCell) : BoardBuilder<TCell>`, `+build() : Board<TCell> {exception InvalidValueError}`
- **Relations:** association `ITopology` [1] topology; association `Board` (creates)

**Folder `core/errors`**

#### `InvalidValueError` — error

domain · `hexablock_engine` · `core/errors` · Traces: C-32, ADR-0006, ADR-0010, FR-04, FR-14

Raised when a value is refused (C-32, ADR-0010): by a constructor, named constructor or builder that checks an invariant (a negative score, a level number below 1, a board content outside the board). Every refusal names its check: a level-format code (L1, L2, F1–F4, S1, S2), board.topology for a topology that is not registered, or the invariant broken (coordinate-empty, shape-empty, shape-disconnected, piece-id, …). Drawn once, in the view of the core; the operations that raise it declare {exception InvalidValueError} (Larman 7.6).

- **Attributes:** `-message: String`, `-check: String`
- **Operations:** `+InvalidValueError(message : String, check : String)`, `+message() : String`, `+check() : String`

**Folder `core/engine`**

#### `IGameRules<TCell, TMove, TState>` — interface

domain · `hexablock_engine` · `core/engine` · Strategy (strategy) · Traces: C-19, C-19b, C-19c, C-06, C-20, NFR-01

The rules of one variant: the steps of the game cycle that vary (§3.1: which moves are valid, apply a move, run the resolution rule, evaluate the end). GameEngine delegates each step to it. validate answers a Validation; resolve runs the resolution rule (lines, cascade, merge) and answers the settled state with the variant's events.

- **Operations:** `+boardOf(state : TState) : Board<TCell>`, `+validate(state : TState, move : TMove) : Validation`, `+apply(state : TState, move : TMove) : TState`, `+resolve(state : TState) : Resolution<TState>`, `+evaluate(state : TState) : GameEnd`, `+outcomeOf(state : TState) : GameOutcome`

#### `GameEngine<TCell, TMove, TState>` — class

domain · `hexablock_engine` · `core/engine` · Strategy (context), State (context), Observer (concrete subject), Adapter (adaptee) · Traces: C-19, C-19c, C-20, NFR-01, NFR-04, FR-03

The generic engine (C-19c). submit runs the cycle for every move: the phase accepts it → validate → apply → resolve → evaluate → phase transition → notify the listeners with one StateChange that names its cause; it answers whether the move was accepted. Concrete; it never asks which variant it runs. phase() answers the name of the current phase, not the State object; board() asks the rules for the board of the current state (IGameRules.boardOf), which the engine test with a test cell type reads (C-23c). restore replaces the state for the undo history (the state is the Memento originator). Scoring happens inside the rules. Observer subject without an abstract subject (GoF allows it: there is one kind of subject). GameSession adapts it to the untyped IPlayableSession (Adapter: adaptee).

- **Attributes:** `-rules: IGameRules<TCell, TMove, TState>`, `-listeners: List<IStateListener<TState>>`, `-state: TState`, `-phase: GamePhase`
- **Operations:** `+GameEngine(rules : IGameRules<TCell, TMove, TState>, initial : TState)`, `+state() : TState`, `+phase() : PhaseKind`, `+board() : Board<TCell>`, `+submit(move : TMove) : bool`, `+pause() : void`, `+resume() : void`, `+restore(state : TState) : void`, `+outcome() : GameOutcome`, `+accepts(move : TMove) : bool`, `+addListener(listener : IStateListener<TState>) : void`, `+removeListener(listener : IStateListener<TState>) : void`
- **Relations:** realization `IRestorable`; association `IGameRules` [1] rules; association `GamePhase` [1] phase; association `IStateListener` [*] listeners

#### `IRestorable<TState>` — interface

domain · `hexablock_engine` · `core/engine` · Traces: FR-45, FR-66, C-21

Something whose current state can be replaced by a restored one. The undo history needs only this of the engine (ISP).

- **Operations:** `+restore(state : TState) : void`

#### `GameEnd` — enum

domain · `hexablock_engine` · `core/engine` · Traces: C-19c, FR-06, FR-07, FR-35, FR-43, FR-54, MERGE-1

The verdict of evaluate after each move.

- **Literals:** `ongoing`, `won`, `lost`

#### `GameOutcome` — class

domain · `hexablock_engine` · `core/engine` · Traces: C-19e, FR-05, FR-06, FIT-3, SORT-7, SCORE-1, SCORE-2, LINES-3, NFR-01

What a finished game measured, for its progress model: its end and its statistics as key → value pairs that the engine never interprets (P-1): the rules of each variant choose the keys ("score" for Lines, Sort and Merge, "moves" for Fit and Sort), and only that variant's progress model and the screen's labels read them. stat(key) answers 0 for a key the game does not measure. withSeconds adds the "seconds" of the timer capability, the one key the core writes, because ITimed is a core capability (FIT-3). A fifth variant with another kind of result adds keys, not fields.

- **Invariant:** every value >= 0; every key is a lowercase name (check stat-key).
- **Attributes:** `-end: GameEnd`, `-stats: Map<String, int>`
- **Operations:** `+GameOutcome(end : GameEnd, stats : Map<String, int>) {exception InvalidValueError}`, `+end() : GameEnd`, `+stat(key : String) : int`, `+stats() : Map<String, int>`, `+withSeconds(seconds : int) : GameOutcome`

#### `IGameFactory<TCell, TMove, TState>` — interface

domain · `hexablock_engine` · `core/engine` · Abstract Factory (abstract factory) · Traces: C-06, C-19, C-20, C-21, NFR-01

Creates the family of one variant: board, rules (with their scoring policy), initial state (with its piece source), capabilities and progress model (assignment §3.3). One instance per game, configured through its constructor (level, seed, random source prototype, topology, radius).

- **Operations:** `+createBoard() : Board<TCell>`, `+createRules() : IGameRules<TCell, TMove, TState>`, `+createInitialState(board : Board<TCell>) : TState`, `+createCapabilities(engine : GameEngine<TCell, TMove, TState>) : CapabilitySet`, `+createProgressModel() : IProgressModel`

#### `GameAssembler` — class

domain · `hexablock_engine` · `core/engine` · Abstract Factory (client) · Traces: C-20, C-22, FR-16

Puts a game together from a factory: creates board, rules and state (or takes a resumed state), builds the engine, then asks the factory for the capabilities that observe it and for the progress model, and answers the three as an AssembledGame. Its operations are generic (operation templates in TCell, TMove and TState). Never names a variant.

- **Operations:** `+GameAssembler()`, `+newGame<TCell, TMove, TState>(factory : IGameFactory<TCell, TMove, TState>) : AssembledGame<TCell, TMove, TState>`, `+resumeGame<TCell, TMove, TState>(factory : IGameFactory<TCell, TMove, TState>, state : TState) : AssembledGame<TCell, TMove, TState>`
- **Relations:** association `IGameFactory` (uses); association `GameEngine` (creates)

**Folder `core/rules`**

#### `IMergeable<T>` — interface

domain · `hexablock_engine` · `core/rules` · Traces: C-19f, FR-62, MERGE-2, ADR-0010

A cell content that can merge with another. T is the content type itself (NumberTile implements IMergeable<NumberTile>); the bound that enforces it sits on the consumer, SlideMergeRule.

- **Operations:** `+canMergeWith(other : T) : bool`, `+mergedWith(other : T) : T`

#### `SlideMergeRule<TCell extends IMergeable<TCell>>` — class

domain · `hexablock_engine` · `core/rules` · Traces: C-19f, NFR-04, FR-61, FR-62, FR-64, MERGE-2, MERGE-1

The merge-on-collision rule of §1.5, reusable by any variant whose cells merge. compact moves every content to the edge in one of the board's directions without merging. mergeCollisions merges each pair of equal contents that touch along that direction, once per content and nearest to the edge first (MERGE-2), and compacts again; it answers the board and each merged content keyed by the cell where it now lies. changes says whether a swipe would move or merge anything; canSlide whether any direction would.

- **Operations:** `+SlideMergeRule()`, `+compact(board : Board<TCell>, towards : int) : Board<TCell>`, `+mergeCollisions(board : Board<TCell>, towards : int) : MergedBoard<TCell>`, `+slide(board : Board<TCell>, towards : int) : MergedBoard<TCell>`, `+changes(board : Board<TCell>, towards : int) : bool`, `+canSlide(board : Board<TCell>) : bool`
- **Relations:** association `Board` (uses); association `IMergeable` (uses); realization `ISlideMergeRule`

#### `ISlideMergeRule<TCell extends IMergeable<TCell>>` — interface

domain · `hexablock_engine` · `core/rules` · Strategy (strategy) · Traces: NFR-01, NFR-04

What the rules of a variant use to resolve a move; another rule is one new class.

- **Operations:** `+slide(board : Board<TCell>, towards : int) : MergedBoard<TCell>`, `+changes(board : Board<TCell>, towards : int) : bool`, `+canSlide(board : Board<TCell>) : bool`

#### `LineClearRule<TCell>` — class

domain · `hexablock_engine` · `core/rules` · Traces: NFR-04, FR-33, LINES-1, LINES-2

Finds the full rows of a board along every axis of its topology and empties them in one step; a cell on two full rows is cleared once. TCell has no bound: the rule only asks whether a cell is empty.

- **Operations:** `+LineClearRule()`, `+clearFullRows(board : Board<TCell>) : ClearedRows<TCell>`, `+rowsFilledBy(board : Board<TCell>, placed : Set<Coordinate>) : List<List<Coordinate>>`
- **Relations:** association `Board` (uses); realization `ILineClearRule`

#### `ILineClearRule<TCell>` — interface

domain · `hexablock_engine` · `core/rules` · Strategy (strategy) · Traces: NFR-01, NFR-04

What the rules of a variant use to resolve a move; another rule is one new class.

- **Operations:** `+clearFullRows(board : Board<TCell>) : ClearedRows<TCell>`, `+rowsFilledBy(board : Board<TCell>, placed : Set<Coordinate>) : List<List<Coordinate>>`

**Folder `core/phases`**

#### `GamePhase` — abstract

domain · `hexablock_engine` · `core/phases` · State (state) · Traces: C-19c, C-06, FIT-5, FIT-6

The phase of a game (State pattern). Each phase says whether it accepts moves and which phase follows a pause, a resume or an end.

- **Operations:** `abstract +kind() : PhaseKind`, `abstract +acceptsMoves() : bool`, `abstract +isOver() : bool`, `abstract +paused() : GamePhase`, `abstract +resumed() : GamePhase`, `abstract +ended(end : GameEnd) : GamePhase`

#### `PlayingPhase` — class

domain · `hexablock_engine` · `core/phases` · State (concrete state) · Traces: C-19c, FR-03

Accepts moves. paused → Paused; ended(won) → Won; ended(lost) → Lost; ended(ongoing) → itself.

- **Operations:** `+PlayingPhase()`, `+kind() : PhaseKind`, `+acceptsMoves() : bool`, `+isOver() : bool`, `+paused() : GamePhase`, `+resumed() : GamePhase`, `+ended(end : GameEnd) : GamePhase`
- **Relations:** generalization `GamePhase`

#### `PausedPhase` — class

domain · `hexablock_engine` · `core/phases` · State (concrete state) · Traces: FIT-5, FIT-6

Accepts no moves; only resumed (→ Playing). Fit's timer stops, and GameSession hides the board while the game has a timer (FIT-6).

- **Operations:** `+PausedPhase()`, `+kind() : PhaseKind`, `+acceptsMoves() : bool`, `+isOver() : bool`, `+paused() : GamePhase`, `+resumed() : GamePhase`, `+ended(end : GameEnd) : GamePhase`
- **Relations:** generalization `GamePhase`

#### `WonPhase` — class

domain · `hexablock_engine` · `core/phases` · State (concrete state) · Traces: FR-06, FR-43, FR-54

Terminal: the player won (Fit, Sort). Accepts nothing.

- **Operations:** `+WonPhase()`, `+kind() : PhaseKind`, `+acceptsMoves() : bool`, `+isOver() : bool`, `+paused() : GamePhase`, `+resumed() : GamePhase`, `+ended(end : GameEnd) : GamePhase`
- **Relations:** generalization `GamePhase`

#### `LostPhase` — class

domain · `hexablock_engine` · `core/phases` · State (concrete state) · Traces: FR-07, FR-35, FR-54, MERGE-1

Terminal: the game is over without a win (Sort defeat; the end of the endless games Lines and Merge, whose result is the score).

- **Operations:** `+LostPhase()`, `+kind() : PhaseKind`, `+acceptsMoves() : bool`, `+isOver() : bool`, `+paused() : GamePhase`, `+resumed() : GamePhase`, `+ended(end : GameEnd) : GamePhase`
- **Relations:** generalization `GamePhase`

#### `PhaseKind` — enum

domain · `hexablock_engine` · `core/phases` · Traces: C-19c

The name of a phase, for events, views and tests.

- **Literals:** `playing`, `paused`, `won`, `lost`

**Folder `core/events`**

#### `GameEvent` — abstract, event

domain · `hexablock_engine` · `core/events` · Traces: C-06, C-19c, FR-09

A variant event, sent to the listeners inside the StateChange of a move (the message of the Observer, not a participant). Immutable. Each subclass answers kind, a kebab-case key ("lines-cleared") that the sound map and the presenters use, and passes the cells it affects, in order, to this constructor, and how many units it moved or removed when that matters to whoever shows it (a screen that animates one tile at a time). Nobody checks the class of an event. What the engine itself reports (a move applied or rejected, a pause, the end) travels as the cause and the phase of the StateChange, not as events.

- **Attributes:** `-cells: List<Coordinate>`, `-amount: int`
- **Operations:** `#GameEvent(cells : List<Coordinate>, amount : int)`, `+cells() : List<Coordinate>`, `+amount() : int`, `abstract +kind() : String`
- **Relations:** aggregation `Coordinate` [*] cells

#### `IStateListener<TState>` — interface (output port)

domain · `hexablock_engine` · `core/events` · Observer (observer) · Traces: C-06, FR-45, FR-66

Receives each change of a game: the state before and after, its cause, its events, the phase and, for a rejected move, the reason. The only listener interface of the engine (undo history, stopwatch, game session). An output port too: GameSession implements it in layer 2.

- **Operations:** `+onStateChanged(change : StateChange<TState>) : void`

#### `StateChange<TState>` — event

domain · `hexablock_engine` · `core/events` · Traces: C-19c, FIT-5, FR-45, FR-41

One notification: the state before and after, why it changed, the variant events, the phase after, and the translation key of a rejected move. Listeners decide on cause and phase, never on the class of an event.

- **Invariant:** rejection is a non-empty translation key exactly when cause is moveRejected, and empty otherwise.
- **Attributes:** `-before: TState`, `-after: TState`, `-cause: ChangeCause`, `-events: List<GameEvent>`, `-phase: PhaseKind`, `-rejection: String`
- **Operations:** `+StateChange(before : TState, after : TState, cause : ChangeCause, events : List<GameEvent>, phase : PhaseKind, rejection : String) {exception InvalidValueError}`, `+before() : TState`, `+after() : TState`, `+cause() : ChangeCause`, `+events() : List<GameEvent>`, `+phase() : PhaseKind`, `+rejection() : String`
- **Relations:** aggregation `GameEvent` [*] events

#### `ChangeCause` — enum

domain · `hexablock_engine` · `core/events` · Traces: C-19c, FR-45, FR-66, FIT-5, FIT-6

Why the engine notified: a move applied or rejected, a restore (undo, redo), a pause or a resume. The history keeps a snapshot only on moveApplied; the stopwatch starts, pauses and resumes on it.

- **Literals:** `moveApplied`, `moveRejected`, `restored`, `paused`, `resumed`

**Folder `core/capabilities`**

#### `IUndoable` — interface

domain · `hexablock_engine` · `core/capabilities` · Traces: C-21, FR-45, FR-66, FR-37, FR-56

Optional capability: undo the last move.

- **Operations:** `+canUndo() : bool`, `+undo() : bool`

#### `IRedoable` — interface

domain · `hexablock_engine` · `core/capabilities` · Traces: C-21, FR-45

Optional capability: redo an undone move.

- **Operations:** `+canRedo() : bool`, `+redo() : bool`

#### `ITimed` — interface

domain · `hexablock_engine` · `core/capabilities` · Traces: C-21, FR-44, FIT-5

Optional capability: the game measures its time, in whole seconds.

- **Operations:** `+elapsedSeconds() : int`, `+isRunning() : bool`

#### `CapabilitySet` — class

domain · `hexablock_engine` · `core/capabilities` · Traces: C-21, C-20, C-22

The optional capabilities of one game (C-21: IUndoable, IRedoable and ITimed are separate interfaces). A capability the game lacks is absent, and the set answers for it: undo() and redo() answer false and do nothing, canUndo() and canRedo() answer false, elapsedSeconds() answers 0 when the game is not timed. So GameSession asks the set and never checks for an absent capability or the type of the variant (tell, don't ask). hidesBoardWhilePaused is the game rule FIT-6, decided by the factory of the variant (Fit sets it), so GameSession only copies it into the view.

- **Invariant:** redo is present only if undo is present; hidesBoardWhilePaused only with a timer.
- **Attributes:** `-undoable: IUndoable`, `-redoable: IRedoable`, `-timer: ITimed`, `-hidesBoardWhilePaused: bool`
- **Operations:** `+CapabilitySet(undoable : IUndoable, redoable : IRedoable, timer : ITimed, hidesBoardWhilePaused : bool) {exception InvalidValueError}`, `static +none() : CapabilitySet`, `+offersUndo() : bool`, `+offersRedo() : bool`, `+canUndo() : bool`, `+undo() : bool`, `+canRedo() : bool`, `+redo() : bool`, `+isTimed() : bool`, `+elapsedSeconds() : int`, `+isTimeRunning() : bool`, `+hidesBoardWhilePaused() : bool`, `+redoable() : IRedoable`, `+timer() : ITimed`
- **Relations:** association `IUndoable` undoable; association `IRedoable` redoable; association `ITimed` timer

**Folder `core/memento`**

#### `ISnapshotable<TSelf, TSnapshot>` — interface

domain · `hexablock_engine` · `core/memento` · Memento (originator) · Traces: C-19f, C-06, FIT-4, SCORE-2, MERGE-4

A state that exports what undo must bring back and rebuilds itself from it. TSelf is the state type itself, so restoredFrom returns FitState or MergeState without a cast; the bound that enforces it sits on the consumer, SnapshotHistory. What the snapshot leaves out (Fit's move count) is kept from the current state.

- **Operations:** `+toSnapshot() : TSnapshot`, `+restoredFrom(snapshot : TSnapshot) : TSelf`

#### `SnapshotHistory<TState extends ISnapshotable<TState, TSnapshot>, TSnapshot>` — class

domain · `hexablock_engine` · `core/memento` · Memento (caretaker), Observer (concrete observer) · Traces: FR-45, FR-66, FIT-4, SCORE-2, MERGE-4, C-21, FR-16

Caretaker. Listens to the engine and refreshes latest on every change, restores included. When the cause is moveApplied it also keeps before.toSnapshot(), dropping the oldest beyond limit (Fit: unlimited; Merge: 1). undo restores latest.restoredFrom(the last snapshot) into the engine and answers whether the engine took it. Never reads a snapshot. The engine takes a restore only while the game accepts moves; when it does not (a paused or finished game), undo keeps the snapshot and answers false.

- **Invariant:** limit >= 1 when given (without it the history is unlimited).
- **Attributes:** `-target: IRestorable<TState>`, `-limit: int`, `-past: List<TSnapshot>`, `-latest: TState`
- **Operations:** `+SnapshotHistory(target : IRestorable<TState>, initial : TState, limit : int) {exception InvalidValueError}`, `+canUndo() : bool`, `+onStateChanged(change : StateChange<TState>) : void`, `+undo() : bool`, `static +restored(target : IRestorable<TState>, initial : TState, past : List<TSnapshot>, limit : int) : SnapshotHistory<TState, TSnapshot> {exception InvalidValueError}`, `+past() : List<TSnapshot>`
- **Relations:** realization `IUndoable`; realization `IStateListener`; association `IRestorable` [1] target

#### `RedoableSnapshotHistory<TState extends ISnapshotable<TState, TSnapshot>, TSnapshot>` — class

domain · `hexablock_engine` · `core/memento` · Memento (caretaker) · Traces: FR-45, FIT-4, FR-16

A history that also redoes: undo pushes the snapshot of the state before the undo onto the future stack; redo restores it and answers whether the engine took it (false when nothing can be redone or the phase refuses restores, and then both stacks stay as they were); a change with cause moveApplied clears the future.

- **Attributes:** `-future: List<TSnapshot>`
- **Operations:** `+RedoableSnapshotHistory(target : IRestorable<TState>, initial : TState)`, `+canRedo() : bool`, `+undo() : bool`, `+redo() : bool`, `static +restored(target : IRestorable<TState>, initial : TState, past : List<TSnapshot>, future : List<TSnapshot>) : RedoableSnapshotHistory<TState, TSnapshot>`, `+future() : List<TSnapshot>`, `+onStateChanged(change : StateChange<TState>) : void`
- **Relations:** generalization `SnapshotHistory`; realization `IRedoable`

**Folder `core/random`**

#### `IRandomSource` — interface (output port)

domain · `hexablock_engine` · `core/random` · Traces: NFR-05, SORT-6, FR-63, FR-16, MERGE-4, C-14, ADR-0011

The domain's abstraction of an immutable pseudo-random generator (DIP, assignment §3.2): each draw returns the value and the next source, so a state that holds a source can be saved and replayed. state is a 32-bit integer, because the level format fixes the algorithm (domain-model §9, MD-10). seeded and atState answer a source of the same algorithm from a seed or a saved state, so the factories and codecs get sources from the one instance the composition root injects without naming the algorithm. Output port: the implementation lives in hexablock_adapters (ADR-0011).

- **Operations:** `+state() : int`, `+next() : Draw<int>`, `+nextBelow(bound : int) : Draw<int>`, `+seeded(seed : int) : IRandomSource`, `+atState(state : int) : IRandomSource`

**Folder `core/pieces`**

#### `IPieceSource<TPiece>` — interface

domain · `hexablock_engine` · `core/pieces` · Traces: C-19d, NFR-04, FR-31, FR-40, FR-51, FR-63, FR-16

Where pieces come from (assignment §3.1, §1.5 "piece source"): a seeded random source (Lines tray, Sort tray, Merge spawns) or a fixed list per level (Fit). Immutable. next() may be called only while isExhausted() is false; a seeded source is never exhausted. cursor is the position of the source (the generator state, or the index in a fixed list) and restoredAt rebuilds the source at a saved position, so states hold IPieceSource<TPiece>, the abstraction, and codecs and snapshots save it without a cast (MD-07).

- **Operations:** `+cursor() : int`, `+isExhausted() : bool`, `+next() : PieceDraw<TPiece>`, `+restoredAt(cursor : int) : IPieceSource<TPiece>`

#### `IPieceRecipe<TPiece>` — interface

domain · `hexablock_engine` · `core/pieces` · Strategy (strategy) · Traces: C-06, NFR-04, SORT-6

How a variant turns random numbers into one piece (a catalog entry, a stack, a spawned tile).

- **Operations:** `+draw(random : IRandomSource) : Draw<TPiece>`

#### `SeededPieceSource<TPiece>` — class

domain · `hexablock_engine` · `core/pieces` · Strategy (context) · Traces: NFR-05, SORT-6, FR-31, FR-63, FR-16

A piece source driven by a random source and a recipe. Same seed and recipe give the same pieces; it is never exhausted. cursor is the generator state; restoredAt asks the random source for a copy at that state.

- **Attributes:** `-random: IRandomSource`, `-recipe: IPieceRecipe<TPiece>`
- **Operations:** `+SeededPieceSource(random : IRandomSource, recipe : IPieceRecipe<TPiece>)`, `+cursor() : int`, `+isExhausted() : bool`, `+next() : PieceDraw<TPiece>`, `+restoredAt(cursor : int) : IPieceSource<TPiece>`
- **Relations:** realization `IPieceSource`; association `IRandomSource` [1] random; association `IPieceRecipe` [1] recipe

#### `FixedPieceSource<TPiece>` — class

domain · `hexablock_engine` · `core/pieces` · Traces: FR-40, C-19d

A piece source over a fixed list, delivered in order; cursor is the index of the next piece and isExhausted tells when none is left. A Fit level creates one over its pieces (FitLevel.pieceSource(); §1.5: pieces defined by the level), and FitState.start takes them all. restoredAt refuses a cursor outside 0 .. number of pieces (check piece-cursor).

- **Invariant:** at least one piece; 0 <= position <= number of pieces.
- **Attributes:** `-pieces: List<TPiece>`, `-position: int`
- **Operations:** `+FixedPieceSource(pieces : List<TPiece>) {exception InvalidValueError}`, `+cursor() : int`, `+isExhausted() : bool`, `+next() : PieceDraw<TPiece>`, `+restoredAt(cursor : int) : IPieceSource<TPiece> {exception InvalidValueError}`
- **Relations:** realization `IPieceSource`

#### `Tray<TPiece>` — class

domain · `hexablock_engine` · `core/pieces` · Traces: FR-31, LINES-6, SORT-6, NFR-04, C-19d

The slots of pieces a variant offers at once; a slot may be empty (the Dart list holds null there). Generic over the piece, without a bound: it only stores and hands out pieces, as Board stores contents. Hexa Lines offers Tray<LinesPiece> and Hexa Sort Tray<ColorStack>, three slots each; each state chooses the capacity (empty(capacity)). A taken slot stays empty until the tray is empty; pieceAt answers only where hasPieceAt. refilled draws one piece per slot, slot 0 first, and returns the source after them, so the same source gives the same trays (NFR-05). refilledWithOneThat draws the whole tray again while none of its pieces meets the check it is given (LINES-6): it knows the question, not the board or the rules that ask it. The caller makes sure some piece can meet it.

- **Invariant:** at least one slot; each holds a piece or nothing.
- **Attributes:** `-slots: List<TPiece>`
- **Operations:** `+Tray(slots : List<TPiece>) {exception InvalidValueError}`, `static +empty(capacity : int) : Tray<TPiece> {exception InvalidValueError}`, `+capacity() : int`, `+hasPieceAt(slot : int) : bool`, `+pieceAt(slot : int) : TPiece`, `+offered() : Map<int, TPiece>`, `+taken(slot : int) : Tray<TPiece>`, `+isEmpty() : bool`, `+refilled(source : IPieceSource<TPiece>) : TrayRefill<TPiece>`, `+refilledWithOneThat(fits : bool Function(TPiece), source : IPieceSource<TPiece>) : TrayRefill<TPiece>`

**Folder `core/time`**

#### `IClock` — interface (output port)

domain · `hexablock_engine` · `core/time` · Traces: NFR-05, FIT-5, C-05

Output port declared in the domain: the current time in UTC. SystemClock implements it; tests use a fake.

- **Operations:** `+now() : DateTime`

#### `GameStopwatch<TState>` — class

domain · `hexablock_engine` · `core/time` · Observer (concrete observer) · Traces: FR-44, FIT-5, FIT-6, NFR-05, FR-16

Fit's timer. Reads only the cause and the phase of each change: starts on the first moveApplied, pauses on paused, resumes on resumed, stops when the phase is over; reports whole seconds, truncated. Generic only because IStateListener is; it never reads the state. elapsed keeps the whole time, which a saved game stores, so only the final total is truncated (FIT-5, FR-16).

- **Attributes:** `-clock: IClock`, `-startedAt: DateTime`, `-accumulated: Duration`, `-stopped: bool`, `-started: bool`
- **Operations:** `+GameStopwatch(clock : IClock)`, `+elapsed() : Duration`, `+elapsedSeconds() : int`, `+isRunning() : bool`, `+onStateChanged(change : StateChange<TState>) : void`, `static +resumed(clock : IClock, elapsed : Duration, started : bool) : GameStopwatch<TState> {exception InvalidValueError}`
- **Relations:** realization `ITimed`; realization `IStateListener`; association `IClock` [1] clock

**Folder `core/progress`**

#### `IScoringPolicy<TState>` — interface

domain · `hexablock_engine` · `core/progress` · Strategy (strategy) · Traces: C-06, C-19e, FR-05, LINES-3, SCORE-1, SCORE-2

The points one move earns (C-19e), read from the state after the move: each state keeps what its last move did (cells placed and lines cleared, tiles removed, tiles merged). The rules call it. Fit has none (it has no points). A different scoring policy is one new class and one changed line in the variant's factory (NFR-01).

- **Operations:** `+pointsFor(after : TState) : int`

#### `IProgressModel` — interface

domain · `hexablock_engine` · `core/progress` · Strategy (strategy) · Traces: C-19e, C-06, FR-08, FR-36, FR-67, RANK-1

How a game turns its outcome into a result and compares two results (high score or levels with stars, C-19e). earnsResult says whether the outcome earns one: a lost level does not (SORT-7 gives stars only to a won level, so a lost level is neither saved nor unlocks the next, LEVEL-1); an endless game always does. resultOf is called only when earnsResult is true. isBetter is the RANK-1 order of the variant, used to keep the best result on the device and to reconcile the server's answer (ADR-0009 §2). The variant's factory creates it with what the level demands.

- **Operations:** `+earnsResult(outcome : GameOutcome) : bool`, `+resultOf(outcome : GameOutcome, at : DateTime) : GameResult`, `+isBetter(candidate : GameResult, best : GameResult) : bool`

#### `HighScoreProgress` — class

domain · `hexablock_engine` · `core/progress` · Strategy (concrete strategy) · Traces: FR-36, FR-67, RANK-1, C-19e

Progress of the endless games (Lines, Merge): every outcome earns a result, whose statistic is the "score"; a result is better when its score is higher (RANK-1: the earlier date keeps a tie).

- **Operations:** `+HighScoreProgress()`, `+earnsResult(outcome : GameOutcome) : bool`, `+resultOf(outcome : GameOutcome, at : DateTime) : GameResult {exception InvalidValueError}`, `+isBetter(candidate : GameResult, best : GameResult) : bool`
- **Relations:** realization `IProgressModel`

**Folder `core/levels`**

#### `LevelHeader` — class

domain · `hexablock_engine` · `core/levels` · Traces: FR-04, FR-14, FR-23, LEVEL-1, LEVEL-2

What every level shares, whatever its game.

- **Invariant:** gameId matches ^[a-z][a-z0-9-]{1,31}$; id is "<gameId>-NNN" with NNN = number on three digits (check L1); number >= 1; version >= 1; 1 <= difficulty <= 5.
- **Attributes:** `-id: String`, `-gameId: String`, `-number: int`, `-version: int`, `-difficulty: int`
- **Operations:** `+LevelHeader(id : String, gameId : String, number : int, version : int, difficulty : int) {exception InvalidValueError}`, `+id() : String`, `+gameId() : String`, `+number() : int`, `+version() : int`, `+difficulty() : int`, `+isNewerThan(other : LevelHeader) : bool`

#### `LevelCatalog` — class

domain · `hexablock_engine` · `core/levels` · Traces: FR-02, FR-14, LEVEL-1

The levels of one game in number order. mergedWith joins the bundled and the downloaded catalogs, and the higher version of a level wins (LEVEL-1, FR-14): the only place of that rule (MD-12). isUnlocked: the first level, and every level after a completed one (LEVEL-1). headerOf answers only for a level it contains, and nextAfter only where hasNextAfter.

- **Invariant:** one header per level id; every header of gameId.
- **Attributes:** `-gameId: String`, `-headers: List<LevelHeader>`
- **Operations:** `+LevelCatalog(gameId : String, headers : List<LevelHeader>) {exception InvalidValueError}`, `+mergedWith(other : LevelCatalog) : LevelCatalog`, `+inOrder() : List<LevelHeader>`, `+contains(levelId : String) : bool`, `+headerOf(levelId : String) : LevelHeader`, `+isUnlocked(levelId : String, completed : Set<String>) : bool`, `+hasNextAfter(levelId : String) : bool`, `+nextAfter(levelId : String) : LevelHeader`
- **Relations:** aggregation `LevelHeader` [*] headers

**Folder `variants/hexa_sort`**

#### `ICascadeRule` — interface

domain · `hexablock_engine` · `variants/hexa_sort` · Strategy (strategy) · Traces: NFR-01, NFR-04

What the rules of a variant use to resolve a move; another rule is one new class.

- **Operations:** `+resolveFrom(board : Board<ColorStack>, placedAt : Coordinate) : Cascade`

### Hexa Lines (domain)

**Folder `variants/hexa_lines`**

#### `HexaLinesEngine` — class

domain · `hexablock_engine` · `variants/hexa_lines` · Traces: C-19, C-19a, C-11a

Dart typedef: the generic engine bound to this variant (UML «bind» with TCell → TileColor, TMove → LinesMove, TState → LinesState). Adds no code; its constructor is GameEngine's.

- **Operations:** `+HexaLinesEngine(rules : IGameRules<TileColor, LinesMove, LinesState>, initial : LinesState)`
- **Relations:** bind `GameEngine<TileColor, LinesMove, LinesState>`

#### `HexaLinesFactory` — class

domain · `hexablock_engine` · `variants/hexa_lines` · Abstract Factory (concrete factory), Builder (director) · Traces: FR-30, FR-31, FR-37, NFR-01, NFR-05, C-20

Creates the whole Hexa Lines family (§3.3): a regular board of the configured radius (4, FR-30) through BoardBuilder, the rules with their scoring policy (createScoringPolicy: LinesScoringPolicy) and LineClearRule, the initial state with its piece source (createPieceSource: a SeededPieceSource with the seed and the catalog recipe), no capabilities (no undo, FR-37) and the high-score progress model.

- **Attributes:** `-catalog: List<LinesPiece>`, `-seed: int`, `-random: IRandomSource`, `-topology: ITopology`, `-radius: int`, `-scoring: IScoringPolicy<LinesState>`, `-clearRule: ILineClearRule<TileColor>`
- **Operations:** `+HexaLinesFactory(catalog : List<LinesPiece>, seed : int, random : IRandomSource, topology : ITopology, radius : int, scoring : IScoringPolicy<LinesState>, clearRule : ILineClearRule<TileColor>)`, `+createBoard() : Board<TileColor>`, `+createRules() : IGameRules<TileColor, LinesMove, LinesState>`, `+createInitialState(board : Board<TileColor>) : LinesState`, `+createCapabilities(engine : GameEngine<TileColor, LinesMove, LinesState>) : CapabilitySet`, `+createProgressModel() : IProgressModel`, `-createPieceSource() : IPieceSource<LinesPiece>`
- **Relations:** realization `IGameFactory<TileColor, LinesMove, LinesState>`; aggregation `LinesPiece` [*] catalog; association `IRandomSource` [1] random; association `ITopology` [1] topology; association `HexaLinesRules` (creates); association `LinesState` (creates); association `CatalogRecipe` (creates); association `SeededPieceSource` (creates); association `HighScoreProgress` (creates); association `BoardBuilder` (directs); association `IScoringPolicy` [1] scoring; association `ILineClearRule` [1] clearRule

#### `LinesState` — class

domain · `hexablock_engine` · `variants/hexa_lines` · Traces: FR-31, FR-32, FR-34, FR-35, FR-36, FR-16, LINES-3, LINES-6

The whole state of a Hexa Lines game. start draws the first tray of three slots from the source; the constructor refuses a tray of another capacity (FR-31). withTrayRefilled asks the tray for at least one piece that fits on the board while the catalog has one, and draws once otherwise, so the game can end (LINES-6, FR-35). Immutable; each transition returns a new state and keeps its own consistency (the placed cells are free; the slot held a piece). offered() gives the pieces of the tray by slot, so no reader reaches into the tray. cellsPlacedLastMove and linesClearedLastMove are what the last move did, for the scoring policy. Saved whole for FR-16 (the unnamed constructor is the codec's); sourceCursor is the generator state. It shares its Tray with the states that follow (aggregation, not composition: the tray outlives one state).

- **Invariant:** score >= 0; streak >= 0; 0 <= cellsPlacedLastMove <= 5; linesClearedLastMove >= 0.
- **Attributes:** `-board: Board<TileColor>`, `-tray: Tray<LinesPiece>`, `-score: int`, `-streak: int`, `-source: IPieceSource<LinesPiece>`, `-cellsPlacedLastMove: int`, `-linesClearedLastMove: int`
- **Operations:** `static +start(board : Board<TileColor>, source : IPieceSource<LinesPiece>, catalog : List<LinesPiece>) : LinesState`, `+LinesState(board : Board<TileColor>, tray : Tray<LinesPiece>, score : int, streak : int, source : IPieceSource<LinesPiece>, cellsPlacedLastMove : int, linesClearedLastMove : int) {exception InvalidValueError}`, `+board() : Board<TileColor>`, `+offered() : Map<int, LinesPiece>`, `+trayCapacity() : int`, `+score() : int`, `+streak() : int`, `+cellsPlacedLastMove() : int`, `+linesClearedLastMove() : int`, `+sourceCursor() : int`, `+canPlace(slot : int, at : Coordinate) : bool`, `+anyPieceFits() : bool`, `+withPiecePlaced(slot : int, at : Coordinate) : LinesState`, `+withLinesCleared(lines : List<List<Coordinate>>, cleared : Set<Coordinate>) : LinesState`, `+withPointsAdded(points : int) : LinesState`, `+withTrayRefilled(catalog : List<LinesPiece>) : LinesState`
- **Relations:** association `Board` [1] board; aggregation `Tray` [1] tray; association `IPieceSource` [1] source

#### `LinesPiece` — class

domain · `hexablock_engine` · `variants/hexa_lines` · Traces: FR-31, LINES-4, LINES-5, LINES-7

A poly-hex of 1 to 5 cells with its color. It never rotates. cells() is its outline for the presenter; size() is what a placement counts (LINES-3).

- **Invariant:** shape has 1 to 5 cells.
- **Attributes:** `-shape: Shape`, `-color: TileColor`
- **Operations:** `+LinesPiece(shape : Shape, color : TileColor) {exception InvalidValueError}`, `+color() : TileColor`, `+cells() : Set<Coordinate>`, `+size() : int`, `+cellsAt(anchor : Coordinate) : Set<Coordinate>`
- **Relations:** association `Shape` [1] shape

#### `CatalogRecipe` — class

domain · `hexablock_engine` · `variants/hexa_lines` · Strategy (concrete strategy) · Traces: FR-31, LINES-5, LINES-6, NFR-05

Draws one catalog entry uniformly, without looking at the board; the tray repeats the draw (LINES-6). The catalog is configuration (LINES-5): a new shape is a new entry, not a new class.

- **Invariant:** the catalog has at least one piece.
- **Attributes:** `-catalog: List<LinesPiece>`
- **Operations:** `+CatalogRecipe(catalog : List<LinesPiece>) {exception InvalidValueError}`, `+draw(random : IRandomSource) : Draw<LinesPiece>`
- **Relations:** realization `IPieceRecipe<LinesPiece>`; aggregation `LinesPiece` [*] catalog

#### `HexaLinesRules` — class

domain · `hexablock_engine` · `variants/hexa_lines` · Strategy (concrete strategy), Strategy (context) · Traces: FR-32, FR-33, FR-35, LINES-1, LINES-2, LINES-6, C-19c

Orchestrates; the state holds the logic. validate: state.canPlace(slot, at), else the key "hexa-lines-does-not-fit". apply: state.withPiecePlaced. resolve: LineClearRule finds and empties the full rows, state.withLinesCleared keeps them and extends or breaks the streak, the scoring policy gives the points from the state after the move, state.withPointsAdded adds them, state.withTrayRefilled(catalog) refills an empty tray with at least one piece that fits while the catalog has one (LINES-6); LinesCleared is the event. evaluate: lost when not state.anyPieceFits(). Strategy context of IScoringPolicy. outcomeOf: the end and the statistics "score".

- **Attributes:** `-scoring: IScoringPolicy<LinesState>`, `-clearRule: ILineClearRule<TileColor>`, `-catalog: List<LinesPiece>`
- **Operations:** `+HexaLinesRules(scoring : IScoringPolicy<LinesState>, clearRule : ILineClearRule<TileColor>, catalog : List<LinesPiece>)`, `+boardOf(state : LinesState) : Board<TileColor>`, `+validate(state : LinesState, move : LinesMove) : Validation`, `+apply(state : LinesState, move : LinesMove) : LinesState`, `+resolve(state : LinesState) : Resolution<LinesState>`, `+evaluate(state : LinesState) : GameEnd`, `+outcomeOf(state : LinesState) : GameOutcome`
- **Relations:** realization `IGameRules<TileColor, LinesMove, LinesState>`; association `IScoringPolicy` [1] scoring; aggregation `LinesPiece` [*] catalog; association `LinesCleared` (creates); association `ILineClearRule` [1] clearRule

#### `LinesScoringPolicy` — class

domain · `hexablock_engine` · `variants/hexa_lines` · Strategy (concrete strategy) · Traces: FR-34, LINES-3, FR-05

Points of one move: cells placed + 10 × L × L × streak, where L is the lines the move cleared (after.cellsPlacedLastMove(), after.linesClearedLastMove(), after.streak()).

- **Operations:** `+LinesScoringPolicy()`, `+pointsFor(after : LinesState) : int`
- **Relations:** realization `IScoringPolicy<LinesState>`

#### `LinesCleared` — event

domain · `hexablock_engine` · `variants/hexa_lines` · Traces: FR-33, FR-09, C-06

One or more lines were cleared (kind "lines-cleared"); the cells are the cleared cells, line by line. The LineCleared event of assignment §3.3.

- **Attributes:** `{static} -kindName: String`
- **Operations:** `+LinesCleared(lines : List<List<Coordinate>>)`, `+kind() : String`, `static +kindName() : String`
- **Relations:** generalization `GameEvent`

### Hexa Fit (domain)

**Folder `variants/hexa_fit`**

#### `HexaFitEngine` — class

domain · `hexablock_engine` · `variants/hexa_fit` · Traces: C-19, C-19a, C-11a

Dart typedef: the generic engine bound to this variant (UML «bind» with TCell → int, TMove → FitMove, TState → FitState). Adds no code; its constructor is GameEngine's.

- **Operations:** `+HexaFitEngine(rules : IGameRules<int, FitMove, FitState>, initial : FitState)`
- **Relations:** bind `GameEngine<int, FitMove, FitState>`

#### `HexaFitFactory` — class

domain · `hexablock_engine` · `variants/hexa_fit` · Abstract Factory (concrete factory) · Traces: FR-40, FR-44, FR-45, FIT-5, C-21, FR-16

Creates the Hexa Fit family from one level: the level's empty figure as the board (level.emptyBoard(), in the topology the level declares); the rules; the state with every piece free, taken from the level's piece source (level.pieceSource(), a fixed list); the capabilities undo and redo (unlimited history), timer (stopwatch on the IClock port) and hidesBoardWhilePaused (FIT-6); and the progress model of the level (FitLevelProgress). TCell is int: the id of the piece that covers a cell (§1.5 "piece id"). Fit has no scoring policy (no points), so the family has none (ISP).

- **Attributes:** `-level: FitLevel`, `-clock: IClock`, `-resumed: bool`, `-initialElapsed: Duration`, `-initialPast: List<FitSnapshot>`, `-initialFuture: List<FitSnapshot>`
- **Operations:** `+HexaFitFactory(level : FitLevel, clock : IClock)`, `+createBoard() : Board<int>`, `+createRules() : IGameRules<int, FitMove, FitState>`, `+createInitialState(board : Board<int>) : FitState`, `+createCapabilities(engine : GameEngine<int, FitMove, FitState>) : CapabilitySet`, `+createProgressModel() : IProgressModel`, `static +resumed(level : FitLevel, clock : IClock, elapsed : Duration, past : List<FitSnapshot>, future : List<FitSnapshot>) : HexaFitFactory {exception InvalidValueError}`
- **Relations:** realization `IGameFactory<int, FitMove, FitState>`; association `FitLevel` [1] level; association `IClock` [1] clock; association `HexaFitRules` (creates); association `FitState` (creates); association `RedoableSnapshotHistory` (creates); association `GameStopwatch` (creates); association `FitLevelProgress` (creates)

#### `FitLevel` — class

domain · `hexablock_engine` · `variants/hexa_fit` · Builder (product), Builder (director) · Traces: FR-40, FR-46, FIT-1, FIT-3, FR-04, C-32

A Hexa Fit level, an entity: its identity is the id of its header, which stays the same across versions, and two levels compare by it. It protects its own rules: its library-private constructor checks F1, F3 and F4 and raises InvalidValueError with the code; FitLevelBuilder only assembles the raw parts (resolves the topology, builds the shapes, gives the ids) and translates a Shape refusal into F1 (the figure) or F2 (a piece). emptyBoard() builds the empty board in the shape of the figure, in its own topology; pieceSource() hands out its pieces as a fixed list; starsFor(moves, seconds) is FIT-3: 1 + (moves <= par moves) + (seconds <= par seconds). The par never leaves the level.

- **Invariant:** F1: the figure has no holes (FIT-1; Shape already refuses a disconnected one); F3: the figure's area equals the total area of the pieces (FR-40); at least one piece, with unique ids; F4: parMoves >= the number of pieces; parSeconds >= 1.
- **Attributes:** `-header: LevelHeader`, `-topology: ITopology`, `-figure: Shape`, `-pieces: List<FitPiece>`, `-parMoves: int`, `-parSeconds: int`
- **Operations:** `~FitLevel(header : LevelHeader, topology : ITopology, figure : Shape, pieces : List<FitPiece>, parMoves : int, parSeconds : int) {exception InvalidValueError}`, `+emptyBoard() : Board<int>`, `+pieceSource() : IPieceSource<FitPiece>`, `+parMoves() : int`, `+parSeconds() : int`, `+starsFor(moves : int, seconds : int) : int`, `+operator ==(other : Object) : bool`, `+hashCode() : int`
- **Relations:** association `LevelHeader` [1] header; association `ITopology` [1] topology; association `Shape` [1] figure; composition `FitPiece` [1..*] pieces; association `BoardBuilder` (directs); association `FixedPieceSource` (creates)

#### `FitPiece` — class

domain · `hexablock_engine` · `variants/hexa_fit` · Traces: FR-40, FIT-2

A piece of a level, an entity: it compares by its id, so two equal shapes are two pieces (FIT-2). It turns itself: rotated(steps) answers the same piece (same id) with its shape turned by the topology's steps (FIT-2, FIT-7). cells() is its outline in its current orientation, for the presenter; cellsAt(anchor) the cells it covers with its origin at anchor; size() its number of cells, which FitLevel adds up to check F3.

- **Invariant:** id >= 0 (check piece-id).
- **Attributes:** `-id: int`, `-shape: Shape`
- **Operations:** `+FitPiece(id : int, shape : Shape) {exception InvalidValueError}`, `+id() : int`, `+size() : int`, `+cells() : Set<Coordinate>`, `+rotated(steps : int) : FitPiece`, `+cellsAt(anchor : Coordinate) : Set<Coordinate>`, `+operator ==(other : Object) : bool`, `+hashCode() : int`
- **Relations:** association `Shape` [1] shape

#### `FitState` — class

domain · `hexablock_engine` · `variants/hexa_fit` · Memento (originator) · Traces: FR-41, FR-42, FR-43, FIT-4, FR-45, FIT-8, FR-16

The state of a Hexa Fit game: the board covered by piece ids, every piece in its current orientation (a FitPiece turns itself), the placements (piece id → origin cell) and the move count. start takes every piece from the source until it is exhausted (FR-40). Each transition returns a new state and adds its moves (1, or the rotation steps; FIT-4). It keeps its consistency through its transitions: a piece is either placed or free, the board holds exactly the cells of the placed pieces, and the moves only grow.

- **Attributes:** `-board: Board<int>`, `-pieces: List<FitPiece>`, `-placements: Map<int, Coordinate>`, `-moves: int`
- **Operations:** `static +start(board : Board<int>, source : IPieceSource<FitPiece>) : FitState`, `+board() : Board<int>`, `+moves() : int`, `+toSnapshot() : FitSnapshot`, `+restoredFrom(snapshot : FitSnapshot) : FitState`, `+isPlaced(piece : int) : bool`, `+freePieces() : List<FitPiece>`, `+isCovered() : bool`, `+canPlace(piece : int, at : Coordinate) : bool`, `+canRelocate(piece : int, at : Coordinate) : bool`, `+withPlaced(piece : int, at : Coordinate) : FitState {exception InvalidValueError}`, `+withRelocated(piece : int, at : Coordinate) : FitState`, `+withLifted(piece : int) : FitState {exception InvalidValueError}`, `+withRotated(piece : int, steps : int) : FitState {exception InvalidValueError}`, `static +restore(board : Board<int>, pieces : List<FitPiece>, placements : Map<int, Coordinate>, moves : int) : FitState {exception InvalidValueError}`, `+pieces() : List<FitPiece>`, `+placements() : Map<int, Coordinate>`
- **Relations:** realization `ISnapshotable<FitState, FitSnapshot>`; association `Board` [1] board; aggregation `FitPiece` [*] pieces; association `FitSnapshot` (creates)

#### `FitSnapshot` — memento

domain · `hexablock_engine` · `variants/hexa_fit` · Memento (memento) · Traces: FIT-4, FR-45

Memento of Hexa Fit: board, placements and the pieces in their orientation. No move count and no clock: undo and redo never change them (FIT-4). Only FitState reads it, through package queries (the wide interface of Memento); the history keeps it without reading it.

- **Attributes:** `-board: Board<int>`, `-placements: Map<int, Coordinate>`, `-pieces: List<FitPiece>`
- **Operations:** `+FitSnapshot(board : Board<int>, placements : Map<int, Coordinate>, pieces : List<FitPiece>)`, `~board() : Board<int>`, `~placements() : Map<int, Coordinate>`, `~pieces() : List<FitPiece>`
- **Relations:** association `Board` [1] board; aggregation `FitPiece` [*] pieces

#### `FitMove` — sealed

domain · `hexablock_engine` · `variants/hexa_fit` · Traces: FR-41, FR-42, FIT-4, FIT-8

A Hexa Fit move (Dart sealed class): place, relocate, remove or rotate one piece. Each kind validates itself against the state (place only where state.canPlace; relocate only a placed piece to another valid origin; remove only a placed piece; rotate only a free piece, FIT-7) and applies itself through the state's transition, so HexaFitRules delegates instead of switching over the kinds. It is not a Command: undo is the Memento of FR-45.

- **Attributes:** `-piece: int`
- **Operations:** `#FitMove(piece : int)`, `#piece() : int`, `abstract +validate(state : FitState) : Validation`, `abstract +applyTo(state : FitState) : FitState`

#### `PlaceFitPiece` — class

domain · `hexablock_engine` · `variants/hexa_fit` · Traces: FR-41, FIT-4

Place a free piece, in its current orientation, with its origin at a cell: valid when state.canPlace(piece, at); applies state.withPlaced(piece, at).

- **Attributes:** `-at: Coordinate`
- **Operations:** `+PlaceFitPiece(piece : int, at : Coordinate)`, `+validate(state : FitState) : Validation`, `+applyTo(state : FitState) : FitState`
- **Relations:** generalization `FitMove`

#### `RelocateFitPiece` — class

domain · `hexablock_engine` · `variants/hexa_fit` · Traces: FR-41, FIT-4, FIT-8

Move an already placed piece, in its current orientation, to another origin cell on the figure in one atomic move (FIT-8): valid when state.canRelocate(piece, at); applies state.withRelocated(piece, at).

- **Attributes:** `-at: Coordinate`
- **Operations:** `+RelocateFitPiece(piece : int, at : Coordinate)`, `+validate(state : FitState) : Validation`, `+applyTo(state : FitState) : FitState`
- **Relations:** generalization `FitMove`

#### `RemoveFitPiece` — class

domain · `hexablock_engine` · `variants/hexa_fit` · Traces: FR-41, FIT-4

Take a placed piece off the figure: valid when state.isPlaced(piece); applies state.withLifted(piece).

- **Operations:** `+RemoveFitPiece(piece : int)`, `+validate(state : FitState) : Validation`, `+applyTo(state : FitState) : FitState`
- **Relations:** generalization `FitMove`

#### `RotateFitPiece` — class

domain · `hexablock_engine` · `variants/hexa_fit` · Traces: FR-42, FIT-2, FIT-4

Turn a free piece by some rotation steps (each step counts one move): valid when the piece is free; applies state.withRotated(piece, steps).

- **Invariant:** steps >= 1.
- **Attributes:** `-steps: int`
- **Operations:** `+RotateFitPiece(piece : int, steps : int) {exception InvalidValueError}`, `+validate(state : FitState) : Validation`, `+applyTo(state : FitState) : FitState`
- **Relations:** generalization `FitMove`

#### `HexaFitRules` — class

domain · `hexablock_engine` · `variants/hexa_fit` · Strategy (concrete strategy) · Traces: FR-41, FR-42, FR-43, FIT-2, FIT-4, C-19c, FIT-7

Orchestrates; the moves and the state hold the logic. validate: move.validate(state). apply: move.applyTo(state). resolve: nothing to settle. evaluate: won when state.isCovered(); never lost (FR-43). outcomeOf: the end and the statistics "moves".

- **Operations:** `+HexaFitRules()`, `+boardOf(state : FitState) : Board<int>`, `+validate(state : FitState, move : FitMove) : Validation`, `+apply(state : FitState, move : FitMove) : FitState`, `+resolve(state : FitState) : Resolution<FitState>`, `+evaluate(state : FitState) : GameEnd`, `+outcomeOf(state : FitState) : GameOutcome`
- **Relations:** realization `IGameRules<int, FitMove, FitState>`

#### `FitLevelBuilder` — class

domain · `hexablock_engine` · `variants/hexa_fit` · Builder (builder) · Traces: ADR-0006, FIT-1, FR-04, FR-14

Builds a FitLevel from the raw parts of a level file and reports every refusal as InvalidValueError naming the check of the level format. It resolves the topology the level declares (board.topology), builds the figure and each piece's Shape in it (a disconnected figure is F1, a disconnected piece F2), gives each piece a unique id and calls FitLevel's library constructor, which checks the rules of the level itself (F1 holes, F3, F4). The common checks (L1, L2) come from LevelHeader and the topology. F5 (the optional solution) is checked by the API validator and by a test over the bundled levels.

- **Attributes:** `-topologies: TopologyRegistry`, `-topologyId: String`, `-header: LevelHeader`, `-figure: Set<Coordinate>`, `-pieceCells: List<Set<Coordinate>>`, `-parMoves: int`, `-parSeconds: int`
- **Operations:** `+FitLevelBuilder(topologies : TopologyRegistry)`, `+withHeader(header : LevelHeader) : FitLevelBuilder`, `+withTopology(id : String) : FitLevelBuilder`, `+withFigure(cells : Iterable<Coordinate>) : FitLevelBuilder`, `+withPiece(cells : Iterable<Coordinate>) : FitLevelBuilder`, `+withPar(moves : int, seconds : int) : FitLevelBuilder`, `+build() : FitLevel {exception InvalidValueError}`
- **Relations:** association `TopologyRegistry` [1] topologies; association `FitLevel` (creates); association `FitPiece` (creates); association `Shape` (creates)

#### `FitLevelProgress` — class

domain · `hexablock_engine` · `variants/hexa_fit` · Strategy (concrete strategy) · Traces: FIT-3, FR-44, RANK-1, C-19e

Hexa Fit progress for one level: a covered figure earns a result (a Fit level is never lost, FR-43) with "stars" from the level (level.starsFor(moves, seconds), FIT-3), "moves" and "seconds", so the par is not copied here; better by stars, then fewer moves, then fewer seconds (RANK-1). outranks is the RANK-1 order of the variant (more stars, then fewer moves, then fewer seconds, then the earlier date); it is static because it needs no level, so isBetter, the variant module and the sync all use this one order.

- **Attributes:** `-level: FitLevel`
- **Operations:** `+FitLevelProgress(level : FitLevel)`, `+earnsResult(outcome : GameOutcome) : bool`, `+resultOf(outcome : GameOutcome, at : DateTime) : GameResult {exception InvalidValueError}`, `+isBetter(candidate : GameResult, best : GameResult) : bool`, `static +outranks(candidate : GameResult, best : GameResult) : bool`
- **Relations:** realization `IProgressModel`; association `FitLevel` [1] level

### Hexa Sort (domain)

**Folder `variants/hexa_sort`**

#### `HexaSortEngine` — class

domain · `hexablock_engine` · `variants/hexa_sort` · Traces: C-19, C-19a, C-11a

Dart typedef: the generic engine bound to this variant (UML «bind» with TCell → ColorStack, TMove → SortMove, TState → SortState). Adds no code; its constructor is GameEngine's.

- **Operations:** `+HexaSortEngine(rules : IGameRules<ColorStack, SortMove, SortState>, initial : SortState)`
- **Relations:** bind `GameEngine<ColorStack, SortMove, SortState>`

#### `HexaSortFactory` — class

domain · `hexablock_engine` · `variants/hexa_sort` · Abstract Factory (concrete factory) · Traces: FR-50, FR-51, FR-56, SORT-6, NFR-05

Creates the Hexa Sort family from one level: the level's empty board (level.emptyBoard(), its radius in the topology it declares); the rules with the level, CascadeTransferRule and the scoring policy (SortScoringPolicy); the initial state with the level's tray (level.trayFrom(random), seeded with the level's own seed, SORT-6); no capabilities (no undo, FR-56); and the progress model of the level (SortLevelProgress).

- **Attributes:** `-level: SortLevel`, `-random: IRandomSource`, `-scoring: IScoringPolicy<SortState>`, `-cascade: ICascadeRule`
- **Operations:** `+HexaSortFactory(level : SortLevel, random : IRandomSource, scoring : IScoringPolicy<SortState>, cascade : ICascadeRule)`, `+createBoard() : Board<ColorStack>`, `+createRules() : IGameRules<ColorStack, SortMove, SortState>`, `+createInitialState(board : Board<ColorStack>) : SortState`, `+createCapabilities(engine : GameEngine<ColorStack, SortMove, SortState>) : CapabilitySet`, `+createProgressModel() : IProgressModel`
- **Relations:** realization `IGameFactory<ColorStack, SortMove, SortState>`; association `SortLevel` [1] level; association `IRandomSource` [1] random; association `HexaSortRules` (creates); association `SortState` (creates); association `SortLevelProgress` (creates); association `IScoringPolicy` [1] scoring; association `ICascadeRule` [1] cascade

#### `SortLevel` — class

domain · `hexablock_engine` · `variants/hexa_sort` · Builder (product), Builder (director) · Traces: FR-50, FR-54, FR-55, SORT-6, SORT-7, FR-04, C-32

A Hexa Sort level, an entity: its identity is the id of its header. It protects its own rules: its library-private constructor checks the board, the goal, the tray (S1) and the thresholds (S2) and raises InvalidValueError with the code. emptyBoard() builds the empty board of its radius in its topology; trayFrom(random) answers the tray every player gets (SORT-6): a SeededPieceSource seeded with the level's own seed (random.seeded(seed)) over a StackRecipe of its colors and sizes, so they never leave the level; isGoalMet(goals) is the win of FR-54; starsFor(moves) is SORT-7: 1 + one per threshold the moves are within. movesFor answers no limit (null in Dart) for one star.

- **Invariant:** radius >= 1; goal >= 1; 0 <= seed <= 2^32 - 1; at least 2 colors, none repeated; S1: 1 <= minStackSize <= maxStackSize <= 9; S2: firstThreshold > secondThreshold >= 1.
- **Attributes:** `-header: LevelHeader`, `-topology: ITopology`, `-radius: int`, `-goal: int`, `-seed: int`, `-colors: List<TileColor>`, `-minStackSize: int`, `-maxStackSize: int`, `-firstThreshold: int`, `-secondThreshold: int`
- **Operations:** `~SortLevel(header : LevelHeader, topology : ITopology, radius : int, goal : int, seed : int, colors : List<TileColor>, minStackSize : int, maxStackSize : int, firstThreshold : int, secondThreshold : int) {exception InvalidValueError}`, `+emptyBoard() : Board<ColorStack>`, `+trayFrom(random : IRandomSource) : IPieceSource<ColorStack>`, `+goal() : int`, `+movesFor(stars : int) : int`, `+isGoalMet(goals : int) : bool`, `+starsFor(moves : int) : int`, `+operator ==(other : Object) : bool`, `+hashCode() : int`
- **Relations:** association `LevelHeader` [1] header; association `ITopology` [1] topology; association `BoardBuilder` (directs); association `StackRecipe` (creates); association `SeededPieceSource` (creates)

#### `SortLevelBuilder` — class

domain · `hexablock_engine` · `variants/hexa_sort` · Builder (builder) · Traces: ADR-0006, FR-04, FR-14, SORT-6, SORT-7

Builds a SortLevel from the raw parts of a level file and reports every refusal as InvalidValueError naming the check of the level format: it resolves the topology the level declares (board.topology) and calls SortLevel's library constructor, which checks S1 and S2; the common checks (L1, L2) come from LevelHeader and the topology.

- **Attributes:** `-topologies: TopologyRegistry`, `-topologyId: String`, `-header: LevelHeader`, `-radius: int`, `-goal: int`, `-seed: int`, `-colors: List<TileColor>`, `-minStackSize: int`, `-maxStackSize: int`, `-firstThreshold: int`, `-secondThreshold: int`
- **Operations:** `+SortLevelBuilder(topologies : TopologyRegistry)`, `+withHeader(header : LevelHeader) : SortLevelBuilder`, `+withTopology(id : String) : SortLevelBuilder`, `+withBoard(radius : int) : SortLevelBuilder`, `+withGoal(goal : int) : SortLevelBuilder`, `+withTray(seed : int, colors : List<TileColor>, minStackSize : int, maxStackSize : int) : SortLevelBuilder`, `+withThresholds(first : int, second : int) : SortLevelBuilder`, `+build() : SortLevel {exception InvalidValueError}`
- **Relations:** association `TopologyRegistry` [1] topologies; association `SortLevel` (creates)

#### `ColorStack` — class

domain · `hexablock_engine` · `variants/hexa_sort` · Traces: FR-50, FR-52, SORT-1

A stack of colored tiles, bottom to top: the content of a Sort cell (§1.5 "stack of colors"). isSingleBlock says whether the whole stack is its top block, so taking that block empties the cell; withoutTopBlock is called only when it is not.

- **Invariant:** at least one tile.
- **Attributes:** `-tiles: List<TileColor>`
- **Operations:** `+ColorStack(tiles : List<TileColor>) {exception InvalidValueError}`, `+tiles() : List<TileColor>`, `+topBlock() : TopBlock`, `+isSingleBlock() : bool`, `+withBlockOnTop(block : TopBlock) : ColorStack`, `+withoutTopBlock() : ColorStack`
- **Relations:** association `TopBlock` (creates)

#### `TopBlock` — class

domain · `hexablock_engine` · `variants/hexa_sort` · Traces: SORT-1, SORT-4, FR-53

The contiguous run of same-color tiles at the top of a stack: the unit of transfer.

- **Invariant:** size >= 1.
- **Attributes:** `-color: TileColor`, `-size: int`
- **Operations:** `+TopBlock(color : TileColor, size : int) {exception InvalidValueError}`, `+color() : TileColor`, `+size() : int`, `+reachesRemoval() : bool`, `+joinedWith(other : TopBlock) : TopBlock`

#### `SortState` — class

domain · `hexablock_engine` · `variants/hexa_sort` · Traces: FR-51, FR-53, FR-54, SORT-5, SORT-6, SORT-7, SCORE-1, FR-16

The state of a Hexa Sort game: the board of stacks, the tray of three stacks and its source, goals, moves, score, and the blocks the last cascade removed (tilesRemovedLastMove, for the scoring policy). start fills the tray with the first three stacks. hasStackAt and canPlaceAt answer whether a slot still holds a stack and whether a cell is on the board and empty, so the rules ask instead of reading the board (tell, don't ask). withStackPlaced empties the slot; withTrayRefilled draws three new stacks once the three are used (SORT-6). offered() gives the stacks by slot; tray() is for the codec. Each transition returns a new state; goals, moves and score only grow. It shares its Tray with the states that follow (aggregation).

- **Attributes:** `-board: Board<ColorStack>`, `-tray: Tray<ColorStack>`, `-source: IPieceSource<ColorStack>`, `-goals: int`, `-moves: int`, `-score: int`, `-lastRemoved: List<TopBlock>`, `-lastPlaced: Coordinate`
- **Operations:** `static +start(board : Board<ColorStack>, source : IPieceSource<ColorStack>) : SortState`, `+board() : Board<ColorStack>`, `+offered() : Map<int, ColorStack>`, `+tray() : Tray<ColorStack>`, `+hasStackAt(slot : int) : bool`, `+goals() : int`, `+moves() : int`, `+score() : int`, `+tilesRemovedLastMove() : int`, `+canPlaceAt(at : Coordinate) : bool`, `+hasEmptyCell() : bool`, `+withStackPlaced(slot : int, at : Coordinate) : SortState {exception InvalidValueError}`, `+withTrayRefilled() : SortState`, `+withCascade(board : Board<ColorStack>, removed : List<TopBlock>) : SortState`, `+withPointsAdded(points : int) : SortState {exception InvalidValueError}`, `static +restore(board : Board<ColorStack>, tray : Tray<ColorStack>, source : IPieceSource<ColorStack>, goals : int, moves : int, score : int) : SortState {exception InvalidValueError}`, `+sourceCursor() : int`, `+lastPlaced() : Coordinate`
- **Relations:** association `Board` [1] board; aggregation `Tray` [1] tray; association `IPieceSource` [1] source; aggregation `TopBlock` [*] lastRemoved

#### `HexaSortRules` — class

domain · `hexablock_engine` · `variants/hexa_sort` · Strategy (concrete strategy), Strategy (context) · Traces: FR-51, FR-52, FR-53, FR-54, SORT-5, C-19c

Orchestrates; the level and the state hold the logic. validate: state.hasStackAt(slot), else "hexa-sort-slot-empty"; state.canPlaceAt(at), else "hexa-sort-cell-taken". apply: state.withStackPlaced(slot, at) puts the stack of that slot there and counts the move. resolve: CascadeTransferRule runs the cascade from the placed cell, state.withCascade applies it and counts the goals, the scoring policy gives the points, state.withPointsAdded adds them, state.withTrayRefilled refills an empty tray. evaluate: won when level.isGoalMet(state.goals()), else lost when not state.hasEmptyCell() (SORT-5). Strategy context of IScoringPolicy. outcomeOf: the end and the statistics "score" and "moves".

- **Attributes:** `-level: SortLevel`, `-cascade: ICascadeRule`, `-scoring: IScoringPolicy<SortState>`
- **Operations:** `+HexaSortRules(level : SortLevel, cascade : ICascadeRule, scoring : IScoringPolicy<SortState>)`, `+boardOf(state : SortState) : Board<ColorStack>`, `+validate(state : SortState, move : SortMove) : Validation`, `+apply(state : SortState, move : SortMove) : SortState`, `+resolve(state : SortState) : Resolution<SortState>`, `+evaluate(state : SortState) : GameEnd`, `+outcomeOf(state : SortState) : GameOutcome`
- **Relations:** realization `IGameRules<ColorStack, SortMove, SortState>`; association `IScoringPolicy` [1] scoring; association `SortLevel` [1] level; association `ICascadeRule` [1] cascade

#### `CascadeTransferRule` — class

domain · `hexablock_engine` · `variants/hexa_sort` · Traces: FR-52, FR-53, SORT-1, SORT-2, SORT-3, SORT-4

The resolution rule of Hexa Sort (§1.5, "cascade transfer"; SORT-1..4): top blocks of the same color move toward the stack with more of that color (tie: SORT-2), in the order of SORT-3 (the pair that touches the stack changed last, smallest neighbor first; a tie follows Board.inFixedOrder), until nothing moves; a block of 10 or more is removed (SORT-4). Answers the board, the removed blocks and the events in order.

- **Operations:** `+CascadeTransferRule()`, `+resolveFrom(board : Board<ColorStack>, placedAt : Coordinate) : Cascade`
- **Relations:** association `StackTransferred` (creates); association `BlockRemoved` (creates); realization `ICascadeRule`

#### `StackRecipe` — class

domain · `hexablock_engine` · `variants/hexa_sort` · Strategy (concrete strategy) · Traces: SORT-6, SORT-8, NFR-05

Draws one stack (SORT-8): a size uniform in [minSize, maxSize], then each tile's color uniform among the colors, bottom tile first, every draw from the level's seed. Its constructor is library-private: only SortLevel.trayFrom creates it, after the level checked its colors and sizes (S1), so the rule lives in one place.

- **Attributes:** `-colors: List<TileColor>`, `-minSize: int`, `-maxSize: int`
- **Operations:** `~StackRecipe(colors : List<TileColor>, minSize : int, maxSize : int)`, `+draw(random : IRandomSource) : Draw<ColorStack>`
- **Relations:** realization `IPieceRecipe<ColorStack>`; association `ColorStack` (creates)

#### `SortScoringPolicy` — class

domain · `hexablock_engine` · `variants/hexa_sort` · Strategy (concrete strategy) · Traces: SCORE-1, FR-05

10 points per tile removed in the move (after.tilesRemovedLastMove()).

- **Operations:** `+SortScoringPolicy()`, `+pointsFor(after : SortState) : int`
- **Relations:** realization `IScoringPolicy<SortState>`

#### `SortLevelProgress` — class

domain · `hexablock_engine` · `variants/hexa_sort` · Strategy (concrete strategy) · Traces: SORT-7, RANK-1, C-19e

Hexa Sort progress for one level: only a won level earns a result (SORT-7), with "stars" from the level (level.starsFor(moves)), "moves" and the informative "score"; the thresholds are not copied here; better by stars, then fewer moves (RANK-1). outranks is the RANK-1 order of the variant (more stars, then fewer moves, then the earlier date); it is static because it needs no level, so isBetter, the variant module and the sync all use this one order.

- **Attributes:** `-level: SortLevel`
- **Operations:** `+SortLevelProgress(level : SortLevel)`, `+earnsResult(outcome : GameOutcome) : bool`, `+resultOf(outcome : GameOutcome, at : DateTime) : GameResult {exception InvalidValueError}`, `+isBetter(candidate : GameResult, best : GameResult) : bool`, `static +outranks(candidate : GameResult, best : GameResult) : bool`
- **Relations:** realization `IProgressModel`; association `SortLevel` [1] level

#### `StackTransferred` — event

domain · `hexablock_engine` · `variants/hexa_sort` · Traces: FR-52, SORT-1

A top block moved from one stack to a neighbor (kind "stack-transferred"); the cells are [from, to]. The StackMerged event of assignment §3.3.

- **Attributes:** `{static} -kindName: String`
- **Operations:** `+StackTransferred(from : Coordinate, to : Coordinate, tiles : int)`, `+kind() : String`, `static +kindName() : String`
- **Relations:** generalization `GameEvent`

#### `BlockRemoved` — event

domain · `hexablock_engine` · `variants/hexa_sort` · Traces: FR-53, SORT-4

A block of 10 or more tiles left the board (kind "block-removed"); the cell is [at].

- **Operations:** `+BlockRemoved(at : Coordinate, tiles : int)`, `+kind() : String`
- **Relations:** generalization `GameEvent`

### Hexa Merge (domain)

**Folder `variants/hexa_merge`**

#### `HexaMergeEngine` — class

domain · `hexablock_engine` · `variants/hexa_merge` · Traces: C-19, C-19a, C-11a

Dart typedef: the generic engine bound to this variant (UML «bind» with TCell → NumberTile, TMove → MergeMove, TState → MergeState). Adds no code; its constructor is GameEngine's.

- **Operations:** `+HexaMergeEngine(rules : IGameRules<NumberTile, MergeMove, MergeState>, initial : MergeState)`
- **Relations:** bind `GameEngine<NumberTile, MergeMove, MergeState>`

#### `HexaMergeFactory` — class

domain · `hexablock_engine` · `variants/hexa_merge` · Abstract Factory (concrete factory), Builder (director) · Traces: FR-60, FR-63, FR-66, MERGE-3, NFR-01, NFR-05

Creates the whole Hexa Merge family: a regular board of the configured radius (2, FR-60) through BoardBuilder, the rules with the reusable SlideMergeRule<NumberTile> and the scoring policy (createScoringPolicy: MergeScoringPolicy), a state with two spawned tiles from its piece source (createPieceSource: a SeededPieceSource over a TileSpawnRecipe), the capability undo (one step, no redo), and the high-score progress model. Target and spawn odds are configuration: the target goes to MergeState.start and may be absent (then 2048); the odds default to 10 in 100.

- **Attributes:** `-seed: int`, `-random: IRandomSource`, `-topology: ITopology`, `-radius: int`, `-target: NumberTile`, `-fourPerHundred: int`, `-scoring: IScoringPolicy<MergeState>`, `-slideRule: ISlideMergeRule<NumberTile>`
- **Operations:** `+HexaMergeFactory(seed : int, random : IRandomSource, topology : ITopology, radius : int, scoring : IScoringPolicy<MergeState>, slideRule : ISlideMergeRule<NumberTile>, target : NumberTile, fourPerHundred : int)`, `+createBoard() : Board<NumberTile>`, `+createRules() : IGameRules<NumberTile, MergeMove, MergeState>`, `+createInitialState(board : Board<NumberTile>) : MergeState`, `+createCapabilities(engine : GameEngine<NumberTile, MergeMove, MergeState>) : CapabilitySet`, `+createProgressModel() : IProgressModel`, `-createPieceSource() : IPieceSource<TileSpawn>`
- **Relations:** realization `IGameFactory<NumberTile, MergeMove, MergeState>`; association `IRandomSource` [1] random; association `ITopology` [1] topology; association `NumberTile` [1] target; association `HexaMergeRules` (creates); association `MergeState` (creates); association `TileSpawnRecipe` (creates); association `SeededPieceSource` (creates); association `SnapshotHistory` (creates); association `HighScoreProgress` (creates); association `BoardBuilder` (directs); association `IScoringPolicy` [1] scoring; association `ISlideMergeRule` [1] slideRule

#### `NumberTile` — class

domain · `hexablock_engine` · `variants/hexa_merge` · Traces: FR-60, FR-62, C-19a, C-19f, ADR-0010

The content of a Hexa Merge cell: the integer of §1.5, inside a class because the engine needs a capability of the content (IMergeable, C-19f) and Dart's int cannot implement an interface (ADR-0010). Merges with an equal tile into its double.

- **Invariant:** value is a power of 2 and >= 2.
- **Attributes:** `-value: int`
- **Operations:** `+NumberTile(value : int) {exception InvalidValueError}`, `+value() : int`, `+canMergeWith(other : NumberTile) : bool`, `+mergedWith(other : NumberTile) : NumberTile`, `+reaches(target : NumberTile) : bool`
- **Relations:** realization `IMergeable<NumberTile>`

#### `MergeState` — class

domain · `hexablock_engine` · `variants/hexa_merge` · Memento (originator) · Traces: FR-60, FR-62, FR-63, FR-64, FR-65, FR-66, FR-16, MERGE-4, SCORE-2

The state of a Hexa Merge game. start spawns two tiles (MERGE-3); its target may be absent and then defaults to 2048 (FR-64). withSlideApplied keeps the board after the slide and the merged tiles with their cells (mergedLastMove); targetReachedCellsLastMove gives the cells whose merged tile reaches the target; withTargetReached records the first time; withTileSpawned adds one tile on an empty cell and answers the new state with that cell. Undoing the move that reached the target restores targetReached = false, so the notice can show again. Saved whole for FR-16 (the unnamed constructor is the codec's); sourceCursor is the generator state.

- **Invariant:** score >= 0.
- **Attributes:** `-board: Board<NumberTile>`, `-score: int`, `-source: IPieceSource<TileSpawn>`, `-target: NumberTile`, `-targetReached: bool`, `-mergedLastMove: Map<Coordinate, NumberTile>`, `-slidLastMove: Map<Coordinate, Coordinate>`
- **Operations:** `static +start(board : Board<NumberTile>, source : IPieceSource<TileSpawn>, target : NumberTile) : MergeState`, `+MergeState(board : Board<NumberTile>, score : int, source : IPieceSource<TileSpawn>, target : NumberTile, targetReached : bool, mergedLastMove : Map<Coordinate, NumberTile>, slidLastMove : Map<Coordinate, Coordinate>) {exception InvalidValueError}`, `+board() : Board<NumberTile>`, `+score() : int`, `+target() : NumberTile`, `+targetReached() : bool`, `+mergedLastMove() : Map<Coordinate, NumberTile>`, `+slidLastMove() : Map<Coordinate, Coordinate>`, `+targetReachedCellsLastMove() : List<Coordinate>`, `+sourceCursor() : int`, `+toSnapshot() : MergeSnapshot`, `+restoredFrom(snapshot : MergeSnapshot) : MergeState`, `+withSlideApplied(board : Board<NumberTile>, merged : Map<Coordinate, NumberTile>, slid : Map<Coordinate, Coordinate>) : MergeState`, `+withPointsAdded(points : int) : MergeState`, `+withTargetReached() : MergeState`, `+withTileSpawned() : SpawnedState`
- **Relations:** realization `ISnapshotable<MergeState, MergeSnapshot>`; association `Board` [1] board; association `IPieceSource` [1] source; association `NumberTile` [1] target; association `MergeSnapshot` (creates)

#### `MergeSnapshot` — memento

domain · `hexablock_engine` · `variants/hexa_merge` · Memento (memento) · Traces: SCORE-2, MERGE-4, FR-66

Memento of Hexa Merge: board, score, the cursor of the tile source (its generator state) and whether the target was reached. Undo brings back the same next tile (MERGE-4): MergeState rebuilds its source at the cursor (restoredAt). Only MergeState creates it and reads it: the constructor is library-private (~) and the reads are package queries (the wide interface of Memento); in Dart the snapshot is a part of merge_state.dart and MergeState reads its private fields.

- **Attributes:** `-board: Board<NumberTile>`, `-score: int`, `-sourceCursor: int`, `-targetReached: bool`
- **Operations:** `~MergeSnapshot(board : Board<NumberTile>, score : int, sourceCursor : int, targetReached : bool)`, `~board() : Board<NumberTile>`, `~score() : int`, `~sourceCursor() : int`, `~targetReached() : bool`
- **Relations:** association `Board` [1] board

#### `HexaMergeRules` — class

domain · `hexablock_engine` · `variants/hexa_merge` · Strategy (concrete strategy), Strategy (context) · Traces: FR-61, FR-62, FR-63, FR-64, FR-65, MERGE-1, MERGE-3, SCORE-2, C-19c

Orchestrates; the reusable rule and the state hold the logic. validate: the direction is one of the board's and the swipe changes something (SlideMergeRule.changes), else "hexa-merge-nothing-moves", so a useless swipe never reaches the history. apply: SlideMergeRule.compact moves the tiles to the edge, SlideMergeRule.mergeCollisions merges each pair once (MERGE-2), and state.withSlideApplied keeps the board and the merged tiles. resolve: the scoring policy gives the points of the merges and state.withPointsAdded adds them; the first time state.targetReachedCellsLastMove() is not empty, state.withTargetReached records it; state.withTileSpawned adds one tile in an empty cell. TilesMerged (when tiles merged), TargetReached (the first time) and TileSpawned are the events. evaluate: lost when SlideMergeRule.canSlide is false (MERGE-1). Strategy context of IScoringPolicy. outcomeOf: the end and the statistics "score".

- **Attributes:** `-scoring: IScoringPolicy<MergeState>`, `-slideRule: ISlideMergeRule<NumberTile>`
- **Operations:** `+HexaMergeRules(scoring : IScoringPolicy<MergeState>, slideRule : ISlideMergeRule<NumberTile>)`, `+boardOf(state : MergeState) : Board<NumberTile>`, `+validate(state : MergeState, move : MergeMove) : Validation`, `+apply(state : MergeState, move : MergeMove) : MergeState`, `+resolve(state : MergeState) : Resolution<MergeState>`, `+evaluate(state : MergeState) : GameEnd`, `+outcomeOf(state : MergeState) : GameOutcome`
- **Relations:** realization `IGameRules<NumberTile, MergeMove, MergeState>`; association `IScoringPolicy` [1] scoring; association `TilesMerged` (creates); association `TileSpawned` (creates); association `TargetReached` (creates); association `TilesSlid` (creates); association `ISlideMergeRule` [1] slideRule

#### `TileSpawn` — class

domain · `hexablock_engine` · `variants/hexa_merge` · Traces: FR-63, NFR-05, game-rules Terms

A tile to add after a move: its value and a raw draw that picks one of the empty cells in fixed order (draw modulo the number of empty cells; the bias, below 1 in 10^8 for 19 cells, does not matter in a game).

- **Invariant:** tile value is 2 or 4; 0 <= slotDraw <= 2^32 - 1.
- **Attributes:** `-tile: NumberTile`, `-slotDraw: int`
- **Operations:** `+TileSpawn(tile : NumberTile, slotDraw : int) {exception InvalidValueError}`, `+tile() : NumberTile`, `+selectCell(empty : List<Coordinate>) : Coordinate`
- **Relations:** association `NumberTile` [1] tile

#### `TileSpawnRecipe` — class

domain · `hexablock_engine` · `variants/hexa_merge` · Strategy (concrete strategy) · Traces: FR-63, NFR-05

Draws one TileSpawn: a 4 with fourPerHundred chances in a hundred, else a 2, and a raw slot draw.

- **Invariant:** 0 <= fourPerHundred <= 100.
- **Attributes:** `-fourPerHundred: int`
- **Operations:** `+TileSpawnRecipe(fourPerHundred : int) {exception InvalidValueError}`, `+draw(random : IRandomSource) : Draw<TileSpawn>`
- **Relations:** realization `IPieceRecipe<TileSpawn>`; association `TileSpawn` (creates)

#### `MergeScoringPolicy` — class

domain · `hexablock_engine` · `variants/hexa_merge` · Strategy (concrete strategy) · Traces: FR-65, SCORE-2

Points of one move: the sum of the values in after.mergedLastMove(); spawned tiles add nothing.

- **Operations:** `+MergeScoringPolicy()`, `+pointsFor(after : MergeState) : int`
- **Relations:** realization `IScoringPolicy<MergeState>`

#### `TilesSlid` — event

domain · `hexablock_engine` · `variants/hexa_merge` · Traces: FR-61, C-06

Tiles moved on a swipe (kind "tiles-slid"); the cells come in pairs, the cell a tile left and the cell it reached, and the amount is the number of tiles that moved, so the screen can slide each tile.

- **Attributes:** `{static} -kindName: String`
- **Operations:** `+TilesSlid(moves : Map<Coordinate, Coordinate>)`, `+kind() : String`, `static +kindName() : String`
- **Relations:** generalization `GameEvent`

#### `TilesMerged` — event

domain · `hexablock_engine` · `variants/hexa_merge` · Traces: FR-62, C-06

One or more merges happened (kind "tiles-merged"); the cells are where the merged tiles now lie. The TileMerged event of assignment §3.3.

- **Operations:** `+TilesMerged(cells : Iterable<Coordinate>)`, `+kind() : String`
- **Relations:** generalization `GameEvent`

#### `TileSpawned` — event

domain · `hexablock_engine` · `variants/hexa_merge` · Traces: FR-63

A new tile appeared (kind "tile-spawned"); the cell is [at].

- **Operations:** `+TileSpawned(at : Coordinate)`, `+kind() : String`
- **Relations:** generalization `GameEvent`

#### `TargetReached` — event

domain · `hexablock_engine` · `variants/hexa_merge` · Traces: FR-64, MERGE-1

The target tile (2048) appeared for the first time (kind "target-reached"); the cells are those whose merged tile reached the target on that move.

- **Attributes:** `{static} -kindName: String`
- **Operations:** `+TargetReached(cells : Iterable<Coordinate>)`, `+kind() : String`, `static +kindName() : String`
- **Relations:** generalization `GameEvent`

### Use cases (`hexablock_application`)

**Folder `ports/input`**

#### `IListGamesUseCase` — interface (input port)

application · `hexablock_application` · `ports/input` · Traces: FR-01, FR-08, FR-19, C-22

See the games of the suite on the home screen (§5.1.1).

- **Operations:** `+execute() : Future<List<GameSummary>>`

#### `IListLevelsUseCase` — interface (input port)

application · `hexablock_application` · `ports/input` · Traces: FR-02, FR-14, LEVEL-1

See the levels of a level-based game with their lock and best result (§5.1.2).

- **Operations:** `+execute(gameId : String) : Future<List<LevelSummary>>`

#### `IStartGameUseCase` — interface (input port)

application · `hexablock_application` · `ports/input` · Traces: FR-03, C-20, C-22, LEVEL-1, NFR-05, FR-19

Start a game of any variant, by game id and, for level games, level; the caller passes its output boundary (the screen). A locked level is answered, not raised: StartResult.isLocked().

- **Operations:** `+execute(gameId : String, levelId : String, output : ISessionListener) : Future<StartResult>`

#### `IContinueGameUseCase` — interface (input port)

application · `hexablock_application` · `ports/input` · Traces: FR-16, FR-19

Continues the last game played (when gameId is empty) or resumes a specific variant's saved game (FR-16, FR-19).

- **Operations:** `+execute(gameId : String, output : ISessionListener) : Future<StartResult>`

#### `IRetryGameUseCase` — interface (input port)

application · `hexablock_application` · `ports/input` · Traces: FR-06, FR-07

Play again after a game ends: retry a lost level or start a new endless game (FR-07, FR-06).

- **Operations:** `+execute(output : ISessionListener) : Future<StartResult>`

#### `IPlayNextLevelUseCase` — interface (input port)

application · `hexablock_application` · `ports/input` · Traces: FR-06, LEVEL-1

Play the next level after a won one (FR-06).

- **Operations:** `+execute(output : ISessionListener) : Future<StartResult>`

#### `ILeaveGameUseCase` — interface (input port)

application · `hexablock_application` · `ports/input` · Traces: FR-16, FR-19

Leave the game being played (the exit confirmation of the game screen).

- **Operations:** `+execute() : Future<void>`

#### `IApplyMoveUseCase` — interface (input port)

application · `hexablock_application` · `ports/input` · Traces: FR-03, FR-06, FR-08, C-19c, C-22, RANK-1, SORT-7, LEVEL-1

Play one move in the active game (§3.4, §3.5: ApplyMoveUseCase.execute()).

- **Operations:** `+execute(intent : PlayerIntent) : Future<MoveResult>`

#### `ICanApplyMoveUseCase` — interface (input port)

application · `hexablock_application` · `ports/input` · Traces: FR-32, FR-41, FIT-8, C-20, C-22

Answers whether a player intent fits and would be accepted by the active game right now without applying it.

- **Operations:** `+execute(intent : PlayerIntent) : bool`

#### `IPreviewRowsUseCase` — interface (input port)

application · `hexablock_application` · `ports/input` · Traces: FR-33

Answers which rows occupying some cells would clear, without playing.

- **Operations:** `+execute(cells : List<List<int>>) : List<List<List<int>>>`

#### `IUndoMoveUseCase` — interface (input port)

application · `hexablock_application` · `ports/input` · Traces: FR-45, FR-66, FR-37, FR-56, C-21

Undo the last move when the active game offers it (§3.4).

- **Operations:** `+execute() : bool`

#### `IRedoMoveUseCase` — interface (input port)

application · `hexablock_application` · `ports/input` · Traces: FR-45, C-21

Redo an undone move when the active game offers it.

- **Operations:** `+execute() : bool`

#### `IPauseGameUseCase` — interface (input port)

application · `hexablock_application` · `ports/input` · Traces: FIT-5, FIT-6, FR-16, FR-17

Pause the active game (background, pause button, How to play).

- **Operations:** `+execute() : Future<void>`

#### `IResumeGameUseCase` — interface (input port)

application · `hexablock_application` · `ports/input` · Traces: FIT-5, FIT-6

Resume the paused game.

- **Operations:** `+execute() : void`

#### `ISyncWithServerUseCase` — interface (input port)

application · `hexablock_application` · `ports/input` · Traces: FR-12, FR-14, FR-15, FR-21, FR-23

Bring the device up to date with the server: new levels and, when signed in, the merged progress (FR-12, FR-14, FR-15). includeAllGames, true right after signing in, also brings the games without pending results.

- **Operations:** `+execute(includeAllGames : bool) : Future<SyncStatus>`

#### `IGetLeaderboardUseCase` — interface (input port)

application · `hexablock_application` · `ports/input` · Traces: FR-13, FR-22, RANK-1, RANK-2, RANK-3

See the global leaderboard of a game, or of one level of a level-based game (§3.5: GetLeaderboardUseCase).

- **Operations:** `+execute(gameId : String, levelId : String, page : int) : Future<LeaderboardSnapshot>`

#### `IRegisterUseCase` — interface (input port)

application · `hexablock_application` · `ports/input` · Traces: FR-11, FR-12, FR-20, NFR-06

Create an account and start a signed-in session (FR-11).

- **Operations:** `+execute(credentials : Credentials) : Future<AccountView>`

#### `ISignInUseCase` — interface (input port)

application · `hexablock_application` · `ports/input` · Traces: FR-11, FR-12, FR-20

Sign in to an existing account (FR-11).

- **Operations:** `+execute(credentials : Credentials) : Future<AccountView>`

#### `ISignOutUseCase` — interface (input port)

application · `hexablock_application` · `ports/input` · Traces: FR-11, FR-15

Sign out (FR-11).

- **Operations:** `+execute() : Future<void>`

#### `IGetAccountUseCase` — interface (input port)

application · `hexablock_application` · `ports/input` · Traces: FR-11, NFR-06

See whether the player is signed in, and as whom.

- **Operations:** `+execute() : Future<AccountView>`

#### `IGetPreferencesUseCase` — interface (input port)

application · `hexablock_application` · `ports/input` · Traces: FR-09, FR-10, FR-18

Read the preferences: sound, music, language, theme and tile symbols.

- **Operations:** `+execute() : Future<Preferences>`

#### `IChangePreferencesUseCase` — interface (input port)

application · `hexablock_application` · `ports/input` · Traces: FR-09, FR-10, FR-18

Change sound, music, language, theme or tile symbols.

- **Operations:** `+execute(preferences : Preferences) : Future<void>`

**Folder `use_cases`**

#### `ListGamesUseCase` — use case

application · `hexablock_application` · `use_cases` · Traces: FR-01, FR-08, FR-19, C-22

The registered games in registration order; for each, the best result of the current player (CurrentPlayer.owner()), whether that player has a saved game of it and whether it is the last one that player played (ADR-0009 §6), so the home screen can offer Continue (FR-19).

- **Attributes:** `-registry: VariantRegistry`, `-progress: IProgressRepository`, `-savedGames: ISavedGameRepository`, `-player: CurrentPlayer`
- **Operations:** `+ListGamesUseCase(registry : VariantRegistry, progress : IProgressRepository, savedGames : ISavedGameRepository, player : CurrentPlayer)`, `+execute() : Future<List<GameSummary>>`
- **Relations:** realization `IListGamesUseCase`; association `VariantRegistry` [1] registry; association `IProgressRepository` [1] progress; association `ISavedGameRepository` [1] savedGames; association `CurrentPlayer` [1] player; association `GameSummary` (creates)

#### `ListLevelsUseCase` — use case

application · `hexablock_application` · `use_cases` · Traces: FR-02, FR-14, LEVEL-1, C-22

The bundled catalog merged with the downloaded one (LevelCatalog.mergedWith: the higher version wins, MD-12), each level with its lock computed from the levels the current player completed (LEVEL-1) and its best result, as LevelSummary response models: no domain object leaves the use case (Martin, ch. 22).

- **Attributes:** `-progress: IProgressRepository`, `-player: CurrentPlayer`, `-savedGames: ISavedGameRepository`, `-catalogs: LevelCatalogs`
- **Operations:** `+ListLevelsUseCase(catalogs : LevelCatalogs, progress : IProgressRepository, player : CurrentPlayer, savedGames : ISavedGameRepository)`, `+execute(gameId : String) : Future<List<LevelSummary>>`
- **Relations:** realization `IListLevelsUseCase`; association `IProgressRepository` [1] progress; association `CurrentPlayer` [1] player; association `LevelCatalog` (uses); association `LevelSummary` (creates); association `ISavedGameRepository` [1] savedGames; association `LevelCatalogs` [1] catalogs

#### `StartGameUseCase` — use case

application · `hexablock_application` · `use_cases` · Traces: FR-03, C-20, C-22, LEVEL-1, NFR-05, FR-19, RANK-4

Answers a locked level as a StartResult with isLocked and starts nothing (LEVEL-1, MD-13; a locked level is not an invalid value, decision of 2026-12-02); takes a fresh seed from the clock (32 bits, NFR-05); reads the document of the level version that won (LevelCatalog.mergedWith); asks the variant's module for a session (IVariantModule.startSession) and hands it to SessionManager with the caller's output boundary. Otherwise it answers the first view in its StartResult, never the session, so every move goes through IApplyMoveUseCase. An endless game has an empty levelId. The saved game it replaces is over: before discarding it, its result goes to BestResults as if the player had lost it (RANK-4); a level in progress earns none.

- **Attributes:** `-starter: GameStarter`
- **Operations:** `+StartGameUseCase(starter : GameStarter)`, `+execute(gameId : String, levelId : String, output : ISessionListener) : Future<StartResult>`
- **Relations:** realization `IStartGameUseCase`; association `GameStarter` [1] starter

#### `ContinueGameUseCase` — use case

application · `hexablock_application` · `use_cases` · Traces: FR-16, FR-19, C-22

Continues the game it is given (gameId) for the current player (CurrentPlayer.owner(), ADR-0009 §6): resumes that game's saved game when its variant saves games and one is stored (IVariantModule.savesGames(), ISavedGameRepository.hasSaved, IVariantModule.resumeSession, FR-16) and remembers it as the last game played; otherwise starts again, through IStartGameUseCase, the last level played when that game is the last one played (ISavedGameRepository.lastPlayed()), a new game when it is endless, or its first level (LevelCatalog.inOrder(), always unlocked by LEVEL-1) when another game was played last. Its answer is a StartResult that names the game and the level that actually started, locked only when the last level is no longer unlocked for the current player. A save whose level left the catalog, or that its codec refuses (InvalidValueError), is discarded and its level starts again.

- **Attributes:** `-savedGames: ISavedGameRepository`, `-levels: ILevelRepository`, `-registry: VariantRegistry`, `-player: CurrentPlayer`, `-sessions: SessionManager`, `-catalogs: LevelCatalogs`, `-starter: GameStarter`
- **Operations:** `+ContinueGameUseCase(savedGames : ISavedGameRepository, levels : ILevelRepository, catalogs : LevelCatalogs, registry : VariantRegistry, player : CurrentPlayer, sessions : SessionManager, starter : GameStarter)`, `+execute(gameId : String, output : ISessionListener) : Future<StartResult>`
- **Relations:** realization `IContinueGameUseCase`; association `ISavedGameRepository` [1] savedGames; association `ILevelRepository` [1] levels; association `VariantRegistry` [1] registry; association `CurrentPlayer` [1] player; association `SessionManager` [1] sessions; association `StartResult` (creates); association `LevelCatalogs` [1] catalogs; association `GameStarter` [1] starter

#### `RetryGameUseCase` — use case

application · `hexablock_application` · `use_cases` · Traces: FR-06, FR-07, C-22

Starts the game and level of the active session again with a new seed, through IStartGameUseCase. Its answer is the StartResult of that start.

- **Attributes:** `-sessions: SessionManager`, `-starter: GameStarter`
- **Operations:** `+RetryGameUseCase(sessions : SessionManager, starter : GameStarter)`, `+execute(output : ISessionListener) : Future<StartResult>`
- **Relations:** realization `IRetryGameUseCase`; association `SessionManager` [1] sessions; association `GameStarter` [1] starter

#### `PlayNextLevelUseCase` — use case

application · `hexablock_application` · `use_cases` · Traces: FR-06, LEVEL-1, C-22

Finds the level after the active one in the merged catalog (LevelCatalog.hasNextAfter, nextAfter) and starts it through IStartGameUseCase, which answers it as locked (StartResult.isLocked()) while it is. Offered only when MoveResult.hasNextLevel().

- **Attributes:** `-sessions: SessionManager`, `-catalogs: LevelCatalogs`, `-starter: GameStarter`
- **Operations:** `+PlayNextLevelUseCase(sessions : SessionManager, catalogs : LevelCatalogs, starter : GameStarter)`, `+execute(output : ISessionListener) : Future<StartResult>`
- **Relations:** realization `IPlayNextLevelUseCase`; association `SessionManager` [1] sessions; association `LevelCatalog` (uses); association `LevelCatalogs` [1] catalogs; association `GameStarter` [1] starter

#### `LeaveGameUseCase` — use case

application · `hexablock_application` · `use_cases` · Traces: FR-16, FR-19, C-22

When the player has made a move (SessionManager.hasProgress()), remembers the game as the last played (FR-19) and saves it if its variant can (IPlayableSession.canBeSaved(), FR-16); discards the saved game when the game is over, and closes the active session. The saved game belongs to whoever opened the game (SessionManager.owner(), ADR-0009 §6).

- **Attributes:** `-sessions: SessionManager`, `-savedGames: ISavedGameRepository`, `-keeper: GameKeeper`
- **Operations:** `+LeaveGameUseCase(sessions : SessionManager, savedGames : ISavedGameRepository, keeper : GameKeeper)`, `+execute() : Future<void>`
- **Relations:** realization `ILeaveGameUseCase`; association `SessionManager` [1] sessions; association `ISavedGameRepository` [1] savedGames; association `GameKeeper` [1] keeper

#### `ApplyMoveUseCase` — use case

application · `hexablock_application` · `use_cases` · Adapter (client) · Traces: FR-03, FR-06, FR-08, C-19c, C-22, RANK-1, SORT-7, LEVEL-1

Submits the intent to the active session. When the move ends the game and the session earns a result (IPlayableSession.earnsResult(): a lost level earns none, SORT-7, LEVEL-1), it takes the result at the clock's time (resultAt), gives it to BestResults, which keeps it when it beats the current player's saved best (RANK-1), discards the saved game of whoever opened the game (SessionManager.owner(), ADR-0009 §6), and answers a MoveResult with the next level when there is one (FR-06). It also remembers the ended game as the last played (FR-19). While the game goes on, the MoveResult only says so (isOver() is false).

- **Attributes:** `-sessions: SessionManager`, `-closing: GameClosing`
- **Operations:** `+ApplyMoveUseCase(sessions : SessionManager, closing : GameClosing)`, `+execute(intent : PlayerIntent) : Future<MoveResult>`
- **Relations:** realization `IApplyMoveUseCase`; association `SessionManager` [1] sessions; association `MoveResult` (creates); association `GameClosing` [1] closing

#### `CanApplyMoveUseCase` — use case

application · `hexablock_application` · `use_cases` · Traces: FR-32, FR-41, FIT-8, C-20, C-22

Queries the active session whether a player intent would be accepted right now, without mutating state or emitting effects.

- **Attributes:** `-sessions: SessionManager`
- **Operations:** `+CanApplyMoveUseCase(sessions : SessionManager)`, `+execute(intent : PlayerIntent) : bool`
- **Relations:** realization `ICanApplyMoveUseCase`; association `SessionManager` [1] sessions

#### `PreviewRowsUseCase` — use case

application · `hexablock_application` · `use_cases` · Traces: FR-33

Asks the active game for the rows a held piece would clear.

- **Attributes:** `-sessions: SessionManager`
- **Operations:** `+PreviewRowsUseCase(sessions : SessionManager)`, `+execute(cells : List<List<int>>) : List<List<List<int>>>`
- **Relations:** realization `IPreviewRowsUseCase`; association `SessionManager` [1] sessions

#### `UndoMoveUseCase` — use case

application · `hexablock_application` · `use_cases` · Traces: FR-45, FR-66, FR-37, FR-56, C-21, C-22

Undoes only while the game is in progress, never after it ended; answers false where the variant cannot undo (FR-37, FR-56). The session then sends a new view whose canUndo and canRedo tell the screen which buttons to offer.

- **Attributes:** `-sessions: SessionManager`
- **Operations:** `+UndoMoveUseCase(sessions : SessionManager)`, `+execute() : bool`
- **Relations:** realization `IUndoMoveUseCase`; association `SessionManager` [1] sessions

#### `RedoMoveUseCase` — use case

application · `hexablock_application` · `use_cases` · Traces: FR-45, C-21, C-22

Redoes only while the game is in progress; answers false where the variant cannot redo (every variant but Fit).

- **Attributes:** `-sessions: SessionManager`
- **Operations:** `+RedoMoveUseCase(sessions : SessionManager)`, `+execute() : bool`
- **Relations:** realization `IRedoMoveUseCase`; association `SessionManager` [1] sessions

#### `PauseGameUseCase` — use case

application · `hexablock_application` · `use_cases` · Traces: FIT-5, FIT-6, FR-16, FR-17, C-22

Pauses the game and, when it is in progress and the player has made a move (SessionManager.hasProgress()), remembers it as the last played (FR-19) and saves it if its variant can (IPlayableSession.canBeSaved()), so an app closed in the background loses nothing (FR-16); the saved game belongs to whoever opened the game (SessionManager.owner(), ADR-0009 §6). The view of a paused timed game hides the board when the variant asks (FIT-6).

- **Attributes:** `-sessions: SessionManager`, `-keeper: GameKeeper`
- **Operations:** `+PauseGameUseCase(sessions : SessionManager, keeper : GameKeeper)`, `+execute() : Future<void>`
- **Relations:** realization `IPauseGameUseCase`; association `SessionManager` [1] sessions; association `GameKeeper` [1] keeper

#### `ResumeGameUseCase` — use case

application · `hexablock_application` · `use_cases` · Traces: FIT-5, FIT-6, C-22

Resumes only a paused game that is not over; the stopwatch of a timed game resumes with it (FIT-5).

- **Attributes:** `-sessions: SessionManager`
- **Operations:** `+ResumeGameUseCase(sessions : SessionManager)`, `+execute() : void`
- **Relations:** realization `IResumeGameUseCase`; association `SessionManager` [1] sessions

#### `SyncWithServerUseCase` — use case

application · `hexablock_application` · `use_cases` · Traces: FR-12, FR-14, FR-15, FR-21, FR-23, C-22

The sync rules of ADR-0009. Without network it changes nothing and answers offline (FR-15). Levels: the definitions changed since the stored cursor, each one kept only when its variant accepts it (IVariantModule.checkLevel: the level builder runs every check; a bad level is dropped alone), then the cursor the server returned. Progress, only with a valid session: first the guest's results move to the account (the better of the two by IVariantModule.isBetter, RANK-1); then, for each game pending sync, the local results go up, and each result the server answers is reconciled with the local one by the same isBetter, so a better record reached while the request was in flight is kept; the game stays pending while the device holds a better result. A refused token (SyncAnswer.authorized false, 401) forgets the session and keeps every local result (ADR-0009 §5). Answers synced, pending or offline, for the indicator.

- **Attributes:** `-sync: ServerSync`
- **Operations:** `+SyncWithServerUseCase(sync : ServerSync)`, `+execute(includeAllGames : bool) : Future<SyncStatus>`
- **Relations:** realization `ISyncWithServerUseCase`; association `ServerSync` [1] sync

#### `GetLeaderboardUseCase` — use case

application · `hexablock_application` · `use_cases` · Traces: FR-13, FR-22, RANK-1, RANK-2, RANK-3, C-22

Reads one page (limit = pageSize, offset = page × pageSize) of the game's leaderboard, or of the level's when levelId is not empty, and marks the entry of the signed-in player (isMine), the one rule the screen needs that the API does not give.

- **Invariant:** pageSize between 1 and 100 (the limit of the contract).
- **Attributes:** `-gateway: ILeaderboardGateway`, `-player: CurrentPlayer`, `-pageSize: int`, `-clock: IClock`, `-memory: LeaderboardMemory`
- **Operations:** `+GetLeaderboardUseCase(gateway : ILeaderboardGateway, player : CurrentPlayer, clock : IClock, memory : LeaderboardMemory, pageSize : int) {exception InvalidValueError}`, `+execute(gameId : String, levelId : String, page : int) : Future<LeaderboardSnapshot>`
- **Relations:** realization `IGetLeaderboardUseCase`; association `ILeaderboardGateway` [1] gateway; association `CurrentPlayer` [1] player; association `IClock` [1] clock; association `LeaderboardMemory` [1] memory

#### `RegisterUseCase` — use case

application · `hexablock_application` · `use_cases` · Traces: FR-11, FR-12, FR-20, NFR-06, C-22

Registers through the API, keeps the session (CurrentPlayer.keep) and syncs at once, so the progress played as a guest reaches the new account (FR-12, ADR-0009 §5). Answers the account as the screen shows it; the token never leaves layer 2.

- **Attributes:** `-gateway: IAccountGateway`, `-player: CurrentPlayer`, `-sync: ServerSync`
- **Operations:** `+RegisterUseCase(gateway : IAccountGateway, player : CurrentPlayer, sync : ServerSync)`, `+execute(credentials : Credentials) : Future<AccountView>`
- **Relations:** realization `IRegisterUseCase`; association `IAccountGateway` [1] gateway; association `CurrentPlayer` [1] player; association `AccountView` (creates); association `ServerSync` [1] sync

#### `SignInUseCase` — use case

application · `hexablock_application` · `use_cases` · Traces: FR-11, FR-12, FR-20, C-22

Signs in through the API, keeps the session and syncs at once, so the guest's progress merges with the account (ADR-0009 §5). Answers the account as the screen shows it.

- **Attributes:** `-gateway: IAccountGateway`, `-player: CurrentPlayer`, `-sync: ServerSync`
- **Operations:** `+SignInUseCase(gateway : IAccountGateway, player : CurrentPlayer, sync : ServerSync)`, `+execute(credentials : Credentials) : Future<AccountView>`
- **Relations:** realization `ISignInUseCase`; association `IAccountGateway` [1] gateway; association `CurrentPlayer` [1] player; association `AccountView` (creates); association `ServerSync` [1] sync

#### `SignOutUseCase` — use case

application · `hexablock_application` · `use_cases` · Traces: FR-11, FR-15, C-22

Forgets the session and keeps every local result (FR-11: the account is only for sync and ranking); what is played next is the guest's.

- **Attributes:** `-player: CurrentPlayer`
- **Operations:** `+SignOutUseCase(player : CurrentPlayer)`, `+execute() : Future<void>`
- **Relations:** realization `ISignOutUseCase`; association `CurrentPlayer` [1] player

#### `GetAccountUseCase` — use case

application · `hexablock_application` · `use_cases` · Traces: FR-11, NFR-06, C-22

A session counts only while its token is valid at the clock's time (CurrentPlayer.isSignedIn); an expired one reads as signed out, so the screen invites the player to sign in again (ADR-0009 §5).

- **Attributes:** `-player: CurrentPlayer`
- **Operations:** `+GetAccountUseCase(player : CurrentPlayer)`, `+execute() : Future<AccountView>`
- **Relations:** realization `IGetAccountUseCase`; association `CurrentPlayer` [1] player; association `AccountView` (creates)

#### `GetPreferencesUseCase` — use case

application · `hexablock_application` · `use_cases` · Facade (client) · Traces: FR-09, FR-10, FR-18, C-22

On the first launch (nothing stored) the preferences are Preferences.firstLaunch(deviceLanguage): the phone's language when it is Spanish or English, else Spanish; theme as the system; music and effects on; symbols off. They are stored and the sound ones applied to the audio output at once, so a muted app stays muted after a restart (FR-09).

- **Attributes:** `-repository: IPreferencesRepository`, `-audio: IAudioOutput`, `-deviceLanguage: String`
- **Operations:** `+GetPreferencesUseCase(repository : IPreferencesRepository, audio : IAudioOutput, deviceLanguage : String)`, `+execute() : Future<Preferences>`
- **Relations:** realization `IGetPreferencesUseCase`; association `IPreferencesRepository` [1] repository; association `IAudioOutput` [1] audio

#### `ChangePreferencesUseCase` — use case

application · `hexablock_application` · `use_cases` · Facade (client) · Traces: FR-09, FR-10, FR-18, C-22

Stores the preferences and applies the sound ones to the audio output at once (mute takes effect without a restart, FR-09).

- **Attributes:** `-repository: IPreferencesRepository`, `-audio: IAudioOutput`
- **Operations:** `+ChangePreferencesUseCase(repository : IPreferencesRepository, audio : IAudioOutput)`, `+execute(preferences : Preferences) : Future<void>`
- **Relations:** realization `IChangePreferencesUseCase`; association `IPreferencesRepository` [1] repository; association `IAudioOutput` [1] audio

**Folder `services`**

#### `SessionManager` — class

application · `hexablock_application` · `services` · Singleton (singleton), Adapter (client) · Traces: C-06, C-22, FR-16, FR-03, FR-09

Holds the one active game (assignment §3.3: "Singleton, or dependency injection with a single scope: SessionManager"): the composition root creates one instance and injects it into the use cases of a game; there is no static accessor. activate attaches the caller's output boundary and the app-wide listeners injected in its constructor (audio) to a new session, keeps it as the active one and answers its first view. active() and owner() answer only while hasActive(). owner() is who opened the game (the guest until one is opened): it stays the same when another account signs in during the game, so a saved game never changes hands (ADR-0009 §6). hasProgress tells whether the player made a move in the game, now or before it was saved (isResumed): a game without one is neither saved nor offered by Continue (FR-16, FR-19). It decides no rule; the use cases do.

- **Attributes:** `-listeners: List<ISessionListener>`, `-active: IPlayableSession`, `-owner: ProgressOwner`, `-isResumed: bool`
- **Operations:** `+SessionManager(listeners : List<ISessionListener>)`, `+activate(session : IPlayableSession, owner : ProgressOwner, output : ISessionListener, isResumed : bool) : SessionView`, `+hasActive() : bool`, `+active() : IPlayableSession`, `+owner() : ProgressOwner`, `+hasProgress() : bool`, `+close() : void`
- **Relations:** association `ISessionListener` [*] listeners; association `IPlayableSession` active; association `ProgressOwner` [1] owner

#### `BestResults` — class

application · `hexablock_application` · `services` · Traces: FR-08, FR-36, FR-67, RANK-1, RANK-2, RANK-4

What ApplyMoveUseCase and StartGameUseCase share, created once by the composition root and injected into both: a game that is over, because it was won, lost or discarded (RANK-4), keeps its result when the owner has none yet or it beats the stored one (IPlayableSession.beats, RANK-1), and that marks the game pending sync (ADR-0009). It answers whether the result was kept.

- **Attributes:** `-progress: IProgressRepository`
- **Operations:** `+BestResults(progress : IProgressRepository)`, `+keepIfBest(owner : ProgressOwner, session : IScoredSession, result : GameResult) : Future<bool>`
- **Relations:** association `IProgressRepository` [1] progress; association `IScoredSession` (uses)

#### `CurrentPlayer` — class

application · `hexablock_application` · `services` · Traces: FR-11, FR-12, NFR-06

Who plays, for every use case that needs it (one place for the rule, DRY): signed in only while the stored session's token is valid at the clock's time (AuthSession.isValidAt); an expired session is forgotten. owner() is the account of a valid session, or the guest (ProgressOwner.guest()), so progress never mixes accounts (ADR-0009 §5). session() answers only while isSignedIn().

- **Attributes:** `-sessions: ISessionStore`, `-clock: IClock`
- **Operations:** `+CurrentPlayer(sessions : ISessionStore, clock : IClock)`, `+isSignedIn() : Future<bool>`, `+owner() : Future<ProgressOwner>`, `+session() : Future<AuthSession>`, `+keep(session : AuthSession) : Future<void>`, `+forget() : Future<void>`
- **Relations:** association `ISessionStore` [1] sessions; association `IClock` [1] clock; association `ProgressOwner` (creates)

#### `LeaderboardMemory` — class

application · `hexablock_application` · `services` · Traces: FR-13

The last ranking pages loaded while the app is open, apart for each player.

- **Attributes:** `-pages: Map<(ProgressOwner, String, String, int), LeaderboardSnapshot>`
- **Operations:** `+LeaderboardMemory()`, `+keep(owner : ProgressOwner, gameId : String, levelId : String, page : int, snapshot : LeaderboardSnapshot) : void`, `+has(owner : ProgressOwner, gameId : String, levelId : String, page : int) : bool`, `+recall(owner : ProgressOwner, gameId : String, levelId : String, page : int) : LeaderboardSnapshot`
- **Relations:** association `ProgressOwner` (keys by)

#### `ServerSync` — class

application · `hexablock_application` · `services` · Traces: ADR-0009, FR-12

Synchronizes levels and progress with the server.

- **Attributes:** `-levels: LevelDownloader`, `-migration: GuestProgressMigration`, `-games: GameProgressSync`, `-progress: IProgressRepository`, `-registry: VariantRegistry`, `-player: CurrentPlayer`, `-connectivity: IConnectivity`, `-listener: ISyncListener`
- **Operations:** `+ServerSync(levels : LevelDownloader, migration : GuestProgressMigration, games : GameProgressSync, progress : IProgressRepository, registry : VariantRegistry, player : CurrentPlayer, connectivity : IConnectivity, listener : ISyncListener)`, `+run(includeAllGames : bool) : Future<SyncStatus>`
- **Relations:** association `IProgressRepository` [1] progress; association `VariantRegistry` [1] registry; association `CurrentPlayer` [1] player; association `IConnectivity` [1] connectivity; association `ISyncListener` [1] listener; association `LevelDownloader` [1] levels; association `GuestProgressMigration` [1] migration; association `GameProgressSync` [1] games

#### `GameStarter` — class

application · `hexablock_application` · `services` · Traces: FR-03, RANK-4

Starts a new game of any variant and records the score of the one it replaces.

- **Attributes:** `-registry: VariantRegistry`, `-levels: ILevelRepository`, `-progress: IProgressRepository`, `-savedGames: ISavedGameRepository`, `-clock: IClock`, `-player: CurrentPlayer`, `-sessions: SessionManager`, `-results: BestResults`, `-catalogs: LevelCatalogs`
- **Operations:** `+GameStarter(registry : VariantRegistry, levels : ILevelRepository, catalogs : LevelCatalogs, progress : IProgressRepository, results : BestResults, savedGames : ISavedGameRepository, clock : IClock, player : CurrentPlayer, sessions : SessionManager)`, `+start(gameId : String, levelId : String, output : ISessionListener) : Future<StartResult>`
- **Relations:** association `VariantRegistry` [1] registry; association `ILevelRepository` [1] levels; association `IProgressRepository` [1] progress; association `ISavedGameRepository` [1] savedGames; association `IClock` [1] clock; association `CurrentPlayer` [1] player; association `SessionManager` [1] sessions; association `LevelCatalog` (uses); association `BestResults` [1] results; association `StartResult` (creates); association `LevelCatalogs` [1] catalogs

#### `GameClosing` — class

application · `hexablock_application` · `services` · Traces: FR-06, FR-08, LEVEL-1

What happens when a game ends: saved state, best result and next level.

- **Attributes:** `-sessions: SessionManager`, `-results: BestResults`, `-savedGames: ISavedGameRepository`, `-catalogs: LevelCatalogs`, `-player: CurrentPlayer`, `-clock: IClock`
- **Operations:** `+GameClosing(sessions : SessionManager, results : BestResults, savedGames : ISavedGameRepository, catalogs : LevelCatalogs, player : CurrentPlayer, clock : IClock)`, `+close(session : IPlayableSession) : Future<MoveResult>`
- **Relations:** association `SessionManager` [1] sessions; association `BestResults` [1] results; association `ISavedGameRepository` [1] savedGames; association `LevelCatalogs` [1] catalogs; association `CurrentPlayer` [1] player; association `IClock` [1] clock

#### `GameKeeper` — class

application · `hexablock_application` · `services` · Traces: FR-16, FR-19

Keeps the active game for Continue, saved if its variant can.

- **Attributes:** `-sessions: SessionManager`, `-savedGames: ISavedGameRepository`
- **Operations:** `+GameKeeper(sessions : SessionManager, savedGames : ISavedGameRepository)`, `+keep() : Future<void>`
- **Relations:** association `SessionManager` [1] sessions; association `ISavedGameRepository` [1] savedGames

#### `LevelCatalogs` — class

application · `hexablock_application` · `services` · Traces: FR-14, ADR-0012

The levels of a game as the player sees them.

- **Attributes:** `-levels: ILevelRepository`
- **Operations:** `+LevelCatalogs(levels : ILevelRepository)`, `+of(gameId : String) : Future<LevelCatalog>`
- **Relations:** association `ILevelRepository` [1] levels

#### `GameProgressSync` — class

application · `hexablock_application` · `services` · Traces: ADR-0009

Synchronizes the progress of one game of an account.

- **Attributes:** `-progress: IProgressRepository`, `-gateway: IProgressGateway`
- **Operations:** `+GameProgressSync(progress : IProgressRepository, gateway : IProgressGateway)`, `+sync(module : IVariantModule, account : ProgressOwner, session : AuthSession) : Future<GameSyncOutcome>`
- **Relations:** association `IProgressRepository` [1] progress; association `IProgressGateway` [1] gateway

#### `GuestProgressMigration` — class

application · `hexablock_application` · `services` · Traces: ADR-0009

Moves the progress of the guest into the account that signs in.

- **Attributes:** `-progress: IProgressRepository`, `-registry: VariantRegistry`
- **Operations:** `+GuestProgressMigration(progress : IProgressRepository, registry : VariantRegistry)`, `+migrateTo(account : ProgressOwner) : Future<void>`
- **Relations:** association `IProgressRepository` [1] progress; association `VariantRegistry` [1] registry

#### `LevelDownloader` — class

application · `hexablock_application` · `services` · Traces: ADR-0009

Downloads the levels published since the last download.

- **Attributes:** `-levels: ILevelRepository`, `-gateway: ILevelGateway`, `-registry: VariantRegistry`
- **Operations:** `+LevelDownloader(levels : ILevelRepository, gateway : ILevelGateway, registry : VariantRegistry)`, `+download() : Future<void>`
- **Relations:** association `ILevelRepository` [1] levels; association `ILevelGateway` [1] gateway; association `VariantRegistry` [1] registry

#### `GameSyncOutcome` — enum

application · `hexablock_application` · `services` · Traces: FR-15, FR-12

How the synchronization of one game ended.

- **Literals:** `synced`, `pending`, `offline`, `unauthorized`

**Folder `ports/output`**

#### `IConnectivity` — interface (output port)

application · `hexablock_application` · `ports/output` · Traces: FR-15, NFR-02

Output port: whether the device has network now, and a callback each time the connection returns (FR-15: "when the connection returns, the app syncs"; ADR-0009 announces it). A plugin adapter of layer 4 implements it; tests use a fake.

- **Operations:** `+isOnline() : Future<bool>`, `+whenOnline(action : void Function()) : void`

#### `IProgressRepository` — interface (output port)

application · `hexablock_application` · `ports/output` · Traces: FR-08, FR-12, FR-15, NFR-02

Local store of the best result per owner, game and level (ADR-0009 §1): the owner is the account or the guest, so accounts sharing a device never mix. saveWhen marks the game pending sync for that owner; clearPending removes the mark; replaceAll stores the reconciled progress of a game; discardAll empties the guest's results of a game once they moved to an account. bestOf answers only where hasBest.

- **Operations:** `+hasBest(owner : ProgressOwner, gameId : String, levelId : String) : Future<bool>`, `+bestOf(owner : ProgressOwner, gameId : String, levelId : String) : Future<ProgressRecord>`, `+allOf(owner : ProgressOwner, gameId : String) : Future<List<ProgressRecord>>`, `+saveWhen(owner : ProgressOwner, record : ProgressRecord, replaces : bool Function(ProgressRecord)) : Future<bool>`, `+replaceAll(owner : ProgressOwner, gameId : String, records : List<ProgressRecord>) : Future<void>`, `+discardAll(owner : ProgressOwner, gameId : String) : Future<void>`, `+pendingGames(owner : ProgressOwner) : Future<List<String>>`, `+clearPending(owner : ProgressOwner, gameId : String) : Future<void>`

#### `ILevelRepository` — interface (output port)

application · `hexablock_application` · `ports/output` · Traces: FR-04, FR-14, NFR-02

Bundled and downloaded level definitions and the cursor of the last level sync. It decides nothing: the use cases merge the two catalogs with LevelCatalog (MD-12) and ask for the document of the header that won. syncCursor has no value before the first sync, and then the level gateway asks for every level.

- **Operations:** `+bundled(gameId : String) : Future<LevelCatalog>`, `+downloaded(gameId : String) : Future<LevelCatalog>`, `+documentOf(header : LevelHeader) : Future<String>`, `+store(levels : List<LevelDocument>) : Future<void>`, `+syncCursor() : Future<DateTime>`, `+keepSyncCursor(at : DateTime) : Future<void>`

#### `ISavedGameRepository` — interface (output port)

application · `hexablock_application` · `ports/output` · Traces: FR-11, FR-16, FR-19, NFR-02

One saved game per owner and variant, and the last game or level each owner played (Continue, FR-19): the guest and every account read and change only their own (ADR-0009 §6). load answers only where hasSaved, and lastPlayed only while hasLastPlayed.

- **Operations:** `+save(owner : ProgressOwner, game : SavedGame) : Future<void>`, `+hasSaved(owner : ProgressOwner, gameId : String) : Future<bool>`, `+load(owner : ProgressOwner, gameId : String) : Future<SavedGame>`, `+discard(owner : ProgressOwner, gameId : String) : Future<void>`, `+rememberLastPlayed(owner : ProgressOwner, game : LastPlayed) : Future<void>`, `+hasLastPlayed(owner : ProgressOwner) : Future<bool>`, `+lastPlayed(owner : ProgressOwner) : Future<LastPlayed>`

#### `IPreferencesRepository` — interface (output port)

application · `hexablock_application` · `ports/output` · Traces: FR-09, FR-10, FR-18, NFR-02

Stored preferences. load answers only while hasStored (nothing is stored before the first launch ends).

- **Operations:** `+hasStored() : Future<bool>`, `+load() : Future<Preferences>`, `+save(preferences : Preferences) : Future<void>`

#### `ISessionStore` — interface (output port)

application · `hexablock_application` · `ports/output` · Traces: FR-11, NFR-06

Secure storage of the signed-in session (only the bearer token and what identifies it, ADR-0009 §1). current answers only while hasSession.

- **Operations:** `+hasSession() : Future<bool>`, `+current() : Future<AuthSession>`, `+keep(session : AuthSession) : Future<void>`, `+clear() : Future<void>`

#### `IProgressGateway` — interface (output port)

application · `hexablock_application` · `ports/output` · Traces: FR-12, FR-21, NFR-02

Remote progress, as the contract offers it: PUT /progress/sync for one game id, which answers the merged progress (openapi.yaml, MD-05), or that the token was refused (401).

- **Operations:** `+sync(gameId : String, local : List<ProgressRecord>, session : AuthSession) : Future<SyncAnswer> {exception ProgressRejected}`

#### `ILeaderboardGateway` — interface (output port)

application · `hexablock_application` · `ports/output` · Traces: FR-13, FR-22

Remote leaderboards: GET /leaderboards/{gameId} and /leaderboards/{gameId}/levels/{levelId}, paginated.

- **Operations:** `+fetch(gameId : String, levelId : String, limit : int, offset : int) : Future<List<LeaderboardEntry>> {exception RemoteError}`

#### `IAccountGateway` — interface (output port)

application · `hexablock_application` · `ports/output` · Traces: FR-11, FR-20

Remote accounts: POST /auth/register (email, username, password) and POST /auth/login (email, password).

- **Operations:** `+register(credentials : Credentials) : Future<AuthSession> {exception RemoteError}`, `+signIn(credentials : Credentials) : Future<AuthSession> {exception RemoteError}`

#### `ILevelGateway` — interface (output port)

application · `hexablock_application` · `ports/output` · Traces: FR-14, FR-23

Remote levels: GET /levels?updatedAfter=cursor (no cursor before the first sync), which answers the levels and the new cursor syncedAt.

- **Operations:** `+fetchSince(cursor : DateTime) : Future<LevelPage> {exception RemoteError}`

#### `IAudioOutput` — interface (output port)

application · `hexablock_application` · `ports/output` · Facade (facade interface) · Traces: FR-09, NFR-02

The audio device: applies the music and effects preferences. The interface of the audio Facade (assignment §3.3): the use cases see this and nothing of the players behind it. The sounds of a game reach the audio as an ISessionListener.

- **Operations:** `+applyPreferences(preferences : Preferences) : void`

#### `ISessionListener` — interface (output port)

application · `hexablock_application` · `ports/output` · Observer (observer) · Traces: C-06, FR-03, FR-09, MD-16

Output port of the game session (Martin, ch. 22: the use case calls an output boundary that the outer layer implements). GameSession sends it one update per change: the game screen redraws and plays its animations, whose moments reach the sound and the vibration (IMomentListener; assignment §3.3: UI and audio as observers).

- **Operations:** `+onSessionUpdated(update : SessionUpdate) : void`

#### `ISyncListener` — interface (output port)

application · `hexablock_application` · `ports/output` · Observer (observer) · Traces: FR-12, ADR-0009

Told when a sync ends, so that what shows the progress of the player reads it again.

- **Operations:** `+onSyncEnded() : void`

#### `IVariantPresenter<TMove, TState>` — interface (output port)

application · `hexablock_application` · `ports/output` · Strategy (strategy) · Traces: C-20, C-22, MD-02

Output port that one variant implements in layer 3, with two roles of Martin's ch. 23: controller (understands and toMove turn a neutral intent into the variant's move; toMove only where understands) and presenter (present turns a state into the neutral view of the game screen, with its TrayUse and hint keys; noticeOf turns the variant's own events into a Notice, since only the variant knows its event kinds). GameSession calls both, so they are one port (ISP: no client uses only one); GameSession is the Strategy context.

- **Operations:** `+understands(intent : PlayerIntent) : bool`, `+toMove(intent : PlayerIntent, state : TState) : TMove`, `+present(state : TState, phase : PhaseKind) : SessionView`, `+noticeOf(events : List<GameEvent>, state : TState) : Notice`, `+rowsFilledBy(state : TState, cells : List<List<int>>) : List<List<List<int>>>`

#### `IStateCodec<TState>` — interface (output port)

application · `hexablock_application` · `ports/output` · Traces: FR-16, NFR-05, MD-02

Output port: encodes a whole state, its piece source cursor included, as a saved-game payload and back. Every variant implements it in layer 3 (FR-16). decode refuses a payload it cannot read, such as one of an older format, with InvalidValueError, so ContinueGameUseCase discards it.

- **Operations:** `+encode(state : TState) : String`, `+decode(payload : String) : TState`

**Folder `variants`**

#### `IVariantModule` — interface (output port)

application · `hexablock_application` · `variants` · Traces: C-20, C-22, NFR-01, C-31, FR-17, FR-14, RANK-1

The extension contract of a variant, without type parameters (C-20); an output port, because the modules of layer 3 implement it. Each variant registers one. rulesKey is the text of How to play (FR-17). savesGames says whether resumeSession can be called (Lines and Merge). startSession receives a seed every variant may ignore (Fit has no randomness; Sort uses its level's, SORT-6). checkLevel runs the variant's level builder on a downloaded document (ADR-0009 §4); a variant without levels accepts none. isBetter is the variant's RANK-1 order, the same as its progress model's, for the sync to reconcile results without knowing the variant. Inside, a module builds its factory, assembles its typed engine and wraps it in a GameSession. A fifth variant adds a module; no use case and no screen changes.

- **Operations:** `+gameId() : String`, `+nameKey() : String`, `+rulesKey() : String`, `+hasLevels() : bool`, `+savesGames() : bool`, `+startSession(levelDocument : String, seed : int) : IPlayableSession`, `+resumeSession(saved : SavedGame, levelDocument : String) : IPlayableSession`, `+checkLevel(document : String) : bool`, `+isBetter(candidate : GameResult, best : GameResult) : bool`, `+headlineOf(records : List<GameResult>) : int`

#### `VariantRegistry` — class

application · `hexablock_application` · `variants` · Traces: C-20, C-22, NFR-01

The registered modules, keyed by game id. The composition root registers them; nothing switches on the variant.

- **Invariant:** one module per game id.
- **Attributes:** `-modules: Map<String, IVariantModule>`
- **Operations:** `+VariantRegistry()`, `+register(module : IVariantModule) : void {exception InvalidValueError}`, `+moduleFor(gameId : String) : IVariantModule`, `+all() : List<IVariantModule>`, `+has(gameId : String) : bool`
- **Relations:** aggregation `IVariantModule` [*] modules

#### `IPlayableSession` — interface (output port)

application · `hexablock_application` · `variants` · Adapter (target) · Traces: C-20, C-21, C-22, FR-03, FR-16

A running game seen without its types (Adapter: target): it takes neutral intents and gives a neutral view. The use cases tell it what to do and never take its parts: earnsResult, resultAt and beats delegate to its progress model (with the time of the timer, when it has one), undo and redo to its capabilities, hasMoves says whether the player made a move since it opened, undone or not, and canBeSaved whether save can be called (only when its variant saves games). levelId is empty for an endless game.

- **Operations:** `+view() : SessionView`, `+undo() : bool`, `+redo() : bool`, `+accepts(intent : PlayerIntent) : bool`, `+submit(intent : PlayerIntent) : bool`, `+pause() : void`, `+resume() : void`, `+addListener(listener : ISessionListener) : void`, `+rowsFilledBy(cells : List<List<int>>) : List<List<List<int>>>`
- **Relations:** generalization `ISavableSession`; generalization `IScoredSession`

#### `IScoredSession` — interface (output port)

application · `hexablock_application` · `variants` · Traces: C-20, C-21, C-22, FR-03, FR-16

A part of a running game for the callers that need only it.

- **Operations:** `+earnsResult() : bool`, `+resultAt(at : DateTime) : GameResult`, `+beats(best : GameResult) : bool`, `+end() : GameEnd`
- **Relations:** generalization `ISessionIdentity`

#### `ISavableSession` — interface (output port)

application · `hexablock_application` · `variants` · Traces: C-20, C-21, C-22, FR-03, FR-16

A part of a running game for the callers that need only it.

- **Operations:** `+isOver() : bool`, `+hasMoves() : bool`, `+canBeSaved() : bool`, `+save() : SavedGame`
- **Relations:** generalization `ISessionIdentity`

#### `ISessionIdentity` — interface (output port)

application · `hexablock_application` · `variants` · Traces: C-20, C-21, C-22, FR-03, FR-16

A part of a running game for the callers that need only it.

- **Operations:** `+gameId() : String`, `+levelId() : String`

**Folder `session`**

#### `GameSession<TCell, TMove, TState>` — class

application · `hexablock_application` · `session` · Adapter (adapter), Strategy (context), Observer (concrete observer), Observer (concrete subject) · Traces: C-20, C-22, C-06, FR-03, FR-16, FIT-3, FIT-6, MD-02, MD-22

The session of one typed game, in the use-case layer (MD-02), written once for every variant. It adapts GameEngine<TCell, TMove, TState> to the untyped IPlayableSession: the presenter turns intents into moves (only those it understands) and states into views; after each change it sends every listener a SessionUpdate with one effect per event (kind and the positions of its cells, never the class), plus one for an applied move, one for an undo or redo, one for a rejection and one for the end of the game. The application rules of a running game live here: the outcome adds the timer's seconds when the game is timed (FIT-3); the progress model, of which it is the Strategy context, decides earnsResult, resultAt and beats; undo and redo go through the CapabilitySet; the view hides the board while paused when the variant asks (CapabilitySet.hidesBoardWhilePaused(), FIT-6, MD-22); canBeSaved is true when its variant gave it a codec (Lines, Merge), and save encodes the state with it.

- **Attributes:** `-gameId: String`, `-levelId: String`, `-capabilities: CapabilitySet`, `-progressModel: IProgressModel`, `-engine: GameEngine<TCell, TMove, TState>`, `-presenter: IVariantPresenter<TMove, TState>`, `-codec: IStateCodec<TState>`, `-listeners: List<ISessionListener>`, `-hasMoves: bool`, `-levelNumber: int`
- **Operations:** `+GameSession(gameId : String, levelId : String, engine : GameEngine<TCell, TMove, TState>, capabilities : CapabilitySet, progressModel : IProgressModel, presenter : IVariantPresenter<TMove, TState>, codec : IStateCodec<TState>, levelNumber : int)`, `+gameId() : String`, `+levelId() : String`, `+view() : SessionView`, `+isOver() : bool`, `+hasMoves() : bool`, `+canBeSaved() : bool`, `+earnsResult() : bool`, `+resultAt(at : DateTime) : GameResult`, `+beats(best : GameResult) : bool`, `+undo() : bool`, `+redo() : bool`, `+accepts(intent : PlayerIntent) : bool`, `+submit(intent : PlayerIntent) : bool`, `+pause() : void`, `+resume() : void`, `+save() : SavedGame`, `+addListener(listener : ISessionListener) : void`, `+onStateChanged(change : StateChange<TState>) : void`, `-outcome() : GameOutcome`, `+rowsFilledBy(cells : List<List<int>>) : List<List<List<int>>>`, `+end() : GameEnd`
- **Relations:** realization `IPlayableSession`; realization `IStateListener`; association `GameEngine` [1] engine; association `IVariantPresenter` [1] presenter; association `IStateCodec` codec; association `CapabilitySet` [1] capabilities; association `IProgressModel` [1] progressModel; association `ISessionListener` [*] listeners; association `SessionUpdate` (creates)

#### `PlayerIntent` — request model

application · `hexablock_application` · `session` · Traces: C-20, C-22, FR-03, FR-51, FR-32, FR-41, FR-61, FR-42

What the player did on screen, independent of the variant (a request model, Martin, ch. 22): tap a cell, drop a tray piece on a cell (Lines, Fit, Sort), swipe (Merge), rotate a piece (Fit) or lift a placed piece (Fit). A cell is the numbers of its position, as the renderer reads it; the presenter builds the Coordinate. slot is the tray position the screen got in PieceView.slot (the same name as LinesMove.slot). Each variant's presenter turns it into its move when it understands the gesture, so a new gesture does not break the other variants (MD-17).

- **Invariant:** Each named constructor takes the values of its gesture: tap and lift a cell, drop a tray slot and a cell, swipe a direction, rotate a tray slot; a slot or a direction below 0 raises InvalidValueError. The values a gesture does not use are 0 and an empty cell, and no presenter reads them.
- **Attributes:** `-gesture: Gesture`, `-cell: List<int>`, `-slot: int`, `-direction: int`, `-steps: int`
- **Operations:** `static +tap(cell : List<int>) : PlayerIntent`, `static +drop(slot : int, cell : List<int>) : PlayerIntent {exception InvalidValueError}`, `static +swipe(direction : int) : PlayerIntent {exception InvalidValueError}`, `static +rotate(slot : int, steps : int) : PlayerIntent {exception InvalidValueError}`, `static +lift(cell : List<int>) : PlayerIntent`, `+gesture() : Gesture`, `+cell() : List<int>`, `+slot() : int`, `+direction() : int`, `+steps() : int`

#### `Gesture` — enum

application · `hexablock_application` · `session` · Traces: C-20, C-22, FR-03, FR-51, FR-32, FR-41, FR-61, FR-42

The kinds of player intent: the closed set of gestures the game screen recognizes.

- **Literals:** `tap`, `drop`, `swipe`, `rotate`, `lift`

#### `SessionView` — response model

application · `hexablock_application` · `session` · Traces: C-20, C-22, FR-03, FIT-6, NFR-01

Everything the game screen draws, the same for every variant. boardHidden copies the rule of the variant (CapabilitySet.hidesBoardWhilePaused(), FIT-6) while paused; canUndo, canRedo and elapsedSeconds come from the capabilities. The screen only obeys. trayUse and hintKeys come from the presenter of the variant: how the tray is used (TrayUse) and the translation keys of the hint under the board, so the screen never infers them from the number of tray pieces.

- **Attributes:** `-board: BoardView`, `-tray: List<PieceView>`, `-stats: List<StatLine>`, `-phase: PhaseKind`, `-boardHidden: bool`, `-canUndo: bool`, `-canRedo: bool`, `-elapsedSeconds: int`, `-trayUse: TrayUse`, `-hintKeys: List<String>`, `-offersUndo: bool`, `-offersRedo: bool`, `-summary: ResultSummary`, `-traySlots: int`, `-isTimeRunning: bool`, `-streak: int`, `-levelNumber: int`
- **Operations:** `+SessionView(board : BoardView, tray : List<PieceView>, stats : List<StatLine>, phase : PhaseKind, boardHidden : bool, canUndo : bool, canRedo : bool, elapsedSeconds : int, trayUse : TrayUse, hintKeys : List<String>, offersUndo : bool, offersRedo : bool, summary : ResultSummary, traySlots : int, isTimeRunning : bool, streak : int, levelNumber : int)`, `+board() : BoardView`, `+tray() : List<PieceView>`, `+traySlots() : int`, `+stats() : List<StatLine>`, `+phase() : PhaseKind`, `+boardHidden() : bool`, `+canUndo() : bool`, `+canRedo() : bool`, `+offersUndo() : bool`, `+offersRedo() : bool`, `+elapsedSeconds() : int`, `+isTimeRunning() : bool`, `+trayUse() : TrayUse`, `+hintKeys() : List<String>`, `+summary() : ResultSummary`, `+streak() : int`, `+levelNumber() : int`
- **Relations:** composition `BoardView` [1] board; composition `PieceView` [*] tray

#### `BoardView` — response model

application · `hexablock_application` · `session` · Traces: C-20, ADR-0004

The board to draw: one view per cell. The renderer is the one of the board's topology, so the view carries no topology (AM-66).

- **Attributes:** `-cells: List<CellView>`
- **Operations:** `+BoardView(cells : List<CellView>)`, `+cells() : List<CellView>`
- **Relations:** composition `CellView` [*] cells

#### `CellView` — response model

application · `hexablock_application` · `session` · Traces: C-20, C-31, FR-18

One cell to draw: its position (the numbers of its Coordinate, read by the renderer of the same topology), its fills bottom to top as palette keys (a TileColor name, a tile value, a piece id), a label (a tile value; empty when the cell shows none) and marks: keys for what a variant shows on a cell besides its content, such as an obstacle of a fifth variant (NFR-01: a fifth variant adds a key and a symbol, not a field of this class). The renderer maps keys to colors and symbols.

- **Attributes:** `-position: List<int>`, `-fills: List<String>`, `-label: String`, `-marks: List<String>`
- **Operations:** `+CellView(position : List<int>, fills : List<String>, label : String, marks : List<String>)`, `+position() : List<int>`, `+fills() : List<String>`, `+label() : String`, `+marks() : List<String>`

#### `PieceView` — response model

application · `hexablock_application` · `session` · Traces: C-20

A tray piece to draw: its slot, which the drop and rotate intents send back (PlayerIntent.drop, PlayerIntent.rotate), the positions of its cells, its palette key and, for a Hexa Sort stack, the palette keys of the layers of its cell, bottom first; fills() answers the layers, or the palette key when it has none, so the renderer draws a tray piece as it draws a board cell.

- **Attributes:** `-slot: int`, `-cells: List<List<int>>`, `-fill: String`, `-isPlaced: bool`, `-canRotate: bool`, `-layers: List<String>`
- **Operations:** `+PieceView(slot : int, cells : List<List<int>>, fill : String, isPlaced : bool, canRotate : bool, layers : List<String>)`, `+slot() : int`, `+cells() : List<List<int>>`, `+fill() : String`, `+isPlaced() : bool`, `+canRotate() : bool`, `+fills() : List<String>`

#### `SessionUpdate` — response model

application · `hexablock_application` · `session` · Traces: FR-09, C-19c, C-20

What a session sends after each change: the new view (with its phase), one effect per event (kind and positions, for sound and animation), the translation key of a rejected move (empty otherwise) and the Notice of the variant for that change (IVariantPresenter.noticeOf; an empty key otherwise).

- **Attributes:** `-view: SessionView`, `-effects: List<Effect>`, `-rejection: String`, `-notice: Notice`
- **Operations:** `+SessionUpdate(view : SessionView, effects : List<Effect>, rejection : String, notice : Notice)`, `+view() : SessionView`, `+effects() : List<Effect>`, `+rejection() : String`, `+notice() : Notice`
- **Relations:** association `SessionView` [1] view

#### `GameSummary` — response model

application · `hexablock_application` · `session` · Traces: FR-01, FR-08, FR-19, FR-17

One card of the game selector: the game, its name and the key of its rules (How to play, FR-17), whether it has levels, its best as statistics (key → value, P-1: the high score of an endless game, the stars earned across a level game; read only where hasBest), whether a saved game exists and whether it is the last one played (Continue, FR-19). Primitives only: no domain object leaves the use cases (Martin, ch. 22).

- **Attributes:** `-gameId: String`, `-nameKey: String`, `-rulesKey: String`, `-hasLevels: bool`, `-hasBest: bool`, `-headline: int`, `-hasSavedGame: bool`, `-isLastPlayed: bool`, `-savedLevelId: String`
- **Operations:** `+GameSummary(gameId : String, nameKey : String, rulesKey : String, hasLevels : bool, hasBest : bool, headline : int, hasSavedGame : bool, isLastPlayed : bool, savedLevelId : String)`, `+gameId() : String`, `+nameKey() : String`, `+rulesKey() : String`, `+hasLevels() : bool`, `+hasBest() : bool`, `+headline() : int`, `+hasSavedGame() : bool`, `+isLastPlayed() : bool`, `+savedLevelId() : String`

#### `MoveResult` — response model

application · `hexablock_application` · `session` · Traces: FR-03, FR-06, FR-07, FR-08

The answer of one move, for the game screen: whether the game is over (isOver(): end is not ongoing) and, when it is, how it ended for the victory or defeat panel: the statistics of the result (key → value; the screen shows each with the label of its key, so a new kind of result needs a label, not a field, P-1), whether it is a new best, and the next level when there is one (hasNextLevel, FR-06). Primitives and an enum only (Martin, ch. 22).

- **Attributes:** `-end: GameEnd`, `-stats: Map<String, int>`, `-isNewBest: bool`, `-nextLevelId: String`
- **Operations:** `+MoveResult(end : GameEnd, stats : Map<String, int>, isNewBest : bool, nextLevelId : String)`, `static +ongoing() : MoveResult`, `+isOver() : bool`, `+end() : GameEnd`, `+stats() : Map<String, int>`, `+isNewBest() : bool`, `+hasNextLevel() : bool`, `+nextLevelId() : String`

#### `StartResult` — response model

application · `hexablock_application` · `session` · Traces: FR-02, FR-03, LEVEL-1, FR-06, FR-19

The answer of a use case that opens a game (start, continue, retry, next level): whether the level asked for is still locked (LEVEL-1) and, when it is not, the game and the level that actually started (levelId empty for an endless game; FR-19) and the first view of the game. The view model shows the game and level of the answer, never the ones it asked for. A locked level is a state of the player's progress, not an invalid value, so it is an answer and never an InvalidValueError (decision of 2026-12-02). newBest has the statistics of the saved game it replaced when they are a new best (RANK-4), and is empty otherwise. gameId, levelId and view are read only when isLocked is false; a locked answer starts no session. Primitives and response models only (Martin, ch. 22).

- **Attributes:** `-isLocked: bool`, `-gameId: String`, `-levelId: String`, `-view: SessionView`, `-newBest: Map<String, int>`
- **Operations:** `static +locked() : StartResult`, `static +started(gameId : String, levelId : String, view : SessionView, newBest : Map<String, int>) : StartResult`, `+isLocked() : bool`, `+gameId() : String`, `+levelId() : String`, `+view() : SessionView`, `+newBest() : Map<String, int>`
- **Relations:** composition `SessionView` [1] view

#### `LevelSummary` — response model

application · `hexablock_application` · `session` · Traces: FR-02, LEVEL-1, C-22

One level of the level selector: its id, number and difficulty, whether it is unlocked (LEVEL-1) and the statistics of its best result (key → value, P-1; read only where hasBest). Primitives only (Martin, ch. 22).

- **Attributes:** `-levelId: String`, `-number: int`, `-difficulty: int`, `-unlocked: bool`, `-hasBest: bool`, `-best: Map<String, int>`, `-hasSavedGame: bool`
- **Operations:** `+LevelSummary(levelId : String, number : int, difficulty : int, unlocked : bool, hasBest : bool, best : Map<String, int>, hasSavedGame : bool)`, `+levelId() : String`, `+number() : int`, `+difficulty() : int`, `+unlocked() : bool`, `+hasBest() : bool`, `+best() : Map<String, int>`, `+hasSavedGame() : bool`

#### `LeaderboardEntry` — response model

application · `hexablock_application` · `session` · Traces: FR-13, RANK-1, RANK-2, RANK-3

One row of a leaderboard, with the fields of the contract: score (endless games), or stars, levels completed, moves and seconds (level games). In the board of all the levels of a game, stars, moves and seconds are the sums over the completed levels (totalStars… in the contract): the column the screen shows is the same, so the mapper translates the names. A value a board does not give is 0.

- **Invariant:** rank >= 1.
- **Attributes:** `-rank: int`, `-userId: String`, `-username: String`, `-score: int`, `-stars: int`, `-levelsCompleted: int`, `-moves: int`, `-seconds: int`, `-achievedAt: DateTime`, `-isMine: bool`
- **Operations:** `+LeaderboardEntry(rank : int, userId : String, username : String, score : int, stars : int, levelsCompleted : int, moves : int, seconds : int, achievedAt : DateTime, isMine : bool) {exception InvalidValueError}`, `+rank() : int`, `+userId() : String`, `+username() : String`, `+score() : int`, `+stars() : int`, `+levelsCompleted() : int`, `+moves() : int`, `+seconds() : int`, `+achievedAt() : DateTime`, `+isMine() : bool`, `+markedMine(mine : bool) : LeaderboardEntry`

#### `Credentials` — request model

application · `hexablock_application` · `session` · Traces: FR-11, NFR-06

What the player types to register (email, username, password) or to sign in (email, password). The password is never logged or stored.

- **Invariant:** email has one @ and a dot after it; 12 <= password length <= 128, with no composition rules (NFR-06b); username matches ^[A-Za-z0-9_]{3,30}$ when present (openapi.yaml).
- **Attributes:** `-email: String`, `-password: String`, `-username: String`
- **Operations:** `static +forSignIn(email : String, password : String) : Credentials {exception InvalidValueError}`, `static +forRegistration(email : String, username : String, password : String) : Credentials {exception InvalidValueError}`, `+email() : String`, `+password() : String`, `+username() : String`

#### `AuthSession` — class

application · `hexablock_application` · `session` · Traces: FR-11, FR-20, NFR-06

A signed-in session: the user, the bearer token the API issued and when it expires. owner() is the account whose local progress it owns (ADR-0009 §5). Only layer 2 and the gateways see it; the screens get an AccountView.

- **Invariant:** accessToken non-empty.
- **Attributes:** `-userId: String`, `-username: String`, `-accessToken: String`, `-expiresAt: DateTime`
- **Operations:** `+AuthSession(userId : String, username : String, accessToken : String, expiresAt : DateTime) {exception InvalidValueError}`, `+userId() : String`, `+username() : String`, `+accessToken() : String`, `+expiresAt() : DateTime`, `+isValidAt(now : DateTime) : bool`, `+owner() : ProgressOwner`

#### `AccountView` — response model

application · `hexablock_application` · `session` · Traces: FR-11, NFR-06

The account as the account screen shows it: signed in or not and the username (empty when signed out). The token stays in layer 2.

- **Attributes:** `-isSignedIn: bool`, `-username: String`
- **Operations:** `+AccountView(isSignedIn : bool, username : String)`, `static +signedOut() : AccountView`, `+isSignedIn() : bool`, `+username() : String`

#### `ProgressOwner` — class

application · `hexablock_application` · `session` · Traces: FR-08, FR-11, FR-15

Who owns a local result: the guest or one account (ADR-0009 §5), so accounts sharing a device never mix their progress. It exists for that rule, not to wrap the id: the repository keys progress by it and compares two owners (==). userId() answers only for an account (not isGuest()).

- **Invariant:** an account has a non-empty user id (check user-id).
- **Attributes:** `-userId: String`
- **Operations:** `static +guest() : ProgressOwner`, `static +account(userId : String) : ProgressOwner {exception InvalidValueError}`, `+isGuest() : bool`, `+userId() : String`, `+operator ==(other : Object) : bool`, `+hashCode() : int`

#### `Language` — enum

application · `hexablock_application` · `session` · Traces: FR-10

The languages of the app.

- **Literals:** `es`, `en`

#### `ThemeChoice` — enum

application · `hexablock_application` · `session` · Traces: FR-18

The theme the player chose: light, dark, or as the system (D-8; the UI mockup D12 shows the three).

- **Literals:** `light`, `dark`, `system`

#### `Preferences` — class

application · `hexablock_application` · `session` · Traces: FR-09, FR-10, FR-17, FR-18

Sound, music, language, theme and tile-symbol preferences, and the games whose How to play the player has already seen, so it opens by itself only the first time (FR-17) (MD-11). Immutable: each with… answers a copy with one value changed. firstLaunch holds the rule of the first launch: the phone's language when it is Spanish or English, else Spanish; the theme as the system; music and effects on; symbols off; no How to play seen. Every combination of values is valid.

- **Attributes:** `-musicOn: bool`, `-effectsOn: bool`, `-language: Language`, `-theme: ThemeChoice`, `-tileSymbols: bool`, `-howToSeen: Set<String>`, `-hapticsOn: bool`
- **Operations:** `+Preferences(musicOn : bool, effectsOn : bool, language : Language, theme : ThemeChoice, tileSymbols : bool, howToSeen : Set<String>, hapticsOn : bool)`, `static +firstLaunch(deviceLanguage : String) : Preferences`, `+musicOn() : bool`, `+effectsOn() : bool`, `+hapticsOn() : bool`, `+language() : Language`, `+theme() : ThemeChoice`, `+tileSymbols() : bool`, `+howToSeen() : Set<String>`, `+hasSeenHowTo(gameId : String) : bool`, `+withHowToSeen(gameId : String) : Preferences`, `+withMusic(on : bool) : Preferences`, `+withEffects(on : bool) : Preferences`, `+withHaptics(on : bool) : Preferences`, `+withLanguage(language : Language) : Preferences`, `+withTheme(theme : ThemeChoice) : Preferences`, `+withTileSymbols(on : bool) : Preferences`

#### `SyncStatus` — enum

application · `hexablock_application` · `session` · Traces: FR-15, FR-12

What the last sync achieved, for the indicator of ADR-0009 §1: everything synced, results still pending, or no network.

- **Literals:** `synced`, `pending`, `offline`

#### `EffectKind` — enum

application · `hexablock_application` · `session` · Traces: FR-07

The names of the effects a session reports.

- **Literals:** `moveApplied`, `moveRejected`, `stateRestored`, `gameWon`, `gameLost`, `linesCleared`, `tilesSlid`, `targetReached`, `stackTransferred`
- **Attributes:** `-id: String`
- **Operations:** `+id() : String`
- **Relations:** association `LinesCleared` (uses); association `TilesSlid` (uses); association `TargetReached` (uses); association `StackTransferred` (uses)

#### `FigureShape` — enum

application · `hexablock_application` · `session` · Traces: C-20, FR-03

How the game screen draws one figure of the HUD (spec 6.3): as text, as the points that count up, against a goal with segments, as three stars still in play, as the clock, or as the best score. The presenter of each variant picks it, so the screen never asks which game it shows.

- **Literals:** `plain`, `score`, `goal`, `stars`, `clock`, `best`

#### `TrayUse` — enum

application · `hexablock_application` · `session` · Traces: C-20, NFR-01, FR-32, FR-41, FR-42, FR-51, FR-61

How the player uses the tray of a variant, which the game screen obeys without naming the variant: none (no tray, Merge), pick (pick a piece, then a cell; Lines, Sort), pickAndRotate (pick, and a picked piece turns; Fit) and given (the piece is given and a tap on a cell plays it; no variant uses it since the Sort tray offers three stacks).

- **Literals:** `none`, `pick`, `pickAndRotate`, `given`

#### `RemoteErrorKind` — enum

application · `hexablock_application` · `session` · Traces: FR-11, FR-15, FR-25

Categories of remote API and transport failures translated into domain outcomes.

- **Literals:** `offline`, `timeout`, `unauthorized`, `invalidCredentials`, `emailTaken`, `usernameTaken`, `validation`, `notFound`, `conflict`, `tooManyRequests`, `server`

#### `RemoteError` — error

application · `hexablock_application` · `session` · Traces: FR-11, FR-15, FR-25, ADR-0009

Application error raised by remote gateways when an API call returns an FR-25 error envelope or fails at the transport layer.

- **Attributes:** `-kind: RemoteErrorKind`, `-code: String`, `-message: String`, `-details: List<RemoteErrorDetail>`
- **Operations:** `+RemoteError(kind : RemoteErrorKind, code : String, message : String, details : List<RemoteErrorDetail>)`, `+kind() : RemoteErrorKind`, `+code() : String`, `+message() : String`, `+details() : List<RemoteErrorDetail>`, `+isUnreachable() : bool`

#### `ProgressRejected` — error

application · `hexablock_application` · `session` · Traces: FR-11, FR-15, FR-25, ADR-0009

The server refused these entries of an upload for good.

- **Attributes:** `-levelIds: Set<String>`
- **Operations:** `+ProgressRejected(levelIds : Set<String>)`, `+levelIds() : Set<String>`

### Interface adapters, generic (`hexablock_adapters`)

**Folder `levels`**

#### `LevelDto` — dto

adapters · `hexablock_adapters` · `levels` · Traces: FR-04, FR-14, FR-23

A level document in the API level format, parsed. Primitives only.

- **Attributes:** `-levelId: String`, `-gameId: String`, `-number: int`, `-version: int`, `-difficulty: int`, `-topology: String`, `-board: Map<String, Object>`, `-payload: Map<String, Object>`
- **Operations:** `+LevelDto(levelId : String, gameId : String, number : int, version : int, difficulty : int, topology : String, board : Map<String, Object>, payload : Map<String, Object>)`, `+levelId() : String`, `+gameId() : String`, `+number() : int`, `+version() : int`, `+difficulty() : int`, `+topology() : String`, `+board() : Map<String, Object>`, `+payload() : Map<String, Object>`

#### `LevelMapper` — mapper

adapters · `hexablock_adapters` · `levels` · Traces: FR-04, FR-14

Level document (JSON) → LevelDto → LevelHeader. The variant level mappers start from parse.

- **Operations:** `+LevelMapper()`, `+parse(document : String) : LevelDto`, `+toHeader(dto : LevelDto) : LevelHeader`
- **Relations:** association `LevelDto` (creates); association `LevelHeader` (creates); association `JsonFields` [1] (reads)

#### `IAssetReader` — interface (output port)

adapters · `hexablock_adapters` · `levels` · Traces: FR-04, NFR-02

Output port declared in layer 3: reads a bundled text asset (readText) and lists the assets bundled in a folder (pathsIn), so the level files and the Lines catalog are found from data. The Flutter app implements it, so this package does not import Flutter (the technique D-4 applies to the repositories).

- **Operations:** `+readText(path : String) : Future<String>`, `+pathsIn(folder : String) : Future<List<String>>`

#### `DriftLevelRepository` — class

adapters · `hexablock_adapters` · `levels` · Adapter (adapter) · Traces: FR-04, FR-14, FR-15, NFR-02, ADR-0007, NFR-01, C-31

Bundled level assets (through IAssetReader) and downloaded definitions in the drift database (ADR-0007), with the sync cursor. The bundled levels of a game are every .json asset in <levelsFolder>/<gameId>/ (IAssetReader.pathsIn; assets/levels unless the composition root says otherwise), so a new level file or a new level game needs no change here and the repository names no variant. It returns both catalogs and decides nothing (MD-12). Adapter of AppDatabase to ILevelRepository.

- **Attributes:** `-assets: IAssetReader`, `-database: AppDatabase`, `-mapper: LevelMapper`, `-levelsFolder: String`
- **Operations:** `+DriftLevelRepository(assets : IAssetReader, database : AppDatabase, mapper : LevelMapper, levelsFolder : String)`, `+bundled(gameId : String) : Future<LevelCatalog>`, `+downloaded(gameId : String) : Future<LevelCatalog>`, `+documentOf(header : LevelHeader) : Future<String>`, `+store(levels : List<LevelDocument>) : Future<void>`, `+syncCursor() : Future<DateTime>`, `+keepSyncCursor(at : DateTime) : Future<void>`
- **Relations:** realization `ILevelRepository`; association `IAssetReader` [1] assets; association `LevelMapper` [1] mapper; association `AppDatabase` [1] database

#### `JsonFields` — class

adapters · `hexablock_adapters` · `levels` · Traces: FR-35, ADR-0012

Typed reading of one decoded JSON object of a level or catalog file. Each query returns the field of its type or throws Dart's FormatException naming the field by its path (board.cells[3]), so the mappers report where a file is wrong; object and objects return the nested objects with their path. It knows no game: LevelMapper, FitLevelMapper, SortLevelMapper and AssetLinesCatalog read their fields through it.

- **Attributes:** `-json: Map<String, Object>`, `-path: String`
- **Operations:** `+JsonFields(json : Map<String, Object>, path : String)`, `+string(key : String) : String`, `+integer(key : String) : int`, `+object(key : String) : JsonFields`, `+list(key : String) : List<Object>`, `+objects(key : String) : List<JsonFields>`, `+strings(key : String) : List<String>`, `+integers(key : String) : List<int>`, `+integerLists(key : String) : List<List<int>>`, `+json() : Map<String, Object>`

**Folder `persistence`**

#### `DriftProgressRepository` — class

adapters · `hexablock_adapters` · `persistence` · Adapter (adapter) · Traces: FR-08, NFR-02, ADR-0007

Progress per owner, game and level, and the pending-sync marks, in the drift database (SQLite, ADR-0007, ADR-0009 §1). Adapter of AppDatabase to IProgressRepository. saveWhen reads, asks its caller whether the new result replaces the stored one and writes, in one transaction.

- **Attributes:** `-database: AppDatabase`, `-mapper: ProgressRowMapper`
- **Operations:** `+DriftProgressRepository(database : AppDatabase, mapper : ProgressRowMapper)`, `+hasBest(owner : ProgressOwner, gameId : String, levelId : String) : Future<bool>`, `+bestOf(owner : ProgressOwner, gameId : String, levelId : String) : Future<ProgressRecord>`, `+allOf(owner : ProgressOwner, gameId : String) : Future<List<ProgressRecord>>`, `+saveWhen(owner : ProgressOwner, record : ProgressRecord, replaces : bool Function(ProgressRecord)) : Future<bool>`, `+replaceAll(owner : ProgressOwner, gameId : String, records : List<ProgressRecord>) : Future<void>`, `+discardAll(owner : ProgressOwner, gameId : String) : Future<void>`, `+pendingGames(owner : ProgressOwner) : Future<List<String>>`, `+clearPending(owner : ProgressOwner, gameId : String) : Future<void>`
- **Relations:** realization `IProgressRepository`; association `ProgressRowMapper` [1] mapper; association `AppDatabase` [1] database

#### `DriftSavedGameRepository` — class

adapters · `hexablock_adapters` · `persistence` · Adapter (adapter) · Traces: FR-16, FR-19, NFR-02, ADR-0007

Saved games and the last game played in the drift database, keyed by owner like the progress rows (ADR-0009 §6). Adapter of AppDatabase to ISavedGameRepository.

- **Attributes:** `-database: AppDatabase`
- **Operations:** `+DriftSavedGameRepository(database : AppDatabase)`, `+save(owner : ProgressOwner, game : SavedGame) : Future<void>`, `+hasSaved(owner : ProgressOwner, gameId : String) : Future<bool>`, `+load(owner : ProgressOwner, gameId : String) : Future<SavedGame>`, `+discard(owner : ProgressOwner, gameId : String) : Future<void>`, `+rememberLastPlayed(owner : ProgressOwner, game : LastPlayed) : Future<void>`, `+hasLastPlayed(owner : ProgressOwner) : Future<bool>`, `+lastPlayed(owner : ProgressOwner) : Future<LastPlayed>`
- **Relations:** realization `ISavedGameRepository`; association `AppDatabase` [1] database

#### `ProgressRowMapper` — mapper

adapters · `hexablock_adapters` · `persistence` · Traces: FR-08, FR-15, NFR-02

ProgressRecord of an owner ⇄ ProgressDto, a row of the progress table. One reason to change: the database schema (AM-81). toRecord checks the result it reads like the progress models do.

- **Operations:** `+ProgressRowMapper()`, `+toDto(owner : ProgressOwner, record : ProgressRecord) : ProgressDto`, `+toRecord(dto : ProgressDto) : ProgressRecord {exception InvalidValueError}`, `static +ownerKey(owner : ProgressOwner) : String`
- **Relations:** association `ProgressDto` (creates)

#### `ProgressDto` — dto

adapters · `hexablock_adapters` · `persistence` · Traces: FR-08, FR-15

A progress row with primitives: the owner (empty for the guest), the game, the level (empty for an endless game), the statistics of the result as JSON text (key → value, P-1) and when it was reached.

- **Attributes:** `-ownerId: String`, `-gameId: String`, `-levelId: String`, `-stats: String`, `-achievedAt: String`
- **Operations:** `+ProgressDto(ownerId : String, gameId : String, levelId : String, stats : String, achievedAt : String)`, `+ownerId() : String`, `+gameId() : String`, `+levelId() : String`, `+stats() : String`, `+achievedAt() : String`

#### `AppDatabase` — class

adapters · `hexablock_adapters` · `persistence` · Adapter (adaptee) · Traces: ADR-0007, FR-08, FR-14, FR-16, C-24

The drift database (ADR-0007), in plain Dart: it receives a QueryExecutor, so the integration tests pass NativeDatabase.memory() (C-24a) and the app the native opener of drift_flutter. Its tables are the progress (by owner, game and level), the pending-sync marks (by owner and game), the downloaded levels (by level id and version), the level sync cursor, the saved games (by owner and game) and the last game played (by owner; ADR-0009 §1 and §6). schemaVersion is drift's migration number. The adaptee of the three drift repositories.

- **Operations:** `+AppDatabase(executor : QueryExecutor)`, `+schemaVersion() : int`

#### `IKeyValueStore` — interface (output port)

adapters · `hexablock_adapters` · `persistence` · Traces: ADR-0007, ADR-0012, NFR-02

Output port declared in layer 3 (ADR-0012): a small key-value store. The preferences plugin implements it in layer 4, so the repository stays in layer 3 and in plain Dart (the technique of IAssetReader). read answers only where contains.

- **Operations:** `+contains(key : String) : Future<bool>`, `+read(key : String) : Future<String>`, `+write(key : String, value : String) : Future<void>`

#### `KeyValuePreferencesRepository` — class

adapters · `hexablock_adapters` · `persistence` · Adapter (adapter) · Traces: FR-09, FR-10, FR-18, ADR-0007, ADR-0012

The repository of the preferences in layer 3 (assignment §3.4: the implementations of the repositories are interface adapters; ADR-0012): it maps Preferences to keys of an IKeyValueStore and back.

- **Attributes:** `-store: IKeyValueStore`
- **Operations:** `+KeyValuePreferencesRepository(store : IKeyValueStore)`, `+hasStored() : Future<bool>`, `+load() : Future<Preferences>`, `+save(preferences : Preferences) : Future<void>`
- **Relations:** realization `IPreferencesRepository`; association `IKeyValueStore` [1] store

#### `ISecureStorage` — interface (output port)

adapters · `hexablock_adapters` · `persistence` · Traces: ADR-0007, ADR-0012, NFR-06

Output port declared in layer 3 (ADR-0012): storage protected by the operating system. The secure-storage plugin implements it in layer 4. read answers only where contains.

- **Operations:** `+contains(key : String) : Future<bool>`, `+read(key : String) : Future<String>`, `+write(key : String, value : String) : Future<void>`, `+delete(key : String) : Future<void>`

#### `SecureSessionStore` — class

adapters · `hexablock_adapters` · `persistence` · Adapter (adapter) · Traces: FR-11, NFR-06, ADR-0007, ADR-0012

The signed-in session in secure storage, in layer 3 (ADR-0012): only the token and what identifies its user (ADR-0009 §1), written to and read from an ISecureStorage.

- **Attributes:** `-storage: ISecureStorage`
- **Operations:** `+SecureSessionStore(storage : ISecureStorage)`, `+hasSession() : Future<bool>`, `+current() : Future<AuthSession>`, `+keep(session : AuthSession) : Future<void>`, `+clear() : Future<void>`
- **Relations:** realization `ISessionStore`; association `ISecureStorage` [1] storage

**Folder `remote`**

#### `HttpProgressGateway` — class

adapters · `hexablock_adapters` · `remote` · Adapter (adapter) · Traces: FR-12, FR-21, NFR-02, MD-05

PUT /progress/sync with the bearer token; maps the SyncProgressRequest body and the GameProgress answer itself (each gateway maps its own resource of the contract, AM-81), and answers authorized false on 401. A request timeout above the cold start of the server (ADR-0009 §1).

- **Attributes:** `-client: IHttpClient`, `-baseUrl: Uri`, `-timeout: Duration`
- **Operations:** `+HttpProgressGateway(client : IHttpClient, baseUrl : Uri, timeout : Duration)`, `+sync(gameId : String, local : List<ProgressRecord>, session : AuthSession) : Future<SyncAnswer> {exception ProgressRejected}`
- **Relations:** realization `IProgressGateway`; association `IHttpClient` [1] client

#### `HttpLeaderboardGateway` — class

adapters · `hexablock_adapters` · `remote` · Adapter (adapter) · Traces: FR-13, FR-22, NFR-02, MD-05

GET /leaderboards/{gameId}[/levels/{levelId}]?limit&offset; maps each entry of the contract to a LeaderboardEntry.

- **Attributes:** `-client: IHttpClient`, `-baseUrl: Uri`, `-timeout: Duration`
- **Operations:** `+HttpLeaderboardGateway(client : IHttpClient, baseUrl : Uri, timeout : Duration)`, `+fetch(gameId : String, levelId : String, limit : int, offset : int) : Future<List<LeaderboardEntry>> {exception RemoteError}`
- **Relations:** realization `ILeaderboardGateway`; association `IHttpClient` [1] client

#### `HttpAccountGateway` — class

adapters · `hexablock_adapters` · `remote` · Adapter (adapter) · Traces: FR-11, FR-20, NFR-02, MD-05

POST /auth/register and /auth/login; maps AuthData (user, accessToken, expiresIn) to AuthSession.

- **Attributes:** `-client: IHttpClient`, `-baseUrl: Uri`, `-clock: IClock`, `-timeout: Duration`
- **Operations:** `+HttpAccountGateway(client : IHttpClient, baseUrl : Uri, clock : IClock, timeout : Duration)`, `+register(credentials : Credentials) : Future<AuthSession> {exception RemoteError}`, `+signIn(credentials : Credentials) : Future<AuthSession> {exception RemoteError}`
- **Relations:** realization `IAccountGateway`; association `IHttpClient` [1] client; association `IClock` [1] clock

#### `HttpLevelGateway` — class

adapters · `hexablock_adapters` · `remote` · Adapter (adapter) · Traces: FR-14, FR-23, NFR-02, MD-05

GET /levels?updatedAfter=cursor; reads each level document with LevelMapper (the same format as the bundled levels, so one mapper serves both) and returns data.syncedAt as the new cursor.

- **Attributes:** `-client: IHttpClient`, `-baseUrl: Uri`, `-mapper: LevelMapper`, `-timeout: Duration`
- **Operations:** `+HttpLevelGateway(client : IHttpClient, baseUrl : Uri, mapper : LevelMapper, timeout : Duration)`, `+fetchSince(cursor : DateTime) : Future<LevelPage> {exception RemoteError}`
- **Relations:** realization `ILevelGateway`; association `LevelMapper` [1] mapper; association `IHttpClient` [1] client

#### `HttpTransportFailure` — enum

adapters · `hexablock_adapters` · `remote` · Traces: FR-15, NFR-02, ADR-0009

Transport-level failure kind before an HTTP response arrives.

- **Literals:** `offline`, `timeout`

#### `HttpTransportException` — error

adapters · `hexablock_adapters` · `remote` · Traces: FR-15, NFR-02, ADR-0009

Raised by IHttpClient when connectivity is lost or the request times out.

- **Attributes:** `-failure: HttpTransportFailure`, `-message: String`
- **Operations:** `+HttpTransportException(failure : HttpTransportFailure, message : String)`, `+failure() : HttpTransportFailure`, `+message() : String`

#### `IHttpClient` — interface (output port)

adapters · `hexablock_adapters` · `remote` · Traces: NFR-02, C-23, ADR-0009

Layer-3 HTTP transport port so the remote gateways stay pure Dart and unit-testable with a fake client.

- **Operations:** `+send(request : HttpRequest) : Future<HttpResponse> {exception HttpTransportException}`

#### `PackageHttpClient` — class

adapters · `hexablock_adapters` · `remote` · Adapter (adapter) · Traces: NFR-02, ADR-0009

Adapter wrapping package:http Client behind IHttpClient with timeout and offline error translation.

- **Attributes:** `-client: Client`
- **Operations:** `+PackageHttpClient(client : Client)`, `+send(request : HttpRequest) : Future<HttpResponse> {exception HttpTransportException}`, `+close() : void`
- **Relations:** realization `IHttpClient`

**Folder `random`**

#### `Mulberry32` — class

adapters · `hexablock_adapters` · `random` · Traces: NFR-05, C-14, SORT-6, SORT-8, ADR-0011, MD-09, MD-10

Mulberry32 generator by Tommy Ettinger (2017, public domain, CC0), https://gist.github.com/tommyettinger/46a874533244883189143505d203312c: the implementation of IRandomSource, a technical detail kept out of the domain (ADR-0011, assignment §3.2). 32-bit state, increment 0x6D2B79F5, every operation masked to 32 bits because Dart integers are 64-bit. nextBelow rejects the biased tail. A test checks the shared test vector of docs/domain-model.md §9 (MD-10). The composition root creates one; seeded and atState answer new sources of the same algorithm.

- **Invariant:** 0 <= state <= 2^32 - 1.
- **Attributes:** `-state: int`
- **Operations:** `+Mulberry32(state : int) {exception InvalidValueError}`, `+state() : int`, `+next() : Draw<int>`, `+nextBelow(bound : int) : Draw<int>`, `+seeded(seed : int) : IRandomSource`, `+atState(state : int) : IRandomSource`
- **Relations:** realization `IRandomSource`

**Folder `presentation`**

#### `ViewModel` — abstract, viewmodel

adapters · `hexablock_adapters` · `presentation` · Observer (subject) · Traces: ADR-0007, C-06, C-25

The base of every view model (ADR-0007: the Flutter widgets listen to them): the third level of Observer, after the engine and the game session. A screen registers a listener; the view model calls notifyListeners after its state changes, and the screen redraws.

- **Attributes:** `-listeners: List<void Function()>`
- **Operations:** `+addListener(listener : void Function()) : void`, `+removeListener(listener : void Function()) : void`, `+notifyListeners() : void`

#### `HomeViewModel` — viewmodel

adapters · `hexablock_adapters` · `presentation` · Observer (concrete subject) · Traces: FR-01, FR-15, FR-19

The home screen: the game cards, Continue (shown when a card is the last played, canContinue), and the sync indicator. load lists the games and, unless triggerSync is false, starts a sync in the background (ADR-0009 §1); updateSyncStatus receives the status of the syncs that SyncController starts. Continue navigates to the game screen, whose view model continues the game.

- **Attributes:** `-listGames: IListGamesUseCase`, `-sync: ISyncWithServerUseCase`, `-games: List<GameSummary>`, `-syncStatus: SyncStatus`, `-getAccount: IGetAccountUseCase`, `-account: AccountView`, `-isSyncing: bool`
- **Operations:** `+HomeViewModel(listGames : IListGamesUseCase, sync : ISyncWithServerUseCase, getAccount : IGetAccountUseCase)`, `+games() : List<GameSummary>`, `+canContinue() : bool`, `+syncStatus() : SyncStatus`, `+load(triggerSync : bool) : Future<void>`, `+account() : AccountView`, `+isSyncing() : bool`, `+lastPlayed() : GameSummary`, `+syncNow() : Future<SyncStatus>`, `+updateSyncStatus(status : SyncStatus) : void`
- **Relations:** generalization `ViewModel`; association `IListGamesUseCase` [1] listGames; association `ISyncWithServerUseCase` [1] sync; association `IGetAccountUseCase` [1] getAccount

#### `LevelSelectViewModel` — viewmodel

adapters · `hexablock_adapters` · `presentation` · Observer (concrete subject) · Traces: FR-02

Levels of a level-based game with progress and locks.

- **Attributes:** `-listLevels: IListLevelsUseCase`, `-levels: List<LevelSummary>`, `-loading: bool`, `-gameId: String`, `-selected: int`, `-picked: bool`
- **Operations:** `+LevelSelectViewModel(listLevels : IListLevelsUseCase)`, `+levels() : List<LevelSummary>`, `+load(gameId : String) : Future<void>`, `+savedLevel() : LevelSummary`, `+refresh() : Future<void>`, `+isLoading() : bool`, `+selectedLevel() : LevelSummary`, `+completedCount() : int`, `+earnedStars() : int`, `+select(number : int) : void`
- **Relations:** generalization `ViewModel`; association `IListLevelsUseCase` [1] listLevels

#### `GameViewModel` — viewmodel

adapters · `hexablock_adapters` · `presentation` · Observer (concrete observer), Observer (concrete subject) · Traces: FR-03, FR-06, FR-07, C-21, C-22, FR-09

The game screen and its victory and defeat panels for any variant: the view the session sends (as an ISessionListener, the output boundary it passes to start, continueGame, retry and playNextLevel), which buttons to show (canUndo, canRedo and the timer come in the view), and the MoveResult of the last move, with retry, next level (only when hasNextLevel) and leave. It forwards every gesture to a use case and decides no rule (the board hidden while paused comes in the view, MD-22). When a start, retry or next level answers a locked level (StartResult.isLocked()), the operation answers false and isLocked is true, and the screen returns to the level selector. The game and level it shows are the ones each StartResult names (StartResult.gameId(), StartResult.levelId()), so Continue shows the game that really started. The notice it shows is the rejection of a move or else the Notice of the variant (SessionUpdate.notice()), key and values, never a key of its own. bestReached is the best score of the games that ended since the player opened this one, the discarded one included (RANK-4), so the record on screen is up to date; a new best starts a sync.

- **Attributes:** `-startGame: IStartGameUseCase`, `-continueGame: IContinueGameUseCase`, `-applyMove: IApplyMoveUseCase`, `-canApplyMove: ICanApplyMoveUseCase`, `-undoMove: IUndoMoveUseCase`, `-redoMove: IRedoMoveUseCase`, `-pauseGame: IPauseGameUseCase`, `-resumeGame: IResumeGameUseCase`, `-retryGame: IRetryGameUseCase`, `-playNextLevel: IPlayNextLevelUseCase`, `-leaveGame: ILeaveGameUseCase`, `-view: SessionView`, `-noticeKey: String`, `-noticeArgs: Map<String, Object>`, `-sync: ISyncWithServerUseCase`, `-bestReached: int`, `-gameId: String`, `-lastEffects: List<Effect>`, `-lastResult: MoveResult`, `-levelId: String`, `-locked: bool`, `-previewRows: IPreviewRowsUseCase`
- **Operations:** `+GameViewModel(startGame : IStartGameUseCase, continueGame : IContinueGameUseCase, retryGame : IRetryGameUseCase, playNextLevel : IPlayNextLevelUseCase, leaveGame : ILeaveGameUseCase, applyMove : IApplyMoveUseCase, canApplyMove : ICanApplyMoveUseCase, previewRows : IPreviewRowsUseCase, undoMove : IUndoMoveUseCase, redoMove : IRedoMoveUseCase, pauseGame : IPauseGameUseCase, resumeGame : IResumeGameUseCase, sync : ISyncWithServerUseCase)`, `+view() : SessionView`, `+pieceFitsAt(slot : int, cell : List<int>) : bool`, `+canLiftPieceAt(cell : List<int>) : bool`, `+swipeMoves(direction : int) : bool`, `+noticeKey() : String`, `+noticeArgs() : Map<String, Object>`, `+start(gameId : String, levelId : String) : Future<bool>`, `+continueGame(gameId : String) : Future<bool>`, `+onSessionUpdated(update : SessionUpdate) : void`, `+bestReached() : int`, `+apply(intent : PlayerIntent) : Future<void>`, `+clearNotice() : void`, `+gameId() : String`, `+isLocked() : bool`, `+lastEffects() : List<Effect>`, `+lastResult() : MoveResult`, `+leave() : Future<void>`, `+levelId() : String`, `+pause() : Future<void>`, `+playNextLevel() : Future<bool>`, `+redo() : void`, `+resume() : void`, `+retry() : Future<void>`, `+undo() : void`, `+rowsFilledBy(cells : List<List<int>>) : List<List<List<int>>>`
- **Relations:** generalization `ViewModel`; realization `ISessionListener`; association `IStartGameUseCase` [1] startGame; association `IContinueGameUseCase` [1] continueGame; association `IApplyMoveUseCase` [1] applyMove; association `ICanApplyMoveUseCase` [1] canApplyMove; association `IUndoMoveUseCase` [1] undoMove; association `IRedoMoveUseCase` [1] redoMove; association `IPauseGameUseCase` [1] pauseGame; association `IResumeGameUseCase` [1] resumeGame; association `IRetryGameUseCase` [1] retryGame; association `IPlayNextLevelUseCase` [1] playNextLevel; association `ILeaveGameUseCase` [1] leaveGame; association `ISyncWithServerUseCase` [1] sync; association `IPreviewRowsUseCase` [1] previewRows

#### `LeaderboardViewModel` — viewmodel

adapters · `hexablock_adapters` · `presentation` · Observer (concrete subject) · Traces: FR-13

A leaderboard table by pages, the player's row highlighted (myEntry): the ranking of one game, or of one of its levels when it has them (selectGame, selectScope, selectLevel). A late answer never replaces a later selection.

- **Attributes:** `-getLeaderboard: IGetLeaderboardUseCase`, `-entries: List<LeaderboardEntry>`, `-listLevels: IListLevelsUseCase`, `-pageSize: int`, `-availableLevels: List<LevelSummary>`, `-byLevel: bool`, `-gameId: String`, `-hasError: bool`, `-hasLevels: bool`, `-hasMore: bool`, `-isLoading: bool`, `-isOffline: bool`, `-latestRequest: int`, `-levelId: String`, `-page: int`, `-isStale: bool`, `-loadedAt: DateTime`
- **Operations:** `+LeaderboardViewModel(getLeaderboard : IGetLeaderboardUseCase, gameId : String, listLevels : IListLevelsUseCase, pageSize : int)`, `+entries() : List<LeaderboardEntry>`, `+load(gameId : String, levelId : String, page : int) : Future<void>`, `+availableLevels() : List<LevelSummary>`, `+byLevel() : bool`, `+gameId() : String`, `+hasError() : bool`, `+hasLevels() : bool`, `+hasMore() : bool`, `+isLoading() : bool`, `+isOffline() : bool`, `+levelId() : String`, `+loadNextPage() : Future<void>`, `+myEntry() : LeaderboardEntry`, `+page() : int`, `+retry() : Future<void>`, `+selectGame(gameId : String, hasLevels : bool, preferByLevel : bool) : Future<void>`, `+selectLevel(levelId : String) : Future<void>`, `+selectScope(byLevel : bool) : Future<void>`, `+isStale() : bool`, `+loadedAt() : DateTime`, `+refreshIfOutdated() : Future<void>`
- **Relations:** generalization `ViewModel`; association `IGetLeaderboardUseCase` [1] getLeaderboard; association `IListLevelsUseCase` [1] listLevels

#### `SettingsViewModel` — viewmodel

adapters · `hexablock_adapters` · `presentation` · Observer (concrete subject) · Traces: FR-09, FR-10, FR-17, FR-18

Sound, music, language, theme (light, dark or as the system) and tile-symbol settings, and the How to play already seen (markHowToSeen, FR-17). Each change asks the current Preferences for a copy (with…) and hands it to the use case.

- **Attributes:** `-getPreferences: IGetPreferencesUseCase`, `-changePreferences: IChangePreferencesUseCase`, `-current: Preferences`
- **Operations:** `+SettingsViewModel(getPreferences : IGetPreferencesUseCase, changePreferences : IChangePreferencesUseCase)`, `+current() : Preferences`, `+load() : Future<void>`, `+changeMusic(on : bool) : Future<void>`, `+changeEffects(on : bool) : Future<void>`, `+changeHaptics(on : bool) : Future<void>`, `+changeLanguage(language : Language) : Future<void>`, `+changeTheme(theme : ThemeChoice) : Future<void>`, `+changeTileSymbols(on : bool) : Future<void>`, `+markHowToSeen(gameId : String) : Future<void>`
- **Relations:** generalization `ViewModel`; association `IGetPreferencesUseCase` [1] getPreferences; association `IChangePreferencesUseCase` [1] changePreferences

#### `AccountViewModel` — viewmodel

adapters · `hexablock_adapters` · `presentation` · Observer (concrete subject) · Traces: FR-11, FR-12

Register, sign in and sign out; a refused field shows the message of InvalidValueError, and an expired session reads as signed out with an invitation to sign in again (ADR-0009 §5).

- **Attributes:** `-register: IRegisterUseCase`, `-signIn: ISignInUseCase`, `-signOut: ISignOutUseCase`, `-getAccount: IGetAccountUseCase`, `-account: AccountView`, `-sync: ISyncWithServerUseCase`, `-emailErrorKey: String`, `-generalErrorKey: String`, `-isBusy: bool`, `-isCreatingAccount: bool`, `-passwordErrorKey: String`, `-sessionExpired: bool`, `-syncStatus: SyncStatus`, `-usernameErrorKey: String`
- **Operations:** `+AccountViewModel(register : IRegisterUseCase, signIn : ISignInUseCase, signOut : ISignOutUseCase, getAccount : IGetAccountUseCase, sync : ISyncWithServerUseCase)`, `+account() : AccountView`, `+load() : Future<void>`, `+submitRegister(email : String, username : String, password : String) : Future<bool>`, `+submitSignIn(email : String, password : String) : Future<bool>`, `+submitSignOut() : Future<void>`, `+emailErrorKey() : String`, `+generalErrorKey() : String`, `+isBusy() : bool`, `+isCreatingAccount() : bool`, `+passwordErrorKey() : String`, `+selectMode(createAccount : bool) : void`, `+sessionExpired() : bool`, `+syncNow() : Future<SyncStatus>`, `+syncStatus() : SyncStatus`, `+usernameErrorKey() : String`
- **Relations:** generalization `ViewModel`; association `IRegisterUseCase` [1] register; association `ISignInUseCase` [1] signIn; association `ISignOutUseCase` [1] signOut; association `IGetAccountUseCase` [1] getAccount; association `Credentials` (creates); association `ISyncWithServerUseCase` [1] sync

**Folder `controllers`**

#### `SyncController` — class

adapters · `hexablock_adapters` · `controllers` · Traces: FR-15, FR-12, FR-14

A controller of layer 3 (assignment §3.4): it turns an event of the device into a use case. start, called once by the composition root, asks the connectivity port to run ISyncWithServerUseCase each time the connection returns (FR-15, ADR-0009 §1). Two requests at once share one run, and each status goes to the home screen (onStatusChanged). Whether there is anything to send is the use case's rule.

- **Attributes:** `-connectivity: IConnectivity`, `-sync: ISyncWithServerUseCase`, `-onStatusChanged: void Function(SyncStatus)`, `-inFlight: Future<SyncStatus>`, `-lastStatus: SyncStatus`, `-started: bool`
- **Operations:** `+SyncController(connectivity : IConnectivity, sync : ISyncWithServerUseCase, onStatusChanged : void Function(SyncStatus))`, `+start() : void`, `+lastStatus() : SyncStatus`, `+syncNow(includeAllGames : bool) : Future<SyncStatus>`
- **Relations:** association `IConnectivity` [1] connectivity; association `ISyncWithServerUseCase` [1] sync

#### `SyncAnnouncer` — class

adapters · `hexablock_adapters` · `controllers` · Observer (concrete observer), Observer (concrete subject) · Traces: FR-12, ADR-0009

Passes the end of a sync on to the screens that show the progress of the player.

- **Attributes:** `-listeners: List<void Function()>`
- **Operations:** `+SyncAnnouncer()`, `+addListener(listener : void Function()) : void`, `+onSyncEnded() : void`
- **Relations:** realization `ISyncListener`

**Folder `variants`**

#### `ILevelPresenter<TLevel, TMove, TState>` — interface

adapters · `hexablock_adapters` · `variants` · Strategy (strategy) · Traces: C-20, FR-05, FR-44, NFR-04

The presenter of a variant with levels: forLevel gives the one that also tells how the game goes against its level. It lives in layer 3, where the modules that ask for it are; layer 2 sees an IVariantPresenter and no level. A variant without levels implements only IVariantPresenter (ISP).

- **Operations:** `+forLevel(level : TLevel) : IVariantPresenter<TMove, TState>`
- **Relations:** generalization `IVariantPresenter`

#### `HudFigure` — class

adapters · `hexablock_adapters` · `variants` · Traces: C-20

Builds the figures of the HUD (spec 6.3) that the presenters declare: one static factory per FigureShape, and the m:ss of a time.

- **Operations:** `static +plain(labelKey : String, value : Object, noteKey : String, noteArgs : Map<String, Object>) : StatLine`, `static +score(labelKey : String, points : int) : StatLine`, `static +goal(labelKey : String, done : int, goal : int) : StatLine`, `static +stars(labelKey : String, inPlay : int, clockLimit : int) : StatLine`, `static +clock(labelKey : String, noteKey : String, noteArgs : Map<String, Object>) : StatLine`, `static +best(labelKey : String, score : int) : StatLine`, `static +time(seconds : int) : String`

### Frameworks and drivers (`app`)

**Folder `platform`**

#### `SystemClock` — class

frameworks · `app` · `platform` · Traces: NFR-05, FIT-5

The device clock, in UTC: the driver of layer 4 behind the IClock port.

- **Operations:** `+SystemClock()`, `+now() : DateTime`
- **Relations:** realization `IClock`

#### `IGameAudio` — interface

frameworks · `app` · `platform` · Facade (facade interface) · Traces: FR-09

The audio as the screens see it: besides the switches that the preferences use cases apply (IAudioOutput), it keeps a set of sounds loaded and plays one, if the effects are on.

- **Operations:** `+prepare(assets : Set<String>) : void`, `+play(asset : String) : void`
- **Relations:** generalization `IAudioOutput`

#### `AudioManager` — class

frameworks · `app` · `platform` · Facade (facade), Singleton (singleton) · Traces: FR-09, NFR-02

Facade over the audio subsystem (the players of the effects and of the music, over an external package): the use cases see only IAudioOutput and the sounds of the game only IGameAudio. applyPreferences keeps the two switches and starts or stops the looping music (none while musicAsset is empty); appHidden stops it and silences the effects while the app is hidden, and appShown plays it again; play does nothing while the effects are off or the app is hidden. Singleton by injection (assignment §3.3 names AudioManager): one audio output for the whole app, created once by the composition root.

- **Attributes:** `-effects: IEffectsPlayer`, `-music: IMusicPlayer`, `-musicAsset: String`, `-effectsOn: bool`, `-musicOn: bool`, `-inForeground: bool`
- **Operations:** `+AudioManager(effects : IEffectsPlayer, music : IMusicPlayer, musicAsset : String)`, `+applyPreferences(preferences : Preferences) : void`, `+prepare(assets : Set<String>) : void`, `+play(asset : String) : void`, `+appHidden() : void`, `+appShown() : void`
- **Relations:** realization `IGameAudio`; association `IEffectsPlayer` [1] effects; association `IMusicPlayer` [1] music

#### `IEffectsPlayer` — interface

frameworks · `app` · `platform` · Facade (subsystem) · Traces: FR-09

The effects that AudioManager plays: keep a set of sounds loaded, play one over the others, silence what plays or waits to play. It hides the audio package so AudioManager is tested with a fake.

- **Operations:** `+prepare(assets : Set<String>) : void`, `+play(asset : String) : void`, `+silence() : void`

#### `IMusicPlayer` — interface

frameworks · `app` · `platform` · Facade (subsystem) · Traces: FR-09

The music that AudioManager plays: loop one file, stop. It hides the audio package so AudioManager is tested with a fake.

- **Operations:** `+loop(asset : String) : void`, `+stop() : void`

#### `AudioplayersEffectsPlayer` — class

frameworks · `app` · `platform` · Adapter (adapter) · Traces: FR-09

The effects over the audio package (audioplayers) in its low latency mode: one loaded player per sound, and up to three that take turns for a sound that comes back, so it does not cut itself. A sound that fails to load or to play is reported in the debug log, never stops the game or the next load, and is tried again the next time it plays.

- **Attributes:** `-voices: Map<String, List<Future<AudioPlayer>>>`, `-turns: Map<String, int>`, `-wanted: Set<String>`, `-newPlayer: AudioPlayer Function()`, `-silences: int`, `-starting: Set<AudioPlayer>`, `-muted: Set<AudioPlayer>`, `-loading: Future<void>`
- **Operations:** `+AudioplayersEffectsPlayer(newPlayer : AudioPlayer Function())`, `+prepare(assets : Set<String>) : void`, `+play(asset : String) : void`, `+silence() : void`
- **Relations:** realization `IEffectsPlayer`

#### `AudioplayersMusicPlayer` — class

frameworks · `app` · `platform` · Adapter (adapter) · Traces: FR-09

The music over one AudioPlayer of the audio package (audioplayers). A failure is reported in the debug log and never stops the game.

- **Attributes:** `-player: AudioPlayer`
- **Operations:** `+AudioplayersMusicPlayer(player : AudioPlayer)`, `+loop(asset : String) : void`, `+stop() : void`
- **Relations:** realization `IMusicPlayer`

#### `GameMoment` — enum

frameworks · `app` · `platform` · Traces: FR-09

A moment of a game that the player feels, hears or both: each one is given when its animation shows it, not when the engine computes the move.

- **Literals:** `tap`, `toggle`, `screen`, `lift`, `take`, `target`, `drop`, `snap`, `back`, `refill`, `trayPiece`, `tileLands`, `tileLeaves`, `blockGone`, `orb`, `ringLeaves`, `line`, `combo`, `slide`, `merge`, `greatMerge`, `spawn`, `goal`, `undo`, `turn`, `columnRises`, `figureDone`, `star`, `lastStar`, `won`, `lost`

#### `IMomentListener` — interface

frameworks · `app` · `platform` · Observer (observer) · Traces: C-06, FR-09

Who answers the moments of a game: the sound and the vibration. step is the place in a run, note its pitch, or the lines or the value it is about, and streak how many moves in a row did the same.

- **Operations:** `+onMoment(moment : GameMoment, step : int, note : int, streak : int) : void`

#### `TouchStrength` — enum

frameworks · `app` · `platform` · Traces: C-06

How strong a touch the player feels is.

- **Literals:** `selection`, `light`, `medium`, `heavy`

#### `IHapticDevice` — interface

frameworks · `app` · `platform` · Traces: C-06

What makes the phone shake, so the vibration of the moments does not depend on how each system does it.

- **Operations:** `+touch(strength : TouchStrength) : void`

#### `SystemHaptics` — class

frameworks · `app` · `platform` · Traces: C-06

The haptics of the system, the ones felt on an iPhone.

- **Operations:** `+SystemHaptics()`, `+touch(strength : TouchStrength) : void`
- **Relations:** realization `IHapticDevice`

#### `AndroidVibrator` — class

frameworks · `app` · `platform` · Traces: C-06

The vibrator of an Android phone, reached through a channel: the system haptics of touching a key stay silent while the phone has touch vibration off, and many phones do not make them felt.

- **Operations:** `+AndroidVibrator()`, `+touch(strength : TouchStrength) : void`
- **Relations:** realization `IHapticDevice`

#### `ILaunchAppearance` — interface

frameworks · `app` · `platform` · Traces: FR-18

The screen the system shows before the app draws its first frame, which takes the theme the player chose where the system lets it.

- **Operations:** `+follow(choice : ThemeChoice) : void`

#### `PhoneLaunchAppearance` — class

frameworks · `app` · `platform` · Traces: FR-18

A system whose launch screen only follows the phone, as on an iPhone: it changes nothing.

- **Operations:** `+PhoneLaunchAppearance()`, `+follow(choice : ThemeChoice) : void`
- **Relations:** realization `ILaunchAppearance`

#### `AndroidLaunchAppearance` — class

frameworks · `app` · `platform` · Traces: FR-18

Tells Android 12 or later the theme of the app, which the system keeps for the splash screen of the next start; it tells each choice once.

- **Attributes:** `-told: ThemeChoice`
- **Operations:** `+AndroidLaunchAppearance()`, `+follow(choice : ThemeChoice) : void`
- **Relations:** realization `ILaunchAppearance`

#### `GameFeedback` — class

frameworks · `app` · `platform` · Observer (concrete subject) · Traces: C-06, FR-09

Tells its listeners each GameMoment when the player sees it. The events of a move reach the game view model at once; the screen plays them one by one and gives each moment, without knowing who answers (assignment §3.3: the audio is a listener of the game events).

- **Attributes:** `-listeners: List<IMomentListener>`
- **Operations:** `+GameFeedback(listeners : List<IMomentListener>)`, `+give(moment : GameMoment, step : int, note : int, streak : int) : void`
- **Relations:** association `IMomentListener` [0..*] listeners

#### `GameSounds` — class

frameworks · `app` · `platform` · Observer (concrete observer) · Traces: FR-09, C-06

Chooses the sound of each moment: the steps of a run rise in one pentatonic scale and a streak raises the wave. runs says, by game id, the sounds of many pitches to have ready when that game opens; the composition root gives it, so a new variant adds a line there.

- **Attributes:** `-audio: IGameAudio`, `-runs: Map<String, List<String>>`
- **Operations:** `+GameSounds(audio : IGameAudio, runs : Map<String, List<String>>)`, `+prepareFor(gameId : String) : void`, `+onMoment(moment : GameMoment, step : int, note : int, streak : int) : void`, `static +everyAsset() : Set<String>`
- **Relations:** realization `IMomentListener`; association `IGameAudio` [1] audio

#### `PhoneVibration` — class

frameworks · `app` · `platform` · Observer (concrete observer) · Traces: C-06

Makes the phone vibrate at each moment, with the touch of the table of the interface specification, while the vibration of the settings is on.

- **Attributes:** `-hapticsOn: bool Function()`, `-device: IHapticDevice`
- **Operations:** `+PhoneVibration(device : IHapticDevice, hapticsOn : bool Function())`, `+onMoment(moment : GameMoment, step : int, note : int, streak : int) : void`
- **Relations:** realization `IMomentListener`; association `IHapticDevice` [1] device

#### `FlutterAssetReader` — class

frameworks · `app` · `platform` · Adapter (adapter) · Traces: FR-04

Reads bundled assets with rootBundle and lists them with the asset manifest (AssetManifest.loadFromAssetBundle, listAssets), so a file added to a folder declared in pubspec.yaml is found without a code change.

- **Operations:** `+FlutterAssetReader()`, `+readText(path : String) : Future<String>`, `+pathsIn(folder : String) : Future<List<String>>`
- **Relations:** realization `IAssetReader`

#### `SharedPreferencesStore` — class

frameworks · `app` · `platform` · Adapter (adapter) · Traces: ADR-0007, ADR-0012, FR-09, FR-10, FR-18

The shared_preferences plugin behind the layer-3 port IKeyValueStore (ADR-0012): containsKey, getString and setString, nothing else. A driver of layer 4, like FlutterAssetReader.

- **Attributes:** `-preferences: SharedPreferencesAsync`
- **Operations:** `+SharedPreferencesStore(preferences : SharedPreferencesAsync)`, `+contains(key : String) : Future<bool>`, `+read(key : String) : Future<String>`, `+write(key : String, value : String) : Future<void>`
- **Relations:** realization `IKeyValueStore`

#### `FlutterSecureStore` — class

frameworks · `app` · `platform` · Adapter (adapter) · Traces: ADR-0007, ADR-0012, NFR-06

The flutter_secure_storage plugin behind the layer-3 port ISecureStorage (ADR-0012): containsKey, read, write and delete. A driver of layer 4.

- **Attributes:** `-storage: FlutterSecureStorage`
- **Operations:** `+FlutterSecureStore(storage : FlutterSecureStorage)`, `+contains(key : String) : Future<bool>`, `+read(key : String) : Future<String>`, `+write(key : String, value : String) : Future<void>`, `+delete(key : String) : Future<void>`
- **Relations:** realization `ISecureStorage`

#### `ConnectivityPlusMonitor` — class

frameworks · `app` · `platform` · Adapter (adapter) · Traces: FR-15, NFR-02

The connectivity_plus plugin behind IConnectivity (ADR-0009): whether a network is up, and a callback on each change from none to some. A driver of layer 4; the sync task adds the dependency.

- **Attributes:** `-connectivity: Connectivity`, `-listeners: List<void Function()>`, `-subscription: StreamSubscription<List<ConnectivityResult>>`, `-wasOnline: bool`
- **Operations:** `+ConnectivityPlusMonitor(connectivity : Connectivity)`, `+isOnline() : Future<bool>`, `+whenOnline(action : void Function()) : void`, `+dispose() : Future<void>`
- **Relations:** realization `IConnectivity`

#### `SilentAudioOutput` — class

frameworks · `app` · `platform` · Null Object (null object) · Traces: FR-09, C-24

The IGameAudio of the widget tests and of the root when no audio is passed: it receives the switches and plays nothing, so no test needs the audio plugin. The app passes AudioManager.

- **Operations:** `+SilentAudioOutput()`, `+applyPreferences(preferences : Preferences) : void`, `+prepare(assets : Set<String>) : void`, `+play(asset : String) : void`
- **Relations:** realization `IGameAudio`

**Folder `game`**

#### `GameScreen` — class

frameworks · `app` · `game` · Strategy (context), Observer (concrete observer) · Traces: C-20, C-22, FR-03, NFR-01

The one game screen for every variant, observer of its GameViewModel. Draws the SessionView with the board renderer, animates the cells of each effect, turns gestures into PlayerIntents (the renderer maps positions to cells and swipes to directions), shows undo, redo, the timer and the victory or defeat panel from the view model. Never names a variant. Strategy context of IBoardRenderer.

- **Attributes:** `-viewModel: GameViewModel`, `-renderer: IBoardRenderer`, `-topology: ITopology`, `-defeat: DefeatWords`, `-gameId: String`, `-nameKey: String`, `-levelId: String`, `-continueSaved: bool`, `-howTo: HowToPlay`, `-showHowToFirst: bool`, `-onHowToShown: void Function()`, `-onOpenSettings: Future<void> Function()`, `-feedback: GameFeedback`, `-settings: SettingsViewModel`, `-best: int`, `-syncLook: SyncLook Function()`, `-syncChanges: ViewModel`, `-animators: IAnimatorCatalog`
- **Operations:** `+GameScreen(viewModel : GameViewModel, feedback : GameFeedback, renderer : IBoardRenderer, topology : ITopology, animators : IAnimatorCatalog, gameId : String, nameKey : String, settings : SettingsViewModel, levelId : String, continueSaved : bool, howTo : HowToPlay, defeat : DefeatWords, showHowToFirst : bool, onHowToShown : void Function(), onOpenSettings : Future<void> Function(), best : int, syncLook : SyncLook Function(), syncChanges : ViewModel)`, `+build(context : BuildContext) : Widget`, `+vsync() : TickerProvider`, `+screenContext() : BuildContext`, `+isShown() : bool`, `+reducedMotion() : bool`, `+gameView() : SessionView`, `+topology() : ITopology`, `+board() : IBoardRenderer`, `+effects() : List<Effect>`, `+gained() : int`, `+move() : int`, `+streak() : int`, `+colorOf(fill : String) : Color`, `+onLayer(onStage : Offset) : Offset`, `+burst(at : Offset, color : Color, count : int, speed : double, withIvory : bool) : void`, `+sparks(at : Offset, radius : double, color : Color) : void`, `+floatText(at : Offset, text : String, size : double, color : Color) : void`, `+addToFigures(move : int, points : int, goals : int) : void`, `+releaseFigures(move : int) : void`, `+sendOrb(from : Offset, color : Color, then : void Function(), time : Duration) : Future<void>`, `+waitFor(orb : Future<void>) : void`, `+feel(moment : GameMoment, step : int, note : int, streak : int) : void`, `+showNotice() : void`, `+pause(time : Duration) : Future<void>`, `+redraw(change : void Function()) : void`, `+play(controller : AnimationController, length : Duration, cues : List<MotionCue>, onCue : void Function(MotionCue)) : Future<void>`
- **Relations:** association `GameViewModel` [1] viewModel; association `IBoardRenderer` [1] renderer; association `ITopology` [1] topology; association `DraggedPiece` (creates); association `DefeatMotion` [1] (creates); association `SettingsViewModel` [1] settings; association `GameFeedback` [1] feedback; association `ViewModel` [1] syncChanges; association `IAnimatorCatalog` [1] animators; realization `IAnimationHost`

#### `MergeSlide` — class

frameworks · `app` · `game` · Traces: NFR-07

The sequence of a Merge swipe (spec §7.5).

- **Attributes:** `-after: BoardView`, `-before: BoardView`, `-bumpStart: Map<String, double>`, `-cues: List<MotionCue>`, `-duration: Duration`, `-merged: Set<String>`, `-moves: Map<String, List<int>>`, `-reduced: bool`, `-spawn: String`, `-spawnStart: double`
- **Operations:** `+MergeSlide(before : BoardView, after : BoardView, effects : List<Effect>, reduced : bool)`, `+cues() : List<MotionCue>`, `+duration() : Duration`, `+frameAt(at : Duration) : MergeFrame`, `static +plays(effects : List<Effect>) : bool`, `+reduced() : bool`

#### `LineClear` — class

frameworks · `app` · `game` · Traces: HL-5

The sequence of a Lines placement and of the lines it clears (spec §7.3).

- **Attributes:** `-before: BoardView`, `-cleared: Set<String>`, `-cues: List<MotionCue>`, `-duration: Duration`, `-flashStart: Duration`, `-lines: int`, `-placed: List<String>`, `-reduced: bool`, `-rings: Map<String, int>`
- **Operations:** `+LineClear(before : BoardView, placed : List<List<int>>, effects : List<Effect>, topology : ITopology, reduced : bool)`, `+cues() : List<MotionCue>`, `+duration() : Duration`, `+frameAt(at : Duration) : LineFrame`, `static +labelAt(at : Duration, reduced : bool) : LabelFrame`, `+lines() : int`, `+reduced() : bool`

#### `StackCascade` — class

frameworks · `app` · `game` · Traces: HS-3

The sequence of a stack cascade: what the board shows at each moment and the cues it gives (spec §7.2).

- **Attributes:** `-cells: List<List<int>>`, `-duration: Duration`, `-reduced: bool`, `-start: Map<String, List<String>>`, `-steps: List<_Step>`
- **Operations:** `+StackCascade(before : BoardView, effects : List<Effect>, reduced : bool)`, `+cues() : List<MotionCue>`, `+duration() : Duration`, `+frameAt(t : Duration) : StackFrame`, `static +plays(effects : List<Effect>) : bool`, `+reduced() : bool`

#### `CueKind` — enum

frameworks · `app` · `game` · Traces: FR-09

The moments of a motion that give off particles, sounds or vibration.

- **Literals:** `tileLands`, `tileLeaves`, `blockGone`, `linesStruck`, `cellLeaves`, `ringLeaves`, `linesGone`, `tileMerges`, `tilesMerged`, `tileSpawns`, `pieceEnters`, `columnRises`

#### `FitWave` — class

frameworks · `app` · `game` · Traces: FIT-4

The wave of a completed Fit figure: each column rises and lights in turn (spec §7.4).

- **Attributes:** `-column: Map<String, int>`, `-cues: List<MotionCue>`, `-duration: Duration`, `-reduced: bool`
- **Operations:** `+FitWave(cells : List<List<int>>, xOf : double Function(List<int>), reduced : bool)`, `+cellAt(cell : List<int>, at : Duration) : WaveCell`, `+cues() : List<MotionCue>`, `+duration() : Duration`, `+reduced() : bool`

#### `DraggedPiece` — class

frameworks · `app` · `game` · Traces: FR-32, FR-41, FIT-8

The piece that floats above the finger while it is dragged or flies back.

- **Attributes:** `-piece: PieceView`, `-center: Offset`, `-renderer: IBoardRenderer`, `-palette: Map<String, Color>`, `-symbols: bool`, `-scale: double`, `-lift: double`, `-shadow: bool`
- **Operations:** `+DraggedPiece(piece : PieceView, center : Offset, renderer : IBoardRenderer, palette : Map<String, Color>, scale : double, lift : double, shadow : bool, symbols : bool)`, `+build(context : BuildContext) : Widget`
- **Relations:** association `IBoardRenderer` [1] renderer; association `PieceView` [1] piece

#### `LevelSelectScreen` — class

frameworks · `app` · `game` · Observer (concrete observer) · Traces: FR-02, C-25

The level selector of a level-based game, with progress and locks (§5.1.2), observer of LevelSelectViewModel. A screen, not a low-level widget (C-11): it is the observer that closes the Observer of its view model, and C-25 tests the navigation between screens.

- **Attributes:** `-viewModel: LevelSelectViewModel`, `-gameId: String`, `-howTo: HowToPlay`, `-nameKey: String`, `-onPlay: void Function(LevelSummary, bool)`, `-look: LevelSelectLook`, `-settings: SettingsViewModel`
- **Operations:** `+LevelSelectScreen(gameId : String, nameKey : String, look : LevelSelectLook, viewModel : LevelSelectViewModel, howTo : HowToPlay, onPlay : void Function(LevelSummary, bool), settings : SettingsViewModel)`, `+build(context : BuildContext) : Widget`
- **Relations:** association `LevelSelectViewModel` [1] viewModel; association `HowToPlayButton` [1] (creates); association `SettingsViewModel` [1] settings

#### `ILevelTileLook` — interface

frameworks · `app` · `game` · Strategy (strategy) · Traces: C-31, FR-14

How a level game draws its levels on the level select: the camera, the plate and the tile of a level. The composition root picks one per game, so the screen never asks which game is showing.

- **Operations:** `+paint(canvas : Canvas, at : Offset, radius : double, color : Color, stars : int) : Offset`, `+squash() : double`, `+stacks() : bool`, `+headroom() : double`, `+inkScale() : double`

#### `FlatLevelTileLook` — class

frameworks · `app` · `game` · Strategy (concrete strategy) · Traces: FR-14

A flat tile with an outline, as on a Hexa Fit board.

- **Operations:** `+FlatLevelTileLook()`, `+paint(canvas : Canvas, at : Offset, radius : double, color : Color, stars : int) : Offset`, `+squash() : double`, `+stacks() : bool`, `+headroom() : double`, `+inkScale() : double`
- **Relations:** realization `ILevelTileLook`

#### `StackLevelTileLook` — class

frameworks · `app` · `game` · Strategy (concrete strategy) · Traces: FR-14

A stack of as many tiles as stars earned, as on a Hexa Sort board.

- **Operations:** `+StackLevelTileLook()`, `+paint(canvas : Canvas, at : Offset, radius : double, color : Color, stars : int) : Offset`, `+squash() : double`, `+stacks() : bool`, `+headroom() : double`, `+inkScale() : double`
- **Relations:** realization `ILevelTileLook`

#### `DefeatMotion` — class

frameworks · `app` · `game` · Traces: FR-06, NFR-07

The timeline of a lost game: the tiles go dark from the centre out, the message comes in, the tray goes dark last and the sheet rises.

- **Attributes:** `-reduced: bool`
- **Operations:** `+DefeatMotion(reduced : bool)`, `+spentAt(elapsed : Duration, position : List<int>) : double`, `+messageAt(elapsed : Duration) : double`, `+trayAt(elapsed : Duration) : double`, `+skippableAt(elapsed : Duration) : bool`, `+length() : Duration`, `+darkensAt() : Duration`, `+rises() : bool`

**Folder `game/effects`**

#### `MergeSwipeAnimator` — class

frameworks · `app` · `game/effects` · Strategy (concrete strategy) · Traces: NFR-07

Plays a swipe: tiles slide, merge and appear (spec §7.5).

- **Attributes:** `-controller: AnimationController`, `-slide: MergeSlide`
- **Operations:** `+MergeSwipeAnimator(host : IAnimationHost)`, `+dispose() : void`, `+finishNow() : void`, `+isSwiping() : bool`, `+motion() : List<Listenable>`, `+paint(frame : StageFrame) : void`, `+playSwipe(before : BoardView, after : BoardView) : Future<bool>`, `+playsSwipe(effects : List<Effect>) : bool`, `+stop() : void`
- **Relations:** generalization `EffectAnimator`

#### `FitSnapAnimator` — class

frameworks · `app` · `game/effects` · Strategy (concrete strategy) · Traces: FIT-4, NFR-07

Plays the sheen of a placed Fit piece and the wave of a completed figure (spec §7.4).

- **Attributes:** `-sheen: PlacedSheen`, `-sheenController: AnimationController`, `-wave: FitWave`, `-waveController: AnimationController`, `-waved: Future<void>`
- **Operations:** `+FitSnapAnimator(host : IAnimationHost)`, `+afterDrop(drop : DropShown) : Future<void>`, `+dispose() : void`, `+motion() : List<Listenable>`, `+paint(frame : StageFrame) : void`, `+settled() : Future<void>`, `+stop() : void`
- **Relations:** generalization `EffectAnimator`

#### `LineClearAnimator` — class

frameworks · `app` · `game/effects` · Strategy (concrete strategy) · Traces: HL-5, NFR-07

Plays a Lines placement and names the combo and the streak (spec §7.3).

- **Attributes:** `-clear: LineClear`, `-controller: AnimationController`, `-label: ComboLabel`, `-labelController: AnimationController`
- **Operations:** `+LineClearAnimator(host : IAnimationHost)`, `+afterDrop(drop : DropShown) : Future<void>`, `+dispose() : void`, `+motion() : List<Listenable>`, `+overlay(labelY : double) : Widget`, `+paint(frame : StageFrame) : void`, `+stop() : void`
- **Relations:** generalization `EffectAnimator`

#### `StackCascadeAnimator` — class

frameworks · `app` · `game/effects` · Strategy (concrete strategy) · Traces: HS-3, NFR-07

Plays the cascade of the stacks after a drop (spec §7.2).

- **Attributes:** `-cascade: StackCascade`, `-controller: AnimationController`
- **Operations:** `+StackCascadeAnimator(host : IAnimationHost)`, `+afterDrop(drop : DropShown) : Future<void>`, `+dispose() : void`, `+motion() : List<Listenable>`, `+paint(frame : StageFrame) : void`, `+stop() : void`
- **Relations:** generalization `EffectAnimator`

#### `DropShown` — dto

frameworks · `app` · `game/effects` · Traces: C-20, C-22, NFR-01

A piece just dropped: the boards its animation starts from, its cells and its color.

- **Attributes:** `-before: BoardView`, `-withPiece: BoardView`, `-placed: List<List<int>>`, `-fill: String`
- **Operations:** `+DropShown(before : BoardView, withPiece : BoardView, placed : List<List<int>>, fill : String)`, `+before() : BoardView`, `+withPiece() : BoardView`, `+placed() : List<List<int>>`, `+fill() : String`

#### `StageFrame` — class

frameworks · `app` · `game/effects` · Traces: C-20, C-22, NFR-01

What the animators draw over the stage in one frame.

- **Attributes:** `-board: BoardView`, `-stack: StackFrame`, `-merge: MergeFrame`, `-sheen: SheenFrame`, `-wave: FitWave`, `-waveAt: Duration`, `-shake: Offset`
- **Operations:** `+StageFrame()`, `+board() : BoardView`, `+stack() : StackFrame`, `+merge() : MergeFrame`, `+sheen() : SheenFrame`, `+wave() : FitWave`, `+waveAt() : Duration`, `+shake() : Offset`, `+drawTiles(tiles : StackFrame) : void`, `+drawSwipe(frame : MergeFrame) : void`, `+drawSheen(sheen : SheenFrame) : void`, `+drawWave(wave : FitWave, at : Duration) : void`, `+shakeBy(offset : Offset) : void`

#### `EffectAnimator` — abstract

frameworks · `app` · `game/effects` · Strategy (strategy) · Traces: C-20, C-22, NFR-01

One kind of motion a move can start: what it plays after a drop or a swipe and what it draws over the stage.

- **Attributes:** `-host: IAnimationHost`
- **Operations:** `+EffectAnimator(host : IAnimationHost)`, `+host() : IAnimationHost`, `+motion() : List<Listenable>`, `+afterDrop(drop : DropShown) : Future<void>`, `+playsSwipe(effects : List<Effect>) : bool`, `+playSwipe(before : BoardView, after : BoardView) : Future<bool>`, `+isSwiping() : bool`, `+settled() : Future<void>`, `+paint(frame : StageFrame) : void`, `+overlay(labelY : double) : Widget`, `+finishNow() : void`, `abstract +stop() : void`, `abstract +dispose() : void`, `+controller(duration : Duration) : AnimationController`
- **Relations:** association `IAnimationHost` [1] host

#### `IAnimatorCatalog` — interface

frameworks · `app` · `game/effects` · Strategy (context) · Traces: C-20, C-22, NFR-01

The kinds of motion of the game. The composition root registers them, so a new mechanic does not edit the screen.

- **Operations:** `+animatorsFor(host : IAnimationHost) : List<EffectAnimator>`

#### `IAnimationHost` — interface

frameworks · `app` · `game/effects` · Traces: C-20, C-22, NFR-01

What the game screen lends to an animator: the game, the stage, the effects and a way to repaint. The state of GameScreen realizes it.

- **Operations:** `+vsync() : TickerProvider`, `+screenContext() : BuildContext`, `+isShown() : bool`, `+reducedMotion() : bool`, `+gameView() : SessionView`, `+topology() : ITopology`, `+board() : IBoardRenderer`, `+effects() : List<Effect>`, `+gained() : int`, `+move() : int`, `+streak() : int`, `+colorOf(fill : String) : Color`, `+onLayer(onStage : Offset) : Offset`, `+burst(at : Offset, color : Color, count : int, speed : double, withIvory : bool) : void`, `+sparks(at : Offset, radius : double, color : Color) : void`, `+floatText(at : Offset, text : String, size : double, color : Color) : void`, `+addToFigures(move : int, points : int, goals : int) : void`, `+releaseFigures(move : int) : void`, `+sendOrb(from : Offset, color : Color, then : void Function(), time : Duration) : Future<void>`, `+waitFor(orb : Future<void>) : void`, `+feel(moment : GameMoment, step : int, note : int, streak : int) : void`, `+showNotice() : void`, `+pause(time : Duration) : Future<void>`, `+redraw(change : void Function()) : void`, `+play(controller : AnimationController, length : Duration, cues : List<MotionCue>, onCue : void Function(MotionCue)) : Future<void>`

**Folder `lib`**

#### `StandardAnimators` — class

frameworks · `app` · `lib` · Traces: C-20, C-22, NFR-01

The catalog of the four variants, registered in the composition root.

- **Operations:** `+StandardAnimators()`, `+animatorsFor(host : IAnimationHost) : List<EffectAnimator>`
- **Relations:** realization `IAnimatorCatalog`

#### `HexaBlockApp` — class

frameworks · `app` · `lib` · Observer (concrete observer) · Traces: FR-01, FR-10, FR-18, C-25

The root widget and the navigation between screens: it opens each screen with the view model the composition root wired and the callbacks that lead to the next one, so no screen knows another. Observer of SettingsViewModel: a new language or theme applies to every screen at once (FR-10, FR-18).

- **Attributes:** `-settings: SettingsViewModel`, `-home: HomeViewModel`, `-levelSelect: LevelSelectViewModel`, `-game: GameViewModel`, `-account: AccountViewModel`, `-leaderboard: LeaderboardViewModel`, `-renderer: IBoardRenderer`, `-topology: ITopology`, `-renderers: Map<String, IBoardRenderer>`, `-showsSplash: bool`, `-sounds: GameSounds`, `-variants: Map<String, VariantPresentation>`, `-animators: IAnimatorCatalog`, `-haptics: IHapticDevice`
- **Operations:** `+HexaBlockApp(settings : SettingsViewModel, home : HomeViewModel, levelSelect : LevelSelectViewModel, game : GameViewModel, account : AccountViewModel, leaderboard : LeaderboardViewModel, renderer : IBoardRenderer, topology : ITopology, animators : IAnimatorCatalog, sounds : GameSounds, haptics : IHapticDevice, renderers : Map<String, IBoardRenderer>, variants : Map<String, VariantPresentation>, showsSplash : bool)`, `+build(context : BuildContext) : Widget`
- **Relations:** association `SettingsViewModel` [1] settings; association `HomeViewModel` [1] home; association `LevelSelectViewModel` [1] levelSelect; association `GameViewModel` [1] game; association `AccountViewModel` [1] account; association `LeaderboardViewModel` [1] leaderboard; association `IBoardRenderer` [1] renderer; association `ITopology` [1] topology; association `HomeScreen` (opens); association `LevelSelectScreen` (opens); association `GameScreen` (opens); association `SettingsScreen` (opens); association `AccountScreen` (opens); association `LeaderboardScreen` (opens); association `GameSounds` [1] sounds; association `GameEntryScreen` [1] (opens); association `SplashScreen` [1] (creates); association `IBoardRenderer` [*] renderers; aggregation `VariantPresentation` [*] variants; association `IAnimatorCatalog` [1] animators; association `IHapticDevice` [1] haptics

#### `CompositionRoot` — class

frameworks · `app` · `lib` · Traces: C-20, C-22, NFR-01, NFR-02

The Main component (Martin, ch. 26): creates every object with a single scope (the topology registry with HexTopology, the Mulberry32 generator, the clock, the variant registry, SessionManager, CurrentPlayer, AudioManager, the sounds each game has ready, the database, the repositories, gateways and use cases), loads the Lines catalog (AssetLinesCatalog), picks the board renderer of the registered topology, registers the four variant modules with their configuration (radius, target, odds, catalog), wires the view models (buildApp) and starts the SyncController. The only place that names the variants, the topologies and the generator.

- **Attributes:** `-database: AppDatabase`, `-topology: ITopology`, `-httpClient: IHttpClient`, `-connectivity: IConnectivity`, `-apiBaseUrl: Uri`, `-assets: IAssetReader`, `-audio: IGameAudio`, `-clock: IClock`, `-deviceLanguage: String`, `-random: IRandomSource`, `-secureStorage: ISecureStorage`, `-store: IKeyValueStore`, `-showsSplash: bool`, `-syncs: SyncAnnouncer`, `-haptics: IHapticDevice`, `-launchAppearance: ILaunchAppearance`
- **Operations:** `+CompositionRoot(database : AppDatabase, store : IKeyValueStore, secureStorage : ISecureStorage, assets : IAssetReader, audio : IGameAudio, clock : IClock, random : IRandomSource, httpClient : IHttpClient, connectivity : IConnectivity, apiBaseUrl : Uri, deviceLanguage : String, showsSplash : bool, haptics : IHapticDevice, launchAppearance : ILaunchAppearance)`, `+buildGraph() : Future<ApplicationGraph>`, `+buildApp() : Future<Widget>`, `static +deviceAudio() : AudioManager`, `+showsSplash() : bool`, `static +soundRuns() : Map<String, List<String>>`, `static +deviceHaptics(platform : TargetPlatform) : IHapticDevice`, `static +deviceLaunchAppearance(platform : TargetPlatform) : ILaunchAppearance`
- **Relations:** association `AppDatabase` [1] database; association `HexTopology` (creates); association `TopologyRegistry` (creates); association `Mulberry32` (creates); association `SystemClock` (creates); association `AudioManager` (creates); association `HexBoardRenderer` (creates); association `HexaLinesModule` (creates); association `HexaFitModule` (creates); association `HexaSortModule` (creates); association `HexaMergeModule` (creates); association `SessionManager` (creates); association `AssetLinesCatalog` (creates); association `SyncController` (creates); association `SilentAudioOutput` [1] (creates); association `IHttpClient` [1] httpClient; association `IConnectivity` [1] connectivity; association `GameSounds` (creates); association `IAssetReader` [1] assets; association `IGameAudio` [1] audio; association `IClock` [1] clock; association `IRandomSource` [1] random; association `ISecureStorage` [1] secureStorage; association `IKeyValueStore` [1] store; association `VariantRegistry` (creates); association `HexaBlockApp` (creates); association `SyncAnnouncer` [1] syncs; association `VariantPresentation` (uses); association `IHapticDevice` [1] haptics; association `ILaunchAppearance` [1] launchAppearance

**Folder `variants`**

#### `VariantPresentation` — dto

frameworks · `app` · `variants` · Traces: NFR-01, C-12

Everything the screens need to show one variant; a new variant adds one.

- **Attributes:** `-howTo: HowToPlay`, `-preview: BoardView`, `-miniature: IGameMiniature`, `-soundRuns: List<String>`, `-tileLook: ITileLook`, `-entryBoard: BoardView`, `-defeat: DefeatWords`, `-levelSelect: LevelSelectLook`, `-timed: bool`
- **Operations:** `+VariantPresentation(howTo : HowToPlay, preview : BoardView, miniature : IGameMiniature, soundRuns : List<String>, tileLook : ITileLook, entryBoard : BoardView, defeat : DefeatWords, levelSelect : LevelSelectLook, timed : bool)`, `+howTo() : HowToPlay`, `+preview() : BoardView`, `+miniature() : IGameMiniature`, `+soundRuns() : List<String>`, `+tileLook() : ITileLook`, `+entryBoard() : BoardView`, `+defeat() : DefeatWords`, `+levelSelect() : LevelSelectLook`, `+timed() : bool`
- **Relations:** association `IGameMiniature` [1] miniature; association `ITileLook` [1] tileLook; association `BoardView` [1] preview

**Folder `home`**

#### `HomeScreen` — class

frameworks · `app` · `home` · Observer (concrete observer) · Traces: FR-01, FR-19, C-25

The home screen with the suite's name, the access to the settings and the game selector (§5.1.1), observer of HomeViewModel. A screen, not a low-level widget (C-11): it is the observer that closes the Observer of its view model, and C-25 tests the navigation between screens.

- **Attributes:** `-viewModel: HomeViewModel`, `-onContinue: void Function()`, `-onOpenAccount: void Function()`, `-onOpenGame: void Function(GameSummary)`, `-onOpenLeaderboard: void Function()`, `-onOpenSettings: void Function()`, `-previews: Map<String, BoardView>`, `-renderers: Map<String, IBoardRenderer>`
- **Operations:** `+HomeScreen(viewModel : HomeViewModel, onOpenSettings : void Function(), onOpenGame : void Function(GameSummary), onContinue : void Function(), onOpenAccount : void Function(), onOpenLeaderboard : void Function(), previews : Map<String, BoardView>, renderers : Map<String, IBoardRenderer>)`, `+build(context : BuildContext) : Widget`
- **Relations:** association `HomeViewModel` [1] viewModel; association `IBoardRenderer` [*] renderers

#### `GameEntryScreen` — class

frameworks · `app` · `home` · Traces: FR-17, FR-19

The screen of an endless game before it starts: its board, its how-to-play button and the way to continue or start again; howTo may be absent.

- **Attributes:** `-howTo: HowToPlay`, `-renderer: IBoardRenderer`, `-gameId: String`, `-home: HomeViewModel`, `-board: BoardView`, `-onPlay: void Function(bool)`, `-settings: SettingsViewModel`
- **Operations:** `+GameEntryScreen(gameId : String, home : HomeViewModel, board : BoardView, renderer : IBoardRenderer, onPlay : void Function(bool), howTo : HowToPlay, settings : SettingsViewModel)`, `+build(context : BuildContext) : Widget`
- **Relations:** association `HowToPlayButton` [1] (creates); association `IBoardRenderer` [1] renderer; association `HomeViewModel` [1] home; association `SettingsViewModel` [1] settings

**Folder `settings`**

#### `SettingsScreen` — class

frameworks · `app` · `settings` · Observer (concrete observer) · Traces: FR-09, FR-10, FR-18

Sound, music, language, theme and symbols, observer of SettingsViewModel. A screen, not a low-level widget (C-11): it is the observer that closes the Observer of its view model, and C-25 tests the navigation between screens.

- **Attributes:** `-viewModel: SettingsViewModel`, `-account: AccountViewModel`, `-onOpenAccount: void Function()`
- **Operations:** `+SettingsScreen(viewModel : SettingsViewModel, account : AccountViewModel, onOpenAccount : void Function())`, `+build(context : BuildContext) : Widget`
- **Relations:** association `SettingsViewModel` [1] viewModel; association `CreditsScreen` [1] (opens); association `AccountViewModel` [1] account

#### `CreditsScreen` — class

frameworks · `app` · `settings` · Traces: S20, FR-09, FR-10

Credits and licenses (S20, mockup 23), in the language of AppStrings like every screen: the team, the sounds and music the app ships, the references its algorithms follow, Flutter's page of open-source licenses, the course and the version of app/pubspec.yaml.

- **Operations:** `+CreditsScreen()`, `+build(context : BuildContext) : Widget`
- **Relations:** association `AppStrings` [1] (uses); association `LicensesScreen` [1] (creates)

#### `LicenseGroups` — dto

frameworks · `app` · `settings` · Traces: NFR-07

The packages of the license registry, those of the game apart from those of Flutter.

- **Attributes:** `-game: List<LicensedPackage>`, `-packages: List<LicensedPackage>`
- **Operations:** `+LicenseGroups(entries : Iterable<LicenseEntry>, ownPackages : Set<String>)`, `+game() : List<LicensedPackage>`, `+packages() : List<LicensedPackage>`

#### `LicensesScreen` — class

frameworks · `app` · `settings` · Traces: NFR-07

The licenses of the game and of its packages.

- **Operations:** `+LicensesScreen()`, `+build(context : BuildContext) : Widget`
- **Relations:** association `LicenseGroups` [1] groups; association `LicenseTextScreen` [1] (creates)

#### `LicenseTextScreen` — class

frameworks · `app` · `settings` · Traces: NFR-07

The full text of the licenses of one package, in its own language.

- **Attributes:** `-package: LicensedPackage`
- **Operations:** `+LicenseTextScreen(package : LicensedPackage)`, `+build(context : BuildContext) : Widget`

**Folder `account`**

#### `AccountScreen` — class

frameworks · `app` · `account` · Observer (concrete observer) · Traces: FR-11

Register, sign in and sign out, observer of AccountViewModel. A screen, not a low-level widget (C-11): it is the observer that closes the Observer of its view model, and C-25 tests the navigation between screens.

- **Attributes:** `-viewModel: AccountViewModel`, `-onSignedIn: void Function()`
- **Operations:** `+AccountScreen(viewModel : AccountViewModel, onSignedIn : void Function())`, `+build(context : BuildContext) : Widget`
- **Relations:** association `AccountViewModel` [1] viewModel

**Folder `leaderboard`**

#### `LeaderboardScreen` — class

frameworks · `app` · `leaderboard` · Observer (concrete observer) · Traces: FR-13

A leaderboard table, observer of LeaderboardViewModel. A screen, not a low-level widget (C-11): it is the observer that closes the Observer of its view model, and C-25 tests the navigation between screens.

- **Attributes:** `-viewModel: LeaderboardViewModel`, `-miniatures: Map<String, IGameMiniature>`, `-levelTiles: Map<String, ILevelTileLook>`, `-games: List<GameSummary>`, `-initialGameId: String`, `-timedGameIds: Set<String>`, `-isSignedIn: bool Function()`, `-onOpenAccount: Future<void> Function()`
- **Operations:** `+LeaderboardScreen(viewModel : LeaderboardViewModel, games : List<GameSummary>, miniatures : Map<String, IGameMiniature>, levelTiles : Map<String, ILevelTileLook>, timedGameIds : Set<String>, initialGameId : String, isSignedIn : bool Function(), onOpenAccount : Future<void> Function())`, `+build(context : BuildContext) : Widget`
- **Relations:** association `LeaderboardViewModel` [1] viewModel; association `IGameMiniature` [*] miniatures; association `ILevelTileLook` [*] levelTiles

#### `IGameMiniature` — interface

frameworks · `app` · `leaderboard` · Strategy (strategy) · Traces: C-31, FR-13

The small picture of a game on the ranking; the composition root gives one per game.

- **Operations:** `+paint(canvas : Canvas) : void`

#### `RowMiniature` — class

frameworks · `app` · `leaderboard` · Strategy (concrete strategy) · Traces: FR-13

Three tiles in a line, for Hexa Lines.

- **Operations:** `+RowMiniature()`, `+paint(canvas : Canvas) : void`
- **Relations:** realization `IGameMiniature`

#### `PieceMiniature` — class

frameworks · `app` · `leaderboard` · Strategy (concrete strategy) · Traces: FR-13

A piece, for Hexa Fit.

- **Operations:** `+PieceMiniature()`, `+paint(canvas : Canvas) : void`
- **Relations:** realization `IGameMiniature`

#### `PileMiniature` — class

frameworks · `app` · `leaderboard` · Strategy (concrete strategy) · Traces: FR-13

A stack, for Hexa Sort.

- **Operations:** `+PileMiniature()`, `+paint(canvas : Canvas) : void`
- **Relations:** realization `IGameMiniature`

#### `GoalMiniature` — class

frameworks · `app` · `leaderboard` · Strategy (concrete strategy) · Traces: FR-13

The goal tile, for Hexa Merge.

- **Operations:** `+GoalMiniature()`, `+paint(canvas : Canvas) : void`
- **Relations:** realization `IGameMiniature`

**Folder `rendering`**

#### `IBoardRenderer` — interface

frameworks · `app` · `rendering` · Strategy (strategy) · Traces: ADR-0004, NFR-02, C-31

Draws a board view and the tray pieces (paintPiece: a piece is cells of the same topology, so the screen does no geometry), and maps screen positions and gestures back to cell positions and directions: cellAt answers only where hitsCell, and directionOf only where isSwipe. One per topology (C-31: square cells are a new renderer). Every variant's look comes from the neutral CellView (fills bottom to top and a label), so drawing varies by topology, not by variant.

- **Operations:** `+paint(canvas : Canvas, board : BoardView, palette : Map<String, Color>, symbols : bool) : void`, `+paintPiece(canvas : Canvas, piece : PieceView, at : Offset, palette : Map<String, Color>, symbols : bool) : void`, `+hitsCell(position : Offset, board : BoardView) : bool`, `+cellAt(position : Offset, board : BoardView) : List<int>`, `+isSwipe(gesture : Offset) : bool`, `+directionOf(gesture : Offset) : int`, `+cellSize() : double`, `+fitted(board : BoardView, space : Size) : IBoardRenderer`, `+sized(cellSize : double, origin : Offset) : IBoardRenderer`, `+centreOf(position : List<int>) : Offset`, `+pieceCellOffset(piece : PieceView, cell : List<int>) : Offset`, `+paintPreview(canvas : Canvas, cells : Iterable<List<int>>, valid : bool, palette : Map<String, Color>, fill : String, blocked : Iterable<List<int>>, opacity : double) : void`, `+paintSpentCell(canvas : Canvas, cell : CellView, amount : double) : void`, `+paintSpentPiece(canvas : Canvas, piece : PieceView, at : Offset, amount : double) : void`, `+plateOutline(board : BoardView) : Path`, `+largestCell() : double`, `+liftScale() : double`, `+liftRise() : double`, `+stacks() : bool`, `+boundsOf(cells : Iterable<List<int>>) : Rect`, `+paintPieceShadow(canvas : Canvas, piece : PieceView, at : Offset, opacity : double) : void`, `+paintSlotOutline(canvas : Canvas, piece : PieceView, at : Offset) : void`, `+paintSheen(canvas : Canvas, cells : List<List<int>>, tint : Color, progress : double) : void`, `+stackTileCentre(position : List<int>, level : int) : Offset`, `+paintLooseTile(canvas : Canvas, fill : String, palette : Map<String, Color>, at : Offset, light : double, scale : double, opacity : double, flip : double, angle : double, across : double, oldLabel : String, labelScale : double, labelOpacity : double, symbols : bool) : void`, `+paintPlate(canvas : Canvas, board : BoardView, palette : Map<String, Color>) : void`, `+paintCells(canvas : Canvas, board : BoardView, palette : Map<String, Color>, symbols : bool, over : void Function(List<int>)) : void`, `+paintTrayWell(canvas : Canvas, at : Offset, palette : Map<String, Color>) : void`, `+paintRowFrame(canvas : Canvas, first : List<int>, last : List<int>, opacity : double) : void`, `+paintRing(canvas : Canvas, position : List<int>, progress : double) : void`

#### `HexBoardRenderer` — class

frameworks · `app` · `rendering` · Strategy (concrete strategy) · Traces: ADR-0004, C-14

Renders a hexagonal board: axial ⇄ pixel conversion for pointy hexagons (a position is [q, r]; adapted from Red Blob Games, "Hexagonal Grids", https://www.redblobgames.com/grids/hexagons/), each cell's fills as layers and its label, and a symbol per palette key when the preference asks for it (FR-18).

- **Attributes:** `-cellSize: double`, `-origin: Offset`, `-look: ITileLook`, `-sprites: TileSpriteCache`
- **Operations:** `+HexBoardRenderer(cellSize : double, origin : Offset, look : ITileLook, sprites : TileSpriteCache)`, `+paint(canvas : Canvas, board : BoardView, palette : Map<String, Color>, symbols : bool) : void`, `+paintPiece(canvas : Canvas, piece : PieceView, at : Offset, palette : Map<String, Color>, symbols : bool) : void`, `+hitsCell(position : Offset, board : BoardView) : bool`, `+cellAt(position : Offset, board : BoardView) : List<int>`, `+isSwipe(gesture : Offset) : bool`, `+directionOf(gesture : Offset) : int`, `+cellSize() : double`, `+fitted(board : BoardView, space : Size) : HexBoardRenderer`, `+sized(cellSize : double, origin : Offset) : HexBoardRenderer`, `+centreOf(position : List<int>) : Offset`, `+pieceCellOffset(piece : PieceView, relativeCell : List<int>) : Offset`, `+paintPreview(canvas : Canvas, cells : Iterable<List<int>>, valid : bool, palette : Map<String, Color>, fill : String, blocked : Iterable<List<int>>, opacity : double) : void`, `+paintSpentCell(canvas : Canvas, cell : CellView, amount : double) : void`, `+paintSpentPiece(canvas : Canvas, piece : PieceView, at : Offset, amount : double) : void`, `+plateOutline(board : BoardView) : Path`, `+paintPlate(canvas : Canvas, board : BoardView, palette : Map<String, Color>) : void`, `+largestCell() : double`, `+stacks() : bool`, `+liftScale() : double`, `+liftRise() : double`, `+boundsOf(cells : Iterable<List<int>>) : Rect`, `+paintCells(canvas : Canvas, board : BoardView, palette : Map<String, Color>, symbols : bool, over : void Function(List<int>)) : void`, `+paintSheen(canvas : Canvas, cells : List<List<int>>, tint : Color, progress : double) : void`, `+paintRowFrame(canvas : Canvas, first : List<int>, last : List<int>, opacity : double) : void`, `+paintRing(canvas : Canvas, position : List<int>, progress : double) : void`, `+paintTrayWell(canvas : Canvas, at : Offset, palette : Map<String, Color>) : void`, `+paintPieceShadow(canvas : Canvas, piece : PieceView, at : Offset, opacity : double) : void`, `+stackTileCentre(position : List<int>, level : int) : Offset`, `+paintLooseTile(canvas : Canvas, fill : String, palette : Map<String, Color>, at : Offset, light : double, scale : double, opacity : double, flip : double, angle : double, across : double, oldLabel : String, labelScale : double, labelOpacity : double, symbols : bool) : void`, `+paintSlotOutline(canvas : Canvas, piece : PieceView, at : Offset) : void`
- **Relations:** realization `IBoardRenderer`; association `ITileLook` [1] look; association `TileSpriteCache` [1] sprites

#### `BoardPalette` — class

frameworks · `app` · `rendering` · Traces: FR-31, FR-50, NFR-03

Maps the palette keys of the board views (the six tile colors by name, piece-<id> for Hexa Fit pieces, the Merge values, the empty cell, the outline and the ink) to the colors of the current theme, so the presenters name colors and never pick them. Only static: it keeps no state.

- **Operations:** `static +of(context : BuildContext, pieces : int) : Map<String, Color>`, `static +tileKeyOf(key : String) : String`, `static +trayOf(palette : Map<String, Color>) : TrayPainter`
- **Relations:** association `DesignColors` [1] (uses); association `TrayPainter` [1] (creates)

**Folder `theme`**

#### `DesignColors` — class

frameworks · `app` · `theme` · Traces: FR-10, NFR-03

The colors of one theme by token name, read from the constants that tool/generate-ui.mjs writes from docs/ui/tokens.json (design_tokens.g.dart, designColorsByTheme); a theme extension, so every widget asks of(context). The generated file is data, not a class, and is checked by generate-ui --check in CI.

- **Attributes:** `-name: String`, `-colors: Map<String, int>`
- **Operations:** `+DesignColors(name : String)`, `+color(token : String) : Color`, `static +of(context : BuildContext) : DesignColors`, `+gameColor(gameId : String) : Color`, `+name() : String`

**Folder `l10n`**

#### `AppStrings` — class

frameworks · `app` · `l10n` · Traces: FR-10, NFR-06

The texts of the app in one language, read from the constants that tool/generate-ui.mjs writes from docs/ui/l10n/ (app_strings.g.dart, appStringsByLanguage); text replaces each {name} with its argument. Every screen asks of(context), which a StringsScope above the screens answers. The generated file is data, not a class, and is checked by generate-ui --check in CI.

- **Attributes:** `-language: Language`
- **Operations:** `+AppStrings(language : Language)`, `+text(key : String, args : Map<String, Object>) : String`, `static +of(context : BuildContext) : AppStrings`, `+language() : Language`

**Folder `common`**

#### `HowToPlayButton` — class

frameworks · `app` · `common` · Traces: FR-17

The ? button of the app bars that opens how to play for one game (showHowToPlay). It knows no game: the screen passes the HowToPlay of the module it shows.

- **Attributes:** `-howTo: HowToPlay`, `-settings: SettingsViewModel`
- **Operations:** `+HowToPlayButton(howTo : HowToPlay, settings : SettingsViewModel)`, `+build(context : BuildContext) : Widget`
- **Relations:** association `SettingsViewModel` [1] settings

**Folder `launch`**

#### `SplashMotion` — class

frameworks · `app` · `launch` · Traces: NFR-07

The timeline of the loading screen.

- **Attributes:** `-reduced: bool`
- **Operations:** `+SplashMotion(reduced : bool)`, `+leftAt(elapsed : Duration) : double`, `+rightAt(elapsed : Duration) : double`, `+barAt(elapsed : Duration) : double`, `+nameAt(elapsed : Duration) : double`, `+isOver(elapsed : Duration, ready : bool) : bool`, `+sheenAt(elapsed : Duration) : double`, `+waits(elapsed : Duration, ready : bool) : bool`, `+segmentAt(elapsed : Duration, index : int) : double`

#### `SplashScreen` — class

frameworks · `app` · `launch` · Traces: NFR-07

The loading screen: it stays at least its sequence and until the app is ready.

- **Attributes:** `-ready: Future<void>`, `-onSnap: void Function()`, `-onDone: void Function()`
- **Operations:** `+SplashScreen(ready : Future<void>, onSnap : void Function(), onDone : void Function())`, `+build(context : BuildContext) : Widget`
- **Relations:** association `SplashMotion` [1] (creates)

**Folder `rendering/onix`**

#### `ITileLook` — interface

frameworks · `app` · `rendering/onix` · Strategy (strategy) · Traces: C-31, NFR-02, FR-14

How the cells of one game are drawn on the Onix board: the camera, the size and the painting of each tile. The composition root picks one per game (C-31), so the renderer never asks which game it draws.

- **Operations:** `+squash() : double`, `+stacks() : bool`, `+tileShare() : double`, `+largestCell() : double`, `+paintCell(canvas : Canvas, sprites : TileSpriteCache, centre : Offset, radius : double, cell : CellView, palette : Map<String, Color>, symbols : bool) : void`, `+paintPieceCell(canvas : Canvas, sprites : TileSpriteCache, centre : Offset, radius : double, fills : List<String>, palette : Map<String, Color>, symbols : bool) : void`, `+paintSpentCell(canvas : Canvas, centre : Offset, radius : double, cell : CellView) : void`, `+tileCentre(centre : Offset, radius : double, level : int) : Offset`, `+paintLooseTile(canvas : Canvas, sprites : TileSpriteCache, at : Offset, radius : double, fill : String, palette : Map<String, Color>, light : double, scale : double, opacity : double, flip : double, angle : double, across : double, oldLabel : String, labelScale : double, labelOpacity : double, symbols : bool) : void`

#### `StackTileLook` — class

frameworks · `app` · `rendering/onix` · Strategy (concrete strategy) · Traces: FR-50, C-31

Stacks of tiles with their sides, as on a Hexa Sort board.

- **Operations:** `+StackTileLook()`, `+squash() : double`, `+tileShare() : double`, `+largestCell() : double`, `+stacks() : bool`, `+paintCell(canvas : Canvas, sprites : TileSpriteCache, centre : Offset, radius : double, cell : CellView, palette : Map<String, Color>, symbols : bool) : void`, `+paintSpentCell(canvas : Canvas, centre : Offset, radius : double, cell : CellView) : void`, `+tileCentre(centre : Offset, radius : double, level : int) : Offset`, `+paintLooseTile(canvas : Canvas, sprites : TileSpriteCache, at : Offset, radius : double, fill : String, palette : Map<String, Color>, light : double, scale : double, opacity : double, flip : double, angle : double, across : double, oldLabel : String, labelScale : double, labelOpacity : double, symbols : bool) : void`, `+paintPieceCell(canvas : Canvas, sprites : TileSpriteCache, centre : Offset, radius : double, fills : List<String>, palette : Map<String, Color>, symbols : bool) : void`
- **Relations:** realization `ITileLook`

#### `NumberTileLook` — class

frameworks · `app` · `rendering/onix` · Strategy (concrete strategy) · Traces: FR-60, C-31

Numbered tiles whose color follows the value, as on a Hexa Merge board.

- **Attributes:** `-colors: OnixColors`
- **Operations:** `+NumberTileLook()`, `+squash() : double`, `+stacks() : bool`, `+tileShare() : double`, `+largestCell() : double`, `+paintCell(canvas : Canvas, sprites : TileSpriteCache, centre : Offset, radius : double, cell : CellView, palette : Map<String, Color>, symbols : bool) : void`, `+paintSpentCell(canvas : Canvas, centre : Offset, radius : double, cell : CellView) : void`, `+tileCentre(centre : Offset, radius : double, level : int) : Offset`, `+paintLooseTile(canvas : Canvas, sprites : TileSpriteCache, at : Offset, radius : double, fill : String, palette : Map<String, Color>, light : double, scale : double, opacity : double, flip : double, angle : double, across : double, oldLabel : String, labelScale : double, labelOpacity : double, symbols : bool) : void`, `+paintPieceCell(canvas : Canvas, sprites : TileSpriteCache, centre : Offset, radius : double, fills : List<String>, palette : Map<String, Color>, symbols : bool) : void`
- **Relations:** realization `ITileLook`; association `OnixColors` [1] colors

#### `OutlineTileLook` — class

frameworks · `app` · `rendering/onix` · Strategy (concrete strategy) · Traces: FR-31, FR-18, C-31

Flat tiles with an outline, as on the Hexa Lines and Hexa Fit boards; tileKeyOf turns a palette key into the color name whose symbol it shows (FR-18).

- **Attributes:** `-largestCell: double`, `-tileScale: double`, `-tileKeyOf: String Function(String)`
- **Operations:** `+OutlineTileLook(tileScale : double, largestCell : double, tileKeyOf : String Function(String))`, `+largestCell() : double`, `+tileScale() : double`, `+tileKeyOf() : String Function(String)`, `+squash() : double`, `+stacks() : bool`, `+tileShare() : double`, `+paintCell(canvas : Canvas, sprites : TileSpriteCache, centre : Offset, radius : double, cell : CellView, palette : Map<String, Color>, symbols : bool) : void`, `+paintSpentCell(canvas : Canvas, centre : Offset, radius : double, cell : CellView) : void`, `+tileCentre(centre : Offset, radius : double, level : int) : Offset`, `+paintLooseTile(canvas : Canvas, sprites : TileSpriteCache, at : Offset, radius : double, fill : String, palette : Map<String, Color>, light : double, scale : double, opacity : double, flip : double, angle : double, across : double, oldLabel : String, labelScale : double, labelOpacity : double, symbols : bool) : void`, `+paintPieceCell(canvas : Canvas, sprites : TileSpriteCache, centre : Offset, radius : double, fills : List<String>, palette : Map<String, Color>, symbols : bool) : void`
- **Relations:** realization `ITileLook`

#### `TileSpriteCache` — class

frameworks · `app` · `rendering/onix` · Traces: NFR-07

Records each tile once as an image and draws that image afterwards, so a frame does not repaint every tile.

- **Attributes:** `-density: double`, `-sprites: Map<String, TileSprite>`, `-recordings: int`
- **Operations:** `+recordings() : int`, `+TileSpriteCache(density : double)`, `+resolution() : double`, `+draw(canvas : Canvas, key : String, box : Rect, at : Offset, record : void Function(Canvas), scale : double, opacity : double, blend : BlendMode) : void`, `+clear() : void`

#### `OnixColors` — class

frameworks · `app` · `rendering/onix` · Traces: FR-18, NFR-07

The colors derived from the tile tokens of a theme: the face of each Merge value and the tones of the sides, outlines and ink.

- **Attributes:** `-mergeCycle: List<Color>`, `-bright: List<Color>`
- **Operations:** `static +fromTokens(tokens : Map<String, int>) : OnixColors`, `+mergeTile(value : int) : MergeTile`, `static +mergeLabel(value : int) : String`, `static +shade(color : Color, lightness : double, saturation : double) : Color`, `static +luminance(color : Color) : double`, `static +contrast(a : Color, b : Color) : double`, `static +isLight(color : Color) : bool`, `static +highlight(color : Color) : Color`, `static +ink(color : Color) : Color`, `static +inkShadow(color : Color) : Color`, `static +symbol(color : Color) : Color`, `static +stackSideLeft(color : Color) : Color`, `static +stackSideRight(color : Color) : Color`, `static +outlineSideLeft(color : Color) : Color`, `static +outlineSideRight(color : Color) : Color`, `static +outline(color : Color) : Color`, `static +anticipation(color : Color) : Color`

#### `TrayPainter` — class

frameworks · `app` · `rendering/onix` · Traces: FR-31, FR-50

Draws the tray box and its slots in the well colors of the theme.

- **Attributes:** `-well: Color`, `-wellStrong: Color`
- **Operations:** `+TrayPainter(well : Color, wellStrong : Color)`, `+well() : Color`, `+wellStrong() : Color`, `+paintBox(canvas : Canvas, rect : Rect, radius : double) : void`, `+paintStackSlot(canvas : Canvas, centre : Offset, radius : double) : void`, `+paintPieceSlot(canvas : Canvas, rect : Rect) : void`

**Folder `common/onix`**

#### `SyncLook` — enum

frameworks · `app` · `common/onix` · Traces: NFR-07, FR-15

What the sync icon shows: nothing for a guest, synced, a sync running, or offline. Each state has its own shape, not only a color.

- **Literals:** `guest`, `synced`, `syncing`, `offline`

### Hexa Lines (adapters)

**Folder `variants/hexa_lines`**

#### `HexaLinesModule` — class

adapters · `hexablock_adapters` · `variants/hexa_lines` · Traces: C-20, C-22, NFR-01

The Hexa Lines module: builds HexaLinesFactory with the seed, the catalog and the configured radius, assembles the engine and wraps it in a GameSession with its presenter and codec. It saves games (FR-16) and has no levels, so checkLevel accepts none; isBetter is the high-score order (RANK-1).

- **Attributes:** `-catalog: List<LinesPiece>`, `-random: IRandomSource`, `-topology: ITopology`, `-radius: int`, `-presenter: IVariantPresenter<LinesMove, LinesState>`, `-codec: IStateCodec<LinesState>`, `-scoring: IScoringPolicy<LinesState>`, `-clearRule: ILineClearRule<TileColor>`
- **Operations:** `+HexaLinesModule(catalog : List<LinesPiece>, random : IRandomSource, topology : ITopology, radius : int, scoring : IScoringPolicy<LinesState>, clearRule : ILineClearRule<TileColor>, presenter : IVariantPresenter<LinesMove, LinesState>, codec : IStateCodec<LinesState>)`, `+gameId() : String`, `+nameKey() : String`, `+rulesKey() : String`, `+hasLevels() : bool`, `+savesGames() : bool`, `+startSession(levelDocument : String, seed : int) : IPlayableSession`, `+resumeSession(saved : SavedGame, levelDocument : String) : IPlayableSession`, `+checkLevel(document : String) : bool`, `+isBetter(candidate : GameResult, best : GameResult) : bool`, `+headlineOf(records : List<GameResult>) : int`
- **Relations:** realization `IVariantModule`; association `GameSession` (creates); association `GameAssembler` (uses); association `HexaLinesFactory` (creates); association `IVariantPresenter` [1] presenter; association `IStateCodec` [1] codec; association `IScoringPolicy` [1] scoring; association `ILineClearRule` [1] clearRule

#### `LinesPresenter` — class

adapters · `hexablock_adapters` · `variants/hexa_lines` · Strategy (concrete strategy) · Traces: C-20, FR-32, FR-34

Hexa Lines: understands a drop, which becomes a LinesMove (the slot and the anchor that puts the middle of the piece on the chosen cell, found on its ITopology); presents the board colors, the three tray pieces, score and streak. Its tray is pick; it tells no notice.

- **Attributes:** `-topology: ITopology`, `-clearRule: ILineClearRule<TileColor>`
- **Operations:** `+LinesPresenter(topology : ITopology, clearRule : ILineClearRule<TileColor>)`, `+understands(intent : PlayerIntent) : bool`, `+toMove(intent : PlayerIntent, state : LinesState) : LinesMove`, `+present(state : LinesState, phase : PhaseKind) : SessionView`, `+noticeOf(events : List<GameEvent>, state : LinesState) : Notice`, `+rowsFilledBy(state : LinesState, cells : List<List<int>>) : List<List<List<int>>>`
- **Relations:** realization `IVariantPresenter<LinesMove, LinesState>`; association `SessionView` (creates); association `ITopology` [1] topology; association `HudFigure` (uses); association `ILineClearRule` [1] clearRule

#### `AssetLinesCatalog` — class

adapters · `hexablock_adapters` · `variants/hexa_lines` · Traces: FR-31, LINES-5, C-31

Loads the Hexa Lines piece catalog from its configuration asset (assets/catalogs/hexa-lines.json, LINES-5) through IAssetReader and builds its LinesPieces, in the order of the asset, which the random draws index (a saved game keeps its tray; after a catalog change its next draws come from the new catalog): it reads, so it is named after where the catalog comes from, not as a mapper (AM-77). It checks the asset when it reads it. The composition root loads it once and gives the catalog to HexaLinesModule.

- **Invariant:** Refuses an empty catalog (catalog-empty), an unknown color (lines-piece-color) and, through LinesPiece, a shape outside 1 to 5 cells (lines-piece-size).
- **Attributes:** `-assets: IAssetReader`, `-topology: ITopology`, `-path: String`
- **Operations:** `+AssetLinesCatalog(assets : IAssetReader, topology : ITopology, path : String)`, `+load() : Future<List<LinesPiece>> {exception InvalidValueError}`
- **Relations:** association `IAssetReader` [1] assets; association `LinesPiece` (creates); association `JsonFields` [1] (reads)

#### `LinesStateMapper` — mapper

adapters · `hexablock_adapters` · `variants/hexa_lines` · Traces: FR-16, NFR-05

LinesState ⇄ saved-game payload (JSON with primitives, source cursor included). decode rebuilds the board in the injected topology and the piece source from the catalog recipe and random.atState(cursor).

- **Attributes:** `-topology: ITopology`, `-random: IRandomSource`, `-catalog: List<LinesPiece>`
- **Operations:** `+LinesStateMapper(topology : ITopology, random : IRandomSource, catalog : List<LinesPiece>)`, `+encode(state : LinesState) : String`, `+decode(payload : String) : LinesState {exception InvalidValueError}`
- **Relations:** realization `IStateCodec<LinesState>`; association `ITopology` [1] topology; association `IRandomSource` [1] random

### Hexa Fit (adapters)

**Folder `variants/hexa_fit`**

#### `HexaFitModule` — class

adapters · `hexablock_adapters` · `variants/hexa_fit` · Traces: C-20, C-22, NFR-01

Hexa Fit variant module in layer 3: parses levels through FitLevelMapper, assembles HexaFitFactory on the clock port, saves and resumes games with FitStateMapper behind a FitSessionCodec per session (pieces, rotations, moves, elapsed time and undo/redo history; FR-16), and compares results under RANK-1.

- **Attributes:** `-levelMapper: FitLevelMapper`, `-clock: IClock`, `-presenter: ILevelPresenter<FitLevel, FitMove, FitState>`, `-levels: LevelMapper`
- **Operations:** `+HexaFitModule(levelMapper : FitLevelMapper, clock : IClock, presenter : ILevelPresenter<FitLevel, FitMove, FitState>, levels : LevelMapper)`, `+gameId() : String`, `+nameKey() : String`, `+rulesKey() : String`, `+hasLevels() : bool`, `+savesGames() : bool`, `+startSession(levelDocument : String, seed : int) : IPlayableSession`, `+resumeSession(saved : SavedGame, levelDocument : String) : IPlayableSession`, `+checkLevel(document : String) : bool`, `+isBetter(candidate : GameResult, best : GameResult) : bool`, `+headlineOf(records : List<GameResult>) : int`, `static -sessionCodec(mapper : FitStateMapper, capabilities : CapabilitySet) : FitSessionCodec`
- **Relations:** realization `IVariantModule`; association `GameSession` (creates); association `GameAssembler` (uses); association `HexaFitFactory` (creates); association `FitLevelMapper` [1] levelMapper; association `ILevelPresenter` [1] presenter; association `FitStateMapper` (creates); association `FitSessionCodec` (creates); association `LevelMapper` [1] levels

#### `FitStateMapper` — mapper

adapters · `hexablock_adapters` · `variants/hexa_fit` · Traces: FR-16, FR-45, FIT-5, NFR-05

FitState ⇄ saved-game payload (JSON with placed and free pieces in their current rotation, move count, elapsed time and undo/redo snapshot stacks).

- **Attributes:** `-topology: ITopology`
- **Operations:** `+FitStateMapper(topology : ITopology)`, `+encode(state : FitState) : String`, `+encodeSession(state : FitState, elapsed : Duration, past : List<FitSnapshot>, future : List<FitSnapshot>) : String`, `+decode(payload : String) : FitState {exception InvalidValueError}`, `+decodeSession(payload : String) : DecodedFitSession {exception InvalidValueError}`
- **Relations:** realization `IStateCodec<FitState>`; association `ITopology` [1] topology

#### `FitSessionCodec` — class

adapters · `hexablock_adapters` · `variants/hexa_fit` · Traces: FR-16, FR-45, FIT-5

The codec of one Fit session: encode saves, with the state, the time and the undo and redo stacks its factory tracks; decode reads the state back. One per session.

- **Attributes:** `-mapper: FitStateMapper`, `-history: RedoableSnapshotHistory<FitState, FitSnapshot>`, `-stopwatch: GameStopwatch<FitState>`
- **Operations:** `+FitSessionCodec(mapper : FitStateMapper, history : RedoableSnapshotHistory<FitState, FitSnapshot>, stopwatch : GameStopwatch<FitState>)`, `+encode(state : FitState) : String`, `+decode(payload : String) : FitState {exception InvalidValueError}`
- **Relations:** realization `IStateCodec<FitState>`; association `FitStateMapper` [1] mapper; association `RedoableSnapshotHistory` [1] history; association `GameStopwatch` [1] stopwatch

#### `FitPresenter` — class

adapters · `hexablock_adapters` · `variants/hexa_fit` · Strategy (concrete strategy) · Traces: C-20, FR-41, FR-42, FR-44, FR-40, FIT-8

Hexa Fit: understands drop (PlaceFitPiece for a free piece, RelocateFitPiece for a placed piece), lift (RemoveFitPiece of the piece at that cell) and rotate (RotateFitPiece by signed steps); presents covered cells by piece, all level pieces in their current orientation (placed ones marked isPlaced) and the moves. The middle of a piece is found on the ITopology it receives (C-31). The level is absent until forLevel gives one.

- **Attributes:** `-topology: ITopology`, `-level: FitLevel`
- **Operations:** `+FitPresenter(topology : ITopology)`, `+forLevel(level : FitLevel) : IVariantPresenter<FitMove, FitState>`, `+understands(intent : PlayerIntent) : bool`, `+toMove(intent : PlayerIntent, state : FitState) : FitMove`, `+present(state : FitState, phase : PhaseKind) : SessionView`, `+noticeOf(events : List<GameEvent>, state : FitState) : Notice`, `+rowsFilledBy(state : FitState, cells : List<List<int>>) : List<List<List<int>>>`
- **Relations:** realization `ILevelPresenter<FitLevel, FitMove, FitState>`; association `SessionView` (creates); association `ITopology` [1] topology; association `FitLevel` (reads); association `HudFigure` (uses)

#### `FitLevelMapper` — mapper

adapters · `hexablock_adapters` · `variants/hexa_fit` · Builder (director) · Traces: FR-04, FR-14, ADR-0006

Level document → FitLevel through a new FitLevelBuilder per level, so every check of the format runs, the registered-topology check included.

- **Attributes:** `-topologies: TopologyRegistry`, `-levels: LevelMapper`
- **Operations:** `+FitLevelMapper(topologies : TopologyRegistry, levels : LevelMapper)`, `+toLevel(document : String) : FitLevel {exception InvalidValueError}`, `+topologyOf(document : String) : ITopology`, `+topologyIn(dto : LevelDto) : ITopology`, `+levelIn(dto : LevelDto) : FitLevel`
- **Relations:** association `TopologyRegistry` [1] topologies; association `LevelMapper` [1] levels; association `FitLevelBuilder` (creates); association `JsonFields` [1] (reads)

### Hexa Sort (adapters)

**Folder `variants/hexa_sort`**

#### `HexaSortModule` — class

adapters · `hexablock_adapters` · `variants/hexa_sort` · Traces: C-20, C-22, NFR-01

Hexa Sort variant module in layer 3: parses levels through SortLevelMapper, assembles HexaSortFactory on the random port, saves and resumes games with SortStateMapper (stacks, goals, moves, score and seeded generator cursor; FR-16), and compares results under RANK-1.

- **Attributes:** `-levelMapper: SortLevelMapper`, `-random: IRandomSource`, `-presenter: ILevelPresenter<SortLevel, SortMove, SortState>`, `-levels: LevelMapper`, `-scoring: IScoringPolicy<SortState>`, `-cascade: ICascadeRule`
- **Operations:** `+HexaSortModule(levelMapper : SortLevelMapper, random : IRandomSource, scoring : IScoringPolicy<SortState>, cascade : ICascadeRule, presenter : ILevelPresenter<SortLevel, SortMove, SortState>, levels : LevelMapper)`, `+gameId() : String`, `+nameKey() : String`, `+rulesKey() : String`, `+hasLevels() : bool`, `+savesGames() : bool`, `+startSession(levelDocument : String, seed : int) : IPlayableSession`, `+resumeSession(saved : SavedGame, levelDocument : String) : IPlayableSession`, `+checkLevel(document : String) : bool`, `+isBetter(candidate : GameResult, best : GameResult) : bool`, `+headlineOf(records : List<GameResult>) : int`
- **Relations:** realization `IVariantModule`; association `GameSession` (creates); association `GameAssembler` (uses); association `HexaSortFactory` (creates); association `SortLevelMapper` [1] levelMapper; association `ILevelPresenter` [1] presenter; association `SortStateMapper` (creates); association `LevelMapper` [1] levels; association `IScoringPolicy` [1] scoring; association `ICascadeRule` [1] cascade

#### `SortStateMapper` — mapper

adapters · `hexablock_adapters` · `variants/hexa_sort` · Traces: FR-16, NFR-05

SortState ⇄ saved-game payload (JSON with board stacks, the three tray slots (a list of stacks or null), goals, moves, score and seeded generator cursor). decode restores the seeded source via source.restoredAt(cursor). decode refuses a payload without "tray", such as one saved with one offered stack, with InvalidValueError (check sort-state).

- **Attributes:** `-topology: ITopology`, `-source: IPieceSource<ColorStack>`
- **Operations:** `+SortStateMapper(topology : ITopology, source : IPieceSource<ColorStack>)`, `+encode(state : SortState) : String`, `+decode(payload : String) : SortState {exception InvalidValueError}`
- **Relations:** realization `IStateCodec<SortState>`; association `ITopology` [1] topology; association `IPieceSource` [1] source

#### `SortPresenter` — class

adapters · `hexablock_adapters` · `variants/hexa_sort` · Strategy (concrete strategy) · Traces: C-20, FR-51, FR-54, SORT-6

Hexa Sort: understands a drop, which becomes a SortMove of that slot and cell; presents the stacks as fills bottom to top, each offered stack as a tray piece of one cell that carries all its tiles, and the blocks, score and moves; with its level (forLevel) the blocks read against the goal, the moves tell the next star limit and the stars in play are shown. Its tray is pick, with the hint sortDragStack; it tells no notice. The level is absent until forLevel gives one.

- **Attributes:** `-level: SortLevel`
- **Operations:** `+SortPresenter()`, `+forLevel(level : SortLevel) : IVariantPresenter<SortMove, SortState>`, `+understands(intent : PlayerIntent) : bool`, `+toMove(intent : PlayerIntent, state : SortState) : SortMove`, `+present(state : SortState, phase : PhaseKind) : SessionView`, `+noticeOf(events : List<GameEvent>, state : SortState) : Notice`, `+rowsFilledBy(state : SortState, cells : List<List<int>>) : List<List<List<int>>>`
- **Relations:** realization `ILevelPresenter<SortLevel, SortMove, SortState>`; association `SessionView` (creates); association `SortLevel` (reads); association `HudFigure` (uses)

#### `SortLevelMapper` — mapper

adapters · `hexablock_adapters` · `variants/hexa_sort` · Builder (director) · Traces: FR-04, FR-14, ADR-0006

Level document → SortLevel through a new SortLevelBuilder per level, so every check of the format runs, the registered-topology check included.

- **Attributes:** `-topologies: TopologyRegistry`, `-levels: LevelMapper`
- **Operations:** `+SortLevelMapper(topologies : TopologyRegistry, levels : LevelMapper)`, `+toLevel(document : String) : SortLevel {exception InvalidValueError}`, `+topologyOf(document : String) : ITopology`
- **Relations:** association `TopologyRegistry` [1] topologies; association `LevelMapper` [1] levels; association `SortLevelBuilder` (creates); association `JsonFields` [1] (reads)

### Hexa Merge (adapters)

**Folder `variants/hexa_merge`**

#### `HexaMergeModule` — class

adapters · `hexablock_adapters` · `variants/hexa_merge` · Traces: C-20, C-22, NFR-01

The Hexa Merge module: builds HexaMergeFactory with the seed, the configured radius, target 2048 and the spawn odds it receives (fourPerHundred, 10 by default), assembles the engine and wraps it in a GameSession with its presenter and codec. It saves games (FR-16) and has no levels; isBetter is the high-score order.

- **Attributes:** `-random: IRandomSource`, `-topology: ITopology`, `-radius: int`, `-presenter: IVariantPresenter<MergeMove, MergeState>`, `-codec: IStateCodec<MergeState>`, `-fourPerHundred: int`, `-scoring: IScoringPolicy<MergeState>`, `-slideRule: ISlideMergeRule<NumberTile>`
- **Operations:** `+HexaMergeModule(random : IRandomSource, topology : ITopology, radius : int, scoring : IScoringPolicy<MergeState>, slideRule : ISlideMergeRule<NumberTile>, presenter : IVariantPresenter<MergeMove, MergeState>, codec : IStateCodec<MergeState>, fourPerHundred : int)`, `+gameId() : String`, `+nameKey() : String`, `+rulesKey() : String`, `+hasLevels() : bool`, `+savesGames() : bool`, `+startSession(levelDocument : String, seed : int) : IPlayableSession`, `+resumeSession(saved : SavedGame, levelDocument : String) : IPlayableSession`, `+checkLevel(document : String) : bool`, `+isBetter(candidate : GameResult, best : GameResult) : bool`, `+headlineOf(records : List<GameResult>) : int`
- **Relations:** realization `IVariantModule`; association `GameSession` (creates); association `GameAssembler` (uses); association `HexaMergeFactory` (creates); association `IVariantPresenter` [1] presenter; association `IStateCodec` [1] codec; association `IScoringPolicy` [1] scoring; association `ISlideMergeRule` [1] slideRule

#### `MergePresenter` — class

adapters · `hexablock_adapters` · `variants/hexa_merge` · Strategy (concrete strategy) · Traces: C-20, FR-61, FR-64, FR-65, MERGE-1

Hexa Merge: understands a swipe, which becomes a MergeMove; presents tile values as labels and fills, no tray (TrayUse none) with the hints mergeSwipe and mergeRule, the score and, once reached, the target. The first time the target tile forms (its event target-reached), noticeOf answers mergeReachedTitle with the target the factory configures (MergeState.target()), never a fixed 2048 (MERGE-1, FR-64).

- **Operations:** `+MergePresenter()`, `+understands(intent : PlayerIntent) : bool`, `+toMove(intent : PlayerIntent, state : MergeState) : MergeMove`, `+present(state : MergeState, phase : PhaseKind) : SessionView`, `+noticeOf(events : List<GameEvent>, state : MergeState) : Notice`, `+rowsFilledBy(state : MergeState, cells : List<List<int>>) : List<List<List<int>>>`
- **Relations:** realization `IVariantPresenter<MergeMove, MergeState>`; association `SessionView` (creates); association `HudFigure` (uses)

#### `MergeStateMapper` — mapper

adapters · `hexablock_adapters` · `variants/hexa_merge` · Traces: FR-16, NFR-05

MergeState ⇄ saved-game payload (source cursor included). decode rebuilds the board in the injected topology and the tile source from the spawn recipe and random.atState(cursor).

- **Attributes:** `-topology: ITopology`, `-random: IRandomSource`, `-fourPerHundred: int`
- **Operations:** `+MergeStateMapper(topology : ITopology, random : IRandomSource, fourPerHundred : int)`, `+encode(state : MergeState) : String`, `+decode(payload : String) : MergeState {exception InvalidValueError}`
- **Relations:** realization `IStateCodec<MergeState>`; association `ITopology` [1] topology; association `IRandomSource` [1] random


<!-- END GENERATED CLASS-REFERENCE -->

## 16. Glossary (Spanish – English)

One name per concept, used in code, tests, diagrams and documents.

| Español | English | Class | Traces |
|---|---|---|---|
| tablero | board | `Board<TCell>` | C-19, ADR-0004 |
| celda | cell | a `Coordinate` of a board | C-19, game-rules *Terms* |
| coordenada | coordinate | `Coordinate` | ADR-0004 |
| topología | topology | `ITopology`, `HexTopology` | ADR-0004, C-31 |
| registro de topologías | topology registry | `TopologyRegistry` | ADR-0004, C-31 |
| eje | axis | an `int` below `ITopology.axisCount` | LINES-1 |
| dirección | direction | an `int` below `ITopology.directionCount` | FR-61 |
| línea | line (row) | a `List<Coordinate>` from `rowsAlong` | LINES-1, FR-33 |
| paso de rotación | rotation step | an `int` given to `ITopology.rotate` and `FitPiece.rotated` | FR-42, FIT-4 |
| forma | shape | `Shape` | FR-31, FIT-2 |
| color | color | `TileColor` | FR-31, FR-50 |
| motor | engine | `GameEngine` | C-19, C-19c |
| reglas | rules | `IGameRules` | C-19, C-06 |
| jugada | move | `TMove`, `LinesMove`, `FitMove`, `SortMove`, `MergeMove` | C-19, FR-03 |
| estado de la partida | game state | `TState` | C-19 |
| partida | game | one `GameEngine` run, seen as an `IPlayableSession` | FR-03 |
| sesión de juego | game session | `GameSession`, `IPlayableSession` | C-20, C-22 |
| partida activa | active game | `SessionManager` | C-22, FR-03 |
| fase | phase | `GamePhase` | C-19c |
| evento | event | `GameEvent` | C-06, FR-09 |
| causa del cambio | change cause | `ChangeCause` | C-19c, FR-45, FIT-5 |
| oyente | listener | `IStateListener`, `ISessionListener` | C-06 |
| efecto (en pantalla) | effect | an effect of `SessionUpdate` | FR-09, C-20 |
| capacidad | capability | `CapabilitySet` | C-21 |
| deshacer / rehacer | undo / redo | `IUndoable`, `IRedoable` | FR-45, FR-66 |
| foto (de deshacer) | snapshot | `FitSnapshot`, `MergeSnapshot` | FIT-4, SCORE-2, MERGE-4 |
| historial | history | `SnapshotHistory` | FR-45, FR-66 |
| semilla | seed | an `int` (0 .. 2^32 − 1) | NFR-05, SORT-6 |
| fuente aleatoria | random source | `IRandomSource`, `Mulberry32` | NFR-05, ADR-0011 |
| fuente de piezas | piece source | `IPieceSource` | FR-31, FR-40, FR-51, FR-63 |
| receta | recipe | `IPieceRecipe` | SORT-6, FR-63 |
| reloj | clock | `IClock` | NFR-05, FIT-5 |
| cronómetro | stopwatch | `GameStopwatch` | FR-44, FIT-5 |
| puntaje | score | an `int` | FR-05, SCORE-1, SCORE-2, LINES-3 |
| estrellas | stars | an `int` (1–3) | FIT-3, SORT-7 |
| resultado | result | `GameResult` | FR-08, RANK-1 |
| estadística | statistic | a key → value pair of `GameOutcome` and `GameResult` | P-1, NFR-01 |
| dueño del progreso | progress owner | `ProgressOwner` (guest or account) | FR-11, FR-15 |
| desenlace | outcome | `GameOutcome` | C-19e |
| modelo de progreso | progress model | `IProgressModel` | C-19e, RANK-1 |
| política de puntaje | scoring policy | `IScoringPolicy` | FR-05, C-19e |
| nivel | level | `FitLevel`, `SortLevel` | FR-04, FR-46, FR-55 |
| cabecera de nivel | level header | `LevelHeader` | FR-04, FR-14 |
| catálogo de niveles | level catalog | `LevelCatalog` | FR-02, FR-14 |
| pieza | piece | `LinesPiece`, `FitPiece` | FR-31, FR-40, FIT-2 |
| bandeja | tray | `Tray` | FR-31 |
| figura | figure | the `Shape` of a `FitLevel` | FR-40, FIT-1 |
| pila | stack | `ColorStack` | FR-50, SORT-1 |
| ficha | tile | a tile of a `ColorStack` (Sort); `NumberTile` (Merge) | FR-50, FR-60 |
| ficha numérica | number tile | `NumberTile` | FR-60, ADR-0010 |
| bloque superior | top block | `TopBlock` | SORT-1, SORT-4 |
| cascada | cascade transfer | `CascadeTransferRule` | SORT-1..4 |
| fusión | merge | `IMergeable`, `SlideMergeRule` | FR-62, MERGE-2 |
| aparición de ficha | tile spawn | `TileSpawn` | FR-63 |
| ficha objetivo | target tile | `TargetReached` | FR-64, MERGE-1 |
| clasificación | leaderboard | `LeaderboardEntry` | FR-13, RANK-1 |
| variante | variant | `IVariantModule` | C-20, NFR-01 |
| intención del jugador | player intent | `PlayerIntent` | C-20, FR-03 |
| vista | view | `SessionView` | C-20, FR-03 |
| partida guardada | saved game | `SavedGame` | FR-16 |
| última partida (Continuar) | last played | `LastPlayed`, `ISavedGameRepository.lastPlayed` | FR-19 |
| preferencias | preferences | `Preferences` | FR-09, FR-10, FR-18 |
| credenciales | credentials | `Credentials` | FR-11, NFR-06 |
| caso de uso | use case | `<Name>UseCase` with `execute`, behind its input port `I<Name>UseCase` | C-22 |
| puerto | port | input and output ports | C-05, NFR-02 |
| adaptador | adapter | layer-3 and layer-4 classes that implement ports | C-05, NFR-02 |
| presentador | presenter | `IVariantPresenter` and its implementations (they also turn intents into moves) | C-20 |
| modelo de vista | view model | `ViewModel` and its subclasses | ADR-0007 |
| Builder (patrón) | builder | `BoardBuilder`, `FitLevelBuilder`, `SortLevelBuilder` | ADR-0006 |
| fábrica | factory | `IGameFactory` | C-06, C-19 |
| conectividad | connectivity | `IConnectivity` | FR-15 |
