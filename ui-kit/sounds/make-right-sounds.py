#!/usr/bin/env python3
"""Makes the five Right sounds, felt/right-1.wav to right-5.wav. Vince picked them on December 24, 2026 ("Rise").

Run:  python3 ui-kit/sounds/make-right-sounds.py            compares with the files, changes nothing
      python3 ui-kit/sounds/make-right-sounds.py --write    also writes the files again
Needs Python 3 and numpy. No samples: everything is worked out from the numbers here.
"""
import pathlib, sys, wave
import numpy as np

# ---------------------------------------------------------------- every number to tune
SETTINGS = dict(
    rate=44100,
    # Fixed dice, so the same files come out each time. This is where they stood when the picked sounds were made:
    # seed 20261224, after another version that was not chosen.
    dice=dict(state=230257687787533349147622133402108046902, inc=88343011202741925464506097112672816711),
    length=(.52, .64, .78, .90, 2.50),                # seconds, steps 1 to 5
    before=-20.410510070418255,                       # loudness of the first Right sound (December 21), in LUFS
    louder=(-.5, .9, 2.2, 3.5, 5.8),                  # each step against that one, in LU
    ceiling=.88,                                      # the soft limiter never passes this
    mallet=(.7, 1.9, 2.4, 2.9, 3.4),                  # harder mallet, stronger overtones
    room_seconds=(.22, .28, .34, .42, 1.5),
    room_level=(.08, .10, .12, .15, .24),
    fade_in=.0008, fade_out=(.10, .12, .14, .18, .60),
    # how loud each layer is on its own, in LU against the others (steps 1 to 5, None: not there)
    mix=dict(felt=(0, 0, 0, 0, 0), ticks=(-19, -13, -11, -9, -8), low=(None, -10, -8, -7, -5),
             pad=(None, None, -11, -8, -5), glow=(None, None, None, -9, -5),
             thump=(None, None, None, -9, -8), sub=(None, None, None, None, -6),
             air=(None, None, None, None, -14)),
)
FELT = pathlib.Path(__file__).resolve().parent / "felt"
SR = SETTINGS["rate"]
NOTES = dict(C=0, D=2, E=4, F=5, G=7, A=9, B=11)
rng = np.random.Generator(np.random.PCG64())
rng.bit_generator.state = dict(bit_generator="PCG64", state=SETTINGS["dice"], has_uint32=0, uinteger=0)


def midi(name):
    return NOTES[name[0]] + ("#" in name) + 12 * (int(name[-1]) + 1)


def hz(name):
    return 440 * 2 ** ((midi(name) - 69) / 12)


def filtered(x, response):
    """Causal filter given as a function of frequency, room at the end so nothing wraps round."""
    n = len(x) * 2
    return np.fft.irfft(np.fft.rfft(x, n, axis=0) * response(np.fft.rfftfreq(n, 1 / SR))[:, None], n, axis=0)[:len(x)]


def noise(n, low, high, same=.5):
    """Stereo noise between two pitches. `same` is how much both ears share."""
    raw = rng.standard_normal((n, 3))
    x = same ** .5 * raw[:, :1] + (1 - same) ** .5 * raw[:, 1:]
    f = np.fft.rfftfreq(n, 1 / SR)
    band = 1 / (1 + (low / np.maximum(f, 1)) ** 4) / (1 + (f / high) ** 4)
    return np.fft.irfft(np.fft.rfft(x, axis=0) * band[:, None], n, axis=0)


