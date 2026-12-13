"""Renders every sound of the app that the team made, and its music.

The team's own sounds (spec 10 of the Onix interface): synthesized from
scratch in the D major pentatonic and in one room, with no samples and no
third-party audio, so they need no license or credit. The recipes are the ones
of the approved prototype, which plays them live; Flutter cannot, so each one
is a file. Three sounds are Kenney's (CC0, `../*.wav`): here they only take
the level of the table.

Reproducible, with NumPy and SciPy:
    python docs/ui/audio/synth/generate.py app/assets/audio
writes the effects (mono, 44 100 Hz, 16 bits) and `music_loop.wav` (stereo,
64 s, loops without a seam).

The level of a voice is its gain times the two buses of the prototype
(0.8 for the effects and 0.9 for the output); the files are played at volume 1.
The prototype ends in a soft compressor from -14 dBFS up. Only `drop` goes over
that, by 2 dB, so the files do without it.
"""
import os
import sys
import wave

import numpy as np
from scipy.signal import lfilter, oaconvolve

SR = 44100
OUTPUT = .8 * .9
PENTATONIC = [0, 2, 4, 7, 9, 12, 14, 16, 19, 21, 24, 26, 28, 31, 33, 36]
BELL = [(1, 1), (2.76, .25)]
MERGE_STAGGER = .025
TRAY_STAGGER = .09


def pitch(semitones):
    """The frequency [semitones] above D4."""
    return 293.66 * 2 ** (semitones / 12)


def degree(i):
    """The semitones of the [i]-th step of the pentatonic."""
    return PENTATONIC[min(max(i, 0), len(PENTATONIC) - 1)]


def room():
    """The impulse of the room: 1.8 s of noise that decays, at the level a
    Web Audio convolver gives it."""
    n = int(SR * 1.8)
    noise = np.random.default_rng(1).uniform(-1, 1, (2, n))
    impulse = noise * (1 - np.arange(n) / n) ** 3.2
    return impulse * .00125 / np.sqrt(np.mean(impulse ** 2))


ROOM = room()


# The filters of the Web Audio API (the Audio EQ Cookbook of R.
# Bristow-Johnson, https://www.w3.org/TR/audio-eq-cookbook/).
def coefficients(kind, f, q):
    w = 2 * np.pi * f / SR
    if kind != 'bandpass':
        q = 10 ** (q / 20)  # in decibels for these two
    alpha, c = np.sin(w) / (2 * q), np.cos(w)
    b = {
        'lowpass': [(1 - c) / 2, 1 - c, (1 - c) / 2],
        'highpass': [(1 + c) / 2, -(1 + c), (1 + c) / 2],
        'bandpass': [alpha, 0, -alpha],
    }[kind]
    a = [1 + alpha, -2 * c, 1 - alpha]
    return np.array(b) / a[0], np.array(a) / a[0]


def filtered(x, kind, f, q=1.0):
    return lfilter(*coefficients(kind, f, q), x)


def swept(x, kind, start, end, q):
    """Like [filtered], while its frequency goes from [start] to [end]."""
    y = np.zeros(len(x) + 2)
    x = np.concatenate([[0, 0], x])
    for i in range(2, len(x)):
        f = start * (end / start) ** ((i - 2) / (len(x) - 2))
        b, a = coefficients(kind, f, q)
        y[i] = (
            b[0] * x[i] + b[1] * x[i - 1] + b[2] * x[i - 2]
            - a[1] * y[i - 1] - a[2] * y[i - 2]
        )
    return y[2:]


