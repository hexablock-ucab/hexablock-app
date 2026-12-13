# Diagrams

Mandatory diagrams (assignment §4, requirement C-11). Each one is a high-resolution image that the README embeds plus an **editable source** (`.drawio`) in this folder. The three of them are generated from one file, [`class-model.json`](class-model.json), so they cannot disagree with each other or with [`docs/domain-model.md`](../domain-model.md).

| Diagram | Must show | Image | Editable source |
|---|---|---|---|
| Class diagram (§4.1) | Every class of the four layers; generic types in UML template notation and how each variant instantiates them; inheritance, implementation, association, aggregation and composition; the Clean layer of each class (color, mark and band); the design patterns. No low-level UI widgets. | [SVG](class-diagram.svg), [PNG](class-diagram.png) | [class-diagram.drawio](class-diagram.drawio) |
| Clean Architecture layers (§4.2) | The four concentric layers with their main classes, dependency arrows pointing to the center, a color legend, the ports and adapters between layers, and the tests as the outer ring. | [SVG](clean-architecture.svg), [PNG](clean-architecture.png) | [clean-architecture.drawio](clean-architecture.drawio) |
| Extensibility (§4.3) | The generic engine in the center with its extension points, the four variants as extensions with the class that fills each point, and what a fifth variant would implement (see [EXTENSIBILITY.md](../EXTENSIBILITY.md)). | [SVG](extensibility.svg), [PNG](extensibility.png) | [extensibility.drawio](extensibility.drawio) |

## How to view the model

Reading needs only a browser; regenerating needs Node.js (see *Conventions*).

