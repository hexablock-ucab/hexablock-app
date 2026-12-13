# 0034 — Ónix UI Block E (steps 18 and 16: sound and the idle hint)

- **Status:** Done (in review)
- **Owner:** Eduard Velasco
- **Branch / PR:** `feat/onix-e` (from `feat/onix-d`) · draft PR, paired with hexablock-api #54
- **Requirements:** FR-09, FR-70 (new), NFR-02, NFR-07, C-06, C-20, C-31
- **ADRs:** ADR-0002, ADR-0003, ADR-0004

## Objective

The app sounds like the approved prototype `ronda-2.html`, and a player who makes no first move sees one (`ESPECIFICACION-IMPLEMENTACION.md` §10, §13 and §15, steps 18 and 16).

## Scope

- **In scope:** the recipes and files of the sounds and the music, `AudioManager`, the credits; FR-70 in the two `requirements.md` and the idle hint in the four games.
- **Out of scope:** engine rules; any other difference of blocks A to D.

## Specs

- **S18** (§10; FR-09, C-06, NFR-02): each `GameMoment` sounds like the prototype. `docs/ui/audio/synth/generate.py` writes every file from the prototype's recipes; Kenney's button, switch and turn sounds keep their files, levelled to the table. Effects play in low latency, up to three voices; the music is one loop that stops while the app is hidden; «Efectos» and «Música» turn each one off.
- **S16a** (§13; FR-70): FR-70 is in `docs/requirements.md` of both repositories, with the same text.
- **S16b** (§13; FR-70): given a new game and no first move, when 6 seconds pass with no sheet open and nothing playing, a hand shows a valid move in up to three cycles of 2400 ms, 1600 ms apart, in silence.
- **S16c** (§13; FR-70): a touch takes the hint away at once; once it has shown in a game it waits 20 seconds without a touch to come back, also after its last cycle or the pause; after the first accepted move of that game it does not come back. A restarted game starts over.
- **S16d** (§8, NFR-07): with reduced motion the hand stays on the piece, with a dashed way to the target, and everything fades in 300 ms.

- **S21** (FIT-5, FR-44): the clock of the HUD counts only while the time of the game runs: not before the first accepted action, not while paused, and from the saved time in a game that continues.
- **S22** (§7.2; FR-52, FR-53): a Sort tile in motion is hidden by the stacks in front of the cell it is over.

## Allowed edit surfaces

- `app/lib/**`, `app/test/**`, `app/assets/audio/**`
- `docs/ui/audio/**`, `docs/ui/l10n/**`, `docs/ui/compare/onix-e/**`, `docs/requirements.md`, `docs/domain-model.md`, `docs/diagrams/**`, `docs/EXTENSIBILITY.md`, `README.md`, `THIRD_PARTY_NOTICES.md`, `AI_USAGE.md`, this document
- `packages/hexablock_adapters/**`: only `GameViewModel.swipeMoves` and its test
- `tool/serve-web.mjs` and its test (the preview did not play the sounds)
- `packages/hexablock_engine/lib/src/core/**` and `packages/hexablock_application/lib/src/session/**`: only whether the time runs (S21)
- `.github/workflows/ios-unsigned.yml`, `docs/ios-sideload.md`: the address of the API
- hexablock-api: `docs/requirements.md` and `AI_USAGE.md`

## Tasks

- [x] **T1** (S18) Sounds and music.
- [x] **T2** (S16a) FR-70 in the two catalogs.
- [x] **T3** (S16b to S16d) Idle hint.
- [x] **T4** README, `docs/EXTENSIBILITY.md`, class model.
- [x] **T6** (S21, S22) Fixes from the play test on a phone; the address of the API in the unsigned IPA.
- [x] **T5** `AI_USAGE.md` entry, captures and draft PR.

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

| Spec | Evidence | Verdict |
|---|---|---|
| S18 | `sounds_test.dart`, `game_sounds_test.dart`, `audio_manager_test.dart`, `sound_player_test.dart`. 26 sounds rendered with the prototype's own code and compared with ours: same level within 0.4 dB, same pitch, envelope correlation of 0.996 or more. In a browser, the release build played the button, the lift and the drop | Pass; not heard on a phone |
| S16a | `diff` of the two files: equal | Pass |
| S16b, S16c | `idle_hint_test.dart`, `hint_motion_test.dart`; `docs/ui/compare/onix-e/hint-390.png` and `hint-360.png` | Pass |
| S21 | `game_stopwatch_test.dart`, `hud_clock_test.dart`, `fit_clock_test.dart` | Pass |
| S22 | `stage_painter_test.dart`, on the painted pixels | Pass |
| S16d | `hint_motion_test.dart` | Pass for its times; not captured |

## Remaining differences

**Not compared**

- The animation of the hint frame by frame. By the user's decision (see the log) the animations keep their tests of times and curves and a fixed capture at 390 and 360, and the user reviews them by playing on the phone.
- The hint with reduced motion next to the prototype.
- The sound on a phone: its latency, the silent switch of the iPhone and the mix with other apps.