class Sound:
    """The voices and noises of one sound, dry and sent to the room."""

    def __init__(self, seconds=6, loops=False):
        self.dry = np.zeros(int(SR * seconds))
        self.sent = np.zeros(int(SR * seconds))
        self.loops = loops
        self.noise_seed = np.random.default_rng(7)

    def _add(self, x, at, send):
        where = np.arange(len(x)) + int(at * SR)
        if self.loops:
            where %= len(self.dry)
        np.add.at(self.dry, where, x)
        np.add.at(self.sent, where, x * send)

    def voice(self, f, kind='sine', a=.004, d=.18, g=.2, t=0, glide=None,
              lp=None, send=.25, parts=((1, 1),)):
        s = np.arange(int((a + d + .05) * SR)) / SR
        fall = np.clip((s - a) / d, 0, 1)
        envelope = np.where(s < a, g * s / a, g * (.0001 / g) ** fall)
        # The phase is the integral of the frequency, which may glide.
        sweep = min(d, .09)
        rate = np.ones_like(s) if glide is None else (
            (glide / f) ** np.clip(s / sweep, 0, 1))
        turns = np.concatenate([[0], np.cumsum(rate)[:-1]]) / SR
        x = np.zeros_like(s)
        for ratio, amount in parts:
            wave_ = np.sin(2 * np.pi * f * ratio * turns)
            if kind == 'triangle':
                wave_ = 2 / np.pi * np.arcsin(wave_)
            x += amount * wave_
        x *= envelope
        self._add(filtered(x, 'lowpass', lp) if lp else x, t, send)

    def noise(self, d=.03, f=2000, to=None, q=1, g=.08, kind='bandpass'):
        n = int(np.ceil(SR * (d + .02)))
        x = self.noise_seed.uniform(-1, 1, n)
        x = swept(x, kind, f, to, q) if to else filtered(x, kind, f, q)
        fall = np.clip(np.arange(n) / SR / d, 0, 1)
        self._add(x * g * (.0001 / g) ** fall, 0, 0)

    def stereo(self):
        """What the two speakers give, at the level of the output."""
        sides = []
        for side in ROOM:
            if self.loops:
                tail = np.fft.irfft(
                    np.fft.rfft(self.sent)
                    * np.fft.rfft(side, len(self.sent)), len(self.sent))
            else:
                tail = oaconvolve(self.sent, side)[:len(self.dry)]
            sides.append((self.dry + .2 * tail) * OUTPUT)
        return np.array(sides)

    def mono(self):
        """One channel, cut where it can no longer be heard."""
        x = self.stereo().mean(axis=0)
        end = np.flatnonzero(np.abs(x) > 10 ** (-80 / 20))[-1] + 1
        fade = min(end, int(.01 * SR))
        x = x[:end]
        x[-fade:] *= np.linspace(1, 0, fade)
        return x


# ── The recipes of table 10.3 ────────────────────────────────────────────
def lift(s):
    s.voice(pitch(19), a=.002, d=.05, g=.07, send=.1)
    s.noise(d=.008, f=2500, g=.05)


def drop(s):
    s.voice(pitch(-7), 'triangle', glide=pitch(-12), d=.16, g=.34, lp=1400,
            send=.15)
    s.noise(d=.025, f=900, kind='lowpass', g=.14)


def back(s):
    s.voice(pitch(-5), 'triangle', glide=pitch(-7), d=.08, g=.12, lp=900,
            send=.1)
    s.voice(pitch(-10), 'triangle', t=.07, d=.09, g=.1, lp=900, send=.1)


def refill(s):
    for i, st in enumerate([9, 12, 14]):
        s.voice(pitch(st), t=i * TRAY_STAGGER, d=.14, g=.07, send=.3)


def land(step):
    def play(s):
        f = pitch(degree(step) + 7)
        s.voice(f, d=.2, g=.15, send=.2)
        s.voice(f * 4, d=.04, g=.05, send=0)
    return play


def pop(step, up):
    return lambda s: s.voice(pitch(degree(step) + 12 + up), d=.12, g=.06,
                             send=.35, parts=[(1, 1), (2.76, .35)])


def bloom(s):
    s.voice(pitch(-12), a=.02, d=.7, g=.16, lp=700, send=.4,
            parts=[(1, 1), (1.5, .4), (2, .3)])


def orb(s):
    s.voice(pitch(24), d=.5, g=.06, send=.5, parts=BELL)
    s.voice(pitch(28), t=.06, d=.45, g=.045, send=.5, parts=BELL)


def chord(notes):
    def play(s):
        for i, st in enumerate([12, 16, 19, 21][:notes]):
            s.voice(pitch(st), t=i * .03, d=.9, g=.07, send=.5, parts=BELL)
    return play


def swish(s):
    s.noise(d=.11, f=1200, to=2400, q=.7, g=.05)


def merge(value):
    def play(s):
        f = pitch(degree(value.bit_length() - 2))
        s.voice(f, 'triangle', d=.16, g=.16, lp=2600, send=.25)
        s.voice(f * 2, d=.08, g=.05, send=0)
        if value >= 256:
            s.voice(f * 2, d=.5, g=.04, send=.5, parts=[(2.76, 1)])
            s.voice(f / 2, d=.3, g=.1, send=.1)
    return play


def spawn(s):
    s.voice(1760, d=.02, g=.025, send=0)


