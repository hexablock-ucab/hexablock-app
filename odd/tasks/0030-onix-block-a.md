# 0030 — Ónix UI Block A (steps 1, 2 and 3: tokens, Geist font and motion constants)

- **Status:** Verifying
- **Owner:** Eduard Velasco
- **Branch / PR:** `feat/onix-a` · draft PR
- **Requirements:** FR-10, FR-18, NFR-07, C-31
- **ADRs:** ADR-0002, ADR-0003, ADR-0007

## Objective

Establish the Ónix visual foundation in the Flutter client: dark and light design tokens regenerated from `tokens.css`, the Geist typography with tabular numerals in the HUD and credits/licenses updated, and `OnixMotion` holding every animation duration and curve with zero literal durations outside it.

## Problem

The app currently uses the earlier neon-arcade palette, Fredoka/Nunito font tokens in `docs/ui/src/tokens.css`, no bundled font in `app/pubspec.yaml` (falling back to platform defaults), non-tabular HUD digits, and literal `Duration(...)` values inside `app/lib/`.

## Scope

- **In scope (Block A, steps 1–3 of `ESPECIFICACION-IMPLEMENTACION.md` §15):**
  - Step 1: Ónix dark (§2.2, §3.2) and light (§14.1) tokens in `docs/ui/src/tokens.css`, `tool/generate-ui.mjs` regenerating `docs/ui/tokens.json` and `app/lib/theme/design_tokens.g.dart`, container colors fixed in `HexaBlockTheme`, and automated NFR-07(a) WCAG contrast verification against Table 12.
  - Step 2: Geist font files (`Geist-Regular.ttf`, `Geist-SemiBold.ttf`, OFL 1.1 license) in `app/assets/fonts/`, declared in `app/pubspec.yaml`, wired into `HexaBlockTheme` and `tokens.css`, `FontFeature.tabularFigures()` on HUD figures (and board labels), and Geist credited in `THIRD_PARTY_NOTICES.md`, `CreditsScreen`, and Flutter's `LicenseRegistry`.
  - Step 3: `OnixMotion` class (`app/lib/theme/onix_motion.dart`) declaring all durations (§4.2) and curves (§4.1), replacing every literal `Duration(...)` in `app/lib/`, with automated verification that no literal `Duration(...)` remains in `app/lib/` outside `OnixMotion`.
- **Out of scope:** Hex geometry/color math (`HexGeometry`, `OnixColors`, step 4), custom tile/board/tray painters (steps 5–6), home carousel and HUD layout redesign (steps 7–8), animations/sound/haptics (steps 9–19), engine rule changes.

## Specs

- **S1** (NFR-07a, FR-18): `docs/ui/src/tokens.css` defines all Ónix dark (§2.2, §3.2) and light (§14.1) color tokens; `node tool/generate-ui.mjs` regenerates `docs/ui/tokens.json` and `app/lib/theme/design_tokens.g.dart`; every token pair of Table 12 meets its minimum WCAG 2.x contrast ratio.
- **S2** (NFR-07, §2.3, §6.7): `Geist-Regular` (400) and `Geist-SemiBold` (600) are bundled in `app/assets/fonts/` and declared in `app/pubspec.yaml`; `HexaBlockTheme` applies `Geist` across dark and light themes; HUD numeric figures apply `FontFeature.tabularFigures()`; Geist (SIL OFL 1.1) is credited in `THIRD_PARTY_NOTICES.md`, `CreditsScreen`, and `LicenseRegistry`.
- **S3** (§4.1, §4.2): `OnixMotion` defines every curve of §4.1 and every timing constant of §4.2; no literal `Duration(...)` exists in `app/lib/` outside `app/lib/theme/onix_motion.dart`.

## Allowed edit surfaces

