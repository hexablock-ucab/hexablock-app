# 0033 — Ónix UI Block D (steps 9–15, 17, 19 and 20: gestures and animations)

- **Status:** Done (in review)
- **Owner:** Eduard Velasco
- **Branch / PR:** `feat/onix-d` (from `feat/onix-c`, with `main` merged for the three Sort stacks) · draft PR
- **Requirements:** FR-18, FR-32, FR-41, FR-45, NFR-02, NFR-07, C-20, C-25, C-31
- **ADRs:** ADR-0002, ADR-0003, ADR-0004

## Objective

The gestures and animations of the four games move like the approved prototype `ronda-2.html`, with the sequences, durations, curves and effects of `ESPECIFICACION-IMPLEMENTACION.md` §7, §8 and §11, and the symbol setting of §14.2.

## Scope

- **In scope (§15):** step 9 (common drag, §7.1), 10 (Sort sequence, §7.2), 11 (Lines, §7.3), 12 (Merge, §7.5), 13 (Fit, §7.4), 14 (sheets, §6.5, §6.6, §7.6), 15 (particles, orbs, «+N», labels, §7.7), 17 (reduced motion, table 8), 19 (haptics, §11), 20 (symbols, §14.2).
- **Out of scope:** sound (18) and the idle hint (16), which are block E; engine rules.

## Specs

