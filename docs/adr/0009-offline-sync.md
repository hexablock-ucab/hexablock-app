# ADR-0009: Offline-first play, client synchronization, and incremental level download

- **Status:** Accepted
- **Date:** 2026-11-28
- **Proposed by:** Ali Dahouk, Eduard Velasco
- **Deciders:** Eduard Velasco, Ali Dahouk, Valentina Maza, through the review of the pull request that sets this status
- **Amended:** 2026-12-12 (task 0035): §6, saved games belong to an owner. It completes §1 and §5, which scoped only the progress.
- **Requirements:** C-05, C-22, C-24, C-26, FR-04, FR-08, FR-11, FR-12, FR-14, FR-15, FR-16, FR-19, FR-20, FR-21, FR-23, NFR-02, NFR-03, NFR-05, NFR-06

## Context

HexaBlock Suite must launch and play all four variants cleanly in airplane mode, with or without a user account (FR-04, FR-08, FR-11, FR-15). ADR-0007 fixed the local storage technologies behind layer-2 ports (drift/SQLite, `shared_preferences`, and `flutter_secure_storage`).

To connect this offline-first client to `hexablock-api` without breaking Clean Architecture or duplicating backend rules, the app needs a clear policy for:

1. **What is stored locally and when sync runs** so gameplay never blocks on the network.
2. **How local and remote progress reconcile** without losing offline records or duplicating server merge rules (FR-12, FR-21).
3. **How achievement timestamps are recorded** offline while staying valid under the API's future-date check.
4. **How new or updated levels are downloaded incrementally** (`FR-14`), ordered with bundled levels, and validated against corrupt remote payloads.
5. **How guests transition to signed-in accounts** and how expired tokens (`401`) are handled without losing local data.

This ADR defines the client-side offline and sync architecture, paired with `hexablock-api` ADR-0008 and aligned with the API contract (`hexablock-api/docs/openapi.yaml`).

## Decision

### 1. Local storage responsibilities and sync triggers

Building on ADR-0007, all local persistence stays behind layer-2 ports in `packages/hexablock_application` implemented by adapters in `packages/hexablock_adapters`:

- **Drift (SQLite):**
  - Per-`gameId` player progress, scoped by `userId` (`null` for guest): `highScore` and `highScoreAt` for endless variants (`hexa-lines`, `hexa-merge`); completed levels with best `stars`, `moves`, `seconds` (`hexa-fit`) or informative `score` (`hexa-sort`), and `achievedAt` for level-based variants.
  - A per-(`userId`, `gameId`) **pending-sync flag** set whenever local progress improves offline or a previous sync did not finish.
  - Downloaded level definitions stored as the same JSON document format as bundled assets (`docs/schemas/level.schema.json`), keyed by `levelId` and `version`.
  - The level sync cursor (`updatedAfter`), storing the last server-issued `data.syncedAt` UTC timestamp returned by `GET /api/v1/levels`.
  - Saved in-progress game snapshot (Memento) for Hexa Lines and Hexa Merge (FR-16). Saved games are strictly device-local and are never synced to the API.
- **`flutter_secure_storage`:** stores only the Bearer JWT (`accessToken`) of the active session.
- **`shared_preferences`:** stores user preferences (sound, music, language, theme, tile symbols). Preferences are strictly device-local and are never synced.

**When synchronization runs:**

- **Progress sync (`SyncWithServerUseCase` / `SyncService` -> `PUT /api/v1/progress/sync` via `IProgressGateway`):** runs only when the player has a stored session in `ISessionStore` and network connectivity:
  1. Immediately after registration (`POST /api/v1/auth/register`) or sign-in (`POST /api/v1/auth/login`), syncing every variant so guest progress merges with the account at once.
  2. When the app starts, when the player returns to the home screen and when network connectivity is restored, syncing every variant, with or without pending items: a device that holds no progress of the account (a reinstall, a second device, a first pull that failed) has nothing pending and would never receive it (FR-12). Amended on 2026-12-12.
  3. In the background right after completing a level or finishing a game (victory/defeat), never blocking navigation or showing errors when offline.
  4. On demand when the player triggers a manual sync from the account/settings UI.
