# AGENTS.md — HexaBlock Suite (game client)

Rules for every AI agent and every human that works in this repository.
`CLAUDE.md` imports this file. Other agents (Copilot, Gemini, Codex) read it directly.

## 1. What this repository is

HexaBlock Suite is a mobile app (Flutter, ADR-0002) with four casual puzzle games on one hexagonal board:
Hexa Lines, Hexa Fit, Hexa Sort and Hexa Merge.
It is the semester project of *Desarrollo de Software* (UCAB, 2026-2).

**The goal is one generic engine, not four games.**
The four variants are instantiations of the same engine.
A fifth variant must need new classes or configuration only. It must never need an edit in the engine.
In the defense the team describes, live, how it would add a fifth variant, and a change in a low-level detail may be requested the day before (C-31).

The backend lives in a separate repository: `hexablock-ucab/hexablock-api`.
This app talks to it only through ports and adapters, so the backend can be replaced without touching the engine or the use cases.

## 2. Sources of truth

Read these before you design or change behavior. Do not rely on memory or summaries.

| File | Holds |
|---|---|
| `docs/requirements.md` | Requirement catalog with stable IDs (`FR-`, `NFR-`, `C-`). Every change traces to one or more IDs. |
| `docs/adr/` | Architecture Decision Records. An ADR in status *Accepted* is a requirement. |
| `odd/tasks/` | One document per substantial task: specs, tasks and log. |
| `docs/EXTENSIBILITY.md` | How to add a fifth variant. Keep it true. |
| `README.md` | The public face of the project. It is graded. |
| `AI_USAGE.md` | Mandatory log of AI usage. It is graded. |

### Course sources and questions for the professor

The team's private workspace sits next to this repository (`../hexablock-workspace`). When it is present, read from it (never write to it from here):

- `../hexablock-workspace/context/proyecto/ENUNCIADO_HexaBlockSuite_v1.0.md`: the assignment. It overrides every other source, and `docs/requirements.md` traces to it. Read the section itself; do not rely on a summary.
- `../hexablock-workspace/library/README.md`: maps each topic (Clean Architecture, SOLID, GoF patterns, generics, AOP, DDD, testing, UML) to the chapters of the books the professor published. Read only the chapter you need.
- `../hexablock-workspace/docs/preguntas-profesor.md`: what the professor already clarified in class.

Never copy text from these folders into this repository: the books are copyrighted and the course material is internal. Cite author and chapter instead. If the folders are missing, say so and continue with `docs/requirements.md`.

When the assignment is ambiguous, or a choice affects grading and is not the team's to make, stop and tell the user; never resolve it silently. The team keeps these questions as issues labeled `pregunta-profesor` in the workspace repository: check the open ones first and, with the user's approval, create one in Spanish (`gh issue create -R hexablock-ucab/hexablock-workspace --label pregunta-profesor --label prioridad-<alta|media|baja> --title "..." --body "..."`).

## 3. Architecture rules (Clean Architecture)

> **Decision status.** The assignment fixes Clean Architecture and the Dependency Rule (C-05). The team accepted Flutter and Dart (ADR-0002), one Dart package per layer (ADR-0003), the grid-topology extension point (ADR-0004), the board and level builders (ADR-0006), local data with drift and view models in plain Dart (ADR-0007), the iOS installation from a Mac (ADR-0008) a client without value objects (ADR-0010), offline-first play and synchronization (ADR-0009), the generator's implementation as an adapter (ADR-0011) and every repository in the adapters layer (ADR-0012). All of these are binding.

Four concentric layers. Source code dependencies point inward only (the Dependency Rule).

Layout (ADR-0003):

| Layer | Package (Dart pub workspace) | May depend on |
|---|---|---|
| 1. Entities (domain) | `packages/hexablock_engine` | nothing outside the Dart core libraries |
| 2. Use cases (application) | `packages/hexablock_application` | `hexablock_engine` |
| 3. Interface adapters | `packages/hexablock_adapters` | layers 1–2 (and small, mainstream packages) |
| 4. Frameworks and drivers | `app/` (the Flutter app) | everything above |

