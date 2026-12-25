#!/usr/bin/env python3
"""Makes listen.html: one page to compare today's sounds with new-a and new-b on an iPhone (task 43).

Run:  python3 ui-kit/sounds/make-listen-page.py      needs ffmpeg
Everything is inside the page and it may not use the network. Loudness is not touched.
"""
import base64, json, pathlib, subprocess, tempfile

HERE = pathlib.Path(__file__).resolve().parent
# AAC. ffmpeg's usual coder changes these clear tones a lot (the error is only 19 to 37 dB under the sound).
# The fast one with its noise, stereo and time tricks off stays 40 dB or more under.
AAC = "-c:a aac -b:a 512k -aac_coder fast -aac_pns 0 -aac_is 0 -aac_tns 0".split()
GAP = 1.5               # seconds between starts in Five right in a row
SETS = {"now": ("Now", HERE.parents[1] / "My App.swiftpm" / "Resources"),
        "a": ("New A", HERE / "new-a"), "b": ("New B", HERE / "new-b")}
RIGHT = [f"right-{i}" for i in range(1, 6)]
SOUNDS = (("answer-now", "Answer now", "It is your turn to answer. You hear this one the most."),
          ("got-it", "Got it", "Your movement was read: next, previous or repeat."),
          ("right-1", "Right, 1 in a row", "The first right answer."),
          ("right-2", "Right, 2 in a row", "The second right answer in a row."),
          ("right-3", "Right, 3 in a row", "The third."),
          ("right-4", "Right, 4 in a row", "The fourth."),
          ("right-5", "Right, 5 in a row", "The finale, at five in a row."),
          ("wrong", "Wrong", "A wrong answer."),
          ("pause", "Pause", "The session stops."),
          ("play-again", "Play again", "The session goes on."),
          ("set-finished", "Set finished", "You reached the end of a set."))

PAGE = r"""<!doctype html>
<html lang="en">
<head>
<meta charset="utf-8">
<meta http-equiv="Content-Security-Policy" content="default-src 'none'; script-src 'unsafe-inline'; style-src 'unsafe-inline'; img-src data:; base-uri 'none'; form-action 'none'">
<meta name="viewport" content="width=device-width, initial-scale=1, viewport-fit=cover">
<meta name="color-scheme" content="dark">
<link rel="icon" href="data:,">
<title>Blyndfold sounds</title>
<style>
* { box-sizing: border-box; margin: 0 }
html { background: #0A0A0B; color: #C9CCD2; font: 1rem/1.4 -apple-system, system-ui, sans-serif; -webkit-text-size-adjust: 100% }
body { max-width: 560px; margin: auto; padding: 24px 20px calc(110px + env(safe-area-inset-bottom)) }
h1 { font-size: 2.1rem; line-height: 1.1; letter-spacing: -.045em; color: #FFF; margin-bottom: 10px }
h2 { font-size: 1.1rem; letter-spacing: -.02em; color: #FFF }
ul { margin: 12px 0 24px; padding-left: 20px }
section { background: #131417; border: 1px solid #2B2C30; border-radius: 20px; padding: 16px; margin-top: 10px }
section p { font-size: .94rem; color: #A4A8B2; margin: 2px 0 12px }
.row { display: grid; grid-template-columns: repeat(3, 1fr); gap: 8px }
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
<h1>Blyndfold sounds</h1>
<p>Tap a button to listen. A new tap stops the last sound.</p>
<ul>
<li>Now: the sounds in the app today.</li>
<li>New A: today refined, a soft mallet on a wooden bar.</li>
<li>New B: a soft felt piano.</li>
</ul>
<noscript><p>The buttons do not work in this preview. Open the page in Safari.</p></noscript>
<main></main>
<p id="problem" role="alert"></p>
<script>
"use strict";
const { sets, sounds, right, gap, audio } = /*DATA*/;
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

async function play(button, keys) {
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
    const buffers = await within(10, Promise.all(keys.map(unpack)));
    if (mine !== turn) return;
    const out = context.createGain(), start = context.currentTime + .05;
    out.connect(context.destination);
    playing.out = out;
    playing.sources = buffers.map((buffer, i) => {
      const s = context.createBufferSource();
      s.buffer = buffer;
      s.connect(out);
      s.start(start + i * gap);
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

function card(name, when, keys) {
  const box = document.createElement("section"), row = document.createElement("div");
  const h = document.createElement("h2"), p = document.createElement("p");
  h.textContent = name;
  p.textContent = when;
  row.className = "row";
  for (const [id, title] of Object.entries(sets)) {
    const b = document.createElement("button");
    b.type = "button";
    b.append(title, document.createElement("span"));
    b.setAttribute("aria-label", `${name}, ${title}`);
    mark(b, false);
    b.onclick = () => play(b, keys.map(k => `${id}/${k}`));
    row.append(b);
  }
  box.append(h, p, row);
  document.querySelector("main").append(box);
}

card("Five right in a row", "All five Right sounds, one after another.", right);
for (const [file, name, when] of sounds) card(name, when, [file]);
</script>
</body>
</html>
"""


def aac(path, folder):
    out = pathlib.Path(folder) / "sound.m4a"
    subprocess.run(["ffmpeg", "-v", "error", "-y", "-i", path, "-map_metadata", "-1", *AAC,
                    "-fflags", "+bitexact", "-flags:a", "+bitexact", "-movflags", "+faststart", out], check=True)
    return base64.b64encode(out.read_bytes()).decode()


def main():
    with tempfile.TemporaryDirectory() as folder:
        audio = {f"{key}/{name}": aac(where / f"{name}.wav", folder)
                 for key, (_, where) in SETS.items() for name, *_ in SOUNDS}
    data = dict(sets={k: title for k, (title, _) in SETS.items()}, sounds=SOUNDS, right=RIGHT, gap=GAP, audio=audio)
    page = PAGE.replace("/*DATA*/", json.dumps(data))
    assert len(page) < 10_000_000
    (HERE / "listen.html").write_text(page, encoding="utf-8")
    print(f"listen.html, {len(page) / 1e6:.2f} MB, {len(audio)} sounds")


if __name__ == "__main__":
    main()
