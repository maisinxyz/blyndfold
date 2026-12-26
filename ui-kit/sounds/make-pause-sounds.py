#!/usr/bin/env python3
"""Makes five Pause sounds, five Play again sounds and five Set finished sounds for Vince to choose from (task 45).

Pause is a question that stops in the air, Play again is the answer that comes home. Together they are one bar of music.
The instrument is a felt mallet on a bar with a tube under it: the bar gives the start, the tube blooms and carries the note.

Run:  python3 ui-kit/sounds/make-pause-sounds.py            makes all in memory, compares with the files, measures the files
      python3 ui-kit/sounds/make-pause-sounds.py --write    writes the files first
Needs Python 3 and numpy. No samples, and nothing is ever played. Filters, room and meters come from make-new-sounds.py.
"""
import importlib.util, pathlib, sys, wave
import numpy as np

# ---------------------------------------------------------------- every number to tune
SETTINGS = dict(
    seed=45,
    beat=.28,                                        # seconds, only for the checks. The notes in MUSIC are written in seconds: changing this does not move them
    answer_at=.84,                                   # beat 4: here the answer starts after the question
    # For each kind: lufs (wanted loudness), ring (all notes ring this many times as long), after (seconds from the last
    # tune note until a soft hand comes down), hand (how slowly it stops the bars), tail (seconds of file after the
    # last tune note), fade (at the very end), room (seconds, level of its tail, how much of the room we hear).
    # Keep the room small: it lifts one pitch and dips another, so with more of it the notes are no longer even.
    kinds={
        "pause":        dict(lufs=-21., ring=.75, after=.05, hand=.16, tail=.53, fade=.10, room=(.24, .08, .6)),
        "play-again":   dict(lufs=-21., ring=.80, after=.10, hand=.19, tail=.66, fade=.12, room=(.24, .08, .6)),
        "set-finished": dict(lufs=-20.5, ring=1.35, after=.35, hand=.26, tail=1.06, fade=.25, room=(.42, .09, .6)),
    },
    # The bar. Each part of a note: times the pitch, strength, ring in seconds at A5, attack in seconds.
    # The parts at 2 and 3.93 are gone first, so a note starts brighter and turns round.
    parts=((1, .52, .10, .0055),                     # the bar itself
           (1, .62, .20, .024),                      # the tube under it: blooms later, rings longer
           (.5, .07, .20, .040),                     # a little warmth an octave lower
           (2, .20, .070, .0045),
           (3.93, .36, .026, .0030)),
    long_low=.30,                                    # low notes ring longer: (880 / Hz) to this power
    soft=(3800, .45),                                # felt takes the top off: Hz at full strength, how much strength matters
    thin=170,                                        # no mud: parts get weaker below this Hz
    touch=(.035, 300, 1600, .0025, .009),            # felt noise: level, lowest Hz, highest Hz, attack, ring
    layers=dict(tune=1., chord=.21, high=.30),       # strength of the soft chords and of the tiny high notes
    roll=dict(chord=.007, home=.016),                # chord notes start this long after each other, low to high. home: the last big chord
    legato=(.10, .10),                               # a tune note rings on this long after the next starts, then this soft a stop
    step=(.03, .05),                                 # shorter if the next note is right beside it: together they would buzz
    again=(.020, .012),                              # the same bar struck again: the mallet stops the old note this long before, this fast
    chord_stop=(.05, .07),                           # the same for chords
    place=dict(tune=.12, chord=.55, high=.5, parts=.10),     # how far notes sit from the middle, and overtones from their note
    human=dict(time=.002, cents=1.2, strength=.05, parts=.12),   # small fixed differences between notes
    start_fade=.0010, rumble=28, highest=14000,
    # What the written files must pass. Most are the task's numbers. Chosen here: chord_under (LU against the tune),
    # steep (dB a second, see measure) and apart (times the difference that other dice make).
    # How the meters look, in seconds unless it says otherwise.
    meter=dict(
        voice=.05,                                   # the voice may start when windows this long are all quiet enough
        steep=(.05, .08, .02),                       # last note: from this long after its start, the fall over this long, smoothed
        end=.02,                                     # the very end of the file
        pitch=(1.6, .03),                            # a pitch is read until the next note, times this. Rolled notes this close count as one
        start=(.06, .016),                           # a start is looked for this far to both sides, smoothed over this
        # All starts in a mix: window and step in samples, how much stronger the spectrum got over how many steps, the
        # least that counts (share of the biggest), the least space between two, in steps. With a window much shorter
        # than 1536 (35 ms), two low chord notes beating look like a new start.
        hits=dict(size=1536, hop=44, gap=6, least=.12, apart=40)),
    limits=dict(lufs=.3, spread=4., faded={"pause": 1.0, "play-again": .80, "set-finished": 9},
                length={"pause": 1.10, "play-again": .95, "set-finished": 2.19}, peak=-1., dc=.0005, quiet=-45., small=4.,
                high=(5000, 3.), low=(150, 10.), mono=3., ears=1.5, cents=10., late=.015, present=-30., tiny=-12.,
                chord_under=-6., voice=-30., steep=130., apart=1.7),
)
HERE = pathlib.Path(__file__).resolve().parent
FOLDER = HERE / "pause-ideas"
sys.dont_write_bytecode = True                       # importing must not leave files in the folder
_spec = importlib.util.spec_from_file_location("new_sounds", HERE / "make-new-sounds.py")
tools = importlib.util.module_from_spec(_spec)
_spec.loader.exec_module(tools)
SR = tools.SR