def target(s):
    for i, st in enumerate([12, 19, 24, 28]):
        s.voice(pitch(st), t=i * .06, d=1.2, g=.07, send=.6, parts=BELL)


def undo(s):
    s.voice(pitch(9), 'triangle', glide=pitch(2), d=.14, g=.09, lp=1800,
            send=.15)


def snap(s):
    s.voice(pitch(24), d=.05, g=.09, send=.2)
    s.voice(pitch(14), 'triangle', d=.08, g=.1, send=.2)
    s.noise(d=.01, f=5000, kind='highpass', g=.05)


def remove(s):
    s.voice(pitch(-12), 'triangle', glide=pitch(-7), d=.09, g=.12, lp=1200,
            send=.1)


def win(s):
    for i, st in enumerate([12, 16, 19, 24]):
        s.voice(pitch(st), t=i * .11, d=1, g=.08, send=.55, parts=BELL)
    for st in [0, 7]:
        s.voice(pitch(st), a=.25, d=1.6, g=.05, lp=1200, send=.5)


def star(i):
    return lambda s: s.voice(pitch([19, 21, 24][i]), d=.7, g=.09, send=.5,
                             parts=BELL)


def lose(s):
    for i, (st, d) in enumerate([(7, .32), (4, .36), (0, .6)]):
        s.voice(pitch(st), 'triangle', t=i * .26, d=d, g=.08 - i * .01,
                lp=1100, send=.3)


EFFECTS = {
    'lift': lift, 'drop': drop, 'back': back, 'refill': refill,
    'bloom': bloom, 'orb': orb, 'chord_2': chord(3), 'chord_3': chord(4),
    'swish': swish, 'spawn': spawn, 'target': target, 'undo': undo,
    'snap': snap, 'remove': remove, 'win': win, 'lose': lose,
    **{f'land_{i:02}': land(i) for i in range(14)},
    **{f'pop_s{up}_{i:02}': pop(i, up) for up in (0, 2, 4, 6)
       for i in range(10)},
    **{f'merge_{2 ** i:04}': merge(2 ** i) for i in range(1, 15)},
    **{f'star_{i + 1}': star(i) for i in range(3)},
}

# Kenney's, with the level of the table in dBFS.
KEPT = {'click_002': -23, 'toggle_001': -23, 'tick_002': -27}


def music():
    """An ambient pad in D major: four chords of 4 s, four times, with loose
    notes of a felt piano that the seed fixes."""
    s = Sound(64, loops=True)
    luck = np.random.default_rng(2026)
    chords = [
        [-12, 7, 11, 14, 16], [-15, 4, 7, 11, 12], [-19, 0, 4, 9],
        [-17, 2, 4, 9, 12],
    ]
    for i in range(16):
        for st in chords[i % 4]:
            for cents in (-4, 4):
                s.voice(pitch(st) * 2 ** (cents / 1200), a=1.2, d=4.6,
                        g=.025, lp=900, send=.6, t=4 * i)
        if luck.random() < .7:
            s.voice(pitch(PENTATONIC[5 + luck.integers(7)]), 'triangle',
                    a=.01, d=1.4, g=.03, lp=1800, send=.6,
                    t=4 * i + 1 + 2 * luck.random())
    x = s.stereo()
    # So quiet a sound needs dither to fade without steps.
    return x + (luck.random(x.shape) - luck.random(x.shape)) / 32768


def write(path, x, rate=SR):
    x = np.atleast_2d(x)
    with wave.open(path, 'wb') as file:
        file.setnchannels(len(x))
        file.setsampwidth(2)
        file.setframerate(rate)
        file.writeframes(
            np.round(x.T * 32767).clip(-32768, 32767).astype('<i2').tobytes())


def kept(name, level):
    source = os.path.join(os.path.dirname(__file__), '..', f'{name}.wav')
    with wave.open(source, 'rb') as file:
        assert file.getsampwidth() == 2
        x = np.frombuffer(file.readframes(file.getnframes()), '<i2')
        x = x.reshape(-1, file.getnchannels()).mean(axis=1)
        return x / np.abs(x).max() * 10 ** (level / 20), file.getframerate()


if __name__ == '__main__':
    folder = sys.argv[1]
    for name, recipe in EFFECTS.items():
        sound = Sound()
        recipe(sound)
        write(os.path.join(folder, f'{name}.wav'), sound.mono())
    for name, level in KEPT.items():
        write(os.path.join(folder, f'{name}.wav'), *kept(name, level))
    write(os.path.join(folder, 'music_loop.wav'), music())
