#!/usr/bin/env python3
"""Makes six very simple ideas for Pause, Play again and Set finished (task 48): simple/.

Pause and Play again are at most 4 tones together, Set finished at most 4, and never two at once.

Run:  python3 ui-kit/sounds/make-simple-sounds.py            makes all in memory, compares with the files, measures the files
      python3 ui-kit/sounds/make-simple-sounds.py --write    writes the files first
Needs Python 3 and numpy. No samples, and nothing is ever played. Instruments and meters come from make-style-sounds.py.
"""
import copy, importlib.util, itertools, pathlib, sys, wave
import numpy as np

HERE = pathlib.Path(__file__).resolve().parent
sys.dont_write_bytecode = True                       # no __pycache__ in the repo
spec = importlib.util.spec_from_file_location("style_sounds", HERE / "make-style-sounds.py")
MADE = importlib.util.module_from_spec(spec)
spec.loader.exec_module(MADE)
NEW, SR = MADE.NEW, MADE.SR


def like(style, music, **changes):
    """The instrument of a style of task 46 with other notes. No tube: an octave below counts as a tone."""
    S = copy.deepcopy(MADE.STYLES[style]) | changes | {"music": music}
    S.pop("tube", None)
    return S


# ---------------------------------------------------------------- every number to tune
# What the words mean is explained in make-style-sounds.py. A note is: step, pitch, strength, ring, place.
MAX_TONES = 4
SETTINGS = MADE.SETTINGS | dict(
    seed=48,
    sounds={
        "pause": dict(length=1.15, lufs=-21.),
        "play-again": dict(length=.95, lufs=-21.),
        "set-finished": dict(length=1.60, lufs=-20.5, rest=(1.22, .08)),
    },
    styles={
        "1": like("minimalist", step=.40, answer=2, music={
            "pause": ((0, "A5", 1., .18, 0),),
            "play-again": ((0, "D5", 1., .15, 0),),
            "set-finished": ((0, "A5", .8, .20, -.1), (1, "E5", .8, .20, .1), (2, "D5", 1., .16, 0))}),
        "2": like("simple", step=.30, answer=2, music={
            "pause": ((0, "A4", 1., .50, 0),),
            "play-again": ((0, "E5", .75, .40, .1), (1, "D5", 1., .15, -.05)),
            "set-finished": ((0, "A4", .8, .45, -.15), (1, "B4", .75, .45, .1), (2, "E5", .8, .45, .15), (3, "D5", 1., .40, 0))}),
        "3": like("catchy", step=.15, answer=4, music={
            "pause": ((0, "D5", .8, .14, -.15), (2, "A5", 1., .13, .15)),
            "play-again": ((0, "G5", .75, .11, .15), (1, "D5", 1., .12, 0)),
            "set-finished": ((0, "A5", .8, .15, .15), (3, "G5", .75, .12, -.1), (4, "D5", 1., .18, 0))}),
        "4": like("playful", step=.12, answer=5, music={
            "pause": ((0, "A5", .8, .13, -.2), (1, "E6", 1., .14, .2)),
            "play-again": ((0, "B5", .75, .10, .2), (1, "D6", 1., .12, 0)),
            "set-finished": ((0, "A5", .8, .14, -.2), (1, "E6", .85, .14, .2), (5, "D6", 1., .18, 0))}),
        "5": like("minimalist", step=.36, answer=2, music={
            "pause": ((0, "E6", .8, .14, .1), (1, "A5", 1., .12, -.1)),
            "play-again": ((0, "E6", .8, .10, .1), (1, "D6", 1., .08, 0)),
            "set-finished": ((0, "E6", .8, .16, .1), (1, "A5", .8, .16, -.1), (2, "D6", 1., .16, 0))}),
        "6": like("catchy", step=.24, answer=3, music={
            "pause": ((0, "E5", .8, .12, -.1), (1, "E5", 1., .14, .1)),
            "play-again": ((0, "D5", .8, .10, -.1), (1, "D5", 1., .10, .1)),
            "set-finished": ((0, "E5", .8, .12, -.1), (1, "E5", .85, .14, .1), (3, "D5", 1., .17, 0))}),
    },
    limits=MADE.SETTINGS["limits"] | dict(faded={"pause": 1.0, "play-again": .80, "set-finished": 1.60},
                                          slow=("1", "5"), onset_hidden={}),
)
# The functions of make-style-sounds.py read these from their own module
MADE.SETTINGS, MADE.STYLES, MADE.SOUNDS = SETTINGS, SETTINGS["styles"], SETTINGS["sounds"]
STYLES, SOUNDS = MADE.STYLES, MADE.SOUNDS


def phrase(style):
    """The notes of Pause and then Play again, on one clock."""
    S = STYLES[style]
    return MADE.notes(style, "pause") + [(n[0] + S["answer"] * S["step"], *n[1:]) for n in MADE.notes(style, "play-again")]


def count_tones():
    """Vince's limit. Stops with an error when an idea has too many tones, two at once or an octave below."""
    for style, S in STYLES.items():
        if "tube" in S or any(p[0] < 1 for p in S.get("partials", ())):
            raise SystemExit(f"{style}: a pitch below the note counts as a tone")
        for what, music in (("Pause + Play again", phrase(style)), ("Set finished", MADE.notes(style, "set-finished"))):
            starts = [round(n[0], 3) for n in music]
            if len(music) > MAX_TONES:
                raise SystemExit(f"{style} {what}: {len(music)} tones, at most {MAX_TONES}")
            if len(set(starts)) < len(starts):
                raise SystemExit(f"{style} {what}: two tones start together")
            print(f"{style} {what}: {len(music)} tones, " + ", ".join(f"{n[1]} {n[0]:.2f}" for n in music))


def main():
    M, folder, files, good, short = SETTINGS["limits"], HERE / "simple", {}, True, []
    count_tones()
    for style, sound in itertools.product(STYLES, SOUNDS):
        path, samples = folder / f"{style}-{sound}.wav", MADE.make(style, sound)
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
        row.append(("same", "yes" if same else "NO", same))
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
        music = phrase(style)
        late, peak, home = max(MADE.onsets(x, music, style in M["slow"]), key=abs), NEW.true_peak(x), MADE.lands(x, music)
        row = [("peak", f"{peak:.1f}", peak < M["peak"]), ("onset ms", f"{late * 1000:.0f}", abs(late) <= M["onset"]),
               ("home dB", "-" if home is None else f"{home:.0f}", home is None or home >= M["home"])]
        if style == "1":
            MADE.head(row)
        good &= MADE.show(f"{style} together", row)

    for sound in SOUNDS:
        own = {s: max(MADE.distance(files[s, sound], MADE.make(s, sound, seed)) for seed in (1, 2, 3)) for s in STYLES}
        table = {(a, b): MADE.distance(files[a, sound], files[b, sound]) for a in STYLES for b in STYLES}
        print(f"\nHow different, {sound} (dB). Last column: the same idea with other dice.")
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
