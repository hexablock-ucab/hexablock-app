# 0010 — Diagram renderer: one UML class diagram, layers, extensibility and explorer from the class model

- **Status:** Verifying
- **Owner:** Eduard
- **Branch / PR:** `feat/diagram-renderer` · PR #31
- **Requirements:** C-11 (a, b, c), C-12, C-05, C-31, NFR-02
- **ADRs:** ADR-0003 (one package per layer), ADR-0004 (grid topology extension point)

## Objective

Generate, from `docs/diagrams/class-model.json`, the three mandatory diagrams of assignment §4 as high-resolution images with editable sources, and an interactive explorer that draws the same UML boxes.

## Problem

The workspace audit of 2026-12-01 (diagrams) found that the 14 PlantUML views split a design the assignment asks to show as one class diagram (C-11a), that Smetana's layout gives large boxes and many crossings, that the Cytoscape explorer is not UML (names only, no UML arrows) and that two drawing engines read the JSON separately. Eduard's decision 7 of 2026-12-01: free choice of tool, the result rules (legible, full UML 2.5, no unnecessary crossings), an image plus an editable source, generated from the JSON; ELK recommended.

## Scope

- In scope: the generator in `tool/class-model/`; the class diagram (SVG, PNG, draw.io); the layers diagram with the tests as a green outer ring (§4.2); the extensibility diagram (§4.3); the new explorer; `docs/diagrams/README.md` (rule changed on purpose); README embeds; notices.
- Out of scope: the content of `class-model.json` (another session is changing it); the API's diagrams (D8–D10).

## Specs

- **S1** (C-11a): one class diagram holds every class of the model in a full UML 2.5 box: stereotypes, attributes with visibility, type and `{readOnly}`, operations with signature, every declared constructor with «create», static underlined, abstract in italics, template parameters with bounds `T > Bound` in the dashed box. The generator fails when a class is missing.
- **S2** (C-11a): the layer of each class is shown by a band per layer and by the color and mark of the legend; a legend explains layers, relations and notation.
- **S3** (C-11a): relations use UML notation: hollow triangle (solid generalization, dashed realization), open arrow (association), hollow and filled diamonds, dashed dependency with «use»/«create»/«send», «bind» with its arguments. GoF patterns appear as a note attached to each class.
- **S4** (C-11a, legibility): lines are orthogonal, never cross a box and end on the class box; every line between bands points up (Dependency Rule); lines between two bands do not cross each other in the gap.
- **S5** (C-11): every diagram has a high-resolution PNG, an SVG and an editable `.drawio` source with the same positions.
- **S6** (C-11b): the layers diagram shows four concentric layers plus tests as a green outer ring, the folders of each layer, dependency arrows to the center, a legend, and the ports with the adapters that meet them.
- **S7** (C-11c, C-12): the extensibility diagram shows the engine in the center with the extension points computed from the model, the four variants with the class that fills each point, and a fifth variant.
- **S8** (C-11): the explorer is one offline HTML file with the same boxes, highlights a class with its relations on click, filters by layer, variant and pattern, and lays out again what a filter leaves.
- **S9**: `generate.mjs --check` fails when any generated file, PNG included, differs from the JSON; it needs no rasterizer.

### Revision of 2026-12-11

The decisions on UML notation taken after the first review replace parts of S1, S3 and S6:

- **S1:** constructors without «create» and without return type; every attribute private and without `{readOnly}`; `: void` shown; only the names of the type parameters in the dashed box, their bounds in the legend.
- **S3:** no dependency arrows; the diamond alone on the side of the whole; the GoF pattern as a badge under the class name; `«bind» <TCell = …>`.
- **S4:** the generator fails when a line crosses a box or a label covers one.
- **S6:** the rings show the main classes by name, with stereotype, and each port with its main client or adapter.
- **S7:** every extension point has a number, and each variant lists the class that fills it; a test compares the points with `docs/EXTENSIBILITY.md`.
- **S8:** withdrawn. The explorer is not delivered: assignment §4 asks for one high-resolution image and one editable source per diagram.
- **S10** (C-11b): every box of the layers diagram has at least one line, and the generator fails when one has none.
- **S11** (C-11a): the PNG of the class diagram weighs less than 5 MB and its text can be read at 100 %.

## Allowed edit surfaces

- `tool/class-model/**`, `package.json`
- `docs/diagrams/**` except `class-model.json`
- `docs/domain-model.md` (the source-of-truth sentence only), `README.md`, `THIRD_PARTY_NOTICES.md`, `AGENTS.md` (§9 command comment), `AI_USAGE.md`, this file

## Tasks

