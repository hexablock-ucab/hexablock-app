# 0001 — Bootstrap the Dart workspace on the quality gates

- **Status:** Ready for review — pull request #25
- **Owner:** Eduard Velasco
- **Branch / PR:** `chore/bootstrap-workspace` · #25
- **Requirements:** C-02, C-05, C-13, C-23, C-24, C-25, C-30, NFR-03
- **ADRs:** 0002 (Flutter and Dart; amended here), 0003 (one package per layer), 0007 (local data and view models; amended here), 0008 (iOS from a Mac)

## Objective

The repository builds, analyzes and tests an empty Flutter app on top of three pure-Dart layer packages, locally and in CI.

## Problem

There is no code yet. Every later task needs the package layout, the dependency direction and the CI checks running on real code. The CI workflow and the architecture check already exist; their Dart steps start running as soon as `pubspec.yaml` exists.

## Scope

- In scope: the pub workspace, the four packages, the test architecture (Testing API and Object Mother) of each package, one navigation test in the app, the testing rules in `AGENTS.md` §5, the shared analysis options, the architecture rules pointing at the real package paths, CI green.
- Out of scope: game logic; any UI beyond a placeholder screen.

## Specs

- **S1** (C-05, NFR-03): Given the workspace, when `pubspec.yaml` of `packages/hexablock_engine` and `packages/hexablock_application` are read, then neither depends on Flutter.
- **S2** (C-05): `hexablock_application` depends only on `hexablock_engine`; `hexablock_adapters` only on the two inner packages; `app/` on all three.
- **S3** (C-05, NFR-03): Given a temporary file in `hexablock_engine` that imports `package:flutter/material.dart`, when `flutter analyze` and `node tool/check-architecture.mjs` run, then both fail. The file is removed afterwards and the evidence is reported.
- **S4** (C-23, C-24, C-25; revised on 2026-12-01): Each layer package has its test architecture in `test/support/` (a Testing API and an Object Mother) and no test that only reads its `pubspec.yaml`. The app has a navigation test that starts the app through its Testing API and finds the home screen by key, named `should_<result>_when_<condition>` and written as Arrange – Act – Assert. `AGENTS.md` §5 states the testing rules.
- **S5** (C-13): The CI workflow is green on the pull request: architecture, test names, format, analysis, tests and coverage.
- **S6** (C-02): The README *Getting Started* section records the Flutter and Dart versions used.
- **S7** (C-13): Given production code and a test step that finds no tests, when CI runs, then it fails; every CI run prints how many tests ran. A green check that verified nothing is not accepted.
- **S8** (C-02, C-16d): The app imports Material from `material_ui`, not from `package:flutter/material.dart`; Flutter 3.47.8 is pinned in CI, in `app/pubspec.yaml` and in the README, and ADR-0002 records both.
- **S9** (C-30): The early test installation on an iPhone (ADR-0008) is recorded, and the README states the Mac requirements and the free-account signing rules.

## Allowed edit surfaces

- `pubspec.yaml` (workspace root), `analysis_options.yaml`
- `packages/hexablock_engine/**`, `packages/hexablock_application/**`, `packages/hexablock_adapters/**`
- `app/**`
- `tool/architecture-rules.json` (paths only)
- `README.md` (*Levels*, *Getting Started*, *Running Tests*)
- `AGENTS.md` §5, `docs/adr/0002-flutter-and-dart.md`, `docs/adr/0007-local-data-and-view-models.md` (added on 2026-12-01)
- `tool/**` and `.github/workflows/ci.yml` (S7 only)
- `odd/tasks/0001-bootstrap-workspace.md`, `AI_USAGE.md` (task record)

## Tasks

- [x] **T1** (S1, S2) Create the workspace root `pubspec.yaml` and the four packages (`dart create -t package` for the layers, `flutter create` for `app/`).
- [x] **T2** (S3) Shared `analysis_options.yaml` with strict casts, inference and raw types.
- [x] **T3** (S4) One smoke test per package.
- [x] **T4** (S5) CI green on the pull request.
- [x] **T5** (S6) README *Getting Started* and *Running Tests*.
- [x] **T6** `log-ai-usage` entry.
- [x] **T7** (S4) Delete the `pubspec.yaml` tests and `RunnerTests`; Testing API and Object Mother skeletons; navigation test; `AGENTS.md` §5.
- [x] **T8** (S8) Migrate to `material_ui`; pin Flutter; amend ADR-0002.
- [x] **T9** Resolve where the plugin-backed adapters live; amend ADR-0007.
- [ ] **T10** (S9) Record the iPhone model and iOS version of the test installation.

## Verification

Commands, run exactly as written:

```bash
flutter pub get
dart format --output=none --set-exit-if-changed .
flutter analyze --fatal-infos
flutter test --coverage
node tool/check-architecture.mjs
node tool/check-test-names.mjs
node tool/check-coverage.mjs
```

