# 0026 — Credits and licenses screen (S20, mockup 23)

- **Status:** Verifying
- **Owner:** Valentina Maza
- **Branch / PR:** `feat/credits` · #<n>
- **Requirements:** S20, FR-09, FR-10
- **ADRs:** —

## Objective

Settings → Credits and licenses opens a screen that names the team, the sounds and music the app ships, the references its algorithms follow, and Flutter's page of open-source licenses, with the course and the version at the foot.

## Problem

The Settings row "Créditos y licencias" existed since E1 but opened nothing. Mockup 23 still credited the Fredoka and Nunito fonts, which only the mockups use, and MintoDog's music, which task 0019 replaced with the team's own.

## Scope

- **In scope:**
  - `CreditsScreen` in `app/lib/settings/`, opened from the Settings row; `showLicensePage` for the open-source licenses.
  - `appVersion` in `app/lib/app_info.dart`, with a test that keeps it equal to the `version` of `app/pubspec.yaml`.
  - The new strings in `docs/ui/l10n/` (Spanish and English) and their generated constants; "Fuentes, sonidos y música" becomes "Sonidos y música".
  - Mockups 23 and 11 updated to match, and their PNGs rendered again at 390 × 844 @2x.
- **Out of scope:** opening the Red Blob Games page from the app (it needs a URL plugin); adding the Kenney and Mulberry32 notices to Flutter's license registry.

## Specs

- **S1** (S20): Settings → Credits shows the team, the sounds and music, the references, the course and the version in the language of the app.
- **S2** (S20): The open-source licenses row opens Flutter's license page.
- **S3**: The version shown is the one of `app/pubspec.yaml`.

## Allowed edit surfaces

- `app/lib/settings/**`, `app/lib/app_info.dart`, `app/lib/screen_keys.dart`, `app/lib/l10n/app_strings.g.dart`, `app/test/**`
- `docs/ui/l10n/**`, `docs/ui/src/11-settings.html`, `docs/ui/src/23-credits.html`, `docs/ui/png/11-settings.png`, `docs/ui/png/23-credits.png`, `THIRD_PARTY_NOTICES.md`
- `odd/tasks/0026-credits.md`, `AI_USAGE.md`

## Tasks

- [x] **T1** (S1, S2) `CreditsScreen`, its strings and the Settings row.
- [x] **T2** (S3) `appVersion` and its test.
- [x] **T3** Mockups 11 and 23 and their PNGs; the notices.
- [x] **T4** `log-ai-usage` entry.

## Verification

| Spec | Evidence | Verdict |
|---|---|---|
| S1, S2 | `app/test/settings/credits_test.dart` (widget tests) | CI |
| S3 | `credits_test.dart` (`should_match_the_pubspec_version_…`) | CI |

## Open questions

1. **Task numbers.** The branches `feat/api-sync`, `feat/save-all-variants` and `feat/drag-and-drop` each carry a task 0021, and `main` already has `0021-stack-audit.md`; this task takes 0026 to stay clear of their renumbering.

## Log

- 2026-12-08 — Valentina Maza (verbatim, accepting the credits screen as her next task): "si hagamosla"
- 2026-12-08 — Valentina Maza with Claude: the credits screen of mockup 23 with the assets the app really ships, the license page and the version.
