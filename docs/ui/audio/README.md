# Sounds and music

The sounds of FR-09 (spec §10 of the Ónix interface). All of them are in the D major pentatonic and in one room, so the steps of a cascade or a wave rise without going out of tune.
[`synth/generate.py`](synth/generate.py) makes them with the recipes of the approved prototype and writes them to `app/assets/audio/`: mono WAV at 44.1 kHz and 16 bits, each one at the level of its recipe, so the app plays every file at volume 1. It needs NumPy and SciPy, and always writes the same files:

```bash
python docs/ui/audio/synth/generate.py app/assets/audio
```

They are the team's own work, except three from [*Interface Sounds* by Kenney](https://kenney.nl/assets/interface-sounds), CC0 1.0 (public domain; [`LICENSE-kenney-interface-sounds.txt`](LICENSE-kenney-interface-sounds.txt)). Their originals are in this folder; the app has them at the level of the rest.
Listen to all of them in a browser: open [`listen.html`](listen.html).

In the app, `GameSounds` chooses the sound of each `GameMoment`, when the player sees it, and `AudioManager` plays it.

## Effects

| Moment | File | Notes |
|---|---|---|
| Tap a button or a card | `click_002.wav` | Kenney, unchanged but for its level. |
| Switch a setting | `toggle_001.wav` | Kenney, unchanged but for its level. |
| Lift a piece or a stack | `lift.wav` |  |
| Place a piece or a stack (Lines, Sort) | `drop.wav` |  |
| Place a piece (Fit) | `snap.wav` |  |
| Take a placed piece (Fit) | `remove.wav` |  |
| Turn a piece (Fit) | `tick_002.wav` | Kenney, unchanged but for its level. |
| Let go where it does not fit | `back.wav` | It does not punish. |
| The tray fills again | `refill.wav` |  |
| Each tile lands on a stack (Sort) | `land_00.wav` | `land_00` to `land_13`, one note higher for each tile of the stack from the fourth on. |
| Each tile of a block leaves (Sort); each ring of a cleared line (Lines); each column of the finished figure (Fit) | `pop_s0_00.wav` | `pop_s0_00` to `_09`, one note higher each; in Lines a streak raises it 2 semitones each time (`s2`, `s4`, `s6`). |
| The whole block has left (Sort) | `bloom.wav` |  |
| The orb reaches the HUD | `orb.wav` |  |
| Combo or streak (Lines) | `chord_2.wav` | `chord_3` with 3 lines or more. |
| Slide (Merge) | `swish.wav` |  |
| Each merge (Merge) | `merge_0002.wav` | `merge_0002` to `merge_16384`, one note higher for each doubling; a bell and a low note from 256. |
| A new tile (Merge) | `spawn.wav` |  |
| Reach the target tile (Merge) | `target.wav` |  |
| Undo or redo | `undo.wav` |  |
| Win a level | `win.wav` |  |
| Each star of the result | `star_1.wav` | `star_1` to `star_3`. |
| The game is over | `lose.wav` |  |

## Music

`music_loop.wav` (stereo, 64 s) is an ambient pad of four chords of 4 s (D maj9, B m9, G maj7, A 6sus), four times, with loose notes of a felt piano that a seed fixes. It loops without a seam and is quiet on purpose.

Music and effects mute separately in Settings (FR-09). They respect the silent switch of the iPhone and play along with the music of another app.