# ---------------------------------------------------------------- the music
# free: these end earlier, so the last note may ring this many times as long.
# tune and high: (start s, note, strength).
# chord: (start s, stops at s or None for the end, notes from low to high), all of strength 1. A note that is different
# stands behind it: {note: (stops at s, strength)}.
Q_WALK = ((0, "A5", .80), (.14, "A5", .62), (.28, "F#5", .80), (.56, "E5", 1.))
A_WALK = ((0, "A5", .74), (.14, "B5", .66), (.28, "D6", 1.))
Q_CHORDS = ((0, .28, "D4 F#4"), (.28, .56, "B3 D4"), (.56, None, "A3 G4 C#5"))
A_CHORDS = ((0, .28, "A3 G4 C#5"), (.28, None, "D4 F#4 D5"))
S_CLIMB = ((0, "D5", .74), (.14, "E5", .62), (.28, "A5", .80))
S_WALK = S_CLIMB + ((.56, "F#5", .78), (.84, "A5", .74), (.98, "B5", .68), (1.12, "D6", 1.))
S_CHORDS = ((0, .56, "D3 A3 F#4"), (.56, .84, "B3 D4"), (.84, 1.12, "A3 G4 C#5"))

MUSIC = {
    "pause-1": dict(free=1.5, tune=((0, "A5", .80), (.28, "E5", 1.))),
    "pause-2": dict(free=1.5, tune=((0, "A5", .80), (.14, "A5", .62), (.28, "E5", 1.))),
    "pause-3": dict(tune=Q_WALK),
    "pause-4": dict(tune=Q_WALK, chord=Q_CHORDS),
    "pause-5": dict(tune=Q_WALK[:3] + ((.42, "D5", .64),) + Q_WALK[3:], chord=Q_CHORDS),
    "play-again-1": dict(tune=((0, "A5", .78), (.28, "D6", 1.))),
    "play-again-2": dict(tune=((0, "A5", .78), (.14, "D6", .50), (.28, "D6", 1.))),
    "play-again-3": dict(tune=A_WALK),
    "play-again-4": dict(tune=A_WALK, chord=A_CHORDS),
    "play-again-5": dict(tune=A_WALK, chord=A_CHORDS, high=((.35, "A6", 1.), (.42, "D7", .9))),
    "set-finished-1": dict(tune=S_CLIMB + ((.56, "D6", 1.),)),
    "set-finished-2": dict(tune=S_CLIMB + ((.56, "D6", .86), (.84, "A5", .72), (1.12, "D6", 1.))),
    "set-finished-3": dict(tune=S_WALK),
    "set-finished-4": dict(tune=S_WALK, chord=S_CHORDS + ((1.12, None, "D3 A3 D4 F#4 D5"),)),
    # In the last chord G4 stands where F#4 will be. At 1.40 it lets go, and F#4 takes its place. Both a little stronger
    "set-finished-5": dict(tune=S_WALK, chord=S_CHORDS + ((1.12, None, "D3 A3 D4 G4 D5", {"G4": (1.40, 1.15)}),
                                                          (1.40, None, "F#4", {"F#4": (None, 1.15)})),
                           high=((1.26, "A6", 1.), (1.40, "D7", .9))),
}