class Layer:
    """One instrument's own track, so its loudness can be set and measured apart from the rest."""

    def __init__(self, seconds):
        self.y = np.zeros((round(seconds * SR), 2))

    def add(self, at, sound):
        i = round(at * SR)
        n = min(len(sound), len(self.y) - i)
        self.y[i:i + n] += sound[:n]

    # ---- pitched
    def saw(self, at, name, dur, amp=1, voices=5, cents=8, width=.7, attack=.003, release=.05,
            cut=(6000, 1200, .09), die=1.2):
        """Several slightly detuned bright waves through a moving filter. cut: open Hz, rest Hz, how fast it closes."""
        f = hz(name)
        n = round((dur + release) * SR)
        t = np.arange(n) / SR
        env = np.minimum(1, t / attack) * np.exp(-t / die)
        env *= .5 + .5 * np.cos(np.pi * np.clip((t - dur) / release, 0, 1))
        fc = cut[1] + (cut[0] - cut[1]) * np.exp(-t / cut[2])
        gains = []
        for k in range(1, min(64, int(13000 / f)) + 1):
            g = 1 / k / (1 + (f * k / fc) ** 4)
            gains.append(g)
        out = np.zeros((n, 2))
        for v in range(voices):
            side = 0 if voices == 1 else 2 * v / (voices - 1) - 1
            c = np.full(n, side * cents + rng.normal() * cents * .15)   # an array on purpose: one number rounds differently
            z = np.exp(1j * (np.cumsum(2 * np.pi * f * 2 ** (c / 1200) / SR) + rng.uniform(0, 6.28)))
            zk, mono = np.ones(n, complex), np.zeros(n)
            for g in gains:
                zk = zk * z
                mono += g * zk.imag
            place = (side * (-1 if v % 2 else 1) * width + 1) * np.pi / 4      # neighbours in pitch sit far apart
            out += mono[:, None] * [np.cos(place), np.sin(place)]
        self.add(at, out * env[:, None] * amp / voices ** .5)

    def felt(self, at, name, dur, amp=1, pan=0., spread=2.5, partials=((1, 1, 1), (2, .16, .6), (3.93, .20, .14)), hard=1.):
        """The family's Felt note (sound-recipes.js), as two slightly detuned mallets."""
        f = hz(name)
        T0 = dur * .75
        for ear, c in ((-1, -spread), (1, spread)):
            for mult, a, decay in partials:
                a = a if mult == 1 else a * hard
                T = T0 * decay
                n = round(T * 1.6 * SR)
                t = np.arange(n) / SR
                w = f * mult * 2 ** (c / 1200)
                if w > 16000:
                    continue
                env = np.minimum(1, t / .004) * np.exp(-t * 4.2 / T) * np.minimum(1, (n - np.arange(n)) / 600)
                place = (np.clip(pan + ear * .45, -1, 1) + 1) * np.pi / 4
                self.add(at, (np.sin(2 * np.pi * w * t) * env * a * amp)[:, None] * [np.cos(place), np.sin(place)])

    def ticks(self, at, names, amp=1, gap=.021):
        """The family's confetti pop, but tuned to the chord."""
        for i, name in enumerate(names):
            t = np.arange(round(.05 * SR)) / SR
            place = (rng.uniform(-.8, .8) + 1) * np.pi / 4
            s = np.sin(2 * np.pi * hz(name) * t) * np.exp(-t / .006) * np.minimum(1, t / .0006)
            self.add(at + i * gap + rng.uniform(0, .006), amp * (1 - .06 * i) * s[:, None] * [np.cos(place), np.sin(place)])

    # ---- hits. Drums are tuned: they fall onto a note of the chord.
    def drum(self, at, name, amp=1, fall=4., speed=.016, ring=.10, click=.5, drive=2., click_band=(1800, 7000)):
        f = hz(name)
        n = round(ring * 6 * SR)
        t = np.arange(n) / SR
        phase = np.cumsum(2 * np.pi * f * (1 + fall * np.exp(-t / speed)) / SR)
        body = np.tanh(drive * np.sin(phase) * np.exp(-t / ring)) / np.tanh(drive)
        body *= np.minimum(1, t / .0015) * np.minimum(1, (n - np.arange(n)) / 800)
        out = np.repeat(body[:, None], 2, 1) * .8
        m = round(.03 * SR)
        out[:m] += click * noise(m, *click_band, same=.8) * np.exp(-t[:m] / .005)[:, None] * np.minimum(1, t[:m] / .0008)[:, None]
        self.add(at, out * amp)

    def sub(self, at, name, dur, amp=1, fall=.6):
        """Deep hit. The 2nd to 4th overtones let small speakers hint at it."""
        f = hz(name)
        n = round(dur * SR)
        t = np.arange(n) / SR
        p = np.cumsum(2 * np.pi * f * (1 + fall * np.exp(-t / .03)) / SR)
        s = np.sin(p) + .45 * np.sin(2 * p) + .22 * np.sin(3 * p) + .12 * np.sin(4 * p)
        s *= np.minimum(1, t / .004) * np.exp(-t / dur * 3.2) * np.minimum(1, (n - np.arange(n)) / 1500)
        self.add(at, np.repeat(s[:, None], 2, 1) * amp)

    def burst(self, at, low, high, ring, amp=1, same=.4, swell=0.):
        """Noise like breath. swell > 0 grows for that long and then stops."""
        n = round((swell or ring * 6) * SR)
        t = np.arange(n) / SR
        if swell:
            env = (t / swell) ** 2.2 * np.minimum(1, (n - np.arange(n)) / 500)
        else:
            env = np.exp(-t / ring)
            env = env * np.minimum(1, t / .0008) * np.minimum(1, (n - np.arange(n)) / 800)
        self.add(at, noise(n, low, high, same) * env[:, None] * amp)


