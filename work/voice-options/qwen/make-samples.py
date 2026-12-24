"""Voice samples with Qwen3-TTS VoiceDesign, on this Mac only (task 19). See LICENSES.md for the model and tools.

PY=~/Library/Caches/blyndfold-voice/qwen-venv/bin/python
$PY make-samples.py takes [voice ...]    raw takes into ~/Library/Caches/blyndfold-voice/qwen-takes, existing ones are kept
$PY make-samples.py pick                 trims the takes named in PICKED and saves them here, all equally loud
"""
import re, subprocess, sys, wave
from pathlib import Path

import numpy as np

HERE = Path(__file__).resolve().parent
TOOLS = Path.home() / "Library/Caches/blyndfold-voice"
TAKES = TOOLS / "qwen-takes"
RATE = 24000
LOUDNESS, PEAK_LIMIT = -19.0, -1.0   # LUFS and dBFS, as in the other samples

VOICES = {
    "warm": "A warm, friendly American woman in her early thirties with a soft, slightly low, natural voice. "
            "She speaks calmly and clearly, like a kind tutor sitting next to you, with natural intonation and a gentle smile. Unhurried pace.",
    "calm": "A calm, reassuring American man in his thirties with a smooth, warm, medium-low natural voice. "
            "He speaks clearly and relaxed, like a good podcast host talking to one listener, with natural intonation. Unhurried pace.",
    "lively": "A bright, playful young American woman in her twenties with a clear, natural, expressive voice. "
              "She sounds curious and encouraging, like a friend quizzing you, with lively intonation. Moderate pace, never shouting.",
}
LINES = [
    "What is the powerhouse of the cell? ... Nucleus. ... Mitochondria. ... Ribosome. ... Cell wall.",
    "True or false: The symbol for gold is spelled G, O.",
    "At room temperature, a pH below 7 is acidic.",
    "Which city did Julius Caesar rule from? ... Rome. ... Athens.",
    "You missed 3 last time. Nod for only those. Shake for the whole set.",
]
SEEDS = [1, 2, 3]
PICKED = {"warm": [2, 2, 3, 3, 2], "calm": [2, 2, 3, 2, 2], "lively": [3, 3, 1, 2, 3]}   # takes with nearly the same pitch, so it sounds like one person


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
        for number, text in enumerate(LINES, 1):
            for seed in SEEDS:
                path = TAKES / f"{name}-{number}-{seed}.wav"
                if path.exists():
                    continue
                mx.random.seed(seed)
                # max_tokens: 12.5 a second, so a take that never stops ends after 32 seconds
                parts = [np.array(r.audio) for r in model.generate_voice_design(text=text, instruct=VOICES[name], language="English", max_tokens=400)]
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
    for name, chosen in PICKED.items():
        assert len(chosen) == len(LINES)
        for number, take in enumerate(chosen, 1):
            path, sound = HERE / f"{name}-{number}.wav", trim(load(TAKES / f"{name}-{number}-{take}.wav"))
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