def kind_of(name):
    return name[:-2]


def events(name):
    """Every note as (layer, start, note, strength, place, stops at, how softly), None: rings until the hand comes down."""
    S, out = SETTINGS, []
    tune = MUSIC[name]["tune"]
    for i, (at, note, power) in enumerate(tune):
        stop = (None, None)
        if i + 1 < len(tune):
            after, apart = tune[i + 1][0], abs(tools.midi(tune[i + 1][1]) - tools.midi(note))
            wait, softly = S["step"] if apart <= 2 else S["legato"]
            stop = (after + wait, softly)
        out.append(("tune", at, note, power, (-1) ** i * S["place"]["tune"], *stop))
    for at, until, notes, *other in MUSIC[name].get("chord", ()):
        notes, other = notes.split(), other[0] if other else {}
        roll = S["roll"]["home" if len(notes) > 3 else "chord"]
        for i, note in enumerate(notes):
            end, power = other.get(note, (until, 1.))
            stop = (end + S["chord_stop"][0], S["chord_stop"][1]) if end else (None, None)
            place = S["place"]["chord"] * (2 * i / (len(notes) - 1) - 1) if len(notes) > 1 else S["place"]["chord"] / 2
            out.append(("chord", at + i * roll, note, power, place, *stop))
    for i, (at, note, power) in enumerate(MUSIC[name].get("high", ())):
        out.append(("high", at, note, power, (-1) ** (i + 1) * S["place"]["high"], None, None))
    for i, (layer, at, note, *_, stop, softly) in enumerate(out):
        # The same bar struck again: the old sound must be gone, or the two would partly cancel and then swell.
        after = min((e[1] for e in out if e[2] == note and e[1] > at), default=99)
        if after < (stop or 99):
            out[i] = (*out[i][:5], after - S["again"][0], S["again"][1])
    return out


# ---------------------------------------------------------------- the instrument
def struck(rng, f, power, place, seconds, ring):
    """One note, ringing freely: the parts, each with its own attack and ring, and the touch of the felt."""
    S = SETTINGS
    t = np.arange(round(seconds * SR)) / SR
    top = S["soft"][0] * power ** S["soft"][1]       # a softer note is also a duller one, as on a real bar
    longer = ring * (880 / f) ** S["long_low"]
    y = np.zeros((len(t), 2))
    for i, (times, strength, r, attack) in enumerate(S["parts"]):
        fk, change, side = times * f, *rng.uniform(-1, 1, 2)       # drawn for all, so a cut part shifts nothing
        if fk > S["highest"]:
            continue
        a = strength / (1 + (fk / top) ** 2) / (1 + (S["thin"] / fk) ** 4)
        if times != 1:                               # another spot on the bar: other overtones, same note
            a *= 1 + change * S["human"]["parts"]
        env = tools.rise_in(t, attack) * np.exp(-t / (r * longer))
        y += (a * np.sin(2 * np.pi * fk * t) * env)[:, None] * tools.ears(place + side * S["place"]["parts"] * (times != 1))
    level, low, high, attack, r = S["touch"]
    y += level * tools.noise(rng, len(t), low, high) * (tools.rise_in(t, attack) * np.exp(-t / r))[:, None]
    return y * power


