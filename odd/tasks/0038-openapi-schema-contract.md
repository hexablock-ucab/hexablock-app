# 0038 — Shared OpenAPI 3.1 JSON Schema contract tests and CI drift check (C-26)

- **Status:** Verifying
- **Owner:** Eduard Velasco
- **Branch / PR:** `test/openapi-contract` · paired with `hexablock-api` `test/openapi-contract`
- **Requirements:** C-13, C-22, C-26, FR-11, FR-12, FR-13, FR-14, FR-20, FR-21, FR-22, FR-23, FR-25, NFR-02
- **ADRs:** ADR-0003, ADR-0009

## Objective

Replace the hand-coded regex contract tests in `hexablock_adapters` with real JSON Schema 2020-12 validation against a verbatim copy of `hexablock-api/docs/openapi.yaml`, and enforce contract sync in CI (C-26, decision P-3).

## Problem

1. `packages/hexablock_adapters/test/remote/openapi_contract_test.dart` previously duplicated API schema rules with hand-written regular expressions and invented response JSON payloads, so breaking changes in `hexablock-api/docs/openapi.yaml` would not fail the app's test suite.
2. No automated check verified that the client's contract file remained identical to `hexablock-api` `main`.

## Scope

- In scope: `packages/hexablock_adapters/pubspec.yaml`, `pubspec.lock`, `packages/hexablock_adapters/test/contract/openapi.yaml`, `packages/hexablock_adapters/test/support/openapi_contract_{mother,test_api}.dart`, `packages/hexablock_adapters/test/remote/openapi_contract_test.dart`, `tool/check-openapi-sync.mjs`, `tool/check-openapi-sync.test.mjs`, `package.json`, `.github/workflows/ci.yml`, `odd/tasks/0038-openapi-schema-contract.md`, `AI_USAGE.md`.
- Out of scope: any production source file under `packages/*/lib/` or `app/lib/`.

## Specs

- **S1** (C-26): Given `hexablock-api` `main`'s `docs/openapi.yaml`, when copied verbatim to `packages/hexablock_adapters/test/contract/openapi.yaml`, then `node tool/check-openapi-sync.mjs` reports zero differences against `https://raw.githubusercontent.com/hexablock-ucab/hexablock-api/main/docs/openapi.yaml`.
- **S2** (C-26, FR-25, `AGENTS.md` §5): Given `openapi_contract_test.dart` using `yaml` + `json_schema` (Draft 2020-12) through `OpenApiContractTestApi` and `OpenApiContractMother` with zero hand-written regexes, when all four HTTP gateways (`HttpAccountGateway`, `HttpProgressGateway`, `HttpLeaderboardGateway`, `HttpLevelGateway`) run, then every outbound request body/parameter validates against the operation schema in `openapi.yaml` and every gateway decodes the verbatim contract response examples (success and error).
- **S3** (C-13, C-26): Given `.github/workflows/ci.yml` running `node tool/check-openapi-sync.mjs`, when `packages/hexablock_adapters/test/contract/openapi.yaml` drifts from `hexablock-api` `main`, then the script exits with code 1 and prints the exact update command.

## Allowed edit surfaces

- `packages/hexablock_adapters/pubspec.yaml`
- `pubspec.lock`
- `packages/hexablock_adapters/test/**`
- `tool/check-openapi-sync.mjs`
- `tool/check-openapi-sync.test.mjs`
- `package.json`
- `.github/workflows/ci.yml`
- `odd/tasks/0038-openapi-schema-contract.md`
- `AI_USAGE.md`

## Tasks

- [x] **T1** (S1) Copy `docs/openapi.yaml` from `hexablock-api` `main` verbatim to `packages/hexablock_adapters/test/contract/openapi.yaml`.
- [x] **T2** (S2) Add `yaml` and `json_schema` dev dependencies to `packages/hexablock_adapters/pubspec.yaml` and rewrite `openapi_contract_test.dart` with `OpenApiContractMother` and `OpenApiContractTestApi` (Testing API + Object Mother + AAA + naming convention).
- [x] **T3** (S3) Add `tool/check-openapi-sync.mjs`, `tool/check-openapi-sync.test.mjs`, npm scripts in `package.json`, and the CI step in `.github/workflows/ci.yml`.
- [x] **T4** Add `odd/tasks/0038-openapi-schema-contract.md` and append the `AI_USAGE.md` entry.