- [x] **T1** (S1–S4) `uml.mjs` (boxes, relations, whole diagram) and `layout.mjs` (bands, ports, gutter tracks) with ELK.
- [x] **T2** (S6, S7) `figures.mjs`: layers and extensibility diagrams.
- [x] **T3** (S5) `drawio.mjs`; PNG through resvg with the SVG hash inside.
- [x] **T4** (S8) new explorer template; remove Cytoscape.
- [x] **T5** (S9) rewrite `generate.mjs` and its tests; remove the 14 PlantUML views.
- [x] **T6** Update `docs/diagrams/README.md`, README, notices, AGENTS §9.
- [x] **T7** `log-ai-usage` entry.

## Verification

```bash
node tool/class-model/generate.mjs --check
node --test "tool/**/*.test.mjs"
node tool/check-test-names.mjs
node tool/check-architecture.mjs
```

| Spec | Evidence | Verdict |
|---|---|---|
| S1 | `--check` passes (no class missing); tests `should_draw_every_constructor_with_create_when_the_class_declares_it`, `should_write_the_uml_bound_in_the_template_box_when_a_type_parameter_has_one` | Pass |
| S2 | test `should_include_the_title_and_legend_when_rendering_the_whole_diagram`; PNG inspected | Pass |
| S3 | test `should_attach_a_note_with_the_pattern_when_the_class_takes_part_in_one`; markers per relation in `uml.mjs`; PNG crops inspected | Pass |
| S4 | test `should_point_every_line_between_bands_up_and_end_on_its_boxes_when_laid_out`; crossings on the current model: 2,720 with one ELK graph, 1,111 with bands and ports, 0 of them in the gaps between bands | Pass (crossings inside the domain band remain, see Open questions) |
| S5 | three `.svg`, `.png`, `.drawio`; draw.io files parsed as XML, 0 duplicate ids, 0 dangling references | Pass (not opened in the draw.io app in this session) |
| S6 | test `should_draw_the_rings_ports_and_tests_when_building_the_layers_diagram`; PNG inspected | Pass |
| S7 | tests `should_list_the_extension_points_when_a_variant_realizes_a_generic_class`, `should_put_the_variant_and_a_fifth_variant_around_the_engine_when_building_the_extensibility_diagram`; the computed points match `docs/EXTENSIBILITY.md` | Pass |
| S8 | headless Brave: loads in 0.4 s, 0 console errors; selection highlights 23 elements for `GameEngine`; filters (layers, Hexa Sort only, State only), neighbours view and "every association as a line" (5 s) lay out again | Pass |
| S9 | test `should_report_the_class_diagram_as_different_when_the_json_changes` (SVG, draw.io and PNG reported) | Pass |

Evidence of the revision (2026-12-11, model of 254 classes):

| Spec | Evidence | Verdict |
|---|---|---|
| S1 | tests `should_draw_a_constructor_without_create_or_return_type_when_the_class_declares_it`, `should_show_void_and_its_own_type_parameters_when_an_operation_has_them`, `should_write_only_the_names_in_the_template_box_and_the_bound_in_the_legend_when_a_type_parameter_has_one` | Pass |
| S3 | tests `should_put_a_badge_with_the_pattern_under_the_name_when_the_class_takes_part_in_one`, `should_draw_the_diamond_only_when_the_relation_is_an_aggregation_or_a_composition`, `should_write_the_bindings_with_an_equals_sign_when_a_class_binds_a_template` | Pass |
| S4 | `--check`: 0 lines through boxes, 0 labels over boxes; 1,467 crossings (1,999 with the first version on the same model); test `should_report_a_line_through_a_box_when_a_class_sits_on_its_way` | Pass |
| S6 | tests `should_draw_rings_ports_and_tests_without_crossing_a_box_when_building_the_layers_diagram`, `should_report_an_error_when_the_layers_diagram_names_a_class_the_model_does_not_have` | Pass |
| S7 | tests `should_number_every_extension_point_around_the_engine_when_building_the_extensibility_diagram`, `should_name_every_extension_point_of_the_diagram_when_reading_the_extensibility_guide` | Pass |
| S8 | withdrawn; the explorer and its template are removed | — |
| S10 | tests `should_report_a_box_when_no_line_of_the_figure_starts_or_ends_in_it`, `should_report_an_error_when_a_class_of_the_layers_diagram_loses_its_only_line`; `--check` passes | Pass |
| S11 | 2.4 MB (8.0 MB before) at the same 12,561 × 13,090 pixels; no channel of a pixel moves more than 46 of 255, and 0.01 % move more than 16; zones read at 100 % | Pass |

## Open questions

- None. The crossings that remain are in the domain band, where the four variants point at the same extension points.

## Next step

Review and merge the pull request.

## Log