- **Level sync (`SyncWithServerUseCase` / `SyncService` -> `GET /api/v1/levels?updatedAfter=...` via `ILevelGateway`):** public endpoint (no token required). Runs in the background on app startup (without delaying home screen rendering), on sign-in, on connectivity recovery, or on demand.
- **Cold-start resilience:** because the deployed backend runs on Render's free tier with a 30–50 s cold start (`hexablock-api` ADR-0007), the HTTP gateway adapter configures a request timeout greater than the cold-start window (for example 60 s) or applies bounded retry on timeout, while keeping all sync traffic asynchronous so gameplay never blocks.
- **UI feedback:** the app displays a non-intrusive sync status indicator (`synced`, `pending`, `offline`) driven by view models; network timeouts or offline states leave the pending flag intact and never interrupt play.

### 2. Server-only merge (`PUT /api/v1/progress/sync`) with local non-regression

- While offline, the app's local progress model (`IProgressModel`) enforces **local non-regression**: a worse run never overwrites a better local high score or better local level result.
- **Cross-session and cross-device merge lives exclusively in the API** (FR-12, FR-21, `hexablock-api` ADR-0004 and ADR-0008). The client does not re-implement `PlayerProgress.mergeWith`.
- For each pending `gameId` after a game ends, and for every variant in the other cases, `SyncWithServerUseCase` sends the local progress snapshot to `PUT /api/v1/progress/sync` through `IProgressGateway`:
  - **Endless variants (`hexa-lines`, `hexa-merge`):** sends `{ gameId, highScore, highScoreAt }` (or `{ gameId }` alone when local progress is empty to pull remote progress). The API keeps the higher `highScore`, breaking ties by the earlier `highScoreAt` (`RANK-1`).
  - **Level-based variants (`hexa-fit`, `hexa-sort`):** sends `{ gameId, levels }` containing completed levels only. The API returns the union of completed levels, keeping the better result per level under **`RANK-1`** (`stars` DESC, `moves` ASC, `seconds` ASC for `hexa-fit`, `achievedAt` ASC, with `score` as final tie-breaker in `LevelResult.isBetterThan`).
- Because the API merge is **commutative and idempotent**, retrying after a dropped connection is always safe. Upon `200 OK`, the app must not blindly overwrite local storage or clear the pending flag, because the player may have achieved a better record while the request was in flight. To decide whether to keep a local record and whether to clear the pending flag, the app reuses the exact same `IProgressModel.isBetter` comparison it already uses for local non-regression—it does **not** introduce a second client-side merge algorithm. Each entry in the server response is reconciled through `IProgressModel.isBetter` so no better in-flight local record is lost, and the pending-sync flag is cleared **only if** local progress holds no record strictly better than the server response; otherwise the pending flag remains set for the next sync.

### 3. Device timestamps, future-date validation, and permanent sync errors

- Whenever a player achieves a new high score or best level result, the app records the device's current UTC timestamp (`highScoreAt`, `achievedAt`) via the injected `Clock` port (pure-Dart domain port in `hexablock_engine`, keeping tests deterministic per NFR-03/NFR-05).
- The API rejects timestamps more than **5 minutes (300 seconds)** ahead of server UTC time with `400 VALIDATION_ERROR` (`hexablock-api` ADR-0008).
- If `PUT /api/v1/progress/sync` fails with a permanent client error such as `404 LEVEL_NOT_FOUND` or `400 VALIDATION_ERROR` (for example a future timestamp or a level unknown to the server), the app logs the error, never crashes, and keeps all local records intact. To prevent a single rejected item from permanently blocking the rest of the `gameId`, the client omits the offending entry named in `error.details` from the outbound sync payload while retaining the local record on the device, allowing the remaining valid entries to sync.

### 4. Incremental level download, versioning, ordering, and fault isolation

- Bundled levels of Hexa Fit and Hexa Sort (FR-04) and levels downloaded from `GET /api/v1/levels` (FR-14) share the exact same JSON format (`docs/schemas/level.schema.json`), so one reader/builder pipeline handles both.
- `SyncWithServerUseCase` calls `GET /api/v1/levels` via `ILevelGateway`, passing the stored `updatedAfter` cursor when present (and optional `gameId` when syncing one variant).
- **Cursor handling:** the app persists `data.syncedAt` (server UTC timestamp) returned by the API as the next `updatedAfter` cursor; it never generates `updatedAfter` from the device clock. Duplicate items at the inclusive `updatedAt >= updatedAfter` boundary are safely ignored by version comparison.
- **Version precedence and list ordering:**
  - When combining bundled assets and drift-stored downloaded levels, for any `levelId` the app always selects the entry with the highest `version`. A downloaded level overwrites a local cached copy only when `remote.version > local.version`.
  - Newly downloaded levels are ordered by `number` ASC and appear at the end of the variant's progression list (`LEVEL-1`), preserving sequential unlocking (level 1 unlocked; completing level `n` unlocks `n + 1`).
