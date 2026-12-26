#!/usr/bin/env python3
"""Makes Pause, Play again and Set finished in six different styles for Vince to choose from (task 46): styles/.

Every style has its own instrument: a bowl, a felt piano, a marimba, a kalimba, a held chord, glass.
Pause is a question and Play again its answer, so the two also fit together as one phrase.

Run:  python3 ui-kit/sounds/make-style-sounds.py            makes all in memory, compares with the files, measures the files
      python3 ui-kit/sounds/make-style-sounds.py --write    writes the files first
Needs Python 3 and numpy. No samples, and nothing is ever played. Filters, room, piano strings and meters come from
make-new-sounds.py.
"""
import importlib.util, itertools, pathlib, sys, wave
import numpy as np

HERE = pathlib.Path(__file__).resolve().parent
sys.dont_write_bytecode = True                       # no __pycache__ in the repo
spec = importlib.util.spec_from_file_location("new_sounds", HERE / "make-new-sounds.py")
NEW = importlib.util.module_from_spec(spec)
spec.loader.exec_module(NEW)
SR, hz, ears, rise_in, damper = NEW.SR, NEW.hz, NEW.ears, NEW.rise_in, NEW.damper

# ---------------------------------------------------------------- every number to tune
SETTINGS = dict(
    seed=46,
    # Seconds, wanted loudness. rest: what still rings is laid to rest, from this second and this gently, so that the tone
    # itself reaches silence before the file ends
    sounds={
        "pause": dict(length=1.15, lufs=-21.),
        "play-again": dict(length=.95, lufs=-21.),
        "set-finished": dict(length=2.19, lufs=-20.5, rest=(1.62, .11)),
    },
    # Each style: step in seconds, answer = the step on which Play again starts in Together, the instrument, the room
    # (seconds, level, share of its tail: less for long pure tones, which a strong tail makes uneven), then the music. A note is: step, pitches, strength, ring, place (-1 left to 1 right).
    # Ring is the time for a fall of 8.7 dB. For the piano and the held chord it is how long the note is held.
    # let_go: a note next to a new one (0 to 2 half steps) is damped this fast when the new one starts, so it does not
    # cloud it. All other notes ring on.
    styles={
        "minimalist": dict(
            step=.56, answer=1, play="bowl", room=(.30, .10, .3), let_go=.10,
            # each partial: times the pitch, strength, attack seconds, share of the ring
            partials=((1, 1., .030, 1.), (2, .14, .026, .55)),
            beat=(2.0, .22, .15),                    # second voice: Hz higher, strength, when the two are strongest
            upper=(2.71, .035, .035, .7, 2.6, .6),   # trace on top: pitch, strength, attack, ring, moves per second, how much
            wide=.35,
            music={
                "pause": ((0, "A4", 1., .20, 0),),
                "play-again": ((0, "D5", 1., .16, 0),),
                "set-finished": ((0, "A4", .8, .30, -.15), (1, "D5", 1., .55, .1), (2, "D6", .42, .35, 0)),
            }),
        "simple": dict(
            step=.28, answer=2, play="felt_piano", room=(.22, .11, .4), let_go=.09,
            # in place of the numbers of set B: the hammer 5 to 8 ms, a longer first fall, a softer second stage
            strings=dict(attack=(.0062, .25, .25, .005, .008), ring=(.30, .45, 3.0, .20), soft=(1000, .35, .8), mute=.4),
            release=.085,                            # how gently the felt comes down
            music={
                "pause": ((0, "F#5", .75, .50, .15), (1, "E5", .85, .35, -.1)),
                "play-again": ((0, "C#5", .70, .50, -.15), (1, "D5", 1., .17, .1)),
                "set-finished": ((0, "F#5", .72, .55, .2), (1, "E5", .66, .5, -.1), (2, "G5", .76, .5, .2),
                                 (3, "C#5", .62, .5, -.2), (4, "D5", 1., .8, .05), (4, "D4 F#4 A4", .34, .8, -.15)),
            }),
        "catchy": dict(
            step=.105, answer=10, play="marimba", room=(.20, .12, .8), let_go=.03,
            partials=((1, 1., .004, 1.), (3.96, .16, .003, .22)),
            top=(9.2, .08, .0025, .007),             # pitch, strength, attack, ring in seconds: gone at once
            soft=4000,                               # the top is weaker on high notes, from about this Hz
            tube=(.5, .24, .012, .9),                # the octave below: it speaks a little later, like the pipe under a bar
            touch=(.05, 350, 1100, .0025, .009),     # soft wooden knock: level, lowest Hz, highest Hz, attack, ring
            music={
                "pause": ((0, "D5", .85, .16, -.15), (2, "F#5", .62, .14, .15), (3, "A5", .70, .14, .25), (5, "E5", 1., .092, -.05)),
                "play-again": ((0, "G5", .66, .12, .15), (1, "C#6", .60, .10, .25), (3, "D6", 1., .102, 0)),
                "set-finished": ((0, "D5", .8, .16, -.2), (2, "F#5", .58, .13, .1), (3, "A5", .66, .13, .2), (5, "E5", .85, .15, -.1),
                                 (6, "G5", .60, .13, .1), (7, "B5", .68, .13, .25), (9, "F#5", .78, .15, -.05),
                                 (10, "A5", .62, .13, .1), (11, "C#6", .66, .11, .25),
                                 (13, "D6", 1., .25, 0), (13, "D4 A4 F#5", .36, .27, -.1)),
            }),
        "playful": dict(
            step=.09, answer=9, play="kalimba", room=(.14, .08, .8), let_go=.025,
            partials=((1, 1., .0025, 1.), (2, .10, .0022, .5), (3, .07, .0022, .3)),
            top=(5.4, .30, .0020, .011),
            soft=6000,
            touch=(.035, 1200, 3200, .0015, .004),
            music={
                "pause": ((0, "B5", .85, .12, .3), (2, "F#5", .55, .10, -.3), (3, "A5", .72, .11, .1), (6, "E5", 1., .09, -.1)),
                "play-again": ((0, "C#6", .72, .10, -.3), (2, "E6", .58, .08, .3), (3, "D6", 1., .11, 0)),
                "set-finished": ((0, "B5", .85, .12, .3), (2, "F#5", .52, .10, -.3), (3, "A5", .70, .11, .1), (5, "E5", .85, .13, -.2),
                                 (8, "A5", .55, .11, -.3), (9, "C#6", .75, .11, .3), (11, "E6", .60, .08, .3),
                                 (12, "D6", 1., .19, 0), (15, "D5", .36, .19, -.1)),
            }),
        "warm": dict(
            step=.20, answer=4, play="held", room=(.40, .12, .35), let_go=.09,
            voices=((-4, .3, -.8), (-1.7, .5, .4), (0, 1, 0), (1.9, .5, -.4), (4.4, .3, .8)),     # cents, strength, place
            best=.25,                                # they are in step this long after the start: the top of the swell
            pure=dict(E5=1.96),                      # cents: E5 is exactly 3 times A3, so the two do not rub
            attack=.12, release=.095,
            partials=8, fall=.85,                    # overtones, weaker as 1 / number to this power
            hump=(900, 1.3, 2200),                   # the box is loudest near this Hz, this much more, dull above
            bright=.45,                              # overtones follow the swell more strongly than the tone itself
            music={
                "pause": ((0, "A3", .62, .32, -.2), (0, "D4 G4 B4", .62, .36, .1), (2, "E5", .85, .18, .2)),
                "play-again": ((0, "A3", .62, .26, -.2), (0, "D4 F#4 A4", .62, .26, -.1), (1, "D5", .90, .20, .1)),
                "set-finished": ((0, "G3", .58, .40, -.2), (0, "D4 F#4 B4", .58, .40, 0),
                                 (2, "A3", .5, .40, -.2), (2, "D4 G4 B4 E5", .52, .40, .1),
                                 (4, "D3", .36, .75, 0), (4, "A3 D4 F#4 A4", .58, .75, 0), (5, "D5", .80, .60, .1),
                                 (6, "F#5", .62, .45, .2)),
            }),
        "modern": dict(
            step=.10, answer=5, play="glass", room=(.26, .10, .5), let_go=.04,
            partials=((1, 1., .005, 1.), (2, .10, .0045, .45)),
            top=(2.76, .30, .004, .020),
            wide=(1.2, .55),                         # the two ears: cents apart, how far
            music={
                "pause": ((0, "F#6", .42, .06, .2), (1, "B5", .85, .20, -.35), (1, "E6", .75, .17, .35)),
                "play-again": ((0, "A5", .52, .06, -.2), (1, "D6", 1., .16, -.25), (1, "F#6", .55, .13, .35)),
                "set-finished": ((0, "F#6", .42, .06, .2), (1, "B5", .85, .18, -.35), (1, "E6", .75, .16, .35),
                                 (5, "B5", .48, .06, -.2), (6, "G5", .8, .18, -.35), (6, "C#6", .75, .16, .35),
                                 (10, "A5", .50, .06, .2), (11, "D5", .50, .40, -.1), (11, "D6", 1., .34, -.25),
                                 (11, "F#6", .5, .26, .35)),
            }),
    },
    human=dict(cents=1.2, strength=.04, place=.05, time=.0012),      # tiny fixed differences between notes
    end=.08,                                         # the last bit goes to exactly 0, long after the tone has gone
    # What the written files must pass
    limits=dict(lu=.3, apart=5., faded={"pause": 1.0, "play-again": .80}, peak=-1., dc=.0005, quiet=-45., click=(9000, 12.),
                small=6., high=(5000, 3.), low=(150, 10.), mono=3., ears=1.5, cents=10., cents_held=15., present=-30.,
                onset=.015, slow=("minimalist", "warm"),
                # the last F#5 opens out of the overtone of the F#4 that already sounds: its start can only be read roughly
                onset_hidden={("warm", "set-finished"): .040},
                light=6., home=6., voice=30., unlike=1.5),
)
STYLES, SOUNDS = SETTINGS["styles"], SETTINGS["sounds"]
HOME = ("D", "F#", "A")                              # the chord every answer lands on