def layers(name, seed):
    """The dry sound, tune, chords and high notes apart."""
    S, H, K, free = SETTINGS, SETTINGS["human"], SETTINGS["kinds"][kind_of(name)], MUSIC[name].get("free", 1)
    rng = np.random.default_rng([seed, list(MUSIC).index(name)])
    last = MUSIC[name]["tune"][-1][0]
    n = round((last + K["tail"] * free) * SR)
    t = np.arange(n) / SR
    out = {}
    for layer, at, note, power, place, stop, softly in events(name):
        late, cents, more = rng.uniform(-1, 1, 3) * (H["time"], H["cents"], H["strength"])
        i = round(max(0, at + late) * SR)
        power *= S["layers"][layer] * (1 + more)
        y = np.zeros((n, 2))
        y[i:] = struck(rng, tools.hz(note) * 2 ** (cents / 1200), power, place, n / SR, K["ring"] * free)[:n - i]
        if stop:
            y *= tools.damper(t, stop, softly)[:, None]
        out[layer] = out.get(layer, 0) + y
    hand = tools.damper(t, last + K["after"] * free, K["hand"] * free)[:, None]       # one soft hand on all bars
    return {layer: y * hand for layer, y in out.items()}


def make(name, seed=SETTINGS["seed"]):
    """One sound as 16 bit steps."""
    K = SETTINGS["kinds"][kind_of(name)]
    # The room has its own dice, the same for all: question and answer are played in one and the same place.
    seconds, level, heard = K["room"]
    dry = sum(layers(name, seed).values())
    x = dry + heard * (tools.room(np.random.default_rng(seed), dry, seconds, level) - dry)
    low = SETTINGS["rumble"]
    x = tools.filtered(x, lambda f: ((1j * f / low) / (1 + 1j * f / low)) ** 2)
    n = np.arange(len(x)) / SR
    x *= (tools.rise_in(n, SETTINGS["start_fade"]) * tools.rise_in(n[::-1], K["fade"]))[:, None]
    left, right = (x ** 2).sum(0)                    # turn the whole picture a little, so neither ear gets more
    x *= np.array([(right / left) ** .25, (left / right) ** .25])
    x *= 10 ** ((K["lufs"] - tools.loudness(x)) / 20)      # one gain, no limiter
    if abs(x).max() >= 1:
        raise SystemExit(f"{name} is too loud for the file")
    return np.round(x * 32767).astype("<i2")


# ---------------------------------------------------------------- measuring
def db(x):
    return 20 * np.log10(np.maximum(x, 1e-9))


