# 0022 — Preview the app on the web and on an iPhone without a Mac

- **Status:** Verifying
- **Owner:** Eduard Velasco
- **Branch / PR:** `chore/web-ios-preview` · #47 (draft), base `main`
- **Requirements:** C-30, FR-08, FR-09, FR-16, NFR-02, NFR-07
- **ADRs:** 0002, 0003, 0007, 0008, 0012

## Objective

A developer with a Windows PC and an iPhone can see UI changes in the PC browser and in Safari within seconds, and can install the app on the iPhone without a Mac.

## Problem

The only way to see the app on an iPhone is to build it on a Mac. The team's Windows machines can run it only on Android, so a visual change takes a long loop to check on iOS.

## Scope

- **In scope:** the web platform of `app/` as a development preview; the platform-specific SQLite openers in layer 4; two LAN preview scripts; an unsigned IPA built on a macOS runner and the guide to sideload it from Windows.
- **Out of scope:** publishing the web build anywhere; a web delivery of the game; the Android platform; the CI workflow `ci.yml`; changing ADR-0008.

## Specs

- **S1** (NFR-02): Given the app code, when `flutter build web --release` runs, then it compiles, and only `app/` chooses the database engine of each platform.
- **S2** (FR-08): Given a level completed in the browser, when the page reloads, then the progress is still there.
- **S3** (FR-09, NFR-02): Given the app in Chrome, when one level of each of the four variants is played, then the console shows no error.
- **S4** (NFR-07): Given the phone's Safari, when the player adds the page to the home screen, then it has the HexaBlock name and icon and opens full screen.
- **S5**: Given `tool/serve-lan.ps1`, when a source file changes and `r` is pressed, then every connected browser shows the change without losing its state.
- **S6** (C-30): Given the workflow `ios-unsigned.yml`, when it runs on a macOS runner, then it uploads `HexaBlock-unsigned.ipa` with the four variants.

## Allowed edit surfaces

- `app/web/**`, `app/lib/main.dart`, `app/lib/composition_root.dart`, `app/lib/platform/**`, `tool/architecture-rules.json`, `docs/EXTENSIBILITY.md`, `tool/serve-lan.mjs`, `app/pubspec.yaml`, `app/.metadata`, `app/ios/Runner/Assets.xcassets/**`, `app/test/**`, `pubspec.lock`
- `packages/hexablock_adapters/lib/src/persistence/app_database.dart`, `packages/hexablock_adapters/test/persistence/**`
- `tool/serve-lan*.ps1`, `tool/lan-preview.ps1`, `tool/serve-web.mjs`, `tool/fetch-web-sqlite.mjs`, `tool/web-sqlite.test.mjs`, `tool/generate-app-icons.mjs`
- `.github/workflows/ios-unsigned.yml`, `.gitattributes`, `README.md`, `docs/ios-sideload.md`, `docs/domain-model.md`, `docs/diagrams/**`, `THIRD_PARTY_NOTICES.md`, `AI_USAGE.md`, this file

## Tasks

- [x] **T1** (S4) Add the web platform, name, theme color and icons.
- [x] **T2** (S1, S2) Platform openers of the database in layer 4; `sqlite3.wasm` and the drift worker, with their fetch script and check.
- [x] **T3** (S5) LAN preview scripts, development and release.
- [x] **T4** (S6) Unsigned IPA workflow and sideload guide.
- [x] **T5** README section, third-party notices.
- [x] **T6** `log-ai-usage` entry.

## Verification

```bash
dart format --output=none --set-exit-if-changed .
flutter analyze --fatal-infos
node tool/run-tests.mjs
node tool/check-architecture.mjs
node tool/check-test-names.mjs
node tool/check-coverage.mjs
node tool/generate-ui.mjs --check
node tool/class-model/generate.mjs --check
node --test "tool/**/*.test.mjs"
```

| Spec | Evidence | Verdict |
|---|---|---|
| S1 | `flutter build web --release` passes; `app/lib/platform/database_opener.dart` is the only opener; the new rule fails on `drift/native` in adapters | Pass |
| S2 | Hexa Fit level 1 completed, page reloaded, 3 stars and level 2 unlocked: Brave on `localhost`, WebKit on the LAN address | Pass (not on a physical iPhone) |
| S3 | One game of each variant in the release build: no error in the console. `flutter run -d chrome` (Brave, headless) starts without errors. WebKit for Windows lacks Web Audio and logs it; the game goes on | Pass |
| S4 | Name, theme color and icons in `manifest.json` and `index.html` | Pass by inspection; Add to Home Screen needs the iPhone |
| S5 | One `r` reloaded two browsers (about 2 s each); the open dialog and screen stayed | Pass |
| S6 | `ios-unsigned.yml` built and uploaded the IPA on `macos-latest` (run from a temporary branch trigger) | Pass; the sideload itself is untried |

