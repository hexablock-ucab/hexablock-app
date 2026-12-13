# 0038 — Fixes of the pre-delivery audit

- **Status:** Done (in review)
- **Owner:** Eduard Velasco
- **Branch / PR:** `fix/audit-findings` (from `feat/model-code-check`, #60); merges after #63, #65 and #60
- **Requirements:** C-05, C-14, C-20, C-22, FR-12, FR-13, FR-16, NFR-01, NFR-02

## Objective

The findings of the audit of 2026-12-13 about the app are fixed without changing what the player sees.

## Scope

- **In scope:** A2, B1, B2, B3, B5, C1–C4, D1–D7, D9–D12 and the share of AI-assisted code (A5).
- **Out of scope:** B4 and B6, which wait for a team decision; the reflections of `AI_USAGE.md`.

## Specs

- **S1** (FR-12): a build without `--dart-define` talks to the deployed API.
- **S2** (C-20, NFR-01): scoring and resolution rules reach each variant through interfaces from the composition root.
- **S3** (NFR-01): the data that differs between variants on screen lives in one entry per variant.
- **S4** (C-05): the field paths of the API stay in its HTTP gateway.
- **S5** (C-05): use cases share behavior through services, not through each other.

## Tasks

- [x] **T1** (S1) Production API by default.
- [x] **T2** (S2) B1: `ILineClearRule`, `ISlideMergeRule`, `ICascadeRule` and the scoring policies injected.
- [x] **T3** (S3) B2 and D12: card figures and the presentation registry; `docs/EXTENSIBILITY.md`.
- [x] **T4** (S4) B3 and B5: rejected progress as an application error; the lines a piece would clear asked to the engine.
- [x] **T5** (S5) D2–D5: level catalogs, game keeping, game closing, game start and server sync as services.
- [x] **T6** D1, D6, D7, D9–D11: required dependencies, effect names, narrower session interfaces, a stateless Fit factory, the first ranked game from the composition root.
- [x] **T7** C1–C3: README excerpts checked in CI, ADR-0009, 0011 and 0012 accepted through the review, the layer table. C4 needed no change on this base.
- [x] **T8** The rate limit of sign-in and registration (429) shows its own message in both languages.
- [x] **T9** The ranking keeps the last page loaded, in memory and per account, and shows it with its time without connection.
- [x] **T10** B4: the streak and the level number reach the screen as view data; the drag rules are in `DragControl`; each motion is an `EffectAnimator` registered in the composition root. No change of behaviour.
- [x] **T11** Second audit: the layers diagram names the Fit and Sort presenters; keeping the better result is decided by the services, inside the transaction of the repository.
- [x] **T12** Play test: a guest is invited to the account under the ranking; the sign-in error suggests creating one; effects are no longer asked for their position at every frame.
- [x] **T13** Play test on Android: the vibration uses the vibrator of the phone, behind `IHapticDevice`, instead of the haptics of touching a key.
- [x] **T14** Play test: the preferences are read before the first frame, so the loading screen uses the chosen theme; Android 12 or later is told the theme for its splash screen; the carousel snaps also when the games arrive after its first build.
- [x] **T15** Play test on an iPhone: the status bar is read over the chosen theme on every screen; the transparent top bars were taken as dark ones.

## Verification

- Every check of the CI ran locally before each commit, except the three golden images that only match on Linux.
- Not checked on a device: the default API address, the lines preview, the figures of the cards, synchronization and saved games.

## Open

- B6 of the audit is not done, by decision of the team. B4 is in its own pull request on top of the fixes, so it can be dropped alone. Its animations and drag need a look on a device.
- The team accepts ADR-0009, 0011 and 0012 in the review of the pull request.
