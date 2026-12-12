# 0033 — Ónix UI Block D (steps 9–15, 17, 19 and 20: gestures and animations)

- **Status:** In progress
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
- S13–S20: one per step, added when the step starts.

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
- [ ] **T3** Step 11 — Lines.
- [ ] **T4** Step 12 — Merge.
- [ ] **T5** Step 13 — Fit.
- [ ] **T6** Step 14 — sheets.
- [ ] **T7** Step 15 — effects layer.
- [ ] **T8** Step 17 — reduced motion.
- [ ] **T9** Step 19 — haptics.
- [ ] **T10** Step 20 — symbols.
- [ ] **T11** `AI_USAGE.md` entry and draft PR with captures and remaining differences.

## Remaining differences

- Step 9: the tray still draws each piece in a Material card with a selected border, and smaller than the prototype's tray pieces; the prototype has no cards (§6.4, tray layout). The Lines capsule around lines a drop would complete is left for step 11, which needs a query of the rules. The 120 ms lift could not be compared frame by frame (CDP screenshots take longer than the animation); its duration and curve come from `OnixMotion`, and the held frame and the return were compared.

- Step 10: the drop's seat (1.04 → .96 → 1, easeOutBack) is not drawn; the settle is the step 9 slide. Particles, the «+N», the orb and the counting of points and blocks after each removal belong to step 15, so the HUD shows the new figures when the move lands; sounds and haptics of the sequence belong to step 19. The tray collapses to the stacks left (the prototype keeps three fixed slots) and refills before the cascade ends; the win and lose sheets do not wait for it (step 14). Only the transfer was compared frame by frame (app level 1 cannot reach a block of 10 quickly); the anticipation and the removal follow the prototype's code and the timeline test. Not compared at 360.

## Log

- 2026-12-11 — Request (verbatim, Spanish): «PROMPT 5 de 6 (gestos y animaciones) — Antes de empezar, prepara el entorno tú mismo: junto a este repositorio deben estar hexablock-api y hexablock-workspace (si falta alguno, clónalo de https://github.com/hexablock-ucab/<nombre>). En hexablock-workspace haz git fetch, git checkout docs/trabajo-nocturno-2026-12-01 y git pull; si tiene cambios sin guardar, no los toques y avísame. Si falta alguna herramienta (Flutter, un navegador), instálala o dime qué hace falta. Después lee ../hexablock-workspace/prompts/2026-12-10/UI-onix.md y ejecuta el bloque D (pasos 9 a 15, 17, 19 y 20) con las reglas de su sección «Prompt», incluida la de fidelidad. Rama feat/onix-d, creada desde feat/onix-c. Antes haz merge de la rama de las tres pilas de Sort. Cada animación debe tener la secuencia, duración, curva y efectos del prototipo: grábala o captura fotogramas en ambos y compáralos. Haz commit y push al cerrar cada paso. No uses AskUserQuestion ni subagentes.»
- 2026-12-11 — Environment ready: workspace on `docs/trabajo-nocturno-2026-12-01`, clean. `origin/main` (with #56, three Sort stacks) merged into `feat/onix-d` (ff94a8e); conflicts resolved in the Sort presenter (drop of a slot plus HUD figures), the board renderer (tray pieces paint all their fills), the class model and the docs. Level 001's retune moved the next-star limit from 11 to 10 in a presenter test.
- 2026-12-11 — Step 9: red cf9a6c4 (the lifted piece is held liftY + R above the finger at board scale). `DragMarksPainter` translates `ghostG3`, `ghostNo`, `slotDash` and `pieceShadow`; `IBoardRenderer` gains `liftScale`, `liftRise`, `paintPieceShadow`, `paintSlotOutline` and a faded `paintPreview` with fill and blocked cells; the game screen lifts with a 120 ms controller, fades the silhouette in 90 ms on each target change, settles a valid drop in 0.73 × `drop` and returns in 220 ms with the scale going back to the tray's. App tests 126 green. Captures `docs/ui/compare/onix-d/drag-lines-*-390.png`.
- 2026-12-11 — Step 10: red 7386208 (the cascade of the prototype's demo 0 reports five steps with their tiles, 200 points, 2 blocks); `GameEvent` gains a generic `amount` and every `Effect` carries it (04e2dd5). Red d2d4c2d for `StackCascade`, the app timeline that replays the effects (its expected total was corrected from 2810 to 2660 ms: 350 + 850 + 305 + 305 + 850). `ITileLook` and `IBoardRenderer` gain `tileCentre`/`stackTileCentre` and `paintLooseTile`; the game screen plays the cascade after a Sort drop and blocks new drags meanwhile. `HB_SLOW_MOTION` (a `--dart-define`, default 1) slows a build ×N for frame captures; the prototype was slowed ×8 in a scratch copy. All tests green (335, 112, 125, 129). Capture `docs/ui/compare/onix-d/sort-transfer-390.png`.
