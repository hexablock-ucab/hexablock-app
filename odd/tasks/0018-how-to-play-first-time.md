# 0018 — How to play opens by itself the first time (FR-17)

- **Status:** Verifying
- **Owner:** Valentina Maza
- **Branch / PR:** `feat/how-to-play-first-time` · on top of #42
- **Requirements:** FR-17, FR-09
- **ADRs:** 0007, 0012

## Objective

The first time the player starts a game, How to play opens by itself over the paused game, as mockup 19 says; it never opens by itself again for that game.

## Problem

Task 0016 left this out because it needs a stored mark per game. Also, `HexaFitModule.isBetter` and `HexaSortModule.isBetter` repeat the order of `FitLevelProgress` and `SortLevelProgress` (task 0017, open question 1) and nothing checked that both agree.

## Scope

- **In scope:**
  - `Preferences.howToSeen`, `hasSeenHowTo` and `withHowToSeen`; `KeyValuePreferencesRepository` stores them under `preferences.howToSeen`; `SettingsViewModel.markHowToSeen`. The class model (`class-model.json`) and its generated files.
  - `GameScreen` opens How to play when the game starts and the game was never seen: it pauses (the Fit board hides and its clock stops), shows the modal, marks the game and resumes.
  - Tests that the order of both modules equals the order of their progress models on every pair of a set of results.
- **Out of scope:** the PNG and SVG renders of the class diagrams (PlantUML is not available in the workspace; they are rendered before the next delivery).

## Specs

- **S1** (FR-17): A player who never opened Hexa Fit sees How to play, with the paused clock, when the first level starts.
- **S2** (FR-17, FR-09): After it was shown once, starting the game again does not open it; the mark survives a restart (stored with the preferences).
- **S3** (RANK-1): `HexaFitModule.isBetter` and `HexaSortModule.isBetter` answer the same as `FitLevelProgress.isBetter` and `SortLevelProgress.isBetter`.

## Allowed edit surfaces

- `packages/hexablock_application/lib/src/session/preferences.dart`, `packages/hexablock_application/test/session/**`
- `packages/hexablock_adapters/lib/src/persistence/key_value_preferences_repository.dart`, `packages/hexablock_adapters/lib/src/presentation/settings_view_model.dart`, `packages/hexablock_adapters/test/**`
- `app/lib/game/game_screen.dart`, `app/lib/hexablock_app.dart`, `app/test/**`
- `docs/diagrams/class-model.json` and the files it generates
- `odd/tasks/0018-how-to-play-first-time.md`, `AI_USAGE.md`

## Tasks

- [x] **T1** (S2) The mark in `Preferences`, the repository and the view model, with tests; the class model.
- [x] **T2** (S1, S2) `GameScreen` opens How to play the first time; widget tests.
- [x] **T3** (S3) The order tests of the two modules.
- [x] **T4** `log-ai-usage` entry.

## Verification

| Spec | Evidence | Verdict |
|---|---|---|
| S1, S2 | `how_to_play_test.dart` (first time, second time) | CI |
| S2 | `preferences_test.dart` (application), `key_value_preferences_repository_test.dart`, `settings_view_model_test.dart` | Pass (application); CI |
| S3 | `state_codecs_and_modules_test.dart` (`IVariantModule.isBetter` group) | CI |

## Open questions

None.

## Log

- 2026-12-04 — Valentina Maza (verbatim, on the two proposals): "si"
- 2026-12-04 — Valentina Maza with Claude: the mark per game in the preferences, How to play opening by itself in `GameScreen`, and the tests that keep both orders equal. The widget tests start with every game seen unless they say the player is new.
