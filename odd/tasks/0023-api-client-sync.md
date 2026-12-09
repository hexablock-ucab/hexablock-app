# 0023 — Client API integration, offline sync, accounts, and leaderboards

- **Status:** Verifying
- **Owner:** Eduard Velasco / Ali Dahouk
- **Branch / PR:** `feat/api-sync` (#46, draft) · base `main`
- **Requirements:** FR-11, FR-12, FR-13, FR-14, FR-15, FR-20, FR-21, FR-22, FR-23, FR-25, NFR-02, NFR-03, NFR-06, NFR-07, C-05, C-22, C-23, C-24, C-25, C-26, C-32
- **ADRs:** 0002, 0003, 0006, 0007, 0009, 0010, 0012

## Objective

Connect the offline-first Flutter client to `hexablock-api` across layers 2, 3, and 4 for accounts, progress synchronization, leaderboards, and incremental level downloads, while keeping full guest and offline playability.

## Problem

All four game variants run end-to-end with local Drift persistence, but the client has no HTTP adapters, no account/leaderboard/sync use cases or view models, no connectivity-triggered background sync, and no Account or Leaderboard screens. Players cannot register, sign in, sync progress across devices, inspect rankings, or download new/updated levels.

## Scope

- **In scope:**
  - Layer 2 (`packages/hexablock_application`): output ports (`IAccountGateway`, `IProgressGateway`, `ILeaderboardGateway`, `ILevelGateway`, `IConnectivity`), request/response models and error types (`Credentials`, `AccountView`, `LeaderboardEntry`, `SyncStatus`, `SyncAnswer`, `LevelPage`, `RemoteError`, `RemoteErrorKind`), input ports and one-class-per-use-case implementations (`RegisterUseCase`, `SignInUseCase`, `SignOutUseCase`, `GetAccountUseCase`, `SyncWithServerUseCase`, `GetLeaderboardUseCase`), and unit tests with >= 90% coverage.
  - Layer 3 (`packages/hexablock_adapters`): pure-Dart `IHttpClient` transport port and `PackageHttpClient` adapter, HTTP gateways (`HttpAccountGateway`, `HttpProgressGateway`, `HttpLeaderboardGateway`, `HttpLevelGateway`) matching `hexablock-api/docs/openapi.yaml` (`origin/main` + P-1 `stats` map) with 60s cold-start timeout and domain error translation, `SyncController`, `AccountViewModel`, `LeaderboardViewModel`, updated `HomeViewModel` (sync indicator + background sync), and unit, OpenAPI contract, and Drift in-memory sync integration tests.
  - Layer 4 (`app/`): `AccountScreen` (sign in / create account / signed-in management), `LeaderboardScreen` (per-game and per-level rankings), sync chip & entry points on `HomeScreen` and `SettingsScreen`, background sync triggers (launch, sign-in, connectivity recovery, game completion), configurable `--dart-define=API_BASE_URL` (default `http://localhost:3000/api/v1`), l10n updates in `docs/ui/l10n/` regenerated with `tool/generate-ui.mjs`, and widget tests.
  - Documentation: updated `docs/diagrams/class-model.json` (regenerated), `README.md` *Offline play and sync* section, and `AI_USAGE.md`.
- **Out of scope:**
  - Backend contract changes (any gaps are recorded under Open questions for Eduard).
  - Visual polish redesign (planned for the next task).
  - Admin-only level creation/update UI (`POST`/`PUT /levels`).

## Specs

- **S1** (FR-11, FR-20, NFR-06): Guest play works without an account. `Credentials` validates email, username (`^[A-Za-z0-9_]{3,30}$`), and password length (12–128, no composition rules). `RegisterUseCase` and `SignInUseCase` authenticate via `IAccountGateway`, persist the session in `ISessionStore`, trigger full sync immediately, and never expose the token outside layer 2. `SignOutUseCase` clears only the session and preserves local progress. `GetAccountUseCase` treats expired sessions as signed out.
- **S2** (FR-12, FR-15, FR-21, ADR-0009): `SyncWithServerUseCase` returns `SyncStatus.offline` without network. When signed in and online, it merges guest progress into the signed-in account using `IVariantModule.isBetter` without touching other accounts, sends pending (or all on sign-in) games to `PUT /progress/sync` using P-1 `stats` maps, reconciles responses through `IVariantModule.isBetter` so in-flight improvements survive and keep the game pending, clears the pending flag only when local progress holds nothing strictly better, handles `401` by clearing only the session while keeping local progress and pending marks, and isolates permanent `400`/`404` item rejections per ADR-0009 §3.
- **S3** (FR-14, FR-23, ADR-0006, ADR-0009): `SyncWithServerUseCase` downloads levels via `GET /levels?updatedAfter=<cursor>` (public, works for guests too), validates each level through `IVariantModule.checkLevel`, stores valid levels via `ILevelRepository.store` while discarding invalid ones individually, and saves server-returned `syncedAt` as the next cursor.
- **S4** (FR-13, FR-22, RANK-1..3): `GetLeaderboardUseCase` fetches paginated global (`GET /leaderboards/{gameId}`) and per-level (`GET /leaderboards/{gameId}/levels/{levelId}`) rankings and marks the signed-in player's entry (`isMine`).
- **S5** (NFR-02, FR-25, C-26): Layer-3 gateways inject `IHttpClient`, map exact `openapi.yaml` JSON envelopes (`success`/`data`/`error`/`meta`), translate offline/timeout/400/401/404/409/5xx errors into `RemoteError` or `SyncAnswer(authorized: false)`, and pass client-side contract tests validated against `openapi.yaml` examples and schemas.
- **S6** (FR-11, FR-13, FR-15, NFR-07, C-25): Layer-4 `AccountScreen`, `LeaderboardScreen`, `HomeScreen` (sync chip + leaderboard/account navigation), and `SettingsScreen` (account row + sync status) render cleanly at 360 dp in Spanish and English with widget tests covering navigation, forms, offline fallback, and rankings.

## Allowed edit surfaces

- `packages/hexablock_application/lib/**`, `packages/hexablock_application/test/**`
- `packages/hexablock_adapters/lib/**`, `packages/hexablock_adapters/test/**`, `packages/hexablock_adapters/pubspec.yaml`
- `app/lib/**`, `app/test/**`, `app/pubspec.yaml`, `pubspec.lock`
- `docs/ui/l10n/**`, `docs/diagrams/**`, `docs/domain-model.md`, `README.md`, `AI_USAGE.md`, `odd/tasks/0023-api-client-sync.md`

## Tasks

- [x] **T1** (S1–S4) Layer 2 ports, models, errors, use cases, and unit tests in `hexablock_application`.
- [x] **T2** (S2–S5) Layer 3 `IHttpClient`, HTTP gateways, `SyncController`, `AccountViewModel`, `LeaderboardViewModel`, updated `HomeViewModel`, and `GameViewModel` background sync hook.
- [x] **T3** (S2, S3, S5) Layer 3 adapter unit tests, client-side OpenAPI contract tests, and Drift in-memory sync integration tests.
- [x] **T4** (S6) Layer 4 `AccountScreen`, `LeaderboardScreen`, connectivity monitor, l10n updates, `CompositionRoot` wiring (`API_BASE_URL`), `HomeScreen`/`SettingsScreen` entry points, and widget tests.
- [x] **T5** Update `docs/diagrams/class-model.json` and regenerate diagrams/D1, update `README.md` *Offline play and sync*, and add `AI_USAGE.md` entry.
- [x] **T6** Run all CI quality gates and open draft PR targeting `fix/place-pieces`.

## Verification

Commands:

```bash
dart format --output=none --set-exit-if-changed .
flutter analyze --fatal-infos --fatal-warnings
node tool/run-tests.mjs
node tool/check-coverage.mjs
node tool/check-architecture.mjs
node tool/check-test-names.mjs
node tool/generate-ui.mjs --check
node tool/class-model/generate.mjs --check
```

| Spec | Evidence | Verdict |
|---|---|---|
| S1 | `account_and_leaderboard_test.dart` (Layer 2), `account_and_leaderboard_view_model_test.dart` (Layer 3), `app/test/account/account_and_leaderboard_test.dart` (Layer 4) | PASS |
| S2 | `sync_with_server_test.dart` (Layer 2), `sync_integration_test.dart` (Layer 3 Drift `NativeDatabase.memory()`), `hexablock_application` 96.8% line coverage | PASS |
| S3 | `sync_with_server_test.dart`, `http_gateways_test.dart`, `sync_integration_test.dart` (Fit `F1` hole rejected, valid `hexa-fit-016` stored and listed) | PASS |
| S4 | `account_and_leaderboard_test.dart`, `http_gateways_test.dart`, `account_and_leaderboard_view_model_test.dart`, `app/test/account/account_and_leaderboard_test.dart` | PASS |
| S5 | `http_gateways_test.dart`, `openapi_contract_test.dart` (OpenAPI 3.1 + P-1 `stats` contract verification) | PASS |
| S6 | `app/test/account/account_and_leaderboard_test.dart` & `app/test/settings/settings_test.dart` (360 × 780 dp, es/en, 44/44 app tests pass) | PASS |

## Open questions

1. **Live username availability check (`21-create-account.png`):** The mockup shows an inline "Disponible / Available" check under the display name, but `openapi.yaml` has no availability endpoint (uniqueness is enforced on `POST /auth/register` with `409 USERNAME_TAKEN`). Kept contract-first: client validates format locally and maps `409 USERNAME_TAKEN` on submit.
2. **Signed-in player's rank outside the fetched page (`22-leaderboard-fit.png`, `22b-leaderboard-lines.png`):** The mockups show a pinned bottom row for the signed-in player even when ranked outside the top rows, but `GET /leaderboards/{gameId}` and `/leaderboards/{gameId}/levels/{levelId}` return only paginated `data.entries` without a `myEntry` field. The app highlights and pins the player's row whenever present in the loaded page.

## Next step

Review the open questions with Eduard. When `hexablock-api` serves `/leaderboards`, run the end-to-end smoke test against it. Render the class diagram PNG and SVG files again before the delivery.

## Log

- 2026-12-08 — Automated session started from `N5-cliente-api.md` and `00-comun.md` on branch `feat/api-sync` (base `origin/fix/place-pieces`).
- 2026-12-08 — Number changed from 0021 to 0023: the numbers 0021 (stack audit), 0022 (preview), 0024 (drag), 0025 (save all) and 0026 (credits) are taken.
- 2026-12-08 — Request (original in Spanish): "Bring PR #46 up to date: merge `origin/main`, no rebase; resolve the conflicts keeping every `AI_USAGE.md` entry; renumber the task to 0023 and update every reference; run all checks and publish the branch; check that #46 targets the default branch; note in the PR description which `/leaderboards` endpoints it expects from the API and in which API branch `openapi.yaml` defines them. Do not mark it ready and do not merge it."
- 2026-12-08 — Merged `origin/main` (the stack squash-merged with the audit fixes, and #48). `sync_integration_test.dart` moved to the audited API (`AssetLinesCatalog`, presenters with a topology, `DiskAssetReader`); `CompositionRoot.buildApp` awaits `buildGraph` before it wires the sync. 582 tests pass; analyze, architecture, test names, `generate-ui --check`, coverage (engine 98.2 %, application 96.6 %) and the class model check pass.
- 2026-12-08 — Review before the merge (Claude Code, Claude Sonnet 5.5). Fixed: release builds now ask for the internet permission; the sync retries until no rejected entry is left (ADR-0009); a late leaderboard answer is ignored. Smoke test against the deployed API with the app's own adapters: register, sign in, level download (25 levels, none rejected) and progress sync of the four variants pass; `/leaderboards` is not deployed yet (api #40).