## Verification

Commands, run exactly as written:

```bash
node tool/check-openapi-sync.mjs
node --test "tool/**/*.test.mjs"
node tool/check-architecture.mjs
node tool/check-test-names.mjs
dart format --output=none --set-exit-if-changed .
flutter analyze --fatal-infos
flutter test # in packages/hexablock_adapters
```

| Spec | Evidence | Verdict |
|---|---|---|
| S1 | `node tool/check-openapi-sync.mjs` exits 0 against `hexablock-api` `main` (2072 lines). | Pass |
| S2 | `packages/hexablock_adapters` runs 141 passing tests (up from 123), including 21 JSON Schema 2020-12 contract tests covering all 4 HTTP gateways with zero hand-written regexes. | Pass |
| S3 | `tool/check-openapi-sync.test.mjs` verifies match (LF/CRLF) and drift line reporting; `.github/workflows/ci.yml` executes `node tool/check-openapi-sync.mjs` on every PR. | Pass |

## Open questions

None.

## Next step

Review and merge paired draft PRs on `test/openapi-contract` in `hexablock-api` and `hexablock-app`. After the `hexablock-api` PR merges to `main`, run `npm run sync:openapi` in `hexablock-app` to pull the updated `ErrorDetail.field` description into `test/contract/openapi.yaml`.

## Log