**Open**

- On the web from an iPhone, the sound of the spark of Merge (`orb`) is heard about one time in two. Not reproduced, so nothing changed; see the log of 2026-12-12.

**On purpose**

- A flying tile of Sort goes behind a stack in front of it; the prototype draws the flying tiles over everything.

- The prototype's compressor raises everything about 5 dB. The app uses the levels of the spec's table (§10), without a compressor.
- The switches use Kenney's toggle sound, as §10.4 says; the prototype uses the button sound.
- The hint of Merge swipes to the right, as in the prototype, unless no tile moves that way: then it shows the next direction that moves one, because FR-70 asks for a valid move.
- Once the hint has shown, every wait is of 20 seconds, as §13 says; the prototype goes back to 6 seconds with a second touch or after a sheet closes.
- With reduced motion a cleared line plays one note of the wave; the prototype is silent there for a single line.
- The effects switch is heard when it goes on and when it goes off; the prototype is silent when it goes on.
- A game that continues shows no hint, since it had its moves before. The prototype has no saved games.
- The captures show different boards: the prototype starts from samples, the app from a new game.

**Small**

- The back button that Flutter adds to the bar of the secondary screens is silent.
- The PNG and SVG of the class diagrams and the mockup of the credits are not rendered again (no PlantUML in this environment); the `.puml`, the model and the explorer are up to date.

## Open questions

- None that block. FR-70 is a *should*: the specification gives it, and the team confirms it by merging the two PRs.

## Next step

Play the four games on a phone with sound and wait 6 seconds before the first move; then merge this PR and hexablock-api #54 together.

## Log