def smooth(x, seconds):
    """Rolling mean over a bell shaped window, centred."""
    w = np.hanning(round(seconds * SR) | 1)
    size = len(x) + len(w) - 1
    return np.fft.ifft(np.fft.fft(x, size) * np.fft.fft(w / w.sum(), size))[len(w) // 2:][:len(x)]


def start_of(x, at, f):
    """When a note starts: near its written time, the level at its own pitch rises fastest here."""
    around, soft = SETTINGS["meter"]["start"]
    pad = round(.1 * SR)
    mono = np.pad(x.sum(1), pad)
    level = abs(smooth(mono * np.exp(-2j * np.pi * f * np.arange(len(mono)) / SR), soft))
    i, r = pad + round(at * SR), round(around * SR)
    return at + (np.gradient(level)[i - r:i + r].argmax() - r) / SR


def hits(x):
    """All starts in a mix, without knowing the notes: where the spectrum suddenly gets stronger."""
    H = SETTINGS["meter"]["hits"]
    size, hop, gap, near = H["size"], H["hop"], H["gap"], H["apart"]
    y = np.pad(x.sum(1), size // 2)
    frames = np.lib.stride_tricks.sliding_window_view(y, size)[::hop] * np.hanning(size)
    s = abs(np.fft.rfft(frames, axis=1))
    more = np.maximum(s[gap:] - s[:-gap], 0).sum(1)
    peaks = [i for i in range(len(more)) if more[i] > H["least"] * more.max() and more[i] == more[max(0, i - near):i + near + 1].max()]
    return [(i + gap / 2) * hop / SR for i in peaks]


def picture(x):
    """Level in dB of each 1/3 octave x 20 ms, loudness matched, nothing counted 50 dB or more under the strongest."""
    x = x * 10 ** ((-21 - tools.loudness(x)) / 20)
    w = round(.02 * SR)
    x = np.pad(x, ((0, -len(x) % w), (0, 0))).reshape(-1, w, 2)
    e = (abs(np.fft.rfft(x * np.hanning(w)[:, None], 4096, axis=1)) ** 2).sum(2)
    f = np.fft.rfftfreq(4096, 1 / SR)
    return np.stack([e[:, (f >= c * 2 ** (-1 / 6)) & (f < c * 2 ** (1 / 6))].sum(1) for c in 125 * 2 ** (np.arange(19) / 3)], 1)


def difference(a, b):
    """Of the whole sound, and of the 0.14 s (half a beat, one note) where the two differ most."""
    a, b = picture(a), picture(b)
    n = max(len(a), len(b))
    a, b = (np.pad(p, ((0, n - len(p)), (0, 0))) for p in (a, b))
    floor = max(a.max(), b.max()) * 1e-5
    a, b = (10 * np.log10(np.maximum(p, floor)) for p in (a, b))
    heard = np.maximum(a, b) > 10 * np.log10(floor)
    error = (a - b) ** 2 * heard
    w = round(SETTINGS["beat"] / 2 / .02)
    parts = [(error[i:i + w].sum(), heard[i:i + w].sum()) for i in range(n - w + 1)]
    return np.array([(error.sum() / heard.sum()) ** .5, max((e / h) ** .5 for e, h in parts if h > 2 * w)])


def levels(name):
    """How far chords (LU) and the tiny high notes (peak, dB) are under the tune, in the dry sound."""
    L = layers(name, SETTINGS["seed"])
    chord = tools.loudness(L["chord"]) - tools.loudness(L["tune"]) if "chord" in L else None
    high = db(abs(L["high"]).max() / abs(L["tune"]).max()) if "high" in L else None
    return chord, high


def measure(name, kind, steps):
    """Everything the task asks, from the samples of the written file. Returns (column, text, passed)."""
    k, M, W = kind_of(name), SETTINGS["limits"], SETTINGS["meter"]
    x = steps / 32768
    loud, big = tools.loudness(x), abs(steps).max(1)
    faded = np.nonzero(big > big.max() * .01)[0][-1] / SR
    w = round(W["voice"] * SR)
    e = np.concatenate([[0], np.cumsum((x ** 2).sum(1))])
    e = 10 * np.log10(np.maximum(e[w:] - e[:-w], 1e-12))
    voice = np.nonzero(e > e.max() + M["voice"])[0][-1] / SR       # start of the last window that is too loud ...
    voice += 1 / SR                                                  # ... so from the next one on it is quiet
    # Choked? Today's right-1 falls 192 dB a second at its steepest, the dry new-a pause and play-again 227 and 250.
    # The steepest fall of the last note, while it is still within 40 dB of the top.
    last = MUSIC[name]["tune"][-1][0]
    wait, over, soft = W["steep"]
    env = 10 * np.log10(np.maximum(smooth((x ** 2).sum(1), soft).real, 1e-12))
    env = env[round((last + wait) * SR):round(faded * SR)]
    h = round(over * SR)
    steep = (env[:-h] - env[h:]).max() / over
    energy = (abs(np.fft.rfft(x, len(x) * 2, axis=0)) ** 2).sum(1)
    f = np.fft.rfftfreq(len(x) * 2, 1 / SR)
    high, low = (100 * energy[m].sum() / energy.sum() for m in (f > M["high"][0], f < M["low"][0]))
    small = loud - tools.loudness(tools.small_speaker(x))
    mono = loud - tools.loudness(np.repeat(x.mean(1, keepdims=True), 2, 1))
    balance = 10 * np.log10((x[:, 0] ** 2).sum() / (x[:, 1] ** 2).sum())
    peak, dc = tools.true_peak(x), abs(x.mean(0)).max()
    quiet = db(np.sqrt((x[-round(W["end"] * SR):] ** 2).mean()) / abs(x).max())
    notes = events(name)
    reach, close = W["pitch"]
    until = {(at, note): min([b[1] for b in notes if b[0] == layer and b[1] > at + close], default=len(x) / SR)
             for layer, at, note, *_ in notes}
    pitch = {(layer, at, note): tools.off_pitch(x, at, tools.hz(note), (until[at, note] - at) * reach) for layer, at, note, *_ in notes}
    tune = [abs(c) for (layer, *_), (c, _) in pitch.items() if layer != "chord"]
    late = max((start_of(x, at, tools.hz(note)) - at for layer, at, note, *_ in notes if layer != "chord"), key=abs)
    chords = [p for (layer, *_), (c, p) in pitch.items() if layer == "chord"]
    chord_cents = [abs(c) for (layer, *_), (c, _) in pitch.items() if layer == "chord"]
    under, tiny = levels(name)
    return [
        ("wav", "ok" if kind == (SR, 2, 2, "NONE") else "BAD", kind == (SR, 2, 2, "NONE")),
        ("length", f"{len(x) / SR:.3f}", len(x) / SR <= M["length"][k]),
        ("-40dB s", f"{faded:.3f}", faded <= M["faded"][k]),
        ("voice s", f"{voice:.3f}", True),
        ("LUFS", f"{loud:.2f}", abs(loud - SETTINGS["kinds"][k]["lufs"]) <= M["lufs"]),
        ("LUFS .1", f"{tools.loudness(x, .1):.2f}", True),           # judged for all 15 together, in main
        ("peak", f"{peak:.1f}", peak < M["peak"]),
        ("DC", f"{dc:.5f}", dc < M["dc"]),
        ("ends", "0" if not steps[0].any() and not steps[-1].any() else "BAD", not steps[0].any() and not steps[-1].any()),
        ("last20", f"{quiet:.0f}", quiet < M["quiet"]),
        ("small", f"{small:.1f}", small <= M["small"]),
        (">5k %", f"{high:.2f}", high <= M["high"][1]),
        ("<150 %", f"{low:.1f}", low <= M["low"][1]),
        ("mono", f"{mono:.1f}", mono <= M["mono"]),
        ("L-R", f"{balance:.2f}", abs(balance) <= M["ears"]),
        ("cents", f"{max(tune):.1f}", max(tune) <= M["cents"]),
        ("late ms", f"{late * 1000:.0f}", abs(late) <= M["late"]),
        ("chord dB", f"{min(chords):.0f}" if chords else "-", not chords or min(chords) >= M["present"]),
        ("ch cents", f"{max(chord_cents):.1f}" if chords else "-", not chords or max(chord_cents) <= M["cents"]),
        ("under LU", f"{under:.1f}" if chords else "-", not chords or under <= M["chord_under"]),
        ("tiny dB", f"{tiny:.1f}" if tiny else "-", tiny is None or tiny <= M["tiny"]),
        ("dB/s", f"{steep:.0f}", steep <= M["steep"]),
    ]


def together(i, sounds):
    """The answer mixed into the question. Every tune note must be found, and nothing may start between the beats."""
    at, M = SETTINGS["answer_at"], SETTINGS["limits"]
    q, a = sounds[f"pause-{i}"] / 32768, sounds[f"play-again-{i}"] / 32768
    n = round(at * SR)
    x = np.zeros((max(len(q), n + len(a)), 2))
    x[:len(q)] += q
    x[n:n + len(a)] += a
    # The tiny high notes of answer 5 are too soft to be found here (its A6 is written between two half beats).
    # Their starts are checked one by one, in measure.
    grid = [j * SETTINGS["beat"] / 2 for j in range(9)]
    written = [s for s, *_ in MUSIC[f"pause-{i}"]["tune"]] + [at + s for s, *_ in MUSIC[f"play-again-{i}"]["tune"]]
    found, peak = hits(x), tools.true_peak(x)
    off = max((min((h - g for g in grid), key=abs) for h in found), key=abs)
    missed = [s for s in written if min(abs(h - s) for h in found) > M["late"]]
    ok = peak < M["peak"] and abs(off) <= M["late"] and not missed
    print(f"together {i}: peak {peak:.1f} dBTP, starts at " + " ".join(f"{h:.3f}" for h in found)
          + f", most off {off * 1000:.0f} ms, missed {len(missed)}, {'pass' if ok else 'FAIL'}")
    return ok


def main():
    good, sounds, shorts = True, {}, []
    for name in MUSIC:
        path, samples = FOLDER / f"{name}.wav", make(name)
        if "--write" in sys.argv:
            FOLDER.mkdir(exist_ok=True)
            with wave.open(str(path), "wb") as w:
                w.setparams((2, 2, SR, 0, "NONE", ""))
                w.writeframes(samples.tobytes())
        if not path.exists():
            print(f"{name} has no file, run with --write")
            return True
        kind, steps = tools.read(path)
        same = steps.shape == samples.shape and abs(steps - samples).max() <= 1      # 1 step: other machines round differently
        row = measure(name, kind, steps) + [("same", "yes" if same else "NO", same)]
        if not sounds:
            print(f"{'':15}" + "".join(f"{c:>9}" for c, *_ in row) + "  result")
        failed = [c for c, _, ok in row if not ok]
        print(f"{name:15}" + "".join(f"{t + ('' if ok else '!'):>9}" for _, t, ok in row)
              + ("  pass" if not failed else "  FAIL " + ", ".join(failed)))
        good &= not failed
        sounds[name] = steps
        shorts.append(tools.loudness(steps / 32768, .1))
    M = SETTINGS["limits"]
    ok = np.ptp(shorts) <= M["spread"]
    print(f"\nloudest to softest of the 15, 0.1 s: {np.ptp(shorts):.2f} LU, {'pass' if ok else 'FAIL'}")
    good &= bool(ok)
    for i in range(1, 6):
        good &= bool(together(i, sounds))
    print("difference from the one before, and the most from itself with other dice, in dB: whole sound, then the half beat that differs most")
    for name in MUSIC:
        if name.endswith("1"):
            continue
        before = f"{kind_of(name)}-{int(name[-1]) - 1}"
        whole, note = difference(sounds[name] / 32768, sounds[before] / 32768)
        dice_whole, dice_note = np.max([difference(make(n, seed) / 32768, sounds[n] / 32768)
                                        for n in (name, before) for seed in (1, 2, 3)], axis=0)
        ok = whole > dice_whole and note >= M["apart"] * dice_note
        print(f"{name:15} {whole:5.1f} {dice_whole:5.1f} {whole / dice_whole:5.1f} times  |{note:5.1f} {dice_note:5.1f}"
              f" {note / dice_note:5.1f} times  {'pass' if ok else 'FAIL'}")
        good &= bool(ok)
    print("\nALL PASS" if good else "\nNOT ALL PASS")
    return not good


if __name__ == "__main__":
    sys.exit(main())
