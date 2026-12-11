# 0031 — Ónix UI Block B (steps 4, 5 and 6: geometry and colors, tile, plate and tray painters, sprite cache)

- **Status:** In progress
- **Owner:** Eduard Velasco
- **Branch / PR:** `feat/onix-b` (from `feat/onix-a`) · draft PR
- **Requirements:** FR-18, NFR-02, NFR-07, C-31
- **ADRs:** ADR-0002, ADR-0003, ADR-0004

## Objective

The Ónix tiles, board plates and trays are drawn in Flutter exactly as the approved prototype `ronda-2.html` draws them, from pure geometry and color code, and each tile is painted once and reused as an image.

## Problem

The app draws flat hexagons with a layered offset per stack (`HexBoardRenderer`), not the Ónix tiles of `ESPECIFICACION-IMPLEMENTACION.md` §5: no camera squash, no plates, no sides, no crown, no Sort symbols, no tray box. There is no shared geometry or color derivation to build them from.

## Scope

- **In scope (§15, steps 4–6):**
  - Step 4: `HexGeometry` (§5.1) and `OnixColors` (§3, tables 3.1 and 3.2), pure, with unit tests.
  - Step 5: tile painters for the three styles (Sort, Merge, Lines and Fit), the board plate and the tray (§5.2–5.4), with golden tests, and a side-by-side comparison against the prototype drawing the same specimen.
  - Step 6: `TileSpriteCache` (§5.5): each tile recorded once into an image at device density × 1.25; the board draws images.
- **Out of scope:** layouts per game, drag, animations, HUD (steps 7–21); engine rules.

## Specs

- **S1** (§5.1, §3; NFR-07a): `HexGeometry` gives the prototype's vertices, rounded outlines, edges, axial ⇄ pixel and paint order; `OnixColors` derives every color of tables 3.1 and 3.2 from the tile tokens, with the listed contrasts.
- **S2** (§5.2–5.4; FR-18, NFR-07c): `SortTilePainter`, `MergeTilePainter`, `LineTilePainter`, `BoardPlatePainter` and `TrayPainter` draw the prototype's `stack8`, `mtileBody`/`numSvg`, `tile7`, `boardSort`/`boardS` and `trayBox`, with the same colors, gradients, shadows, radii, widths and sizes; golden tests hold one tile of each style and color; side-by-side captures at 3× against the prototype show no visible difference.
- **S3** (§5.5; C-31): `TileSpriteCache` records each tile (style × color × size; each Merge value) once into a `ui.Image` at device density × 1.25, and the game board paints those images; symbols and numbers are painted apart.

## Allowed edit surfaces

- `app/lib/rendering/**`, `app/lib/game/game_screen.dart`, `app/lib/hexablock_app.dart`, `app/lib/composition_root.dart`
- `app/test/rendering/**`, `app/test/**` (only where a test needs the new renderer)
- `docs/ui/compare/onix-b/**`, `odd/tasks/0031-onix-block-b.md`, `AI_USAGE.md`

## Tasks

- [x] **T1** (S1) Step 4 — `HexGeometry` and `OnixColors`, test first, commit and push.
- [x] **T2** (S2) Step 5 — painters, goldens, specimen comparison against the prototype, commit and push.
- [x] **T3** (S3) Step 6 — `TileSpriteCache` and the board drawn from it, commit and push.
- [ ] **T4** `AI_USAGE.md` entry and PR with captures and the list of remaining differences.

## Verification

```bash
dart format --output=none --set-exit-if-changed .
flutter analyze --fatal-infos
node tool/run-tests.mjs
node tool/check-architecture.mjs
node tool/check-test-names.mjs
```

Flutter 3.47.8 runs in Docker (this Mac runs macOS 13.6, which cannot run Dart 3.13).

| Spec | Evidence | Verdict |
|---|---|---|
| S1 | `app/test/rendering/hex_geometry_test.dart`, `app/test/rendering/onix_colors_test.dart` | PASS |
| S2 | `app/test/rendering/onix_painters_golden_test.dart` (5 goldens at 3×); `docs/ui/compare/onix-b/specimen-*.png` (app, prototype, difference ×4) | PASS, with the text differences listed below |
| S3 | `app/test/rendering/tile_sprite_cache_test.dart` (one recording per tile over 60 frames, shared across refits, density × 1.25); `docs/ui/compare/onix-b/game-*-{390,360}.png` (app and prototype side by side) | PASS for the drawing; the 60 fps profile on a mid-range iPhone (§15 step 6) is not verified, no device here |

## Open questions

