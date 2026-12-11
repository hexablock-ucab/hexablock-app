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
- `packages/hexablock_engine/lib/src/core/capabilities/capability_set.dart` (whether undo and redo are offered at all; generic) and its test
- `packages/hexablock_application/lib/src/session/{figure_shape,game_session}.dart`, the package's export list and its test support
- `docs/ui/l10n/*.arb`, `app/lib/l10n/app_strings.g.dart`, `docs/domain-model.md`, `docs/diagrams/**`, `docs/ui/compare/onix-c/**`, `odd/tasks/0032-onix-block-c.md`, `AI_USAGE.md`

## Tasks

- [x] **T1** (S1) Step 7 — background, home, carousel and Continue, test first, captures, commit and push.
- [x] **T2** (S2) Step 8 — HUD of the four games, test first, captures, commit and push.
- [x] **T3** (S3) Step 21 — the other screens, captures, commit and push.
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
| S1 | `app/test/navigation/home_test.dart` (Continue text, Play and active dot per card, 48 × 48 header buttons, no overflow at 360 × 640); `docs/ui/compare/onix-c/home-*.png` (web build against the prototype at 390 × 844 and 360 × 640) | PASS, with the differences listed below |
| S2 | `app/test/game/hud_test.dart` (each game in ES and EN at 360 × 640: bar of 52 with back to home, name, subtitle, undo and redo only where offered, pause, no how-to button, 48 × 48 buttons; the figures in order in a row of 66; the stars in play for screen readers; back to home saves and leaves without asking); presenter, level and capability tests; `docs/ui/compare/onix-c/hud-*.png` | PASS, with the differences listed below |
| S3 | Every existing widget test of these screens passes unchanged (account, leaderboard, level select, settings, credits, licenses, navigation); `docs/ui/compare/onix-c/screen-*.png` (web build at 390 × 844 and 360 × 640; the prototype draws none of these screens) | PASS, with the differences listed below |

## Open questions

- Home: the prototype's «Tiempos, curvas y sonido» button is a prototype tool (§1), so the app leaves that space to the carousel and the dots sit lower.
- Home: the prototype embeds Geist as a variable woff2; the app uses the static TTFs of step 2, whose text runs about 3 % wider, so the taglines can wrap one word earlier.
- Home at 360: the three header buttons (§6.2 keeps ranking and account) leave less room than «HexaBlock Suite» needs at 27; the brand scales down instead of losing «Suite».
- Home: the thumbnails are the app's own small boards (§6.7 forbids copying the demo boards), drawn by each game's renderer and fitted to 85 % of the prototype's 280 × 230 frame.
- Home: a level game's status line shows the saved level and the total stars earned; the app keeps no «current level» apart from the saved game.

- HUD: back to home pops the game screen, the same as the system back gesture; a level game opened from its level select goes back to that level select, which keeps the order of screens the app already had.
- HUD: the punch of a figure, the loss animation of a star and the orb that reaches a figure belong to steps 11 to 15 and 17; the figures change without animation for now.
- HUD: a goal above 6 blocks fills 6 segments in proportion, so the bar keeps its 72 wide.
- HUD: the sync icon follows the home view model while the game is open; a guest sees none.
- Other screens: the prototype draws none of them, so they keep their structure and take the Ónix shapes from the theme: the background of §6.1 through `OnixScaffold`, a transparent bar, primary and secondary buttons (48 high, radius 14), segmented buttons and chips with a `line` edge and the chosen one in gold, cards of radius 18, fields of radius 14, sheets and dialogs of radius 28 with a `line-strong` edge, the toast of §2.4 as a floating snack bar, section headers as 12 muted labels.
- Other screens: the switch keeps Material's 52 × 32 size with the §2.4 colors; the prototype's 46 × 28 switch would need a widget of its own in every settings row.
- Licenses: Flutter's page takes the theme (Geist, colors, bar); its scaffold is not transparent, so it shows `surface` instead of the §6.1 gradient. Geist and the Kenney sounds were already in the registry and in `THIRD_PARTY_NOTICES.md`.
- Game entry (`home/game_entry_screen.dart`) is a placeholder no route opens; it takes the Ónix scaffold like the others.
- Class diagram images (`docs/diagrams/*.png`, `*.svg`) are not rendered again here: PlantUML is not installed. The `.puml` sources, the explorer and `docs/domain-model.md` are regenerated.

## Next step

`AI_USAGE.md` entry, draft pull request against `feat/onix-b` with the captures and the remaining differences.

