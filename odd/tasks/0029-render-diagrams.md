# 0029 — Render the class diagram images again

- **Status:** Done
- **Owner:** Eduard Velasco
- **Branch / PR:** `docs/render-diagrams`
- **Requirements:** C-11
- **ADRs:** —

## Objective

Every `.puml` of the class diagram has a current `.png` and `.svg`.

## Problem

The images were not rendered since pull request #34, so they showed classes and legends that `main` no longer has.

## Scope

- In scope: render every class diagram view; the legend mark that did not render; the `tool/` test that failed on Windows.
- Out of scope: the layout engine (pull request #31); the Clean layers and extensibility diagrams, which `main` does not have yet.

## Specs

- **S1** (C-11): each `class-diagram*.puml` has a `.png` at 2x and a `.svg` rendered from it.
- **S2** (C-11): the legend of each view shows the mark of each of the four layers.
- **S3**: `differences` names a level with `/` on every system.

## Allowed edit surfaces

- `docs/diagrams/`, `tool/class-model/`, `tool/sync-levels.mjs`, `AI_USAGE.md`, `odd/tasks/0029-render-diagrams.md`

## Tasks

- [x] **T1** (S2) Test, then fix the legend in the generator.
- [x] **T2** (S3) Fix the level names; the existing test stays as it is.
- [x] **T3** (S1) Render with PlantUML 1.2026.10 (official release, checksum verified) and Java 21.
- [x] **T4** `AI_USAGE.md` entry.

## Verification

```bash
node tool/class-model/generate.mjs --check
node --test "tool/**/*.test.mjs"
```

| Spec | Evidence | Verdict |
|---|---|---|
| S1 | 14 sources, 14 PNG, 14 SVG; PlantUML exits 0; views opened and read | Pass |
| S2 | New test; legend read in the rendered image | Pass |
| S3 | `node --test "tool/**/*.test.mjs"`: 69 pass, 0 fail on Windows | Pass |

A script over the 13 class views found no relation line that crosses a class box. Lines still cross package frames and some package titles.

## Open questions

- The Clean Architecture layers diagram and the extensibility diagram (C-11) are only in pull request #31, which has changes requested.

## Next step

Review and merge; from then on each pull request renders the images it changes (`docs/diagrams/README.md`).

## Log

- 2026-12-08 — Request (original in Spanish): "Regenerate the diagram images once, in a single pull request, as an authorized exception; open some images and look at them; fix the `tool/` test that fails on Windows without weakening it."