- 2026-12-12 — Request (verbatim, Spanish), from Eduard Velasco's orchestrating session: «Background: HexaBlock app (Flutter) se entrega el lunes 14-12-2026. Valentina Maza dejó el bloque D de la interfaz Ónix (PR #59, rama feat/onix-d) hecho hasta el paso 13 y con el paso 14 empezado y sin probar en la rama wip/onix-d-step-14. Eduard Velasco (admin) pide terminar D y luego hacer el bloque E (prompt 6). Eduard no estará disponible durante horas: no te detengas a pedir aprobación; decide con la especificación y deja dudas escritas en el PR y la tarea ODD.
>
> Task: Lee C:\Users\Usuario\.claude\CLAUDE.md, el AGENTS.md del repo, C:\Users\Usuario\Documents\Proyectos\hexablock\hexablock-workspace\prompts\2026-12-10\UI-onix.md (seccion 'Prompt': las reglas de fidelidad al prototipo son obligatorias), C:\Users\Usuario\Documents\Proyectos\hexablock\hexablock-workspace\design\ESPECIFICACION-IMPLEMENTACION.md entera, el prototipo C:\Users\Usuario\Documents\Proyectos\hexablock\hexablock-workspace\design\2026-12-08-direcciones\claude\ronda-2.html y odd/tasks/0033-onix-block-d.md de la rama feat/onix-d (con su lista de diferencias pendientes).
>
> PARTE 1, terminar el BLOQUE D. Estas en un worktree propio de hexablock-app: no cambies la rama del checkout principal. Haz `git fetch origin`; revisa feat/onix-d y wip/onix-d-step-14 (el wip trae el paso 14 empezado y sin probar). Trabaja sobre feat/onix-d: integra el wip (cherry-pick o merge), haz que el paso 14 funcione y tenga pruebas, y completa los pasos 14 (hojas: pausa, como jugar, resultados al ganar/perder con estrellas escalonadas y puntos que cuentan, aviso), 15 (capa de efectos: particulas, orbes, '+N', rotulos como 'Combo x2'), 17 (movimiento reducido), 19 (haptica) y 20 (simbolos), mas lo que la tarea ODD marca pendiente y las diferencias que listo Valentina: comparar a 360 (no solo 390), Fit deshacer/rehacer con movimiento en linea recta, Merge anillo de fusiones de 256 o mas, y la BANDEJA de Hexa Sort: tres pilas sueltas sobre una bandeja redondeada, sin tarjetas de Material y del tamano de las piezas del tablero, como en el prototipo (6.4); idem bandejas de los demas juegos. Cada paso: commit rojo test(...) primero, un commit por paso, push a origin feat/onix-d tras cada paso (git push origin HEAD:feat/onix-d; si no es avance rapido, reconcilia con cuidado, nunca force push). Antes de cada push: flutter analyze --fatal-infos, dart format, pruebas y chequeos de tool/ (entorno Docker hb-flutter si es el del repo, como en la tarea 0033). Al cerrar D: marca T0 a T11 en la tarea ODD, actualiza el cuerpo del PR #59 (gh pr edit) con capturas lado a lado a 390 y 360 y la lista honesta de diferencias restantes, entrada de AI_USAGE.md con el prompt copiado tal cual.
>
> PARTE 2, BLOQUE E (pasos 18 y 16) solo cuando D este completo y su CI en verde: rama feat/onix-e desde origin/feat/onix-d (worktree propio), mismas reglas del prompt UI-onix.md con letra E y pasos 18 (sonido: recetas, archivos, AudioManager, creditos) y 16 (FR-70 en los dos requirements.md = tambien en hexablock-api, par de PR, y la pista a los 6 s); tarea ODD siguiente numero libre; PR en borrador con base feat/onix-d. Para FR-70 en la api usa un worktree aparte de hexablock-api desde origin/main y abre PR sin fusionar, con el mismo slug.
>
> REGLAS DURAS: git add con rutas concretas (nunca -A); nunca --no-verify ni LEFTHOOK_EXCLUDE ni debilitar CI/hooks/pruebas; no fuerces push; no apruebes ni fusiones ningun PR; no envies mensajes; no toques otras ramas ni otras sesiones. Si hay un fallo de red o de cupo, reintenta con espera y deja el estado en la tarea ODD y el PR. Resumen final corto: pasos hechos, diferencias, PRs y CI.»
- 2026-12-12 — Decision of the user, relayed by the orchestrating session (verbatim): «Decisión del usuario: deja las comparaciones cuadro por cuadro de las animaciones (no compiles en cámara lenta ni captures secuencias). Se mantienen las pruebas de tiempos y curvas y las capturas fijas a 390 y 360 contra el prototipo; las animaciones las revisará el usuario jugando en el teléfono. Anótalo en el documento de la tarea y en las diferencias pendientes del PR.»
- 2026-12-12 — Step 18: red daaaf59, cda2397. The sounds listen to the moments of the game through `IMomentListener` (Observer), next to the vibration, so the screen does not know who answers. The line and combo sound moved to the strike of the lines, as in the prototype.
- 2026-12-12 — Found while checking the sounds in a browser: the preview server answered no range requests, so the browser failed to load most effects (`PIPELINE_ERROR_READ`). Red b11658f, 9c9a982. The phone apps were not affected, since they read the files from the bundle.
- 2026-12-12 — Step 16, catalog: a4a94a3 in hexablock-api (#54, CI green) and the same row here.
- 2026-12-12 — Step 16, hint: red 5292a7e, 8cc2117. `HintMotion` is the timeline, `HintPlan` picks the move from the neutral view (the tray use, the rows the game clears, whether cells hold stacks), and `IdleHint` waits, shows and rearms. No condition on the variant; a fifth variant with a tray or a swipe has the hint with no code.
- 2026-12-12 — Code review of #62, sent by the orchestrating session for Eduard Velasco: six findings, each checked in the code first. Five were true and are fixed after a red test:
  1. A second touch, a touch after the last cycle or the pause brought the hint back in 6 seconds: 1310d90, ced5f54.
  2. A sound that failed to load stopped every later load and left its broken player: e02127a, 99d8fd3. Found on the way: `catchError` on a future with a value throws instead of catching.
  3. With reduced motion a single line was silent: 8c7b084, 15e51c2.
  4. The effects switch was silent when it went on: 8c7b084, 02da2ff.
  5. The loads that waited for the game before still ran when another opened: e02127a, 99d8fd3.
  6. Not true, no change: «the hint keeps moving if the game ends without a move (Fit by time)». No game ends without a move: a Fit level is never lost (`hexa_fit_rules.dart`), its time only counts for the stars (FIT-3, FIT-5), and `GameEngine.submit` is the only place that ends a game. That move already takes the hint away, and the pause hides it.
- 2026-12-12 — Play test of Eduard Velasco on a phone, sent by the orchestrating session: four points.
  1. The unsigned IPA looked for the API on localhost: c594bc3 builds it with the address of the deployed API.
  2. The clock of Fit ran from the opening of the level, while the game counts from the first action (FIT-5). Red 50b2a04, 27a8e37. `HudClock` follows the time of the game, which now says whether it runs (`ITimed.isRunning`, generic). It also ends a double count: when the game was ahead, its seconds were added to the ones already counted. No other game shows a clock.
  3. The moving tiles of Sort were drawn over every stack. Red e1e5879, 2f12e23. `IBoardRenderer.paintCells` calls back after each cell, so each tile is drawn at its depth. The tiles of a Lines placement follow the same order, as in the prototype.
  4. The `orb` of Merge on the web from an iPhone: investigated, not changed. In Chromium, with the release build, 21 of 21 swipes with a merge asked for the sound once and all of them played; the three players took their turns in order, so the rotation is right. What differs on that phone: the web player of the package makes one `AudioContext` per player (about 50 here), and it waits for `resume()` when one is suspended. Safari may keep a context made outside a touch suspended, and two of the three players are made when the sound plays, not in a touch. This is a hypothesis: there is no Safari here to confirm it. The installed app does not use that player.
