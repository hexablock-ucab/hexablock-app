# Diagrams

Mandatory diagrams (assignment §4, requirement C-11). Each one is a high-resolution image (PNG and SVG) that the README embeds, plus an **editable source** (`.drawio`) in this folder. All three, and the interactive explorer, are generated from one source, [`class-model.json`](class-model.json), so they cannot disagree with each other or with [`docs/domain-model.md`](../domain-model.md).

| Diagram | Must show | Image | Editable source |
|---|---|---|---|
| Class diagram (§4.1) | Every class of the four layers (C-11: no UI widgets other than the game screen) in full UML 2.5 boxes; generic types in UML template notation and how each variant instantiates them («bind»); generalization, realization, association, aggregation, composition and dependency; the Clean layer of each class (a band per layer, plus the color and mark of the legend); the GoF patterns. | [class-diagram.png](class-diagram.png), [class-diagram.svg](class-diagram.svg) | [class-diagram.drawio](class-diagram.drawio) |
| Clean Architecture layers (§4.2) | The four concentric layers with their main components (the folders of each package), the tests as the outer ring, dependency arrows pointing to the center, a color legend, and the ports between the use cases and the adapters, each with the adapters that meet it. | [clean-architecture.png](clean-architecture.png), [clean-architecture.svg](clean-architecture.svg) | [clean-architecture.drawio](clean-architecture.drawio) |
| Extensibility (§4.3) | The generic engine in the center with its extension points, the four variants as extensions with the class that fills each point, and what a fifth variant would implement (see [EXTENSIBILITY.md](../EXTENSIBILITY.md)). The extension points are computed: every generic class that a variant realizes, specializes or binds. | [extensibility.png](extensibility.png), [extensibility.svg](extensibility.svg) | [extensibility.drawio](extensibility.drawio) |

## How to view the model

Reading needs only a browser; regenerating needs Node.js (see *Conventions*).

