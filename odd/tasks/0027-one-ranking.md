# 0027 — One RANK-1 order per variant

- **Status:** Verifying
- **Owner:** Valentina Maza
- **Branch / PR:** `refactor/one-ranking` · #<n>
- **Requirements:** FR-08, FR-12, RANK-1
- **ADRs:** ADR-0009, ADR-0012

## Objective

Each variant's RANK-1 order is written once, in its progress model in the engine, and everything else that compares two results asks for that order.

## Problem

The audit of 2026-12-08 (the description of #45) found the ranking in three places besides the progress models: `HexaFitModule.isBetter` and `HexaSortModule.isBetter` copied the engine's order, `DriftProgressRepository` accepted a `ProgressComparator`, and it fell back to its own `_defaultIsBetter`, which guessed the order from the statistics a result happened to carry. A change in one copy would not reach the others.

## Scope

- **In scope:**
  - `FitLevelProgress.outranks` and `SortLevelProgress.outranks`, static because the order needs no level; `isBetter` calls them.
  - `HexaFitModule.isBetter` and `HexaSortModule.isBetter` call them; Lines and Merge already called `HighScoreProgress`.
  - `DriftProgressRepository` takes the `VariantRegistry` as a required argument and asks the game's module; `ProgressComparator` and `_defaultIsBetter` are removed.
  - The test modules of the application package use the engine's order instead of comparing stars only; the adapters tests get a registry of the four orders.
  - The class model: `outranks` on both progress models, and the `variants` association of the repository.
- **Out of scope:** `ListedGame` (dead code, its `isBetter` returns false); the RANK-2 and RANK-3 orders of the API.

## Specs

- **S1** (RANK-1): Saving a result that is not better under the variant's order keeps the stored best.
- **S2**: The order of Fit and Sort is written once in the engine; modules, repository and sync reach it through `IVariantModule.isBetter`.

## Allowed edit surfaces

- `packages/hexablock_engine/lib/src/variants/hexa_fit/fit_level_progress.dart`, `packages/hexablock_engine/lib/src/variants/hexa_sort/sort_level_progress.dart`
- `packages/hexablock_adapters/lib/src/persistence/drift_progress_repository.dart`, `packages/hexablock_adapters/lib/src/variants/hexa_fit/hexa_fit_module.dart`, `packages/hexablock_adapters/lib/src/variants/hexa_sort/hexa_sort_module.dart`
- `packages/*/test/**`
- `docs/diagrams/class-model.json` and the files it generates
- `odd/tasks/0027-one-ranking.md`, `AI_USAGE.md`

## Tasks

- [x] **T1** (S2) `outranks` in the engine and the modules calling it.
- [x] **T2** (S1, S2) The repository asks the registry; comparator and fallback removed.
- [x] **T3** Tests and class model.
- [x] **T4** `log-ai-usage` entry.

## Verification

| Spec | Evidence | Verdict |
|---|---|---|
| S1 | `drift_persistence_test.dart` (`should_keep_existing_best_…`), now over the engine's orders | CI |
| S2 | `git grep isBetter` shows one body per order: `HighScoreProgress`, `FitLevelProgress`, `SortLevelProgress` | Pass |

Engine and application tests pass in the workspace (34 files); the adapters tests need drift and run in CI.

## Open questions

None.

## Log

- 2026-12-08 — Eduard Velasco (in the group chat, faithful paraphrase): unify the ranking of results, which today is implemented in three places; the details are in the description of #45.
- 2026-12-08 — Valentina Maza with Claude: the order stays in the progress models, the modules and the repository ask for it.
