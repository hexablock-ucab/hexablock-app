"""Generates the original music loop and the win and lose jingles of the app.

The team's own sounds (task 0019): synthesized from scratch with NumPy, no
samples and no third-party audio, so they need no license or credit.
Reproducible: `python3 docs/ui/audio/synth/generate.py app/assets/audio`
writes `music_loop.wav` (19.2 s, 100 BPM, A minor, loops without a seam),
`jingle_win.wav` and `jingle_lose.wav`, mono 22 050 Hz.
"""
import numpy as np, wave, sys
SR = 22050

def midi(n): return 440.0 * 2 ** ((n - 69) / 12)

def env(n, a, d, s, r, length):
    """ADSR in seconds over a note of `length` seconds (release after)."""
    t = np.arange(n) / SR
    e = np.zeros(n)
    a = max(a, 1e-4)
    e = np.where(t < a, t / a, e)
    dm = (t >= a) & (t < a + d)
    e = np.where(dm, 1 - (1 - s) * (t - a) / max(d, 1e-4), e)
    sm = (t >= a + d) & (t < length)
    e = np.where(sm, s, e)
    rm = t >= length
    e = np.where(rm, s * np.exp(-(t - length) / max(r, 1e-4) * 5), e)
    return e

def osc(kind, f, n, detune=0.0, phase=0.0):
    t = np.arange(n) / SR
    ph = (f * (1 + detune) * t + phase) % 1.0
    if kind == 'sine': return np.sin(2 * np.pi * ph)
    if kind == 'tri': return 2 * np.abs(2 * ph - 1) - 1
    if kind == 'saw': return 2 * ph - 1
    if kind == 'square': return np.where(ph < 0.5, 1.0, -1.0)
    if kind == 'pulse': return np.where(ph < 0.25, 1.0, -1.0)

def lowpass(x, cutoff):
    # one-pole, run twice for 12 dB/oct
    a = np.exp(-2 * np.pi * cutoff / SR)
    for _ in range(2):
        y = np.empty_like(x); acc = 0.0
        for i, v in enumerate(x):
            acc = (1 - a) * v + a * acc; y[i] = acc
        x = y
    return x

def note(kind, n_midi, dur, amp, a=0.005, d=0.1, s=0.6, r=0.25, cutoff=None, detune=0.0, tail=0.6):
    n = int((dur + tail) * SR)
    f = midi(n_midi)
    x = osc(kind, f, n)
    if detune:
        x = (x + osc(kind, f, n, detune) + osc(kind, f, n, -detune)) / 3
    if cutoff: x = lowpass(x, cutoff)
    return amp * x * env(n, a, d, s, r, dur)

def add(buf, x, start, wrap=False):
    i = int(start * SR)
    for k in range(len(x)):
        j = i + k
        if j >= len(buf):
            if not wrap: break
            j %= len(buf)
        buf[j] += x[k]

def add_fast(buf, x, start, wrap=False):
    i = int(start * SR); end = i + len(x)
    if end <= len(buf):
        buf[i:end] += x
    else:
        cut = len(buf) - i
        buf[i:] += x[:cut]
        if wrap:
            rest = x[cut:]
            while len(rest):
                m = min(len(rest), len(buf)); buf[:m] += rest[:m]; rest = rest[m:]

def noise_hit(dur, amp, cutoff_hi=True):
    n = int(dur * SR)
    x = np.random.default_rng(7).uniform(-1, 1, n)
    x = x - lowpass(x, 6000) if cutoff_hi else lowpass(x, 1200)
    return amp * x * np.exp(-np.arange(n) / SR / (dur / 5))

def kick(amp):
    n = int(0.25 * SR); t = np.arange(n) / SR
    f = 110 * np.exp(-t * 18) + 45
    ph = np.cumsum(f) / SR
    return amp * np.sin(2 * np.pi * ph) * np.exp(-t * 14)

def reverb(x, wet=0.25, circular=False):
    out = x.copy()
    for delay, g in [(0.031, .5), (0.047, .42), (0.071, .35), (0.113, .28), (0.163, .2), (0.241, .14)]:
        d = int(delay * SR)
        if circular:
            y = np.roll(x, d) * g
        else:
            y = np.zeros_like(x); y[d:] = x[:-d] * g
        out += wet * y
    return out