- `docs/ui/src/tokens.css`, `docs/ui/tokens.json`, `docs/ui/l10n/**`, `tool/generate-ui.mjs`, `tool/generate-ui.test.mjs`, `tool/architecture-rules.json` (if needed)
- `app/pubspec.yaml`, `app/assets/fonts/**`, `app/lib/**`, `app/test/**`
- `THIRD_PARTY_NOTICES.md`, `odd/tasks/0030-onix-block-a.md`, `AI_USAGE.md`

## Tasks

- [x] **T1** (S1) Step 1 — Ónix dark and light tokens in `tokens.css`, regenerate `tokens.json` and `design_tokens.g.dart`, verify NFR-07(a) contrast, commit & push (`e726674`).
- [x] **T2** (S2) Step 2 — Bundle Geist fonts, wire `pubspec.yaml`, `HexaBlockTheme`, HUD tabular figures, credits and `LicenseRegistry`, commit & push (`da5b6bc`).
- [x] **T3** (S3) Step 3 — Create `OnixMotion`, replace literal durations in `app/lib/`, add tests/checks, update `AI_USAGE.md`, commit & push.
- [x] **T5** (S1) Audit fix: the provisional `drop-valid-fill` is marked as such (`acade2c`).
- [x] **T6** (S2) Audit fix: `OnixType` with the thirteen §2.3 styles, HUD labels without capitals, weights 400 and 600 only, Geist authors (`3290c51` red, `99b175b` green).
- [x] **T4** Visual comparison at 390 and 360 width against `ronda-2.html`: home and Hexa Lines game, app on the left, prototype on the right, in `docs/ui/compare/onix-a/`. Animation frames were not compared (see the log).

## Verification

| Spec | Evidence | Verdict |
|---|---|---|
| S1 | `app/test/theme/design_tokens_test.dart`, `tool/generate-ui.test.mjs`, `node tool/generate-ui.mjs --check` | PASS |
| S2 | `app/test/theme/typography_test.dart` (type scale, tabular figures, labels without capitals), `app/test/settings/credits_test.dart`; `flutter test` 91 passed on Flutter 3.47.8 | PASS |
| S3 | `app/test/theme/onix_motion_test.dart`, `tool/architecture-rules.json`, `tool/check-architecture.mjs` | PASS |

## Open questions

- `drop-valid-fill` in §2.2 is computed per dragged piece color (30 %). The prototype (`ghostG3`) fills with the piece color at .3 and strokes in ivory; it has no ivory fill. `IBoardRenderer.paintPreview` does not receive the piece color yet, so `tokens.css` keeps a provisional `rgba(243,238,228,0.30)` until step 9 passes the piece color. Listed as a remaining difference in the PR.
- In light theme (§14.1), `variant-lines`, `variant-fit`, `variant-sort`, `variant-merge` use `#17181B` (matching `text`, as §2.2 sets them to `text` `#ECEAE6` in dark theme), `divider` matches `line` (`rgba(0,0,0,0.09)`), and `success` matches gold (`#7A5D26`).

## Next step

Proceed to Block B (steps 4–6) once Block A draft PR is reviewed.

## Log

- 2026-12-10 11:27 — Eduard Velasco (prompt, verbatim):
  > Construye el bloque A (pasos 1, 2 y 3) de la interfaz Ónix de HexaBlock.
  >
  > Lee primero, enteros: ../hexablock-workspace/design/ESPECIFICACION-IMPLEMENTACION.md y AGENTS.md de este repositorio. La referencia visual y sonora es ../hexablock-workspace/design/2026-12-08-direcciones/claude/ronda-2.html: ábrela en un navegador y lee su código para copiar los valores. La especificación manda sobre tu criterio y sobre el prototipo donde ella lo diga. No inventes colores, tamaños, tiempos, textos ni sonidos: si falta un valor, tómalo del prototipo y anótalo en el PR.
  >
  > Reglas:
  > - Un commit por paso, y push al terminar cada uno. Un paso está hecho solo si cumple su condición «Hecho cuando» de la sección 15.
  > - Rama feat/onix-a, desde main. Un PR en borrador por bloque; esto sustituye al «un PR por paso» de la sección 15.
  > - Restiliza sin quitar funciones, accesos ni textos que la app ya tiene (6.7). No copies del prototipo tableros iniciales, piezas ni datos de ejemplo.
  > - No cambies las reglas del motor. Si un paso necesita que el motor devuelva algo más, hazlo genérico, sin nada específico de una variante en el núcleo, y respeta las capas de AGENTS.md.
  > - No debilites pruebas ni chequeos. Antes de cada push: flutter analyze --fatal-infos, dart format, las pruebas y los chequeos de tool/.
  > - Tarea ODD y AI_USAGE.md según AGENTS.md, con este prompt copiado tal cual.
  > - Al terminar, di qué quedó, qué no pudiste igualar al prototipo y adjunta capturas a 390 y 360 de ancho. No digas que algo se ve igual si no lo comparaste.

