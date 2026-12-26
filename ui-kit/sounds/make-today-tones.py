#!/usr/bin/env python3
"""Makes today's Pause, Play again and Set finished on five other instruments, and the reverse: today's felt with the notes
of idea 3 (task 52): today-tones/.

Run:  python3 ui-kit/sounds/make-today-tones.py            makes all in memory, compares with the files, measures the files
      python3 ui-kit/sounds/make-today-tones.py --write    writes the files first
Needs Python 3 and numpy. No samples, and nothing is ever played. Instruments and meters come from make-style-sounds.py,
idea 3 and the tone limit from make-simple-sounds.py, today's notes and felt from sound-recipes.js.
"""
import importlib.util, itertools, pathlib, re, sys, wave
import numpy as np

HERE = pathlib.Path(__file__).resolve().parent
sys.dont_write_bytecode = True                       # no __pycache__ in the repo


def load(name):
    spec = importlib.util.spec_from_file_location(name.replace("-", "_"), HERE / f"{name}.py")
    module = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(module)
    return module


SIMPLE, MADE = load("make-simple-sounds"), load("make-style-sounds")
SIMPLE.MADE = MADE                                   # a fresh one, which still has the instruments of all six styles
NEW, SR = MADE.NEW, MADE.SR
IDEA3 = SIMPLE.STYLES["3"]
RECIPE = {"pause": "pause", "play-again": "play", "set-finished": "done"}      # our name: the name in sound-recipes.js


def tune(pause, again, done):
    """Today's notes with a ring for each. A note is: seconds, pitch, strength, ring, place."""
    def line(notes, rings):
        return tuple((at, pitch, power, ring, place) for (at, pitch, power, place), ring in zip(notes, rings, strict=True))
    return {"pause": line(((0, "A5", .42, .12), (.11, "D5", .46, -.12)), pause),
            "play-again": line(((0, "A4", .46, -.12), (.11, "D5", .46, .12)), again),
            "set-finished": line(((0, "D5", .40, -.2), (.10, "F#5", .42, .15), (.20, "A5", .45, -.1), (.32, "D6", .55, .05)), done)}


def felt_music():
    """Notes and rhythm of idea 3 at the lengths and strengths of today: short notes, then one long last note."""
    F, out = SETTINGS["felt"], {}
    for sound, music in IDEA3["music"].items():
        first, last, power = F["notes"][sound]
        out[sound] = tuple((*n[:2], n[2] * power, last if n is music[-1] else first, 0) for n in music)
    return out


# ---------------------------------------------------------------- every number to tune
# What the words mean is explained in make-style-sounds.py. Here step is the one stretch of the tone (1 to 1.2) and the
# notes and the answer are written in seconds. Rings are short, because the next note comes after a tenth of a second.
SETTINGS = SIMPLE.SETTINGS | dict(
    seed=52,
    stretch=1.2, answer=.48,                         # the most a tone may be stretched; Play again starts here in Together
    sounds={
        "pause": dict(length=1.15, lufs=-21.),
        "play-again": dict(length=.95, lufs=-21.),
        "set-finished": dict(length=2.10, lufs=-20.5, rest=(1.60, .09)),
    },
    # Sample 6: length of the short notes and of the last one, strength of the strongest, as in today's recipe
    felt=dict(clock=.15, answer=4, notes={"pause": (.16, .32, .46), "play-again": (.16, .32, .46), "set-finished": (.30, 1.10, .55)}),
    # clean: while each note sounds (this long after its start, seen this wide), it is this far above every other pitch, dB
    limits=SIMPLE.SETTINGS["limits"] | dict(faded={"pause": 1.0, "play-again": .80, "set-finished": 2.0}, slow=("4",),
                                            clean=(.055, .06, 6.)),
)
STYLES = {
    "1": IDEA3 | dict(step=1., answer=SETTINGS["answer"], music=tune((.07, .14), (.07, .11), (.07, .07, .08, .21))),
    # the felt comes down sooner and faster than in the old styles: at .085 the notes ran into each other
    "2": SIMPLE.like("simple", step=1., answer=SETTINGS["answer"], release=.05,
                     music=tune((.07, .23), (.07, .20), (.065, .065, .08, .75))),
    "3": SIMPLE.like("playful", step=1., answer=SETTINGS["answer"], music=tune((.05, .11), (.05, .10), (.05, .05, .06, .18))),
    # a stronger second voice, so it still breathes in a short tone, and the longest ring of all
    "4": SIMPLE.like("minimalist", step=1., answer=SETTINGS["answer"], beat=(3., .35, .12),
                     music=tune((.06, .17), (.06, .13), (.06, .06, .07, .32))),
    # overtones of a real glass instead of an octave, or it measures almost like the thumb piano
    "5": SIMPLE.like("modern", step=1., answer=SETTINGS["answer"], partials=((1, 1., .004, 1.), (2.76, .28, .0035, .45), (5.4, .06, .003, .18)),
                     top=(8.9, .03, .003, .010), music=tune((.055, .14), (.055, .11), (.055, .055, .065, .27))),
    "6": dict(play="felt", step=SETTINGS["felt"]["clock"], answer=SETTINGS["felt"]["answer"], music=felt_music()),
}
SOUNDS = SETTINGS["sounds"]
SETTINGS["styles"] = STYLES
# The functions of the two older scripts read these from their own modules
SIMPLE.SETTINGS, SIMPLE.STYLES, SIMPLE.SOUNDS = MADE.SETTINGS, MADE.STYLES, MADE.SOUNDS = SETTINGS, STYLES, SOUNDS


