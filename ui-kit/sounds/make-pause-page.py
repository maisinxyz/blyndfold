#!/usr/bin/env python3
"""Makes listen-pause.html: one page to compare Pause, Play again and Set finished of today with five new ones (task 45).

Run:  python3 ui-kit/sounds/make-pause-page.py
Everything is inside the page and it uses no network. The WAV files go in unchanged, so Together stays in time.
Look and player are those of listen.html.
"""
import base64, importlib.util, json, pathlib, sys

HERE = pathlib.Path(__file__).resolve().parent
TODAY = HERE.parents[1] / "My App.swiftpm" / "Resources"
NEW = HERE / "pause-ideas"
sys.dont_write_bytecode = True  # importing must not leave files in the folder
_spec = importlib.util.spec_from_file_location("pause_sounds", HERE / "make-pause-sounds.py")
_sounds = importlib.util.module_from_spec(_spec)
_spec.loader.exec_module(_sounds)
ANSWER_AT = _sounds.SETTINGS["answer_at"]       # seconds from question to answer
ANSWER_AT_TODAY = .48           # four steps of 0.12, the rhythm of today's Play again
GAP = 1.2                       # seconds between Right, Got it and Wrong

PAIRS = (("Today", "The two sounds in the app now."),
         ("1", "The bare idea: two notes down, two notes up."),
         ("2", "New: one note more, da-da-dum. The question knocks twice before it falls, the answer knocks twice on its home note."),
         ("3", "New: the tune walks in steps instead of jumping."),
         ("4", "New: soft low chords, one that leans and one that lets go."),
         ("5", "New: the question curls up at its end, and the answer gets two tiny high notes."))
ENDS = (("Today", "The sound in the app now. It is louder than the new ones."),
        ("1", "The bare climb, one note at a time."),
        ("2", "New: Play again 1 closes it, so it comes home twice."),
        ("3", "New: it waits in the middle, then walks home as Play again 3 does."),
        ("4", "New: soft chords on the way home."),
        ("5", "New: one last note leans and lets go, with the tiny high notes."))
REST = (("right-1", "Right"), ("got-it", "Got it"), ("wrong", "Wrong"))

PAGE = r"""<!doctype html>
<html lang="en">
<head>
<meta charset="utf-8">
<meta name="viewport" content="width=device-width, initial-scale=1, viewport-fit=cover">
<meta name="color-scheme" content="dark">
<link rel="icon" href="data:,">
<title>Blyndfold pause sounds</title>
<style>
* { box-sizing: border-box; margin: 0 }
html { background: #0A0A0B; color: #C9CCD2; font: 1rem/1.4 -apple-system, system-ui, sans-serif; -webkit-text-size-adjust: 100% }
body { max-width: 560px; margin: auto; padding: 24px 20px calc(110px + env(safe-area-inset-bottom)) }
h1 { font-size: 2.1rem; line-height: 1.1; letter-spacing: -.045em; color: #FFF; margin-bottom: 10px }
h2 { font-size: 1.4rem; letter-spacing: -.03em; color: #FFF; margin: 32px 0 4px }
h3 { font-size: 1.1rem; letter-spacing: -.02em; color: #FFF }
section { background: #131417; border: 1px solid #2B2C30; border-radius: 20px; padding: 16px; margin-top: 10px }
section p { font-size: .94rem; color: #A4A8B2; margin: 2px 0 12px }
.row { display: grid; grid-template-columns: repeat(auto-fit, minmax(min(100%, 5.8em), 1fr)); gap: 8px }
.row .wide { grid-column: 1 / -1 }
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
<h1>Blyndfold pause sounds</h1>
<p>Tap a button to listen. A new tap stops the last sound. Each number builds on the one before.</p>
<noscript><p>The buttons do not work in this preview. Open the page in Safari.</p></noscript>
<main></main>
<p id="problem" role="alert"></p>
<script>
"use strict";
const { groups, audio } = /*DATA*/;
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

// sounds: a list of [name, seconds after the first]. The last one also ends last.
async function play(button, sounds) {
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
    const buffers = await within(10, Promise.all(sounds.map(([key]) => unpack(key))));
    if (mine !== turn) return;
    const out = context.createGain(), start = context.currentTime + .05;
    out.connect(context.destination);
    playing.out = out;
    playing.sources = buffers.map((buffer, i) => {
      const s = context.createBufferSource();
      s.buffer = buffer;
      s.connect(out);
      s.start(start + sounds[i][1]);
      return s;
    });
    playing.sources.at(-1).onended = () => { if (mine === turn) stop() };
  } catch (e) {
    if (mine !== turn) return;
    stop();
    problem.textContent = "This sound cannot play here. Tap again, or open the page in Safari.";
    context?.close().catch(() => {}); // a fresh start on the next tap
    context = undefined;
  }
}

function add(parent, tag, text) {
  const e = document.createElement(tag);
  e.textContent = text;
  parent.append(e);
  return e;
}

for (const { title, cards } of groups) {
  const main = document.querySelector("main");
  add(main, "h2", title);
  for (const { name, text, buttons } of cards) {
    const box = add(main, "section", "");
    add(box, "h3", name);
    add(box, "p", text);
    const row = add(box, "div", "");
    row.className = "row";
    for (const [label, sounds] of buttons) {
      const b = add(row, "button", label);
      b.type = "button";
      b.append(document.createElement("span"));
      b.setAttribute("aria-label", `${title}, ${name}, ${label}`);
      if (row.children.length === buttons.length && buttons.length % 3 === 1) b.className = "wide";     // alone on its line
      mark(b, false);
      b.onclick = () => play(b, sounds);
    }
  }
}
</script>
</body>
</html>
"""


def file(sound, name):
    return (TODAY / f"{sound}.wav") if name == "Today" else (NEW / f"{sound}-{name}.wav")


def main():
    audio = {f"{sound} {name}": file(sound, name) for sound in ("pause", "play-again", "set-finished") for name, _ in PAIRS}
    audio |= {name: TODAY / f"{name}.wav" for name, _ in REST}
    audio = {key: base64.b64encode(path.read_bytes()).decode() for key, path in audio.items()}

    def pair(name, text):
        q, a = f"pause {name}", f"play-again {name}"
        return dict(name=name, text=text, buttons=[
            ("Together", [(q, 0), (a, ANSWER_AT_TODAY if name == "Today" else ANSWER_AT)]),
            ("Pause", [(q, 0)]), ("Play again", [(a, 0)])])

    groups = [
        dict(title="Pause and Play again", cards=[pair(*p) for p in PAIRS]),
        dict(title="Set finished", cards=[dict(name=n, text=t, buttons=[("Play", [(f"set-finished {n}", 0)])]) for n, t in ENDS]),
        dict(title="In a row", cards=[dict(
            name="Right, Got it and Wrong", text="These stay as they are in the app now. The new sounds should fit beside them.",
            buttons=[(title, [(key, 0)]) for key, title in REST]
            + [("All three in a row", [(key, i * GAP) for i, (key, _) in enumerate(REST)])])])]
    page = PAGE.replace("/*DATA*/", json.dumps(dict(groups=groups, audio=audio)))
    assert len(page) < 10_000_000
    (HERE / "listen-pause.html").write_text(page, encoding="utf-8")
    print(f"listen-pause.html, {len(page) / 1e6:.2f} MB, {len(audio)} sounds")


if __name__ == "__main__":
    main()
