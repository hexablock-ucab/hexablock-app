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
- **S6** (C-05, C-22, MD-02, MD-12, MD-22): `GameSession<TCell, TMove, TState>` lives in `hexablock_application`; the intent translator, the session presenter and the state codec are output ports of layer 2; no class of layers 3 or 4 decides a game or application rule (the result with time, "higher version wins", the hidden board while paused).
- **S7** (§5.1, FR-06, FR-07, FR-16, FR-19, MD-04, MD-11, MD-13, MD-16): every item of §5.1 has a use case; next level, retry, new game, leave the game, discard the saved game at the end, continue and list games exist; starting a locked level is refused; each use case answers the three questions of the decisions file in `docs/domain-model.md`.
- **S8** (FR-11, FR-12, FR-14, NFR-06, MD-05): the account, progress, leaderboard and level ports have the shape of `hexablock-api/docs/openapi.yaml` on `main` (username at registration, password 12–128, sync per `gameId` returning the merged progress, levels since a stored cursor).
- **S9** (NFR-05, MD-08, MD-09, MD-10): `Mulberry32` and its factory live in `hexablock_adapters` and implement `IRandomSource` and `IRandomSourceFactory`; `docs/domain-model.md` gives a test vector (seed → first outputs) that a test of the app and the API's level format can share; ADR-0011 records the move.
- **S10** (MD-06, C-27): the model has fewer than 200 classes, and every element that §3.1, §3.3 (Strategy, Abstract Factory), §4.1 and §5.1 ask for is still present.
- **S11** (C-19, §1.5, §4.1): every variant binds `GameEngine` with a `«bind»` whose three arguments are concrete classes of that variant; every dimension of the table of §1.5 maps to a named extension point (table in `docs/domain-model.md`).
- **S12** (C-11): `node tool/class-model/generate.mjs --check` passes; `node --test "tool/**/*.test.mjs"` passes; the PNG and SVG files are rendered from the regenerated `.puml` files.
- **S13** (C-12, NFR-01): `docs/EXTENSIBILITY.md` names only classes of the model, with their final names, and lists what a fifth variant creates and what it does not touch.
- **S14** (MD-07 to MD-22): each finding has a row in the traceability table of PR 2 with the change that resolves it.

## Allowed edit surfaces

- PR 1: `docs/requirements.md`, `docs/adr/0010-client-without-value-objects.md`, `docs/adr/0003-clean-architecture-as-dart-packages.md` (status line), `docs/adr/0004-grid-topology-extension-point.md` (status line), `AGENTS.md`, `docs/diagrams/README.md`, `docs/game-rules.md`, `.claude/agents/architecture-reviewer.md`, `odd/tasks/0009-domain-model-review.md`, `AI_USAGE.md`.
- PR 2: `docs/diagrams/class-model.json`, `docs/diagrams/class-diagram*.{puml,png,svg}`, `docs/diagrams/class-explorer.html`, `docs/domain-model.md`, `docs/EXTENSIBILITY.md`, `docs/game-rules.md`, `docs/adr/0011-seeded-generator-as-an-adapter.md`, `docs/adr/0003-clean-architecture-as-dart-packages.md` (status line), `AGENTS.md` (generator rule), `tool/architecture-rules.json` (reason text only), `odd/tasks/0009-domain-model-review.md`, `AI_USAGE.md`.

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