# ---------------------------------------------------------------- today's recipe and its player
def recipe():
    """FELT and the notes [seconds, Hz, length, strength] as they stand in sound-recipes.js."""
    text = (HERE / "sound-recipes.js").read_text(encoding="utf-8")
    pitch = dict(re.findall(r"\b([A-G]s?\d)=([\d.]+)", text))

    def rows(name):
        inside = re.search(rf"^ {name}:\{{.*?n:\[(\[.*?\])\]\}}", text, re.M)[1]
        return [[float(pitch.get(v, v)) for v in row.split(",")] for row in re.findall(r"\[(.*?)\]", inside)]
    felt = re.search(r"const FELT=\{parts:\[(.*?)\],attack:([\d.]+),ring:([\d.]+),echo:([\d.]+),gain:([\d.]+)\}", text)
    parts = [[float(v) for v in p.split(",")] for p in re.findall(r"\[([^\[\]]+)\]", felt[1])]
    return dict(parts=parts, **dict(zip(("attack", "ring", "echo", "gain"), map(float, felt.groups()[1:])))), rows


FELT, ROWS = recipe()


def player(notes, length=0):
    """render() of sound-recipes.js for the felt, step by step. notes: [seconds, Hz, length, strength], length: samples."""
    end = max(.45, *(n[0] + n[2] * FELT["ring"] * 1.6 for n in notes))
    y = np.zeros(length or int(np.ceil((end + .35) * SR)))
    for at, f, long, power in notes:
        i0 = int(at * SR + .5)
        for mult, level, decay in FELT["parts"]:
            T = long * FELT["ring"] * decay
            n = min(len(y) - i0, int(np.ceil(T * 1.6 * SR)))
            t = np.arange(n) / SR
            env = np.minimum(1, t / FELT["attack"]) * np.exp(-t * 4.2 / T) * np.minimum(1, (n - np.arange(n)) / 600)
            y[i0:i0 + n] += np.sin(2 * np.pi * f * mult * (np.arange(n) + 1) / SR) * env * power * level * .5 * FELT["gain"]
    echo = y.copy()
    for seconds, share in ((.083, 1), (.137, .6)):
        d = int(seconds * SR + .5)
        echo[d + 1:] += y[1:-d] * FELT["echo"] * share
    return np.tanh(echo * 1.15) * .9


def make(style, sound, seed=0):
    """One sound as 16 bit steps, both ears. The felt has no dice, and one gain only after the player's own soft limit."""
    if STYLES[style]["play"] != "felt":
        return MADE.make(style, sound, seed)
    P = SOUNDS[sound]
    y = player([(at, NEW.hz(p), long, power) for at, p, power, long, _ in MADE.notes(style, sound)], round(P["length"] * SR))
    x = np.repeat(y[:, None], 2, 1)
    x *= 10 ** ((P["lufs"] - NEW.loudness(x)) / 20)
    return np.round(x * 32767).astype("<i2")


# ---------------------------------------------------------------- checks
def check_player():
    """Our copy of the player must give today's own files."""
    for sound, name in (("pause", "pause"), ("play-again", "play2"), ("set-finished", "done")):
        file = NEW.read(HERE / "felt" / f"{sound}.wav")[1][:, 0]
        ours = np.round(player(ROWS(name)) * 32767)
        off = abs(ours - file).max() if len(ours) == len(file) else np.inf
        print(f"player against felt/{sound}.wav: at most {off:.0f} steps of 32767 apart")
        if off > 2:
            raise SystemExit("the player is not built as in sound-recipes.js")