- **Per-level fault isolation:** every downloaded level document is validated through the variant's domain builder (`FitLevelBuilder` or `SortLevelBuilder`, ADR-0006), which enforces the level-format domain and geometric rules (`L1`, `L2`, `F1`–`F5`, `S1`, `S2`, registered topology via `TopologyRegistry`, and palette membership via `TileColor`) **before** saving to drift; JSON Schema validation remains the responsibility of the API. If a remote level fails validation or references an unknown topology, the app discards only that level, logs the failure, persists all valid levels from the same response, and finishes sync without error.

### 5. Guest play, account isolation, and `401` handling without data loss

- **Guest mode (FR-11, FR-15):** players can play every variant offline indefinitely without an account. Progress is saved in drift under `userId = null` and marked pending.
- **Per-account scoping and guest -> signed-in transition:** local progress in drift is associated with a `userId` (`null` = guest) so accounts sharing a device never mix. When a player registers (`POST /api/v1/auth/register`) or signs in (`POST /api/v1/auth/login`) as account `X`, the API immediately returns a Bearer JWT (FR-20; default 7-day lifetime, no refresh tokens). The app saves the session via `ISessionStore` (`flutter_secure_storage`) and runs `SyncWithServerUseCase` (progress across all variants and incremental levels), merging guest progress (`userId = null`) together with `X`'s local progress and storing the reconciled result under `X`. Progress stored locally for any other account `Y` remains on the device untouched, is never uploaded under `X`, and is shown again if `Y` signs in later.
- **Manual sign-out and `401 UNAUTHORIZED`:**
  - On manual sign-out, or whenever any protected API call returns `401 UNAUTHORIZED` (expired or invalid JWT), the client clears **only** the stored session via `ISessionStore` (`flutter_secure_storage`).
  - Local progress in drift (still scoped to its `userId`), pending-sync flags, downloaded levels, saved games, and `shared_preferences` remain completely untouched. New offline play while signed out is recorded under `userId = null` (guest).
  - On `401`, the app drops back to offline/guest mode seamlessly, shows a non-blocking prompt inviting the player to sign in again, and reconciles guest (`null`) plus the account's pending progress once re-authenticated.

### 6. Saved games belong to an owner (amendment of 2026-12-12)

**Problem.** §5 scopes the progress by `userId` (`null` = guest), but §1 and §5 said nothing about who owns a saved game. The table held one row per `gameId`, so on a shared phone an account loaded, overwrote and discarded the games in progress of the account that played before it. The same happened with the last game played ("Continue", FR-19).

**Rule.**

- A saved game is keyed by **(owner, `gameId`)** and the last game played by **owner**. The owner is the one of §5: the `userId` of a valid session, or the guest. "One saved game per variant" (FR-16) means one per owner and variant.
- Each owner sees, continues, replaces and discards **only its own** saved games. The guest's stay apart while an account is signed in and are offered again when the player plays as a guest.
- Signing in, signing out or a `401` deletes and moves nothing: each account finds its games when it signs in again on that device.
- A game belongs to **whoever opened it**. If the account changes while the game is open (sign-in from the settings, an expired token), then pausing, leaving or ending it still acts on the saved game of the owner who opened it, so a saved game never changes hands by accident. The *result* of a finished game keeps following §5: it is recorded for the player who is signed in when the game ends, or for the guest.
- A saved game is one state in progress, so it is **never merged**, neither between two accounts nor between the guest and an account. There is no better half of two boards to keep. Progress and records are different: the API merges them with `RANK-1` (§2), which keeps the better score or the better stars.
- Saved games stay on the device and are never sent to the API (§1); the API contract does not change.

**Existing data.** Version 3 of the local database adds `owner_id` to the key of `saved_games` and `last_played`. Earlier versions did not record who played, so their rows become the guest's: no saved game is lost and no account receives a game that may be someone else's. The whole upgrade runs in one transaction, so an app closed halfway repeats it from the untouched tables.

**Alternative: adopt the guest's game when signing in.** The account would receive the guest's saved game of a variant, only if it has none of that variant and the player confirms it.

| Criterion | Strict separation (recommended) | Adoption with confirmation |
|---|---|---|
| A player who starts as a guest and then creates an account | Finds the records in the account (§5); the game in progress waits in guest mode | Continues the game in progress in the account |
| Another person signs in on a shared phone | Never receives the guest's game | Is offered a game that is not theirs, and one tap takes it away from the guest |
| Rule to explain and test | One: each owner has its own games | Depends on the variant, on whether the account has a saved game, and on the answer |
| Screens | No change | A new dialog after sign-in, up to once per variant, in both languages |
| Requirements | FR-11 limits the account to syncing progress and leaderboards; FR-16 keeps the saved game on the device | No requirement asks for it |