Binding rules (C-05, C-19 to C-22, NFR-02 to NFR-05):

- The domain and the use cases are **pure Dart** (`hexablock_engine` and `hexablock_application`). They never import `package:flutter`, a database, `http`, or a random-number library. CI rejects a forbidden import: `flutter analyze --fatal-infos` fails on a package that the `pubspec.yaml` does not list (lint `depend_on_referenced_packages`), and `tool/check-architecture.mjs` fails on the imports of `tool/architecture-rules.json`. The compiler does not reject it, because the packages of a pub workspace share one resolution.
- Ports (interfaces) are declared in the inner layer that **uses** them. Adapters implement them in an outer layer. The interfaces the domain itself calls (piece source, random source) live in `hexablock_engine`; the I/O ports (repositories, remote API, session storage) live in `hexablock_application` (ADR-0003); the clock port (`IClock`) lives in `hexablock_engine`, because the domain's stopwatch calls it. Every repository implementation is an adapter in `hexablock_adapters`; a Flutter plugin it needs sits in `app/` behind a port of layer 3 (`IAssetReader`, `IKeyValueStore`, `ISecureStorage`; ADR-0012).
- The engine never contains a condition on the variant type (`if (rules is HexaSortRules)`). Variation lives behind interfaces.
- Data crosses layer boundaries as domain types inward and as DTOs or view models outward. Mappers live in layer 3.
- Randomness, time and IDs are injected, never created inside the domain. The domain depends on `IRandomSource`, whose state is a 32-bit integer; the algorithm (`Mulberry32`) is an adapter in `hexablock_adapters`, and the domain never uses the platform's `Random` (ADR-0003, ADR-0010, ADR-0011). Tests use seeded sources.
- Rendering, persistence and the remote API are replaceable details behind ports (NFR-02). Grid geometry is an extension point (ADR-0004). Do not hard-code a widget or an HTTP detail inside the domain.
- **Do not over-engineer.** Add an abstraction only when a requirement, an ADR or a second real implementation needs it. Abstractions declared in an ADR are requirements, not speculation.

Low-level details are replaceable: the database, the board shape (for example square cells instead of hexagons), the user interface and the levels may change shortly before the defense, never the architecture, and the design must absorb that change without rewriting the project (C-31, NFR-02). A hard-coded low-level detail is the main design flaw to avoid.

## 4. Code conventions

- Everything in the repository is **English**: code, identifiers, comments, docs, commit messages, PR text. Team chat and `odd/tasks` logs may be Spanish.
- Names say what a thing is in the domain: `HexCoord`, `ColorStack`, `LineClearRule`. No `Manager`, `Helper`, `Util` or `Data` suffix without a real reason.
- **No value objects in the client** (C-32, ADR-0010): no class exists only to wrap one primitive, and no class carries the `«Value Object»` stereotype. A single value is a primitive or a core type (`int`, `String`, `DateTime`, `Duration`), a closed set is an `enum`, and a small group of values without behavior is a record. The class that owns a rule checks its invariant when the object is created, in its constructor, named constructor or builder, and raises a domain error when a value is out of range. A class with behavior stays a class, even when it holds one value (`NumberTile` carries the merge capability that `IMergeable` bounds).
- **Names say the role and the layer.** Every interface starts with `I` and a capital, like the assignment's (`IGameRules`, `IPieceSource`). **One class per use case** (assignment §3.4, §3.5): the class is named after the use case and offers one operation, `execute(…)` (`ApplyMoveUseCase.execute(intent)`), and implements its input port `I<Name>UseCase` (`IApplyMoveUseCase`); what several use cases share is a service of layer 2 (`SessionManager`, `CurrentPlayer`). Output ports name what the inner layer needs (`IProgressRepository`, `IPieceSource`, `IClock`); adapters name the technology and the role (`DriftProgressRepository`, `HttpLeaderboardGateway`); presentation classes name their screen (`GameViewModel`). Repositories, factories and builders carry those names too.
- One reason to change per class (SRP). Small interfaces (ISP). Depend on abstractions (DIP).
- Use bounded generics when the engine needs a capability of the cell content (for example `TCell extends Mergeable<TCell>`). Document each bound in the README *Generic Engine* section.
- Prefer composition over inheritance. Use inheritance only for a real *is-a* relation.
- Comments explain *why*, not *what*. Short sentences, active voice, present tense.
- Prefer the Dart and Flutter SDKs and already-installed packages. A new dependency needs a one-line justification in the PR and must be a mainstream, maintained package.
- Run `dart format` and `flutter analyze --fatal-infos` before you finish; CI fails on any finding.

