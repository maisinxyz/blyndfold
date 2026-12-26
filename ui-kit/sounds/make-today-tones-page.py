#!/usr/bin/env python3
"""Makes listen-today-tones.html: one page to compare today's sounds with the same tunes on other instruments (task 52).

Run:  python3 ui-kit/sounds/make-today-tones-page.py
Everything is inside the page and it uses no network. The new WAV files go in unchanged. Look, player and cards come from
make-style-page.py, the time of the answer in Together and the loudness from make-today-tones.py.
"""
import base64, importlib.util, io, json, pathlib, sys, wave
import numpy as np

HERE = pathlib.Path(__file__).resolve().parent
sys.dont_write_bytecode = True                       # no __pycache__ in the repo


def load(name):
    spec = importlib.util.spec_from_file_location(name.replace("-", "_"), HERE / f"{name}.py")
    module = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(module)
    return module


STYLE, MADE = load("make-simple-page").STYLE, load("make-today-tones")
SAMPLES = (("1", "1 Marimba", "Today's tune on the wooden marimba of idea 3."),
           ("2", "2 Felt piano", "Today's tune on a soft piano."),
           ("3", "3 Kalimba", "Today's tune on a small thumb piano."),
           ("4", "4 Bowl", "Today's tune on a round bowl that rings a little longer."),
           ("5", "5 Glass", "Today's tune on a thin glass."),
           ("6", "6 Idea 3 in today's tone", "The other way round: the marimba tune of idea 3, in the soft tone of today."))
CHANGES = (
    ("<title>Blyndfold sound styles</title>", """<title>Blyndfold today's sounds in other tones</title>
<meta name="claude:search" content="A listening page for the iPhone app Blyndfold with today's tunes for Pause, Play again and Set finished on five other instruments, and one other tune in today's tone. Each one can be compared with today's sounds, also at the same loudness.">"""),
    ("<h1>Blyndfold sound styles</h1>", "<h1>Blyndfold today's sounds in other tones</h1>"),
    ("<p>Tap a button to listen.", "<p>Today's Set finished is louder than the new ones.</p>\n<p>Tap a button to listen."),
)


def same_loudness(sound):
    """Today's file at the loudness of the new ones: one plain gain, no limiter."""
    kind, steps = MADE.NEW.read(STYLE.APP / f"{sound}.wav")
    x, wanted = steps / 32768, MADE.SOUNDS[sound]["lufs"]

    def both_ears(y):                                # one channel plays in both ears, so it counts twice
        return np.repeat(y, 2, 1) if y.shape[1] == 1 else y
    was = MADE.NEW.loudness(both_ears(x))
    y = np.round(steps * 10 ** ((wanted - was) / 20))
    now, peak = MADE.NEW.loudness(both_ears(y / 32768)), MADE.NEW.true_peak(y / 32768)
    print(f"today {sound}: {was:.2f} LUFS, now {now:.2f}, true peak {peak:.1f} dBTP")
    assert abs(now - wanted) < .05 and peak < MADE.SETTINGS["limits"]["peak"], sound
    file = io.BytesIO()
    with wave.open(file, "wb") as w:
        w.setparams((kind[2], 2, kind[0], 0, "NONE", ""))
        w.writeframes(y.astype("<i2").tobytes())
    return file.getvalue()


def main():
    page = STYLE.PAGE
    for old, new in CHANGES:
        assert page.count(old) == 1, old
        page = page.replace(old, new)
    files = {f"today/{s}": (STYLE.APP / f"{s}.wav").read_bytes() for s, _ in STYLE.SOUNDS + STYLE.STAY}
    files |= {f"same/{s}": same_loudness(s) for s, _ in STYLE.SOUNDS}
    files |= {f"{key}/{s}": (HERE / "today-tones" / f"{key}-{s}.wav").read_bytes() for key, *_ in SAMPLES for s, _ in STYLE.SOUNDS}
    cards = [STYLE.card("today", "Today", "The sounds in the app now. Its Play again is two taps and a chord; 1 to 5 use its older two-tone tune.", STYLE.TODAY_ANSWER),
             STYLE.card("same", "Today, same loudness", "The same sounds, as loud as the new ones.", STYLE.TODAY_ANSWER)]
    for key, name, about in SAMPLES:
        S = MADE.STYLES[key]
        cards.append(STYLE.card(key, name, about, round(S["answer"] * S["step"], 3)))
    cards.append(dict(name="These stay", about="Today's other sounds, to hear if a tone fits with them.",
                      buttons=[[title, [[f"today/{s}", 0]]] for s, title in STYLE.STAY]))
    audio = {key: base64.b64encode(data).decode() for key, data in files.items()}
    assert page.count("/*DATA*/") == 1
    page = page.replace("/*DATA*/", json.dumps(dict(cards=cards, audio=audio)))
    assert len(page) < 10_000_000
    (HERE / "listen-today-tones.html").write_text(page, encoding="utf-8")
    print(f"listen-today-tones.html, {len(page) / 1e6:.2f} MB, {len(audio)} sounds")


if __name__ == "__main__":
    main()