| Format | File | Opens with |
|---|---|---|
| Diagrams as images | the SVG and PNG files above | GitHub, any image viewer or browser. The class diagram holds every class with its members, so it is made to be zoomed: the SVG stays sharp at any zoom and its text can be searched. |
| Editable sources | the `.drawio` files above | [draw.io](https://www.drawio.com): the desktop app, app.diagrams.net or the *Draw.io Integration* extension of VS Code. Every box, line and label keeps the position of the image. A lasting change goes into `class-model.json`, because the files are generated again. |
| Document | [../domain-model.md](../domain-model.md) | GitHub or any Markdown viewer: every class with its role, invariant, members and traces, plus the glossary. |
| Model as data | [class-model.json](class-model.json) | Any text editor or JSON viewer; the source of every other file here. |

### How the class diagram is organized

- **One band per Clean layer**, from the top: domain, application, interface adapters, frameworks and drivers. Every arrow between bands points up, to the domain, so the Dependency Rule can be read at a glance. Inside a band, one dashed box per scope: the generic part, then each variant.
- **Lines** are orthogonal and no line crosses a box. Inside a band, ELK Layered minimizes the crossings between lines. Lines of the same kind into the same class share their last stretch and one arrowhead (UML's shared target style).
- **References across blocks.** An association, aggregation or composition between two classes of the same layer and scope is a line. Between different blocks, its end is the typed attribute the box lists (UML 2.5, 9.5.4: an association end may be shown as a line or as an attribute); when the box does not list it, the line is drawn. Generalizations, realizations and `«bind»` are always lines.

### How the other two are computed

- **Layers.** `tool/class-model/figures.mjs` names the main classes of each ring and their place. The generator fails when one of them is not a class of that layer in the model, when the model has no relation behind an arrow, when an arrow crosses a box, when two boxes overlap or when a box has no line. Each port shows its main client or adapter, not every one; a box with several ports is joined to the classes that implement or call one of them.
- **Extensibility.** The extension points are not a list someone keeps: each generic class that a class of a variant realizes, specializes or binds is one, and the card of each variant lists the classes that fill it. A test fails when `docs/EXTENSIBILITY.md` does not name one of them.

## Legend

Every class in the class diagram shows its layer with a color, the same four colors as the Clean layers diagram (assignment §4.1: "indicate clearly which layer each class belongs to"). The marks ▲ ■ ● ◆ are not UML: they only help read the layer in black and white.

| Layer | Color | Mark | Contents |
|---|---|---|---|
| Domain (entities) | Yellow | Triangle ▲ | Entities, rules, builders, the engine and its interfaces |
| Application (use cases) | Purple | Square ■ | Services that implement the use cases, the variant contract and the session data |
| Interface adapters | Blue | Circle ● | View models, controllers, repository implementations, gateways, mappers, the generator |
| Frameworks and drivers | Grey | Diamond ◆ | Screens, the board renderer, the audio facade, the plugin drivers, the composition root |
| Ports | the color of their layer | ◄ input, ► output (instead of the mark of the layer) | Interfaces that a screen calls (input) or that a class of an outer layer implements (output) |


## Stereotypes and UML style

- **Stereotypes:** `«interface»` for every interface; `«Use Case»` (one class per use case, with `execute`), `«Mapper»` or `«ViewModel»` for the architectural roles; and, for a class with data and no behavior, the stereotype that says why: `«DTO»`, `«Request Model»`, `«Response Model»` (Martin, *Clean Architecture*, ch. 22), `«Event»`, `«Memento»` or `«Error»`. No other stereotype is used: no `«Entity»` (every class of layer 1 is an entity in Clean Architecture's sense, and the layer already says so), no `«create»` and no `«Value Object»` (ADR-0010).
- **GoF patterns** are named in a badge under the name of each participating class (pattern and role, for example "Strategy: concrete strategy").
- **Notation:** standard UML 2.5 class diagram notation.
- **Members:** every attribute is private (`-`), with its type written alone: no `{readOnly}`, no derived attribute (`/x`), no `?` and no `[0..1]`. A value another class needs is read through a query operation named after what the reader needs (`+score() : int`), and only where some class reads it; there are no `getX()`, no setters and no getter per attribute. Interfaces have operations only. Every operation shows its parameters and its return type, `: void` included. Every constructor is drawn as an operation named like its class, with its parameters, without return type and without stereotype (`+GameEngine(rules : IGameRules<TCell, TMove, TState>, initial : TState)`); the named constructors are static operations that return the class (`LinesState.start(…) : LinesState`). Every concrete class shows its unnamed constructor with the dependencies or values it receives, so the diagram shows what is injected where (DIP). A constructor, named constructor or builder checks the invariant of its class (C-32, ADR-0010). Static members are underlined and abstract ones in italics. An operation that raises an exception says so in its property string, `{exception InvalidValueError}` (Larman, *Applying UML and Patterns*, 7.6), and the error class has no line. An operation generic on its own shows its type parameters after its name (`newGame<TCell, TMove, TState>(…)`). An attribute drawn as an association line (same role name) is not written again in the box (Larman 7.4). No class is empty: a class shows what it contributes, and a class whose only relation is a `«bind»` shows the constructor of the bound type.
- **Generics:** a generic class shows the names of its type parameters in the dashed box that crosses its top-right corner. Their bounds are in the legend of the image, in the notation of UML (`TCell > IMergeable<TCell>`), and the reason of each one is in `docs/EXTENSIBILITY.md` and the README. Each variant binds the engine with a `«bind»` line that lists the arguments (`«bind» <TCell = NumberTile, TMove = MergeMove, TState = MergeState>`), and its rules and factory realize the generic interfaces with the same arguments, written on the line.
- **Relations:** generalization (solid line, hollow triangle), realization of an interface (dashed line, hollow triangle), association (solid line, with navigability, multiplicities and role names), aggregation (hollow diamond on the side of the whole) and composition (filled diamond on the side of the whole), and `«bind»` for a variant's instantiation of a template. There are no dependency arrows. An association means that an instance keeps a link to the other or collaborates with it steadily (Larman 7.4): the creations of the patterns and the calls of one class to another, labeled `creates`, `uses` or `directs` when the link is not a held reference. A type that only appears in a signature, the bound of a generic, an enum (shown as an attribute type), a raised exception and the message of an Observer get no line, and an interface draws no association (decision D-1 of 2026-12-02).
- **Completeness:** every class of the four layers appears with all its members, except low-level UI widgets (C-11); each screen appears, as the observer of its view model. The generator fails when a class is missing. The types of external packages are listed in `externalTypes`, not drawn. A reference across blocks appears as the attribute of its box, so no relation of the model is lost.

## The class model as data

`class-model.json` holds one entry per class: `name`, `kind` (`class`, `interface`, `abstract`, `enum`, `sealed`), `stereotypes`, `layer`, `port` (`input`, `output` or null), `package`, `folder`, `scope` (`generic` or the variant id), `typeParameters` (name, bound, reason of the bound), `attributes` (name, type, visibility, `static`), `operations` (name, parameters, return type (none for a constructor), visibility, `static`, `abstract`, kind, and only where they apply `exceptions` and `typeParameters`), `literals` of an enum, `relations` (type, target, multiplicity, role, label of an association, bindings), `patterns` (pattern and role), `traces` (requirement IDs, game rules, ADRs; † marks one not yet on `main`), `invariant` (what the class checks when an object is created), `summary` and, only where it is not public, `constructorVisibility` (for example `package` for `Board`'s library-private constructor). Every constructor is stored as an operation of kind `constructor` (unnamed) or `factory` (named). Next to `classes`, `records` lists each named Dart record (name with its type parameters, fields, layer, folder, the class that checks its values, summary, traces), and `externalTypes` each type of an external package the model names (name, package, who uses it); neither is drawn as a box. `conventions` states these rules in the file itself.

The three diagrams, their draw.io sources and the generated sections of `docs/domain-model.md` come from this file. Change the JSON first, then run `node tool/class-model/generate.mjs`; CI runs it with `--check` and fails when a generated file does not match the JSON.

## The model and the code

`dart run tool/model_check/bin/check.dart` reads the Dart code with the official analyzer (`package:analyzer`, resolved types) and compares it with `class-model.json` in both directions. It runs in the CI and in the `pre-push` hook. Each difference names the class and the member, says what each side declares and gives the file and the line. Correct the side that is wrong; after a change in the model, regenerate.

**From the model to the code.** Each class, interface, enum and named record exists in the package and folder the model says, with the same type parameters and bounds, superclass and interfaces, attributes (type and visibility), constructors with their parameters, operations with parameters, return type and visibility, and literals. Each relation rests on the code: a held reference on a field with its role and multiplicity, `creates` on a constructor call, and any other label on a use of the type.

**From the code to the model.** Each public class, enum, record and bound typedef of `hexablock_engine`, `hexablock_application` and `hexablock_adapters` is in the model, with all its attributes and public operations. Of `app/`, these are: the composition root and the root widget (the files next to `main.dart`), the screens (`…Screen`), the drivers of `platform/`, every interface and every class that implements one. The rest of `app/` is low-level widgets, painters and themes, which the diagram leaves out (C-11); when the model has one of them anyway (`DesignColors`), it is compared in full.

| In Dart | In the model |
|---|---|
| A private field, or a public `final` field | A private attribute; the public one also has its query |
| A getter | A query operation with the same name |
| A named constructor | A static operation that returns the class |
| `T?` | `T`: the summary says when the value may be absent |
| A `typedef` of a class | A class with `«bind»` |
| A `typedef` of a record | An entry of `records`; the order of its fields does not count |
| A `StatefulWidget` and its private `State` | One class |
| The fields of a widget | Private attributes without a query: they are the arguments of its constructor, which Dart cannot make private |

Not reported, because they are details of the code: private classes, private helpers, constants, generated files (`*.g.dart`), what a `State` keeps between two frames, and the operations a class overrides from a type outside the repository. A class the model leaves out on purpose goes in `tool/model_check/exceptions.json` with its reason; the check also fails when an exception no longer names a class of the code. The list is empty today.

## Conventions

- **One source, generated outputs.** Never edit a generated file by hand (the SVG, PNG and `.drawio` files, and the generated sections of `docs/domain-model.md`): edit `class-model.json` and regenerate. A pull request that changes a class, a layer boundary or an extension point regenerates the diagrams in the same pull request.
- **One drawing engine.** The generator in `tool/class-model/` lays out the diagram with the [Eclipse Layout Kernel](https://eclipse.dev/elk/) (elkjs, kept in `tool/class-model/vendor/`, algorithm *Layered* with orthogonal routing) and draws it as SVG with its own UML 2.5 renderer: `layout.mjs` holds the layout, `uml.mjs` the boxes, lines and legend, `figures.mjs` the layers and extensibility diagrams, `drawio.mjs` the editable sources. Box sizes come from a table of Arial's character widths, so the output is the same on every machine.
- **Why draw.io for the sources.** A `.drawio` file keeps the positions and routes of the image and stays editable in a free tool. A PlantUML source is laid out again each time it is rendered, so it could not reproduce the image.
- **Commands.** `npm install` once (it brings `@resvg/resvg-js`, which renders the PNG files), then `node tool/class-model/generate.mjs` writes every generated file; a PNG is rendered again only when its SVG changed, with a palette of 256 colors that keeps it light at full size. The tests run with `node --test "tool/**/*.test.mjs"`.
- **Check.** `node tool/class-model/generate.mjs --check` writes nothing and fails on any difference or model error. It needs no rasterizer: each PNG records the SHA-256 of the SVG it was rendered from, and the check compares that hash. It fails on an unknown relation target, a wrong `«bind»` arity, a class missing from the diagram, a line through a box or a title, a label over a box, a class of the layers diagram without any line, and every rule of `modelViolations` in `generate.mjs`. From decision 20 of the diagram corrections of 2026-12-01: a public attribute, `{readOnly}`, a derived attribute, a `?` or `[0..1]`, an interface with attributes, a dependency, an empty class, a class with only data and no explaining stereotype, a Command without `execute` or `undo`, `«create»`, an operation without return type, a `getX`/`setX`, `«Entity»` or `«Value Object»`, an unused type parameter, an abstract class without subclasses, a class without relations (a class named in another class's signature, or an error some operation raises, is not isolated), and a relation that points outward. From the decisions of 2026-12-02 on the model audit: a line to an `«Error»` class, or an `{exception}` that names a class that is not one (D-1); an association from an interface; a line to an enum; an empty class, unless its only relation is a `«bind»` and it shows a constructor (D-6); an input port that is not `I<Name>UseCase` with one `execute`, or a use case class that does not implement exactly its port with the same `execute` and nothing else (D-5); a domain class other than an enum inside a DTO, request model, response model or view model (AM-56); a record written inline in a signature (AM-11); a constructor with a return type (AM-07); a type variable that neither the class nor the operation declares (AM-13); a concrete class that does not show an abstract operation it implements (AM-12); an interface implemented from an outer layer and not marked as a port (AM-15); an interface name without the `I` prefix (AM-18); a public query on a `«Memento»` (AM-47); an invariant without any operation that raises; a class whose layer is not the one of its package (ADR-0003); and a type that is not a class, a record, a Dart core type, an external type or a declared type variable.