# ---------------------------------------------------------------- the six instruments
# Each gives one note in stereo. t: seconds from its start, f: pitch, off: the damper when a neighbour takes over.
def ring_out(t, f, level, attack, ring):
    """One partial that is struck and dies away."""
    return level * np.sin(2 * np.pi * f * t) * rise_in(t, attack) * np.exp(-t / ring)


def bowl(S, rng, t, f, ring, place, off):
    """Two almost equal voices. They drift in and out of step, so the tone breathes slowly."""
    beat, second, best = S["beat"]
    y = 0
    for extra, share, side in ((0, 1, -1), (beat, second, 1)):
        voice = 0
        for mult, level, attack, part in S["partials"]:
            env = rise_in(t, attack) * np.exp(-t / (ring * part))
            voice = voice + level * env * np.sin(2 * np.pi * (mult * f * t + extra * (t - best)))
        y = y + share * voice[:, None] * ears(place + side * S["wide"] * (extra > 0))
    mult, level, attack, part, speed, depth = S["upper"]
    trace = ring_out(t, mult * f, level, attack, ring * part) * (1 + depth * np.sin(2 * np.pi * speed * t))
    return (y + trace[:, None] * ears(place - S["wide"])) * off[:, None]


def bars(S, rng, t, f, ring, place, off):
    """Marimba and kalimba: a few partials, a top that is gone at once, the touch of mallet or thumb."""
    y = sum(ring_out(t, m * f, level, attack, ring * part) for m, level, attack, part in S["partials"])
    m, level, attack, short = S["top"]
    y = y + ring_out(t, m * f, level / (1 + (m * f / S["soft"]) ** 2), attack, short)
    if "tube" in S:
        m, level, attack, part = S["tube"]
        y = y + ring_out(t, m * f, level, attack, ring * part)
    level, low, high, attack, short = S["touch"]
    touch = level * NEW.noise(rng, len(t), low, high) * (rise_in(t, attack) * np.exp(-t / short))[:, None]
    return (y[:, None] * ears(place) + touch) * off[:, None]