- 2026-12-09 09:45 — Eduard Velasco (prompt verbatim):
  > Eres quien deja las pruebas de la api impecables y verifica el contrato entre el cliente y la api. Hay dos PR, uno por repositorio, con la misma rama `test/openapi-contract` y enlazados en sus descripciones:
  > - api: carpeta C:\Users\Usuario\Documents\Proyectos\hexablock\hexablock-api. Crea la rama desde origin/main actualizado: git fetch origin; git checkout -b test/openapi-contract origin/main
  > - app: carpeta C:\Users\Usuario\Documents\Proyectos\hexablock\hexablock-app-contract, que ya está en esa rama.
  >
  > REGLAS COMUNES
  > - Entrega y defensa: lunes 14-12-2026. Calidad primero: si una opción es más rápida pero peor, haz la mejor.
  > - Antes de editar un repositorio, lee su AGENTS.md y síguelo. El enunciado (hexablock-workspace/context/proyecto/ENUNCIADO_HexaBlockSuite_v1.0.md) manda sobre todo; después, las reglas de main del repositorio.
  > - Todo lo que entra a los repositorios (código, commits, PR, docs, AI_USAGE.md) va en inglés. Commits con Conventional Commits y el pie "Co-Authored-By:" del modelo real que lo escribió.
  > - Cada repositorio: abre una tarea ODD nueva en odd/tasks/ (el siguiente número libre, contando main y los PR abiertos) y añade su entrada en AI_USAGE.md (herramienta y modelo reales).
  > - Haz commit y push al cerrar cada paso.
  > - Antes de cada push, en verde los chequeos del AGENTS.md §9 de ese repositorio (en la api: lint, format, build, npm test, npm run test:e2e, node tool/check-architecture.mjs, node tool/check-test-names.mjs; en la app: flutter analyze, las pruebas de los paquetes que toques, node tool/check-architecture.mjs).
  > - Nunca push a main, nunca force-push, nunca --no-verify, nunca git reset --hard, nunca debilitar la CI ni el ruleset. No borres ramas remotas.
  > - PR contra main, en borrador, con título Conventional Commits. En la descripción: qué hiciste, qué probaste, qué falta y los riesgos. Si algo te bloquea de verdad (una decisión de diseño que no está en las fuentes), no inventes: déjalo en la descripción bajo "Open questions for Eduard" y sigue con lo demás.
  > - No toques src/ de la api ni lib/ de la app: otras tareas los están cambiando.
  >
  > PARTE 1: API, PRUEBAS (empieza aquí)
  > 1. Las pruebas de integración no corren en Windows. Hoy 80 de 86 fallan con spawn EINVAL: desde Node 18.20.2 y 20.12.2 (CVE-2024-27980), execFile no puede lanzar un .cmd sin shell, y test/support/pglite-database.ts lanza prisma.cmd. Cámbialo por execFileAsync(process.execPath, [require.resolve('prisma/build/index.js'), 'migrate', 'deploy'], <las mismas opciones>). No uses shell: true. Comprueba que npm run test:e2e pasa en Windows y anota el resultado en el PR.
  > 2. Una variante de prueba demuestra la genericidad. Escribe una prueba de integración nueva en test/e2e/, con un Testing API y un Object Mother como las demás. Inserta en la tabla games de la base de prueba una variante que no es de las cuatro: test-variant, modo ENDLESS, con su propio VariantStatsConfig (una estadística score, mayor gana). Con dos jugadores, sincroniza progreso por HTTP y lee GET /leaderboards/test-variant: el orden debe ser el correcto. No cambies nada de src/ para que pase; esa es la evidencia de que una quinta variante solo añade datos. Mira en prisma/seed.ts cómo se insertan las variantes para usar la misma forma.
  > 3. Quita las pruebas que AGENTS.md §5 manda no escribir (tabla "What is tested": los constructores triviales no se prueban solos; los guards y el filtro se prueban por su endpoint).
  >    - Borra test/unit/shared/domain-error.spec.ts, test/unit/shared/service-unavailable.error.spec.ts, test/unit/shared/health.controller.spec.ts y test/unit/shared/nest-use-case-logger.spec.ts.
  >    - test/unit/accounts/jwt-auth.guard.spec.ts: antes de borrarla, comprueba que las pruebas e2e tienen el 401 con token ausente, inválido y caducado. Si alguno falta, llévalo a la e2e de ese endpoint y después borra el archivo.
  >    - test/unit/shared/global-exception.filter.spec.ts: deja solo la prueba de un error desconocido que responde 500 sin detalle interno, que la e2e no puede provocar, con un comentario que lo diga. Borra las demás.
  >    - No toques value-objects.spec.ts, progress-value-objects.spec.ts ni user-id.spec.ts: prueban algoritmos propios.
  > 4. Un solo acto por prueba. En test/e2e/progress.e2e-spec.ts (líneas 64-178) hay pruebas con dos whenPutProgressSync seguidos; el primero es preparación. Añade givenSyncedProgress(...) al Testing API de progreso y úsalo en el primero, para que quede un solo when.
  > 5. El contrato de details[].field. La app depende de que un error de sincronización traiga field como ruta JSON con índice (levels[1].stats.stars, levels[0].levelId, levels[0].achievedAt) para quitar del lote el nivel rechazado, y openapi.yaml no lo define. En docs/openapi.yaml, describe ErrorDetail.field: "JSON path of the rejected field; elements of levels carry their index, e.g. levels[1].stats.stars". Añade una prueba e2e que lo compruebe en los tres casos. Si el PR #41 ya está en main, pon la prueba en openapi-contract.e2e-spec.ts; si no, en progress.e2e-spec.ts.
  > 6. AGENTS.md §5, "Contract tests": hoy dice que la api verifica un Pact del cliente, y no existe ninguno. Cámbialo a propósito y dilo en el PR. Texto nuevo: "The contract is docs/openapi.yaml. The API's e2e suite validates every request, every response and every example against it. The app's adapter tests validate against a copy of the same file, and the app's CI fails if that copy differs from the API's main. This schema-based check is the equivalent tool C-26 allows; Pact was not adopted because pact_dart needs a native library." Si el README de la api todavía menciona un Pact, cámbialo igual.
  >
  > PARTE 2: APP, CONTRATO POR ESQUEMA COMPARTIDO (en hexablock-app-contract)
  > Hoy packages/hexablock_adapters/test/remote/openapi_contract_test.dart (líneas 12-33) reescribe a mano las reglas del contrato con expresiones regulares, sobre respuestas inventadas. Si la api cambia un campo, la prueba sigue en verde.
  > 1. Copia docs/openapi.yaml de main de la api a packages/hexablock_adapters/test/contract/openapi.yaml, sin cambiar nada.
  > 2. Reescribe openapi_contract_test.dart para que lea esa copia (paquete yaml) y valide con un validador de JSON Schema 2020-12 (paquete json_schema, como dependencia de desarrollo; justifícala en el PR): cada cuerpo que envían los cuatro gateways (http_account_gateway.dart, http_progress_gateway.dart, http_leaderboard_gateway.dart, http_level_gateway.dart) contra el requestBody de su operación, y cada respuesta de ejemplo del contrato que los gateways leen. Borra las expresiones regulares escritas a mano. Sigue la arquitectura de pruebas de la app (Testing API, Object Mother, AAA, nombres).
  > 3. La CI falla si la copia se separa del original: añade un script en tool/, en el lenguaje que ya usen los scripts de ese directorio, que descargue https://raw.githubusercontent.com/hexablock-ucab/hexablock-api/main/docs/openapi.yaml y lo compare con la copia. Si difieren, falla con un mensaje que diga cómo actualizarla. Añádelo como paso del workflow de CI de la app.
  > 4. En la descripción de los dos PR, enlaza el otro y explica que juntos son el contrato de C-26 (decisión P-3 del equipo).
  >
  > AL TERMINAR
  > Escribe un resumen corto en español: qué hiciste en cada repositorio con los enlaces a los dos PR, los números reales de las pruebas antes y después, y lo que no pudiste hacer y por qué.

