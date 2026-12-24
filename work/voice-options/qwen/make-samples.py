"""Voice samples with Qwen3-TTS VoiceDesign, on this Mac only (task 19). See LICENSES.md for the model and tools.

PY=~/Library/Caches/blyndfold-voice/qwen-venv/bin/python
$PY make-samples.py takes [voice ...]    raw takes into ~/Library/Caches/blyndfold-voice/qwen-takes, existing ones are kept
$PY make-samples.py pick                 trims the takes named in PICKED and saves them here, all equally loud

round-1 holds the first three voices. The script that made them is in commit 5483b84.
"""
import re, subprocess, sys, wave
from pathlib import Path

import numpy as np

HERE = Path(__file__).resolve().parent
TOOLS = Path.home() / "Library/Caches/blyndfold-voice"
TAKES = TOOLS / "qwen-takes"
RATE = 24000
LOUDNESS, PEAK_LIMIT = -19.0, -1.0   # LUFS and dBFS, as in the other samples

CLEAR = "Clean studio recording, no background noise. Every word is fully pronounced, with crisp consonants. Steady, unhurried pace with short pauses."
VOICES = {   # round 2, after Vince's feedback: between calm and lively, closer to calm
    "ava": "An American woman around thirty with a natural, smooth, medium-pitched voice. Relaxed but awake and friendly, lightly upbeat, "
           "with expressive, varied intonation, like a favourite teacher who enjoys the subject. " + CLEAR,
    "nora": "An American woman in her mid thirties with a clear, rounded, slightly low voice. Warm and engaged, a gentle smile in the voice, "
            "natural rises and falls, like the host of a good science podcast. " + CLEAR,
    "leo": "An American man around thirty with a natural, smooth, medium-pitched voice. Relaxed but awake and friendly, lightly upbeat, "
           "with expressive, varied intonation, like a favourite teacher who enjoys the subject. " + CLEAR,
    "sam": "An American man in his mid thirties with a clear, rounded, warm voice. Engaged and encouraging, a gentle smile in the voice, "
           "natural rises and falls, like the host of a good science podcast. " + CLEAR,
}
# The whole script in one take, so the voice cannot change from line to line.
SCRIPT = """What is the powerhouse of the cell? ... Nucleus. ... Mitochondria. ... Ribosome. ... Cell wall.

True or false: The symbol for gold is spelled G, O.

At room temperature, a pH below 7 is acidic.

Which city did Julius Caesar rule from? ... Rome. ... Athens.

You missed 3 last time. Nod for only those. Shake for the whole set."""
SEEDS = [1, 2, 3]
PICKED = {"nora": 2, "sam": 2, "ava": 2, "leo": 2}   # steady pitch from start to end and the quietest pauses

def save(path, sound):
    path.parent.mkdir(parents=True, exist_ok=True)
    with wave.open(str(path), "wb") as file:
        file.setnchannels(1); file.setsampwidth(2); file.setframerate(RATE)
        file.writeframes((np.clip(sound, -1, 1) * 32767).round().astype("<i2").tobytes())


def load(path):
    with wave.open(str(path)) as file:
        return np.frombuffer(file.readframes(file.getnframes()), "<i2").astype(np.float32) / 32768


def takes(names):
    import mlx.core as mx
    from mlx_audio.tts.utils import load_model
    model = load_model(TOOLS / "qwen-design")
    assert model.sample_rate == RATE
    for name in names:
        for seed in SEEDS:
            path = TAKES / f"{name}-{seed}.wav"
            if path.exists():
                continue
            mx.random.seed(seed)
            # max_tokens: 12.5 a second, so a take that never stops ends after 64 seconds
            parts = [np.array(r.audio) for r in model.generate_voice_design(text=SCRIPT, instruct=VOICES[name], language="English", max_tokens=800)]
            save(path, np.concatenate(parts))
            print(f"{path.name}  {sum(map(len, parts)) / RATE:.1f} s  peak memory {mx.get_peak_memory() / 1e9:.1f} GB", flush=True)
            mx.clear_cache()


def trim(sound, edge=0.03, fade=0.008):
    step = RATE // 100
    level = np.array([np.sqrt(np.mean(sound[i:i + step] ** 2)) for i in range(0, len(sound) - step + 1, step)])
    loud = np.flatnonzero(level > level.max() * 0.006)   # 44 dB under the loudest moment
    sound = sound[max(0, loud[0] * step - int(edge * RATE)):(loud[-1] + 1) * step + int(edge * RATE)].copy()
    ramp = np.linspace(0, 1, int(fade * RATE))
    sound[:len(ramp)] *= ramp
    sound[-len(ramp):] *= ramp[::-1]
    return sound


def loudness(path):
    text = subprocess.run(["ffmpeg", "-hide_banner", "-nostats", "-i", path, "-af", "apad=pad_dur=0.4,ebur128=peak=true", "-f", "null", "-"],
                          capture_output=True, text=True, check=True).stderr
    summary = text[text.rindex("Summary:"):]
    return float(re.search(r"I:\s+(-?[\d.]+) LUFS", summary)[1]), float(re.search(r"Peak:\s+(-?[\d.]+) dBFS", summary)[1])


def pick():
    made = []
    for name, take in PICKED.items():
        path, sound = HERE / f"{name}.wav", trim(load(TAKES / f"{name}-{take}.wav"))
        save(path, sound)
        made.append((path, sound, *loudness(path)))
    shared = min(LOUDNESS, *(PEAK_LIMIT - peak + lufs for _, _, lufs, peak in made))
    for path, sound, lufs, _ in made:
        save(path, sound * 10 ** ((shared - lufs) / 20))
        print(path.name, f"{len(sound) / RATE:.2f} s", *loudness(path))


if __name__ == "__main__":
    if sys.argv[1:2] == ["takes"]:
        takes(sys.argv[2:] or list(VOICES))
    elif sys.argv[1:] == ["pick"]:
        pick()
    else:
        raise SystemExit(__doc__)
