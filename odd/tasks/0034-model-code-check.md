# 0034 — Model and code check: the class diagram says what the code says

- **Status:** Verifying
- **Owner:** Eduard
- **Branch / PR:** `feat/model-code-check` · PR #60
- **Requirements:** C-11 (a, b, c), C-12, C-05, NFR-02, NFR-05
- **ADRs:** ADR-0003 (one package per layer), ADR-0007 (view models in plain Dart), ADR-0010 (no value objects), ADR-0012 (repositories in the adapters)

## Objective

A program fails the build when `docs/diagrams/class-model.json` and the Dart code say different things, in either direction, and today they say the same.

## Problem

`generate.mjs --check` proves that the images match the model and that the model follows the UML rules. Nothing proved that the model matches the code, so each feature pull request could leave the diagram behind. The first run of this check found 207 differences.

## Scope

- In scope: the check in `tool/model_check/`; its tests; the CI step, the `pre-push` hook and the lists of checks; every difference found, fixed on the side that is wrong; the regenerated images and their review.
- Out of scope: the behavior of the app (a rule the code breaks is reported in the pull request, not changed here without a test); the game screens and the board renderer, which other pull requests are changing; the API's diagrams.

## Specs

- **S1** (C-11a): each class, interface, enum and record of the model exists in the code, in the package and folder the model says, with its type parameters and bounds, supertypes, attributes (type and visibility), constructors with parameters, and operations with parameters and return type.
- **S2** (C-11a): each relation of the model rests on the code: a held reference on a field with its role and multiplicity, «creates» on a constructor call, any other on a use of the type.
- **S3** (C-11a): each public class of the three packages is in the model, with its attributes and its public operations. An exception is a class in `tool/model_check/exceptions.json` with a reason; one that no longer applies is also a difference.
- **S4** (C-11, C-05): of `app/`, the model has the composition root, the root widget, the screens, the drivers of `platform/`, every interface and every class that implements one. Low-level widgets, painters and themes stay out (C-11).
- **S5**: each difference names the class and member, says what each side declares, and gives file and line.
- **S6** (C-23): the check has its own tests over minimal projects: one per kind of difference, and one where everything agrees.
- **S7**: the check runs in the CI and in the `pre-push` hook, and `AGENTS.md`, `CONTRIBUTING.md` and `docs/diagrams/README.md` list it.

## Allowed edit surfaces

- `tool/model_check/**`, `pubspec.yaml`, `pubspec.lock`, `package.json`, `lefthook.yml`, `.github/workflows/ci.yml`
- `docs/diagrams/**`, `docs/domain-model.md` (generated tables and the sentences a correction makes false), `docs/EXTENSIBILITY.md`
- `AGENTS.md`, `CONTRIBUTING.md`, `README.md`, `AI_USAGE.md`, this file

## Tasks

- [x] **T1** (S1–S5) Reader of the model, reader of the code with `package:analyzer`, comparison and command.
- [x] **T2** (S6) Testing API that writes a minimal project, and one test per kind of difference.
- [x] **T3** (S1–S4) Correct every difference and regenerate the views.
- [x] **T4** (S7) CI, hook and documentation.
- [x] **T5** (C-11) Review each image by zones.
- [x] **T6** `log-ai-usage` entry.

## Verification

```bash
dart format --output=none --set-exit-if-changed .
flutter analyze --fatal-infos
node tool/run-tests.mjs
dart run tool/model_check/bin/check.dart
node tool/class-model/generate.mjs --check
node --test "tool/**/*.test.mjs"
node tool/check-architecture.mjs
node tool/check-test-names.mjs
node tool/check-coverage.mjs
node tool/generate-ui.mjs --check
```

| Spec | Evidence | Verdict |
|---|---|---|
| S1 | `dart run tool/model_check/bin/check.dart`: 284 classes and records agree; a test per kind of difference | Met |
| S2 | Tests of the group *relations*; two wrong `creates`, one wrong `opens` and one wrong role of the model corrected | Met |
| S3 | Same command; `exceptions.json` is empty; tests of an exception that applies and of one that does not | Met |
| S4 | Tests of the group *widgets*; `HexaBlockApp` entered the model | Met |
| S5 | Each message carries file and line; asserted in the tests | Met |
| S6 | 32 tests in `tool/model_check/test` | Met |
| S7 | `ci.yml`, `lefthook.yml`, `AGENTS.md` §9, `CONTRIBUTING.md`, `docs/diagrams/README.md`, `README.md` | Met |

## Open questions

Kept in the pull request, under "Open questions for Eduard".

## Next step

Review of the draft pull request. When #31 is merged, merge `main` here: only the commits of this task remain.

## Log

- 2026-12-11 — Eduard (prompt): "Lee y ejecuta las instrucciones del archivo […]\I-diagramas-y-coherencia-app.md. Contexto actualizado (11-12-2026): La base es main de hexablock-app, no fix/place-pieces. Main ya incluye app #56 (Sort con 3 pilas) y #53. El PR #31 (feat/diagram-renderer, ELK) ya trae el diagrama de capas. […] Haz merge de origin/main (sin rebase), regenera con el class-model.json actual y revisa sus comentarios antes de empezar. […] no toques game_screen, el renderer ni las pantallas de juego. No uses --no-verify, no fusiones ni hagas push a main, no hagas force-push. Haz commit y push al cerrar cada paso, para no perder trabajo si se corta por límite de uso. Cuando termines, abre el PR en borrador y deja el resumen en español como último mensaje."
- 2026-12-11 — The branch starts from `feat/diagram-renderer` (#31), which already merges `main`, so that the two pull requests do not collide in `class-model.json` and its views.
- 2026-12-11 — Scope of `app/` decided (S4). It follows what the model already had: the composition root, the screens and the plugin drivers.
- 2026-12-11 — T1 and T2 done: 31 tests pass. First run on the real code after removing the tool's own false positives: 207 differences.
- 2026-12-11 — The 207 differences are corrected, almost all on the side of the model. In the code, without a change of behavior: `CompositionRoot` and `JsonFields` made public five fields nobody reads, `GameSession` one query nobody reads, `LeaderboardViewModel.setScope` is now `selectScope` (no `setX`), and `ListedGame`, which nothing used since the four modules exist, is gone.
- 2026-12-11 — Looking at the image showed that `GameScreen` lacked `levelNumber`: a field of its `State` with the same name hid it from the check. Reproduced with a test, then corrected.
- 2026-12-11 — The generator reserves a column for the title of a block whose lines leave no free place, and refuses a class whose layer is not the one of its package (`SystemClock` was drawn in the adapters and lives in `app/`).
- 2026-12-13 — Brief: leave the three diagrams complete, faithful to the newest code (`feat/onix-screens`, up to 56c9ef5) and passing this check. Merged by merge commits only. The check now reads an interface that implements another as a generalization (test first). `exceptions.json` stays empty.