# ---------------------------------------------------------------- the music
def rise(step, L):
    """The bass walks up the scale, D E F# G, then A, then home to D. The tune climbs in rolled notes."""
    s = .085
    hard = SETTINGS["mallet"][step - 1]
    tune = {1: ("F#5", "D6"), 2: ("G5", "B5", "E6"), 3: ("A5", "D6", "F#6"), 4: ("B5", "D6", "E6", "G6")}
    chord = {1: ("D4", "D5"), 2: ("E4", "G4", "B4"), 3: ("F#4", "A4", "D5"), 4: ("G4", "B4", "D5", "A5")}
    low = {2: ("E3",), 3: ("F#3",), 4: ("G2", "G3")}
    if step < 5:
        for i, n in enumerate(tune[step]):
            last = i == len(tune[step]) - 1
            L["felt"].felt(i * s, n, .42 if last else .2, 1. if i == 0 else .8, pan=(-.3, .3, -.15, .2)[i], hard=hard)
        for i, n in enumerate(chord[step]):           # a soft strum under the first note
            L["felt"].felt(.006 * i, n, .45, .55, pan=-.5 + i * .35, hard=hard)
        L["ticks"].ticks(.03, ("D7", "A6", "F#7", "A7", "D7", "D8")[:3 + step] if step in (1, 3)
                         else ("E7", "B6", "G7", "B7", "E7", "D8")[:3 + step])
        if "low" in L:
            for n in low[step]:
                L["low"].felt(0, n, .8, partials=((1, 1, 1), (2, .45, .7), (3, .18, .5), (3.93, .2, .1)), spread=1.5)
        if "pad" in L:
            for n in chord[step]:
                L["pad"].saw(0, n, .55, voices=5, cents=10, width=1, attack=.03, release=.2, cut=(2400 + 900 * (step - 2), 1500, .3), die=1)
        if "glow" in L:
            for i, n in enumerate(("D6", "G6", "B6", "D7")):
                L["glow"].felt(.02 + i * s, n, .3, .8 - .1 * i, pan=(-1) ** i * .8, hard=hard)
            L["thump"].drum(0, "G2", fall=1.5, speed=.02, ring=.13, click=.15, drive=1.1, click_band=(400, 2000))
        return
    # 5: A chord that leans forward, a roll up through it, then home
    home = .68
    for i, n in enumerate(("E4", "A4", "C#5", "E5")):
        L["felt"].felt(.006 * i, n, .55, .9, pan=-.5 + i * .3, hard=hard)
    for i, n in enumerate(("A5", "C#6", "E6", "A5", "C#6", "E6", "G6")):
        L["felt"].felt(i * s, n, .2, 1.3 if i == 0 else .6 + .05 * i, pan=(-1) ** i * .4, hard=hard)
    for i, n in enumerate(("D4", "A4", "D5", "F#5", "A5")):
        L["felt"].felt(home + .008 * i, n, 1.9, .7, pan=-.7 + i * .35, hard=hard)
    for at, n, d, a in ((home, "F#6", .34, 1.25), (home + 3 * s, "E6", .22, .8), (home + 5 * s, "A5", .3, .7), (home + 6 * s, "D6", 1.7, 1.1)):
        L["felt"].felt(at, n, d, a, hard=hard)
    L["ticks"].ticks(.03, ("E7", "A6", "C#7", "A7", "E7"))
    L["ticks"].ticks(home + .03, ("D7", "A7", "F#7", "D8", "A7", "D7", "F#7", "D8"), 1.3, .034)
    walk = ((1, 1, 1), (2, .45, .7), (3, .18, .5), (3.93, .2, .1))
    for at, n, d, a in ((0, "A2", .75, 1.1), (0, "A3", .75, 1.), (home, "D3", 2, 1.), (home, "D2", 2, .8)):
        L["low"].felt(at, n, d, a, partials=walk, spread=1.5)
    for n in ("E4", "A4", "C#5", "G5"):
        L["pad"].saw(0, n, home - .04, .55, cents=10, width=1, attack=.03, release=.05, cut=(2400, 2400, .3), die=2)
    for n in ("D4", "F#4", "A4", "D5", "F#5", "A5"):
        L["pad"].saw(home, n, 1.15, 1, voices=7, cents=11, width=.75, attack=.012, release=.6, cut=(5200, 1300, .35), die=1.1)
    for i, n in enumerate(("D6", "A6", "D7", "F#7", "A6", "D7", "A7", "D7")):
        L["glow"].felt(home + i * s, n, .4, 1 - .07 * i, pan=(-1) ** i * .9, hard=hard)
    L["thump"].drum(0, "A2", 1., fall=1.5, speed=.02, ring=.12, click=.15, drive=1.1, click_band=(400, 2000))
    L["thump"].drum(home, "D2", 1.2, fall=2, speed=.03, ring=.24, click=.3, drive=1.3, click_band=(400, 2500))
    L["sub"].sub(home, "D2", 1.6)
    L["sub"].sub(home, "D1", 1.6, .5)
    L["air"].burst(.18, 2000, 9000, 0, .5, swell=home - .18, same=.1)
    L["air"].burst(home, 3500, 12000, .3, .8, same=.1)