| Format | File | Opens with |
|---|---|---|
| Interactive explorer | [class-explorer.html](class-explorer.html) | Any browser, with a double click: one file with the model, the layout engine and the drawing code inside, no server and no internet. It draws the same UML boxes and lines as the class diagram. Click a class to highlight it, its relations and its neighbours (the rest fades) and to read its summary, invariant, traces and relations; click a name in that panel to go to it. Filter by layer, variant and GoF pattern, hide the dependencies, or draw every association as a line: the explorer lays out what is left again, so the lines stay orthogonal. *Only this class and its relations* shows one class with its neighbours; *Download SVG* saves what is on screen. |
| Diagrams as images | the PNG and SVG files above | GitHub, any image viewer or browser. The PNG is at full scale (one SVG unit per pixel); the SVG stays sharp at any zoom and its text can be searched. |
| Editable sources | the `.drawio` files above | [draw.io](https://www.drawio.com): the desktop app, app.diagrams.net or the *Draw.io Integration* extension of VS Code. Every box, line and label keeps the position of the image and can be moved or edited. A lasting change goes into `class-model.json`, because the files are generated again. |
| Document | [../domain-model.md](../domain-model.md) | GitHub or any Markdown viewer: every class with its role, invariant, members and traces, plus the glossary. |
| Model as data | [class-model.json](class-model.json) | Any text editor or JSON viewer; the source of every other file here. |

[![The explorer with GameEngine selected: its relations and neighbours highlighted, the rest faded, the filters on the left and the class details on the right](explorer-preview.png)](class-explorer.html)

*The explorer with `GameEngine` selected (a screenshot, not generated: retake it when the explorer changes).*

### How the class diagram is organized

- **One band per Clean layer**, from the top: domain, application, interface adapters, frameworks and drivers. Every arrow between bands points up, to the domain: the Dependency Rule can be read at a glance. Inside a band, one dashed box per scope: the generic part, then each variant.
- **Lines** are orthogonal and never cross a box. Inside a band, ELK Layered minimizes the crossings; between two bands, the lines leave and enter through ports kept in the same order on both sides, so they do not cross in the gap between the bands. Lines into the same class and of the same kind share their entry, as UML's shared target style.
- **Associations across blocks.** An association, aggregation or composition between two classes of the same layer and scope is a line. Between different blocks, its end is the typed attribute the box already lists (UML 2.5, 9.5.4: an association end may be shown as a line or as an attribute); when the box does not list it, the line is drawn. Generalizations, realizations, «bind» and dependencies are always lines. The explorer can draw every association as a line.

## Legend (the course convention)

Every class in the class diagram shows its layer with a color and a shape, following the convention used in the course:

| Layer | Color | Mark | Contents |
|---|---|---|---|
| Domain (entities) | Yellow | Triangle ▲ | Entities, value objects, rules, builders, the engine and its interfaces |
| Application (use cases) | Purple | Square ■ | Services that implement the use cases, the variant contract and the session data |
| Ports | Green | ◄ input, ► output | Interfaces: input (driving) ports on the left, output (driven) ports on the right |
| Infrastructure (interface adapters, frameworks and drivers) | Blue | Circle ● | View models, controllers, repository implementations, adapters to external services |

The Clean layers diagram keeps the four rings the assignment requires (§3.4), so it tells the two outer rings apart with two blues, and adds the tests as a green outer ring; its own legend gives each color. The class diagram uses this legend, so blue covers both outer bands, which the band titles name.

## Stereotypes and UML style

- **Stereotypes:** `«Value Object»` and `«Entity»` for the domain classes that are one (`docs/domain-model.md` §1 says why), `«interface»` for every interface, and `«Use Case»`, `«Adapter»`, `«DTO»`, `«Mapper»` or `«ViewModel»` for the architectural roles. No other stereotype is used.
- **GoF patterns** are named in a note attached to each participating class (pattern and role, for example "Strategy: concrete strategy").
- **Notation:** standard UML 2.5 class diagram notation.
- **Members:** each class shows its attributes with visibility (`+` public, `-` private, `#` protected) and type, and its operations with parameters and return type. A value that other classes read is a public attribute marked `{readOnly}`; a derived one carries `/`. There are no getters and no setters. Every constructor is drawn with its parameters and the standard UML 2.5.1 stereotype `«create»`: the unnamed constructor, named after its class (`«create» Score(value: int)`), and the named constructors, drawn as static operations (`«create» Score.zero()`, `«create» Mulberry32.fromSeed(seed)`). The unnamed constructor of a value object takes its attributes and checks its invariant. Static members are underlined and abstract ones in italics. An optional value has multiplicity `[0..1]`.
- **Generics:** a generic class shows its type parameters, with their bounds in the UML 2.5 notation (`TCell > IMergeable<TCell>`), in the dashed box at its top-right corner. Each variant binds the engine with a `«bind»` dependency that lists the arguments (`«bind» <TCell → ColorId, …>`), and its rules and factory realize the generic interfaces with the same arguments, written on the line.
- **Relations:** generalization (solid line, hollow triangle), realization of an interface (dashed line, hollow triangle), association (solid line, with navigability, multiplicities and role names), aggregation (hollow diamond), composition (filled diamond), and dependency (dashed arrow) labeled `«use»`, `«create»` or `«send»` (events), for a type used only as a parameter, a return type, a local variable or a published event.
- **Completeness:** every class of the four layers appears in the one class diagram, with all its members, except UI widgets other than the game screen (C-11). The generator fails when a class is missing. An association across blocks appears as the attribute of its box (see *How the class diagram is organized*), so no relation of the model is lost.

## The class model as data

`class-model.json` holds one entry per class: `name`, `kind` (`class`, `interface`, `abstract`, `enum`, `sealed`), `stereotypes`, `layer`, `port` (`input`, `output` or null), `package`, `folder`, `scope` (`generic` or the variant id), `typeParameters` (name, bound, reason of the bound), `attributes` (name, type, visibility, `readOnly`, `static`, `derived`), `operations` (name, parameters, return type, visibility, `static`, `abstract`, kind), `literals` of an enum, `relations` (type, target, multiplicity, role, label, bindings), `patterns` (pattern and role), `traces` (requirement IDs, game rules, ADRs; † marks one not yet on `main`), `invariant` of a value object, `summary` and, only where it is not public, `constructorVisibility` (for example `package` for `Board`'s library-private constructor). The unnamed constructor of a value object is not stored: the generator derives it from the attributes that are neither static nor derived, in their order.

The three diagrams, their draw.io sources, the explorer and the generated sections of `docs/domain-model.md` come from this file, so the diagrams, the document and the data agree. Change the JSON first, then run `node tool/class-model/generate.mjs`; CI runs it with `--check` and fails when a generated file does not match the JSON.

## Conventions

- **One source, generated outputs.** Never edit a generated file by hand (the SVG, PNG, `.drawio` and explorer files, and the generated sections of `docs/domain-model.md`): edit `class-model.json` and regenerate. A pull request that changes a class, a layer boundary or an extension point regenerates the diagrams in the same pull request.
- **Tool.** The generator in `tool/class-model/` lays out the diagrams with the [Eclipse Layout Kernel](https://eclipse.dev/elk/) (elkjs, vendored in `tool/class-model/vendor/`, algorithm *Layered* with orthogonal routing) and draws them as SVG with its own UML 2.5 renderer (`uml.mjs`), shared with the explorer. `layout.mjs` holds the band layout and the routing between bands, `figures.mjs` the layers and extensibility diagrams, `drawio.mjs` the editable sources. Box sizes come from a table of Arial's character widths, so the output is the same on every machine.
- **Why draw.io for the sources.** A PlantUML source is laid out again by PlantUML each time it is rendered, so it could never reproduce the delivered image; a `.drawio` file keeps the positions and routes of the image and stays editable in a free tool.
- **Commands.** `npm install` once (it brings `@resvg/resvg-js`, which renders the PNG files), then `node tool/class-model/generate.mjs` writes every generated file; a PNG is rendered again only when its SVG changed. `node tool/class-model/generate.mjs --check` writes nothing and fails on any difference or model error (unknown relation target, wrong `«bind»` arity, a class missing from the diagram, an outward dependency, …). It needs no rasterizer: each PNG records the SHA-256 of the SVG it was rendered from, and the check compares that hash. The tests run with `node --test "tool/**/*.test.mjs"`.
- **Resolution.** The class diagram's PNG is at full scale (one SVG unit per pixel, member text at 11 px); the extensibility PNG at 1.25x. The SVG is the version to zoom and print.
