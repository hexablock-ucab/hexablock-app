# 0021 — Audit and merge of the pull request stack #34 to #45

- **Status:** Done
- **Owner:** Eduard Velasco (with Claude Code)
- **Branch / PR:** the fixes live in the branch of the pull request where each defect was born; this document travels in `fix/place-pieces` · #45
- **Requirements:** C-05, C-12, C-20, C-23 to C-25, C-31, NFR-01, NFR-02, FR-16, FR-19, LINES-5, FIT-7
- **ADRs:** ADR-0004, ADR-0006, ADR-0007, ADR-0010, ADR-0012

## Objective

Every pull request of the stack (#34 → #32 → #33 → #36 → … → #45) reaches `main` with no defect that breaks the assignment, a rule on `main` or the game logic.

## Problem

#34, #40 and #41 were written mostly by another AI agent and never audited in depth; #32 and #33 carried change requests. Squash-merging the stack without an audit would put those defects in `main`.

## Scope

- In scope: auditing each diff against the assignment (§2, §3.1–3.5), `AGENTS.md`, the ADRs, `docs/game-rules.md` and `docs/diagrams/class-model.json`; fixing the blocking findings in the branch where they were born; approving and squash-merging in order.
- Out of scope: the improvements (listed in the description of #45); PR #31 and the branches `chore/web-ios-preview`, `feat/drag-and-drop`, `feat/save-all-variants`, `feat/api-sync`.

## Specs

- **S1** (assignment §3.2, C-20): no condition on the variant type in the engine, the use cases or the generic screen.
- **S2** (AGENTS.md §4): every public transition of a game state keeps its invariant or raises a domain error.
- **S3** (AGENTS.md §5, C-23e): every test has one act, and each variant has a Testing API and an Object Mother.
- **S4** (AGENTS.md §4): the class model matches the code of every class it draws.
- **S5** (FR-16, FR-19): Continue opens the game the player picked.
- **S6** (C-12, C-31, LINES-5, ADR-0004): levels and Lines pieces are data, and the board geometry stays behind `ITopology`.
- **S7** (C-25): widget tests cover victory, defeat and level locking.

## Findings and where they were fixed

| PR | Blocking finding | Fix |
|---|---|---|
| #34 | `CapabilitySet.redo()` answered `true` when the engine refused the restore | `IRedoable.redo()` returns `bool` (269c44c) |
| #36 | `SortState.withStackPlaced` overwrote an occupied cell; no Sort Testing API; tests with several acts | 98a8467, 87ecc2e |
| #37 | `FitState.withPlaced/withLifted/withRotated` broke the invariant (FIT-7); no Fit Testing API; tests with several acts | `fix(hexa-fit)` and `test(hexa-fit)` commits |
| #40 | Hexa Merge class model out of date with the code; tests with several acts | 58339be, e086918, a8a72aa |
| #41 | Continue resumed the wrong game; Merge and Sort knowledge in `GameScreen` (the last Fit piece could not turn); level counts and the Lines catalog hard-coded; no victory, defeat or locking widget tests; use case scripts with ten acts; Merge module odds missing in the model | 4832d5b, 6ce92db, 9ee875a, 64b9b29, 9fa634c, 8d0e08a |
| #45 | `dropAnchor` hard-coded the hex distance in layer 3 | e87b6d8, cee3eb8 |

#32 and #33: every change Eduard requested was verified in the code; the threads were answered and resolved.

## Log

- 2026-12-08 — Eduard (verbatim): "Lee y ejecuta las instrucciones del archivo C:\Users\Usuario\Documents\Proyectos\hexablock\hexablock-workspace\prompts\2026-12-08-noche\N1-auditoria-y-fusion.md"
- 2026-12-08 — Four independent `architecture-reviewer` audits (engine core, Sort and Fit, Lines and Merge, layers 2 to 4); blocking findings above; improvements listed in #45.
- 2026-12-08 — Each fix was made test first by an `odd-worker` in the branch's worktree, checked by the parent and propagated upward with `git merge` (no rebase, no force push).
- 2026-12-08 — Eduard (verbatim): "Te interrumpió el límite de uso. Continúa exactamente donde quedaste. Antes de seguir: revisa git status y git log, haz commit de lo que ya funciona y push, para no perder trabajo si vuelve a cortarse. Desde ahora haz commit y push al cerrar cada paso. Luego termina la tarea según tus instrucciones originales."
- 2026-12-08 — A merge of `feat/sound` into `fix/place-pieces` was pushed with four failing tests (the output filter hid the failure); fixed in the next commit (cee3eb8) before #45 was merged.
- 2026-12-08 — Squash-merged in order, each after a green CI: #34, #32, #33, #36, #37, #38, #39, #40, #41, #42, #43, #44; #45 last, with this document. After each squash the next branch merged `main`; every merge was checked to change no file of the branch.