- 2026-12-10 — Valentina Maza, relaying Eduard's prompt 2 of 6 to Claude Code (Opus 5.5), verbatim:
  > Después lee ../hexablock-workspace/prompts/2026-12-10/UI-onix.md y ejecuta el bloque A (pasos 1, 2 y 3) con las reglas de su sección «Prompt», incluida la de fidelidad. La rama feat/onix-a puede existir ya con un trabajo previo que no se ve fiel al prototipo ronda-2.html: no lo des por bueno. Compara cada color, tipografía, tamaño, tiempo y curva con la especificación y con el prototipo, corrige lo que no coincida (o rehazlo desde main si es más limpio) y completa lo que falte. Haz commit y push al cerrar cada paso. No uses AskUserQuestion ni subagentes.
- 2026-12-10 — Audit of the earlier commits against the spec and `ronda-2.html` (Claude Code). Kept: every §2.2 and §14.1 color, every §4.1 curve and §4.2 time (checked against the prototype's `TOK` block), the Geist 1.800 files. To fix:
  - Step 1: the open question on `drop-valid-fill` claimed an ivory fill in the prototype; it is the piece color (corrected above).
  - Step 2: the theme maps only part of the §2.3 scale (no sheet title 26, combo label 34, `+N` 17, small button 14); HUD labels are uppercased although §2.3 and §12 (e) say no capitals; two texts ask for weights 700 and 800, which Geist does not ship here (400 and 600 only); the notice names the wrong authors (the font says "The Geist Project Authors").
  - Step 3: complete; `AI_USAGE.md` has no entry for the task.
  - Not done: the side-by-side comparison at 390 and 360. Local Flutter is 3.38.10, CI pins 3.47.8 (installed in `~/development/flutter-3.47.8`).
- 2026-12-10 — Step 2 fixed test first (red `3290c51`: 3 failing; green `99b175b`: `flutter test` all passed, `flutter analyze --fatal-infos` clean, tool checks OK). Flutter 3.47.8 ran in Docker because macOS 13.6 cannot run Dart 3.13. Step 3 needed no change. The side-by-side comparison is still open (T4).
- 2026-12-10 — Valentina allowed a local web server in this session. Side-by-side captures (web release build of `99b175b` against `ronda-2.html`, both served on localhost) at 390×844 and 360×640, in `docs/ui/compare/onix-a/`. Measured in the prototype with computed styles and in the app by sampling pixels:
  - Match: background `#0C0D0F`, surface `#15171A`, text `#ECEAE6`, muted text `#A6A39C`; Geist in every text; HUD figure 22/600, letter spacing −0.22, tabular; HUD label 12/400 muted, no capitals; bar title 17/600, −0.17.
  - Differences outside block A (layout and components of later steps): home layout and the radial `bg-2` glow of §6.1 (step 7: carousel, Continue card, theme toggle, brand with a muted "Suite" instead of the "SUITE" caption), cells, pieces and tray without the §5.2–5.4 painters (step 5), HUD layout (left-aligned three columns with Record).
  - Not compared: animation frames at mid-transition for the step 3 timings and curves; they were checked against the prototype's `TOK` block only.