| Spec | Evidence | Verdict |
|---|---|---|
| S1 | `packages/hexablock_engine/pubspec.yaml` has no `dependencies`; `packages/hexablock_application/pubspec.yaml` lists only `hexablock_engine`. A package can only import what its pubspec declares, and `check-architecture` rejects a forbidden import in `lib/`. | Pass |
| S2 | Application → engine; adapters → engine, application and `drift` (no Flutter, no app); `app/` → the three packages plus `flutter_secure_storage` and `shared_preferences` (ADR-0007). | Pass |
| S3 | Temporary `packages/hexablock_engine/lib/probe.dart` importing `package:flutter/material.dart`: `check-architecture` exit 1 (`[domain-is-pure-dart] The domain must not depend on Flutter.`); `flutter analyze --fatal-infos --fatal-warnings` exit 1 (`depend_on_referenced_packages`). File removed. | Pass |
| S4 | 2026-12-01: the three `*_dependencies_test.dart` files and `RunnerTests` (target and scheme entry) are gone. `test/support/` holds `GameEngineTestApi` and `BoardMother` (engine), `ApplyMoveTestApi` and `ProgressMother` (application), `LocalStorageTestApi` and `LevelFileMother` (adapters), `AppTestApi` (app). `app/test/navigation/app_start_test.dart` finds the home screen by `ScreenKeys.home`; `check-test-names`: "Test names OK (1 tests checked)". The layer packages have no code yet, so `run-tests` reports "no production code and no tests" for them. | Pass |
| S5 | Locally and in CI run 45682789103 on #25: `quality`, `commits` and `pr-title` pass; the log shows "Tests ran in total: 4", "Test names OK (4 tests checked)", "No issues found!" and the architecture rules OK. | Pass |
| S6 | README *Getting Started*: Flutter 3.47.8, Dart 3.13.7; CI pins `flutter-version: 3.47.8`. | Pass |
| S7 | `tool/run-tests.mjs` prints the tests that ran per package and in total. With `packages/hexablock_engine/test` moved away it exits 1: "has production code in lib/ but no *_test.dart file". It also fails when `flutter test` passes with zero tests. | Pass |
| S8 | `dart fix --apply --code=migrate_design_widgets` changed the two imports; `material_ui ^1.12.0` (needs Dart 3.13, Flutter ≥ 3.47.0); `environment: flutter: ">=3.47.8 <3.48.0"` in `app/pubspec.yaml`; ADR-0002 amended. Analyze clean, navigation test green. | Pass |
| S9 | 2026-11-28: the skeleton was built and installed on an iPhone from a MacBook Neo with Xcode 27.2 and Flutter 3.47.8; the app started. iPhone model and iOS version not yet recorded (T10). README: macOS 14 or newer, one Apple ID per bundle identifier, no committed `DEVELOPMENT_TEAM`. | Partial |

## Decisions

- **Where the plugin-backed adapters live** (closed 2026-12-01, ADR-0007 amended): `hexablock_adapters` stays plain Dart; its drift repositories receive a `QueryExecutor`, which is `NativeDatabase.memory()` in tests. Everything that needs a Flutter plugin lives in `app/` as a driver: the native SQLite opener (`drift_flutter`) and the adapters over `shared_preferences` and `flutter_secure_storage`. Reason: the view models and repositories keep testing without Flutter, and ADR-0003 already puts storage drivers in layer 4.
- **Placeholder libraries removed:** the layer packages had only a `library;` file with a doc comment, which `run-tests` counts as code with no test. The pubspec `description` already says what each layer is; the first real class creates `lib/` with its first test. The test gate stays as it is.

## Next step

1. Record the iPhone model and iOS version of the 2026-11-28 installation (T10).
2. One approval from Ali or Valentina, then squash merge.

## Log

- 2026-10-28 — Eduard Velasco with Claude Code (setup): task drafted as the first task of the repository.
- 2026-11-25 — Eduard Velasco with Claude Code (Opus 5.5), request verbatim:
  > Tarea 0001 de la app: el esqueleto. Hay otra sesión haciendo el modelo de dominio en este repo: trabaja en un worktree aparte (EnterWorktree) y no toques su rama.
  >
  > Lee odd/tasks/ (la tarea 0001), AGENTS.md, docs/requirements.md, tool/architecture-rules.json, tool/quality-gates.json, y los ADR tal como quedan en app #23 (gh pr diff 23): ADR-0003 (un paquete Dart por capa en un pub workspace), ADR-0007 (drift, shared_preferences, flutter_secure_storage, view models en Dart puro, inyección a mano) y ADR-0008 (iOS desde una Mac).
  >
  > Haz:
  > 1. El pub workspace con packages/hexablock_engine, packages/hexablock_application y packages/hexablock_adapters, y app/ (Flutter, Android e iOS). Cada pubspec solo depende de las capas internas que le corresponden.
  > 2. La raíz de composición vacía en app/, con inyección a mano, y una pantalla mínima que arranque.
  > 3. La CI de cada PR: formato, análisis, pruebas, cobertura, check-architecture y nombres de pruebas, con las rutas de las reglas actualizadas a esta estructura.
  > 4. Una prueba mínima por paquete, para que la CI tenga algo que correr.
  >
  > Nada de clases de dominio: esas salen del modelo de dominio cuando se apruebe. Sin pedirme confirmación entre pasos; para solo si algo contradice el enunciado o los ADR. Abre el PR como borrador y no fusiones nada. Al final dime qué tiene que hacer Valentina para la instalación de prueba en iPhone.
