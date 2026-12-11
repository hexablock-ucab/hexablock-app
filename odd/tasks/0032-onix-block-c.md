# 0032 — Ónix UI Block C (steps 7, 8 and 21: home, HUD and the other screens)

- **Status:** In progress
- **Owner:** Eduard Velasco
- **Branch / PR:** `feat/onix-c` (from `feat/onix-b`) · draft PR
- **Requirements:** FR-01, FR-10, FR-11, FR-13, FR-15, FR-16, FR-17, FR-18, FR-19, NFR-02, NFR-07, C-20, C-25, C-31
- **ADRs:** ADR-0002, ADR-0003, ADR-0004, ADR-0009

## Objective

The home, the game HUD and the screens the prototype does not draw look like the approved prototype `ronda-2.html` and follow `ESPECIFICACION-IMPLEMENTACION.md` §6.1, §6.2, §6.3 and §6.7, without losing any function, access or text the app already has.

## Problem

The home is a Material list of cards, the game screen uses a Material `AppBar` and a wrapping row of statistics, and the other screens are stock Material. The prototype composes a header, a Continue card, a carousel with board thumbnails and dots, a 52 high bar and a 66 high row of figures with sub-lines, goal segments and stars in play.

## Scope

- **In scope (§15):**
  - Step 7: background (§6.1), home header with ranking, account or sync and settings, Continue, carousel with thumbnails drawn by the game renderers, status line, saved-game chip, Play and dots (§6.2).
  - Step 8: HUD of the four games (§6.3): back to home, name, subtitle, sync icon (four states), undo, redo, pause; the figures row per game with sub-lines, goal segments and stars in play.
  - Step 21: account, leaderboard, level select, game entry, settings, credits and licenses restyled with the tokens, Geist, the §6.1 background and the §2.4 shapes (§6.7).
- **Out of scope:** drag (step 9), per-game animations (10–13), sheets (14), effects (15), hint (16), reduced motion (17), sound (18), haptics (19), symbols (20); engine rules.

## Specs

- **S1** (§6.1, §6.2; FR-01, FR-11, FR-13, FR-19, NFR-07b, NFR-07d): the home shows the brand, the three 48 × 48 buttons, Continue only when a game was played (with «‹Juego› · nivel N · partida guardada» or «‹Juego› · partida guardada»), one carousel card per game in registration order (name, tagline, thumbnail, status line, «Partida guardada» chip, Play) and one dot per card; the active dot follows the carousel; nothing overflows at 360 × 640; side-by-side captures at 390 × 844 and 360 × 640 against the prototype.
- **S2** (§6.3; C-20, FR-15, FR-16, FR-17, NFR-07b, NFR-07c, NFR-07d, NFR-07e): the game bar holds back to home (no confirmation, the game saves itself), name, subtitle, sync icon (synced, syncing, offline; hidden for a guest), undo and redo where the game offers them, and pause; «Cómo jugar» opens from the pause sheet and stays on the level select; the figures row shows each variant's columns as the presenter declares them, with no condition on the variant in the screen; widget tests of each HUD in Spanish and English at 360.
- **S3** (§6.7; FR-10, FR-13, FR-18): every listed screen uses the tokens, Geist, the background and the §2.4 shapes, and keeps every field, button, message, state and text; the existing widget tests pass.

## Allowed edit surfaces

- `app/lib/**` (screens, `common/onix/**`, theme, composition root), `app/test/**`
- `packages/hexablock_application/lib/src/session/session_view.dart` and its tests (the figures of the HUD)
- `packages/hexablock_adapters/lib/src/variants/**` and their tests (presenters declare the HUD figures)
- `packages/hexablock_engine/lib/src/variants/hexa_sort/sort_level.dart`, `packages/hexablock_engine/lib/src/variants/hexa_fit/fit_level.dart` (queries the HUD reads; no rule changes) and their tests
- `docs/ui/l10n/*.arb`, `app/lib/l10n/app_strings.g.dart`, `docs/domain-model.md`, `docs/diagrams/**`, `docs/ui/compare/onix-c/**`, `odd/tasks/0032-onix-block-c.md`, `AI_USAGE.md`

## Tasks

- [ ] **T1** (S1) Step 7 — background, home, carousel and Continue, test first, captures, commit and push.
- [ ] **T2** (S2) Step 8 — HUD of the four games, test first, captures, commit and push.
- [ ] **T3** (S3) Step 21 — the other screens, captures, commit and push.
- [ ] **T4** `AI_USAGE.md` entry and PR with captures and the list of remaining differences.

## Verification

```bash
dart format --output=none --set-exit-if-changed .
flutter analyze --fatal-infos
node tool/run-tests.mjs
node tool/check-architecture.mjs
node tool/check-test-names.mjs
node tool/class-model/generate.mjs --check
node tool/generate-ui.mjs --check
node --test "tool/**/*.test.mjs"
```

Flutter 3.47.8 runs in Docker (this Mac runs macOS 13.6, which cannot run Dart 3.13).

| Spec | Evidence | Verdict |
|---|---|---|
| S1 | | |
| S2 | | |
| S3 | | |

## Open questions

## Next step

Step 7: home.

## Log

- 2026-12-11 — Valentina Maza, relaying Eduard's prompt 4 of 6 to Claude Code (Opus 5.5), verbatim:
  > PROMPT 4 de 6 (inicio, HUD y demás pantallas)
  >
  > Antes de empezar, prepara el entorno tú mismo: junto a este repositorio deben estar hexablock-api y hexablock-workspace (si falta alguno, clónalo de https://github.com/hexablock-ucab/<nombre>). En hexablock-workspace haz git fetch, git checkout docs/trabajo-nocturno-2026-12-01 y git pull; si tiene cambios sin guardar, no los toques y avísame. Si falta alguna herramienta (Flutter, un navegador), instálala o dime qué hace falta.
  >
  > Después lee ../hexablock-workspace/prompts/2026-12-10/UI-onix.md y ejecuta el bloque C (pasos 7, 8 y 21) con las reglas de su sección «Prompt», incluida la de fidelidad. Rama feat/onix-c, creada desde feat/onix-b. Las pantallas deben tener la composición del prototipo, no la anterior de la app recoloreada. Aplica los cambios de las secciones 6.2, 6.3 y 6.7 de la especificación sin quitar ninguna función, acceso ni texto existente. Haz commit y push al cerrar cada paso. No uses AskUserQuestion ni subagentes.
- 2026-12-11 — Environment: `hexablock-api` and `hexablock-workspace` present; the workspace is on `docs/trabajo-nocturno-2026-12-01`, clean and up to date (4d2d51b). Flutter 3.47.8 runs in the `hb-flutter` Docker container; headless Chrome with device emulation over CDP captures the prototype and the web build.
- 2026-12-11 — Design (the user asked for no questions in this session): the figures row needs data the presenters do not give yet (Sort goal and star limits, Fit pars, stars in play, Merge top tile, the best score). `StatLine` grows a total, a note and a shape (figure, progress, stars, best) so each presenter declares its columns and the screen draws them with no condition on the variant (C-20); the levels answer the questions the presenter asks (goal, move limit of a star count, pars) without any rule change; the best score comes from the game card the app already loads.
