# Sounds and music

Proposed sound map for FR-09, in the same pull request as the mockups so the team can listen before the app exists.
Every effect here is from [*Interface Sounds* by Kenney](https://kenney.nl/assets/interface-sounds), CC0 1.0 (public domain; [`LICENSE-kenney-interface-sounds.txt`](LICENSE-kenney-interface-sounds.txt)), copied unchanged from the pack. The music and the two jingles are the team's own, synthesized by [`synth/generate.py`](synth/generate.py) into `app/assets/audio/`.
Listen to all of them in a browser: open [`listen.html`](listen.html).
The app plays copies of these files from `app/assets/audio/` through `AudioManager` (task 0019); the cue of each event is one line of `CompositionRoot.cues`, so a sound is replaced by changing a file or that line. The tap, toggle and rotate sounds are not wired yet.

## Effects

| Event | File | Length | Notes |
|---|---|---|---|
| Tap a button or a card | `click_002.wav` | 0.01 s | |
| Switch a setting | `toggle_001.wav` | 0.16 s | |
| Place a piece or a stack (Lines, Fit, Sort) | `drop_002.wav` | 0.20 s | |
| Rotate a piece (Fit) | `tick_002.wav` | 0.02 s | Once per 60° step. |
| Remove a placed piece, undo (Fit, Merge) | `back_002.wav` | 0.09 s | |
| Invalid placement | `error_008.wav` | 0.14 s | Soft, so it does not punish. |
| Clear one line (Lines) | `confirmation_002.wav` | 0.56 s | |
| Clear several lines at once (Lines) | `confirmation_004.wav` | 0.50 s | |
| One cascade transfer (Sort) | `glass_002.wav` | 0.13 s | Each step of a cascade a little higher in pitch, so a long chain is heard. |
| Remove a block of 10 (Sort) | `confirmation_003.wav` | 0.32 s | |
| Merge two tiles (Merge) | `pluck_001.wav` | 0.11 s | Higher pitch for higher values. |
| Reach the target tile (Merge) | `maximize_006.wav` | 0.39 s | |
| Win a level or a game | `jingle_win.wav` (app assets) | 1.4 s | Original: a rising C major arpeggio with a sparkle. |
| Lose a game | `jingle_lose.wav` (app assets) | 1.5 s | Original: a soft falling G–E♭–C, quieter, so it does not punish. |

## Music

The music is original (task 0019): `music_loop.wav`, a calm 19.2 s loop at 100 BPM in A minor (Am–F–C–G) with a pad, a bass, a plucked arpeggio, soft drums and a lead, which fits the neon arcade style and loops without a seam. The team first chose MintoDog's [*Sci-fi Puzzle In-Game 3*](https://opengameart.org/node/181258) (CC0, review of #19); the original replaces it so the app ships no third-party music.

Music and effects mute separately in Settings (FR-09). When a file is added, its line goes in `THIRD_PARTY_NOTICES.md`.
