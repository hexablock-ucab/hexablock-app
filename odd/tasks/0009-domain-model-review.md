# 0009 — Client without value objects and review of the domain model

- **Status:** In progress
- **Owner:** Eduard Velasco
- **Branch / PR:** `feat/client-without-value-objects` (PR 1, paired with hexablock-api) · `feat/domain-model-review` (PR 2, stacked on PR 1)
- **Requirements:** C-05, C-11, C-12, C-17, C-19, C-20, C-21, C-22, C-27, C-31, C-32, FR-02, FR-06, FR-07, FR-11, FR-12, FR-14, FR-16, FR-18, FR-19, NFR-01, NFR-02, NFR-05, NFR-06
- **ADRs:** ADR-0003, ADR-0004, ADR-0006, ADR-0007, ADR-0010 (new), ADR-0011 (new)

## Objective

The client's rules and class model follow the decisions of 2026-12-01: no value objects, the game session and the full use cases in layer 2, the generator implementation in layer 3, the model aligned with the API contract and under 200 classes, with every finding MD-01 to MD-22 of the domain-model audit applied.

## Problem

The audit of 2026-12-01 found that the model of `main` (299 classes, 109 value objects) follows a rule the team has replaced, leaves layer 2 empty while a layer-3 adapter runs the game, misses use cases that §5.1 requires (next level, retry, leave, discard the saved game), draws no constructor for 128 classes and does not match the API contract (`openapi.yaml`). The decisions file of 2026-12-01 closes every open point.

## Scope

- In scope: `docs/requirements.md` (C-17, C-19a, C-32), ADR-0010, ADR-0011, `AGENTS.md`, `docs/diagrams/README.md`, `docs/game-rules.md`, the `architecture-reviewer` agent's question on the model, `docs/diagrams/class-model.json` and everything generated from it, `docs/domain-model.md`, `docs/EXTENSIBILITY.md`, the reason text of `tool/architecture-rules.json`.
- Out of scope: production code (none exists yet); the new diagram tool (another session builds it; this task regenerates with the current generator); the API's ADR and its half of the requirements pair.

## Specs

PR 1 (`feat/client-without-value-objects`):

- **S1** (C-17, C-19a, C-32): rows C-17 and C-32 of `docs/requirements.md` carry exactly the text of the decisions file of 2026-12-01; C-19 (a) has no parenthesis about value objects; the revision history has a 2026-12-01 row.
- **S2** (C-32, C-19f): ADR-0010 exists in status *Proposed*, justified only by requirements and design logic, and decides the cell type of Hexa Merge against the bound `TCell extends IMergeable<TCell>` (§3.1).
- **S3** (C-32): no rule in `AGENTS.md`, `docs/diagrams/README.md`, `docs/game-rules.md` or the `architecture-reviewer` agent asks for a value object in the client; ADR-0003 and ADR-0004 point to ADR-0010 for the sentence it replaces.

PR 2 (`feat/domain-model-review`):

