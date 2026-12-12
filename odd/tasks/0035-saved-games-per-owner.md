# 0035 — Saved games per account and guest

- **Status:** Verifying
- **Owner:** Eduard Velasco
- **Branch / PR:** `fix/saved-games-per-owner` · #61
- **Requirements:** FR-11, FR-16, FR-19, NFR-02, C-24a, C-24c, C-25
- **ADRs:** 0009 (amended: §6), 0007, 0010, 0012

## Objective

On a shared phone, each account and the guest see, continue and change only their own saved games.

## Problem

Ali reported it: account A leaves games halfway and signs out, account B signs in and loads A's games. `saved_games` was keyed by `game_id` only, and `last_played` held a single row for the whole device. ADR-0009 scoped the progress by owner but not the saved games.

## Scope

- In scope: the rule in ADR-0009 §6; `ISavedGameRepository`, its drift adapter and the migration of the tables; the use cases that read or write saved games; the class model.
- Out of scope: the API and its contract; adopting the guest's game when signing in (compared in ADR-0009 §6); who receives the *result* of a game when the account changes before it ends (see *Open questions*).

## Specs

- **S1** (FR-11, FR-16): Given account A left a game halfway, when account B signs in on the same phone, then B sees no saved game of A on home or in level select, and "Continue" does not offer it (FR-19).
- **S2** (FR-16): Given A and B each left a game of the same variant, when A signs in again, then A finds its own game.
- **S3** (FR-11, FR-16): Given the guest left a game, when an account signs in, then it does not see it; when it signs out, then the guest's game is offered again.
- **S4** (FR-16): Given A opened a game and the account changed before it ended, when the game is paused, left or over, then only A's saved game changes.
- **S5** (FR-16): Given a database of version 1 or 2 with saved games, when the app opens it, then every saved game and the last game played belong to the guest.

## Allowed edit surfaces

- `packages/hexablock_application/`, `packages/hexablock_adapters/`, `app/lib/composition_root.dart`, `app/test/`
- `docs/adr/0009-offline-sync.md`, `docs/domain-model.md`, `docs/diagrams/`, `README.md`, `AI_USAGE.md`, `odd/tasks/0035-saved-games-per-owner.md`

## Tasks

- [x] **T1** (S1–S5) Failing tests first, in their own commit.
- [x] **T2** (S1–S4) Owner in the port, the use cases and `SessionManager`.
- [x] **T3** (S1–S3, S5) Owner in the drift tables, with the migration to version 3.
- [x] **T4** ADR-0009 §6, class model and its generated files, README.
- [x] **T5** `AI_USAGE.md` entry.
- [ ] **T6** Render the images of the three class views that changed (see *Open questions*).

## Verification

```bash
dart format --output=none --set-exit-if-changed .
flutter analyze --fatal-infos
node tool/run-tests.mjs
node tool/check-architecture.mjs
node tool/check-test-names.mjs
node tool/check-coverage.mjs
node tool/class-model/generate.mjs --check
node --test "tool/**/*.test.mjs"
```

| Spec | Evidence | Verdict |
|---|---|---|
| S1 | `saved_games_per_owner_test.dart` (use cases) and `saved_games_per_account_test.dart` (the whole app over the real drift repository) | Pass |
| S2 | Both files: `…_when_an_account_signs_in_again`, `…_when_its_account_signs_back_in`; `should_keep_one_saved_game_per_owner_when_they_play_the_same_variant` in drift | Pass |
| S3 | `should_keep_the_guest_game_apart_when_an_account_signs_in`, `should_offer_the_guest_game_again_when_the_account_signs_out` | Pass |
| S4 | `should_save_for_whoever_started_the_game_when_the_account_changes_before_leaving` / `…_pausing`, `should_keep_the_saved_game_of_the_new_account_when_a_game_started_by_another_ends` | Pass |
| S5 | Migration tests in `drift_persistence_test.dart`, from version 1 and from version 2, and one that stops the upgrade halfway | Pass |

Mutation check: with the drift repository ignoring the owner, both app tests and four drift tests fail; with `SessionManager` not keeping the owner, six use-case tests fail.

## Open questions

- Adopt the guest's game when signing in, with confirmation? Applied: no (ADR-0009 §6).
- FR-16 says "one saved game per variant". The ADR reads it as one per owner and variant. Making the requirement say so means the same change in both repositories.
- When the account changes during a game, the saved game stays with whoever opened it, but the *result* still goes to the account signed in when the game ends (`ApplyMoveUseCase`, existing behavior; ADR-0009 §5 and §6).
- The images of `class-diagram-adapters`, `class-diagram-application` and `class-diagram-application-ports` need PlantUML, which this machine does not have.

## Next step

Review the pull request and answer the open questions; render the three images.

## Log

- 2026-12-12 — Eduard Velasco, through an orchestrating session (prompt): "Lee y ejecuta completo […] prompts/2026-12-11/7-app-partidas-guardadas-por-propietario.md (enunciado: problema, regla en el ADR-0009, TDD, entregables). […] TDD con commit rojo primero […]. Termina en un PR abierto SIN fusionar (gh pr create) con tabla hallazgo -> cambio -> pruebas y 'Preguntas abiertas para Eduard' primero."
- 2026-12-12 — Task brief of 2026-12-11 (prompt): "En un teléfono: inicia sesión en la cuenta A, deja partidas a medias, cierra sesión, inicia sesión en la cuenta B y B carga las partidas de A. […] Regla primero, en una enmienda al ADR-0009 […]: la clave pasa a (propietario, `game_id`), propietario = `userId` o invitado. Cada cuenta ve solo sus partidas guardadas; las del invitado quedan separadas y vuelven al jugar como invitado; cerrar sesión no borra nada; una partida guardada es un único estado en curso y no se fusiona […]. Compara en el ADR la alternativa de adoptar la partida del invitado al iniciar sesión […]; recomienda una. Si dudas, aplica la estricta y deja la duda en 'Preguntas abiertas para Eduard'."
- 2026-12-12 — Decision by the AI under the brief (strict rule when in doubt): the guest's game is not adopted; a game belongs to whoever opened it, because the settings of an open game lead to the account screen; `last_played` also gets an owner, because "Continue" (FR-19) showed the other account's game too.
- 2026-12-12 — Red commit `4b89749`, green commit `2abd9e8`.
- 2026-12-12 — `architecture-reviewer`: approve with suggestions, no blocker. Applied: ADR §6 says who receives the result of a finished game; a test of an interrupted upgrade. Not applied: passing the owner from `ContinueGameUseCase` to `StartGameUseCase` (a token that expires between the two calls only starts the new game as the guest) and making the player of `ListGamesUseCase` required (the app always passes it).
