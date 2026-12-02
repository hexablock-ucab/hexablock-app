# Domain model (D1)

The classes of the generic engine, of the four variants and of the layers around them: what each class holds, what it does, which requirement or game rule it serves, its layer and its pattern.
It is the base of the class diagram (D7) and of the code.

- **Source of truth.** [`docs/diagrams/class-model.json`](diagrams/class-model.json) holds the model as data. The class diagram views in `docs/diagrams/` and the sections of this document marked *generated* come from it; the rest is written by hand. Change the model and regenerate; never edit a generated section. `node tool/class-model/generate.mjs --check`, which CI runs, also fails when the model breaks a rule of section 1.
- **Traces.** Each class cites requirement IDs (`docs/requirements.md`), game rules (`docs/game-rules.md`), ADRs or, where a class exists because of a finding of the domain-model review of 2026-12-01, that finding (`MD-nn`, task 0009).
- **Status.** The layout follows ADR-0003, ADR-0004, ADR-0006 and ADR-0007, plus ADR-0010 (the client has no value objects) and ADR-0011 (the generator implementation is an adapter), both proposed in the pull requests of task 0009. The model has 187 classes and 7 named records. Nothing here is code yet.

## 1. Conventions

- **Immutable game state.** Every state, board and game value is immutable: an operation returns a new object (`board.withCell(at, cell)`). Only a few holders change over time, and only through their own operations: `GameEngine` (the current state and phase), `GameSession`, the undo histories, the stopwatch, the registries, the builders, the services that hold the active session and the view models.
- **Private attributes, queries where they are read.** Every attribute is private (`-`). A value that another class needs (a screen, a mapper, a use case) is read through a query named after what the reader needs, only where some class reads it: `score() : int`, `isCovered() : bool`, `orientationOf(piece) : int`. In Dart it is a getter. There is no `{readOnly}`, no derived attribute (a computed value is a query, `height()`), no mechanical `getX()` and no setter. A state's codec reads the whole state, so the states answer every value they hold; a snapshot is read only by its originator, through package (`~`) queries (GoF Memento's wide interface).
- **Interfaces have operations only.** `ITopology.directionCount()`, `IRandomSource.state()`, `IPieceSource.cursor()`, `VariantModule.gameId()`, `PlayableSession.view()`.
- **Behavior with the data.** The game rules live in the domain, next to the data they protect. Each variant's state owns its transitions (`LinesState.withPiecePlaced`, `SortState.withCascade`, `MergeState.afterSlide`, `FitState.withRotated`) and the questions about itself (`FitState.canPlace`, `SortState.hasEmptyCell`); the variant's rules orchestrate them in the steps of the engine's cycle. The use cases hold the application rules (section 12) and decide no game rule.
- **No value objects (C-32, ADR-0010).** A single value is a Dart primitive or core type (`int`, `String`, `DateTime`); a closed set is an `enum` (`TileColor`, `PhaseKind`, `Language`); a small group of values without behavior is a record (`({bool accepted, String reason})`). A class with behavior stays a class even when it holds one value (`NumberTile` carries the merge capability, `Coordinate` is the key of the board). Section 14 lists where each invariant is checked.
- **Invariants at creation.** A constructor, named constructor or builder refuses a value out of range with `InvalidValueError`; its `check` names the failed check of the level format when a level is refused. An invariant names only what the constructor can check from its arguments; how a state evolves (a score that only grows) is kept by its transitions, not claimed as an invariant.
- **Library-private constructors.** `Board`, `FitLevel` and `SortLevel` have a constructor drawn with `~`: only `BoardBuilder`, `FitLevelBuilder` and `SortLevelBuilder`, which run the checks, call them. Dart has no package visibility, so each class and its builder share one library (`part` files), or the constructor is marked `@internal`.
- **Entities.** Every class of layer 1 is an entity in the sense of Clean Architecture: it holds critical business rules (Martin, ch. 20). No class carries an `«Entity»` stereotype; the layer already says it. Three of them also have an identity the content does not give, and compare by it (`operator ==` on the id): `FitLevel` and `SortLevel` keep their id across versions, and two equal Fit pieces are still two pieces (FIT-2). Each one carries the operations that protect its rules: a level builds its own empty board and hands out its tray (`FitLevel.emptyFigure()`, `SortLevel.trayRecipe()`), and a piece says which cells it covers in each orientation (`FitPiece.cellsAt(anchor, steps)`).
- **Data without behavior.** A class whose only operations read its values shows why with its stereotype: `«DTO»` (layer 3), `«Request Model»` and `«Response Model»` (the data a use case takes and answers, Martin, ch. 22), `«Event»` (the engine's notifications), `«Memento»` (undo snapshots) and `«Error»`. Any other group of values without behavior is a record (section 14).
- **No aggregates, domain services or domain events.** No invariant spans several objects that must be loaded and saved as one unit, and the engine's events are Observer notifications that live during one game.
- **Constructors.** Every concrete class shows its unnamed constructor with what it receives, so the diagram shows what is injected where (DIP, assignment §3.2): an operation named like the class, with its parameters, without return type and without stereotype (`+GameEngine(rules : IGameRules<TCell, TMove, TState>, initial : TState)`). The named constructors are static operations that return the class (`LinesState.start(board, source) : LinesState`, `Credentials.forRegistration(…) : Credentials`). Every other operation shows its return type, `void` included.
- **Relations.** Generalization, realization, association, aggregation, composition and `«bind»`. There are no dependencies: a class that creates, uses, raises or sends another is linked to it by an association whose label says how (`creates`, `uses`, `raises`, `sends`).
- **Types.** A type is written alone, without `?` and without `[0..1]` (`score : int`). Where a value may be absent, the summary of the class says so and the Dart code declares it nullable. `List`, `Set`, `Map`, `Future` and `Stream` are the Dart core types; `({…})` is a record.

## 2. Layers and packages

| Layer | Package (ADR-0003) | Folders | Holds |
|---|---|---|---|
| 1. Domain | `hexablock_engine` | `core/geometry`, `core/board`, `core/errors`, `core/engine`, `core/rules`, `core/phases`, `core/events`, `core/capabilities`, `core/memento`, `core/random`, `core/pieces`, `core/time`, `core/progress`, `core/levels`; `variants/<id>/` | The generic engine and, per variant, its factory, rules, states, moves, builders and events. Pure Dart. |
| 2. Use cases | `hexablock_application` | `ports/input`, `services`, `ports/output`, `variants`, `session` | Input ports and the services that implement them, output ports, the variant contract (`VariantModule`, `PlayableSession`), the generic `GameSession` and the request and response models. Pure Dart. |
| 3. Interface adapters | `hexablock_adapters` | `levels`, `persistence`, `remote`, `system`, `random`, `presentation`, `variants/<id>/` | Repositories, gateways, DTOs, mappers, the clock, the generator, the view models and, per variant, its module, presenter and codec or level mapper. Pure Dart. |
| 4. Frameworks and drivers | `app/` | `game`, `rendering`, `platform`, `composition` | The game screen, the board renderer, the audio facade, the Flutter-plugin adapters (preferences, secure storage, assets) and the composition root. |

Dependencies point inward only (C-05). The ports the domain calls (`Clock`) and the interfaces it uses internally (`ITopology`, `IRandomSource`, `IPieceSource`) live in the domain; the ports the use cases call live in layer 2. Layer 3 declares `IAssetReader` for its own mappers, so it does not import Flutter. The adapters that need a Flutter plugin (`SharedPreferencesRepository`, `SecureSessionStore`, `FlutterAssetReader`) live in `app/`, so `hexablock_adapters` stays pure Dart (MD-14).

## 3. The generic engine

`GameEngine<TCell, TMove, TState>` is a concrete class. It runs the same cycle for every move of every variant (C-19c) and delegates each step that varies to the variant's `IGameRules` (Strategy):

1. **Accept.** The current `GamePhase` says whether it accepts moves; a paused or finished game refuses them.
2. **Validate.** `rules.validate(state, move)` returns a record: accepted, or refused with a translation key. A refused move changes nothing; the engine notifies a change with cause `moveRejected` and the key in `rejection`.
3. **Apply.** `rules.apply(state, move)` returns the new state (place the piece, slide the tiles, count the move).
4. **Resolve.** `rules.resolve(state)` settles the consequences and returns the settled state and the variant's events (lines cleared, cascade, merges, spawned tile). **Every variant scores here:** its rules call their `IScoringPolicy` in resolve, after the consequences are known, so the engine has no scoring step. In Merge the merges happen while sliding, in apply, and resolve scores them (MD-21).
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
| `LineClearRule` | `TCell` |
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
| `IVariantPresenter` | `TMove`, `TState` |
| `IStateCodec` | `TState` |
| `GameSession` | `TCell`, `TMove`, `TState` |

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
| Move type | type argument `TMove`, and `IVariantPresenter.toMove` from the neutral `PlayerIntent` | `LinesMove` | `FitMove` | `SortMove` | `MergeMove` |
| Resolution rule | `IGameRules.resolve`, with the reusable `LineClearRule`, `SlideMergeRule` or a variant class | `LineClearRule` | none | `CascadeResolver` | `SlideMergeRule` |
| Piece source | `IPieceSource<TPiece>`: `SeededPieceSource` with an `IPieceRecipe`, or `FixedPieceSource` | `CatalogRecipe` | `FixedPieceSource` | `StackRecipe` | `TileSpawnRecipe` |
| End of game | `IGameRules.evaluate` → `GameEnd` → `GamePhase` | no piece fits | figure covered | goal / board full | no move changes the board |
| Progress model | `IProgressModel`, created by the factory | `HighScoreProgress` | `FitLevelProgress` | `SortLevelProgress` | `HighScoreProgress` |
| Undo | `CapabilitySet` with `IUndoable` / `IRedoable` (`SnapshotHistory` over an `ISnapshotable` state) | none | unlimited, with redo | none | one move |
| Scoring (§3.1) | `IScoringPolicy<TState>`, created by the factory | `LinesScoringPolicy` | none | `SortScoringPolicy` | `MergeScoringPolicy` |

The changes the jury may ask for (§3.1) land in the same places: a new board size is a radius in the composition root or a level file; a different scoring policy is a new `IScoringPolicy` class and one line in the variant's factory; a new piece shape is a catalog entry (Lines, LINES-5) or a level file (Fit).

## 4. Geometry and board

- **Coordinates.** `Coordinate` holds a list of integers and compares by content (it is the key of the board's map). The topology defines how many there are and checks them (`ITopology.isValid`). `HexTopology` reads them as axial `[q, r]` (Red Blob Games, cited in the class). Only the topology and the board renderer of the same topology interpret the numbers; the layer-3 mappers copy them to and from JSON. Rules, shapes and the board ask the topology for neighbors, axes, directions, rotation and the fixed order of cells (ADR-0004, game-rules *Terms*). Directions and axes are integers below `directionCount` and `axisCount`.
- **Board.** `Board<TCell>` is generic only in its content; it receives its topology when it is built, and it is the Strategy context of `ITopology`. The assignment's `HexBoard<TCell>` is a `Board<TCell>` built with a `HexTopology`. `BoardBuilder` builds a regular board (`regular(radius)`) or an arbitrary one (a Fit figure) and checks it (ADR-0006).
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
- **Reaching 2048 is a notice, not a phase** (MERGE-1, FR-64).
- **Pause hides the board when the game is timed.** The rule is the variant's: `HexaFitFactory` builds the `CapabilitySet` that answers true to `hidesBoardWhilePaused()`, and `GameSession` copies it into `SessionView.boardHidden` while the phase is paused, so the player cannot study a Fit level with the clock stopped (FIT-6). The screen only obeys the flag (MD-22).

## 6. Engine events (Observer)

The engine is the subject. Listeners register on it as `IStateListener<TState>` and receive one `StateChange` per change of the game (C-06): the state before and after, its `cause`, the variant's events, the phase after and, for a refused move, the translation key. What the engine itself reports travels as cause and phase; the events are only the variant's.

| Cause | When | `SnapshotHistory` | `GameStopwatch` | `GameSession` | Traces |
|---|---|---|---|---|---|
| `moveApplied` | a move passed validation and was applied | keeps `before.toSnapshot()`; clears the redo stack | starts on the first one | sends an update | C-19c, FIT-4, FIT-5, FR-45 |
| `moveRejected` | validation refused the move | — | — | sends an update with the rejection | C-19c, FR-41 |
| `restored` | undo or redo replaced the state | refreshes `latest` only | — | sends an update | FR-45, FR-66 |
| `paused` | the game was paused | — | pauses | sends an update (board hidden if the variant asks) | FIT-5, FIT-6 |
| `resumed` | the game was resumed | — | resumes | sends an update | FIT-5 |

| Event (`kind`) | Published by | When | `cells` | Traces |
|---|---|---|---|---|
| `LinesCleared` (`lines-cleared`) | `HexaLinesRules` | a move cleared lines | the cleared cells | FR-33 |
| `StackTransferred` (`stack-transferred`) | `CascadeResolver` | a top block moved | `[from, to]` | FR-52, SORT-1 |
| `BlockRemoved` (`block-removed`) | `CascadeResolver` | a block of 10 or more left the board | `[at]` | FR-53, SORT-4 |
| `TilesMerged` (`tiles-merged`) | `HexaMergeRules` | a slide merged tiles | the cells of the merged tiles | FR-62 |
| `TileSpawned` (`tile-spawned`) | `HexaMergeRules` | a new tile appeared | `[at]` | FR-63 |
| `TargetReached` (`target-reached`) | `HexaMergeRules` | 2048 appeared for the first time | the cell of the target tile | FR-64, MERGE-1 |

Each event class answers its own `kind()` and passes the cells it affects to `GameEvent`'s constructor; it keeps nothing else, because no listener reads more than the kind and the cells.

These are the LineCleared, StackMerged and TileMerged of assignment §3.3; its GameOver is the phase change to won or lost, which `GameSession` turns into an effect (`game-won` or `game-lost`). **Second level of Observer:** `GameSession` turns each `StateChange` into a `SessionUpdate` (the view, one effect per event, the phase, the rejection) and sends it to its `ISessionListener`s: `GameViewModel` redraws and `AudioManager` plays the cue of each effect kind (assignment §3.3: UI and audio as observers; MD-16). Nobody checks the class of an event, so a new variant's events need no new code in any listener.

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
2. The variant module hands it to `GameSession`, which answers it through `PlayableSession.capabilities()`.
3. `GameSessionService.undo()` calls `capabilities.undo()`. The set answers for the capability it may lack: without an undo history it does nothing and answers false (tell, don't ask), so no caller checks for an absent capability.
4. `GameSession` puts `canUndo()`, `canRedo()` and `elapsedSeconds()` in every `SessionView`; `GameViewModel` shows the buttons and the timer from the view and never sees the session (the use cases answer views, not sessions).
5. When `capabilities.isTimed()`, `GameSession.outcome()` adds `capabilities.elapsedSeconds()` to the rules' `GameOutcome` (`withSeconds`), so the time reaches the progress model inside layer 2 (MD-02).

## 8. Undo snapshots (Memento)

The state is the originator (`ISnapshotable`), the snapshot is the memento, and the history is the caretaker: it keeps snapshots, never reads them, and hands them back to the state.

| Variant | Snapshot | Keeps | Leaves out | Limit | Redo | Traces |
|---|---|---|---|---|---|---|
| Hexa Fit | `FitSnapshot` | board, placements, orientations | move count, clock | none | yes | FR-45, FIT-4 |
| Hexa Merge | `MergeSnapshot` | board, score, tile source (with its cursor), target notice | — | 1 | no | FR-66, SCORE-2, MERGE-4 |

1. The history listens to the engine and refreshes `latest` on every change. When the cause is `moveApplied`, it also keeps `before.toSnapshot()`, dropping the oldest beyond its limit; a new move clears the redo stack.
2. `undo()` takes the last snapshot, asks `latest` for `restoredFrom(snapshot)` and gives the result to the engine through `IRestorable.restore`. What the snapshot leaves out stays as it is: Fit's move count keeps growing (FIT-4) and the clock keeps running.
3. **Redo (Fit).** `undo()` pushes the snapshot of the state before the undo onto the redo stack; `redo()` restores it; a new move clears it.
4. In Merge a swipe that changes nothing is refused by `validate`, so it never reaches the history. The snapshot holds the tile source, so undo brings back the same next tile (MERGE-4), and `targetReached`, so undoing the move that reached 2048 shows the notice again when it is reached again (FR-64).

## 9. The seeded generator

- **Port and implementation.** The domain depends on `IRandomSource`, an immutable generator whose draws return the value and the next source (NFR-05). Its implementation, `Mulberry32`, lives in `hexablock_adapters` (ADR-0011): assignment §3.2 asks that the use cases depend on abstractions and not on "concrete random generators", and an algorithm with a technical name is such a detail. The composition root creates one `Mulberry32` as a **Prototype**; factories and codecs call `seeded(seed)` and `atState(state)` on it to get sources of the same algorithm. Tests inject a fake source.
- **Algorithm.** Mulberry32, by Tommy Ettinger (2017, public domain, CC0): <https://gist.github.com/tommyettinger/46a874533244883189143505d203312c>. Its state is one 32-bit word; each draw adds `0x6D2B79F5` to the state and mixes it with three xor-shift-multiply steps. Dart integers are 64-bit, so every operation is masked to 32 bits. It is not equidistributed (about a third of the 32-bit values never appear), which does not matter for small game ranges.
- **The state is part of the contract (MD-08).** `IRandomSource.state()` answers a 32-bit `int`, because the level format fixes the algorithm: a Sort level's seed and its move thresholds were tuned against this sequence (SORT-6, SORT-8). An opaque state would add an abstraction without a second implementation.
- **Ranges.** `nextBelow(bound)`: let `limit = floor(2^32 / bound) × bound`; draw until the value is below `limit`; answer `value mod bound`. A stack (SORT-8): `size = min + nextBelow(max − min + 1)`, then each tile, bottom first, `colors[nextBelow(colors.length)]`.
- **Shared test vector (MD-10).** A test of the app checks these values, and the API's level format quotes them so a level designer can reproduce a sequence without the app:

| Input | Expected |
|---|---|
| seed 0, first five outputs | 1144304738, 1416247, 958946056, 627933444, 2007157716 (state after them: 567894473) |
| seed 1001, first five outputs | 606341916, 1148489751, 477154826, 1429770400, 2821583145 (state after them: 567895474) |
| `hexa-sort-001` of the API schema examples (seed 1001, colors red, cyan, green, sizes 1–4): first three stacks, bottom to top | [red] · [cyan, red, red] · [cyan, red] (state after them: 3599191430) |

- **Pieces.** `SeededPieceSource` turns draws into pieces with a recipe (`IPieceRecipe`: `CatalogRecipe`, `StackRecipe`, `TileSpawnRecipe`). Its `cursor()` is the generator state; `restoredAt(cursor)` rebuilds it. States hold `IPieceSource<TPiece>`, the abstraction, so the codecs and the Merge snapshot save and restore it without a cast (MD-07).
- **Seeds.** Sort takes the seed of its level (SORT-6). Lines and Merge take the seed `GameSessionService` gives every new session: the clock's microseconds masked to 32 bits; the clock is injected, so a test fixes it (NFR-05, MD-15). Fit draws nothing.
- **Saving a game in progress (FR-16).** `GameSession.save()` asks the variant's `IStateCodec` (`LinesStateMapper`, `MergeStateMapper`, layer 3) to encode the whole state, source cursor included; `VariantModule.resumeSession` decodes it (it answers null in the variants that save no games) and calls `GameAssembler.resumeGame`. The resumed game draws exactly the pieces it would have drawn.

## 10. The boundary between the engine and a variant

The rest of the app sees a variant only through `VariantModule`, which has no type parameters (C-20). Inside, the module builds its factory, assembles its typed `GameEngine<TCell, TMove, TState>` and wraps it in a `GameSession<TCell, TMove, TState>`, which implements the untyped `PlayableSession`. `GameSession` lives in layer 2 (MD-02): it is written once, holds the application rules of a running game (the time of the outcome, the hidden board) and calls the variant through output ports that layer 3 implements (`IVariantPresenter`, `IStateCodec`), as Martin's interactor calls its presenter through an output boundary (*Clean Architecture*, ch. 22). The screen sends neutral `PlayerIntent`s and draws a neutral `SessionView`. One `GameSessionService` and one `GameScreen` serve every variant (C-22).

| Part | Owner | Layer | Classes |
|---|---|---|---|
| Cycle, phases, events, histories, board, topology and registry, piece sources | engine | 1 | `core/` |
| Rules, states, moves, factory, scoring, recipes, progress model, level builder, events | variant | 1 | `variants/<id>/` |
| The running game, untyped | use cases | 2 | `GameSession`, `PlayableSession` |
| Registration, intents and views, saved-game codec or level mapper | variant | 3 | `<Variant>Module`, `<Variant>Presenter`, `<Variant>StateMapper` or `<Variant>LevelMapper` |
| Wiring, sounds | app | 4 | `CompositionRoot`, the only place that names the variants |

**Type checks, and why they are acceptable (MD-17).** `PlayerIntent` is one request model with a `Gesture` (tap, drop, swipe, rotate, lift) and a named constructor per gesture. Each presenter's `toMove` switches over the gesture with a default case that answers none, so a new gesture leaves the other variants untouched. The three kinds of `FitMove` (a sealed class) each validate and apply themselves (`validate(state)`, `applyTo(state)`), so `HexaFitRules` delegates to the move and has no switch. The engine has no type check at all (C-20).

A variant that saves games answers `resumeSession`; the others answer null, the same way `PlayableSession.save` does, so no client checks a type. How to add a fifth variant, and what it does not touch: [`docs/EXTENSIBILITY.md`](EXTENSIBILITY.md).

## 11. The four variants

| | Hexa Lines | Hexa Fit | Hexa Sort | Hexa Merge |
|---|---|---|---|---|
| Board | radius 4, 61 cells (FR-30) | the level's figure (FR-40) | the level's radius, 2 (FR-50) | radius 2, 19 cells (FR-60) |
| Move | place a tray piece (FR-32) | place, remove, rotate (FR-41, FR-42) | place the offered stack (FR-51) | swipe in 6 directions (FR-61) |
| Resolve | clear full lines on 3 axes, score, refill the tray (LINES-1..3) | nothing | cascade, remove blocks of 10, score (SORT-1..4, SCORE-1) | score the merges, spawn one tile, notice the target (FR-62..65, SCORE-2) |
| End | lost when no tray piece fits (FR-35, LINES-6) | won when covered; never lost (FR-43) | won at the goal, else lost on a full board (SORT-5) | lost when no swipe changes the board (MERGE-1) |
| Pieces | `SeededPieceSource<LinesPiece>` with `CatalogRecipe` (LINES-4..6) | `FixedPieceSource<FitPiece>` with the level's pieces | `SeededPieceSource<ColorStack>` with `StackRecipe` (SORT-6, SORT-8) | `SeededPieceSource<TileSpawn>` with `TileSpawnRecipe` (FR-63) |
| Scoring | `LinesScoringPolicy`: cells + 10 × L × L × streak (LINES-3) | none | `SortScoringPolicy`: 10 per tile removed (SCORE-1) | `MergeScoringPolicy`: sum of merged values (SCORE-2) |
| Progress | `HighScoreProgress` (FR-36) | `FitLevelProgress`: stars by moves and time (FIT-3) | `SortLevelProgress`: stars by thresholds (SORT-7) | `HighScoreProgress` (FR-67) |
| Capabilities | none | undo, redo, timer | none | undo (1 step) |
| Saves a game in progress | yes (FR-16) | no | no | yes (FR-16) |

`GameOutcome` carries what a finished game measured: the score (Lines, Sort, Merge), the moves (Fit, Sort) and the seconds (Fit, added from the timer). What a level demands belongs to its progress model, which each factory creates (`createProgressModel()`). Scoring per move (`IScoringPolicy<TState>`) and the result per game (`IProgressModel`) are separate, because Fit has no points and Lines has no stars (ISP, C-19e).

| Variant | State transitions and questions | The rules call them in |
|---|---|---|
| Hexa Lines | `canPlace(slot, at)`, `anyPieceFits()`, `withPiecePlaced`, `withLinesCleared`, `withPointsAdded`, `withTrayRefilled` | validate, evaluate, apply, resolve |
| Hexa Fit | `canPlace(piece, at)`, `isPlaced(piece)`, `isCovered()`, `withPlaced`, `withLifted`, `withRotated` | the Fit moves (`validate`, `applyTo`), which validate and apply delegate to; evaluate |
| Hexa Sort | `hasEmptyCell()`, `reaches(goal)`, `withStackPlaced`, `withCascade`, `withPointsAdded` | evaluate, apply, resolve |
| Hexa Merge | `afterSlide`, `withPointsAdded`, `withSpawn` | apply, resolve |

## 12. Use cases

A use case holds the **application rules**: it orchestrates entities and ports, decides what happens at each step of the flow and answers with its own response model; it does not forward to an adapter and holds no rule of a variant (Martin, *Clean Architecture*, ch. 20 and 22). Each input port is one intention of the player; the services implement them. The names the assignment cites are kept (`ApplyMoveUseCase`, `GetLeaderboardUseCase`); the others are named after the intention (assignment §3.1: names are indicative). Each one answers three questions:

| Input port (service) | Intention of the player | Application rule it decides | Behavior test that shows it |
|---|---|---|---|
| `ListGamesUseCase` (`CatalogService`) | see the games on the home screen | games in registration order, each with its best result and whether a saved game exists | `should_mark_the_game_with_a_saved_game_when_one_is_stored` |
| `ListLevelsUseCase` (`CatalogService`) | choose a level | the bundled and downloaded catalogs merged (higher version wins), each level locked until the previous one is completed (LEVEL-1) | `should_lock_level_3_when_only_level_1_is_completed` |
| `StartGameUseCase` (`GameSessionService`) | play a game or a level | refuse a locked level (MD-13); a fresh seed from the clock; the document of the level version that won; the caller's output boundary and the audio attached; the game remembered as last played; the answer is the first view, never the session, so every move goes through `ApplyMoveUseCase` | `should_refuse_the_start_when_the_level_is_locked` |
| `ContinueGameUseCase` (`GameSessionService`) | Continue (FR-19) | `lastPlayed` gives the card the home screen shows; `continueLast` resumes the saved game of the last game played (FR-16) through `VariantModule.resumeSession`, or reopens its last level; nothing when nothing was played | `should_resume_the_saved_game_with_the_same_next_piece_when_continuing` |
| `PlayAgainUseCase` (`GameSessionService`) | retry, new game, next level (FR-06, FR-07) | retry: same game and level, new seed; next level: the next one in the catalog if it is unlocked, else nothing | `should_start_level_2_when_level_1_was_just_won` |
| `LeaveGameUseCase` (`GameSessionService`) | leave the game screen | save a game in progress when its variant can (FR-16); discard it when the game is over; clear the active session | `should_save_the_game_when_leaving_an_unfinished_merge_game` |
| `ApplyMoveUseCase` (`GameSessionService`) | play one move | when the move ends the game: the result from the session's progress model, kept only if it beats the saved best (RANK-1), marked unsynced, the saved game discarded, the next level offered; a lost level has no result, so it is not saved and unlocks nothing (SORT-7, LEVEL-1) | `should_keep_the_old_best_when_the_new_score_is_lower` |
| `UndoMoveUseCase` (`GameSessionService`) | undo, redo | only through the session's capabilities; answers false where the variant has none (FR-37, FR-56) | `should_answer_false_when_the_game_has_no_undo` |
| `PauseGameUseCase` (`GameSessionService`) | pause, resume (background, How to play) | pausing also saves a game in progress when its variant can, so an app closed in the background loses nothing (FR-16); the board is hidden when the variant asks (FIT-6) | `should_hide_the_board_when_a_timed_game_is_paused` |
| `SyncWithServerUseCase` (`SyncService`) | keep the device up to date (FR-12, FR-14, FR-15) | levels since the stored cursor, always; progress per game only with a valid session, the server's merge stored as local truth; offline nothing changes | `should_store_the_merged_progress_when_the_server_answers` |
| `GetLeaderboardUseCase` (`LeaderboardService`) | see a ranking | one page of the global or level board, the signed-in player's row marked | `should_mark_the_player_entry_when_signed_in` |
| `RegisterUseCase` (`AccountService`) | create an account | credentials checked (password 12–128, username pattern), session kept, sync at once (FR-12) | `should_sync_the_offline_progress_when_the_account_is_created` |
| `SignInUseCase` (`AccountService`) | see the account, sign in, sign out | the current session only while its token is valid; sign in: session kept and sync; sign out: session forgotten, local progress kept (FR-11) | `should_keep_the_local_progress_when_signing_out` |
| `ChangePreferencesUseCase` (`PreferencesService`) | change sound, language, theme, symbols | stored, and the sound applied at once (FR-09) | `should_mute_the_music_when_it_is_switched_off` |

What changed and why (task 0009): the old `SaveProgressUseCase`, called by the view model, left the decision of *when* to save a result in layer 3; it is now a step of `ApplyMoveUseCase`. `GetProgressUseCase`, `DownloadLevelsUseCase`, `SaveGameUseCase` and `ResumeSavedGameUseCase` were forwarders; their rules moved into `ListGamesUseCase`, `ListLevelsUseCase`, `SyncWithServerUseCase`, `LeaveGameUseCase` and `ContinueGameUseCase`. Next level, retry, leave, continue and list games were missing (MD-04, MD-11, MD-16). The assignment's `SyncLeaderboardUseCase` (§3.4) is `SyncWithServerUseCase` plus `GetLeaderboardUseCase`.

The ports follow the API contract (`hexablock-api/docs/openapi.yaml`, MD-05): registration with a username, a password of 12 to 128 characters, progress synced per game id with the merged progress as the answer, levels fetched since a stored cursor (`syncedAt`), leaderboards paginated.

## 13. Patterns

| Pattern | Category | Why here |
|---|---|---|
| Strategy | behavioral | Everything that varies per variant or per detail sits behind an interface: rules (context `GameEngine`), scoring (context: each variant's rules), progress (context `GameSessionService`), piece recipes (context `SeededPieceSource`), topology (context `Board`), board renderer (context `GameScreen`) (C-06, C-20, C-31). Required by §3.3. |
| Abstract Factory | creational | Each variant creates a family of objects that must match (board, rules with scoring, state with piece source, capabilities, progress model); `GameAssembler` is the client that never names the variant. Required by §3.3. |
| Builder | creational | Boards and levels are built step by step and checked once at `build()` (ADR-0006). |
| Prototype | creational | One `Mulberry32` is the prototype of every random source: `seeded` and `atState` give copies of the same algorithm with another state, so no factory names it (ADR-0011). They are close to a Factory Method; the difference is that the copy comes from an instance chosen at run time, not from a subclass. |
| Single instance | creational | Topology, registries, the generator prototype, the services and audio exist once and are injected by the composition root; there is no static accessor (§3.3 allows injection with a single scope). |
| Adapter | structural | `GameSession` adapts every typed engine to the untyped `PlayableSession`; the gateways, repositories and the Flutter-plugin adapters adapt external libraries to the ports. |
| Facade | structural | `AudioManager` hides the audio players behind the audio port and the session listener (FR-09). |
| State | behavioral | The phases decide what a game accepts without conditionals in the engine (C-19c). |
| Observer | behavioral | The engine notifies histories, stopwatch and session; the session notifies the screen and the audio (C-06). |
| Memento | behavioral | Undo restores what each variant needs, and only that (FR-45, FR-66, FIT-4). |

Command and Template Method are not used: undo needs only Memento, and the engine's cycle delegates to a strategy instead of overriding steps. The Fit moves validate and apply themselves, but they are not Commands: they have no `undo`, because the Memento restores the state (FR-45). If a move ever claims Command, `generate.mjs --check` fails until it has `execute` and `undo`.

Participants by pattern (generated):

<!-- BEGIN GENERATED PATTERNS -->
<!-- Generated from docs/diagrams/class-model.json. Edit the model, not this section. -->

| Pattern | Participants (role) |
|---|---|
| Strategy | `ITopology` (strategy), `HexTopology` (concrete strategy), `Board` (context), `IGameRules` (strategy), `GameEngine` (context), `IPieceRecipe` (strategy), `SeededPieceSource` (context), `IScoringPolicy` (strategy), `IProgressModel` (strategy), `HighScoreProgress` (concrete strategy), `CatalogRecipe` (concrete strategy), `HexaLinesRules` (concrete strategy), `HexaLinesRules` (context), `LinesScoringPolicy` (concrete strategy), `HexaFitRules` (concrete strategy), `FitLevelProgress` (concrete strategy), `HexaSortRules` (concrete strategy), `HexaSortRules` (context), `StackRecipe` (concrete strategy), `SortScoringPolicy` (concrete strategy), `SortLevelProgress` (concrete strategy), `HexaMergeRules` (concrete strategy), `HexaMergeRules` (context), `TileSpawnRecipe` (concrete strategy), `MergeScoringPolicy` (concrete strategy), `GameSessionService` (context), `GameScreen` (context), `IBoardRenderer` (strategy), `HexBoardRenderer` (concrete strategy) |
| Single instance | `HexTopology` (single instance), `TopologyRegistry` (single instance), `GameSessionService` (single instance), `VariantRegistry` (single instance), `Mulberry32` (single instance), `AudioManager` (single instance), `CompositionRoot` (creator) |
| Builder | `BoardBuilder` (builder), `FitLevelBuilder` (builder), `SortLevelBuilder` (builder) |
| State | `GameEngine` (context), `GamePhase` (state), `PlayingPhase` (concrete state), `PausedPhase` (concrete state), `WonPhase` (concrete state), `LostPhase` (concrete state) |
| Observer | `GameEngine` (subject), `GameEvent` (event), `IStateListener` (observer), `SnapshotHistory` (concrete observer), `GameStopwatch` (concrete observer), `ISessionListener` (observer), `GameSession` (concrete observer), `GameSession` (subject), `GameViewModel` (concrete observer), `AudioManager` (concrete observer) |
| Abstract Factory | `IGameFactory` (abstract factory), `GameAssembler` (client), `HexaLinesFactory` (concrete factory), `HexaFitFactory` (concrete factory), `HexaSortFactory` (concrete factory), `HexaMergeFactory` (concrete factory) |
| Memento | `ISnapshotable` (originator), `SnapshotHistory` (caretaker), `RedoableSnapshotHistory` (caretaker), `FitState` (originator), `FitSnapshot` (memento), `MergeState` (originator), `MergeSnapshot` (memento) |
| Prototype | `IRandomSource` (prototype), `Mulberry32` (concrete prototype) |
| Adapter | `PlayableSession` (target), `GameSession` (adapter), `LocalLevelRepository` (adapter), `SqliteProgressRepository` (adapter), `SqliteSavedGameRepository` (adapter), `HttpProgressGateway` (adapter), `HttpLeaderboardGateway` (adapter), `HttpAccountGateway` (adapter), `HttpLevelGateway` (adapter), `LinesPresenter` (adapter), `FitPresenter` (adapter), `SortPresenter` (adapter), `MergePresenter` (adapter), `FlutterAssetReader` (adapter), `SharedPreferencesRepository` (adapter), `SecureSessionStore` (adapter) |
| Facade | `AudioManager` (facade) |

<!-- END GENERATED PATTERNS -->

## 14. Invariants checked at creation (C-32, ADR-0010)

The client has no value objects. Each value that a wrapper class used to check is now an `int`, a `String`, an enum or a record, and the class that creates the object that holds it checks it. Every class lists its own invariant in section 15.

| Value | Type now | Checked by | Was |
|---|---|---|---|
| score, moves, seconds, goals, streak | `int` | the state that holds them (`LinesState`, `FitState`, `SortState`, `MergeState`), `GameOutcome`, the progress model that creates a `GameResult` | `Score`, `MoveCount`, `ElapsedTime`, `GoalCount`, `Streak` |
| stars (1–3) | `int` | the progress model that creates a `GameResult` (`FitLevelProgress`, `SortLevelProgress`) | `StarCount` |
| game id, level id, level number, version, difficulty | `String`, `int` | `LevelHeader` (check L1 and ranges) | `GameId`, `LevelId`, `LevelNumber`, `LevelVersion`, `Difficulty` |
| par, thresholds | `int` | `FitLevelBuilder`, `SortLevelBuilder`, `FitLevelProgress`, `SortLevelProgress` | `LevelPar`, `MoveThresholds` |
| radius | `int` | `BoardBuilder.regular`, `SortLevelBuilder` | `Radius` |
| direction, axis, rotation steps | `int` | the topology (`step`, `rowsAlong`, `rotate`), `HexaMergeRules.validate` (a swipe), `RotateFitPiece`, `PlayerIntent.swipe` | `Direction`, `Axis`, `RotationSteps` |
| seed, generator state | `int` | `Mulberry32`, `SortLevelBuilder` | `Seed`, `GeneratorState` |
| tray slot, piece id, piece index | `int` | `HexaLinesRules.validate` and `Tray` (a slot), `FitPiece` (an id), `PlayerIntent` (an index) | `TraySlot`, `PieceId`, `PieceRef` |
| color | `enum TileColor` | the enum itself, and the level mapper that parses it | `ColorId`, `ColorToken` |
| topology id | `String` | `TopologyRegistry.resolve` | `TopologyId` |
| history limit (absent: unlimited) | `int` | `SnapshotHistory` | `HistoryCapacity` |
| stack size range, colors of a tray, spawn odds | `int`, `List<TileColor>` | `StackRecipe`, `SortLevelBuilder`, `TileSpawnRecipe` | `StackSizeRange`, `TrayParams`, `SpawnOdds` |
| email, username, password | `String` | `Credentials.forRegistration`, `Credentials.forSignIn` | `Email`, `Password` |
| user id, token, language | `String`, `enum Language` | `AuthSession`, the enum | `UserId`, `AccessToken`, `LanguageCode` |
| rejection reason, event kind | `String` (translation or sound key) | the rules and events that create them; nothing branches on them | `RejectionReason`, `EventKind` |

Classes that stay classes, without a stereotype, because they have behavior or the engine needs them: `Coordinate` (map key, compared by content), `Shape`, `Board`, `NumberTile` (`IMergeable`), `ColorStack`, `TopBlock`, `TileSpawn`, `LinesPiece`, `Tray`, the states, the Fit moves, `GameOutcome`, `LevelHeader`, `LevelCatalog`, `CapabilitySet`, and the entities with identity `FitLevel`, `SortLevel` and `FitPiece`. The snapshots, the events, the request and response models, the DTOs and `InvalidValueError` stay classes with the stereotype that says why they have no behavior (section 1). Groups of values without behavior are records: the answer of `validate`, of `resolve`, of `slide`, of `clearFullRows` and of the cascade, a random draw, a piece draw, a prepared game, a stat line, an effect, a downloaded level, and the named records below.

### 14.1 Named records

The moves of Lines, Sort and Merge, the game result, the saved game, the progress record and the preferences were classes with data and no behavior. They are Dart records now (ADR-0010): a `typedef` with named fields. The class that creates each one checks its values.

<!-- BEGIN GENERATED RECORDS -->
<!-- Generated from docs/diagrams/class-model.json. Edit the model, not this section. -->

| Record | Fields | Layer · folder | Checked by | What it is | Traces |
|---|---|---|---|---|---|
| `LinesMove` | `({int slot, Coordinate at})` | domain · `variants/hexa_lines` | `HexaLinesRules.validate`: the slot holds a piece and the piece fits at the cell (refused with a translation key, not an error) | Place the piece of one tray slot with its origin at a cell. | FR-32 |
| `SortMove` | `({Coordinate at})` | domain · `variants/hexa_sort` | `HexaSortRules.validate`: the cell is on the board and empty | Place the offered stack on an empty cell. | FR-51, SORT-7 |
| `MergeMove` | `({int direction})` | domain · `variants/hexa_merge` | `HexaMergeRules.validate`: the direction is below `ITopology.directionCount()` and the swipe changes the board | Swipe in one of the topology's directions. | FR-61 |
| `GameResult` | `({int score, int stars, int moves, int seconds, DateTime achievedAt})` | domain · `core/progress` | the `IProgressModel` that creates it (`HighScoreProgress`, `FitLevelProgress`, `SortLevelProgress`): score or stars present, 1 ≤ stars ≤ 3, no negative value, `achievedAt` in UTC; `ProgressMapper` checks the same when it reads a DTO | The result of one game as it is saved, synced and ranked: a score (Lines, Merge, Sort) or stars with moves (Fit, Sort) and seconds (Fit); a value the game does not measure is 0. | FR-08, FR-12, RANK-1, RANK-2 |
| `SavedGame` | `({String gameId, String payload})` | application · `session` | `GameSession.save` (a non-empty payload from the codec) | A game in progress exported by its variant: the game id and an opaque payload only that variant's codec reads. | FR-16 |
| `ProgressRecord` | `({String gameId, String levelId, GameResult best, bool synced})` | application · `session` | `GameSessionService` when it records a result, and `ProgressMapper` when it reads a DTO: `levelId` is empty or starts with `gameId` | The best result of a game (empty `levelId`) or of a level. | FR-08, FR-12, FR-21 |
| `Preferences` | `({bool musicOn, bool effectsOn, Language language, bool darkTheme, bool tileSymbols})` | application · `session` | nothing to check: every combination is valid | Sound, music, language, theme and tile-symbol preferences (MD-11). | FR-09, FR-10, FR-18 |

<!-- END GENERATED RECORDS -->

## 15. Class reference

Every class of the model, grouped by package, scope and folder (generated).

<!-- BEGIN GENERATED CLASS-REFERENCE -->
<!-- Generated from docs/diagrams/class-model.json. Edit the model, not this section. -->

### Generic engine (`hexablock_engine`, `core/`)

**Folder `core/geometry`**

#### `Coordinate` — class

domain · `hexablock_engine` · `core/geometry` · Traces: ADR-0004, C-31, ADR-0010

A cell position as a list of integers. Immutable and compared by content, because Board keys its cells by it (ADR-0010). Only the topology and the board renderer of the same topology interpret the numbers; the layer-3 mappers copy them to and from JSON; rules ask the topology.

- **Invariant:** At least one component. The topology that receives it checks the length and the range (ITopology.isValid).
- **Attributes:** `-components: List<int>`
- **Operations:** `+Coordinate(components : List<int>)`, `+components() : List<int>`, `+operator ==(other : Object) : bool`, `+hashCode() : int`

#### `ITopology` — interface

domain · `hexablock_engine` · `core/geometry` · Strategy (strategy) · Traces: ADR-0004, C-31, NFR-02, game-rules Terms

The grid geometry: neighbors, the directions (0 .. directionCount - 1), the axes (0 .. axisCount - 1), rotation in steps of a full turn, and the fixed order of cells. The board, the rules and the shapes depend on it, never on hexagons. id is the name a level file gives in board.topology.

- **Operations:** `+id() : String`, `+origin() : Coordinate`, `+directionCount() : int`, `+axisCount() : int`, `+fullTurn() : int`, `+isValid(at : Coordinate) : bool`, `+neighborsOf(at : Coordinate) : List<Coordinate>`, `+step(from : Coordinate, towards : int) : Coordinate`, `+translate(cell : Coordinate, by : Coordinate) : Coordinate`, `+rotate(cell : Coordinate, steps : int) : Coordinate`, `+rowsAlong(axis : int, cells : Set<Coordinate>) : List<List<Coordinate>>`, `+inFixedOrder(cells : Iterable<Coordinate>) : List<Coordinate>`, `+orderedTowards(towards : int, cells : Iterable<Coordinate>) : List<Coordinate>`, `+regularShape(radius : int) : Set<Coordinate>`
- **Relations:** association `Coordinate` (uses)

#### `HexTopology` — class

domain · `hexablock_engine` · `core/geometry` · Strategy (concrete strategy), Single instance (single instance) · Traces: ADR-0004, FR-30, FR-50, FR-60, FIT-2

Hexagonal topology on axial coordinates [q, r]. Rotation by one step maps [q, r] to [-r, q + r]. Fixed order: r ascending, then q ascending. Its id is "hex". Adapted from Red Blob Games, "Hexagonal Grids" (Amit Patel), https://www.redblobgames.com/grids/hexagons/. One instance, registered in the TopologyRegistry by the composition root.

- **Attributes:** `-unitDirections: List<Coordinate>`
- **Operations:** `+HexTopology()`, `+q(at : Coordinate) : int`, `+r(at : Coordinate) : int`
- **Relations:** realization `ITopology`

#### `TopologyRegistry` — class

domain · `hexablock_engine` · `core/geometry` · Single instance (single instance) · Traces: ADR-0004, C-31, NFR-02, FR-04

The topologies the app knows, keyed by id. The composition root registers them; the level builders resolve the topology a level declares here. It implements the "factory" through which ADR-0004 resolves the topology of a level: a lookup by id of the instances the composition root registered, because a topology has no per-level state to build. A level that names a topology not registered is refused. One instance, injected.

- **Invariant:** one topology per id (register refuses a repeated id).
- **Attributes:** `-topologies: Map<String, ITopology>`
- **Operations:** `+TopologyRegistry()`, `+register(topology : ITopology) : void`, `+isRegistered(id : String) : bool`, `+resolve(id : String) : ITopology`
- **Relations:** aggregation `ITopology` [*] topologies; association `InvalidValueError` (raises)

#### `Shape` — class

domain · `hexablock_engine` · `core/geometry` · Traces: FR-31, FR-40, FIT-2, LINES-5

A set of cells relative to the origin: a piece outline. It moves and rotates through its topology.

- **Invariant:** At least one cell, all valid in the topology, connected through neighbors.
- **Attributes:** `-cells: Set<Coordinate>`, `-topology: ITopology`
- **Operations:** `+Shape(cells : Set<Coordinate>, topology : ITopology)`, `+cells() : Set<Coordinate>`, `+size() : int`, `+placedAt(anchor : Coordinate) : Set<Coordinate>`, `+rotated(steps : int) : Shape`
- **Relations:** association `ITopology` [1] topology; aggregation `Coordinate` [*] cells; association `InvalidValueError` (raises)

**Folder `core/board`**

#### `TileColor` — enum

domain · `hexablock_engine` · `core/board` · Traces: FR-31, FR-50, LINES-7, ADR-0010

The palette shared by Hexa Lines pieces and Hexa Sort tiles: the closed set of colors of the API level format ($defs/color). It is the Color of assignment §1.5 for Hexa Lines. The presenters and the painter map each value to a screen color and a symbol.

- **Literals:** `red`, `orange`, `yellow`, `green`, `cyan`, `violet`

#### `Board<TCell>` — class

domain · `hexablock_engine` · `core/board` · Strategy (context) · Traces: C-19, C-19a, ADR-0004, NFR-04

The immutable board: the coordinates of one topology and the content of the occupied ones. Every change returns a new board. The HexBoard<TCell> of the assignment is Board<TCell> with a HexTopology. TCell has no bound: the board only stores and returns contents. Its constructor is library-private: BoardBuilder calls it, and the with… operations return boards that keep the invariant. Strategy context of ITopology.

- **Invariant:** Every coordinate is valid in the topology; contents only on board coordinates.
- **Attributes:** `-topology: ITopology`, `-coordinates: List<Coordinate>`, `-contents: Map<Coordinate, TCell>`
- **Operations:** `~Board(topology : ITopology, coordinates : List<Coordinate>, contents : Map<Coordinate, TCell>)`, `+topology() : ITopology`, `+coordinates() : List<Coordinate>`, `+contains(at : Coordinate) : bool`, `+cellAt(at : Coordinate) : TCell`, `+isEmptyAt(at : Coordinate) : bool`, `+isFull() : bool`, `+emptyCoordinates() : List<Coordinate>`, `+occupied() : Map<Coordinate, TCell>`, `+neighborsOf(at : Coordinate) : List<Coordinate>`, `+neighborTowards(from : Coordinate, towards : int) : Coordinate`, `+rows() : List<List<Coordinate>>`, `+canPlace(cells : Set<Coordinate>) : bool`, `+withCell(at : Coordinate, cell : TCell) : Board<TCell>`, `+withCells(cells : Map<Coordinate, TCell>) : Board<TCell>`, `+withoutCells(cells : Iterable<Coordinate>) : Board<TCell>`
- **Relations:** association `ITopology` [1] topology; aggregation `Coordinate` [*] coordinates

#### `BoardBuilder<TCell>` — class

domain · `hexablock_engine` · `core/board` · Builder (builder) · Traces: ADR-0006, NFR-01, NFR-05

Builds a valid Board step by step: a regular board of a radius (configuration: 4 for Lines, 2 for Sort and Merge) or an arbitrary set of cells (a Fit figure), then initial contents. A radius below 0 or a content outside the board raises InvalidValueError.

- **Attributes:** `-topology: ITopology`, `-cells: Set<Coordinate>`, `-contents: Map<Coordinate, TCell>`
- **Operations:** `+BoardBuilder(topology : ITopology)`, `+regular(radius : int) : BoardBuilder<TCell>`, `+cells(cells : Iterable<Coordinate>) : BoardBuilder<TCell>`, `+withCell(at : Coordinate, cell : TCell) : BoardBuilder<TCell>`, `+build() : Board<TCell>`
- **Relations:** association `ITopology` [1] topology; association `Board` (creates); association `InvalidValueError` (raises)

**Folder `core/errors`**

#### `InvalidValueError` — error

domain · `hexablock_engine` · `core/errors` · Traces: C-32, ADR-0006, ADR-0010, FR-04, FR-14

Raised by a constructor, named constructor or builder that refuses a value (C-32, ADR-0010): a negative score, a level number below 1, a board content outside the board. For a level, check names the failed check of the level format (F1, S2, L1, …) or board.topology when the topology is not registered.

- **Attributes:** `-message: String`, `-check: String`
- **Operations:** `+InvalidValueError(message : String, check : String)`, `+message() : String`, `+check() : String`

**Folder `core/engine`**

#### `IGameRules<TCell, TMove, TState>` — interface

domain · `hexablock_engine` · `core/engine` · Strategy (strategy) · Traces: C-19, C-19b, C-19c, C-06, C-20, NFR-01

The rules of one variant: the steps of the game cycle that vary. GameEngine delegates each step to it. validate answers with a record (accepted, and a translation key when it refuses); resolve returns the settled state and the variant events.

- **Operations:** `+boardOf(state : TState) : Board<TCell>`, `+validate(state : TState, move : TMove) : ({bool accepted, String reason})`, `+apply(state : TState, move : TMove) : TState`, `+resolve(state : TState) : ({TState state, List<GameEvent> events})`, `+evaluate(state : TState) : GameEnd`, `+outcomeOf(state : TState) : GameOutcome`
- **Relations:** association `GameEvent` (uses); association `GameOutcome` (uses)

#### `GameEngine<TCell, TMove, TState>` — class

domain · `hexablock_engine` · `core/engine` · Strategy (context), State (context), Observer (subject) · Traces: C-19, C-19c, C-20, NFR-01, NFR-04, FR-03

The generic engine (C-19c). submit runs the cycle for every move: the phase accepts it → validate → apply → resolve → evaluate → phase transition → notify the listeners with one StateChange that names its cause; it answers whether the move was accepted. Concrete; it never asks which variant it runs. restore replaces the state for the undo history (the state is the Memento originator). Scoring happens inside the rules.

- **Attributes:** `-rules: IGameRules<TCell, TMove, TState>`, `-listeners: List<IStateListener<TState>>`, `-state: TState`, `-phase: GamePhase`
- **Operations:** `+GameEngine(rules : IGameRules<TCell, TMove, TState>, initial : TState)`, `+state() : TState`, `+phase() : GamePhase`, `+submit(move : TMove) : bool`, `+pause() : void`, `+resume() : void`, `+restore(state : TState) : void`, `+outcome() : GameOutcome`, `+addListener(listener : IStateListener<TState>) : void`, `+removeListener(listener : IStateListener<TState>) : void`
- **Relations:** realization `IRestorable`; association `IGameRules` [1] rules; association `GamePhase` [1] phase; aggregation `IStateListener` [*] listeners; association `StateChange` (sends)

#### `IRestorable<TState>` — interface

domain · `hexablock_engine` · `core/engine` · Traces: FR-45, FR-66, C-21

Something whose current state can be replaced by a restored one. The undo history needs only this of the engine (ISP).

- **Operations:** `+restore(state : TState) : void`

#### `GameEnd` — enum

domain · `hexablock_engine` · `core/engine` · Traces: C-19c, FR-06, FR-07, FR-35, FR-43, FR-54, MERGE-1

The verdict of evaluate after each move.

- **Literals:** `ongoing`, `won`, `lost`

#### `GameOutcome` — class

domain · `hexablock_engine` · `core/engine` · Traces: C-19e, FR-05, FR-06, FIT-3, SORT-7, SCORE-1, SCORE-2, LINES-3

What a finished game measured, for its progress model: a score (Lines, Sort, Merge), the moves (Fit, Sort) and the seconds (Fit). The rules fill score and moves; GameSession adds the seconds of the timer capability with withSeconds. What a level demands (par, thresholds) lives in the progress model.

- **Invariant:** score, moves and seconds >= 0 when present.
- **Attributes:** `-end: GameEnd`, `-score: int`, `-moves: int`, `-seconds: int`
- **Operations:** `+GameOutcome(end : GameEnd, score : int, moves : int, seconds : int)`, `+end() : GameEnd`, `+score() : int`, `+moves() : int`, `+seconds() : int`, `+withSeconds(seconds : int) : GameOutcome`
- **Relations:** association `GameEnd` [1] end; association `InvalidValueError` (raises)

#### `IGameFactory<TCell, TMove, TState>` — interface

domain · `hexablock_engine` · `core/engine` · Abstract Factory (abstract factory) · Traces: C-06, C-19, C-20, C-21, NFR-01

Creates the family of one variant: board, rules (with their scoring policy), initial state (with its piece source), capabilities and progress model (assignment §3.3). One instance per game, configured through its constructor (level, seed, random source prototype, topology, radius).

- **Operations:** `+createBoard() : Board<TCell>`, `+createRules() : IGameRules<TCell, TMove, TState>`, `+createInitialState(board : Board<TCell>) : TState`, `+createCapabilities(engine : GameEngine<TCell, TMove, TState>) : CapabilitySet`, `+createProgressModel() : IProgressModel`
- **Relations:** association `IGameRules` (creates); association `Board` (creates); association `CapabilitySet` (creates); association `IProgressModel` (creates)

#### `GameAssembler` — class

domain · `hexablock_engine` · `core/engine` · Abstract Factory (client) · Traces: C-20, C-22, FR-16

Puts a game together from a factory: creates board, rules and state (or takes a resumed state), builds the engine, then asks the factory for the capabilities that observe it and for the progress model. Returns the three as a record. Its operations are generic in TCell, TMove and TState. Never names a variant.

- **Operations:** `+GameAssembler()`, `+newGame(factory : IGameFactory<TCell, TMove, TState>) : ({GameEngine<TCell, TMove, TState> engine, CapabilitySet capabilities, IProgressModel progressModel})`, `+resumeGame(factory : IGameFactory<TCell, TMove, TState>, state : TState) : ({GameEngine<TCell, TMove, TState> engine, CapabilitySet capabilities, IProgressModel progressModel})`
- **Relations:** association `IGameFactory` (uses); association `GameEngine` (creates)

**Folder `core/rules`**

#### `IMergeable<T>` — interface

domain · `hexablock_engine` · `core/rules` · Traces: C-19f, FR-62, MERGE-2, ADR-0010

A cell content that can merge with another. T is the content type itself (NumberTile implements IMergeable<NumberTile>); the bound that enforces it sits on the consumer, SlideMergeRule.

- **Operations:** `+canMergeWith(other : T) : bool`, `+mergedWith(other : T) : T`

#### `SlideMergeRule<TCell extends IMergeable<TCell>>` — class

domain · `hexablock_engine` · `core/rules` · Traces: C-19f, NFR-04, FR-61, FR-62, FR-64, MERGE-2

Slides every content of a board to the edge in one of the topology's directions and merges colliding contents once per move. Returns the board, each merged content keyed by the cell where it now lies, and whether anything moved. Reusable by any variant whose cells merge.

- **Operations:** `+SlideMergeRule()`, `+slide(board : Board<TCell>, towards : int) : ({Board<TCell> board, Map<Coordinate, TCell> merged, bool changed})`, `+canSlide(board : Board<TCell>) : bool`
- **Relations:** association `Board` (uses); association `IMergeable` (uses)

#### `LineClearRule<TCell>` — class

domain · `hexablock_engine` · `core/rules` · Traces: NFR-04, FR-33, LINES-1, LINES-2

Finds the full rows of a board along every axis of its topology and empties them in one step; a cell on two full rows is cleared once. TCell has no bound: the rule only asks whether a cell is empty.

- **Operations:** `+LineClearRule()`, `+clearFullRows(board : Board<TCell>) : ({Board<TCell> board, List<List<Coordinate>> lines, Set<Coordinate> cleared})`
- **Relations:** association `Board` (uses)

**Folder `core/phases`**

#### `GamePhase` — abstract

domain · `hexablock_engine` · `core/phases` · State (state) · Traces: C-19c, C-06, FIT-5, FIT-6

The phase of a game (State pattern). Each phase says whether it accepts moves and which phase follows a pause, a resume or an end.

- **Operations:** `abstract +kind() : PhaseKind`, `abstract +acceptsMoves() : bool`, `abstract +isOver() : bool`, `abstract +paused() : GamePhase`, `abstract +resumed() : GamePhase`, `abstract +ended(end : GameEnd) : GamePhase`
- **Relations:** association `PhaseKind` (answers)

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

domain · `hexablock_engine` · `core/events` · Observer (event) · Traces: C-06, C-19c, FR-09

A variant event, sent to the listeners inside the StateChange of a move. Immutable. Each subclass answers kind, a kebab-case key ("lines-cleared") that the sound map and the presenters use, and passes the cells it affects, in order, to this constructor. Nobody checks the class of an event. What the engine itself reports (a move applied or rejected, a pause, the end) travels as the cause and the phase of the StateChange, not as events.

- **Attributes:** `-cells: List<Coordinate>`
- **Operations:** `#GameEvent(cells : List<Coordinate>)`, `+cells() : List<Coordinate>`, `abstract +kind() : String`
- **Relations:** aggregation `Coordinate` [*] cells

#### `IStateListener<TState>` — interface

domain · `hexablock_engine` · `core/events` · Observer (observer) · Traces: C-06, FR-45, FR-66

Receives each change of a game: the state before and after, its cause, its events, the phase and, for a rejected move, the reason. The only listener interface of the engine (undo history, stopwatch, game session).

- **Operations:** `+onStateChanged(change : StateChange<TState>) : void`

#### `StateChange<TState>` — event

domain · `hexablock_engine` · `core/events` · Traces: C-19c, FIT-5, FR-45, FR-41

One notification: the state before and after, why it changed, the variant events, the phase after, and the translation key of a rejected move. Listeners decide on cause and phase, never on the class of an event.

- **Invariant:** rejection is a non-empty translation key exactly when cause is moveRejected, and empty otherwise.
- **Attributes:** `-before: TState`, `-after: TState`, `-cause: ChangeCause`, `-events: List<GameEvent>`, `-phase: PhaseKind`, `-rejection: String`
- **Operations:** `+StateChange(before : TState, after : TState, cause : ChangeCause, events : List<GameEvent>, phase : PhaseKind, rejection : String)`, `+before() : TState`, `+after() : TState`, `+cause() : ChangeCause`, `+events() : List<GameEvent>`, `+phase() : PhaseKind`, `+rejection() : String`
- **Relations:** association `ChangeCause` [1] cause; aggregation `GameEvent` [*] events; association `InvalidValueError` (raises)

#### `ChangeCause` — enum

domain · `hexablock_engine` · `core/events` · Traces: C-19c, FR-45, FR-66, FIT-5, FIT-6

Why the engine notified: a move applied or rejected, a restore (undo, redo), a pause or a resume. The history keeps a snapshot only on moveApplied; the stopwatch starts, pauses and resumes on it.

- **Literals:** `moveApplied`, `moveRejected`, `restored`, `paused`, `resumed`

**Folder `core/capabilities`**

#### `IUndoable` — interface

domain · `hexablock_engine` · `core/capabilities` · Traces: C-21, FR-45, FR-66, FR-37, FR-56

Optional capability: undo the last move.

- **Operations:** `+canUndo() : bool`, `+undo() : void`

#### `IRedoable` — interface

domain · `hexablock_engine` · `core/capabilities` · Traces: C-21, FR-45

Optional capability: redo an undone move.

- **Operations:** `+canRedo() : bool`, `+redo() : void`

#### `ITimed` — interface

domain · `hexablock_engine` · `core/capabilities` · Traces: C-21, FR-44, FIT-5

Optional capability: the game measures its time, in whole seconds.

- **Operations:** `+elapsedSeconds() : int`, `+isRunning() : bool`

#### `CapabilitySet` — class

domain · `hexablock_engine` · `core/capabilities` · Traces: C-21, C-20, C-22

The optional capabilities of one game (C-21: IUndoable, IRedoable and ITimed are separate interfaces). A capability the game lacks is absent, and the set answers for it: undo() and redo() answer false and do nothing, canUndo() and canRedo() answer false, elapsedSeconds() answers 0 when the game is not timed. So GameSessionService and GameSession ask the set and never check for an absent capability or the type of the variant. hidesBoardWhilePaused is the game rule FIT-6, decided by the factory of the variant (Fit sets it), so GameSession only copies it into the view.

- **Invariant:** redo is present only if undo is present; hidesBoardWhilePaused only with a timer.
- **Attributes:** `-undoable: IUndoable`, `-redoable: IRedoable`, `-timer: ITimed`, `-hidesBoardWhilePaused: bool`
- **Operations:** `+CapabilitySet(undoable : IUndoable, redoable : IRedoable, timer : ITimed, hidesBoardWhilePaused : bool)`, `static +none() : CapabilitySet`, `+canUndo() : bool`, `+undo() : bool`, `+canRedo() : bool`, `+redo() : bool`, `+isTimed() : bool`, `+elapsedSeconds() : int`, `+hidesBoardWhilePaused() : bool`
- **Relations:** association `IUndoable` undoable; association `IRedoable` redoable; association `ITimed` timer; association `InvalidValueError` (raises)

**Folder `core/memento`**

#### `ISnapshotable<TSelf, TSnapshot>` — interface

domain · `hexablock_engine` · `core/memento` · Memento (originator) · Traces: C-19f, C-06, FIT-4, SCORE-2, MERGE-4

A state that exports what undo must bring back and rebuilds itself from it. TSelf is the state type itself, so restoredFrom returns FitState or MergeState without a cast; the bound that enforces it sits on the consumer, SnapshotHistory. What the snapshot leaves out (Fit's move count) is kept from the current state.

- **Operations:** `+toSnapshot() : TSnapshot`, `+restoredFrom(snapshot : TSnapshot) : TSelf`

#### `SnapshotHistory<TState extends ISnapshotable<TState, TSnapshot>, TSnapshot>` — class

domain · `hexablock_engine` · `core/memento` · Memento (caretaker), Observer (concrete observer) · Traces: FR-45, FR-66, FIT-4, SCORE-2, MERGE-4, C-21

Caretaker. Listens to the engine and refreshes latest on every change, restores included. When the cause is moveApplied it also keeps before.toSnapshot(), dropping the oldest beyond limit (Fit: unlimited; Merge: 1). undo restores latest.restoredFrom(the last snapshot) into the engine. Never reads a snapshot.

- **Invariant:** limit >= 1 when present (absent: unlimited).
- **Attributes:** `-target: IRestorable<TState>`, `-limit: int`, `-past: List<TSnapshot>`, `-latest: TState`
- **Operations:** `+SnapshotHistory(target : IRestorable<TState>, initial : TState, limit : int)`, `+canUndo() : bool`, `+onStateChanged(change : StateChange<TState>) : void`, `+undo() : void`
- **Relations:** realization `IUndoable`; realization `IStateListener`; association `IRestorable` [1] target; association `InvalidValueError` (raises)

#### `RedoableSnapshotHistory<TState extends ISnapshotable<TState, TSnapshot>, TSnapshot>` — class

domain · `hexablock_engine` · `core/memento` · Memento (caretaker) · Traces: FR-45, FIT-4

A history that also redoes: undo pushes the snapshot of the state before the undo onto the future stack; redo restores it; a change with cause moveApplied clears the future.

- **Attributes:** `-future: List<TSnapshot>`
- **Operations:** `+RedoableSnapshotHistory(target : IRestorable<TState>, initial : TState)`, `+canRedo() : bool`, `+undo() : void`, `+redo() : void`
- **Relations:** generalization `SnapshotHistory`; realization `IRedoable`

**Folder `core/random`**

#### `IRandomSource` — interface

domain · `hexablock_engine` · `core/random` · Prototype (prototype) · Traces: NFR-05, SORT-6, FR-63, FR-16, MERGE-4, C-14, ADR-0011

The domain's abstraction of an immutable pseudo-random generator (DIP, assignment §3.2): each draw returns the value and the next source, so a state that holds a source can be saved and replayed. state is a 32-bit integer, because the level format fixes the algorithm (domain-model §9, MD-10). seeded and atState create a source of the same algorithm from a seed or a saved state (Prototype): the composition root injects one prototype, the factories and codecs ask it for sources. The implementation lives in hexablock_adapters (ADR-0011).

- **Operations:** `+state() : int`, `+next() : ({int value, IRandomSource next})`, `+nextBelow(bound : int) : ({int value, IRandomSource next})`, `+seeded(seed : int) : IRandomSource`, `+atState(state : int) : IRandomSource`

**Folder `core/pieces`**

#### `IPieceSource<TPiece>` — interface

domain · `hexablock_engine` · `core/pieces` · Traces: C-19d, NFR-04, FR-31, FR-40, FR-51, FR-63, FR-16

Where pieces come from (assignment §3.1, §1.5 "piece source"): a seeded random source (Lines tray, Sort tray, Merge spawns) or a fixed list per level (Fit). Immutable. cursor is the position of the source (the generator state, or the index in a fixed list) and restoredAt rebuilds the source at a saved position, so states hold IPieceSource<TPiece>, the abstraction, and codecs and snapshots save it without a cast (MD-07).

- **Operations:** `+cursor() : int`, `+next() : ({TPiece piece, IPieceSource<TPiece> rest})`, `+restoredAt(cursor : int) : IPieceSource<TPiece>`

#### `IPieceRecipe<TPiece>` — interface

domain · `hexablock_engine` · `core/pieces` · Strategy (strategy) · Traces: C-06, NFR-04, SORT-6

How a variant turns random numbers into one piece (a catalog entry, a stack, a spawned tile).

- **Operations:** `+draw(random : IRandomSource) : ({TPiece value, IRandomSource next})`
- **Relations:** association `IRandomSource` (uses)

#### `SeededPieceSource<TPiece>` — class

domain · `hexablock_engine` · `core/pieces` · Strategy (context) · Traces: NFR-05, SORT-6, FR-31, FR-63, FR-16

A piece source driven by a random source and a recipe. Same seed and recipe give the same pieces. cursor is the generator state; restoredAt asks the random source for a copy at that state.

- **Attributes:** `-random: IRandomSource`, `-recipe: IPieceRecipe<TPiece>`
- **Operations:** `+SeededPieceSource(random : IRandomSource, recipe : IPieceRecipe<TPiece>)`, `+cursor() : int`, `+next() : ({TPiece piece, IPieceSource<TPiece> rest})`, `+restoredAt(cursor : int) : IPieceSource<TPiece>`
- **Relations:** realization `IPieceSource`; association `IRandomSource` [1] random; association `IPieceRecipe` [1] recipe

#### `FixedPieceSource<TPiece>` — class

domain · `hexablock_engine` · `core/pieces` · Traces: FR-40, C-19d

A piece source over a fixed list, delivered in order; cursor is the index of the next piece. Hexa Fit's factory builds one over the level's pieces and hands them all out at the start with remaining() (§1.5: pieces defined by the level).

- **Invariant:** at least one piece; 0 <= position <= number of pieces.
- **Attributes:** `-pieces: List<TPiece>`, `-position: int`
- **Operations:** `+FixedPieceSource(pieces : List<TPiece>)`, `+cursor() : int`, `+next() : ({TPiece piece, IPieceSource<TPiece> rest})`, `+restoredAt(cursor : int) : IPieceSource<TPiece>`, `+remaining() : List<TPiece>`
- **Relations:** realization `IPieceSource`; association `InvalidValueError` (raises)

**Folder `core/time`**

#### `Clock` — interface (output port)

domain · `hexablock_engine` · `core/time` · Traces: NFR-05, FIT-5, C-05

Output port declared in the domain: the current time in UTC. SystemClock implements it; tests use a fake.

- **Operations:** `+now() : DateTime`

#### `GameStopwatch<TState>` — class

domain · `hexablock_engine` · `core/time` · Observer (concrete observer) · Traces: FR-44, FIT-5, FIT-6, NFR-05

Fit's timer. Reads only the cause and the phase of each change: starts on the first moveApplied, pauses on paused, resumes on resumed, stops when the phase is over; reports whole seconds, truncated. Generic only because IStateListener is; it never reads the state.

- **Attributes:** `-clock: Clock`, `-startedAt: DateTime`, `-accumulated: Duration`, `-stopped: bool`
- **Operations:** `+GameStopwatch(clock : Clock)`, `+elapsedSeconds() : int`, `+isRunning() : bool`, `+onStateChanged(change : StateChange<TState>) : void`
- **Relations:** realization `ITimed`; realization `IStateListener`; association `Clock` [1] clock

**Folder `core/progress`**

#### `IScoringPolicy<TState>` — interface

domain · `hexablock_engine` · `core/progress` · Strategy (strategy) · Traces: C-06, C-19e, FR-05, LINES-3, SCORE-1, SCORE-2

The points one move earns, from the state before and after it (C-19e). The rules call it. Fit has none (it has no points). A different scoring policy is one new class and one changed line in the variant's factory (NFR-01).

- **Operations:** `+pointsFor(before : TState, after : TState) : int`

#### `IProgressModel` — interface

domain · `hexablock_engine` · `core/progress` · Strategy (strategy) · Traces: C-19e, C-06, FR-08, FR-36, FR-67, RANK-1

How a game turns its outcome into a result and compares it with the saved best (high score or levels with stars, C-19e). resultOf answers null when the game earns no result: a lost level (SORT-7 gives stars only to a won level, so a lost level is neither saved nor unlocks the next, LEVEL-1); an endless game always has its score. The variant's factory creates it with what the level demands (par, thresholds).

- **Operations:** `+resultOf(outcome : GameOutcome, at : DateTime) : GameResult`, `+isBetter(candidate : GameResult, best : GameResult) : bool`
- **Relations:** association `GameOutcome` (uses)

#### `HighScoreProgress` — class

domain · `hexablock_engine` · `core/progress` · Strategy (concrete strategy) · Traces: FR-36, FR-67, RANK-1, C-19e

Progress of the endless games (Lines, Merge): the result is the score; a result is better when its score is higher (RANK-1: the earlier date keeps a tie).

- **Operations:** `+HighScoreProgress()`, `+resultOf(outcome : GameOutcome, at : DateTime) : GameResult`, `+isBetter(candidate : GameResult, best : GameResult) : bool`
- **Relations:** realization `IProgressModel`

**Folder `core/levels`**

#### `LevelHeader` — class

domain · `hexablock_engine` · `core/levels` · Traces: FR-04, FR-14, FR-23, LEVEL-1, LEVEL-2

What every level shares, whatever its game.

- **Invariant:** gameId matches ^[a-z][a-z0-9-]{1,31}$; id is "<gameId>-NNN" with NNN = number on three digits (check L1); number >= 1; version >= 1; 1 <= difficulty <= 5.
- **Attributes:** `-id: String`, `-gameId: String`, `-number: int`, `-version: int`, `-difficulty: int`
- **Operations:** `+LevelHeader(id : String, gameId : String, number : int, version : int, difficulty : int)`, `+id() : String`, `+gameId() : String`, `+number() : int`, `+version() : int`, `+difficulty() : int`, `+isNewerThan(other : LevelHeader) : bool`
- **Relations:** association `InvalidValueError` (raises)

#### `LevelCatalog` — class

domain · `hexablock_engine` · `core/levels` · Traces: FR-02, FR-14, LEVEL-1

The levels of one game in number order. mergedWith joins the bundled and the downloaded catalogs, and the higher version of a level wins (LEVEL-1, FR-14): the only place of that rule (MD-12). isUnlocked: the first level, and every level after a completed one (LEVEL-1). nextAfter gives the next level in order.

- **Invariant:** one header per level id; every header of gameId.
- **Attributes:** `-gameId: String`, `-headers: List<LevelHeader>`
- **Operations:** `+LevelCatalog(gameId : String, headers : List<LevelHeader>)`, `+mergedWith(other : LevelCatalog) : LevelCatalog`, `+inOrder() : List<LevelHeader>`, `+headerOf(levelId : String) : LevelHeader`, `+isUnlocked(levelId : String, completed : Set<String>) : bool`, `+nextAfter(levelId : String) : LevelHeader`
- **Relations:** aggregation `LevelHeader` [*] headers; association `InvalidValueError` (raises)

### Hexa Lines (domain)

**Folder `variants/hexa_lines`**

#### `HexaLinesEngine` — class

domain · `hexablock_engine` · `variants/hexa_lines` · Traces: C-19, C-19a, C-11a

Dart typedef: the generic engine bound to this variant (UML «bind» with TCell → TileColor, TMove → LinesMove, TState → LinesState). Adds no code; its constructor is GameEngine's.

- **Operations:** `+HexaLinesEngine(rules : IGameRules<TileColor, LinesMove, LinesState>, initial : LinesState)`
- **Relations:** bind `GameEngine<TileColor, LinesMove, LinesState>`

#### `HexaLinesFactory` — class

domain · `hexablock_engine` · `variants/hexa_lines` · Abstract Factory (concrete factory) · Traces: FR-30, FR-31, FR-37, NFR-01, NFR-05, C-20

Creates the Hexa Lines family: a regular board of the configured radius (4, FR-30), the rules with LinesScoringPolicy and LineClearRule, the first tray drawn from a SeededPieceSource (the seed and the catalog recipe), no capabilities (no undo, FR-37) and the high-score progress model.

- **Attributes:** `-catalog: List<LinesPiece>`, `-seed: int`, `-random: IRandomSource`, `-topology: ITopology`, `-radius: int`
- **Operations:** `+HexaLinesFactory(catalog : List<LinesPiece>, seed : int, random : IRandomSource, topology : ITopology, radius : int)`, `+createBoard() : Board<TileColor>`, `+createRules() : IGameRules<TileColor, LinesMove, LinesState>`, `+createInitialState(board : Board<TileColor>) : LinesState`, `+createCapabilities(engine : GameEngine<TileColor, LinesMove, LinesState>) : CapabilitySet`, `+createProgressModel() : IProgressModel`
- **Relations:** realization `IGameFactory<TileColor, LinesMove, LinesState>`; aggregation `LinesPiece` [*] catalog; association `IRandomSource` [1] random; association `ITopology` [1] topology; association `HexaLinesRules` (creates); association `LinesState` (creates); association `CatalogRecipe` (creates); association `SeededPieceSource` (creates); association `HighScoreProgress` (creates)

#### `LinesState` — class

domain · `hexablock_engine` · `variants/hexa_lines` · Traces: FR-31, FR-32, FR-34, FR-35, FR-36, FR-16, LINES-3

The whole state of a Hexa Lines game. start draws the first tray from the source. Immutable; each transition returns a new state and keeps its own consistency (the placed cells are free; the slot held a piece). lastCellsPlaced and lastLinesCleared are what the last move did, for the scoring policy. Saved whole for FR-16; sourceCursor is the generator state.

- **Invariant:** score >= 0; streak >= 0; 0 <= lastCellsPlaced <= 5; lastLinesCleared >= 0.
- **Attributes:** `-board: Board<TileColor>`, `-tray: Tray`, `-score: int`, `-streak: int`, `-source: IPieceSource<LinesPiece>`, `-lastCellsPlaced: int`, `-lastLinesCleared: int`
- **Operations:** `static +start(board : Board<TileColor>, source : IPieceSource<LinesPiece>) : LinesState`, `+LinesState(board : Board<TileColor>, tray : Tray, score : int, streak : int, source : IPieceSource<LinesPiece>, lastCellsPlaced : int, lastLinesCleared : int)`, `+board() : Board<TileColor>`, `+tray() : Tray`, `+score() : int`, `+streak() : int`, `+lastCellsPlaced() : int`, `+lastLinesCleared() : int`, `+sourceCursor() : int`, `+canPlace(slot : int, at : Coordinate) : bool`, `+anyPieceFits() : bool`, `+withPiecePlaced(slot : int, at : Coordinate) : LinesState`, `+withLinesCleared(lines : List<List<Coordinate>>, cleared : Set<Coordinate>) : LinesState`, `+withPointsAdded(points : int) : LinesState`, `+withTrayRefilled() : LinesState`
- **Relations:** association `Board` [1] board; composition `Tray` [1] tray; association `IPieceSource` [1] source; association `InvalidValueError` (raises)

#### `Tray` — class

domain · `hexablock_engine` · `variants/hexa_lines` · Traces: FR-31

The three slots of offered pieces. A taken slot stays empty until the tray is empty; refilled draws three pieces and returns the source after them.

- **Invariant:** exactly 3 slots; each holds a piece or nothing.
- **Attributes:** `-slots: List<LinesPiece>`
- **Operations:** `+Tray(slots : List<LinesPiece>)`, `+pieceAt(slot : int) : LinesPiece`, `+offered() : Map<int, LinesPiece>`, `+taken(slot : int) : Tray`, `+isEmpty() : bool`, `+refilled(source : IPieceSource<LinesPiece>) : ({Tray tray, IPieceSource<LinesPiece> source})`
- **Relations:** aggregation `LinesPiece` [*] slots; association `InvalidValueError` (raises)

#### `LinesPiece` — class

domain · `hexablock_engine` · `variants/hexa_lines` · Traces: FR-31, LINES-4, LINES-5, LINES-7

A poly-hex of 1 to 5 cells with its color. It never rotates.

- **Invariant:** shape has 1 to 5 cells.
- **Attributes:** `-shape: Shape`, `-color: TileColor`
- **Operations:** `+LinesPiece(shape : Shape, color : TileColor)`, `+color() : TileColor`, `+cellsAt(anchor : Coordinate) : Set<Coordinate>`
- **Relations:** association `Shape` [1] shape; association `TileColor` [1] color; association `InvalidValueError` (raises)

#### `CatalogRecipe` — class

domain · `hexablock_engine` · `variants/hexa_lines` · Strategy (concrete strategy) · Traces: FR-31, LINES-5, LINES-6, NFR-05

Draws one catalog entry uniformly (LINES-6). The catalog is configuration (LINES-5): a new shape is a new entry, not a new class.

- **Invariant:** the catalog has at least one piece.
- **Attributes:** `-catalog: List<LinesPiece>`
- **Operations:** `+CatalogRecipe(catalog : List<LinesPiece>)`, `+draw(random : IRandomSource) : ({LinesPiece value, IRandomSource next})`
- **Relations:** realization `IPieceRecipe<LinesPiece>`; aggregation `LinesPiece` [*] catalog; association `InvalidValueError` (raises)

#### `HexaLinesRules` — class

domain · `hexablock_engine` · `variants/hexa_lines` · Strategy (concrete strategy), Strategy (context) · Traces: FR-32, FR-33, FR-35, LINES-1, LINES-2, LINES-6, C-19c

Orchestrates; the state holds the logic. validate: state.canPlace(slot, at), else the key "hexa-lines-does-not-fit". apply: state.withPiecePlaced. resolve: LineClearRule finds and empties the full rows, state.withLinesCleared keeps them and extends or breaks the streak, the scoring policy gives the points from the states before and after, state.withPointsAdded adds them, state.withTrayRefilled refills an empty tray; LinesCleared is the event. evaluate: lost when not state.anyPieceFits(). Strategy context of IScoringPolicy.

- **Attributes:** `-scoring: IScoringPolicy<LinesState>`, `-clearRule: LineClearRule<TileColor>`
- **Operations:** `+HexaLinesRules(scoring : IScoringPolicy<LinesState>, clearRule : LineClearRule<TileColor>)`, `+boardOf(state : LinesState) : Board<TileColor>`, `+validate(state : LinesState, move : LinesMove) : ({bool accepted, String reason})`, `+apply(state : LinesState, move : LinesMove) : LinesState`, `+resolve(state : LinesState) : ({LinesState state, List<GameEvent> events})`, `+evaluate(state : LinesState) : GameEnd`, `+outcomeOf(state : LinesState) : GameOutcome`
- **Relations:** realization `IGameRules<TileColor, LinesMove, LinesState>`; association `IScoringPolicy` [1] scoring; association `LineClearRule` [1] clearRule; association `LinesCleared` (creates)

#### `LinesScoringPolicy` — class

domain · `hexablock_engine` · `variants/hexa_lines` · Strategy (concrete strategy) · Traces: FR-34, LINES-3, FR-05

Points of one move: cells placed + 10 × L × L × streak, where L is the lines cleared by the move.

- **Operations:** `+LinesScoringPolicy()`, `+pointsFor(before : LinesState, after : LinesState) : int`
- **Relations:** realization `IScoringPolicy<LinesState>`

#### `LinesCleared` — event

domain · `hexablock_engine` · `variants/hexa_lines` · Traces: FR-33, FR-09, C-06

One or more lines were cleared (kind "lines-cleared"); the cells are the cleared cells, line by line. The LineCleared event of assignment §3.3.

- **Operations:** `+LinesCleared(lines : List<List<Coordinate>>)`, `+kind() : String`
- **Relations:** generalization `GameEvent`

### Hexa Fit (domain)

**Folder `variants/hexa_fit`**

#### `HexaFitEngine` — class

domain · `hexablock_engine` · `variants/hexa_fit` · Traces: C-19, C-19a, C-11a

Dart typedef: the generic engine bound to this variant (UML «bind» with TCell → int, TMove → FitMove, TState → FitState). Adds no code; its constructor is GameEngine's.

- **Operations:** `+HexaFitEngine(rules : IGameRules<int, FitMove, FitState>, initial : FitState)`
- **Relations:** bind `GameEngine<int, FitMove, FitState>`

#### `HexaFitFactory` — class

domain · `hexablock_engine` · `variants/hexa_fit` · Abstract Factory (concrete factory) · Traces: FR-40, FR-44, FR-45, FIT-5, C-21

Creates the Hexa Fit family from one level: the level's empty figure as the board (level.emptyFigure(), in the topology the level declares); the rules; the state with every piece free, taken from a FixedPieceSource over level.pieces(); the capabilities undo and redo (unlimited history), timer (stopwatch on the Clock port) and hidesBoardWhilePaused (FIT-6); and the progress model with level.par(). TCell is int: the id of the piece that covers a cell (§1.5 "piece id").

- **Attributes:** `-level: FitLevel`, `-clock: Clock`
- **Operations:** `+HexaFitFactory(level : FitLevel, clock : Clock)`, `+createBoard() : Board<int>`, `+createRules() : IGameRules<int, FitMove, FitState>`, `+createInitialState(board : Board<int>) : FitState`, `+createCapabilities(engine : GameEngine<int, FitMove, FitState>) : CapabilitySet`, `+createProgressModel() : IProgressModel`
- **Relations:** realization `IGameFactory<int, FitMove, FitState>`; association `FitLevel` [1] level; association `Clock` [1] clock; association `HexaFitRules` (creates); association `FitState` (creates); association `FixedPieceSource` (creates); association `RedoableSnapshotHistory` (creates); association `GameStopwatch` (creates); association `FitLevelProgress` (creates)

#### `FitLevel` — class

domain · `hexablock_engine` · `variants/hexa_fit` · Traces: FR-40, FR-46, FIT-1, FIT-3, FR-04

A Hexa Fit level, an entity: its identity is the id of its header, which stays the same across versions, and two levels compare by it. It holds the topology its file declares, the closed figure to cover, its pieces and its par. emptyFigure() builds the empty board in the shape of the figure, in its own topology; pieces() gives the tray; par() gives the moves and seconds of three stars (FIT-3). Its constructor is library-private: only FitLevelBuilder, which runs the checks of the level format, creates it; the constructor itself keeps the invariant.

- **Invariant:** figure area = total area of the pieces (F3, FR-40); at least one piece; piece ids unique; parMoves >= 1; parSeconds >= 1.
- **Attributes:** `-header: LevelHeader`, `-topology: ITopology`, `-figure: Set<Coordinate>`, `-pieces: List<FitPiece>`, `-parMoves: int`, `-parSeconds: int`
- **Operations:** `~FitLevel(header : LevelHeader, topology : ITopology, figure : Set<Coordinate>, pieces : List<FitPiece>, parMoves : int, parSeconds : int)`, `+id() : String`, `+emptyFigure() : Board<int>`, `+pieces() : List<FitPiece>`, `+par() : ({int moves, int seconds})`, `+operator ==(other : Object) : bool`, `+hashCode() : int`
- **Relations:** association `LevelHeader` [1] header; association `ITopology` [1] topology; composition `FitPiece` [*] pieces; association `BoardBuilder` (builds its board with)

#### `FitPiece` — class

domain · `hexablock_engine` · `variants/hexa_fit` · Traces: FR-40, FIT-2

A piece of a level, an entity: it compares by its id, so two equal shapes are two pieces (FIT-2). cellsAt(anchor, steps) gives the cells it covers when it is turned by steps and its origin lies at anchor; size() is its number of cells, which FitLevel adds up to check that the pieces can cover the figure. FitLevel keeps the ids unique.

- **Invariant:** id >= 0.
- **Attributes:** `-id: int`, `-shape: Shape`
- **Operations:** `+FitPiece(id : int, shape : Shape)`, `+id() : int`, `+size() : int`, `+cellsAt(anchor : Coordinate, steps : int) : Set<Coordinate>`, `+operator ==(other : Object) : bool`, `+hashCode() : int`
- **Relations:** association `Shape` [1] shape; association `InvalidValueError` (raises)

#### `FitState` — class

domain · `hexablock_engine` · `variants/hexa_fit` · Memento (originator) · Traces: FR-41, FR-42, FR-43, FIT-4, FR-45

The state of a Hexa Fit game: the board covered by piece ids, the placements (piece id → origin cell), the orientation of each piece in rotation steps, and the move count. Each transition returns a new state and adds its moves (1, or the rotation steps; FIT-4).

- **Invariant:** a piece is either placed (one placement) or free; the board holds exactly the cells of the placed pieces; moves >= 0.
- **Attributes:** `-board: Board<int>`, `-pieces: List<FitPiece>`, `-placements: Map<int, Coordinate>`, `-orientations: Map<int, int>`, `-moves: int`
- **Operations:** `static +start(board : Board<int>, pieces : List<FitPiece>) : FitState`, `+board() : Board<int>`, `+moves() : int`, `+toSnapshot() : FitSnapshot`, `+restoredFrom(snapshot : FitSnapshot) : FitState`, `+orientationOf(piece : int) : int`, `+isPlaced(piece : int) : bool`, `+freePieces() : List<FitPiece>`, `+isCovered() : bool`, `+canPlace(piece : int, at : Coordinate) : bool`, `+withPlaced(piece : int, at : Coordinate) : FitState`, `+withLifted(piece : int) : FitState`, `+withRotated(piece : int, steps : int) : FitState`
- **Relations:** realization `ISnapshotable<FitState, FitSnapshot>`; association `Board` [1] board; aggregation `FitPiece` [*] pieces; association `FitSnapshot` (creates)

#### `FitSnapshot` — memento

domain · `hexablock_engine` · `variants/hexa_fit` · Memento (memento) · Traces: FIT-4, FR-45

Memento of Hexa Fit: board, placements and orientations. No move count and no clock: undo and redo never change them (FIT-4). Only FitState reads it.

- **Attributes:** `-board: Board<int>`, `-placements: Map<int, Coordinate>`, `-orientations: Map<int, int>`
- **Operations:** `+FitSnapshot(board : Board<int>, placements : Map<int, Coordinate>, orientations : Map<int, int>)`, `~board() : Board<int>`, `~placements() : Map<int, Coordinate>`, `~orientations() : Map<int, int>`
- **Relations:** association `Board` [1] board

#### `FitMove` — sealed

domain · `hexablock_engine` · `variants/hexa_fit` · Traces: FR-41, FR-42, FIT-4

A Hexa Fit move (Dart sealed class): place, remove or rotate one piece. Each kind validates itself against the state (place only where state.canPlace; remove only a placed piece; rotate only a free piece, FIT-7) and applies itself through the state's transition, so HexaFitRules delegates instead of switching over the kinds. It is not a Command: undo is the Memento of FR-45.

- **Attributes:** `-piece: int`
- **Operations:** `#FitMove(piece : int)`, `#piece() : int`, `abstract +validate(state : FitState) : ({bool accepted, String reason})`, `abstract +applyTo(state : FitState) : FitState`
- **Relations:** association `FitState` (changes)

#### `PlaceFitPiece` — class

domain · `hexablock_engine` · `variants/hexa_fit` · Traces: FR-41, FIT-4

Place a free piece, in its current orientation, with its origin at a cell: valid when state.canPlace(piece, at); applies state.withPlaced(piece, at).

- **Attributes:** `-at: Coordinate`
- **Operations:** `+PlaceFitPiece(piece : int, at : Coordinate)`, `+validate(state : FitState) : ({bool accepted, String reason})`, `+applyTo(state : FitState) : FitState`
- **Relations:** generalization `FitMove`

#### `RemoveFitPiece` — class

domain · `hexablock_engine` · `variants/hexa_fit` · Traces: FR-41, FIT-4

Take a placed piece off the figure: valid when state.isPlaced(piece); applies state.withLifted(piece).

- **Operations:** `+RemoveFitPiece(piece : int)`, `+validate(state : FitState) : ({bool accepted, String reason})`, `+applyTo(state : FitState) : FitState`
- **Relations:** generalization `FitMove`

#### `RotateFitPiece` — class

domain · `hexablock_engine` · `variants/hexa_fit` · Traces: FR-42, FIT-2, FIT-4

Turn a free piece by some rotation steps (each step counts one move): valid when the piece is free; applies state.withRotated(piece, steps).

- **Invariant:** steps >= 1.
- **Attributes:** `-steps: int`
- **Operations:** `+RotateFitPiece(piece : int, steps : int)`, `+validate(state : FitState) : ({bool accepted, String reason})`, `+applyTo(state : FitState) : FitState`
- **Relations:** generalization `FitMove`; association `InvalidValueError` (raises)

#### `HexaFitRules` — class

domain · `hexablock_engine` · `variants/hexa_fit` · Strategy (concrete strategy) · Traces: FR-41, FR-42, FR-43, FIT-2, FIT-4, C-19c, FIT-7

Orchestrates; the moves and the state hold the logic. validate: move.validate(state). apply: move.applyTo(state). resolve: nothing to settle. evaluate: won when state.isCovered(); never lost (FR-43).

- **Operations:** `+HexaFitRules()`, `+boardOf(state : FitState) : Board<int>`, `+validate(state : FitState, move : FitMove) : ({bool accepted, String reason})`, `+apply(state : FitState, move : FitMove) : FitState`, `+resolve(state : FitState) : ({FitState state, List<GameEvent> events})`, `+evaluate(state : FitState) : GameEnd`, `+outcomeOf(state : FitState) : GameOutcome`
- **Relations:** realization `IGameRules<int, FitMove, FitState>`

#### `FitLevelBuilder` — class

domain · `hexablock_engine` · `variants/hexa_fit` · Builder (builder) · Traces: ADR-0006, FIT-1, FR-04, FR-14

Builds a valid FitLevel and refuses an invalid one with InvalidValueError naming the check: the topology the level declares must be registered (board.topology), then the Hexa Fit checks of the level format F1–F4, FIT-1 (connected, no holes) and the common checks (L1, L2); it gives each piece a unique id and builds its shape in the resolved topology. F5 (the optional solution) is checked by the API validator and by a test over the bundled levels.

- **Attributes:** `-topologies: TopologyRegistry`, `-topologyId: String`, `-header: LevelHeader`, `-figure: Set<Coordinate>`, `-pieceCells: List<Set<Coordinate>>`, `-parMoves: int`, `-parSeconds: int`
- **Operations:** `+FitLevelBuilder(topologies : TopologyRegistry)`, `+withHeader(header : LevelHeader) : FitLevelBuilder`, `+withTopology(id : String) : FitLevelBuilder`, `+withFigure(cells : Iterable<Coordinate>) : FitLevelBuilder`, `+withPiece(cells : Iterable<Coordinate>) : FitLevelBuilder`, `+withPar(moves : int, seconds : int) : FitLevelBuilder`, `+build() : FitLevel`
- **Relations:** association `TopologyRegistry` [1] topologies; association `FitLevel` (creates); association `FitPiece` (creates); association `Shape` (creates); association `InvalidValueError` (raises)

#### `FitLevelProgress` — class

domain · `hexablock_engine` · `variants/hexa_fit` · Strategy (concrete strategy) · Traces: FIT-3, FR-44, RANK-1, C-19e

Hexa Fit progress for one level: stars = 1 + (moves <= par moves) + (seconds <= par seconds); better by stars, then fewer moves, then fewer seconds (RANK-1). The factory creates it with the level's par.

- **Attributes:** `-parMoves: int`, `-parSeconds: int`
- **Operations:** `+FitLevelProgress(parMoves : int, parSeconds : int)`, `+resultOf(outcome : GameOutcome, at : DateTime) : GameResult`, `+isBetter(candidate : GameResult, best : GameResult) : bool`
- **Relations:** realization `IProgressModel`

### Hexa Sort (domain)

**Folder `variants/hexa_sort`**

#### `HexaSortEngine` — class

domain · `hexablock_engine` · `variants/hexa_sort` · Traces: C-19, C-19a, C-11a

Dart typedef: the generic engine bound to this variant (UML «bind» with TCell → ColorStack, TMove → SortMove, TState → SortState). Adds no code; its constructor is GameEngine's.

- **Operations:** `+HexaSortEngine(rules : IGameRules<ColorStack, SortMove, SortState>, initial : SortState)`
- **Relations:** bind `GameEngine<ColorStack, SortMove, SortState>`

#### `HexaSortFactory` — class

domain · `hexablock_engine` · `variants/hexa_sort` · Abstract Factory (concrete factory) · Traces: FR-50, FR-51, FR-56, SORT-6, NFR-05

Creates the Hexa Sort family from one level: the level's empty board (level.emptyBoard(), its radius in the topology it declares); the rules with level.goal(), CascadeResolver and SortScoringPolicy; the state with the first stack drawn from a SeededPieceSource seeded with the level's seed and fed by the level's tray recipe (random.seeded(level.seed()), level.trayRecipe(), SORT-6); no capabilities (no undo, FR-56); and the progress model with level.thresholds().

- **Attributes:** `-level: SortLevel`, `-random: IRandomSource`
- **Operations:** `+HexaSortFactory(level : SortLevel, random : IRandomSource)`, `+createBoard() : Board<ColorStack>`, `+createRules() : IGameRules<ColorStack, SortMove, SortState>`, `+createInitialState(board : Board<ColorStack>) : SortState`, `+createCapabilities(engine : GameEngine<ColorStack, SortMove, SortState>) : CapabilitySet`, `+createProgressModel() : IProgressModel`
- **Relations:** realization `IGameFactory<ColorStack, SortMove, SortState>`; association `SortLevel` [1] level; association `IRandomSource` [1] random; association `HexaSortRules` (creates); association `SortState` (creates); association `SeededPieceSource` (creates); association `CascadeResolver` (creates); association `SortLevelProgress` (creates)

#### `SortLevel` — class

domain · `hexablock_engine` · `variants/hexa_sort` · Traces: FR-50, FR-54, FR-55, SORT-6, SORT-7, FR-04

A Hexa Sort level, an entity: its identity is the id of its header. It holds the topology its file declares, the board radius, the goal, the tray parameters (seed, colors, stack size range: every player gets the same stacks, SORT-6) and the two move thresholds of the stars (SORT-7). emptyBoard() builds the empty board of its radius in its topology; trayRecipe() creates the StackRecipe of its tray, so the colors and sizes it checked never leave it; goal(), seed() and thresholds() give what the rules, the piece source and the progress model need. Library-private constructor: only SortLevelBuilder creates it.

- **Invariant:** radius >= 1; goal >= 1; 0 <= seed <= 2^32 - 1; at least 2 colors, none repeated; 1 <= minStackSize <= maxStackSize <= 9; firstThreshold > secondThreshold >= 1.
- **Attributes:** `-header: LevelHeader`, `-topology: ITopology`, `-radius: int`, `-goal: int`, `-seed: int`, `-colors: List<TileColor>`, `-minStackSize: int`, `-maxStackSize: int`, `-firstThreshold: int`, `-secondThreshold: int`
- **Operations:** `~SortLevel(header : LevelHeader, topology : ITopology, radius : int, goal : int, seed : int, colors : List<TileColor>, minStackSize : int, maxStackSize : int, firstThreshold : int, secondThreshold : int)`, `+id() : String`, `+emptyBoard() : Board<ColorStack>`, `+goal() : int`, `+seed() : int`, `+trayRecipe() : IPieceRecipe<ColorStack>`, `+thresholds() : ({int first, int second})`, `+operator ==(other : Object) : bool`, `+hashCode() : int`
- **Relations:** association `LevelHeader` [1] header; association `ITopology` [1] topology; association `BoardBuilder` (builds its board with); association `StackRecipe` (creates)

#### `SortLevelBuilder` — class

domain · `hexablock_engine` · `variants/hexa_sort` · Builder (builder) · Traces: ADR-0006, FR-04, FR-14, SORT-6, SORT-7

Builds a valid SortLevel and refuses an invalid one with InvalidValueError naming the check: the topology the level declares must be registered (board.topology), then the Hexa Sort checks of the level format (S1, S2) and the common checks (L1, L2).

- **Attributes:** `-topologies: TopologyRegistry`, `-topologyId: String`, `-header: LevelHeader`, `-radius: int`, `-goal: int`, `-seed: int`, `-colors: List<TileColor>`, `-minStackSize: int`, `-maxStackSize: int`, `-firstThreshold: int`, `-secondThreshold: int`
- **Operations:** `+SortLevelBuilder(topologies : TopologyRegistry)`, `+withHeader(header : LevelHeader) : SortLevelBuilder`, `+withTopology(id : String) : SortLevelBuilder`, `+withBoard(radius : int) : SortLevelBuilder`, `+withGoal(goal : int) : SortLevelBuilder`, `+withTray(seed : int, colors : List<TileColor>, minStackSize : int, maxStackSize : int) : SortLevelBuilder`, `+withThresholds(first : int, second : int) : SortLevelBuilder`, `+build() : SortLevel`
- **Relations:** association `TopologyRegistry` [1] topologies; association `SortLevel` (creates); association `InvalidValueError` (raises)

#### `ColorStack` — class

domain · `hexablock_engine` · `variants/hexa_sort` · Traces: FR-50, FR-52, SORT-1

A stack of colored tiles, bottom to top: the content of a Sort cell (§1.5 "stack of colors").

- **Invariant:** at least one tile.
- **Attributes:** `-tiles: List<TileColor>`
- **Operations:** `+ColorStack(tiles : List<TileColor>)`, `+tiles() : List<TileColor>`, `+height() : int`, `+top() : TileColor`, `+topBlock() : TopBlock`, `+withBlockOnTop(block : TopBlock) : ColorStack`, `+withoutTopBlock() : ColorStack`
- **Relations:** aggregation `TileColor` [*] tiles; association `TopBlock` (creates); association `InvalidValueError` (raises)

#### `TopBlock` — class

domain · `hexablock_engine` · `variants/hexa_sort` · Traces: SORT-1, SORT-4, FR-53

The contiguous run of same-color tiles at the top of a stack: the unit of transfer.

- **Invariant:** size >= 1.
- **Attributes:** `-color: TileColor`, `-size: int`
- **Operations:** `+TopBlock(color : TileColor, size : int)`, `+size() : int`, `+reachesRemoval() : bool`, `+joinedWith(other : TopBlock) : TopBlock`
- **Relations:** association `TileColor` [1] color; association `InvalidValueError` (raises)

#### `SortState` — class

domain · `hexablock_engine` · `variants/hexa_sort` · Traces: FR-51, FR-53, FR-54, SORT-5, SORT-6, SORT-7, SCORE-1

The state of a Hexa Sort game: the board of stacks, the offered stack, the tray source, goals, moves, score, and the blocks the last cascade removed (for the scoring policy). start draws the first offered stack. Each transition returns a new state; goals, moves and score only grow.

- **Invariant:** goals, moves and score >= 0.
- **Attributes:** `-board: Board<ColorStack>`, `-offered: ColorStack`, `-source: IPieceSource<ColorStack>`, `-goals: int`, `-moves: int`, `-score: int`, `-lastRemoved: List<TopBlock>`
- **Operations:** `static +start(board : Board<ColorStack>, source : IPieceSource<ColorStack>) : SortState`, `+board() : Board<ColorStack>`, `+offered() : ColorStack`, `+goals() : int`, `+moves() : int`, `+score() : int`, `+lastRemoved() : List<TopBlock>`, `+hasEmptyCell() : bool`, `+reaches(goal : int) : bool`, `+withStackPlaced(at : Coordinate) : SortState`, `+withCascade(board : Board<ColorStack>, removed : List<TopBlock>) : SortState`, `+withPointsAdded(points : int) : SortState`
- **Relations:** association `Board` [1] board; association `ColorStack` [1] offered; association `IPieceSource` [1] source; aggregation `TopBlock` [*] lastRemoved; association `InvalidValueError` (raises)

#### `HexaSortRules` — class

domain · `hexablock_engine` · `variants/hexa_sort` · Strategy (concrete strategy), Strategy (context) · Traces: FR-51, FR-52, FR-53, FR-54, SORT-5, C-19c

Orchestrates; the state holds the logic. validate: the cell is on the board and empty, else "hexa-sort-cell-taken". apply: state.withStackPlaced(at) puts the offered stack there, counts the move and draws the next stack. resolve: CascadeResolver runs the cascade from the placed cell, state.withCascade applies it and counts the goals, the scoring policy gives the points, state.withPointsAdded adds them. evaluate: won when state.reaches(goal), else lost when not state.hasEmptyCell() (SORT-5). Strategy context of IScoringPolicy.

- **Attributes:** `-goal: int`, `-cascade: CascadeResolver`, `-scoring: IScoringPolicy<SortState>`
- **Operations:** `+HexaSortRules(goal : int, cascade : CascadeResolver, scoring : IScoringPolicy<SortState>)`, `+boardOf(state : SortState) : Board<ColorStack>`, `+validate(state : SortState, move : SortMove) : ({bool accepted, String reason})`, `+apply(state : SortState, move : SortMove) : SortState`, `+resolve(state : SortState) : ({SortState state, List<GameEvent> events})`, `+evaluate(state : SortState) : GameEnd`, `+outcomeOf(state : SortState) : GameOutcome`
- **Relations:** realization `IGameRules<ColorStack, SortMove, SortState>`; association `CascadeResolver` [1] cascade; association `IScoringPolicy` [1] scoring

#### `CascadeResolver` — class

domain · `hexablock_engine` · `variants/hexa_sort` · Traces: FR-52, FR-53, SORT-1, SORT-2, SORT-3, SORT-4

The cascade of SORT-1..4: top blocks of the same color move toward the stack with more of that color (tie: SORT-2), in the order of SORT-3, until nothing moves; a block of 10 or more is removed (SORT-4). Returns the board, the removed blocks and the events in order.

- **Operations:** `+CascadeResolver()`, `+resolveFrom(board : Board<ColorStack>, placedAt : Coordinate) : ({Board<ColorStack> board, List<TopBlock> removed, List<GameEvent> events})`
- **Relations:** association `StackTransferred` (creates); association `BlockRemoved` (creates)

#### `StackRecipe` — class

domain · `hexablock_engine` · `variants/hexa_sort` · Strategy (concrete strategy) · Traces: SORT-6, SORT-8, NFR-05

Draws one stack (SORT-8): a size uniform in [minSize, maxSize], then each tile's color uniform among the colors, bottom tile first, every draw from the level's seed.

- **Invariant:** at least 2 colors; 1 <= minSize <= maxSize <= 9.
- **Attributes:** `-colors: List<TileColor>`, `-minSize: int`, `-maxSize: int`
- **Operations:** `+StackRecipe(colors : List<TileColor>, minSize : int, maxSize : int)`, `+draw(random : IRandomSource) : ({ColorStack value, IRandomSource next})`
- **Relations:** realization `IPieceRecipe<ColorStack>`; association `ColorStack` (creates); association `InvalidValueError` (raises)

#### `SortScoringPolicy` — class

domain · `hexablock_engine` · `variants/hexa_sort` · Strategy (concrete strategy) · Traces: SCORE-1, FR-05

10 points per tile removed in the move.

- **Operations:** `+SortScoringPolicy()`, `+pointsFor(before : SortState, after : SortState) : int`
- **Relations:** realization `IScoringPolicy<SortState>`

#### `SortLevelProgress` — class

domain · `hexablock_engine` · `variants/hexa_sort` · Strategy (concrete strategy) · Traces: SORT-7, RANK-1, C-19e

Hexa Sort progress for one level: no result when the level is lost; stars = 1 + thresholds met (SORT-7); better by stars, then fewer moves (RANK-1). The factory creates it with the level's thresholds.

- **Invariant:** firstThreshold > secondThreshold >= 1.
- **Attributes:** `-firstThreshold: int`, `-secondThreshold: int`
- **Operations:** `+SortLevelProgress(firstThreshold : int, secondThreshold : int)`, `+resultOf(outcome : GameOutcome, at : DateTime) : GameResult`, `+isBetter(candidate : GameResult, best : GameResult) : bool`
- **Relations:** realization `IProgressModel`; association `InvalidValueError` (raises)

#### `StackTransferred` — event

domain · `hexablock_engine` · `variants/hexa_sort` · Traces: FR-52, SORT-1

A top block moved from one stack to a neighbor (kind "stack-transferred"); the cells are [from, to]. The StackMerged event of assignment §3.3.

- **Operations:** `+StackTransferred(from : Coordinate, to : Coordinate)`, `+kind() : String`
- **Relations:** generalization `GameEvent`

#### `BlockRemoved` — event

domain · `hexablock_engine` · `variants/hexa_sort` · Traces: FR-53, SORT-4

A block of 10 or more tiles left the board (kind "block-removed"); the cell is [at].

- **Operations:** `+BlockRemoved(at : Coordinate)`, `+kind() : String`
- **Relations:** generalization `GameEvent`

### Hexa Merge (domain)

**Folder `variants/hexa_merge`**

#### `HexaMergeEngine` — class

domain · `hexablock_engine` · `variants/hexa_merge` · Traces: C-19, C-19a, C-11a

Dart typedef: the generic engine bound to this variant (UML «bind» with TCell → NumberTile, TMove → MergeMove, TState → MergeState). Adds no code; its constructor is GameEngine's.

- **Operations:** `+HexaMergeEngine(rules : IGameRules<NumberTile, MergeMove, MergeState>, initial : MergeState)`
- **Relations:** bind `GameEngine<NumberTile, MergeMove, MergeState>`

#### `HexaMergeFactory` — class

domain · `hexablock_engine` · `variants/hexa_merge` · Abstract Factory (concrete factory) · Traces: FR-60, FR-63, FR-66, MERGE-3, NFR-01, NFR-05

Creates the Hexa Merge family: a regular board of the configured radius (2, FR-60), the rules with the reusable SlideMergeRule<NumberTile> and MergeScoringPolicy, a state with two spawned tiles, the capability undo (one step, no redo), and the high-score progress model. Target (2048) and spawn odds are configuration.

- **Attributes:** `-seed: int`, `-random: IRandomSource`, `-topology: ITopology`, `-radius: int`, `-target: NumberTile`, `-fourPerHundred: int`
- **Operations:** `+HexaMergeFactory(seed : int, random : IRandomSource, topology : ITopology, radius : int, target : NumberTile, fourPerHundred : int)`, `+createBoard() : Board<NumberTile>`, `+createRules() : IGameRules<NumberTile, MergeMove, MergeState>`, `+createInitialState(board : Board<NumberTile>) : MergeState`, `+createCapabilities(engine : GameEngine<NumberTile, MergeMove, MergeState>) : CapabilitySet`, `+createProgressModel() : IProgressModel`
- **Relations:** realization `IGameFactory<NumberTile, MergeMove, MergeState>`; association `IRandomSource` [1] random; association `ITopology` [1] topology; association `NumberTile` [1] target; association `HexaMergeRules` (creates); association `MergeState` (creates); association `TileSpawnRecipe` (creates); association `SeededPieceSource` (creates); association `SlideMergeRule` (creates); association `SnapshotHistory` (creates); association `HighScoreProgress` (creates)

#### `NumberTile` — class

domain · `hexablock_engine` · `variants/hexa_merge` · Traces: FR-60, FR-62, C-19a, C-19f, ADR-0010

The content of a Hexa Merge cell: the integer of §1.5, inside a class because the engine needs a capability of the content (IMergeable, C-19f) and Dart's int cannot implement an interface (ADR-0010). Merges with an equal tile into its double.

- **Invariant:** value is a power of 2 and >= 2.
- **Attributes:** `-value: int`
- **Operations:** `+NumberTile(value : int)`, `+value() : int`, `+canMergeWith(other : NumberTile) : bool`, `+mergedWith(other : NumberTile) : NumberTile`, `+reaches(target : NumberTile) : bool`
- **Relations:** realization `IMergeable<NumberTile>`; association `InvalidValueError` (raises)

#### `MergeState` — class

domain · `hexablock_engine` · `variants/hexa_merge` · Memento (originator) · Traces: FR-60, FR-64, FR-65, FR-66, FR-16, SCORE-2

The state of a Hexa Merge game. start spawns two tiles (MERGE-3). afterSlide keeps the slid board and the merged tiles with their cells, and sets targetReached when a merged value reaches the target; undoing that move restores targetReached = false, so the notice can show again. Saved whole for FR-16 (unnamed constructor, used by the codec); sourceCursor is the generator state.

- **Invariant:** score >= 0.
- **Attributes:** `-board: Board<NumberTile>`, `-score: int`, `-source: IPieceSource<TileSpawn>`, `-targetReached: bool`, `-lastMerged: Map<Coordinate, NumberTile>`
- **Operations:** `static +start(board : Board<NumberTile>, source : IPieceSource<TileSpawn>) : MergeState`, `+MergeState(board : Board<NumberTile>, score : int, source : IPieceSource<TileSpawn>, targetReached : bool)`, `+board() : Board<NumberTile>`, `+score() : int`, `+targetReached() : bool`, `+lastMerged() : Map<Coordinate, NumberTile>`, `+sourceCursor() : int`, `+toSnapshot() : MergeSnapshot`, `+restoredFrom(snapshot : MergeSnapshot) : MergeState`, `+afterSlide(board : Board<NumberTile>, merged : Map<Coordinate, NumberTile>, target : NumberTile) : MergeState`, `+withPointsAdded(points : int) : MergeState`, `+withSpawn() : MergeState`
- **Relations:** realization `ISnapshotable<MergeState, MergeSnapshot>`; association `Board` [1] board; association `IPieceSource` [1] source; association `MergeSnapshot` (creates); association `InvalidValueError` (raises)

#### `MergeSnapshot` — memento

domain · `hexablock_engine` · `variants/hexa_merge` · Memento (memento) · Traces: SCORE-2, MERGE-4, FR-66

Memento of Hexa Merge: board, score, the tile source with its generator state, and whether the target was reached. Undo brings back the same next tile (MERGE-4). Only MergeState reads it.

- **Attributes:** `-board: Board<NumberTile>`, `-score: int`, `-source: IPieceSource<TileSpawn>`, `-targetReached: bool`
- **Operations:** `+MergeSnapshot(board : Board<NumberTile>, score : int, source : IPieceSource<TileSpawn>, targetReached : bool)`, `~board() : Board<NumberTile>`, `~score() : int`, `~source() : IPieceSource<TileSpawn>`, `~targetReached() : bool`
- **Relations:** association `Board` [1] board; association `IPieceSource` [1] source

#### `HexaMergeRules` — class

domain · `hexablock_engine` · `variants/hexa_merge` · Strategy (concrete strategy), Strategy (context) · Traces: FR-61, FR-62, FR-63, FR-64, FR-65, MERGE-1, MERGE-3, SCORE-2, C-19c

Orchestrates; the state holds the logic. validate: refuse a swipe that changes nothing ("hexa-merge-nothing-moves"), so it never reaches the history. apply: SlideMergeRule slides and merges, state.afterSlide keeps the result. resolve: the scoring policy gives the points (the merges happened in apply, so resolve scores them), state.withPointsAdded adds them, state.withSpawn adds one tile in an empty cell; TilesMerged, TileSpawned and, the first time, TargetReached are the events. evaluate: lost when SlideMergeRule.canSlide is false (MERGE-1). Strategy context of IScoringPolicy.

- **Attributes:** `-slide: SlideMergeRule<NumberTile>`, `-scoring: IScoringPolicy<MergeState>`, `-target: NumberTile`
- **Operations:** `+HexaMergeRules(slide : SlideMergeRule<NumberTile>, scoring : IScoringPolicy<MergeState>, target : NumberTile)`, `+boardOf(state : MergeState) : Board<NumberTile>`, `+validate(state : MergeState, move : MergeMove) : ({bool accepted, String reason})`, `+apply(state : MergeState, move : MergeMove) : MergeState`, `+resolve(state : MergeState) : ({MergeState state, List<GameEvent> events})`, `+evaluate(state : MergeState) : GameEnd`, `+outcomeOf(state : MergeState) : GameOutcome`
- **Relations:** realization `IGameRules<NumberTile, MergeMove, MergeState>`; association `SlideMergeRule` [1] slide; association `IScoringPolicy` [1] scoring; association `TilesMerged` (creates); association `TileSpawned` (creates); association `TargetReached` (creates)

#### `TileSpawn` — class

domain · `hexablock_engine` · `variants/hexa_merge` · Traces: FR-63, NFR-05, game-rules Terms

A tile to add after a move: its value and a raw draw that picks one of the empty cells in fixed order (draw modulo the number of empty cells; the bias, below 1 in 10^8 for 19 cells, does not matter in a game).

- **Invariant:** tile value is 2 or 4; 0 <= slotDraw <= 2^32 - 1.
- **Attributes:** `-tile: NumberTile`, `-slotDraw: int`
- **Operations:** `+TileSpawn(tile : NumberTile, slotDraw : int)`, `+tile() : NumberTile`, `+cellIn(empty : List<Coordinate>) : Coordinate`
- **Relations:** association `NumberTile` [1] tile; association `InvalidValueError` (raises)

#### `TileSpawnRecipe` — class

domain · `hexablock_engine` · `variants/hexa_merge` · Strategy (concrete strategy) · Traces: FR-63, NFR-05

Draws one TileSpawn: a 4 with fourPerHundred chances in a hundred, else a 2, and a raw slot draw.

- **Invariant:** 0 <= fourPerHundred <= 100.
- **Attributes:** `-fourPerHundred: int`
- **Operations:** `+TileSpawnRecipe(fourPerHundred : int)`, `+draw(random : IRandomSource) : ({TileSpawn value, IRandomSource next})`
- **Relations:** realization `IPieceRecipe<TileSpawn>`; association `TileSpawn` (creates); association `InvalidValueError` (raises)

#### `MergeScoringPolicy` — class

domain · `hexablock_engine` · `variants/hexa_merge` · Strategy (concrete strategy) · Traces: FR-65, SCORE-2

Points of one move: the sum of the values in after.lastMerged(); spawned tiles add nothing.

- **Operations:** `+MergeScoringPolicy()`, `+pointsFor(before : MergeState, after : MergeState) : int`
- **Relations:** realization `IScoringPolicy<MergeState>`

#### `TilesMerged` — event

domain · `hexablock_engine` · `variants/hexa_merge` · Traces: FR-62, C-06

One or more merges happened (kind "tiles-merged"); the cells are where the merged tiles now lie. The TileMerged event of assignment §3.3.

- **Operations:** `+TilesMerged(cells : List<Coordinate>)`, `+kind() : String`
- **Relations:** generalization `GameEvent`

#### `TileSpawned` — event

domain · `hexablock_engine` · `variants/hexa_merge` · Traces: FR-63

A new tile appeared (kind "tile-spawned"); the cell is [at].

- **Operations:** `+TileSpawned(at : Coordinate)`, `+kind() : String`
- **Relations:** generalization `GameEvent`

#### `TargetReached` — event

domain · `hexablock_engine` · `variants/hexa_merge` · Traces: FR-64, MERGE-1

The target tile (2048) appeared for the first time (kind "target-reached"); the cell is where it lies.

- **Operations:** `+TargetReached(at : Coordinate)`, `+kind() : String`
- **Relations:** generalization `GameEvent`

### Use cases (`hexablock_application`)

**Folder `ports/input`**

#### `ListGamesUseCase` — interface, use case (input port)

application · `hexablock_application` · `ports/input` · Traces: FR-01, FR-08, FR-19, C-22

See the games of the suite on the home screen, each with its best result and whether it has a saved game.

- **Operations:** `+listGames() : Future<List<GameSummary>>`

#### `ListLevelsUseCase` — interface, use case (input port)

application · `hexablock_application` · `ports/input` · Traces: FR-02, FR-14, LEVEL-1

See the levels of a level-based game with their lock and best result.

- **Operations:** `+listLevels(gameId : String) : Future<List<({LevelHeader header, bool unlocked, ProgressRecord best})>>`

#### `StartGameUseCase` — interface, use case (input port)

application · `hexablock_application` · `ports/input` · Traces: FR-03, C-22, C-20, LEVEL-1

Start a game of any variant, by game id and, for level games, level. The caller passes its output boundary (the screen); the answer is the first view, never the running session, so moves can only go through ApplyMoveUseCase.

- **Operations:** `+start(gameId : String, levelId : String, output : ISessionListener) : Future<SessionView>`

#### `ContinueGameUseCase` — interface, use case (input port)

application · `hexablock_application` · `ports/input` · Traces: FR-16, FR-19

Continue: reopen the last game or level played, resuming its saved game when there is one.

- **Operations:** `+lastPlayed() : Future<GameSummary>`, `+continueLast(output : ISessionListener) : Future<SessionView>`

#### `PlayAgainUseCase` — interface, use case (input port)

application · `hexablock_application` · `ports/input` · Traces: FR-06, FR-07, LEVEL-1

After a game ends: retry or play a new game of the same game and level, or play the next level.

- **Operations:** `+retry(output : ISessionListener) : Future<SessionView>`, `+nextLevel(output : ISessionListener) : Future<SessionView>`

#### `LeaveGameUseCase` — interface, use case (input port)

application · `hexablock_application` · `ports/input` · Traces: FR-16, FR-19

Leave the game being played (the exit confirmation of the game screen).

- **Operations:** `+leave() : Future<void>`

#### `ApplyMoveUseCase` — interface, use case (input port)

application · `hexablock_application` · `ports/input` · Traces: FR-03, FR-08, C-22, C-19c

Play one move in the active game; when the move ends the game, the answer says how it ended.

- **Operations:** `+apply(intent : PlayerIntent) : Future<FinishedGame>`

#### `UndoMoveUseCase` — interface, use case (input port)

application · `hexablock_application` · `ports/input` · Traces: FR-45, FR-66, C-21

Undo or redo the last move when the active game offers it; answers whether it did.

- **Operations:** `+undo() : bool`, `+redo() : bool`

#### `PauseGameUseCase` — interface, use case (input port)

application · `hexablock_application` · `ports/input` · Traces: FIT-5, FIT-6, FR-17

Pause the active game (background, pause button, How to play) and resume it; pausing saves a game in progress when its variant can, so an app closed in the background loses nothing (FR-16).

- **Operations:** `+pause() : Future<void>`, `+resume() : void`

#### `SyncWithServerUseCase` — interface, use case (input port)

application · `hexablock_application` · `ports/input` · Traces: FR-12, FR-14, FR-15, FR-21

Bring the device up to date with the server: new levels and, when signed in, the merged progress.

- **Operations:** `+sync() : Future<void>`

#### `GetLeaderboardUseCase` — interface, use case (input port)

application · `hexablock_application` · `ports/input` · Traces: FR-13, FR-22, RANK-1, RANK-2, RANK-3

See the global leaderboard of a game, or of one level of a level-based game.

- **Operations:** `+leaderboard(gameId : String, levelId : String, page : int) : Future<List<LeaderboardEntry>>`

#### `RegisterUseCase` — interface, use case (input port)

application · `hexablock_application` · `ports/input` · Traces: FR-11, FR-20, NFR-06

Create an account and start a signed-in session.

- **Operations:** `+register(credentials : Credentials) : Future<AuthSession>`

#### `SignInUseCase` — interface, use case (input port)

application · `hexablock_application` · `ports/input` · Traces: FR-11, FR-20

Sign in and sign out.

- **Operations:** `+currentSession() : Future<AuthSession>`, `+signIn(credentials : Credentials) : Future<AuthSession>`, `+signOut() : Future<void>`

#### `ChangePreferencesUseCase` — interface, use case (input port)

application · `hexablock_application` · `ports/input` · Traces: FR-09, FR-10, FR-18

Read and change sound, music, language, theme and tile symbols.

- **Operations:** `+current() : Future<Preferences>`, `+update(preferences : Preferences) : Future<void>`

**Folder `services`**

#### `GameSessionService` — class

application · `hexablock_application` · `services` · Strategy (context), Single instance (single instance) · Traces: C-22, C-20, C-21, FR-03, FR-06, FR-07, FR-08, FR-16, FR-19, FR-45, FR-66, LEVEL-1, RANK-1, NFR-05

The interactor of a game session (Martin, ch. 20 and 22): the application rules of one game, for every variant. start refuses a locked level (LEVEL-1, MD-13), takes a fresh seed from the clock (32 bits), reads the level document, asks the variant module for a session, attaches the output boundary of the caller (the screen) and the app-wide listeners injected in the constructor (audio), answers the first view (never the session itself) and remembers the game as the last played (FR-19). apply submits the intent and, when the game ends, turns the outcome into a result with the session's own progress model, keeps it when it beats the saved best (unsynced), discards the saved game and answers a FinishedGame with the next level, if any (FR-06, FR-08). leave saves a game in progress when its variant can (FR-16) and discards it when the game is over. lastPlayed answers the card for Continue; continueLast resumes the saved game of the last game played through VariantModule.resumeSession, or reopens its last level. pause also saves a game in progress when its variant can (FR-16). retry and nextLevel start again with the remembered game id. Undo, redo and pause go through the session's CapabilitySet. One instance, injected; it holds the active session. No game rule and no variant name in it.

- **Attributes:** `-registry: VariantRegistry`, `-levels: ILevelRepository`, `-progress: IProgressRepository`, `-savedGames: ISavedGameRepository`, `-clock: Clock`, `-listeners: List<ISessionListener>`, `-active: PlayableSession`
- **Operations:** `+GameSessionService(registry : VariantRegistry, levels : ILevelRepository, progress : IProgressRepository, savedGames : ISavedGameRepository, clock : Clock, listeners : List<ISessionListener>)`, `+start(gameId : String, levelId : String, output : ISessionListener) : Future<SessionView>`, `+lastPlayed() : Future<GameSummary>`, `+continueLast(output : ISessionListener) : Future<SessionView>`, `+retry(output : ISessionListener) : Future<SessionView>`, `+nextLevel(output : ISessionListener) : Future<SessionView>`, `+leave() : Future<void>`, `+apply(intent : PlayerIntent) : Future<FinishedGame>`, `+undo() : bool`, `+redo() : bool`, `+pause() : Future<void>`, `+resume() : void`
- **Relations:** realization `StartGameUseCase`; realization `ContinueGameUseCase`; realization `PlayAgainUseCase`; realization `LeaveGameUseCase`; realization `ApplyMoveUseCase`; realization `UndoMoveUseCase`; realization `PauseGameUseCase`; association `VariantRegistry` [1] registry; association `ILevelRepository` [1] levels; association `IProgressRepository` [1] progress; association `ISavedGameRepository` [1] savedGames; association `Clock` [1] clock; aggregation `ISessionListener` [*] listeners; association `PlayableSession` active; association `LevelCatalog` (uses); association `FinishedGame` (creates)

#### `CatalogService` — class

application · `hexablock_application` · `services` · Traces: FR-01, FR-02, FR-08, FR-14, FR-19, LEVEL-1

What there is to play. listGames: the registered games in registration order, each with its best result and whether a saved game exists. listLevels: the bundled catalog merged with the downloaded one (LevelCatalog.mergedWith: the higher version wins, MD-12), each level with its lock computed from the completed levels (LEVEL-1) and its best result.

- **Attributes:** `-registry: VariantRegistry`, `-levels: ILevelRepository`, `-progress: IProgressRepository`, `-savedGames: ISavedGameRepository`
- **Operations:** `+CatalogService(registry : VariantRegistry, levels : ILevelRepository, progress : IProgressRepository, savedGames : ISavedGameRepository)`, `+listGames() : Future<List<GameSummary>>`, `+listLevels(gameId : String) : Future<List<({LevelHeader header, bool unlocked, ProgressRecord best})>>`
- **Relations:** realization `ListGamesUseCase`; realization `ListLevelsUseCase`; association `VariantRegistry` [1] registry; association `ILevelRepository` [1] levels; association `IProgressRepository` [1] progress; association `ISavedGameRepository` [1] savedGames; association `LevelCatalog` (uses); association `GameSummary` (creates)

#### `SyncService` — class

application · `hexablock_application` · `services` · Traces: FR-12, FR-14, FR-15, FR-21, FR-23

Sync rules of the app. Levels: fetch the definitions changed since the stored cursor (signed in or not), store them, and keep the cursor the server returned (FR-14; GET /levels?updatedAfter). Progress: only with a valid session, for each game with local progress, send it and store what the server returns as the new local truth: the merge lives in the API (FR-12; PUT /progress/sync). Without network nothing changes and play goes on (FR-15).

- **Attributes:** `-levels: ILevelRepository`, `-levelGateway: ILevelGateway`, `-progress: IProgressRepository`, `-progressGateway: IProgressGateway`, `-sessions: ISessionStore`
- **Operations:** `+SyncService(levels : ILevelRepository, levelGateway : ILevelGateway, progress : IProgressRepository, progressGateway : IProgressGateway, sessions : ISessionStore)`, `+sync() : Future<void>`
- **Relations:** realization `SyncWithServerUseCase`; association `ILevelRepository` [1] levels; association `ILevelGateway` [1] levelGateway; association `IProgressRepository` [1] progress; association `IProgressGateway` [1] progressGateway; association `ISessionStore` [1] sessions

#### `LeaderboardService` — class

application · `hexablock_application` · `services` · Traces: FR-13, FR-22, RANK-1, RANK-2

Reads one page of a leaderboard (limit = pageSize, offset = page × pageSize) and marks the entry of the signed-in player (isMine), the one rule the screen needs that the API does not give.

- **Invariant:** pageSize between 1 and 100 (the limit of the contract).
- **Attributes:** `-gateway: ILeaderboardGateway`, `-sessions: ISessionStore`, `-pageSize: int`
- **Operations:** `+LeaderboardService(gateway : ILeaderboardGateway, sessions : ISessionStore, pageSize : int)`, `+leaderboard(gameId : String, levelId : String, page : int) : Future<List<LeaderboardEntry>>`
- **Relations:** realization `GetLeaderboardUseCase`; association `ILeaderboardGateway` [1] gateway; association `ISessionStore` [1] sessions

#### `AccountService` — class

application · `hexablock_application` · `services` · Traces: FR-11, FR-12, FR-20

Registers or signs in through the API, keeps the session in the secure store and syncs at once, so the progress played offline reaches the server (FR-12). Signing out forgets the session and keeps the local progress (FR-11: the account is only for sync and ranking).

- **Attributes:** `-gateway: IAccountGateway`, `-sessions: ISessionStore`, `-sync: SyncWithServerUseCase`
- **Operations:** `+AccountService(gateway : IAccountGateway, sessions : ISessionStore, sync : SyncWithServerUseCase)`, `+register(credentials : Credentials) : Future<AuthSession>`, `+signIn(credentials : Credentials) : Future<AuthSession>`, `+currentSession() : Future<AuthSession>`, `+signOut() : Future<void>`
- **Relations:** realization `RegisterUseCase`; realization `SignInUseCase`; association `IAccountGateway` [1] gateway; association `ISessionStore` [1] sessions; association `SyncWithServerUseCase` [1] sync

#### `PreferencesService` — class

application · `hexablock_application` · `services` · Traces: FR-09, FR-10, FR-18

Reads and stores the preferences, and applies the sound ones to the audio output at once (mute takes effect without a restart, FR-09).

- **Attributes:** `-repository: IPreferencesRepository`, `-audio: IAudioOutput`
- **Operations:** `+PreferencesService(repository : IPreferencesRepository, audio : IAudioOutput)`, `+current() : Future<Preferences>`, `+update(preferences : Preferences) : Future<void>`
- **Relations:** realization `ChangePreferencesUseCase`; association `IPreferencesRepository` [1] repository; association `IAudioOutput` [1] audio

**Folder `ports/output`**

#### `IProgressRepository` — interface (output port)

application · `hexablock_application` · `ports/output` · Traces: FR-08, FR-12, FR-15, NFR-02

Local store of the best result per game and level. replaceAll stores the merged progress the server returned.

- **Operations:** `+bestOf(gameId : String, levelId : String) : Future<ProgressRecord>`, `+allOf(gameId : String) : Future<List<ProgressRecord>>`, `+gamesWithProgress() : Future<List<String>>`, `+save(record : ProgressRecord) : Future<void>`, `+replaceAll(gameId : String, records : List<ProgressRecord>) : Future<void>`

#### `ILevelRepository` — interface (output port)

application · `hexablock_application` · `ports/output` · Traces: FR-04, FR-14, NFR-02

Bundled and downloaded level definitions and the cursor of the last level sync. It decides nothing: the use cases merge the two catalogs with LevelCatalog (MD-12) and ask for the document of the header that won.

- **Operations:** `+bundled(gameId : String) : Future<LevelCatalog>`, `+downloaded(gameId : String) : Future<LevelCatalog>`, `+documentOf(header : LevelHeader) : Future<String>`, `+store(levels : List<({LevelHeader header, String document})>) : Future<void>`, `+syncCursor() : Future<DateTime>`, `+keepSyncCursor(at : DateTime) : Future<void>`

#### `ISavedGameRepository` — interface (output port)

application · `hexablock_application` · `ports/output` · Traces: FR-16, FR-19, NFR-02

One saved game per variant, and the last game or level played (Continue, FR-19).

- **Operations:** `+save(game : SavedGame) : Future<void>`, `+load(gameId : String) : Future<SavedGame>`, `+discard(gameId : String) : Future<void>`, `+rememberLastPlayed(gameId : String, levelId : String) : Future<void>`, `+lastPlayed() : Future<({String gameId, String levelId})>`

#### `IPreferencesRepository` — interface (output port)

application · `hexablock_application` · `ports/output` · Traces: FR-09, FR-10, FR-18, NFR-02

Stored preferences.

- **Operations:** `+load() : Future<Preferences>`, `+save(preferences : Preferences) : Future<void>`

#### `ISessionStore` — interface (output port)

application · `hexablock_application` · `ports/output` · Traces: FR-11, NFR-06

Secure storage of the signed-in session.

- **Operations:** `+current() : Future<AuthSession>`, `+keep(session : AuthSession) : Future<void>`, `+clear() : Future<void>`

#### `IProgressGateway` — interface (output port)

application · `hexablock_application` · `ports/output` · Traces: FR-12, FR-21, NFR-02

Remote progress, as the contract offers it: PUT /progress/sync for one game id, which answers the merged progress (openapi.yaml, MD-05).

- **Operations:** `+sync(gameId : String, local : List<ProgressRecord>, session : AuthSession) : Future<List<ProgressRecord>>`

#### `ILeaderboardGateway` — interface (output port)

application · `hexablock_application` · `ports/output` · Traces: FR-13, FR-22

Remote leaderboards: GET /leaderboards/{gameId} and /leaderboards/{gameId}/levels/{levelId}, paginated.

- **Operations:** `+fetch(gameId : String, levelId : String, limit : int, offset : int) : Future<List<LeaderboardEntry>>`

#### `IAccountGateway` — interface (output port)

application · `hexablock_application` · `ports/output` · Traces: FR-11, FR-20

Remote accounts: POST /auth/register (email, username, password) and POST /auth/login (email, password).

- **Operations:** `+register(credentials : Credentials) : Future<AuthSession>`, `+signIn(credentials : Credentials) : Future<AuthSession>`

#### `ILevelGateway` — interface (output port)

application · `hexablock_application` · `ports/output` · Traces: FR-14, FR-23

Remote levels: GET /levels?updatedAfter=cursor, which answers the levels and the new cursor syncedAt.

- **Operations:** `+fetchSince(cursor : DateTime) : Future<({List<({LevelHeader header, String document})> levels, DateTime syncedAt})>`

#### `IAudioOutput` — interface (output port)

application · `hexablock_application` · `ports/output` · Traces: FR-09, NFR-02

The audio device: applies the music and effects preferences. The sounds of a game reach it as an ISessionListener.

- **Operations:** `+applyPreferences(preferences : Preferences) : void`

#### `ISessionListener` — interface (output port)

application · `hexablock_application` · `ports/output` · Observer (observer) · Traces: C-06, FR-03, FR-09, MD-16

Output port of the game session (Martin, ch. 22: the use case calls an output boundary that the outer layer implements). GameSession sends it one update per change: the game screen redraws, the audio plays the cue of each effect (assignment §3.3: UI and audio as observers).

- **Operations:** `+onSessionUpdated(update : SessionUpdate) : void`

#### `IVariantPresenter<TMove, TState>` — interface (output port)

application · `hexablock_application` · `ports/output` · Traces: C-20, C-22, MD-02

Output port that one variant implements in layer 3: turns a neutral intent into its move (null when the intent means nothing in this variant) and a state into the neutral view of the game screen. GameSession calls both, so they are one port (ISP: no client uses only one).

- **Operations:** `+toMove(intent : PlayerIntent, state : TState) : TMove`, `+present(state : TState, phase : PhaseKind) : SessionView`

#### `IStateCodec<TState>` — interface (output port)

application · `hexablock_application` · `ports/output` · Traces: FR-16, NFR-05, MD-02

Output port: encodes a whole state, its piece source cursor included, as a saved-game payload and back. Lines and Merge implement it in layer 3.

- **Operations:** `+encode(state : TState) : String`, `+decode(payload : String) : TState`

**Folder `variants`**

#### `VariantModule` — interface

application · `hexablock_application` · `variants` · Traces: C-20, C-22, NFR-01, C-31

The extension contract of a variant, without type parameters (C-20). Each variant registers one; resumeSession answers null when the variant saves no games (as PlayableSession.save does), so no client checks a type. Inside, it builds its factory, assembles its typed engine and wraps it in a GameSession. A fifth variant adds a module; no use case and no screen changes.

- **Operations:** `+gameId() : String`, `+nameKey() : String`, `+rulesKey() : String`, `+hasLevels() : bool`, `+startSession(levelDocument : String, seed : int) : PlayableSession`, `+resumeSession(saved : SavedGame) : PlayableSession`
- **Relations:** association `PlayableSession` (creates)

#### `VariantRegistry` — class

application · `hexablock_application` · `variants` · Single instance (single instance) · Traces: C-20, C-22, NFR-01

The registered modules, keyed by game id. The composition root registers them; nothing switches on the variant. One instance, injected.

- **Invariant:** one module per game id.
- **Attributes:** `-modules: Map<String, VariantModule>`
- **Operations:** `+VariantRegistry()`, `+register(module : VariantModule) : void`, `+moduleFor(gameId : String) : VariantModule`, `+all() : List<VariantModule>`
- **Relations:** aggregation `VariantModule` [*] modules; association `InvalidValueError` (raises)

#### `PlayableSession` — interface

application · `hexablock_application` · `variants` · Adapter (target) · Traces: C-20, C-21, C-22, FR-03, FR-16

A running game seen without its types: takes neutral intents, gives a neutral view, its capabilities, its progress model, its outcome (with the time, when it has a timer) and, when its variant saves games, a SavedGame (null otherwise).

- **Operations:** `+gameId() : String`, `+levelId() : String`, `+view() : SessionView`, `+capabilities() : CapabilitySet`, `+progressModel() : IProgressModel`, `+isOver() : bool`, `+submit(intent : PlayerIntent) : bool`, `+pause() : void`, `+resume() : void`, `+outcome() : GameOutcome`, `+save() : SavedGame`, `+addListener(listener : ISessionListener) : void`
- **Relations:** association `CapabilitySet` (uses); association `IProgressModel` (uses); association `SessionView` (uses); association `PlayerIntent` (uses)

**Folder `session`**

#### `GameSession<TCell, TMove, TState>` — class

application · `hexablock_application` · `session` · Adapter (adapter), Observer (concrete observer), Observer (subject) · Traces: C-20, C-22, C-06, FR-03, FR-16, FIT-3, FIT-6, MD-02, MD-22

The session of one typed game, in the use-case layer (MD-02), written once for every variant. It adapts GameEngine<TCell, TMove, TState> to the untyped PlayableSession: the presenter turns intents into moves and states into views; after each change it sends every listener a SessionUpdate with one effect per event (kind and cells, never the class), plus one for a rejection and one for the end of the game. Two application rules live here: outcome() adds capabilities.elapsedSeconds() to the rules' outcome when the game is timed (FIT-3), and the view hides the board while paused when the variant asks for it (CapabilitySet.hidesBoardWhilePaused(), a rule decided in the domain: FIT-6, MD-22). save() encodes the state with the codec when the variant has one (a variant without a codec saves nothing).

- **Attributes:** `-gameId: String`, `-levelId: String`, `-capabilities: CapabilitySet`, `-progressModel: IProgressModel`, `-engine: GameEngine<TCell, TMove, TState>`, `-presenter: IVariantPresenter<TMove, TState>`, `-codec: IStateCodec<TState>`, `-listeners: List<ISessionListener>`
- **Operations:** `+GameSession(gameId : String, levelId : String, engine : GameEngine<TCell, TMove, TState>, capabilities : CapabilitySet, progressModel : IProgressModel, presenter : IVariantPresenter<TMove, TState>, codec : IStateCodec<TState>)`, `+gameId() : String`, `+levelId() : String`, `+capabilities() : CapabilitySet`, `+progressModel() : IProgressModel`, `+view() : SessionView`, `+isOver() : bool`, `+submit(intent : PlayerIntent) : bool`, `+pause() : void`, `+resume() : void`, `+outcome() : GameOutcome`, `+save() : SavedGame`, `+addListener(listener : ISessionListener) : void`, `+onStateChanged(change : StateChange<TState>) : void`
- **Relations:** realization `PlayableSession`; realization `IStateListener`; association `GameEngine` [1] engine; association `IVariantPresenter` [1] presenter; association `IStateCodec` codec; aggregation `ISessionListener` [*] listeners; association `SessionUpdate` (creates)

#### `PlayerIntent` — request model

application · `hexablock_application` · `session` · Traces: C-20, C-22, FR-03, FR-51, FR-32, FR-41, FR-61, FR-42

What the player did on screen, independent of the variant (a request model, Martin, ch. 22): tap a cell (Sort), drop a tray piece on a cell (Lines, Fit), swipe (Merge), rotate a piece (Fit) or lift a placed piece (Fit). Each variant's presenter turns it into its move, or answers none for a gesture its game does not use, so a new gesture does not break the other variants (MD-17).

- **Invariant:** Each named constructor takes the values of its gesture: tap and lift a cell, drop a piece index and a cell, swipe a direction, rotate a piece index; a piece index or a direction below 0 raises InvalidValueError. The values a gesture does not use are 0 and the origin, and no presenter reads them.
- **Attributes:** `-gesture: Gesture`, `-cell: Coordinate`, `-piece: int`, `-direction: int`
- **Operations:** `static +tap(cell : Coordinate) : PlayerIntent`, `static +drop(piece : int, cell : Coordinate) : PlayerIntent`, `static +swipe(direction : int) : PlayerIntent`, `static +rotate(piece : int) : PlayerIntent`, `static +lift(cell : Coordinate) : PlayerIntent`, `+gesture() : Gesture`, `+cell() : Coordinate`, `+piece() : int`, `+direction() : int`
- **Relations:** association `Gesture` [1] gesture; association `Coordinate` [1] cell

#### `Gesture` — enum

application · `hexablock_application` · `session` · Traces: C-20, C-22, FR-03, FR-51, FR-32, FR-41, FR-61, FR-42

The kinds of player intent: the closed set of gestures the game screen recognizes.

- **Literals:** `tap`, `drop`, `swipe`, `rotate`, `lift`

#### `SessionView` — response model

application · `hexablock_application` · `session` · Traces: C-20, C-22, FR-03, FIT-6

Everything the game screen draws, the same for every variant. boardHidden copies the rule of the variant (CapabilitySet.hidesBoardWhilePaused(), FIT-6) while paused; canUndo, canRedo and elapsedSeconds come from the capabilities. The screen only obeys.

- **Attributes:** `-board: BoardView`, `-tray: List<PieceView>`, `-stats: List<({String labelKey, String value})>`, `-phase: PhaseKind`, `-boardHidden: bool`, `-canUndo: bool`, `-canRedo: bool`, `-elapsedSeconds: int`
- **Operations:** `+SessionView(board : BoardView, tray : List<PieceView>, stats : List<({String labelKey, String value})>, phase : PhaseKind, boardHidden : bool, canUndo : bool, canRedo : bool, elapsedSeconds : int)`, `+board() : BoardView`, `+tray() : List<PieceView>`, `+stats() : List<({String labelKey, String value})>`, `+phase() : PhaseKind`, `+boardHidden() : bool`, `+canUndo() : bool`, `+canRedo() : bool`, `+elapsedSeconds() : int`
- **Relations:** composition `BoardView` [1] board; composition `PieceView` [*] tray

#### `BoardView` — response model

application · `hexablock_application` · `session` · Traces: C-20, ADR-0004

The board to draw: its topology and one view per cell.

- **Attributes:** `-topology: ITopology`, `-cells: List<CellView>`
- **Operations:** `+BoardView(topology : ITopology, cells : List<CellView>)`, `+topology() : ITopology`, `+cells() : List<CellView>`
- **Relations:** composition `CellView` [*] cells; association `ITopology` [1] topology

#### `CellView` — response model

application · `hexablock_application` · `session` · Traces: C-20, C-31, FR-18

One cell to draw: its fills bottom to top, as palette keys (a TileColor name, a tile value, a piece id), an optional label (a tile value) and marks: open keys for what a variant shows on a cell besides its content, such as an obstacle of a fifth variant. The renderer maps keys to colors and symbols.

- **Attributes:** `-at: Coordinate`, `-fills: List<String>`, `-label: String`, `-marks: List<String>`
- **Operations:** `+CellView(at : Coordinate, fills : List<String>, label : String, marks : List<String>)`, `+at() : Coordinate`, `+fills() : List<String>`, `+label() : String`, `+marks() : List<String>`

#### `PieceView` — response model

application · `hexablock_application` · `session` · Traces: C-20

A tray piece to draw; index is what the drop and rotate intents send back (PlayerIntent.drop, PlayerIntent.rotate).

- **Attributes:** `-index: int`, `-cells: Set<Coordinate>`, `-fill: String`
- **Operations:** `+PieceView(index : int, cells : Set<Coordinate>, fill : String)`, `+index() : int`, `+cells() : Set<Coordinate>`, `+fill() : String`

#### `SessionUpdate` — response model

application · `hexablock_application` · `session` · Traces: FR-09, C-19c, C-20

What a session sends after each change: the new view, one effect per event (kind and cells, for sound and animation), the phase, and the translation key of a rejected move.

- **Attributes:** `-view: SessionView`, `-effects: List<({String kind, List<Coordinate> cells})>`, `-phase: PhaseKind`, `-rejection: String`
- **Operations:** `+SessionUpdate(view : SessionView, effects : List<({String kind, List<Coordinate> cells})>, phase : PhaseKind, rejection : String)`, `+view() : SessionView`, `+effects() : List<({String kind, List<Coordinate> cells})>`, `+phase() : PhaseKind`, `+rejection() : String`
- **Relations:** association `SessionView` [1] view

#### `GameSummary` — response model

application · `hexablock_application` · `session` · Traces: FR-01, FR-08, FR-19, FR-17

One card of the game selector: the game, its name and the key of its rules (How to play, FR-17), whether it has levels, its best result and whether a saved game exists.

- **Attributes:** `-gameId: String`, `-nameKey: String`, `-rulesKey: String`, `-hasLevels: bool`, `-best: ProgressRecord`, `-hasSavedGame: bool`
- **Operations:** `+GameSummary(gameId : String, nameKey : String, rulesKey : String, hasLevels : bool, best : ProgressRecord, hasSavedGame : bool)`, `+gameId() : String`, `+nameKey() : String`, `+rulesKey() : String`, `+hasLevels() : bool`, `+best() : ProgressRecord`, `+hasSavedGame() : bool`

#### `FinishedGame` — response model

application · `hexablock_application` · `session` · Traces: FR-06, FR-07, FR-08

How a game ended, for the victory or defeat screen: the result, whether it is a new best, and the next level when there is one (FR-06).

- **Attributes:** `-end: GameEnd`, `-result: GameResult`, `-isNewBest: bool`, `-nextLevelId: String`
- **Operations:** `+FinishedGame(end : GameEnd, result : GameResult, isNewBest : bool, nextLevelId : String)`, `+end() : GameEnd`, `+result() : GameResult`, `+isNewBest() : bool`, `+nextLevelId() : String`

#### `LeaderboardEntry` — response model

application · `hexablock_application` · `session` · Traces: FR-13, RANK-1, RANK-2, RANK-3

One row of a leaderboard, with the fields of the contract: score (endless games), or stars, levels completed, moves and seconds (level games, global or per level).

- **Invariant:** rank >= 1.
- **Attributes:** `-rank: int`, `-userId: String`, `-username: String`, `-score: int`, `-stars: int`, `-levelsCompleted: int`, `-moves: int`, `-seconds: int`, `-achievedAt: DateTime`, `-isMine: bool`
- **Operations:** `+LeaderboardEntry(rank : int, userId : String, username : String, score : int, stars : int, levelsCompleted : int, moves : int, seconds : int, achievedAt : DateTime, isMine : bool)`, `+rank() : int`, `+userId() : String`, `+username() : String`, `+score() : int`, `+stars() : int`, `+levelsCompleted() : int`, `+moves() : int`, `+seconds() : int`, `+achievedAt() : DateTime`, `+isMine() : bool`
- **Relations:** association `InvalidValueError` (raises)

#### `Credentials` — request model

application · `hexablock_application` · `session` · Traces: FR-11, NFR-06

What the player types to register (email, username, password) or to sign in (email, password). The password is never logged or stored.

- **Invariant:** email has one @ and a dot after it; 12 <= password length <= 128, with no composition rules (NFR-06b); username matches ^[A-Za-z0-9_]{3,30}$ when present (openapi.yaml).
- **Attributes:** `-email: String`, `-password: String`, `-username: String`
- **Operations:** `static +forSignIn(email : String, password : String) : Credentials`, `static +forRegistration(email : String, username : String, password : String) : Credentials`, `+email() : String`, `+password() : String`, `+username() : String`
- **Relations:** association `InvalidValueError` (raises)

#### `AuthSession` — class

application · `hexablock_application` · `session` · Traces: FR-11, FR-20, NFR-06

A signed-in session: the user, the bearer token the API issued and when it expires.

- **Invariant:** accessToken non-empty.
- **Attributes:** `-userId: String`, `-username: String`, `-accessToken: String`, `-expiresAt: DateTime`
- **Operations:** `+AuthSession(userId : String, username : String, accessToken : String, expiresAt : DateTime)`, `+userId() : String`, `+username() : String`, `+accessToken() : String`, `+expiresAt() : DateTime`, `+isValidAt(now : DateTime) : bool`
- **Relations:** association `InvalidValueError` (raises)

#### `Language` — enum

application · `hexablock_application` · `session` · Traces: FR-10

The languages of the app.

- **Literals:** `es`, `en`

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
- **Relations:** association `LevelDto` (creates); association `LevelHeader` (creates)

#### `IAssetReader` — interface

adapters · `hexablock_adapters` · `levels` · Traces: FR-04, NFR-02

Reads a bundled text asset. Declared in layer 3; the Flutter app implements it, so this package does not import Flutter.

- **Operations:** `+readText(path : String) : Future<String>`

#### `LocalLevelRepository` — class

adapters · `hexablock_adapters` · `levels` · Adapter (adapter) · Traces: FR-04, FR-14, FR-15, NFR-02, ADR-0007

Bundled level assets and downloaded definitions in the drift database (ADR-0007), with the sync cursor. It returns both catalogs and decides nothing (MD-12).

- **Attributes:** `-assets: IAssetReader`, `-database: AppDatabase`, `-mapper: LevelMapper`
- **Operations:** `+LocalLevelRepository(assets : IAssetReader, database : AppDatabase, mapper : LevelMapper)`, `+bundled(gameId : String) : Future<LevelCatalog>`, `+downloaded(gameId : String) : Future<LevelCatalog>`, `+documentOf(header : LevelHeader) : Future<String>`, `+store(levels : List<({LevelHeader header, String document})>) : Future<void>`, `+syncCursor() : Future<DateTime>`, `+keepSyncCursor(at : DateTime) : Future<void>`
- **Relations:** realization `ILevelRepository`; association `IAssetReader` [1] assets; association `LevelMapper` [1] mapper

**Folder `persistence`**

#### `SqliteProgressRepository` — class

adapters · `hexablock_adapters` · `persistence` · Adapter (adapter) · Traces: FR-08, NFR-02, ADR-0007

Progress in the drift database (SQLite, ADR-0007).

- **Attributes:** `-database: AppDatabase`, `-mapper: ProgressMapper`
- **Operations:** `+SqliteProgressRepository(database : AppDatabase, mapper : ProgressMapper)`, `+bestOf(gameId : String, levelId : String) : Future<ProgressRecord>`, `+allOf(gameId : String) : Future<List<ProgressRecord>>`, `+gamesWithProgress() : Future<List<String>>`, `+save(record : ProgressRecord) : Future<void>`, `+replaceAll(gameId : String, records : List<ProgressRecord>) : Future<void>`
- **Relations:** realization `IProgressRepository`; association `ProgressMapper` [1] mapper

#### `SqliteSavedGameRepository` — class

adapters · `hexablock_adapters` · `persistence` · Adapter (adapter) · Traces: FR-16, FR-19, NFR-02, ADR-0007

Saved games and the last game played in the drift database.

- **Attributes:** `-database: AppDatabase`
- **Operations:** `+SqliteSavedGameRepository(database : AppDatabase)`, `+save(game : SavedGame) : Future<void>`, `+load(gameId : String) : Future<SavedGame>`, `+discard(gameId : String) : Future<void>`, `+rememberLastPlayed(gameId : String, levelId : String) : Future<void>`, `+lastPlayed() : Future<({String gameId, String levelId})>`
- **Relations:** realization `ISavedGameRepository`

#### `ProgressMapper` — mapper

adapters · `hexablock_adapters` · `persistence` · Traces: FR-08, FR-12, FR-21

ProgressRecord ⇄ ProgressDto (rows) and ⇄ the SyncProgressRequest and GameProgress bodies of the contract (highScore and highScoreAt for endless games, levels for level games).

- **Operations:** `+ProgressMapper()`, `+toDto(record : ProgressRecord) : ProgressDto`, `+toRecord(dto : ProgressDto) : ProgressRecord`, `+toSyncBody(gameId : String, records : List<ProgressRecord>) : Map<String, Object>`, `+fromGameProgress(json : Map<String, Object>) : List<ProgressRecord>`
- **Relations:** association `ProgressDto` (creates)

#### `ProgressDto` — dto

adapters · `hexablock_adapters` · `persistence` · Traces: FR-21

A progress row with primitives.

- **Attributes:** `-gameId: String`, `-levelId: String`, `-score: int`, `-stars: int`, `-moves: int`, `-seconds: int`, `-achievedAt: String`, `-synced: bool`
- **Operations:** `+ProgressDto(gameId : String, levelId : String, score : int, stars : int, moves : int, seconds : int, achievedAt : String, synced : bool)`, `+gameId() : String`, `+levelId() : String`, `+score() : int`, `+stars() : int`, `+moves() : int`, `+seconds() : int`, `+achievedAt() : String`, `+synced() : bool`

**Folder `remote`**

#### `HttpProgressGateway` — class

adapters · `hexablock_adapters` · `remote` · Adapter (adapter) · Traces: FR-11, FR-12, FR-13, FR-14, NFR-02, MD-05

PUT /progress/sync with the bearer token; maps the body and the answer with ProgressMapper.

- **Attributes:** `-client: Client`, `-baseUrl: Uri`, `-mapper: ProgressMapper`
- **Operations:** `+HttpProgressGateway(client : Client, baseUrl : Uri, mapper : ProgressMapper)`, `+sync(gameId : String, local : List<ProgressRecord>, session : AuthSession) : Future<List<ProgressRecord>>`
- **Relations:** realization `IProgressGateway`; association `ProgressMapper` [1] mapper

#### `HttpLeaderboardGateway` — class

adapters · `hexablock_adapters` · `remote` · Adapter (adapter) · Traces: FR-11, FR-12, FR-13, FR-14, NFR-02, MD-05

GET /leaderboards/{gameId}[/levels/{levelId}]?limit&offset; maps each entry of the contract to a LeaderboardEntry.

- **Attributes:** `-client: Client`, `-baseUrl: Uri`
- **Operations:** `+HttpLeaderboardGateway(client : Client, baseUrl : Uri)`, `+fetch(gameId : String, levelId : String, limit : int, offset : int) : Future<List<LeaderboardEntry>>`
- **Relations:** realization `ILeaderboardGateway`

#### `HttpAccountGateway` — class

adapters · `hexablock_adapters` · `remote` · Adapter (adapter) · Traces: FR-11, FR-12, FR-13, FR-14, NFR-02, MD-05

POST /auth/register and /auth/login; maps AuthData (user, accessToken, expiresIn) to AuthSession.

- **Attributes:** `-client: Client`, `-baseUrl: Uri`
- **Operations:** `+HttpAccountGateway(client : Client, baseUrl : Uri)`, `+register(credentials : Credentials) : Future<AuthSession>`, `+signIn(credentials : Credentials) : Future<AuthSession>`
- **Relations:** realization `IAccountGateway`

#### `HttpLevelGateway` — class

adapters · `hexablock_adapters` · `remote` · Adapter (adapter) · Traces: FR-11, FR-12, FR-13, FR-14, NFR-02, MD-05

GET /levels?updatedAfter=cursor; maps each level with LevelMapper and returns data.syncedAt as the new cursor.

- **Attributes:** `-client: Client`, `-baseUrl: Uri`, `-mapper: LevelMapper`
- **Operations:** `+HttpLevelGateway(client : Client, baseUrl : Uri, mapper : LevelMapper)`, `+fetchSince(cursor : DateTime) : Future<({List<({LevelHeader header, String document})> levels, DateTime syncedAt})>`
- **Relations:** realization `ILevelGateway`; association `LevelMapper` [1] mapper

**Folder `system`**

#### `SystemClock` — class

adapters · `hexablock_adapters` · `system` · Traces: NFR-05, FIT-5

The device clock, in UTC.

- **Operations:** `+SystemClock()`, `+now() : DateTime`
- **Relations:** realization `Clock`

**Folder `random`**

#### `Mulberry32` — class

adapters · `hexablock_adapters` · `random` · Prototype (concrete prototype), Single instance (single instance) · Traces: NFR-05, C-14, SORT-6, SORT-8, ADR-0011, MD-09, MD-10

Mulberry32 generator by Tommy Ettinger (2017, public domain, CC0), https://gist.github.com/tommyettinger/46a874533244883189143505d203312c: the implementation of IRandomSource, a technical detail kept out of the domain (ADR-0011, assignment §3.2). 32-bit state, increment 0x6D2B79F5, every operation masked to 32 bits because Dart integers are 64-bit. nextBelow rejects the biased tail. A test checks the shared test vector of docs/domain-model.md §9 (MD-10). The composition root creates one prototype; seeded and atState return new sources.

- **Invariant:** 0 <= state <= 2^32 - 1.
- **Attributes:** `-state: int`
- **Operations:** `+Mulberry32(state : int)`, `+state() : int`, `+next() : ({int value, IRandomSource next})`, `+nextBelow(bound : int) : ({int value, IRandomSource next})`, `+seeded(seed : int) : IRandomSource`, `+atState(state : int) : IRandomSource`
- **Relations:** realization `IRandomSource`; association `InvalidValueError` (raises)

**Folder `presentation`**

#### `HomeViewModel` — viewmodel

adapters · `hexablock_adapters` · `presentation` · Traces: FR-01, FR-15, FR-19

The home screen: the game cards, Continue, and a sync when the app opens or the connection returns (FR-15).

- **Attributes:** `-listGames: ListGamesUseCase`, `-continueGame: ContinueGameUseCase`, `-sync: SyncWithServerUseCase`, `-games: List<GameSummary>`, `-canContinue: bool`
- **Operations:** `+HomeViewModel(listGames : ListGamesUseCase, continueGame : ContinueGameUseCase, sync : SyncWithServerUseCase)`, `+games() : List<GameSummary>`, `+canContinue() : bool`, `+load() : Future<void>`, `+continueLast() : Future<void>`
- **Relations:** association `ListGamesUseCase` [1] listGames; association `ContinueGameUseCase` [1] continueGame; association `SyncWithServerUseCase` [1] sync

#### `LevelSelectViewModel` — viewmodel

adapters · `hexablock_adapters` · `presentation` · Traces: FR-02

Levels of a level-based game with progress and locks.

- **Attributes:** `-listLevels: ListLevelsUseCase`, `-levels: List<({LevelHeader header, bool unlocked, ProgressRecord best})>`
- **Operations:** `+LevelSelectViewModel(listLevels : ListLevelsUseCase)`, `+levels() : List<({LevelHeader header, bool unlocked, ProgressRecord best})>`, `+load(gameId : String) : Future<void>`
- **Relations:** association `ListLevelsUseCase` [1] listLevels

#### `GameViewModel` — viewmodel

adapters · `hexablock_adapters` · `presentation` · Observer (concrete observer) · Traces: FR-03, FR-06, FR-07, C-21, C-22, FR-09

The game screen and its victory and defeat panels for any variant: the view the session sends (as an ISessionListener), which buttons to show (canUndo, canRedo and the timer come in the view), and the FinishedGame with retry, next level and leave. It forwards every gesture to a use case and decides no rule (the board hidden while paused comes in the view, MD-22).

- **Attributes:** `-startGame: StartGameUseCase`, `-applyMove: ApplyMoveUseCase`, `-undoMove: UndoMoveUseCase`, `-pauseGame: PauseGameUseCase`, `-playAgain: PlayAgainUseCase`, `-leaveGame: LeaveGameUseCase`, `-view: SessionView`, `-finished: FinishedGame`
- **Operations:** `+GameViewModel(startGame : StartGameUseCase, applyMove : ApplyMoveUseCase, undoMove : UndoMoveUseCase, pauseGame : PauseGameUseCase, playAgain : PlayAgainUseCase, leaveGame : LeaveGameUseCase)`, `+view() : SessionView`, `+finished() : FinishedGame`, `+start(gameId : String, levelId : String) : Future<void>`, `+onIntent(intent : PlayerIntent) : Future<void>`, `+onUndo() : void`, `+onRedo() : void`, `+onPause() : void`, `+onResume() : void`, `+onRetry() : Future<void>`, `+onNextLevel() : Future<void>`, `+onLeave() : Future<void>`, `+onSessionUpdated(update : SessionUpdate) : void`
- **Relations:** realization `ISessionListener`; association `StartGameUseCase` [1] startGame; association `ApplyMoveUseCase` [1] applyMove; association `UndoMoveUseCase` [1] undoMove; association `PauseGameUseCase` [1] pauseGame; association `PlayAgainUseCase` [1] playAgain; association `LeaveGameUseCase` [1] leaveGame

#### `LeaderboardViewModel` — viewmodel

adapters · `hexablock_adapters` · `presentation` · Traces: FR-13

A leaderboard table, the player's row highlighted.

- **Attributes:** `-getLeaderboard: GetLeaderboardUseCase`, `-entries: List<LeaderboardEntry>`
- **Operations:** `+LeaderboardViewModel(getLeaderboard : GetLeaderboardUseCase)`, `+entries() : List<LeaderboardEntry>`, `+load(gameId : String, levelId : String, page : int) : Future<void>`
- **Relations:** association `GetLeaderboardUseCase` [1] getLeaderboard

#### `SettingsViewModel` — viewmodel

adapters · `hexablock_adapters` · `presentation` · Traces: FR-09, FR-10, FR-18

Sound, music, language, theme and tile-symbol settings.

- **Attributes:** `-preferences: ChangePreferencesUseCase`, `-current: Preferences`
- **Operations:** `+SettingsViewModel(preferences : ChangePreferencesUseCase)`, `+current() : Preferences`, `+load() : Future<void>`, `+changeMusic(on : bool) : Future<void>`, `+changeEffects(on : bool) : Future<void>`, `+changeLanguage(language : Language) : Future<void>`, `+changeTheme(dark : bool) : Future<void>`, `+changeTileSymbols(on : bool) : Future<void>`
- **Relations:** association `ChangePreferencesUseCase` [1] preferences; association `Language` (offers)

#### `AccountViewModel` — viewmodel

adapters · `hexablock_adapters` · `presentation` · Traces: FR-11, FR-12

Register, sign in and sign out; a refused field shows the message of InvalidValueError.

- **Attributes:** `-register: RegisterUseCase`, `-signIn: SignInUseCase`, `-session: AuthSession`
- **Operations:** `+AccountViewModel(register : RegisterUseCase, signIn : SignInUseCase)`, `+session() : AuthSession`, `+load() : Future<void>`, `+submitRegister(email : String, username : String, password : String) : Future<void>`, `+submitSignIn(email : String, password : String) : Future<void>`, `+submitSignOut() : Future<void>`
- **Relations:** association `RegisterUseCase` [1] register; association `SignInUseCase` [1] signIn; association `Credentials` (creates)

### Hexa Lines (adapters)

**Folder `variants/hexa_lines`**

#### `HexaLinesModule` — class

adapters · `hexablock_adapters` · `variants/hexa_lines` · Traces: C-20, C-22, NFR-01

The Hexa Lines module: builds HexaLinesFactory with the seed, the catalog and the configured radius, assembles the engine and wraps it in a GameSession with its presenter and codec. Resumes saved games (FR-16).

- **Attributes:** `-gameId: String`, `-nameKey: String`, `-rulesKey: String`, `-hasLevels: bool`, `-catalog: List<LinesPiece>`, `-random: IRandomSource`, `-topology: ITopology`, `-radius: int`, `-presenter: IVariantPresenter<LinesMove, LinesState>`, `-codec: IStateCodec<LinesState>`
- **Operations:** `+HexaLinesModule(catalog : List<LinesPiece>, random : IRandomSource, topology : ITopology, radius : int, presenter : IVariantPresenter<LinesMove, LinesState>, codec : IStateCodec<LinesState>)`, `+gameId() : String`, `+nameKey() : String`, `+rulesKey() : String`, `+hasLevels() : bool`, `+startSession(levelDocument : String, seed : int) : PlayableSession`, `+resumeSession(saved : SavedGame) : PlayableSession`
- **Relations:** realization `VariantModule`; association `GameSession` (creates); association `GameAssembler` (uses); association `HexaLinesFactory` (creates); association `IVariantPresenter` [1] presenter; association `IStateCodec` [1] codec

#### `LinesPresenter` — class

adapters · `hexablock_adapters` · `variants/hexa_lines` · Adapter (adapter) · Traces: C-20, FR-32, FR-34

Hexa Lines: a drop gesture becomes a LinesMove (slot from the piece index); any other gesture means nothing; presents the board colors, the three tray pieces, score and streak.

- **Operations:** `+LinesPresenter()`, `+toMove(intent : PlayerIntent, state : LinesState) : LinesMove`, `+present(state : LinesState, phase : PhaseKind) : SessionView`
- **Relations:** realization `IVariantPresenter<LinesMove, LinesState>`; association `SessionView` (creates)

#### `LinesCatalogMapper` — mapper

adapters · `hexablock_adapters` · `variants/hexa_lines` · Traces: FR-31, LINES-5, C-31

Reads the Hexa Lines piece catalog from its configuration asset (LINES-5).

- **Attributes:** `-assets: IAssetReader`, `-topology: ITopology`
- **Operations:** `+LinesCatalogMapper(assets : IAssetReader, topology : ITopology)`, `+load() : Future<List<LinesPiece>>`
- **Relations:** association `IAssetReader` [1] assets; association `LinesPiece` (creates)

#### `LinesStateMapper` — mapper

adapters · `hexablock_adapters` · `variants/hexa_lines` · Traces: FR-16, NFR-05

LinesState ⇄ saved-game payload (JSON with primitives, source cursor included). decode rebuilds the board in the injected topology and the piece source from the catalog recipe and random.atState(cursor).

- **Attributes:** `-topology: ITopology`, `-random: IRandomSource`, `-catalog: List<LinesPiece>`
- **Operations:** `+LinesStateMapper(topology : ITopology, random : IRandomSource, catalog : List<LinesPiece>)`, `+encode(state : LinesState) : String`, `+decode(payload : String) : LinesState`
- **Relations:** realization `IStateCodec<LinesState>`; association `ITopology` [1] topology; association `IRandomSource` [1] random

### Hexa Fit (adapters)

**Folder `variants/hexa_fit`**

#### `HexaFitModule` — class

adapters · `hexablock_adapters` · `variants/hexa_fit` · Traces: C-20, C-22, NFR-01

The Hexa Fit module: maps the level document to a FitLevel, builds HexaFitFactory, assembles the engine and wraps it in a GameSession. It ignores the seed (Fit has no randomness); resumeSession answers null (Fit saves no games).

- **Attributes:** `-gameId: String`, `-nameKey: String`, `-rulesKey: String`, `-hasLevels: bool`, `-levelMapper: FitLevelMapper`, `-clock: Clock`, `-presenter: IVariantPresenter<FitMove, FitState>`
- **Operations:** `+HexaFitModule(levelMapper : FitLevelMapper, clock : Clock, presenter : IVariantPresenter<FitMove, FitState>)`, `+gameId() : String`, `+nameKey() : String`, `+rulesKey() : String`, `+hasLevels() : bool`, `+startSession(levelDocument : String, seed : int) : PlayableSession`, `+resumeSession(saved : SavedGame) : PlayableSession`
- **Relations:** realization `VariantModule`; association `GameSession` (creates); association `GameAssembler` (uses); association `HexaFitFactory` (creates); association `FitLevelMapper` [1] levelMapper; association `IVariantPresenter` [1] presenter

#### `FitPresenter` — class

adapters · `hexablock_adapters` · `variants/hexa_fit` · Adapter (adapter) · Traces: C-20, FR-41, FR-42, FR-44

Hexa Fit: drop becomes PlaceFitPiece; lift becomes RemoveFitPiece of the piece at that cell; rotate becomes RotateFitPiece by one step; presents covered cells by piece, the free pieces in their orientation and the moves.

- **Operations:** `+FitPresenter()`, `+toMove(intent : PlayerIntent, state : FitState) : FitMove`, `+present(state : FitState, phase : PhaseKind) : SessionView`
- **Relations:** realization `IVariantPresenter<FitMove, FitState>`; association `SessionView` (creates)

#### `FitLevelMapper` — mapper

adapters · `hexablock_adapters` · `variants/hexa_fit` · Traces: FR-04, FR-14, ADR-0006

Level document → FitLevel through a new FitLevelBuilder per level, so every check of the format runs, the registered-topology check included.

- **Attributes:** `-topologies: TopologyRegistry`, `-levels: LevelMapper`
- **Operations:** `+FitLevelMapper(topologies : TopologyRegistry, levels : LevelMapper)`, `+toLevel(document : String) : FitLevel`
- **Relations:** association `TopologyRegistry` [1] topologies; association `LevelMapper` [1] levels; association `FitLevelBuilder` (creates)

### Hexa Sort (adapters)

**Folder `variants/hexa_sort`**

#### `HexaSortModule` — class

adapters · `hexablock_adapters` · `variants/hexa_sort` · Traces: C-20, C-22, NFR-01

The Hexa Sort module: maps the level document to a SortLevel, builds HexaSortFactory (which takes the level's seed, SORT-6, not the session's), assembles the engine and wraps it in a GameSession; resumeSession answers null.

- **Attributes:** `-gameId: String`, `-nameKey: String`, `-rulesKey: String`, `-hasLevels: bool`, `-levelMapper: SortLevelMapper`, `-random: IRandomSource`, `-presenter: IVariantPresenter<SortMove, SortState>`
- **Operations:** `+HexaSortModule(levelMapper : SortLevelMapper, random : IRandomSource, presenter : IVariantPresenter<SortMove, SortState>)`, `+gameId() : String`, `+nameKey() : String`, `+rulesKey() : String`, `+hasLevels() : bool`, `+startSession(levelDocument : String, seed : int) : PlayableSession`, `+resumeSession(saved : SavedGame) : PlayableSession`
- **Relations:** realization `VariantModule`; association `GameSession` (creates); association `GameAssembler` (uses); association `HexaSortFactory` (creates); association `SortLevelMapper` [1] levelMapper; association `IVariantPresenter` [1] presenter

#### `SortPresenter` — class

adapters · `hexablock_adapters` · `variants/hexa_sort` · Adapter (adapter) · Traces: C-20, FR-51, FR-54

Hexa Sort: a tap becomes a SortMove; any other gesture means nothing; presents the stacks as fills bottom to top, the offered stack, goals and moves.

- **Operations:** `+SortPresenter()`, `+toMove(intent : PlayerIntent, state : SortState) : SortMove`, `+present(state : SortState, phase : PhaseKind) : SessionView`
- **Relations:** realization `IVariantPresenter<SortMove, SortState>`; association `SessionView` (creates)

#### `SortLevelMapper` — mapper

adapters · `hexablock_adapters` · `variants/hexa_sort` · Traces: FR-04, FR-14, ADR-0006

Level document → SortLevel through a new SortLevelBuilder per level, so every check of the format runs, the registered-topology check included.

- **Attributes:** `-topologies: TopologyRegistry`, `-levels: LevelMapper`
- **Operations:** `+SortLevelMapper(topologies : TopologyRegistry, levels : LevelMapper)`, `+toLevel(document : String) : SortLevel`
- **Relations:** association `TopologyRegistry` [1] topologies; association `LevelMapper` [1] levels; association `SortLevelBuilder` (creates)

### Hexa Merge (adapters)

**Folder `variants/hexa_merge`**

#### `HexaMergeModule` — class

adapters · `hexablock_adapters` · `variants/hexa_merge` · Traces: C-20, C-22, NFR-01

The Hexa Merge module: builds HexaMergeFactory with the seed, the configured radius, target 2048 and spawn odds, assembles the engine and wraps it in a GameSession with its presenter and codec. Resumes saved games (FR-16).

- **Attributes:** `-gameId: String`, `-nameKey: String`, `-rulesKey: String`, `-hasLevels: bool`, `-random: IRandomSource`, `-topology: ITopology`, `-radius: int`, `-presenter: IVariantPresenter<MergeMove, MergeState>`, `-codec: IStateCodec<MergeState>`
- **Operations:** `+HexaMergeModule(random : IRandomSource, topology : ITopology, radius : int, presenter : IVariantPresenter<MergeMove, MergeState>, codec : IStateCodec<MergeState>)`, `+gameId() : String`, `+nameKey() : String`, `+rulesKey() : String`, `+hasLevels() : bool`, `+startSession(levelDocument : String, seed : int) : PlayableSession`, `+resumeSession(saved : SavedGame) : PlayableSession`
- **Relations:** realization `VariantModule`; association `GameSession` (creates); association `GameAssembler` (uses); association `HexaMergeFactory` (creates); association `IVariantPresenter` [1] presenter; association `IStateCodec` [1] codec

#### `MergePresenter` — class

adapters · `hexablock_adapters` · `variants/hexa_merge` · Adapter (adapter) · Traces: C-20, FR-61, FR-64, FR-65

Hexa Merge: a swipe becomes a MergeMove; any other gesture means nothing; presents tile values as labels and fills, the score and the target notice.

- **Operations:** `+MergePresenter()`, `+toMove(intent : PlayerIntent, state : MergeState) : MergeMove`, `+present(state : MergeState, phase : PhaseKind) : SessionView`
- **Relations:** realization `IVariantPresenter<MergeMove, MergeState>`; association `SessionView` (creates)

#### `MergeStateMapper` — mapper

adapters · `hexablock_adapters` · `variants/hexa_merge` · Traces: FR-16, NFR-05

MergeState ⇄ saved-game payload (source cursor included). decode rebuilds the board in the injected topology and the tile source from the spawn recipe and random.atState(cursor).

- **Attributes:** `-topology: ITopology`, `-random: IRandomSource`, `-fourPerHundred: int`
- **Operations:** `+MergeStateMapper(topology : ITopology, random : IRandomSource, fourPerHundred : int)`, `+encode(state : MergeState) : String`, `+decode(payload : String) : MergeState`
- **Relations:** realization `IStateCodec<MergeState>`; association `ITopology` [1] topology; association `IRandomSource` [1] random

### Frameworks and drivers (`app`)

**Folder `game`**

#### `GameScreen` — class

frameworks · `app` · `game` · Strategy (context) · Traces: C-20, C-22, FR-03, NFR-01

The one game screen for every variant. Draws the SessionView with the board renderer, animates the cells of each effect, turns gestures into PlayerIntents (the renderer maps positions to cells and swipes to directions), shows undo, redo, the timer and the victory or defeat panel from the view model. Never names a variant. Strategy context of IBoardRenderer.

- **Attributes:** `-viewModel: GameViewModel`, `-renderer: IBoardRenderer`
- **Operations:** `+GameScreen(viewModel : GameViewModel, renderer : IBoardRenderer)`, `+build(context : BuildContext) : Widget`
- **Relations:** association `GameViewModel` [1] viewModel; association `IBoardRenderer` [1] renderer

**Folder `rendering`**

#### `IBoardRenderer` — interface

frameworks · `app` · `rendering` · Strategy (strategy) · Traces: ADR-0004, NFR-02, C-31

Draws a board view and the tray pieces (paintPiece: a piece is cells of the same topology, so the screen does no geometry), and maps screen positions and gestures back to cells and directions. One per topology (C-31: square cells are a new renderer). Every variant's look comes from the neutral CellView (fills bottom to top and a label), so drawing varies by topology, not by variant.

- **Operations:** `+paint(canvas : Canvas, board : BoardView, palette : Map<String, Color>, symbols : bool) : void`, `+paintPiece(canvas : Canvas, piece : PieceView, at : Offset, palette : Map<String, Color>) : void`, `+cellAt(position : Offset, board : BoardView) : Coordinate`, `+directionOf(gesture : Offset) : int`

#### `HexBoardRenderer` — class

frameworks · `app` · `rendering` · Strategy (concrete strategy) · Traces: ADR-0004, C-14

Renders a hexagonal board: axial ⇄ pixel conversion for pointy hexagons (adapted from Red Blob Games, "Hexagonal Grids", https://www.redblobgames.com/grids/hexagons/), each cell's fills as layers and its label, and a symbol per palette key when the preference asks for it (FR-18).

- **Attributes:** `-cellSize: double`, `-origin: Offset`
- **Operations:** `+HexBoardRenderer(cellSize : double, origin : Offset)`, `+paint(canvas : Canvas, board : BoardView, palette : Map<String, Color>, symbols : bool) : void`, `+paintPiece(canvas : Canvas, piece : PieceView, at : Offset, palette : Map<String, Color>) : void`, `+cellAt(position : Offset, board : BoardView) : Coordinate`, `+directionOf(gesture : Offset) : int`
- **Relations:** realization `IBoardRenderer`

**Folder `platform`**

#### `AudioManager` — class

frameworks · `app` · `platform` · Facade (facade), Single instance (single instance), Observer (concrete observer) · Traces: FR-09, C-06, NFR-02, MD-16

Facade over the audio player. As an ISessionListener it plays the cue of each effect kind of a session update (event kind → asset, given by the composition root with the entries of every variant; unknown kinds play nothing), respecting the preferences it was given. One instance, injected.

- **Attributes:** `-cues: Map<String, String>`, `-effects: AudioPlayer`, `-music: AudioPlayer`, `-preferences: Preferences`
- **Operations:** `+AudioManager(cues : Map<String, String>, effects : AudioPlayer, music : AudioPlayer)`, `+onSessionUpdated(update : SessionUpdate) : void`, `+applyPreferences(preferences : Preferences) : void`
- **Relations:** realization `IAudioOutput`; realization `ISessionListener`

#### `FlutterAssetReader` — class

frameworks · `app` · `platform` · Adapter (adapter) · Traces: FR-04

Reads bundled assets with rootBundle.

- **Operations:** `+FlutterAssetReader()`, `+readText(path : String) : Future<String>`
- **Relations:** realization `IAssetReader`

#### `SharedPreferencesRepository` — class

frameworks · `app` · `platform` · Adapter (adapter) · Traces: FR-09, FR-10, FR-18, ADR-0007, MD-14

Preferences in shared_preferences (ADR-0007). In app/, not in hexablock_adapters, because shared_preferences is a Flutter plugin and the adapters package stays pure Dart (MD-14).

- **Attributes:** `-store: SharedPreferencesAsync`
- **Operations:** `+SharedPreferencesRepository(store : SharedPreferencesAsync)`, `+load() : Future<Preferences>`, `+save(preferences : Preferences) : Future<void>`
- **Relations:** realization `IPreferencesRepository`

#### `SecureSessionStore` — class

frameworks · `app` · `platform` · Adapter (adapter) · Traces: FR-11, NFR-06, ADR-0007, MD-14

The signed-in session in flutter_secure_storage (ADR-0007). In app/ for the same reason as SharedPreferencesRepository (MD-14).

- **Attributes:** `-storage: FlutterSecureStorage`
- **Operations:** `+SecureSessionStore(storage : FlutterSecureStorage)`, `+current() : Future<AuthSession>`, `+keep(session : AuthSession) : Future<void>`, `+clear() : Future<void>`
- **Relations:** realization `ISessionStore`

**Folder `composition`**

#### `CompositionRoot` — class

frameworks · `app` · `composition` · Single instance (creator) · Traces: C-20, C-22, NFR-01, NFR-02

Creates every single instance (topology registry with HexTopology, the Mulberry32 prototype, clock, variant registry, audio with the sound entries of every variant, repositories, gateways, services), picks the board renderer of the registered topology, registers the four variant modules with their configuration (radius, target, odds, catalog) and wires the view models. The only place that names the variants, the topologies and the generator.

- **Attributes:** `-registry: VariantRegistry`
- **Operations:** `+CompositionRoot()`, `+build() : Future<void>`
- **Relations:** association `VariantRegistry` [1] registry; association `HexTopology` (creates); association `TopologyRegistry` (creates); association `Mulberry32` (creates); association `SystemClock` (creates); association `AudioManager` (creates); association `HexBoardRenderer` (creates); association `GameSessionService` (creates); association `HexaLinesModule` (creates); association `HexaFitModule` (creates); association `HexaSortModule` (creates); association `HexaMergeModule` (creates)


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
| paso de rotación | rotation step | an `int`, `ITopology.fullTurn` per turn | FR-42, FIT-4 |
| forma | shape | `Shape` | FR-31, FIT-2 |
| color | color | `TileColor` | FR-31, FR-50 |
| motor | engine | `GameEngine` | C-19, C-19c |
| reglas | rules | `IGameRules` | C-19, C-06 |
| jugada | move | `TMove`, `LinesMove`, `FitMove`, `SortMove`, `MergeMove` | C-19, FR-03 |
| estado de la partida | game state | `TState` | C-19 |
| partida | game | one `GameEngine` run, seen as a `PlayableSession` | FR-03 |
| sesión de juego | game session | `GameSession`, `PlayableSession` | C-20, C-22 |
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
| reloj | clock | `Clock` | NFR-05, FIT-5 |
| cronómetro | stopwatch | `GameStopwatch` | FR-44, FIT-5 |
| puntaje | score | an `int` | FR-05, SCORE-1, SCORE-2, LINES-3 |
| estrellas | stars | an `int` (1–3) | FIT-3, SORT-7 |
| resultado | result | `GameResult` | FR-08, RANK-1 |
| desenlace | outcome | `GameOutcome` | C-19e |
| modelo de progreso | progress model | `IProgressModel` | C-19e, RANK-1 |
| política de puntaje | scoring policy | `IScoringPolicy` | FR-05, C-19e |
| nivel | level | `FitLevel`, `SortLevel` | FR-04, FR-46, FR-55 |
| cabecera de nivel | level header | `LevelHeader` | FR-04, FR-14 |
| catálogo de niveles | level catalog | `LevelCatalog` | FR-02, FR-14 |
| pieza | piece | `LinesPiece`, `FitPiece` | FR-31, FR-40, FIT-2 |
| bandeja | tray | `Tray` | FR-31 |
| figura | figure | `FitLevel.figure` | FR-40, FIT-1 |
| pila | stack | `ColorStack` | FR-50, SORT-1 |
| ficha | tile | a tile of a `ColorStack` (Sort); `NumberTile` (Merge) | FR-50, FR-60 |
| ficha numérica | number tile | `NumberTile` | FR-60, ADR-0010 |
| bloque superior | top block | `TopBlock` | SORT-1, SORT-4 |
| cascada | cascade | `CascadeResolver` | SORT-1..4 |
| fusión | merge | `IMergeable`, `SlideMergeRule` | FR-62, MERGE-2 |
| aparición de ficha | tile spawn | `TileSpawn` | FR-63 |
| ficha objetivo | target tile | `TargetReached` | FR-64, MERGE-1 |
| clasificación | leaderboard | `LeaderboardEntry` | FR-13, RANK-1 |
| variante | variant | `VariantModule` | C-20, NFR-01 |
| intención del jugador | player intent | `PlayerIntent` | C-20, FR-03 |
| vista | view | `SessionView` | C-20, FR-03 |
| partida guardada | saved game | `SavedGame` | FR-16 |
| última partida (Continuar) | last played | `ISavedGameRepository.lastPlayed` | FR-19 |
| preferencias | preferences | `Preferences` | FR-09, FR-10, FR-18 |
| credenciales | credentials | `Credentials` | FR-11, NFR-06 |
| caso de uso | use case | input ports, `*UseCase` | C-22 |
| puerto | port | input and output ports | C-05, NFR-02 |
| adaptador | adapter | layer-3 and layer-4 classes that implement ports | C-05, NFR-02 |
| presentador | presenter | `IVariantPresenter`, view models | C-20 |
| constructor (patrón) | builder | `BoardBuilder`, `FitLevelBuilder`, `SortLevelBuilder` | ADR-0006 |
| fábrica | factory | `IGameFactory` | C-06, C-19 |
| prototipo | prototype | `IRandomSource.seeded`, `atState` | ADR-0011 |
