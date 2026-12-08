# 0008 — Home, settings, themes, languages and the pause menu (E1)

- **Status:** Verifying — on the final model of #30, on top of #32
- **Owner:** Valentina Maza
- **Branch / PR:** `feat/home-settings` · #<n>
- **Requirements:** FR-01, FR-09, FR-10, FR-17, FR-18, C-25, NFR-03, NFR-04, NFR-07
- **ADRs:** 0003 (one package per layer), 0007 (preferences and plain view models), 0010 (client without value objects)

## Objective

The app opens on the home screen of the mockups and lists every registered game. It opens the settings and keeps the player's choices of sound, language, theme and tile symbols between launches. It also offers the pause menu and the leave confirmation that the game screen will use.

## Problem

The skeleton (#25) shows only a navigation placeholder. Every game task (E3–E6) needs the home screen to reach its game, plus the themes and the translated strings. These already exist:
- the mockups (`docs/ui/`, screens 01, 11, 16 and 17);
- the design tokens (`docs/ui/tokens.json`);
- the strings in both languages (`docs/ui/l10n/app_es.arb`, `app_en.arb`);
- the classes (`docs/domain-model.md` after #30).

## Scope

- **In scope:**
  - **Use cases (`hexablock_application`):**
    - Preferences: `Preferences`, `Language`, `ChangePreferencesUseCase`, `PreferencesService`, `IPreferencesRepository`, `IAudioOutput` (the port only).
    - Home: `VariantModule` (the attributes the home reads), `VariantRegistry`, `GameSummary`, `ListGamesUseCase`, and `CatalogService.listGames`.
  - **Adapters (`hexablock_adapters`):** `HomeViewModel` (cards only) and `SettingsViewModel`.
  - **App:**
    - `SharedPreferencesRepository`.
    - The dark and light themes from the tokens.
    - The ARB files wired to `gen-l10n`.
    - The home, settings, pause menu and leave confirmation widgets, and the routes between them.
- **Out of scope:**
  - The game screen and the games: E2–E6. A card opens a placeholder until its module is registered.
  - `CatalogService.listLevels`: E4.
  - "Continue" and `ContinueGameUseCase` (FR-19): they need the saved game (FR-16, E7). `HomeViewModel` receives the use case, and the button stays hidden while `canContinue` is false.
  - Sync and account: E8. `HomeViewModel` receives `SyncWithServerUseCase`; E1 wires a no-op until E8 exists.
  - Playing sounds: the audio task. E1 stores the two switches, and `PreferencesService` hands them to `IAudioOutput`.

## Specs

- **S1** (FR-01, NFR-04, C-20): Given a `VariantRegistry` with N modules, when the home screen opens, then it shows the suite name, a settings button and one card per module in registration order (screen 01). Each card shows the translated name (`nameKey`) and the variant color that the theme gives for its `gameId`. The home code names no variant: with a test registry of 2 modules, it shows 2 cards.
- **S2** (FR-01, C-25): Given the home screen, when the player taps a card, then the route of that module opens; when the player taps settings, then the settings screen opens; the back button returns to home. Widget tests check all three.
- **S3** (FR-09, FR-10, FR-18): The settings screen (11) changes music on/off, effects on/off, language (Español, English), theme (dark, light) and symbols on the tiles on/off. Each change is applied at once and saved through `ChangePreferencesUseCase`.
- **S4** (FR-09, FR-10, FR-18, NFR-02): Given saved preferences, when the app starts again, then it uses them.
  - `PreferencesService` and `SettingsViewModel` are tested without Flutter, with a fake `IPreferencesRepository` and a fake `IAudioOutput`. Switching the music off reaches the audio output at once: `should_mute_the_music_when_it_is_switched_off` (domain model §12).
  - `SharedPreferencesRepository` is tested with `SharedPreferences.setMockInitialValues`.
- **S5** (FR-10): At first launch, the app uses the device language when it is Spanish or English, and Spanish otherwise. Every text on screen comes from `app/lib/l10n/app_es.arb` and `app_en.arb`: the files of `docs/ui/l10n/`, with the same keys.
- **S6** (FR-18, NFR-07a): Both themes take their colors, type and radii from `docs/ui/tokens.json`. The first launch follows the device's brightness, and the dark theme is used when the device gives none.
- **S7** (FR-17, CU-03): The pause menu (16) offers resume, restart, how to play, settings and quit. Quit opens the leave confirmation (17), which says what is lost and what is kept. Both widgets receive their actions as callbacks and know no variant, so the game screen can use them.
- **S8** (NFR-07b, NFR-07d, NFR-07e): Every screen of this task fits 360 × 780 in both languages without overflow, and every touch target is at least 48 × 48 dp. Widget tests at that size check it.
- **S9** (NFR-03, C-23f): The view models and use cases import no Flutter, and their tests run without it. Test names follow `should_<result>_when_<condition>`, and the tests use the Testing API and Object Mothers of `AGENTS.md` §5.

## Allowed edit surfaces

- `packages/hexablock_application/lib/**` (only the classes of the scope), `packages/hexablock_application/test/**`
- `packages/hexablock_adapters/lib/src/presentation/{home,settings}_view_model.dart`, `packages/hexablock_adapters/test/**`
- `app/lib/**` except `app/lib/game/**`, `app/test/**`, `app/pubspec.yaml`, `app/l10n.yaml`
- `tool/generate-ui.mjs`, `package.json` (its two scripts), and the files it generates: `app/lib/l10n/app_strings.g.dart`, `app/lib/theme/design_tokens.g.dart`
- `odd/tasks/0008-home-settings-navigation.md`, `AI_USAGE.md`

## Tasks

- [ ] **T1** (S3, S4, S9) Preferences: class, enum, ports, service, view model, test first.
- [ ] **T2** (S1, S9) `VariantRegistry`, `GameSummary`, `CatalogService.listGames` and `HomeViewModel`.
- [ ] **T3** (S5, S6) Themes from the tokens and the ARB files with `gen-l10n`.
- [ ] **T4** (S1, S2, S3, S8) Home and settings screens, routes and widget tests.
- [ ] **T5** (S7, S8) Pause menu and leave confirmation.
- [ ] **T6** `SharedPreferencesRepository` and the composition root.
- [ ] **T7** `log-ai-usage` entry.

## Verification

```bash
flutter pub get
dart format --output=none --set-exit-if-changed .
flutter analyze --fatal-infos --fatal-warnings
node tool/run-tests.mjs
node tool/check-coverage.mjs
node tool/check-architecture.mjs
node tool/check-test-names.mjs
node tool/class-model/generate.mjs --check
```

| Spec | Evidence | Verdict |
|---|---|---|
| S1 | `app_start_test.dart`: four cards in registration order; `catalog_service_test.dart` | Pass |
| S2 | `app_start_test.dart`: home → settings → back, home → game | Pass |
| S3 | `settings_test.dart`: English and the light theme applied and stored | Pass |
| S4 | `preferences_service_test.dart`, `settings_view_model_test.dart`, `shared_preferences_repository_test.dart` | Pass |
| S5 | `shared_preferences_repository_test.dart`: device language on a first launch; texts from the ARB files | Pass |
| S6 | `HexaBlockTheme` from `design_tokens.g.dart`; first launch follows the device brightness | Pass |
| S7 | `pause_menu.dart` (no widget test yet) | Partial |
| S8 | `settings_test.dart`: 360 × 780 in es and en, settings button ≥ 48 dp | Pass |
| S9 | 52 tests named by the rule; application coverage 100% | Pass |

## Open questions

1. **Theme "system".** Answered by Eduard in the review of #33 (2026-12-02): `Preferences.theme : ThemeChoice` (light, dark, system), as mockup 11 shows; the first launch uses "system"; the symbols keep the name `tileSymbols`. Done: `ThemeChoice` in the application layer, three options in Settings and `ThemeMode.system` in `HexaBlockApp`.
2. **Language at first launch (S5).** Answered by Eduard in the same review: the device language if it is Spanish or English, otherwise Spanish, as proposed. Done in `Preferences.firstLaunch`.

## Next step

A teammate approves S1–S9 and answers the two open questions in the PR. T1 starts once #25 and #30 are merged.

## Log

- 2026-11-28 — Valentina Maza (verbatim): "ok perfect, nada continuemos sigamos avanzando TODO lo q pueda y me avisas cuando terminemos de hacer todo todo, y hago lo de la mac de mi papa"
- 2026-11-28 — Valentina Maza with Claude (Opus 5.5, claude.ai): draft of the task from the plan (E1: CU-01 to CU-03), the mockups 01, 11, 16 and 17, `docs/domain-model.md` §15 and ADR-0007. Specs only; no code until they are approved.
- 2026-12-01 — Valentina Maza (verbatim): "hola, hay q revisar todo, y ver que podemos ir haciendo"
- 2026-12-01 — Valentina Maza with Claude: specs rewritten for the model of #30. Its `Preferences` now holds the theme and the tile symbols, and `SharedPreferencesRepository` lives in `app/`, which answers old questions 1 and 2. `material_ui` was adopted in #25, which answers old question 3. Two new questions are open: the "system" theme, and the first-launch language.
- 2026-12-01 — Valentina Maza with Claude: code on `feat/home-settings`, stacked on #32. Decisions while writing it:
  - The texts and colors are generated from `docs/ui/l10n/*.arb` and `docs/ui/tokens.json` by `tool/generate-ui.mjs`, not with `gen-l10n`. That avoids `flutter_localizations` and `intl` while Material moves to `material_ui`. The few ICU plural messages are not used yet.
  - The home lists four `ListedGame` entries, which each game task replaces with its module.
  - `SharedPreferencesRepository` uses the `SharedPreferences` API, so its test can use `setMockInitialValues`.
  - Fonts (Fredoka, Nunito) are not bundled yet.
- 2026-12-01 — Valentina on the MacBook Neo: 52 tests green, coverage engine 91.3% and application 100%, one analyzer info fixed.
- 2026-12-02 — Valentina Maza (verbatim): "eduard acaba de montar unos comentarios, vuelve a ver todo y me llego como un error de algo a mi correo del workflow"
- 2026-12-02 — Valentina Maza with Claude: CI failed on the rule `adapters-do-not-import-the-app`. Its pattern `package:hexablock_app` also matched `package:hexablock_application`, so the view models could not import their use cases. The pattern now ends in `/`, with tests in `tool/check-architecture.test.mjs`. CI also runs `tool/generate-ui.mjs --check`. The branch is rebased on `main` after #25. Eduard's answer on #27 to old question 1 (`ThemeChoice` with "system") came before #30, which keeps `darkTheme: bool`; the code follows #30.
- 2026-12-02 — Valentina Maza with Claude: on top of the new #32, following the final model of #30. Open question 1 is closed: `ThemeChoice` (light, dark, system), the system theme on the first launch, and a picker with three options. `Preferences`, `GameSummary`, the three use cases with their input ports, `KeyValuePreferencesRepository` over `IKeyValueStore` in the adapters and `SharedPreferencesStore` in the app (ADR-0012) replace the services and `SharedPreferencesRepository`. `ListGamesUseCase` has no best result, saved game or last game, and `HomeViewModel` no sync indicator, until those ports exist.
- 2026-12-05 — Valentina Maza with Claude: the two open questions updated with Eduard's answers, as his review asked; the branch brought up to date with #32 and the engine core of #34.