## Open questions

1. Sideloading from Windows is not one of the two routes of C-30. It stays a development tool unless the team amends ADR-0008.
2. ADR-0012, which this change follows, is still *Proposed*.

## Next step

On the iPhone: run `tool/serve-lan.ps1`, accept the firewall prompt, open the printed address and add it to the home screen; then try one sideload with Sideloadly.

## Log

- 2026-12-08 — Eduard (prompt): "Lee y ejecuta las instrucciones del archivo C:\Users\Usuario\Documents\Proyectos\hexablock\hexablock-workspace\prompts\2026-12-08-noche\N2-preview-web-e-iphone.md"
- 2026-12-08 — Eduard (prompt file N2, verbatim): "Objetivo: que Eduard, que tiene PC con Windows y un iPhone pero no Mac, pueda iterar la parte visual en minutos: ver la app a la vez en el navegador del PC y en el Safari del iPhone por la misma Wi-Fi, con hot reload. Además, poder instalar la app de verdad en el iPhone sin Mac."
- 2026-12-08 — Finding: the iOS platform already exists, named "HexaBlock", with bundle id `ve.edu.ucab.hexablock.hexablockApp`. An iOS bundle id cannot hold `_`, so this is the counterpart of Android's `ve.edu.ucab.hexablock.hexablock_app`; it stays.
- 2026-12-08 — Finding: only `AppDatabase.inMemory()` and `AppDatabase.file()` (layer 3, `dart:io`) keep the app from compiling to the web. The class model already shows `AppDatabase` with its executor constructor alone, and ADR-0007 puts storage openers in `app/`, so both factories move there.
- 2026-12-08 — Progress (state for a resumed session): T1, T2 and T3 are implemented and uncommitted. `flutter build web --release` passes (S1); engine (246) and application (33) tests pass compiled to JavaScript in headless Brave (the PC has no Chrome). Next: play the four variants and check persistence on the release build, `flutter run -d chrome`, T4 (iOS workflow and guide), T5, T6, all gates, draft PR.
- 2026-12-08 — Finding (S5): Flutter 3.47.8 attaches its debugger to the first browser of a `web-server` only. A second browser on the same server stays blank (LAN address) or breaks hot reload for both ("No proxy service found for appId"); `--no-dds` loads both but drops the reload responses. Decision: `tool/serve-lan.mjs` runs one server per browser (phone 8080, PC 8081) and forwards each key to both. Verified: one `r` reloaded both in about 2 s and kept the open screen.
- 2026-12-08 — `architecture-reviewer`: request-changes. (1) ADR-0007 and the class model name `drift_flutter`, which the code never used: adopted, with the same database file on phones. (2) `docs/EXTENSIBILITY.md` pointed at `CompositionRoot` for another opener: fixed. Also added the architecture rule it suggested. Left as it was: the class model's `CompositionRoot` shows no constructor parameters, as before this task.
- 2026-12-08 — Verification after that change: analyze, 371 tests, architecture, class model and web build pass; persistence replayed in Brave and WebKit.
- 2026-12-08 — The base `fix/place-pieces` advanced during the night; merged it (up to `cee3eb8`), keeping its asynchronous `buildGraph` with the required database. After the last merge: analyze, 541 tests, coverage (98.2 % and 99.1 %), architecture, test names, UI and class-model checks and the web build pass; the release build was replayed in Brave (four variants, progress kept).
- 2026-12-08 — Observed, not part of this task: Hexa Lines shows the raw key `hexa-lines-does-not-fit` as its notice.
- 2026-12-08 — Draft pull request #47 opened; CI green (`quality`, `commits`, `pr-title`). `flutter build apk --debug` also passes on Windows with `drift_flutter`.
- 2026-12-08 — User: "toda la pila ya está fusionada en main. Al terminar, haz git merge origin/main en tu rama (sin rebase), resuelve conflictos conservando ambas entradas en AI_USAGE.md, y abre o reapunta tu PR contra main, no contra fix/place-pieces." Done: merged `main` (the stack reached it as squash commits, so the tree differs from `main` only in this task's files), every AI usage entry kept, #47 targets `main`. Analyze, format, 541 tests, coverage, architecture, UI, class-model, level-sync checks and the web build pass after the merge.