- **S4** (C-32, MD-01): `class-model.json` has no class with the `«Value Object»` stereotype and no class whose only content is one primitive without behavior.
- **S5** (C-11, MD-03): every concrete class (not interface, not abstract, not enum) has at least one operation of kind `constructor` or `factory`, drawn with `«create»` and its parameters.
- **S6** (C-05, C-22, MD-02, MD-12, MD-22): `GameSession<TCell, TMove, TState>` lives in `hexablock_application`; the variant's intent translation and presentation (`IVariantPresenter`, one port because `GameSession` is its only client and uses both) and the state codec are output ports of layer 2; no class of layers 3 or 4 decides a game or application rule (the result with time, "higher version wins", the hidden board while paused).
- **S7** (§5.1, FR-06, FR-07, FR-16, FR-19, MD-04, MD-11, MD-13, MD-16): every item of §5.1 has a use case; next level, retry, new game, leave the game, discard the saved game at the end, continue and list games exist; starting a locked level is refused; each use case answers the three questions of the decisions file in `docs/domain-model.md`.
- **S8** (FR-11, FR-12, FR-14, NFR-06, MD-05): the account, progress, leaderboard and level ports have the shape of `hexablock-api/docs/openapi.yaml` on `main` (username at registration, password 12–128, sync per `gameId` returning the merged progress, levels since a stored cursor).
- **S9** (NFR-05, MD-08, MD-09, MD-10): `Mulberry32` lives in `hexablock_adapters` and implements `IRandomSource`, whose `seeded` and `atState` create new sources (Prototype; no separate factory); `docs/domain-model.md` gives a test vector (seed → first outputs) that a test of the app and the API's level format can share; ADR-0011 records the move.
- **S10** (MD-06, C-27): the model has fewer than 200 classes, and every element that §3.1, §3.3 (Strategy, Abstract Factory), §4.1 and §5.1 ask for is still present.
- **S11** (C-19, §1.5, §4.1): every variant binds `GameEngine` with a `«bind»` whose three arguments are concrete types (a class or enum of that variant, or a primitive allowed by ADR-0010, such as Fit's `int` piece id); every dimension of the table of §1.5 maps to a named extension point (table in `docs/domain-model.md`).
- **S12** (C-11): `node tool/class-model/generate.mjs --check` passes; `node --test "tool/**/*.test.mjs"` passes; the PNG and SVG files are rendered from the regenerated `.puml` files.
- **S13** (C-12, NFR-01): `docs/EXTENSIBILITY.md` names only classes of the model, with their final names, and lists what a fifth variant creates and what it does not touch.
- **S14** (MD-07 to MD-22): each finding has a row in the traceability table of PR 2 with the change that resolves it.

## Allowed edit surfaces

- PR 1: `docs/requirements.md`, `docs/adr/0010-client-without-value-objects.md`, `docs/adr/0003-clean-architecture-as-dart-packages.md` (status line), `docs/adr/0004-grid-topology-extension-point.md` (status line), `AGENTS.md`, `docs/diagrams/README.md`, `docs/game-rules.md`, `.claude/agents/architecture-reviewer.md`, `odd/tasks/0009-domain-model-review.md`, `AI_USAGE.md`.
- PR 2: `docs/diagrams/class-model.json`, `docs/diagrams/class-diagram*.{puml,png,svg}`, `docs/diagrams/class-explorer.html`, `docs/domain-model.md`, `docs/EXTENSIBILITY.md`, `docs/game-rules.md`, `tool/class-model/generate.test.mjs` (test of the removed `Score`), `docs/adr/0011-seeded-generator-as-an-adapter.md`, `docs/adr/0003-clean-architecture-as-dart-packages.md` (status line), `AGENTS.md` (generator rule), `tool/architecture-rules.json` (reason text only), `odd/tasks/0009-domain-model-review.md`, `AI_USAGE.md`.

## Tasks

- [ ] **T1** (S1–S3) PR 1: requirements, ADR-0010, rules.
- [ ] **T2** (S4, S5, S10) Remove the value objects and the wrappers; prune; store every constructor.
- [ ] **T3** (S6, S7) Move the session to layer 2; review every use case with the three questions; add the missing ones.
- [ ] **T4** (S8) Align the ports with `openapi.yaml`.
- [ ] **T5** (S9) Move `Mulberry32` to layer 3; ADR-0011; test vector.
- [ ] **T6** (S11) Check every «bind» and the §1.5 extension-point table.
- [ ] **T7** (S12) Regenerate the views, the document and the explorer; render PNG and SVG.
- [ ] **T8** (S13) Rewrite `docs/EXTENSIBILITY.md`.
- [ ] **T9** `architecture-reviewer` and `odd-verify`; fix what they find.
- [ ] **T10** `log-ai-usage`; open both PRs without merging.

## Verification

```bash
node tool/class-model/generate.mjs --check
node --test "tool/**/*.test.mjs"
node tool/check-architecture.mjs
node -e "const j=require('./docs/diagrams/class-model.json');const c=j.classes;console.log(c.length, c.filter(x=>x.stereotypes.includes('Value Object')).length, c.filter(x=>x.kind==='class'&&!x.operations.some(o=>o.kind==='constructor'||o.kind==='factory')).map(x=>x.name))"
```

| Spec | Evidence | Verdict |
|---|---|---|
| S1 | | |

## Open questions

None at the start: the decisions file of 2026-12-01 closes them. Contradictions found during the work are logged below.

## Next step

Review PR 1 and accept ADR-0010; then review PR 2 starting with the use-case table of `docs/domain-model.md`.

## Log

- 2026-12-01 — Eduard (prompt): "Lee W/docs/auditoria/2026-12-01-decisiones-eduard.md (manda sobre todo lo demás de esta noche) y W/docs/auditoria/2026-12-01-modelo-dominio.md completo. W = ../hexablock-workspace. Del enunciado (W/context/proyecto/ENUNCIADO_HexaBlockSuite_v1.0.md) lee §1 tabla de variantes, §3.1–3.3, §4 y §5.1. Para fundamentar los casos de uso, lee Martin, Clean Architecture, cap. 20 y 22 (ver W/library/README.md); solo esos capítulos.

  Tarea, en dos PR de esta repo:
  1. PR corto `feat/client-without-value-objects` (par con la api, mismo slug): cambia C-17, C-19(a) y C-32 en docs/requirements.md con el texto EXACTO de las decisiones (la api pone el mismo texto) y añade ADR-0010 "Model the client without value objects" en estado Proposed, justificado solo con lógica de diseño y requisitos (nunca citar al profesor ni a personas). El ADR resuelve también el tipo de celda de Hexa Merge frente a la restricción IMergeable (ver la nota del archivo de decisiones). Actualiza las reglas de AGENTS.md y docs/diagrams/README.md que hablen de value objects.
  2. PR `feat/domain-model-review`: aplica al modelo (class-model.json, domain-model.md, game-rules.md si toca, EXTENSIBILITY.md) TODAS las decisiones y TODOS los hallazgos MD-01 a MD-22: quitar los value objects, GameSession en la capa 2, constructores «create» en todas las clases, casos de uso que faltan, alinear con ../hexablock-api/docs/openapi.yaml (MD-05), Mulberry32 a hexablock_adapters, vector de prueba del generador (MD-10), poda a menos de 200 clases sin perder nada que pida el enunciado. Revisa cada caso de uso con las tres preguntas del archivo de decisiones y corrige los que hagan de más o de menos. Verifica que cada variante instancie el motor con «bind» concreto y que cada dimensión de la tabla §1 tenga su punto de extensión. Regenera los diagramas con el generador actual (la herramienta nueva la hace otra sesión). Reescribe EXTENSIBILITY.md con los nombres finales.

  Reglas: UML 2.5 y las reglas del repo; cada decisión con requisito o lógica. Si encuentras algo que contradice las decisiones, para y explícalo con opciones y recomendación. Abre los dos PR sin fusionar, con la tabla de trazabilidad hallazgo → cambio. Al terminar, resumen corto: qué cambió, qué quedó abierto y qué debe revisar Eduard primero."
- 2026-12-01 — Claude: the specs follow the decisions file and the prompt, which leave nothing open; implementation starts without a separate approval round, and Eduard reviews the specs in PR 1.
- 2026-12-01 — Claude: ADR-0001 says an accepted ADR is changed only by a new ADR. ADR-0010 supersedes the value-object sentences of ADR-0003 and ADR-0004; moving `Mulberry32` (decision 4) changes another sentence of ADR-0003, so PR 2 adds ADR-0011 (Proposed) for it instead of editing ADR-0003.
- 2026-12-01 — Claude: the cell type of Hexa Merge is `NumberTile implements IMergeable<NumberTile>` (ADR-0010 §Decision 5): Dart's `int` cannot carry the bound, and an injected merge strategy would drop the bounded generic that §3.1 and C-19f cite.
- 2026-12-01 — Claude: PR 1 opened as #29. PR 2 branch `feat/domain-model-review` stacked on it.
- 2026-12-01 — Eduard (during the session): "no me pidas mas permiso apruebo todo, digo que si a todo".
- 2026-12-01 — Claude, design decisions of PR 2 (each traced in `docs/domain-model.md` and the PR table):
  - Lines' `TCell` is `enum TileColor`: the API level schema fixes the palette (`$defs/color`), so an enum follows the contract and is the "Color" of §1.5.
  - `IIntentTranslator` and `ISessionPresenter` merged into one layer-2 output port `IVariantPresenter`: `GameSession` is the only client and uses both (ISP holds).
  - `IRandomSourceFactory` and `Mulberry32Factory` replaced by `IRandomSource.seeded` / `atState` (GoF Prototype), which also gives §3.3 a creational pattern with a real use.
  - `ISeedSource` removed: new sessions take a seed from the injected `Clock` (tests fix it; NFR-05 holds).
  - Per-variant cell painters replaced by one `IBoardRenderer` per topology drawing the neutral `CellView` (the presenters already decide fills and labels).
  - `SaveProgressUseCase` folded into `ApplyMoveUseCase`: deciding when to record a result is an application rule and was taken in layer 3.
  - Data-only groups became records (validation answer, resolution, slide and line results, draws, prepared game, effects, stat lines, downloaded level), which brought the model to 199 classes.
- 2026-12-01 — Claude: rendering the PNG/SVG needs PlantUML; downloading the jar was denied by the session's permission classifier, so the images stay stale and are listed as open in PR 2.
- 2026-12-01 — Claude: `tool/sync-levels.test.mjs` fails on Windows on `main` too (path separator); out of scope, reported in both PRs.
- 2026-12-01 — odd-verify (S4–S13): S4, S5 pass; S6, S9, S11 partial only against the spec wording written before the design decisions above (spec text updated to the decided design); S7, S8, S10, S13 pass on what it probed, with some items not probed; S12 blocker: `tool/class-model/generate.test.mjs` asserted the removed `Score` value object. Fixed: the test now asserts stored constructors on the real model (`Board`, `GameEngine`, `LinesState.start`) and keeps the value-object derivation on an inline fixture; 7 of 7 pass. Test vector reproduced independently.
- 2026-12-01 — architecture-reviewer: request changes, six blockers, architecture holds. Applied: (1) operations returning records were mis-parsed by the model's build script (21 operations, and `GameAssembler.newGame` read as a constructor); fixed and regenerated; (2) the screen listener is passed to `start`/`continueLast`/`retry`/`nextLevel` as an output boundary, so `GameSessionService` has no circular construction; (3) those use cases answer a `SessionView`, never the `PlayableSession`, so every move goes through `ApplyMoveUseCase`; (4) FIT-6 is decided in the domain (`CapabilitySet.hidesBoardWhilePaused`, set by `HexaFitFactory`); (5) `IProgressModel.resultOf` answers null for a lost level, so it is neither saved nor unlocks the next (SORT-7, LEVEL-1); (6) pausing saves a game in progress (FR-16), `ContinueGameUseCase.lastPlayed` feeds the home card, `IResumableVariant` folded into `VariantModule.resumeSession(...)?` (198 classes). Also applied: `IBoardRenderer.paintPiece`, `CellView.marks`, modules hold the ports, `LeaderboardService.pageSize` injected, `SignInUseCase.currentSession`, the clock rule in `AGENTS.md`, ADR-0010 names, the "time limit" row removed from EXTENSIBILITY, and `Random(` / `DateTime.now(` forbidden in the use cases (`tool/architecture-rules.json`). The reviewer kept `GameSessionService` as one interactor. Left as advice: `PlayerIntent` sealed (a new gesture edits layer 2, written in EXTENSIBILITY), no connectivity port yet, event fields beyond kind and cells unread.
- 2026-12-02 — Eduard (prompt): "W = ../hexablock-workspace. Lee W/docs/auditoria/2026-12-01-correcciones-diagramas.md completo (manda sobre todo lo demás). Trabaja en la rama feat/domain-model-review (PR #30). Esta es la primera pasada; después otra sesión aplicará la auditoría exhaustiva W/docs/auditoria/2026-12-02-auditoria-modelo.md.
  Primero implementa la decisión 20: el chequeo automático del modelo en el generador (--check, en CI). Después corrige el modelo (docs/diagrams/class-model.json y lo que lo describe) hasta que pase, aplicando las decisiones 1, 2, 3, 5, 7 y 13 a 20:
  - atributos private, ningún readOnly ni atributo derivado;
  - interfaces solo con operaciones;
  - consultas con nombre del negocio, solo donde otra clase las usa;
  - asociaciones en vez de dependencias;
  - sin ? ni [0..1];
  - constructores sin «create»;
  - sin el estereotipo «Entity»;
  - ninguna clase vacía ni anémica, con una tabla en el PR de las 39 clases solo-datos y el destino de cada una;
  - Commands con execute y undo.
  Corrige también sourceOfTruth, que todavía menciona .puml. Cambia toda regla que diga lo contrario en AGENTS.md, docs/domain-model.md y docs/requirements.md. Si cambias requirements.md, haz el mismo cambio en la rama feat/client-without-value-objects de la api, y comprueba que los dos quedan idénticos y que app #29 y api #29 se enlazan. CI en verde y tabla decisión → cambio en la descripción del PR. Si algo contradice las decisiones, para y explícalo con opciones y recomendación. No fusiones. Resumen corto."
- 2026-12-02 — Claude: decision 20 implemented first, test first: `modelViolations` in `tool/class-model/generate.mjs` (22 tests in `tool/class-model/rules.test.mjs`), wired into `--check`, which CI already runs. On the model of 2026-12-01 it found 435 `readOnly`, 261 public attributes, 175 `?` or `[0..1]`, 138 dependencies, 40 data-only classes without an explaining stereotype, 14 derived attributes, 9 interfaces with attributes, 6 empty classes, 3 `«Entity»` and 1 unused type parameter.
- 2026-12-02 — Claude, design choices where decision 17 leaves two options (each in the PR table):
  - No move claims Command: undo is the Memento of FR-45 and FR-66. `LinesMove`, `SortMove` and `MergeMove` become records; their checks are in each variant's `validate`. Fit's three moves cannot be one record without meaningless fields, so `FitMove` keeps its subclasses and receives its behavior (`validate`, `applyTo`); `HexaFitRules` delegates and loses its switch.
  - `PlayerIntent` (empty sealed root) and its five data subclasses become one `«Request Model»` with a `Gesture` enum and a named constructor per gesture, the same shape as `Credentials`. Request models count as legitimate data, like the response models: Martin, ch. 22 names both.
  - `GameResult`, `SavedGame`, `ProgressRecord` and `Preferences` become records (`records` list of the model, generated table in `docs/domain-model.md` §14.1). `CapabilitySet` receives its behavior (`undo()`, `redo()`, `canUndo()`, `isTimed()`, `elapsedSeconds()`), so no caller checks for an absent capability.
  - Event subclasses keep only what becomes `cells`; each answers `kind()`. `TilesMerged` now carries cells, so `SlideMergeRule.slide` answers the merged tiles keyed by cell.
  - `GameSummary` gains `rulesKey`, the only reader of `VariantModule.rulesKey()` (FR-17). `IVariantPresenter` loses the unused `TCell`.
  - `docs/requirements.md` states none of the changed rules (C-11 asks for no dependency arrow and C-32 is unchanged), so it is not edited and the API needs no change.
- 2026-12-02 — Claude: result 187 classes and 7 named records; `generate.mjs --check` passes with no model error; 29 class-model tests pass; `tool/sync-levels.test.mjs` still fails on Windows only, as on the base branch. The images are still not rendered (PR #31 replaces PlantUML). The exhaustive audit (`2026-12-02-auditoria-modelo.md`) is the next session's.
- 2026-12-02 — Eduard (prompt, pass C2): "W = ../hexablock-workspace. Rama feat/domain-model-review (PR #30). Primero git pull. Si app #29 ya está fusionado en main, haz merge de origin/main en tu rama y resuelve los conflictos. Lee completos, en este orden de prioridad: W/docs/auditoria/2026-12-02-decisiones-eduard.md (resuelve D-1 a D-8 de la auditoría y las decisiones de la sesión C; manda sobre lo demás), W/docs/auditoria/2026-12-01-correcciones-diagramas.md, W/docs/auditoria/2026-12-02-auditoria-modelo.md y la sección 4 (M1–M13) de W/docs/auditoria/2026-12-02-estado-prs.md. La auditoría se hizo sobre el commit 49f9475, antes de la pasada C. Para cada hallazgo y cada punto M1–M13: márcalo como hecho si C ya lo resolvió, aplícalo, o recházalo justificándolo con requisito, enunciado o libro. Amplía generate.mjs --check con toda regla nueva que un programa pueda comprobar (por ejemplo: excepciones como {exception} y sin línea, las exenciones de D-1 y D-6, una clase por caso de uso con execute, ningún objeto de dominio en un modelo de respuesta). Aplica D-4 con un ADR que enmienda ADR-0007, y D-5 también en AGENTS.md §4. Si cambias docs/requirements.md, el mismo cambio va en una rama nueva de hexablock-api, docs/model-review, con su PR enlazado a app #30 (feat/client-without-value-objects ya está fusionada); comprueba que los dos archivos quedan idénticos. CI en verde. En la descripción del PR: tabla hallazgo → cambio o rechazo justificado, y la lista de lo que cambia para el código de app #32 y #33. No fusiones. Si algo contradice las decisiones, para y explícalo con opciones y recomendación. Resumen corto con lo que Eduard debe revisar primero."
- 2026-12-02 — Eduard (during pass C2): "Dos correcciones y tres puntos más para esta pasada: 1. W/docs/auditoria/2026-12-02-decisiones-eduard.md cambió (commit 3789aa3): Template Method no se usa ni se reclama. Los patrones de comportamiento son Strategy, Observer, State y Memento. Si ya lo escribiste en algún documento, quítalo. 2. Lee W/docs/auditoria/2026-12-02-auditoria-entregables.md y aplica lo que toca a app #30: EXTENSIBILITY.md: la cantidad real de clases, sin "no code yet", sin enlaces a .puml, y P-1 (cada variante entrega sus estadísticas como pares clave → valor que el núcleo no interpreta, para que una variante nueva no toque GameOutcome); en docs/domain-model.md, una tabla que traduce cada nombre del enunciado (HexBoard, HexCoord, …) al nuestro; la leyenda "course convention", que no existe en las notas de clase. 3. ADR-0010 pasa a Accepted, porque AGENTS.md ya lo aplica. Lo demás de esa auditoría no es tuyo: no lo toques."
- 2026-12-02 — Claude: `main` (app #29) merged into the branch; the six conflicts kept the branch's text, which is the later version of the same files.
- 2026-12-02 — Claude: 24 rules added to `modelViolations`, test first (24 red, then 49 green). Two rules were corrected after they flagged what the decisions allow: a class named only in a signature is not isolated (D-1 c), and a record field name is not a type.
- 2026-12-02 — Claude, choices where a decision or finding leaves two options (each in the PR table): no `IBuilder<T>` (no director drives two builders; `AGENTS.md` §3), Prototype claim dropped (AM-90, recommended option), `CellView.marks` kept (NFR-01), leaderboard totals keep one name per column (the screen shows one column), a locked level refused with `InvalidValueError` (check LEVEL-1) instead of a new error class, gateways map their own resource and only shared formats keep a mapper (AM-81), the 401 of the sync as `SyncAnswer.authorized` instead of an exception, `ProgressOwner` as a class with a guest and an account constructor (M10), a `SyncController` of layer 3 for FR-15, the phone language passed to `GetPreferencesUseCase` as configuration (P2).
- 2026-12-02 — Claude: D-5 raises the model to 229 classes, above the indicative target of 200 of MD-06; the decision of 2026-12-02 rules (one class per use case and its port: 40 classes where there were 20).
- 2026-12-02 — Claude: `docs/requirements.md` needs no change (no requirement states a rule this pass changes), so no API pull request. P-1 changes the shape of the progress the contract carries: the API side (a map of statistics in `openapi.yaml`) is a separate pair of pull requests, as the deliverables audit says.
- 2026-12-02 — Claude: result 229 classes, 21 named records, 11 external types; `generate.mjs --check` passes; `node --test "tool/**/*.test.mjs"` 59 of 60 (`sync-levels` on Windows only, as before); `flutter analyze` clean. The PNG and SVG are still not rendered (PR #31).