The strict rule is the recommendation: it fixes the reported defect for every combination of owners, and adoption would open the same door again between the guest and an account. Adoption can be added later as one use case, without a change in the tables, because the owner is already part of the key.

## Alternatives considered

| Option | Why not |
|---|---|
| Require an account or network connection before playing | Violates FR-11 and FR-15; blocks offline play and airplane-mode demos. |
| Re-implement server merge rules inside the Flutter client | Duplicates `RANK-1` logic across two codebases and risks drift; FR-12 and `hexablock-api` ADR-0004 designate the API as the sole merge authority. |
| Abort the entire level sync batch when one remote level fails validation | One malformed remote level would block all valid new levels from reaching players; per-item validation via `FitLevelBuilder` and `SortLevelBuilder` isolates bad data cleanly. |
| Clear local drift tables on sign-out or `401` | Destroys offline progress accumulated after token expiration, violating FR-15 and risking irreversible data loss. |
| Sync in-progress games (FR-16) or device preferences to the API | Out of scope, adds schema/conflict complexity for ephemeral UI/session state, and is not requested by FR-12 or FR-21. |
| Compute `updatedAfter` from the phone's local clock | Device clock skew ahead of the server would silently skip levels created or updated in the skew window; storing server-provided `data.syncedAt` avoids this completely. |

## Consequences

- `packages/hexablock_application` defines pure-Dart output ports (`IProgressGateway`, `ILevelGateway`, `ISessionStore`, `IProgressRepository`, `ILevelRepository`) and uses the domain's `Clock` port (`packages/hexablock_engine`) with zero imports of `http`, `drift`, or `flutter_secure_storage` (C-05, NFR-03). `ConnectivityStatus` is not yet part of `docs/domain-model.md` (PR #30) and will be added as a new pure-Dart output port in `packages/hexablock_application` when implementing synchronization to detect connectivity recovery and feed the sync status indicator.
- `IProgressRepository` (currently keyed only by `gameId` and `levelId` in `docs/domain-model.md`) must be extended during the synchronization task with an owner parameter (`userId?`, where `null` represents guest progress) and a per-`(userId, gameId)` pending-sync marker so accounts sharing a device never mix their local progress.
- `ISavedGameRepository` receives the owner in every operation, and `SessionManager` keeps the owner of the active game, so `LeaveGameUseCase`, `PauseGameUseCase` and `ApplyMoveUseCase` act on the saved game of whoever opened it (§6).
- A player who was signed in before the upgrade to version 3 finds the games saved until then in guest mode, not in the account (§6).
- Replacing the backend HTTP client or switching away from drift before the defense (C-31, NFR-02) stays confined to `packages/hexablock_adapters` and the composition root in `app/`.
- Integration tests with drift's in-memory database and stubbed HTTP/clock ports (C-24a, C-24c) must cover: offline play followed by sync, in-flight local improvement preserved via `IProgressModel.isBetter` without clearing the pending flag, guest-to-login merge without mixing another account's local progress, `401` keeping local progress and pending flags intact, omitting a rejected entry on `404`/`400` without losing local data, and discarding an invalid remote level while saving valid ones in the same batch.
- Contract tests on the client side validate DTO serialization/deserialization against `hexablock-api/docs/openapi.yaml` (C-26).

## References

- `hexablock-api` `docs/adr/0008-offline-sync.md` — paired backend ADR (server-side `PlayerProgress.mergeWith`, `PlayerProgress.fromSubmission` with `ClockSkewTolerance`, `syncedAt` cursor, JWT lifetime).
- `hexablock-api` ADR-0007 — deployment on Render (30–50 s free-tier cold start).
- `hexablock-api` `docs/openapi.yaml` — REST API contract (D5).
- `docs/adr/0006-board-and-level-builder-in-the-domain.md` — `FitLevelBuilder` and `SortLevelBuilder` validation for both bundled and downloaded levels.
- `docs/adr/0007-local-data-and-view-models.md` — local persistence stack (drift, `shared_preferences`, `flutter_secure_storage`) and plain-Dart view models.
- Martin, *Clean Architecture* (2017), chapter 22 (The Clean Architecture) and chapter 30 (The Database Is a Detail).