- §5.1 says Flutter rounds corners with `quadraticBezierTo`; the prototype samples each corner's quadratic curve in four segments and slices that point list for the tile sides. `HexGeometry` keeps the prototype's 30 points, so the outlines and the side bands are the same points the prototype draws.
- The prototype draws tile numbers with proportional figures; §2.3 asks for tabular figures in every number, so the multi-digit Merge numbers are a little wider than in the prototype (half of the Merge specimen's difference; the rest is text rasterization, Skia against Chrome, and a baseline up to ⅓ px lower on some numbers).
- The Lines and Fit symbols of §14.2 are not in the prototype; they are drawn as the specification says and could not be compared.
- Step 6 wires the Ónix looks into the existing screens without changing their layout; the layouts per game are steps 7–21. The side-by-side captures therefore differ in board size and position, HUD, the tray (the app keeps its per-piece cards and the Sort tray still offers one stack; the three-stack tray of PR #47 is not on this branch) and the Fit tray grid. Tiles, plates, wells and tray boxes are the same drawing.
- The 60 fps profile on a mid-range iPhone (§15 step 6) needs a device and a profile build; it was not run.
- §5.2 groups thousands of Merge values with a thin space; the prototype uses a normal space. The specification rules: `OnixColors.mergeLabel` uses U+2009.

## Log

- 2026-12-10 — Valentina Maza, relaying Eduard's prompt 3 of 6 to Claude Code (Opus 5.5), verbatim:
  > PROMPT 3 de 6 (fichas, tableros y bandeja)
  >
  > Antes de empezar, prepara el entorno tú mismo: junto a este repositorio deben estar hexablock-api y hexablock-workspace (si falta alguno, clónalo de https://github.com/hexablock-ucab/<nombre>). En hexablock-workspace haz git fetch, git checkout docs/trabajo-nocturno-2026-12-01 y git pull; si tiene cambios sin guardar, no los toques y avísame. Si falta alguna herramienta (Flutter, un navegador), instálala o dime qué hace falta.
  >
  > Después lee ../hexablock-workspace/prompts/2026-12-10/UI-onix.md y ejecuta el bloque B (pasos 4, 5 y 6) con las reglas de su sección «Prompt», incluida la de fidelidad. Rama feat/onix-b, creada desde feat/onix-a. Cada ficha, placa y bandeja debe verse igual que en ronda-2.html: compáralas ampliadas, color por color y estilo por estilo. Haz commit y push al cerrar cada paso. No uses AskUserQuestion ni subagentes.
- 2026-12-10 — The prompt section of `UI-onix.md` that applies, verbatim:
  > **Fidelidad (obligatoria).** El resultado debe verse, moverse y sonar como el prototipo `ronda-2.html`, que el equipo ya aprobó. Parecido no basta.
  > - Antes de programar un paso, abre el prototipo en un navegador (por ejemplo, con Playwright a 390 y 360 de ancho), úsalo, toma capturas de las pantallas y momentos de ese paso y lee el código que los dibuja, anima o hace sonar.
  > - Traduce los valores del código (colores, degradados, sombras, radios, grosores, tamaños, tiempos, curvas, partículas, recetas de sonido), no los aproximes a ojo ni los sustituyas por widgets de Material.
  > - Al terminar cada paso, captura la app y compárala lado a lado con el prototipo, a 390 y 360. Corrige hasta que no haya diferencias visibles. Para animaciones, compara fotogramas a mitad de camino.
  > - Excepciones, donde manda la especificación sobre el prototipo: botón de volver al inicio y «Cómo jugar» dentro de la pausa (6.3), los botones de ranking y cuenta del inicio (6.2), las pantallas que el prototipo no dibuja (6.7) y los tableros, piezas y datos de ejemplo, que no se copian.
  > - Pon en el PR las capturas lado a lado y la lista de diferencias que queden, aunque sean pequeñas. No des por igual nada que no hayas comparado.
- 2026-12-10 — Environment: `hexablock-api` and `hexablock-workspace` present; the workspace was already on `docs/trabajo-nocturno-2026-12-01`, clean and up to date. Flutter 3.47.8 runs in the `hexablock-flutter:3.47.8` Docker image.
- 2026-12-10 — Step 4: red `3c47634` (both test files fail to compile: the classes do not exist). Green: 16 rendering tests pass; one expected value of the red test was mine and wrong (32768 is the 15th value, index 14, so Ocre and not Abeto) and was corrected against the prototype's `mInfo`.
- 2026-12-10 — Step 5: red `eb6dfcb` (the golden test cannot compile without the painters). Painters translated from `sideB`, `faceB`, `stack8`, `mtileBody`, `numSvg`, `tile7`, `boardSort`, `boardS` and `trayBox`; SVG gradients in `objectBoundingBox` units are reproduced with a gradient matrix over the shape's bounds, and `stdDeviation` 2.6 and 8 become blur sigmas. The prototype's own functions drew the same specimen in headless Chrome at 3× (scratch page outside the repository, since the prototype lives in the private workspace). Mean absolute difference per sheet, out of 255: Sort 0.28, Merge 2.20 (1.33 with proportional figures), Lines 0.20 for the row the prototype draws, plates 0.26, trays 0.27. Bodies, sides, crowns, symbols, plates and trays match pixel for pixel to the eye at 8×; the only visible differences are in the numbers (see open questions). `flutter analyze --fatal-infos` clean; `flutter test` in `app/`: 109 passed.
- 2026-12-10 — Step 6: red `2e0478e` (the cache test cannot compile without `TileSpriteCache`). `TileSpriteCache` records each tile into a `ui.Image` at density × 1.25 and draws it with `drawImageRect`; `ITileLook` (Strategy) picks the tile style per game in the composition root (`StackTileLook` for Sort, `NumberTileLook` for Merge, `OutlineTileLook` for Lines and Fit), so `HexBoardRenderer` holds no condition on the variant. The board draws the plate as one sprite and the cells in row order with the prototype's squash. Captured the four games in the web build at 390 × 844 and 360 × 640 and the prototype at the same sizes (headless Chrome with device emulation); the tiles, plates and tray boxes match, and the layout differences belong to later steps (see open questions). `flutter analyze --fatal-infos` clean; `flutter test` in `app/`: 112 passed.