def glass(S, rng, t, f, ring, place, off):
    """Almost pure. The two ears hear it a hair apart, which makes it wide."""
    cents, far = S["wide"]
    y = 0
    for side in (-1, 1):
        g = f * 2 ** (side * cents / 2400)
        voice = sum(ring_out(t, m * g, level, attack, ring * part) for m, level, attack, part in S["partials"])
        m, level, attack, short = S["top"]
        y = y + (voice + ring_out(t, m * g, level, attack, short))[:, None] * ears(place + side * far) / 2
    return y * off[:, None]


def held(S, rng, t, f, hold, place, off, at=0):
    """Five soft bowed voices. The tone runs on the clock of the whole file: a note two chords share goes on as one, and
    an octave carries the overtone under it instead of cancelling it. The voices drift apart from their own start."""
    env = rise_in(t, S["attack"]) * damper(t, hold, S["release"])
    low, more, dull = S["hump"]
    y = 0
    for cents, share, side in S["voices"]:
        apart, voice = 2 ** (cents / 1200), 0
        for k in range(1, S["partials"] + 1):
            fk = k * f * apart
            level = k ** -S["fall"] * (1 + more * np.exp(-np.log2(fk / low) ** 2)) / (1 + (fk / dull) ** 2)
            turns = k * f * (t + at) + (fk - k * f) * (t - S["best"])
            voice = voice + level * env ** (1 + S["bright"] * (k - 1)) * np.sin(2 * np.pi * turns)
        y = y + share * voice[:, None] * ears(place + side)
    return y * off[:, None] / sum(v[1] for v in S["voices"])


