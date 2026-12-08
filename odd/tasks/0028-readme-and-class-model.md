# 0028 — README without TODOs and the classes missing from the class model

- **Status:** Verifying
- **Owner:** Valentina Maza
- **Branch / PR:** `docs/readme-class-model` · #<n>
- **Requirements:** C-06, C-08, C-09
- **ADRs:** ADR-0009

## Objective

The README has no TODO left and shows an excerpt of every design pattern, and the class model draws every class of the code that the audit of 2026-12-08 found missing.

## Problem

The audit of 2026-12-08 (the description of #45) found that the README kept TODOs for the screenshots, the layers diagram, AOP and offline play; that Singleton by injection, Adapter and Facade had no excerpt (C-06); that `LineClearRule` and `SlideMergeRule` were labelled Strategy with a single implementation each; that the Hexagonal Grids row of the notices still said TODO; and that `JsonFields`, `HowToPlay`, `PauseChoice`, `SilentAudioOutput`, `ApplicationGraph`, `BoardPalette`, `GameEntryScreen`, `ProgressComparator` and the generated UI constants were not in the class model.

## Scope

- **In scope:**
  - README: the mockups of the four games, a layers diagram (Mermaid) with one line per layer, excerpts of Singleton by injection, Adapter and Facade, the Strategy row without the two rules, AOP pointing to the API, and the offline table from ADR-0009.
  - `THIRD_PARTY_NOTICES.md`: the Hexagonal Grids row names `hex_topology.dart`. `AGENTS.md`: the Strategy row names `IGameRules`.
  - Class model: `JsonFields`, `SilentAudioOutput`, `BoardPalette`, `DesignColors` and `AppStrings` (which read the generated UI constants), `GameEntryScreen`, `HowToPlayButton`, `CreditsScreen`; the records `HowToPlay` and `ApplicationGraph`; `CompositionRoot.buildGraph`.
- **Out of scope:** `ProgressComparator`, which #49 removes; `PauseChoice` (see the open question); the PNG and SVG renders, which need PlantUML; captures of the running app, which wait for the new visual direction.

## Specs

- **S1** (C-09): The README has no TODO.
- **S2** (C-06): Every pattern of the table has an excerpt with a link to its lines.
- **S3**: The classes listed by the audit are in the class model, which passes its rules.

## Allowed edit surfaces

- `README.md`, `THIRD_PARTY_NOTICES.md`, `AGENTS.md`
- `docs/diagrams/class-model.json` and the files it generates
- `odd/tasks/0028-readme-and-class-model.md`, `AI_USAGE.md`

## Tasks

- [x] **T1** (S1, S2) README sections and excerpts.
- [x] **T2** Notices and `AGENTS.md`.
- [x] **T3** (S3) Class model.
- [x] **T4** `log-ai-usage` entry.

## Verification

| Spec | Evidence | Verdict |
|---|---|---|
| S1 | `grep TODO README.md` finds nothing | Pass |
| S2 | Each excerpt checked against the lines it links | Pass |
| S3 | `node tool/class-model/generate.mjs --check` and the tool tests | Pass |

## Open questions

1. **`PauseChoice`.** It is the answer of `showPauseMenu`, a function, and no class has a member of that type, so the model's rules refuse it as a class without relations. Drawing it needs a class for the pause menu or leaving it out; it is left out for now.
2. **Class diagram images.** The `.puml` files are regenerated; the PNG and SVG need PlantUML, which this session cannot run.

## Log

- 2026-12-08 — Eduard Velasco (in the group chat, faithful paraphrase): the app README without TODOs, with the Singleton, Adapter and Facade excerpts; the classes missing from the class model and the diagrams; the details in the description of #45.
- 2026-12-08 — Valentina Maza with Claude: README, notices and class model.