- 2026-12-01 14:20 — Eduard (prompt): "PRIMERO, antes de leer o tocar nada: entra en un git worktree aislado llamado `diagramas` (herramienta EnterWorktree; si no está, `git worktree add ../hexablock-app-diagramas` y trabaja solo ahí). Otras sesiones trabajan a la vez en este repo: nunca cambies de rama ni edites archivos fuera de tu worktree. Desde el worktree, W sigue siendo C:/Users/Usuario/Documents/Proyectos/hexablock/hexablock-workspace. Lee W/docs/auditoria/2026-12-01-diagramas.md y W/docs/auditoria/2026-12-01-decisiones-eduard.md fila 7. Del enunciado lee solo §4. Lee docs/diagrams/README.md y el generador actual. Tarea, rama `feat/diagram-renderer`: construye la herramienta que genera, desde docs/diagrams/class-model.json, (1) el diagrama de clases único para entregar: imagen de alta resolución (SVG y PNG) con cajas UML 2.5 completas, franja o color por capa con leyenda, «bind», «create», {readOnly}, dependencias punteadas, patrones marcados, líneas ortogonales con pocos cruces; (2) el fuente editable (.puml o .drawio, elige el que quede mejor y justifícalo); (3) el explorador interactivo que reemplaza class-explorer.html: mismas cajas, resaltado de relaciones al seleccionar, filtros por capa, variante y patrón. Herramienta libre (ELK recomendado); manda el resultado: que se lea y se entienda. Prepara también el diagrama de capas (§4.2, con las pruebas como anillo exterior verde) y el de extensibilidad (§4.3) desde el mismo JSON. Otra sesión está cambiando el contenido del modelo: no edites class-model.json; trabaja contra su esquema y verifica con el contenido actual. Actualiza docs/diagrams/README.md (cambio de regla a propósito, explicado en el PR). Abre el PR sin fusionar; incluye capturas. Resumen corto al terminar."
- 2026-12-01 14:21 — Claude: EnterWorktree refused the path it created (it resolved the working tree to the same folder with another drive-letter case); removed that empty worktree and its branch and used the fallback `git worktree add -b feat/diagram-renderer ../hexablock-app-diagramas origin/main`.
- 2026-12-01 — Claude: measured layouts on the current model (299 classes, 483 relations). One ELK graph with nested layer and folder containers: 2,720 crossings and long detours. Two findings drove the design: 236 of 238 association ends are also attributes of their box (UML 2.5 allows either notation, so across blocks the attribute is kept and the line dropped), and the crossings came mostly from lines between bands. Result: one ELK layout per band, ports on the band border ordered like the band they meet, crossing-free tracks in the gap; 1,111 crossings, none in the gaps.
- 2026-12-01 — Claude: editable source chosen: draw.io, because a PlantUML source is laid out again by PlantUML and cannot reproduce the delivered image; the `.drawio` keeps ELK's positions and stays editable in a free tool.
- 2026-12-01 — Claude: the 14 PlantUML views, their images and Cytoscape are removed in this PR; merging it is the approval of the replacement (audit, decision 3).
- 2026-12-01 — Eduard (prompt, after a usage-limit pause): "continua la tarea que fue interrumpida por alcanzar el limite de 5 horas"
- 2026-12-01 — `odd-verify`: S1–S9 Pass, no blockers. Evidence: `--check` deterministic over three runs; all 299 classes in the SVG; of 483 relations, 393 drawn and 90 shown as attributes (none hidden otherwise); 0 lines pointing down between bands; 1,111 crossings reproduced; draw.io files well-formed with 0 duplicate or dangling ids; class-model.json unchanged versus `origin/main`. Its limits: no browser (S8 covered by the headless Brave run above) and draw.io not opened (S5). Note: `tool/check-test-names.mjs` checks Dart tests only, so the tool tests' names were checked by hand.
- 2026-12-11 — Eduard (prompt): "El PR #31 (feat/diagram-renderer, ELK) ya trae el diagrama de capas. Ali pidió cambios: sus diagramas siguen sobre el modelo viejo de main, hay conflicto con los .puml y falta completar AI_USAGE.md. Haz merge de origin/main (sin rebase), regenera con el class-model.json actual y revisa sus comentarios antes de empezar."
- 2026-12-11 — Claude: merged `origin/main`; the `.puml` views stay removed; the rules of `modelViolations` from `main` are kept as they are. `explorer-preview.png`, a screenshot made by hand that no check could keep true, is removed; the README links the explorer.
- 2026-12-11 — Eduard (decision, relayed by the orchestration session): "el entregable es mínimo y profesional": per diagram, one high-resolution image and one editable source. Remove the old partial views and the explorer with its template; confirm that no class holds only attributes, no interface has attributes and there is no `{readOnly}` or `[0..1]`; no box of the layers diagram without a line, with an automatic check; the PNG of the class diagram under about 5 MB and readable at 100 %.
- 2026-12-11 — Claude: the partial views were already gone. The model has no class with only attributes, no interface with attributes, no `{readOnly}` and no `[0..1]` (rules of `modelViolations`). The layers diagram had about 30 boxes without a line; it is laid out again, with each use case next to its port. ELK stays in `tool/class-model/vendor/`: it lays out the class diagram, and the CI runs `--check` without `npm install`.