- **S9** (§7.1; FR-32, FR-41): a held piece rises in `lift` (120 ms, easeOutCubic) to the board's scale (Sort 1.04), `liftY` plus one cell (Lines, Fit) above the finger, its shadow separating from (3, 3, .55) to (10, 12, .4); the target is read 0.9 R below its centre; a valid target shows the G3 silhouette faded in over `hover` (90 ms, linear); an invalid one over the board shows the dashed `#E07A62` outline with a cross on each blocked cell; over the tray nothing; the slot shows the dashed outline; a drop on a valid target settles in 0.73 × `drop`; any other drop goes back in `back` (220 ms, easeOutCubic) without counting a move. Widget test: dragging to a valid target places; to an invalid one returns without counting a move.
- **S10** (§7.2; FR-52, FR-53, SORT-1 to SORT-4): the engine reports each transfer and removal in order with its tile count (`GameEvent.amount`, generic); the prototype's demo 0 gives the same five steps, 200 points and 2 blocks. The screen replays them one at a time on the board before the drop: each tile of a transfer flies top first, 45 ms apart, 260 ms easeInOutCubic, on a parabola peaking 0.75 cell widths above the taller stack, squashed to |cos(πe)| (min .1) along its flight, with both counts hidden until the last lands; a block of 10 lights toward its lighter tone in 200 ms, then shrinks tile by tile from the top (60 ms apart, 110 ms easeInCubic). Reduced motion: 160 ms fade per transfer, 200 ms fade per removal. Input waits for the cascade.
- **S11** (§7.3; FR-33, LINES-2, LINES-3): `LinesCleared.amount` is the number of lines (generic). After a Lines drop each placed tile seats (1.04 → .96 → 1 in 160 ms, 15 ms apart); 120 ms later the cleared tiles flash (additive, up to .4 of the tile, 80 ms) and shrink in a wave from the piece (30 ms per ring of the board's topology, 180 ms easeInCubic, up to 1.12 at 35 %). Two or more lines: 60 ms pause and a 3 px damped shake of board and tray for 140 ms. Then «Combo ×L» (with «Racha ×s» in gold) or «Racha ×s» enters (160 ms, .92 → 1), holds 500 ms and rises 12 px away in 260 ms. Reduced motion: no seat or shake, a 200 ms fade.
- **S12** (§7.5; FR-61 to FR-63, MERGE-2 to MERGE-4): the engine reports where every tile slid (`TilesSlid`, cells in from-to pairs, generic `amount`). A swipe slides every tile in 120 ms easeOutCubic, stretched 1 + .06 sin(πe) along and 1 − .05 sin(πe) across; merges pulse smallest first, 25 ms apart (+25 ms from 128): .88 → 1.22 → 1 in 180 ms with an additive flash from .5, the old number shrinking to .6 and fading in 50 ms, the new one entering from 1.3 in 110 ms; 80 ms later the new tile grows 0 → 1 in 180 ms easeOutBack. Swipes wait for the animation. Undo fades the board out and in, 100 ms each. Reduced motion: an 80 ms slide without stretch, a 120 ms flash, a 120 ms fade-in.
- **S13** (§7.4; FIT-4, FIT-7): a turned tray piece starts 60° back and eases to 0 in 160 ms easeOutCubic; a drop snaps in 140 ms easeOutCubic, then a band of the tile's highlight (55 % at its middle, 80 px, additive, clipped to the piece) crosses it diagonally in 280 ms easeInOutCubic; a complete figure waits 150 ms, then rises 6 px and lights (additive up to .35) column by column, 30 ms apart, sin(π·e) over 220 ms. Reduced motion: no turn or sheen, the figure only lights for 200 ms.
- **S14** (§6.5, §6.6, §7.6; FR-06, FR-07, FR-17): pause, how to play, results and notices are Ónix sheets and a toast; the veil is opaque over a Fit board. The result waits for the animations of the last move. Each earned star lights 260 ms after the one before, with 6 gold sparks, while the score counts in 900 ms; a lost game dims the stage in 500 ms first.
- **Stage and trays** (§6.4, §7.1 to §7.5; FR-32, FR-34, FR-41, FR-51, NFR-02, NFR-07): each game draws its board and its tray where the prototype does, at 390 and 360. The tray is one rounded box with loose pieces and fixed slots, without Material cards; in Lines a capsule frames each line a drop would complete; in Fit an undo moves each piece along a line in 200 ms.
- **S15** (§5.6, §7.7; FR-33, FR-34, FR-52, FR-65): one layer over the whole screen draws particles, orbs and «+N». Each motion gives its moments as cues (`MotionCue`). The goal, the score and the best score wait for the orb that brings them; the score counts up and beats. A merge of 256 or more gets a ring and 8 sparks; the 2048 notice waits for the swipe to end.
- **S17** (§8, last column; NFR-07): with reduced motion each event of table 8 plays its reduced version in its own time: lifted at once, no settle, a 120 ms fade back into the slot, direct counters, no orbs or particles, fades for cascades, lines, sheets and screens. One widget test per game with `disableAnimations: true`.
- **S19** (§11): `GameFeedback` answers each `GameMoment` with its haptic; the «Vibración» switch turns all of it off.
- **S20** (§14.2; FR-18): with the symbols on, Lines and Fit show them on every tile: board, tray, held, flying, clearing and wave. Sort and Merge do not change.

## Allowed edit surfaces

- `app/lib/**`, `app/test/**`
- `packages/hexablock_*/lib/**` only where a step needs the engine to return more (generic, no variant condition in the core), and their tests
- `docs/ui/compare/onix-d/**`, `docs/domain-model.md`, `docs/diagrams/**`, `docs/EXTENSIBILITY.md`, `odd/tasks/0033-onix-block-d.md`, `AI_USAGE.md`

## Verification

```bash
dart format --output=none --set-exit-if-changed .
flutter analyze --fatal-infos
node tool/run-tests.mjs
node tool/check-architecture.mjs
node tool/check-test-names.mjs
node tool/class-model/generate.mjs --check
node tool/generate-ui.mjs --check
```

Flutter 3.47.8 runs in the `hb-flutter` Docker container. Captures: headless Chrome with device emulation over CDP, app web build and prototype with the same pointer steps, paired in `docs/ui/compare/onix-d/`.

## Tasks

- [x] **T0** Merge `main` (three Sort stacks) into the branch: the Ónix tray painter takes every fill of a stack; the Sort presenter keeps the HUD figures.
- [x] **T1** (S9) Step 9 — common drag.
- [x] **T2** (S10) Step 10 — Sort sequence.
- [x] **T3** (S11) Step 11 — Lines.
- [x] **T4** (S12) Step 12 — Merge.
- [x] **T5** (S13) Step 13 — Fit.
- [x] **T6** Step 14 — sheets.
- [x] **T7** Step 15 — effects layer.
- [x] **T8** Step 17 — reduced motion.
- [x] **T9** Step 19 — haptics.
- [x] **T10** Step 20 — symbols.
- [x] **T11** `AI_USAGE.md` entry and draft PR with captures and remaining differences.

## Remaining differences

What steps 9 to 13 had left is done. Compared with the prototype, the same boards side by side at 390 × 844 and 360 × 640 (`docs/ui/compare/onix-d/rest-*.png`, `held-*.png`, `sheets-*.png`): the stage, the HUD, the trays, the held piece, the victory sheet, the 2048 notice and the pause match, except for what follows.

**Not compared**

- The animations frame by frame. While building step 15 the Sort cascade, the Lines combo, the Merge chain and the 2048 merge were seen next to the prototype at 390 and matched; after that the user decided to review the animations by playing on the phone. Times and curves have their tests.
- The sheets of a lost game and of Fit, and how to play; they use the same sheet and have widget tests.
- The light theme, which the prototype does not draw.
- The vibration, which needs a phone.

**On purpose**

- The bar has the button back to the home screen at the left and pause at the right, and how to play is inside the pause (§6.3).
- Pause keeps the «Ajustes» line, and a game with levels leaves to «Niveles» instead of «Inicio».
- A held piece has a magnet of 1.45 R to the nearest cell where it fits (Lines and Fit). It is from #52, before Ónix, and helps to aim with a finger; the prototype marks «no cabe» on the raw cell. In `held-390.png` each one shows its own.
- A Fit piece taken from the board and dropped where it does not fit returns to its place on the board without counting a move (FIT-8).
- Merge keeps its one-line hint at the bottom, and shows «Objetivo 2048» under «Mayor» once the target is reached.
- The goal text of how to play Sort says «la meta del nivel», since each level has its own.
- Boards, pieces and records of the prototype are samples and are not copied.

**Small**

- The plate looks slightly bluer in the prototype, because of the rounding of its SVG filter; the app uses the `#17191C` of the spec.
- During a Merge swipe the undo button keeps its look; the prototype dims it until the swipe ends. Neither accepts it meanwhile.
- The transition between screens replaces the one of each platform, so on iOS the swipe from the edge to go back is gone; every screen has its back button.
- The PNG and SVG of the class diagrams are not rendered again (no PlantUML in this environment); the `.puml`, the model and the explorer are up to date.

## Log

- 2026-12-11 — Request (verbatim, Spanish): «PROMPT 5 de 6 (gestos y animaciones) — Antes de empezar, prepara el entorno tú mismo: junto a este repositorio deben estar hexablock-api y hexablock-workspace (si falta alguno, clónalo de https://github.com/hexablock-ucab/<nombre>). En hexablock-workspace haz git fetch, git checkout docs/trabajo-nocturno-2026-12-01 y git pull; si tiene cambios sin guardar, no los toques y avísame. Si falta alguna herramienta (Flutter, un navegador), instálala o dime qué hace falta. Después lee ../hexablock-workspace/prompts/2026-12-10/UI-onix.md y ejecuta el bloque D (pasos 9 a 15, 17, 19 y 20) con las reglas de su sección «Prompt», incluida la de fidelidad. Rama feat/onix-d, creada desde feat/onix-c. Antes haz merge de la rama de las tres pilas de Sort. Cada animación debe tener la secuencia, duración, curva y efectos del prototipo: grábala o captura fotogramas en ambos y compáralos. Haz commit y push al cerrar cada paso. No uses AskUserQuestion ni subagentes.»
- 2026-12-11 — Environment ready: workspace on `docs/trabajo-nocturno-2026-12-01`, clean. `origin/main` (with #56, three Sort stacks) merged into `feat/onix-d` (ff94a8e); conflicts resolved in the Sort presenter (drop of a slot plus HUD figures), the board renderer (tray pieces paint all their fills), the class model and the docs. Level 001's retune moved the next-star limit from 11 to 10 in a presenter test.
- 2026-12-11 — Step 9: red cf9a6c4 (the lifted piece is held liftY + R above the finger at board scale). `DragMarksPainter` translates `ghostG3`, `ghostNo`, `slotDash` and `pieceShadow`; `IBoardRenderer` gains `liftScale`, `liftRise`, `paintPieceShadow`, `paintSlotOutline` and a faded `paintPreview` with fill and blocked cells; the game screen lifts with a 120 ms controller, fades the silhouette in 90 ms on each target change, settles a valid drop in 0.73 × `drop` and returns in 220 ms with the scale going back to the tray's. App tests 126 green. Captures `docs/ui/compare/onix-d/drag-lines-*-390.png`.
- 2026-12-11 — Step 10: red 7386208 (the cascade of the prototype's demo 0 reports five steps with their tiles, 200 points, 2 blocks); `GameEvent` gains a generic `amount` and every `Effect` carries it (04e2dd5). Red d2d4c2d for `StackCascade`, the app timeline that replays the effects (its expected total was corrected from 2810 to 2660 ms: 350 + 850 + 305 + 305 + 850). `ITileLook` and `IBoardRenderer` gain `tileCentre`/`stackTileCentre` and `paintLooseTile`; the game screen plays the cascade after a Sort drop and blocks new drags meanwhile. `HB_SLOW_MOTION` (a `--dart-define`, default 1) slows a build ×N for frame captures; the prototype was slowed ×8 in a scratch copy. All tests green (335, 112, 125, 129). Capture `docs/ui/compare/onix-d/sort-transfer-390.png`.
- 2026-12-11 — Step 11: red 589b88f and 73ca452 (`LinesCleared.amount` = lines); red 6b8a551 and 501be26 (`LineClear`); screen wiring 9c614c7 (seat, wave, shake, label; `IBoardRenderer.stacks`; the Outline look draws loose tiles).
- 2026-12-12 — Step 12: red 275fc6c and e782b80 (`SlideMergeRule.slide`, `TilesSlid`, class model and domain model updated); red 53f6486 for `MergeSlide`.
- 2026-12-12 — Step 13: red 961796e for `FitMotion`/`FitWave`; 4261cb5 implements steps 12 and 13 in the screen together (one commit, since both touched the same screen code at once).
- 2026-12-12 — User decision (verbatim): «i think we can leave it until step 12 and make a pr and i wil teal my team mate to continue with the other steps because this is taking too long». The block stops after step 13; the unverified start of step 14 (Ónix sheet, pause and how-to-play restyle) is parked on `wip/onix-d-step-14`.
- 2026-12-12 — Request to finish the block (verbatim, Spanish), from Eduard Velasco's orchestrating session: «Background: HexaBlock app (Flutter) se entrega el lunes 14-12-2026. Valentina Maza dejó el bloque D de la interfaz Ónix (PR #59, rama feat/onix-d) hecho hasta el paso 13 y con el paso 14 empezado y sin probar en la rama wip/onix-d-step-14. Eduard Velasco (admin) pide terminar D y luego hacer el bloque E (prompt 6). Eduard no estará disponible durante horas: no te detengas a pedir aprobación; decide con la especificación y deja dudas escritas en el PR y la tarea ODD. > > Task: Lee C:\Users\Usuario\.claude\CLAUDE.md, el AGENTS.md del repo, C:\Users\Usuario\Documents\Proyectos\hexablock\hexablock-workspace\prompts\2026-12-10\UI-onix.md (seccion 'Prompt': las reglas de fidelidad al prototipo son obligatorias), C:\Users\Usuario\Documents\Proyectos\hexablock\hexablock-workspace\design\ESPECIFICACION-IMPLEMENTACION.md entera, el prototipo C:\Users\Usuario\Documents\Proyectos\hexablock\hexablock-workspace\design\2026-12-08-direcciones\claude\ronda-2.html y odd/tasks/0033-onix-block-d.md de la rama feat/onix-d (con su lista de diferencias pendientes). > > PARTE 1, terminar el BLOQUE D. Estas en un worktree propio de hexablock-app: no cambies la rama del checkout principal. Haz `git fetch origin`; revisa feat/onix-d y wip/onix-d-step-14 (el wip trae el paso 14 empezado y sin probar). Trabaja sobre feat/onix-d: integra el wip (cherry-pick o merge), haz que el paso 14 funcione y tenga pruebas, y completa los pasos 14 (hojas: pausa, como jugar, resultados al ganar/perder con estrellas escalonadas y puntos que cuentan, aviso), 15 (capa de efectos: particulas, orbes, '+N', rotulos como 'Combo x2'), 17 (movimiento reducido), 19 (haptica) y 20 (simbolos), mas lo que la tarea ODD marca pendiente y las diferencias que listo Valentina: comparar a 360 (no solo 390), Fit deshacer/rehacer con movimiento en linea recta, Merge anillo de fusiones de 256 o mas, y la BANDEJA de Hexa Sort: tres pilas sueltas sobre una bandeja redondeada, sin tarjetas de Material y del tamano de las piezas del tablero, como en el prototipo (6.4); idem bandejas de los demas juegos. Cada paso: commit rojo test(...) primero, un commit por paso, push a origin feat/onix-d tras cada paso (git push origin HEAD:feat/onix-d; si no es avance rapido, reconcilia con cuidado, nunca force push). Antes de cada push: flutter analyze --fatal-infos, dart format, pruebas y chequeos de tool/ (entorno Docker hb-flutter si es el del repo, como en la tarea 0033). Al cerrar D: marca T0 a T11 en la tarea ODD, actualiza el cuerpo del PR #59 (gh pr edit) con capturas lado a lado a 390 y 360 y la lista honesta de diferencias restantes, entrada de AI_USAGE.md con el prompt copiado tal cual. > > PARTE 2, BLOQUE E (pasos 18 y 16) solo cuando D este completo y su CI en verde: rama feat/onix-e desde origin/feat/onix-d (worktree propio), mismas reglas del prompt UI-onix.md con letra E y pasos 18 (sonido: recetas, archivos, AudioManager, creditos) y 16 (FR-70 en los dos requirements.md = tambien en hexablock-api, par de PR, y la pista a los 6 s); tarea ODD siguiente numero libre; PR en borrador con base feat/onix-d. Para FR-70 en la api usa un worktree aparte de hexablock-api desde origin/main y abre PR sin fusionar, con el mismo slug. > > REGLAS DURAS: git add con rutas concretas (nunca -A); nunca --no-verify ni LEFTHOOK_EXCLUDE ni debilitar CI/hooks/pruebas; no fuerces push; no apruebes ni fusiones ningun PR; no envies mensajes; no toques otras ramas ni otras sesiones. Si hay un fallo de red o de cupo, reintenta con espera y deja el estado en la tarea ODD y el PR. Resumen final corto: pasos hechos, diferencias, PRs y CI.»
- 2026-12-12 — Step 14: the wip commit of `wip/onix-d-step-14` was integrated and finished (51164af, after its red tests). efd47d6 takes the Material letter spacing out of the Ónix texts.
- 2026-12-12 — Stage and trays: red fde4509, 3039218. Correction: the body of 3039218 cites «FR-57», which does not exist; the requirements are FR-32 and FR-34 (Lines), FR-41 (Fit), FR-51 (Sort), NFR-02 and NFR-07.
- 2026-12-12 — Step 15: red b20f12c, 68d8063. `FigureShape.score` tells the points that count up, so the screen does not ask which game it is.
- 2026-12-12 — Step 17: ca76c08 after its red tests. Found while testing: Flutter cuts every `AnimationController` to a twentieth while the system asks for reduced motion, so no time of the reduced column was real and the notice of 2048 left in 120 ms. Controllers and routes with a reduced version now use `AnimationBehavior.preserve`.
- 2026-12-12 — Step 19: 94bf976. Step 20: 3f0cfa7. Each after its red tests.
- 2026-12-12 — Decision of the user, relayed by the orchestrating session (verbatim): «Decisión del usuario: deja las comparaciones cuadro por cuadro de las animaciones (no compiles en cámara lenta ni captures secuencias). Se mantienen las pruebas de tiempos y curvas y las capturas fijas a 390 y 360 contra el prototipo; las animaciones las revisará el usuario jugando en el teléfono. Anótalo en el documento de la tarea y en las diferencias pendientes del PR.»
- 2026-12-12 — Verdict on the last code: format, analyze, the checks of `tool/`, engine 337, application 113, adapters 131 green; app 188 green and 3 golden tests of `onix_painters_golden_test.dart` that differ only on Windows (0.02 to 1.4 % of the pixels); CI, on Linux, decides those.