## Log

- 2026-12-11 — Valentina Maza, relaying Eduard's prompt 4 of 6 to Claude Code (Opus 5.5), verbatim:
  > PROMPT 4 de 6 (inicio, HUD y demás pantallas)
  >
  > Antes de empezar, prepara el entorno tú mismo: junto a este repositorio deben estar hexablock-api y hexablock-workspace (si falta alguno, clónalo de https://github.com/hexablock-ucab/<nombre>). En hexablock-workspace haz git fetch, git checkout docs/trabajo-nocturno-2026-12-01 y git pull; si tiene cambios sin guardar, no los toques y avísame. Si falta alguna herramienta (Flutter, un navegador), instálala o dime qué hace falta.
  >
  > Después lee ../hexablock-workspace/prompts/2026-12-10/UI-onix.md y ejecuta el bloque C (pasos 7, 8 y 21) con las reglas de su sección «Prompt», incluida la de fidelidad. Rama feat/onix-c, creada desde feat/onix-b. Las pantallas deben tener la composición del prototipo, no la anterior de la app recoloreada. Aplica los cambios de las secciones 6.2, 6.3 y 6.7 de la especificación sin quitar ninguna función, acceso ni texto existente. Haz commit y push al cerrar cada paso. No uses AskUserQuestion ni subagentes.
- 2026-12-11 — Environment: `hexablock-api` and `hexablock-workspace` present; the workspace is on `docs/trabajo-nocturno-2026-12-01`, clean and up to date (4d2d51b). Flutter 3.47.8 runs in the `hb-flutter` Docker container; headless Chrome with device emulation over CDP captures the prototype and the web build.
- 2026-12-11 — Design (the user asked for no questions in this session): the figures row needs data the presenters do not give yet (Sort goal and star limits, Fit pars, stars in play, Merge top tile, the best score). `StatLine` grows a total, a note and a shape (figure, progress, stars, best) so each presenter declares its columns and the screen draws them with no condition on the variant (C-20); the levels answer the questions the presenter asks (goal, move limit of a star count, pars) without any rule change; the best score comes from the game card the app already loads.
- 2026-12-11 — Step 8: red `16b869c` (HUD widget tests: the keys of the bar and the figures do not exist) and `cfadebb` (level queries, capability offer and presenter figures). `StatLine` grows a `FigureShape` (plain, goal, stars, clock, best), a total, a clock limit and a note; `HudFigure` in the adapters builds them; `SortPresenter.forLevel` and `FitPresenter.forLevel` read the level the module already builds; `CapabilitySet.offersUndo/offersRedo` tell the screen which buttons the game has. The screen draws `GameBar` and `FiguresRow` from that data with no condition on the variant. The Fit time star is a stars figure whose clock limit is the par: the screen counts the clock and drops one star when it passes the limit, so the star leaves live, not on the next move. How to play left the bar; it stays in the pause sheet and on the level select. The HUD labels follow spec §9.2 (`hud*` keys); the old `stat*` keys stay, the leaderboard still uses them. Geist has no ★, so `starredText` draws each ★ of a note or of the home status line as the star icon in the text's color. Captures side by side with the prototype in `docs/ui/compare/onix-c/hud-<game>-<width>.png`; all checks green (app 125 tests).
- 2026-12-11 — Step 7: red `ce1cfac` (the home test cannot compile without the carousel, Play and dot keys). Home rebuilt from the prototype's `.home-top`, `.cont`, `.carousel`, `.card` and `.dots`: `OnixBackground` (§6.1), `OnixIconButton`, `OnixButton`, `OnixChip`, `OnixStars`, `StrokeIcon` with the prototype's SVG paths, `SyncIcon` (four states), a horizontal list with centre-snap physics at the prototype's snap points, thumbnails from the composition root drawn by each game's renderer. The test API swipes the carousel to a card before tapping it. 116 app tests pass; architecture, test names, generate-ui and class model checks pass.
- 2026-12-11 — Step 21: the six screens of §6.7 change `Scaffold` for `OnixScaffold`; `HexaBlockTheme` gains the §2.4 component themes (bar, filled, outlined, text and icon buttons, segmented button, chip, switch, card, list tile, divider, dialog, bottom sheet, snack bar, input, progress), so every screen keeps its fields, buttons, states and texts and only its look changes. No new test: the step changes no behavior, and its «done when» asks that the existing widget tests pass. Captures in `docs/ui/compare/onix-c/screen-<screen>-<width>.png`.
