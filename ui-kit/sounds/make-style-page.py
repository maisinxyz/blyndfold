#!/usr/bin/env python3
"""Makes listen-styles.html: one page to compare six styles of Pause, Play again and Set finished on an iPhone (task 46).

Run:  python3 ui-kit/sounds/make-style-page.py
Everything is inside the page and it uses no network. The WAV files go in unchanged. Look and player are those of
listen.html (make-listen-page.py). The time of the answer in Together comes from make-style-sounds.py.
"""
import base64, importlib.util, json, pathlib, sys

HERE = pathlib.Path(__file__).resolve().parent
sys.dont_write_bytecode = True                       # no __pycache__ in the repo
spec = importlib.util.spec_from_file_location("style_sounds", HERE / "make-style-sounds.py")
MADE = importlib.util.module_from_spec(spec)
spec.loader.exec_module(MADE)

APP = HERE.parents[1] / "My App.swiftpm" / "Resources"
TODAY_ANSWER = .48      # seconds after Pause that Play again starts, for today's sounds: four of their own steps of 0.12
SOUNDS = (("pause", "Pause"), ("play-again", "Play again"), ("set-finished", "Set finished"))
STYLES = (("minimalist", "A Minimalist", "Two single notes, soft and round like a bowl."),
          ("simple", "B Simple", "Four even notes on a soft felt piano."),
          ("catchy", "C Catchy", "A short tune with a rhyme, on a wooden marimba."),
          ("playful", "D Playful", "A quick, skipping tune on a small thumb piano."),
          ("warm", "E Warm", "Two soft chords that swell and flow into each other."),
          ("modern", "F Modern", "Two quick flicks of smooth glass."))
STAY = (("right-1", "Right 1"), ("got-it", "Got it"), ("wrong", "Wrong"))