- 2026-11-25 — Implementation decisions (AI, for the team to review):
  - The branch stacks on `docs/accept-adrs` (#23), because the accepted ADRs and the rule paths live there; the draft pull request targets that branch until #23 merges.
  - `tool/architecture-rules.json` already pointed at the package paths of ADR-0003 in #23; no path changed.
  - With no domain classes yet, each layer package's smoke test is a fitness test of its own `pubspec.yaml` (the Dependency Rule); the app's is a widget test that starts the app through the composition root.
  - Bundle identifier `ve.edu.ucab.hexablock.hexablockApp` (iOS) and application ID `ve.edu.ucab.hexablock.hexablock_app` (Android); display name "HexaBlock". The signing team is chosen in Xcode by whoever installs (ADR-0008).
  - CI pins Flutter 3.47.8 so local and CI analysis agree.
  - `tool/check-test-names.mjs` read one line at a time and missed tests whose name `dart format` moves to the next line (2 of 4 checked). It now matches across lines; a probe with a bad name on its own line fails.
  - Verdicts: S1–S4, S6, S7 pass locally (evidence above); S5 waits for CI.
- 2026-11-25 — Draft pull request #25 opened against `docs/accept-adrs`; CI run 45682789103 green (S5 pass). All specs pass.
- 2026-12-01 — Eduard Velasco with Claude Code (Opus 5.5), request verbatim:
  > PRIMERO, antes de leer o tocar nada: entra en un git worktree aislado llamado `pr25` (herramienta EnterWorktree; si no está, `git worktree add ../hexablock-app-pr25` y trabaja solo ahí). Otra sesión trabaja a la vez en la carpeta principal de este repo: nunca cambies de rama ni edites archivos fuera de tu worktree.
  >
  > Trabaja en la rama del PR #25 (esqueleto, borrador). Lee W/docs/auditoria/2026-12-01-revision-prs.md tareas 3 y 4, W/docs/auditoria/2026-12-01-pruebas.md (parte de la app y la decisión de mocks) y W/docs/auditoria/2026-12-01-decisiones-eduard.md secciones "Decisiones" (fila 6) y "Pruebas". W = C:/Users/Usuario/Documents/Proyectos/hexablock/hexablock-workspace (ruta absoluta: desde el worktree la relativa no sirve). Del enunciado lee solo §3.6.
  >
  > Tarea: deja #25 listo para revisión: resuelve el conflicto con main, corrige la descripción, cierra la pregunta de los adaptadores, migra de material.dart a material_ui y fija Flutter 3.47.8, completa README y la tarea 0001. Pruebas: borra RunnerTests.swift y las pruebas que solo leen el pubspec (lo cubre tool/check-architecture.mjs), reescribe app_start_test.dart como prueba de navegación por comportamiento, crea el esqueleto Testing API + Object Mother de cada paquete y escribe AGENTS.md §5 con: AAA, should_[resultado]_when_[condicion], mocks opción B, pruebas sobre casos de uso y entidades raíz, motor probado con un tipo de celda de prueba, integración con drift en memoria, pocas pruebas de widget y navegación (las exige §3.6), CI en cada PR. CI en verde. Saca el PR de borrador; no lo fusiones. Resumen corto al terminar.
- 2026-12-01 — Work done (AI, for the team to review): `main` merged (only `AI_USAGE.md` conflicted; both sides kept). Decisions recorded above: adapter placement (ADR-0007), `material_ui` and the Flutter pin (ADR-0002), placeholder libraries removed instead of loosening the test gate. Test doubles follow option B of the testing audit (team decision of 2026-12-01). The `RunnerTests` target is removed from `project.pbxproj` and the scheme as well, so Xcode does not point at a missing file; this was not built on a Mac. With no `lib/` files, `check-architecture` applies 0 of 4 rules until the first class arrives (it skips missing folders by design).
- 2026-12-01 — Pushed bc2b72d; CI run 46731787039 on #25 green (`quality`, `commits`, `pr-title`). Pull request marked ready for review.
