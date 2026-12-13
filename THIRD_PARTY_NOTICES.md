# Third-Party Notices and Credits

The team cites every source of code, algorithms, assets and tools that it did not write. The app shows the assets it ships and the references of its algorithms in Settings → Credits (`app/lib/settings/credits_screen.dart`), and Flutter's license page lists the open-source packages. Code adapted from a source also carries an `// Adapted from: <title>, <url>` comment where it is used.

## Algorithms and references

| Source | Used for | Where |
|---|---|---|
| Red Blob Games, *Hexagonal Grids* — https://www.redblobgames.com/grids/hexagons/ | Axial coordinates, neighbors, rotation and lines on hex grids (reference for algorithms) | [`hex_topology.dart`](packages/hexablock_engine/lib/src/core/geometry/hex_topology.dart) (axial directions, neighbors, rotation and rows), with an `// Adapted from:` comment |
| Red Blob Games, *Introduction to the A\* Algorithm* (breadth-first search) — https://www.redblobgames.com/pathfinding/a-star/introduction.html | Step distance between the cells of a piece over any grid topology, to find the cell a piece is dropped by | `packages/hexablock_adapters/lib/src/variants/drop_anchor.dart` |
| Tommy Ettinger, *Mulberry32* (2017, public domain, CC0) — https://gist.github.com/tommyettinger/46a874533244883189143505d203312c | The seeded random generator of the domain (NFR-05) | `docs/domain-model.md` §9; `packages/hexablock_adapters/lib/src/random/mulberry32.dart` |

## Binaries in the repository (web preview only)

| File | Source | License |
|---|---|---|
| `app/web/sqlite3.wasm` | [sqlite3.dart](https://github.com/simolus3/sqlite3.dart) release of the version in `app/web/sqlite-web.json`, Simon Binder: [SQLite](https://sqlite.org) compiled to WebAssembly | MIT (the package); SQLite is public domain |
| `app/web/drift_worker.js` | [drift](https://github.com/simolus3/drift) release of the version in `app/web/sqlite-web.json`, Simon Binder | MIT |

## Development tools (not shipped in the app)

| Tool | License | Used for |
|---|---|---|
| [commitlint](https://commitlint.js.org) | MIT | Checks commit messages (Conventional Commits) |
| [lefthook](https://github.com/evilmartians/lefthook) | MIT | Git hooks |
| [actions/checkout](https://github.com/actions/checkout), [actions/setup-node](https://github.com/actions/setup-node) | MIT | CI |
| [subosito/flutter-action](https://github.com/subosito/flutter-action) | MIT | Installs Flutter in CI |
| [actions/upload-artifact](https://github.com/actions/upload-artifact) | MIT | Publishes the unsigned IPA |
| [wagoid/commitlint-github-action](https://github.com/wagoid/commitlint-github-action) | MIT | Checks commit messages in CI |
| [amannn/action-semantic-pull-request](https://github.com/amannn/action-semantic-pull-request) | MIT | Checks pull request titles in CI |
| [elkjs](https://github.com/kieler/elkjs) 0.12.2 (Eclipse Layout Kernel), Kiel University and contributors | EPL-2.0 (the file is kept unchanged in `tool/class-model/vendor/elk.bundled.js`) | Lays out the diagrams in `docs/diagrams/` |
| [resvg-js](https://github.com/thx/resvg-js) 2.6 | MPL-2.0 | Renders the SVG diagrams to PNG (development dependency) |
| [analyzer](https://pub.dev/packages/analyzer) 13, the Dart project authors | BSD-3-Clause | Reads the Dart code in `tool/model_check` (a tool, not part of the app) |
| [draw.io](https://www.drawio.com) (diagrams.net), JGraph | Apache-2.0 (the tool only; the files are ours) | Opens and edits the `.drawio` sources in `docs/diagrams/` |
| [json_schema](https://pub.dev/packages/json_schema) 5.2.2, Workiva Inc. | Boost Software License (Workiva header; Apache-style text) and MIT notice of JSON-Schema-Test-Suite | Direct dev dependency in `hexablock_adapters`; validates HTTP gateway payloads, parameters and contract examples against OpenAPI 3.1 JSON Schema 2020-12 (C-26) |
| [yaml](https://pub.dev/packages/yaml) 3.1.4, the Dart project authors | MIT | Direct dev dependency in `hexablock_adapters`; parses `packages/hexablock_adapters/test/contract/openapi.yaml` in contract tests |
| [quiver](https://pub.dev/packages/quiver) 3.2.2, Google | Apache-2.0 | Transitive dev dependency of `json_schema` |
| [rfc_6901](https://pub.dev/packages/rfc_6901) 0.2.1 | MIT | Transitive dev dependency of `json_schema` (JSON Pointer resolution) |
| [uri](https://pub.dev/packages/uri) 1.0.0, the Dart project authors | BSD-3-Clause | Transitive dev dependency of `json_schema` (URI template/resolution) |

## Assets

| Asset | Author | License | Where |
|---|---|---|---|
| [Geist](https://vercel.com/font) (`Geist-Regular.ttf` 400, `Geist-SemiBold.ttf` 600, license in `OFL-Geist.txt`) | The Geist Project Authors (Vercel) | SIL Open Font License 1.1 | `app/assets/fonts/` (app UI font, registered in `LicenseRegistry`) |
| [Fredoka](https://fonts.google.com/specimen/Fredoka) (latin subset, weights 500–700, via [Fontsource](https://fontsource.org)) | The Fredoka Project Authors | SIL Open Font License 1.1 | `docs/ui/src/fonts/` (earlier UI mockups) |
| [Nunito](https://fonts.google.com/specimen/Nunito) (latin subset, weights 600–800, via [Fontsource](https://fontsource.org)) | The Nunito Project Authors | SIL Open Font License 1.1 | `docs/ui/src/fonts/` (earlier UI mockups) |
| [Interface Sounds](https://kenney.nl/assets/interface-sounds): 3 effects (`click_002`, `toggle_001`, `tick_002`), with only their level changed in the app | Kenney (www.kenney.nl) | CC0 1.0 (public domain; crediting is optional, done here) | `docs/ui/audio/` (the originals); `app/assets/audio/` |