### Domain model

Sources: Martin, *Clean Architecture* (2017), chapter 20 (entities hold the critical business rules); Gamma et al., *Design Patterns* (1994), *Memento* and *Observer*; Esposito, *Clean Architecture with .NET* (2024), chapter 6 (the anemic model). `docs/domain-model.md` (deliverable D1) lists every domain class with its role; update it in the same PR as the code.

Why these rules and no others: the scope has no invariant that spans several objects and no other part of the system that reacts to domain events, so aggregates, domain services and domain events would add structure without meeting any requirement. Each rule below has its own reason: invariants checked at creation come from C-32 and ADR-0010; behavior in the domain comes from the Dependency Rule and the isolated engine tests (NFR-03, C-23a); immutable state and Memento come from FR-45, FR-66, SCORE-2 and the undo rules of `docs/game-rules.md`.

- **One name per concept.** Every concept has one name, recorded in the glossary of `docs/domain-model.md` with its Spanish term. Code, tests, diagrams and documents use that name and no synonym; renaming a concept renames the code in the same PR.
- **Behavior lives with its data.** The rules of each variant live in domain classes, which expose operations named after the player's action (`placePiece`, `slide`, `undoLastMove`) and questions the rules ask (`isSolved()`, `canPlace(piece, at)`). Use cases load, call, save and notify; they never decide a game rule. When a use case reads a domain object, decides and writes the result back, the decision belongs inside the domain object (*tell, don't ask*). This is how the code avoids the anemic model.
- **Immutable game state.** The state of a game is immutable: each action returns a new state. No setters and no public fields that can change.
- **Private attributes, queries with a business name.** Every attribute is private. A value another class needs (a screen, a mapper, a use case) is read through a query named after what the reader needs (`remainingMoves()`, `isSolved()`; in Dart, a getter), and only where some class reads it: no getter per attribute, no `getX()` or `setX()`, no setter. Whoever reads a value never takes a decision that belongs to the domain; if it does, move the decision into the domain.
- **Invariants at creation.** A constructor, named constructor or builder refuses a value out of range, so no object exists in an invalid state; after that, every transition returns a new object that keeps the invariant (`state.withPointsAdded(points)`). A class defines `==` and `hashCode` only where a collection or a rule compares two instances by content (`Coordinate` as a map key).
- **Classes with identity** (a level, a Fit piece) compare by their identity, a `String` or `int` id that the class checks when created (`levelId`).
- **Undo and saved games.** GoF Memento: each variant decides what goes into its snapshot (board, score, random generator state). The snapshot is immutable, and the state comes back through a named constructor (`restore(snapshot)`).
- **Random generator.** The domain depends on `IRandomSource`, an immutable generator whose state is an integer, and receives it injected (seeded in tests). Its implementation is an adapter (ADR-0011) whose sequence is fixed by a shared test vector (`docs/domain-model.md` §9). The domain never uses the platform's generator (`dart:math` `Random`), so a snapshot can save and restore the sequence.
- **Game events.** GoF Observer: the engine publishes events with past-tense names (`LinesCleared`, `LevelCompleted`) to registered listeners. The engine does not know who listens (sound, screen, persistence).
- **Label each class with the role it really plays**, in code names, docs and diagrams:

| Class or kind | Role |
|---|---|
| `FitLevel`, `SortLevel`, `FitPiece` | Entity with identity: compares by its id |
| Factory per variant (ADR-0006) | GoF Abstract Factory: builds one variant's family of objects |
| Board and level builder (ADR-0006) | GoF Builder |
| Rules per variant (`IGameRules`), topology, scoring, progress and piece recipe | GoF Strategy |
| Game phases (`GamePhase`) | GoF State |
| Game snapshot | GoF Memento |
| Game event listeners | GoF Observer |
| `ApplyMoveUseCase` and every `<Name>UseCase` | One use case: `execute`, behind its input port `I<Name>UseCase` (layer 2) |
| `SessionManager`, `AudioManager` | GoF Singleton by injection with a single scope (assignment §3.3): created once by the composition root, no static accessor |
| `IProgressRepository` | Repository: the port lives in layer 2, where it is used (section 3); its adapter in layer 3 |
| DTOs, mappers, view models | Boundary types of layers 3 and 4 |

No class carries an `«Entity»` stereotype: in Clean Architecture every class of layer 1 is an entity (Martin, ch. 20), and the layer already says so. `docs/domain-model.md` §1 names the classes with identity. A class with data and no behavior shows why with its stereotype (`«DTO»`, `«Request Model»`, `«Response Model»`, `«Event»`, `«Memento»`, `«Error»`); any other group of values without behavior is a named record. Undo and redo are Memento, not Command: the states are immutable and a Command's `undo` would have to keep the whole state anyway (`docs/domain-model.md` §8). The behavioral patterns of the model are Strategy, Observer, State and Memento. `node tool/class-model/generate.mjs --check` enforces these rules on the class model, and `dart run tool/model_check/bin/check.dart` fails when the model and the code differ: a change to a class changes `class-model.json` in the same PR (`docs/diagrams/README.md`).

## 5. Tests

The assignment (§3.6, C-23 to C-25) fixes what each kind of test covers; these rules say how.

- **Arrange – Act – Assert** in every test: three blocks separated by a blank line, and one act. A Testing API names the same blocks `given…`, `when…` and `then…`.
- **Name** every test `should_<expected result>_when_<condition>`, in the language of the game and without a method name, for example `should_clear_three_lines_when_piece_completes_all_axes`. `tool/check-test-names.mjs` enforces it.
- **Test architecture**, three layers; only the lower two see a constructor or a double:
  1. The test tells one story in the language of the game.
  2. A Testing API (`XxxTestApi` in `test/support/`: one per use case, one per variant, one for the engine) holds the system under test, its doubles and its assertions. A changed constructor changes this file only.
  3. An Object Mother (`XxxMother` in `test/support/`: static factories with optional parameters) builds valid domain objects in named states with the domain's builders (ADR-0006).
- **What gets tested:** the use cases and services, and the root entities of the engine and of each variant, through their public API. Every entity, use case and service is covered (C-23a) by a test of the behavior that uses it, not by one test per class or method. Each variant has its own rule tests: lines on 3 axes, exact cover, cascade transfer, merge on collision. Getters, trivial constructors, private methods, mappers that decide nothing and the project structure (the job of `tool/check-architecture.mjs`) get no test of their own.
- **The engine** is tested with a test cell type that belongs to no variant (C-23c), which shows the engine depends on no variant.
- **Doubles in unit tests:** every output port (repository, network, clock, seeded random source) is replaced by a hand-written in-memory double in `test/support/`. A repository double is a stub: it returns the data the test seeds and keeps what the system under test saves, and the test asserts that saved state. Verify a call only where the call itself is the observable result (the remote API, the synchronization). Domain classes and use cases are always the real ones.
- **Integration tests** run the use cases on the real drift repositories over an in-memory database (`NativeDatabase.memory()`), including the save-and-recover flow of each variant (C-24a, C-24c). Level loading also reads the real level files.
- **Widget tests** are few and about behavior: navigation among home, level select, game, victory and defeat (C-25), level locking, and the sizes of NFR-07. They find a widget by its key (`ScreenKeys`), because every text is translated, and compare no pixels.
- **Test first** for the engine, the use cases and the rules of each variant: RED, GREEN, REFACTOR. The UI and the wiring are not test-driven.
- **Coverage** of 90 % in the engine and the use cases is an alarm, not a goal: when it drops, find the behavior that has no test.
- **CI** runs every test on every pull request (`tool/run-tests.mjs`) and fails when a package with code runs none.