def save(path, x, peak=0.89):
    x = x / np.max(np.abs(x)) * peak
    pcm = (x * 32767).astype('<i2')
    with wave.open(path, 'wb') as w:
        w.setnchannels(1); w.setsampwidth(2); w.setframerate(SR); w.writeframes(pcm.tobytes())

def jingle_win():
    buf = np.zeros(int(1.6 * SR))
    seq = [72, 76, 79, 84]  # C5 E5 G5 C6
    for i, m in enumerate(seq):
        add_fast(buf, note('square', m, 0.09 if i < 3 else 0.45, 0.25, d=0.05, s=0.5, r=0.3, cutoff=3500), i * 0.09)
        add_fast(buf, note('tri', m - 12, 0.09 if i < 3 else 0.45, 0.25, r=0.3), i * 0.09)
    for m in [79, 84, 88]:   # final chord sparkle
        add_fast(buf, note('sine', m + 12, 0.3, 0.08, a=0.01, r=0.5), 0.3)
    return reverb(buf, 0.3)

def jingle_lose():
    buf = np.zeros(int(1.6 * SR))
    seq = [(67, 0.16), (63, 0.16), (60, 0.55)]  # G4 Eb4 C4, soft
    t = 0
    for m, d in seq:
        add_fast(buf, note('tri', m, d, 0.35, a=0.01, d=0.1, s=0.6, r=0.35), t)
        add_fast(buf, note('square', m, d, 0.08, a=0.01, s=0.5, r=0.3, cutoff=1500), t)
        t += d
    return reverb(buf, 0.3)

def music():
    bpm = 100; beat = 60 / bpm; bars = 8; L = bars * 4 * beat
    buf = np.zeros(int(L * SR))
    # Am F C G, two bars each
    chords = [[57, 60, 64], [53, 57, 60], [48, 52, 55], [55, 59, 62]]
    roots = [45, 41, 48, 43]
    for b in range(bars):
        ch = chords[(b // 2) % 4]; root = roots[(b // 2) % 4]
        bar0 = b * 4 * beat
        if b % 2 == 0:  # pad over two bars
            for m in ch:
                add_fast(buf, note('saw', m, 8 * beat - 0.2, 0.05, a=0.6, d=0.5, s=0.8, r=0.8, cutoff=900, detune=0.004, tail=1.2), bar0, wrap=True)
        for k in range(8):  # bass eighths, root and octave
            m = root if k % 4 != 3 else root + 12
            add_fast(buf, note('tri', m - 12 + 12, beat / 2 * 0.8, 0.22, d=0.08, s=0.5, r=0.08, tail=0.15), bar0 + k * beat / 2, wrap=True)
        arp = ch + [ch[0] + 12]
        for k in range(8):  # pluck arpeggio sixteenth-ish (eighths)
            m = arp[[0, 1, 2, 3, 2, 1, 2, 3][k]] + 12
            add_fast(buf, note('pulse', m, 0.06, 0.07, d=0.06, s=0.2, r=0.12, cutoff=2600, tail=0.3), bar0 + k * beat / 2, wrap=True)
        for k in range(4):  # drums
            if k in (0, 2): add_fast(buf, kick(0.35), bar0 + k * beat, wrap=True)
            add_fast(buf, noise_hit(0.05, 0.05), bar0 + k * beat + beat / 2, wrap=True)
    melody = [(76, 0, 1.5), (74, 1.5, .5), (72, 2, 2), (72, 4, 1), (69, 5, 1), (72, 6, 2),
              (71, 8, 1.5), (72, 9.5, .5), (74, 10, 2), (76, 12, 3), (74, 15, 1),
              (76, 16, 1.5), (79, 17.5, .5), (77, 18, 2), (76, 20, 1), (72, 21, 1), (74, 22, 2),
              (71, 24, 2), (72, 26, 1), (74, 27, 1), (71, 28, 4)]
    for m, st, d in melody:
        add_fast(buf, note('square', m, d * beat * 0.9, 0.06, a=0.02, d=0.2, s=0.5, r=0.3, cutoff=2000, detune=0.002, tail=0.6), st * beat, wrap=True)
    return reverb(buf, 0.22, circular=True), L

np.random.seed(1)
save(sys.argv[1] + '/jingle_win.wav', jingle_win())
save(sys.argv[1] + '/jingle_lose.wav', jingle_lose(), peak=0.7)
m, L = music()
save(sys.argv[1] + '/music_loop.wav', m, peak=0.6)
print('music seconds', L)
