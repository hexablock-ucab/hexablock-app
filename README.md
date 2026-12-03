# HexaBlock Suite — Four games, one engine

[![CI](https://github.com/hexablock-ucab/hexablock-app/actions/workflows/ci.yml/badge.svg)](https://github.com/hexablock-ucab/hexablock-app/actions/workflows/ci.yml)
![Tests](https://img.shields.io/badge/tests-unit%20%7C%20integration%20%7C%20widget-blue)
[![License: MIT](https://img.shields.io/badge/License-MIT-green.svg)](LICENSE)

> Semester project — *Desarrollo de Software*, Universidad Católica Andrés Bello (UCAB), 2026-2.
> Team: Valentina Maza · Ali Dahouk · Eduard Velasco — see [Team](#team).

> **Project status:** foundation stage. The requirements are in *Baseline*, the architecture decisions are *Accepted* and the quality gates are in place; development starts with the domain model and the workspace bootstrap. Sections marked *TODO* are filled as the work lands.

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
| [docs/diagrams/](docs/diagrams/) | Class, Clean layers and extensibility diagrams (image and editable source). Start with the [package overview](docs/diagrams/class-diagram.png) and the [interactive class explorer](docs/diagrams/class-explorer.html); [how to view the model](docs/diagrams/README.md#how-to-view-the-model) lists every format |
| [odd/](odd/) | One document per substantial task: specs, verification and log |
| [AGENTS.md](AGENTS.md) | Rules every contributor and AI agent follows |

## Demo / Screenshots

> TODO: screenshots or GIF of the four variants.

| Hexa Lines | Hexa Fit | Hexa Sort | Hexa Merge |
|---|---|---|---|
| _TODO_ | _TODO_ | _TODO_ | _TODO_ |

## Architecture

> TODO: embed `docs/diagrams/clean-architecture.png` and explain each layer.

The project follows Clean Architecture (Martin, 2017): four concentric layers whose dependencies point inward only. Each layer is a separate Dart package, so the compiler enforces the rule ([ADR-0003](docs/adr/0003-clean-architecture-as-dart-packages.md)); `tool/check-architecture.mjs` checks the rest in CI.

| Layer | Package | Contents | Must not depend on |
|---|---|---|---|
| Entities | `hexablock_engine` | TODO | Any other package; Flutter, `dart:io`, storage or network libraries. The random generator and the clock come in through ports (`IRandomSource`, `IClock`); the algorithm is an adapter ([ADR-0011](docs/adr/0011-seeded-generator-as-an-adapter.md)). |
| Use cases | `hexablock_application` | TODO | `hexablock_adapters`, `app`; Flutter, `dart:io`, storage or network libraries |
| Interface adapters | `hexablock_adapters` | TODO | `app` |
| Frameworks & drivers | `app` | TODO | — (outermost layer) |

Placements that are not obvious:

- **Composition root:** `app/` is the only place that creates concrete classes and wires them to ports (ADR-0003).
- **Repository implementations and storage drivers:** every repository is an adapter in `hexablock_adapters`, behind a port of `hexablock_application`: over drift for progress, levels and the saved game, and over two small ports of its own for the preferences and the token, which the `shared_preferences` and `flutter_secure_storage` drivers of `app/` implement ([ADR-0007](docs/adr/0007-local-data-and-view-models.md), [ADR-0012](docs/adr/0012-repositories-in-the-adapters-layer.md)).

## Generic Engine

> TODO: explain the generic types, their parameters and bounds, and how each variant instantiates them. Details: [docs/EXTENSIBILITY.md](docs/EXTENSIBILITY.md).

| Generic type | Type parameters | Bound and why | Lines | Fit | Sort | Merge |
|---|---|---|---|---|---|---|
| `HexBoard<TCell>` | TODO | TODO | TODO | TODO | TODO | TODO |

## Design Patterns

> TODO: a code excerpt below the table for each pattern, once the code exists. The participants of each pattern are generated in [docs/domain-model.md §13](docs/domain-model.md#13-patterns).

| Pattern | Category | Where | Why here |
|---|---|---|---|
| Strategy | Behavioral | `IGameRules`, `IScoringPolicy`, `IProgressModel`, `IPieceRecipe`, `ITopology`, `IVariantPresenter`, `IBoardRenderer` | Everything that varies per variant or per detail sits behind an interface, so the engine never asks which variant it runs (C-20). Required by §3.3. |
| Abstract Factory | Creational | `IGameFactory` and `HexaLinesFactory`, `HexaFitFactory`, `HexaSortFactory`, `HexaMergeFactory` | Each variant creates a family that must match: board, rules with their scoring policy, state with its piece source, capabilities, progress model. Required by §3.3. |
| Builder | Creational | `BoardBuilder`, `FitLevelBuilder`, `SortLevelBuilder` | Boards and levels are assembled step by step from a level file and checked once (ADR-0006). |
| Singleton (by injection) | Creational | `AudioManager`, `SessionManager` | One audio output and one active game, created once by the composition root, with no static accessor (§3.3 allows injection with a single scope). |
| Adapter | Structural | `GameSession`; the repositories, gateways and plugin drivers | `GameSession` adapts each typed engine to the untyped `IPlayableSession` the use cases call; the adapters wrap the database, HTTP and the Flutter plugins behind ports. |
| Facade | Structural | `AudioManager` behind `IAudioOutput` | The use cases set the sound through one small interface and never see the audio players. |
| State | Behavioral | `GamePhase` and its four phases | Whether a game accepts moves, and what follows a pause or an end, without conditionals in the engine. |
| Observer | Behavioral | `GameEngine` → `IStateListener`; `GameSession` → `ISessionListener`; `ViewModel` → screens | The engine, the session and the view models notify their listeners (histories, stopwatch, audio, screens) without knowing them. |
| Memento | Behavioral | `ISnapshotable`, `FitSnapshot`, `MergeSnapshot`, `SnapshotHistory` | Undo and redo bring back exactly what each variant needs (FR-45, FR-66). |

**Why Memento and not Command.** §3.3 offers Command for history, undo and redo. The game states are immutable, and undoing a Hexa Merge move must also bring back the random source, so the next tile is the same (MERGE-4). A Command's `undo` would therefore have to keep the whole state before the move, which is exactly what a Memento is. So undo and redo are a Memento kept by a history, and the moves are plain data (Lines, Sort, Merge) or classes that validate and apply themselves (Fit), with no `execute` or `undo` ([docs/domain-model.md §8](docs/domain-model.md#8-undo-snapshots-memento)). The behavioral patterns of the project are Strategy, Observer, State and Memento.

## SOLID Principles

> TODO: one concrete example per principle, with the class, the justification and an excerpt.

## AOP

> TODO: the aspects implemented, the use cases they wrap and the SOLID-based strategy (decorators or proxies around the generic use cases).

## Offline play and sync

The game is fully playable without a network connection. Levels ship inside the app, progress is saved on the device, and both sync with the [HexaBlock API](https://github.com/hexablock-ucab/hexablock-api) when the player is signed in and the connection returns; new or changed levels are downloaded on sync.

> TODO (offline and sync ADR): what is stored on the device, when sync runs and how changes from two devices are reconciled.

| Situation | What the app does |
|---|---|
| No connection | TODO |
| The API is unreachable or returns an error | TODO |
| The player is not signed in | TODO |
| A level is new or changed on the server | TODO |
| The same progress changed on two devices | TODO |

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
3. `FitLevelMapper` or `SortLevelMapper` hands the raw values to `FitLevelBuilder` or `SortLevelBuilder`. The builder resolves the topology and refuses a cell outside it (`L2`); `FitLevel` and `SortLevel` check their own rules (`F1`–`F4`, `S1`, `S2`, as in the API's `docs/level-format.md`) and refuse with `InvalidValueError` and the code of the failed check. A color outside the palette or an unknown topology is refused too; a field the format does not define is ignored.

The same path will check every level downloaded from the API (ADR-0009). Hexa Fit has at least 15 levels and Hexa Sort at least 10, designed by hand with progressive difficulty. The tests build every bundled level, check that each invalid fixture of the API fails at the same check, play the solution of every Fit level (`F5`), and draw the shared tray vector from `hexa-sort-001`. The Sort thresholds come from the API's `tool/simulate-sort.mjs`, which plays each level with the same generator as the app.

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
  - The installation expires after a few days; repeat it just before the professor tests the app.

## Running Tests

Run every check of the CI from the repository root:

```bash
dart format --output=none --set-exit-if-changed .
flutter analyze --fatal-infos --fatal-warnings
node tool/run-tests.mjs              # flutter test --coverage in each package; fails if a package with code runs no test
node tool/check-coverage.mjs         # 90% line coverage minimum in the engine and the use cases
node tool/check-architecture.mjs     # Clean Architecture import rules
node tool/check-test-names.mjs       # should_<result>_when_<condition>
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