## 6. Git workflow

- `main` is protected. Every change enters through a pull request with green CI and, once the three members have joined, one approval.
- One branch per task: `feat/<task>`, `fix/<task>`, `docs/<task>`, `test/<task>`, `refactor/<task>`, `chore/<task>`.
- Commits follow Conventional Commits, in English: `feat(engine): add generic HexBoard with axial coordinates`.
- Scopes: `engine`, `application`, `adapters`, `app`, `hexa-lines`, `hexa-fit`, `hexa-sort`, `hexa-merge`, `levels`, `i18n`, `audio`, `ci`, `docs`, `readme`, `deps`, `claude`, `release`, `workspace`.
- Never commit on `main`, never force-push, never skip hooks (`--no-verify`). Hooks in `.claude/hooks/` and lefthook enforce this.
- PRs are squash-merged. The PR title is the final commit message, so it follows Conventional Commits too.

## 7. Definition of Done (every PR)

- [ ] Traces to requirement IDs and, for substantial work, to an `odd/tasks/` document.
- [ ] Tests written first where applicable; all tests pass locally and in CI.
- [ ] `dart format` and `flutter analyze` are clean.
- [ ] No new dependency of an inner layer on an outer one.
- [ ] README sections affected (patterns, SOLID, AOP, generic engine) are updated.
- [ ] `docs/EXTENSIBILITY.md` and diagrams are updated when an extension point changes.
- [ ] An `AI_USAGE.md` entry exists for every significant AI-assisted change.
- [ ] Third-party code or assets are cited in code and in `THIRD_PARTY_NOTICES.md`.

## 8. AI usage and academic integrity

- The team owns every line. Architecture, generics and pattern choices are decided by the team; AI implements and advises.
- Log each significant AI use in `AI_USAGE.md` (tool, prompt, result, what the team changed, lessons).
- Never paste credentials, tokens or personal data into a prompt.
- When an agent uses a known algorithm or code from a source (for example Red Blob Games for hex grids), it says so and adds a citation comment: `// Adapted from: <title>, <url>`.
- Never copy code from another team or an uncited public repository.
- Never commit copyrighted books or course PDFs.

## 9. Commands

```bash
npm install                                 # once after cloning: git hooks (commitlint, lefthook)
flutter pub get                             # install (pub workspace: run at the repo root)
dart format .                               # format
flutter analyze --fatal-infos               # static analysis (CI fails on any finding)
flutter test --coverage                     # tests of the current package
node tool/check-architecture.mjs            # Clean Architecture import rules
node tool/check-test-names.mjs              # should_<result>_when_<condition>
node tool/check-readme.mjs                  # README excerpts, links and paths match the repository
node tool/check-coverage.mjs                # 90% minimum in domain and use cases
node tool/class-model/generate.mjs [--check] # the three diagrams (SVG, PNG, .drawio), and D1 tables from class-model.json; --check also enforces the model rules
dart run tool/model_check/bin/check.dart    # class-model.json and the Dart code say the same, both ways (after flutter pub get)
node --test "tool/**/*.test.mjs"             # tests of the tools
```

The quality gates are described in `CONTRIBUTING.md`. A rule that matters has a check; if you add a rule here, add its check too.

## 10. Working with another AI agent (Codex, ChatGPT, Copilot)

Everything above applies to any agent. Claude Code adds automation in `.claude/`; other agents can use the same material by hand:

- `.claude/skills/<name>/SKILL.md` and `.claude/agents/*.md` are plain Markdown instructions. Ask the agent to read and follow one, for example: "read `.claude/skills/ship/SKILL.md` and follow it to open the pull request".
- For a substantial task, create the task document from `odd/_TEMPLATE.md`, get the specs approved, then implement test first (`odd/README.md`).
- The git hooks (lefthook), the CI and the protection of `main` apply to everyone, whatever the agent. The Claude Code hooks do not run in other agents, so never use `--no-verify`, never push to `main` and never force-push.
- Record the tool and model in `AI_USAGE.md` (for example "Codex, GPT-5") in every entry.