PAGE = r"""<!doctype html>
<html lang="en">
<head>
<meta charset="utf-8">
<meta name="viewport" content="width=device-width, initial-scale=1, viewport-fit=cover">
<meta name="color-scheme" content="dark">
<link rel="icon" href="data:,">
<title>Blyndfold sound styles</title>
<style>
* { box-sizing: border-box; margin: 0 }
html { background: #0A0A0B; color: #C9CCD2; font: 1rem/1.4 -apple-system, system-ui, sans-serif; -webkit-text-size-adjust: 100% }
body { max-width: 560px; margin: auto; padding: 24px 20px calc(110px + env(safe-area-inset-bottom)) }
h1 { font-size: 2.1rem; line-height: 1.1; letter-spacing: -.045em; color: #FFF; margin-bottom: 10px }
h2 { font-size: 1.1rem; letter-spacing: -.02em; color: #FFF }
main { margin-top: 24px }
section { background: #131417; border: 1px solid #2B2C30; border-radius: 20px; padding: 16px; margin-top: 10px }
section p { font-size: .94rem; color: #A4A8B2; margin: 2px 0 12px }
.row { display: grid; grid-template-columns: repeat(2, 1fr); gap: 8px }
.row.three { grid-template-columns: repeat(3, 1fr) }
button { min-height: 52px; min-width: 0; padding: 4px; border: 1px solid #33353C; border-radius: 16px; background: #1A1B20; color: #FFF;
  font: 650 1rem/1.15 -apple-system, system-ui, sans-serif; touch-action: manipulation; -webkit-tap-highlight-color: transparent }
button span { display: block; font-size: .75rem; font-weight: 500 }
button span:empty { display: none }
button[aria-pressed=true] { background: linear-gradient(#E9EBEF, #C3C7CF); border-color: #E9EBEF; color: #0A0A0B }
button:focus-visible { outline: 3px solid #FFF; outline-offset: 2px }
#problem { position: fixed; left: 20px; right: 20px; bottom: calc(20px + env(safe-area-inset-bottom)); max-width: 520px; margin: auto;
  background: #4A2226; color: #FFF; border-radius: 16px; padding: 14px 16px }
#problem:empty { display: none }
</style>
</head>
<body>
<h1>Blyndfold sound styles</h1>
<p>Tap a button to listen. A new tap stops the last sound. Together plays Pause and then Play again, as one phrase.</p>
<noscript><p>The buttons do not work in this preview. Open the page in Safari.</p></noscript>
<main></main>
<p id="problem" role="alert"></p>
<script>
"use strict";
const { cards, audio } = /*DATA*/;
const problem = document.getElementById("problem");
const ready = {};                     // sounds that are unpacked
let context, playing, turn = 0;       // turn: a later tap makes everything an earlier one still waits for worthless

function unpack(key) {
  if (!ready[key]) {
    const bytes = Uint8Array.from(atob(audio[key]), c => c.charCodeAt(0));
    ready[key] = context.decodeAudioData(bytes.buffer).catch(e => { delete ready[key]; throw e });
  }
  return ready[key];
}

function mark(button, on) {
  button.setAttribute("aria-pressed", on);
  button.querySelector("span").textContent = on ? "Playing" : "";
}

function stop() {
  turn++;
  if (!playing) return;
  mark(playing.button, false);
  if (playing.out) {                  // 15 ms down, so stopping makes no click
    const now = context.currentTime;
    playing.out.gain.setValueAtTime(1, now);
    playing.out.gain.linearRampToValueAtTime(0, now + .015);
    playing.sources.forEach(s => { s.onended = null; s.stop(now + .02) });
  }
  playing = null;
}

function within(seconds, promise) {
  return Promise.race([promise, new Promise((_, no) => setTimeout(() => no(new Error("too slow")), seconds * 1000))]);
}

// parts: [sound, seconds after the start], all on one audio clock
async function play(button, parts) {
  stop();
  problem.textContent = "";
  const mine = turn;
  playing = { button };
  mark(button, true);
  try {
    // "playback": the silent switch of the iPhone does not mute it
    try { if (navigator.audioSession) navigator.audioSession.type = "playback" } catch {}
    context ??= new (window.AudioContext || window.webkitAudioContext)();
    if (context.state !== "running") await within(3, context.resume());      // must start inside the tap
    const buffers = await within(10, Promise.all(parts.map(([key]) => unpack(key))));
    if (mine !== turn) return;
    const out = context.createGain(), start = context.currentTime + .05;
    out.connect(context.destination);
    playing.out = out;
    let left = buffers.length;
    playing.sources = buffers.map((buffer, i) => {
      const s = context.createBufferSource();
      s.buffer = buffer;
      s.connect(out);
      s.onended = () => { if (--left === 0 && mine === turn) stop() };
      s.start(start + parts[i][1]);
      return s;
    });
  } catch (e) {
    if (mine !== turn) return;
    stop();
    problem.textContent = "This sound cannot play here. Tap again, or open the page in Safari.";
    context?.close().catch(() => {}); // a fresh start on the next tap
    context = undefined;
  }
}

for (const { name, about, buttons } of cards) {
  const box = document.createElement("section"), row = document.createElement("div");
  const h = document.createElement("h2"), p = document.createElement("p");
  h.textContent = name;
  p.textContent = about;
  row.className = buttons.length === 3 ? "row three" : "row";
  for (const [title, parts] of buttons) {
    const b = document.createElement("button");
    b.type = "button";
    b.append(title, document.createElement("span"));
    b.setAttribute("aria-label", `${name}, ${title}`);
    mark(b, false);
    b.onclick = () => play(b, parts);
    row.append(b);
  }
  box.append(h, p, row);
  document.querySelector("main").append(box);
}
</script>
</body>
</html>
"""


def card(key, name, about, answer):
    parts = {s: f"{key}/{s}" for s, _ in SOUNDS}
    return dict(name=name, about=about, buttons=[["Together", [[parts["pause"], 0], [parts["play-again"], answer]]]]
                + [[title, [[parts[s], 0]]] for s, title in SOUNDS])


def main():
    files = {f"today/{s}": APP / f"{s}.wav" for s, _ in SOUNDS + STAY}
    files |= {f"{key}/{s}": HERE / "styles" / f"{key}-{s}.wav" for key, *_ in STYLES for s, _ in SOUNDS}
    cards = [card("today", "Today", "The sounds in the app now.", TODAY_ANSWER)]
    for key, name, about in STYLES:
        S = MADE.STYLES[key]
        cards.append(card(key, name, about, round(S["answer"] * S["step"], 3)))
    cards.append(dict(name="These stay", about="Today's other sounds, to hear if a style fits with them.",
                      buttons=[[title, [[f"today/{s}", 0]]] for s, title in STAY]))
    audio = {key: base64.b64encode(path.read_bytes()).decode() for key, path in files.items()}
    page = PAGE.replace("/*DATA*/", json.dumps(dict(cards=cards, audio=audio)))
    assert len(page) < 10_000_000
    (HERE / "listen-styles.html").write_text(page, encoding="utf-8")
    print(f"listen-styles.html, {len(page) / 1e6:.2f} MB, {len(audio)} sounds")


if __name__ == "__main__":
    main()