# ---------------------------------------------------------------- how loud it sounds
def k_weight(x):
    """Filter from the broadcast loudness rule BS.1770: less bass, a little more treble, like ears."""
    def response(f):
        out = 1
        for f0, q, gain in ((1681.97, .7072, 4.0), (38.135, .5003, None)):
            w = np.tan(np.pi * f0 / SR)
            z = np.exp(-2j * np.pi * f / SR)
            a0 = 1 + w / q + w * w
            if gain is None:
                b = (1, -2, 1)
            else:
                vh = 10 ** (gain / 20)
                vb = vh ** .4996667741545416
                b = ((vh + vb * w / q + w * w) / a0, 2 * (w * w - vh) / a0, (vh - vb * w / q + w * w) / a0)
            out = out * (b[0] + b[1] * z + b[2] * z * z) / (1 + 2 * (w * w - 1) / a0 * z + (1 - w / q + w * w) / a0 * z * z)
        return out
    return filtered(x, response)


def running(x, seconds):
    """Energy of both ears together in a sliding window."""
    w = round(seconds * SR)
    e = np.concatenate([[0.], np.cumsum(np.concatenate([(x ** 2).sum(1), np.zeros(w)]))])
    return (e[w:] - e[:-w]) / w


def loudness(x):
    """Loudest 0.4 seconds, in LUFS."""
    return -.691 + 10 * np.log10(running(k_weight(x), .4).max() + 1e-12)


# ---------------------------------------------------------------- putting it together
def room(x, seconds, level):
    n = round(seconds * SR)
    t = np.arange(n) / SR
    tail = sum(noise(n, lo, hi, same=0) * np.exp(-6.9 * t / (seconds * d))[:, None]
               for lo, hi, d in ((180, 900, .9), (900, 3500, .75), (3500, 9000, .4)))
    tail *= np.minimum(1, t / .004)[:, None]
    tail /= np.sqrt((tail ** 2).sum(0))
    delay = round(.009 * SR)
    size = 2 ** int(np.ceil(np.log2(len(x) + n)))
    wet = np.fft.irfft(np.fft.rfft(x, size, axis=0) * np.fft.rfft(tail, size, axis=0), size, axis=0)[:len(x)]
    y = x.copy()
    y[delay:] += level * 2.2 * wet[:len(x) - delay]
    return y


def make(step, target):
    i = step - 1
    levels = {k: v[i] for k, v in SETTINGS["mix"].items() if v[i] is not None}
    L = {k: Layer(SETTINGS["length"][i]) for k in levels}
    rise(step, L)
    stems = {k: l.y * 10 ** ((levels[k] - loudness(l.y)) / 20) for k, l in L.items()}
    x = room(sum(stems.values()), SETTINGS["room_seconds"][i], SETTINGS["room_level"][i])
    x = filtered(x, lambda f: (1j * f / 28) / (1 + 1j * f / 28))      # nothing below hearing
    n, a, b = len(x), round(SETTINGS["fade_in"] * SR), round(SETTINGS["fade_out"][i] * SR)
    x[:a] *= np.linspace(0, 1, a)[:, None]
    x[n - b:] *= (.5 + .5 * np.cos(np.linspace(0, np.pi, b)))[:, None]
    top = SETTINGS["ceiling"]
    lo, hi = -80., 60.                                # find the gain that gives the wanted loudness after the limiter
    for _ in range(26):
        g = (lo + hi) / 2
        y = top * np.tanh(x * 10 ** (g / 20) / top)
        lo, hi = (g, hi) if loudness(y) < target else (lo, g)
    return np.round(y * 32767).astype("<i2").tobytes()


def main():
    same = True
    for step, louder in enumerate(SETTINGS["louder"], 1):
        path = FELT / f"right-{step}.wav"
        samples = make(step, SETTINGS["before"] + louder)
        old = path.read_bytes()[44:] if path.exists() else None     # 44 bytes of header
        print(path.name, "same bytes" if old == samples else "DIFFERENT")
        same = same and old == samples
        if "--write" in sys.argv:
            with wave.open(str(path), "wb") as w:
                w.setparams((2, 2, SR, 0, "NONE", ""))
                w.writeframes(samples)
    return not same


if __name__ == "__main__":
    sys.exit(main())
