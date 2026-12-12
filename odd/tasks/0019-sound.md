# 0019 — Sound effects and music (FR-09)

- **Status:** Verifying
- **Owner:** Valentina Maza
- **Branch / PR:** `feat/sound` · on top of #43
- **Requirements:** FR-09, C-06
- **ADRs:** 0003, 0007

## Objective

The games sound: each move, clear, transfer, merge, win and loss plays its effect from the sound map of `docs/ui/audio/README.md`, the music loops while the app is in front, and both obey the switches of Settings at once.

## Problem

The app wired `SilentAudioOutput`: the switches of Settings were stored and applied to nothing. Hexa Fit and Hexa Sort placements raised no effect a listener could hear, since only variant events and the end of a game produced effects.

## Scope

- **In scope:**
  - `AudioManager` (Facade, `IAudioOutput` and `ISessionListener`) over two `ISoundPlayer`s; `AudioplayersSoundPlayer` over `audioplayers`. One cue per update: the strongest kind in `CompositionRoot.cues`.
  - `GameSession` adds the effects `move-applied` and `state-restored` (undo, redo), so every variant sounds when a piece is placed.
  - The 9 effects in `app/assets/audio/`; `main` uses the device audio, the tests keep `SilentAudioOutput`.
  - An original music loop and win and lose jingles, synthesized by `docs/ui/audio/synth/generate.py` (no third-party audio); the music stops while the app is hidden (`appHidden` and `appShown`, from an `AppLifecycleListener` in `main`).
  - The class model: `AudioManager`, `ISoundPlayer`, `AudioplayersSoundPlayer`.
- **Out of scope:** the credits mockup still names MintoDog's music (the credits screen is not built yet; it must name the original music instead); the tap, toggle and rotate sounds; the pitch steps of a Sort cascade and of Merge values; the PNG and SVG renders of the diagrams (PlantUML is not available in the workspace).

## Specs

- **S1** (FR-09): A placement that clears lines plays only the clear cue; a kind without a cue plays nothing.
- **S2** (FR-09): With effects off nothing plays; switching the music on loops it once and switching it off stops it; hiding the app stops it and showing it plays it again.
- **S3** (C-06): Every applied move and every undo or redo sends an effect to the session listeners.

## Allowed edit surfaces

- `packages/hexablock_application/lib/src/session/game_session.dart`, `packages/hexablock_application/test/use_cases/gameplay_use_cases_test.dart`
- `app/lib/platform/**`, `app/lib/composition_root.dart`, `app/lib/main.dart`, `app/pubspec.yaml`, `app/assets/audio/**`, `app/test/platform/**`
- `docs/diagrams/class-model.json` and its generated files, `docs/ui/audio/README.md`, `THIRD_PARTY_NOTICES.md`
- `odd/tasks/0019-sound.md`, `AI_USAGE.md`

## Tasks

- [x] **T1** (S3) The two effects in `GameSession`, with a test.
- [x] **T2** (S1, S2) `AudioManager`, `ISoundPlayer`, `AudioplayersSoundPlayer`, with tests over a fake player.
- [x] **T3** The assets, the cues and the wiring in `main`; the class model and the notices.
- [x] **T4** `log-ai-usage` entry.
- [x] **T5** (S2) The original music and jingles, and the music stopped in the background.

## Verification

| Spec | Evidence | Verdict |
|---|---|---|
| S1, S2 | `app/test/platform/audio_manager_test.dart` | CI |
| S3 | `gameplay_use_cases_test.dart` (`should_emit_a_move_and_a_restore_effect_…`) | Pass (workspace) |

## Open questions

1. **Music.** The original loop replaces MintoDog's track that the team chose in #19. If the team prefers that track, it is one file in `app/assets/audio/` and one line in `CompositionRoot.deviceAudio`.

## Log

- 2026-12-05 — Valentina Maza (verbatim, accepting the proposal of sound and music): "sip"
- 2026-12-05 — Valentina Maza with Claude: the effects of the sound map played by `AudioManager` from the session updates, behind the switches of Settings.
- 2026-12-05 — Valentina Maza (verbatim, asked whether Claude could make the music and jingles instead of downloading them): "generalo tu!"
- 2026-12-05 — Valentina Maza with Claude: an original music loop and two jingles synthesized with NumPy; the music stops while the app is hidden.
