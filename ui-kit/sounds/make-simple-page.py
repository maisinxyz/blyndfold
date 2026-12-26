#!/usr/bin/env python3
"""Makes listen-simple.html: one page to compare the six simple ideas for Pause, Play again and Set finished (task 48).

Run:  python3 ui-kit/sounds/make-simple-page.py
Everything is inside the page and it uses no network. The WAV files go in unchanged. Look, player and cards come from
make-style-page.py, the time of the answer in Together from make-simple-sounds.py.
"""
import base64, importlib.util, json, pathlib, sys

HERE = pathlib.Path(__file__).resolve().parent
sys.dont_write_bytecode = True                       # no __pycache__ in the repo


def load(name):
    spec = importlib.util.spec_from_file_location(name.replace("-", "_"), HERE / f"{name}.py")
    module = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(module)
    return module


STYLE, MADE = load("make-style-page"), load("make-simple-sounds")
IDEAS = (("1", "1 Bowl, one and one", "One bowl tone asks and a lower one answers: 2 tones, Set finished has 3."),
         ("2", "2 Piano, one and two", "One felt piano tone asks and two answer: 3 tones, Set finished has 4."),
         ("3", "3 Marimba, up and down", "Two marimba tones go up and two come down: 4 tones, Set finished has 3."),
         ("4", "4 Kalimba, quick pairs", "Two quick thumb piano tones ask and two answer: 4 tones, Set finished has 3."),
         ("5", "5 Bowl, same start", "Two bowl tones ask, and the answer starts on the same tone: 4 tones, Set finished has 3."),
         ("6", "6 Marimba, knock knock", "One marimba tone twice, then a lower one twice: 4 tones, Set finished has 3."))
CHANGES = (
    ("<title>Blyndfold sound styles</title>", """<title>Blyndfold simple sounds</title>
<meta name="claude:search" content="A listening page for the iPhone app Blyndfold with six very simple ideas for the sounds Pause, Play again and Set finished. Each idea has at most four tones and can be compared with today's sounds.">"""),
    ("<h1>Blyndfold sound styles</h1>", "<h1>Blyndfold simple sounds</h1>"),
    ("<p>Tap a button to listen.", "<p>Six ideas with only a few tones each. Tap a button to listen."),
)


def main():
    page = STYLE.PAGE
    for old, new in CHANGES:
        assert page.count(old) == 1, old
        page = page.replace(old, new)
    files = {f"today/{s}": STYLE.APP / f"{s}.wav" for s, _ in STYLE.SOUNDS + STYLE.STAY}
    files |= {f"{key}/{s}": HERE / "simple" / f"{key}-{s}.wav" for key, *_ in IDEAS for s, _ in STYLE.SOUNDS}
    cards = [STYLE.card("today", "Today", "The sounds in the app now.", STYLE.TODAY_ANSWER)]
    for key, name, about in IDEAS:
        S = MADE.STYLES[key]
        cards.append(STYLE.card(key, name, about, round(S["answer"] * S["step"], 3)))
    cards.append(dict(name="These stay", about="Today's other sounds, to hear if an idea fits with them.",
                      buttons=[[title, [[f"today/{s}", 0]]] for s, title in STYLE.STAY]))
    audio = {key: base64.b64encode(path.read_bytes()).decode() for key, path in files.items()}
    assert page.count("/*DATA*/") == 1
    page = page.replace("/*DATA*/", json.dumps(dict(cards=cards, audio=audio)))
    assert len(page) < 10_000_000
    (HERE / "listen-simple.html").write_text(page, encoding="utf-8")
    print(f"listen-simple.html, {len(page) / 1e6:.2f} MB, {len(audio)} sounds")


if __name__ == "__main__":
    main()