def check_notes():
    """1 to 5 are today's tune with one stretch, 6 is idea 3."""
    for style, S in STYLES.items():
        for sound, name in RECIPE.items():
            ours = MADE.notes(style, sound)
            if S["play"] == "felt":
                right = [(n[0], NEW.hz(n[1])) for n in ((s * IDEA3["step"], p) for s, p, *_ in IDEA3["music"][sound])]
                stretch = 1
            else:
                right, stretch = [n[:2] for n in ROWS(name)], S["step"]
            same = len(ours) == len(right) and all(abs(a[0] - b[0] * stretch) < 1e-6 and abs(NEW.hz(a[1]) - b[1]) < .01
                                                   for a, b in zip(ours, right))
            if not same or not 1 <= stretch <= SETTINGS["stretch"]:
                raise SystemExit(f"{style} {sound}: notes or rhythm are not those of the recipe")
        print(f"{style}: notes and rhythm " + ("of idea 3" if S["play"] == "felt" else f"of today, stretch {stretch:g}")
              + f", Play again at {S['answer'] * S['step']:.3f} s")


def clean(x, music):
    """The worst moment: how far the note that just started is above every other pitch, dB. The pitch an octave higher
    does not count: a string or bar has it as its own overtone, so it says nothing about an older note."""
    after, wide, _ = SETTINGS["limits"]["clean"]
    loud = {p: MADE.db(MADE.level_of(x, p, wide)) for p in {n[1] for n in music}}
    worst = []
    for at, pitch, *_ in music:
        i = round((at + after) * SR)
        worst.append(loud[pitch][i] - max(v[i] for p, v in loud.items() if p not in (pitch, pitch[:-1] + str(int(pitch[-1]) + 1))))
    return min(worst)


def main():
    M, folder, files, good, short = SETTINGS["limits"], HERE / "today-tones", {}, True, []
    check_player()
    check_notes()
    SIMPLE.count_tones()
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
        row = MADE.measure(style, sound, kind, steps)
        same = steps.shape == samples.shape and abs(steps - samples).max() <= 1     # 1 step: other machines round differently
        apart = clean(steps / 32768, MADE.notes(style, sound))
        row += [("clean dB", f"{apart:.0f}", apart >= M["clean"][2]), ("same", "yes" if same else "NO", same),
                ("simple/", "ok" if kind == NEW.read(HERE / "simple" / f"1-{sound}.wav")[0] else "NO",
                 kind == NEW.read(HERE / "simple" / f"1-{sound}.wav")[0])]
        if len(files) == 1:
            MADE.head(row)
        good &= MADE.show(f"{style} {sound}", row)
        if sound != "set-finished":
            short.append(NEW.loudness(steps / 32768, .1))
    ok = bool(np.ptp(short) <= M["apart"])
    print(f"\nloudest to softest of the 12 short sounds, 0.1 s: {np.ptp(short):.2f} LU, {'pass' if ok else 'FAIL'}")
    good &= ok

    for style in STYLES:
        x = MADE.together(files[style, "pause"], files[style, "play-again"], style) / 32768
        music = SIMPLE.phrase(style)
        late, peak = max(MADE.onsets(x, music, style in M["slow"]), key=abs), NEW.true_peak(x)
        home, apart = MADE.lands(x, music), clean(x, music)
        row = [("peak", f"{peak:.1f}", peak < M["peak"]), ("onset ms", f"{late * 1000:.0f}", abs(late) <= M["onset"]),
               ("clean dB", f"{apart:.0f}", apart >= M["clean"][2]),
               # today's notes all belong to the home chord, so only 6 has something to measure here
               ("home dB", "-" if home is None else f"{home:.0f}", home is None or home >= M["home"])]
        if style == "1":
            MADE.head(row)
        good &= MADE.show(f"{style} together", row)

    for sound in SOUNDS:
        own = {s: max(MADE.distance(files[s, sound], make(s, sound, seed)) for seed in (1, 2, 3)) for s in STYLES}
        table = {(a, b): MADE.distance(files[a, sound], files[b, sound]) for a in STYLES for b in STYLES}
        print(f"\nHow different, {sound} (dB). Last column: the same sample with other dice.")
        print(f"{'':4}" + "".join(f"{s:>8}" for s in STYLES) + f"{'itself':>8}")
        for a in STYLES:
            print(f"{a:4}" + "".join(f"{'-' if a == b else format(table[a, b], '.1f'):>8}" for b in STYLES) + f"{own[a]:>8.1f}")
        least = min(v / max(own[a], own[b]) for (a, b), v in table.items() if a != b)
        ok = bool(least >= M["unlike"])
        print(f"every pair at least {least:.1f} times what chance gives, {'pass' if ok else 'FAIL'}")
        good &= ok
    print("\nALL PASS" if good else "\nNOT ALL PASS")
    return not good


if __name__ == "__main__":
    sys.exit(main())