def felt_piano(S, rng, t, f, hold, place, off, power=1):
    """The strings of set B, each held for its time, then the felt comes down softly."""
    strings = {**NEW.SETTINGS["sets"]["b"], **S["strings"]}
    y = NEW.struck(strings, rng, f, hold, power, place, 9, S["release"], 1)[:len(t)]
    return np.pad(y, ((0, len(t) - len(y)), (0, 0))) * off[:, None] / power


PLAY = dict(bowl=bowl, marimba=bars, kalimba=bars, glass=glass, held=held, felt_piano=felt_piano)


# ---------------------------------------------------------------- putting it together
def notes(style, sound):
    """Every note by itself: seconds, pitch, strength, ring, place."""
    S = STYLES[style]
    return [(step * S["step"], pitch, power, ring, place + .12 * i)
            for step, pitches, power, ring, place in S["music"][sound] for i, pitch in enumerate(pitches.split())]


def make(style, sound, seed=0):
    """One sound as 16 bit steps. seed: other dice, only to see how much chance matters."""
    S, P, H = STYLES[style], SOUNDS[sound], SETTINGS["human"]
    rng = np.random.default_rng([SETTINGS["seed"] + seed, list(STYLES).index(style), list(SOUNDS).index(sound)])
    x = np.zeros((round(P["length"] * SR), 2))
    all_notes = notes(style, sound)
    for at, pitch, power, ring, place in all_notes:
        more, cents, side, late = rng.uniform(-1, 1, 4)
        if S["play"] == "held":
            cents, late = S["pure"].get(pitch, 0) / H["cents"], 0    # no chance here: its voices already lie apart
        # the first later note at most 2 half steps away takes over
        over = min((b for b, other, *_ in all_notes if b > at and abs(NEW.midi(other) - NEW.midi(pitch)) <= 2), default=99)
        start = round(max(0, at + late * H["time"]) * SR)
        t = np.arange(len(x) - start) / SR
        extra = {"held": dict(at=start / SR), "felt_piano": dict(power=power)}.get(S["play"], {})
        note = PLAY[S["play"]](S, rng, t, hz(pitch) * 2 ** (cents * H["cents"] / 1200), ring, place + side * H["place"],
                               damper(t, over - at, S["let_go"]), **extra)
        x[start:] += power * (1 + more * H["strength"]) * note
    if "rest" in P:
        x *= damper(np.arange(len(x)) / SR, *P["rest"])[:, None]
    x = NEW.room(rng, x, *S["room"])
    rumble = NEW.SETTINGS["rumble"]
    x = NEW.filtered(x, lambda f: ((1j * f / rumble) / (1 + 1j * f / rumble)) ** 2)
    n = np.arange(len(x))
    x *= (rise_in(n / SR, .001) * rise_in(n[::-1] / SR, SETTINGS["end"]))[:, None]
    left, right = (x ** 2).sum(0)                    # neither ear gets more
    x *= np.array([(right / left) ** .25, (left / right) ** .25])
    x *= 10 ** ((P["lufs"] - NEW.loudness(x)) / 20)  # one gain, no limiter
    if abs(x).max() >= 1:
        raise SystemExit(f"{style}-{sound} is too loud for the file")
    return np.round(x * 32767).astype("<i2")


