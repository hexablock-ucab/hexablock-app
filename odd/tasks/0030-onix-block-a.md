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
- [ ] **T4** Visual comparison at 390 and 360 width against `ronda-2.html` and open draft PR.

## Verification

| Spec | Evidence | Verdict |
|---|---|---|
| S1 | `app/test/theme/design_tokens_test.dart`, `tool/generate-ui.test.mjs`, `node tool/generate-ui.mjs --check` | PASS |
| S2 | `app/test/theme/typography_test.dart`, `app/test/settings/credits_test.dart` | PASS |
| S3 | `app/test/theme/onix_motion_test.dart`, `tool/architecture-rules.json`, `tool/check-architecture.mjs` | PASS |

## Open questions

- `drop-valid-fill` in §2.2 is computed per dragged piece color (30 %); until Step 9 replaces the drag preview painter, `tokens.css` keeps `#F3EEE4` at 30 % (`rgba(243,238,228,0.30)`) — matching `ronda-2.html`'s `MARFIL` fallback — so `BoardPalette` continues to render a valid preview.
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
