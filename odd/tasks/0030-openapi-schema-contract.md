# 0030 — Shared OpenAPI 3.1 JSON Schema contract tests and CI drift check (C-26)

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

- In scope: `packages/hexablock_adapters/pubspec.yaml`, `pubspec.lock`, `packages/hexablock_adapters/test/contract/openapi.yaml`, `packages/hexablock_adapters/test/support/openapi_contract_{mother,test_api}.dart`, `packages/hexablock_adapters/test/remote/openapi_contract_test.dart`, `tool/check-openapi-sync.mjs`, `tool/check-openapi-sync.test.mjs`, `package.json`, `.github/workflows/ci.yml`, `odd/tasks/0030-openapi-schema-contract.md`, `AI_USAGE.md`.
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
- `odd/tasks/0030-openapi-schema-contract.md`
- `AI_USAGE.md`

## Tasks

- [x] **T1** (S1) Copy `docs/openapi.yaml` from `hexablock-api` `main` verbatim to `packages/hexablock_adapters/test/contract/openapi.yaml`.
- [x] **T2** (S2) Add `yaml` and `json_schema` dev dependencies to `packages/hexablock_adapters/pubspec.yaml` and rewrite `openapi_contract_test.dart` with `OpenApiContractMother` and `OpenApiContractTestApi` (Testing API + Object Mother + AAA + naming convention).
- [x] **T3** (S3) Add `tool/check-openapi-sync.mjs`, `tool/check-openapi-sync.test.mjs`, npm scripts in `package.json`, and the CI step in `.github/workflows/ci.yml`.
- [x] **T4** Add `odd/tasks/0030-openapi-schema-contract.md` and append the `AI_USAGE.md` entry.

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

- 2026-12-09 10:24 — Eduard Velasco (prompt): Copy `docs/openapi.yaml` from `hexablock-api` `main` to `packages/hexablock_adapters/test/contract/openapi.yaml`, rewrite `openapi_contract_test.dart` with `yaml` + `json_schema` (Draft 2020-12) following Testing API / Object Mother / AAA without hand-written regexes, and add a CI drift check script in `tool/` + `.github/workflows/ci.yml`.
- 2026-12-09 10:40 — Commit `1d7e269`: added verbatim `openapi.yaml` copy, `yaml` + `json_schema` dev dependencies, `OpenApiContractMother`, `OpenApiContractTestApi`, and 21 schema-driven contract tests (`hexablock_adapters`: 123 -> 141 passing tests).
- 2026-12-09 10:44 — Added `tool/check-openapi-sync.mjs`, `tool/check-openapi-sync.test.mjs`, `package.json` scripts, CI step in `.github/workflows/ci.yml`, ODD task 0030, and `AI_USAGE.md` entry.