def together(first, second, style):
    """Pause with Play again mixed in at its time, as the page plays them."""
    at = round(STYLES[style]["answer"] * STYLES[style]["step"] * SR)
    x = np.zeros((max(len(first), at + len(second)), 2))
    x[:len(first)] += first
    x[at:at + len(second)] += second
    return x


# ---------------------------------------------------------------- measuring
def db(x):
    return 20 * np.log10(x + 1e-12)


def level_of(x, pitch, seconds):
    """How loud one pitch is over time, both ears added up."""
    n = round(seconds * SR)
    window = np.hanning(n) / np.hanning(n).sum()
    turn = np.exp(-2j * np.pi * hz(pitch) * np.arange(len(x)) / SR)
    size = len(x) + n
    y = np.fft.ifft(np.fft.fft(x * turn[:, None], size, axis=0) * np.fft.fft(window, size)[:, None], axis=0)
    return np.sqrt((abs(y[n // 2:n // 2 + len(x)]) ** 2).sum(1))


def onsets(x, music, slow):
    """Seconds between each written start and the start in the sound. In a chord the note that stands out most counts: others
    may already ring. A quick note counts from half its rise. For a slow one, 10% and 50% of the rise are worked back to
    where it begins."""
    late = []
    for at in sorted({n[0] for n in music}):
        i, best = round(at * SR), 0
        for pitch in {n[1] for n in music if n[0] == at}:
            y = level_of(x, pitch, .030)
            top = i + int(y[i:i + round(.13 * SR)].argmax())
            first = max(0, i - round(.03 * SR))
            low = first + int(y[first:top + 1].argmin())
            if y[top] > best * y[low]:
                best = y[top] / y[low]
                t10, t50 = (np.nonzero(y[low:top + 1] >= y[low] + part * (y[top] - y[low]))[0][0] + low - i for part in (.1, .5))
                found = (t10 - .69 * (t50 - t10) if slow else t50) / SR
        late.append(found)
    return late


def lands(x, music):
    """Just after the main hit: the strongest note of the home chord against the strongest other note that still rings."""
    question = max((n[0] for n in music if n[1][:-1] not in HOME), default=0)
    last = max((n for n in music if n[0] > question or n[1][:-1] in HOME and question == 0), key=lambda n: (n[2], n[0]))[0]
    i = round((last + .10) * SR)
    loud = {}
    for pitch in {n[1] for n in music}:
        loud[pitch] = db(level_of(x, pitch, .12)[i])
    home = [v for k, v in loud.items() if k[:-1] in HOME]
    away = [v for k, v in loud.items() if k[:-1] not in HOME]
    return max(home) - max(away) if away else None


def click(x, above):
    """A jump holds all pitches for less than 1 ms. So: the content above this Hz in each ms, against the most that is there
    3 to 6 ms earlier and later. A struck note goes on, so it does not count. dB, the largest one."""
    n = SR // 1000
    y = abs(NEW.filtered(x, lambda f: 1 / (1 + (above / np.maximum(f, 1)) ** 8))).max(1)
    y = np.pad(y[:len(y) // n * n].reshape(-1, n).max(1), 6)
    y = np.maximum(db(y / abs(x).max()), -75)
    around = np.max([np.roll(y, k) for k in (-6, -5, -4, -3, 3, 4, 5, 6)], axis=0)
    return (y - around).max()


def picture(x):
    """Loudness matched, in 1/3 octaves and steps of 20 ms, dB. Everything 50 dB under the loudest cell counts as silence."""
    n, size = SR // 50, 4096
    x = np.pad(x.mean(1), (size // 2, size))
    parts = np.stack([x[i:i + size] * np.hanning(size) for i in range(0, len(x) - size, n)])
    power, f = abs(np.fft.rfft(parts, axis=1)) ** 2, np.fft.rfftfreq(size, 1 / SR)
    bands = 100 * 2 ** (np.arange(0, 21) / 3)
    cells = np.stack([power[:, (f >= b * 2 ** (-1 / 6)) & (f < b * 2 ** (1 / 6))].sum(1) for b in bands])
    cells = 10 * np.log10(cells / cells.max() + 1e-12)
    return np.maximum(cells, -50)


def distance(a, b):
    a, b = picture(a / 32768), picture(b / 32768)
    n = max(a.shape[1], b.shape[1])
    a, b = (np.pad(p, ((0, 0), (0, n - p.shape[1])), constant_values=-50) for p in (a, b))
    heard = np.maximum(a, b) > -50
    return np.sqrt(((a - b)[heard] ** 2).mean())


def measure(style, sound, kind, steps):
    """Everything the task asks, from the samples of the written file. Returns (column, text, passed)."""
    P, M, music = SOUNDS[sound], SETTINGS["limits"], notes(style, sound)
    x = steps / 32768
    slow = STYLES[style]["play"] == "held"
    loud, top = NEW.loudness(x), abs(steps).max()
    faded = np.nonzero(abs(steps).max(1) > top * .01)[0][-1] / SR
    n = SR // 20
    blocks = db(np.sqrt((np.pad(x, ((0, -len(x) % n), (0, 0))).reshape(-1, n * 2) ** 2).mean(1)))
    voice = (np.nonzero(blocks > blocks.max() - M["voice"])[0][-1] + 1) * n / SR
    energy = (abs(np.fft.rfft(x, len(x) * 2, axis=0)) ** 2).sum(1)
    f = np.fft.rfftfreq(len(x) * 2, 1 / SR)
    high, low = (100 * energy[m].sum() / energy.sum() for m in (f > M["high"][0], f < M["low"][0]))
    small = loud - NEW.loudness(NEW.small_speaker(x))
    mono = loud - NEW.loudness(np.repeat(x.mean(1, keepdims=True), 2, 1))
    balance = 10 * np.log10((x[:, 0] ** 2).sum() / (x[:, 1] ** 2).sum())
    peak, dc = NEW.true_peak(x), abs(x.mean(0)).max()
    quiet = db(np.sqrt((x[-SR // 50:] ** 2).mean()) / abs(x).max())
    i = len(x) - round(SETTINGS["end"] * SR)         # just before the last bit goes to 0: has the tone gone by itself?
    gone = db(np.sqrt((x[i - SR // 50:i] ** 2).mean()) / abs(x).max())
    jump = click(x, M["click"][0])
    pitch = [NEW.off_pitch(x, at + (.06 if slow else 0), hz(p), .5 if slow else .25) for at, p, *_ in music]
    cents, weakest = max(abs(c) for c, _ in pitch), min(p for _, p in pitch)
    late = max(onsets(x, music, style in M["slow"]), key=abs)
    home = lands(x, music) if sound != "pause" else None
    row = [
        ("faded", f"{faded:.3f}", faded <= M["faded"].get(sound, 9)),
        ("voice", f"{voice:.2f}", True),
        ("LUFS", f"{loud:.2f}", abs(loud - P["lufs"]) <= M["lu"]),
        ("LUFS .1", f"{NEW.loudness(x, .1):.2f}", True),       # judged for all short sounds, below
        ("peak", f"{peak:.1f}", peak < M["peak"]),
        ("DC", f"{dc:.5f}", dc < M["dc"]),
        ("end", f"{quiet:.0f}", quiet < M["quiet"]),
        ("gone", f"{gone:.0f}", gone < M["quiet"]),
        ("click", f"{jump:.0f}", jump <= M["click"][1]),
        ("small", f"{small:.1f}", small <= M["small"]),
        (">5k %", f"{high:.2f}", high <= M["high"][1]),
        ("<150 %", f"{low:.1f}", low <= M["low"][1]),
        ("mono", f"{mono:.1f}", mono <= M["mono"]),
        ("L-R", f"{balance:.2f}", abs(balance) <= M["ears"]),
        ("cents", f"{cents:.1f}", cents <= M["cents_held" if slow else "cents"]),
        ("weakest", f"{weakest:.0f}", weakest >= M["present"]),
        ("onset ms", f"{late * 1000:.0f}", abs(late) <= M["onset_hidden"].get((style, sound), M["onset"])),
        ("home dB", "-" if home is None else f"{home:.0f}", home is None or home >= M["home"]),
        ("file", "ok", kind == (SR, 2, 2, "NONE") and len(x) == round(P["length"] * SR) and not steps[[0, -1]].any()),
    ]
    if style == "modern":                            # the light first notes against the hit one step later
        n = round(STYLES[style]["step"] * SR)
        light = []
        for at, p, *_ in music:
            if any(abs(n[0] - at - STYLES[style]["step"]) < .001 for n in music):
                i = round(at * SR)
                light.append(db(abs(x[i + n:i + 2 * n]).max() / level_of(x, p, .030)[i:i + n].max() / 2 ** .5))
        row.append(("light", f"{min(light):.0f}", min(light) >= M["light"]))
    return row


def show(name, row, more=""):
    failed = [c for c, _, ok in row if not ok]
    print(f"{name:25}" + "".join(f"{t + ('' if ok else '!'):>9}" for _, t, ok in row)
          + ("  pass" if not failed else "  FAIL " + ", ".join(failed)) + more)
    return not failed


def head(row):
    print(f"\n{'':25}" + "".join(f"{c:>9}" for c, *_ in row))


def main():
    M, folder, files, good, short = SETTINGS["limits"], HERE / "styles", {}, True, []
    for style, sound in itertools.product(STYLES, SOUNDS):
        path, samples = folder / f"{style}-{sound}.wav", make(style, sound)
        if "--write" in sys.argv:
            folder.mkdir(exist_ok=True)
            with wave.open(str(path), "wb") as w:
                w.setparams((2, 2, SR, 0, "NONE", ""))
                w.writeframes(samples.tobytes())
        if not path.exists():
            raise SystemExit(f"no file {path.name}, run with --write")
        kind, steps = NEW.read(path)
        files[style, sound] = steps
        row = measure(style, sound, kind, steps)
        same = steps.shape == samples.shape and abs(steps - samples).max() <= 1     # 1 step: other machines round differently
        row.insert(18, ("same", "yes" if same else "NO", same))
        if len(files) == 1:
            head(row)
        good &= show(f"{style} {sound}", row)
        if sound != "set-finished":
            short.append(NEW.loudness(steps / 32768, .1))
    ok = np.ptp(short) <= M["apart"]
    print(f"\nloudest to softest of the 12 short sounds, 0.1 s: {np.ptp(short):.2f} LU, {'pass' if ok else 'FAIL'}")
    good &= bool(ok)

    for i, style in enumerate(STYLES):
        S = STYLES[style]
        x = together(files[style, "pause"], files[style, "play-again"], style) / 32768
        music = notes(style, "pause") + [(n[0] + S["answer"] * S["step"], *n[1:]) for n in notes(style, "play-again")]
        late, peak, home = max(onsets(x, music, style in M["slow"]), key=abs), NEW.true_peak(x), lands(x, music)
        row = [("peak", f"{peak:.1f}", peak < M["peak"]), ("onset ms", f"{late * 1000:.0f}", abs(late) <= M["onset"]),
               ("home dB", "-" if home is None else f"{home:.0f}", home is None or home >= M["home"])]
        if i == 0:
            head(row)
        good &= show(f"{style} together", row)

    for sound in ("pause", "play-again"):
        own = {s: max(distance(files[s, sound], make(s, sound, seed)) for seed in (1, 2, 3)) for s in STYLES}
        print(f"\nHow different, {sound} (dB). Last column: the same style with other dice.")
        print(f"{'':12}" + "".join(f"{s:>12}" for s in STYLES) + f"{'itself':>12}")
        table = {(a, b): distance(files[a, sound], files[b, sound]) for a in STYLES for b in STYLES}
        for a in STYLES:
            print(f"{a:12}" + "".join(f"{'-' if a == b else format(table[a, b], '.1f'):>12}" for b in STYLES) + f"{own[a]:>12.1f}")
        least = min(v / max(own[a], own[b]) for (a, b), v in table.items() if a != b)
        ok = least >= M["unlike"]
        print(f"every pair at least {least:.1f} times what chance gives, {'pass' if ok else 'FAIL'}")
        good &= bool(ok)
    print("\nALL PASS" if good else "\nNOT ALL PASS")
    return not good


if __name__ == "__main__":
    sys.exit(main())