- 2026-12-09 10:40 — Commit `1d7e269`: added verbatim `openapi.yaml` copy, `yaml` + `json_schema` dev dependencies, `OpenApiContractMother`, `OpenApiContractTestApi`, and 21 schema-driven contract tests (`hexablock_adapters`: 123 -> 141 passing tests).
- 2026-12-09 10:44 — Commit `28ea61a`: added `tool/check-openapi-sync.mjs`, `tool/check-openapi-sync.test.mjs`, `package.json` scripts, CI step in `.github/workflows/ci.yml`, ODD task 0030, and `AI_USAGE.md` entry; opened draft PR #54 paired with `hexablock-api#46`.
- 2026-12-09 11:27 — Eduard Velasco (review follow-up prompt verbatim):
  > La revisión de tus dos PR (api #46 y app #54) pidió cambios. Léelos con gh pr view 46 --comments y gh api repos/hexablock-ucab/hexablock-api/pulls/46/reviews (igual en hexablock-app con el 54). Corrige estos cuatro puntos, cada uno en su commit, y haz push al cerrar cada uno:
  > 1. Api #46: al borrar jwt-auth.guard.spec.ts se perdieron reglas que ninguna e2e cubre: TTL por defecto y rechazo de JWT_EXPIRES_IN inválido (loadJwtConfig), rechazo de rol desconocido o de sub que no es UUID, y esquema Basic. Pásalas a e2e o recupera una prueba unitaria de esas reglas, como indica la revisión. Test en rojo primero cuando haya comportamiento.
  > 2. Api #46: el número ODD 0019 choca con el del #44. Renómbralo a 0021 (el #45 usa 0020) y actualiza el índice y las referencias.
  > 3. Los dos PR: copia el prompt tal cual en el ODD y en AI_USAGE.md, sin parafrasear; quita "Pending" de "Team modifications" y añade la fila del índice que falta.
  > 4. App #54: añade json_schema, yaml y sus tres dependencias transitivas a THIRD_PARTY_NOTICES.md con su licencia, y pon esa tabla en la descripción del PR.
  > No toques nada más. No resuelvas todavía los conflictos con #41, #44 y #45: dime cuando termines y los resolvemos al fusionar. Responde en cada PR punto por punto, en inglés, y dame un resumen corto en español.
- 2026-12-13 — Claude Code (Claude Sonnet 5.5) merged `main`, renumbered this task from 0030 to 0038 (`main` already has a 0030), synced the contract copy from `hexablock-api` `main` and added the two `429 TOO_MANY_REQUESTS` response tests (register, login). No production file changed. `hexablock-api#46` still conflicts with its `main`; after it merges, the copy must be synced again.
- 2026-12-13 — `hexablock-api#46` merged. Copy synced again, seven tests added for the `413` and `503` examples the gateways read, app `main` merged.
