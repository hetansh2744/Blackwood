"""make_voice_lines.py - generates the player's voice lines.

The voice is made with Kokoro (an open-source text-to-speech model, licence
Apache 2.0, so the audio it makes is ours to use anywhere, even commercially).
Voice: "am_onyx", in the "uneasy" style Hetansh picked (20 Dec 2026):
each phrase is spoken separately at its own speed with pauses between,
a real breath where the script says "BR", a slight tremble (vibrato) and a
little room echo.

The lines and their pacing live in data/voice/chapterN.json:
    "parts": [["The front door's locked.", 1.09, 0.43], ["BR", 0, 0.15], ...]
              [text or "BR",                speed, pause after (seconds)]

How to run (needs Python 3, ffmpeg, and about 350 MB of model files):
    pip install kokoro-onnx soundfile
    download kokoro-v1.0.onnx and voices-v1.0.bin from
      https://github.com/thewh1teagle/kokoro-onnx/releases/tag/model-files-v1.0
    python tools/voice/make_voice_lines.py data/voice/chapter1.json <folder with the 2 model files>
It writes one .ogg per line into assets/audio/voice/.
"""
import json, os, subprocess, sys, tempfile
import numpy as np, soundfile as sf
from kokoro_onnx import Kokoro

VOICE = "am_onyx"
SR = 24000
ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
BREATH = os.path.join(ROOT, "assets/audio/sfx/player/breath_catch.ogg")


def load_breath():
    raw = subprocess.run(["ffmpeg", "-v", "error", "-ss", "0.2", "-t", "1.0", "-i", BREATH,
                          "-ac", "1", "-ar", str(SR), "-f", "f32le", "-"], capture_output=True).stdout
    b = np.frombuffer(raw, dtype=np.float32).copy()
    n = len(b)
    fade = np.minimum(1, np.minimum(np.arange(n), n - np.arange(n)) / (0.08 * SR))
    return b * fade * 0.5


def main(lines_file, model_dir):
    kokoro = Kokoro(os.path.join(model_dir, "kokoro-v1.0.onnx"), os.path.join(model_dir, "voices-v1.0.bin"))
    breath = load_breath()
    out_dir = os.path.join(ROOT, "assets/audio/voice")
    os.makedirs(out_dir, exist_ok=True)
    for line in json.load(open(lines_file)):
        pieces = []
        for text, speed, pause in line.get("parts", [[line["text"], 1.0, 0]]):
            if text == "BR":
                pieces.append(breath)
            else:
                samples, _ = kokoro.create(text, voice=VOICE, speed=speed, lang="en-us")
                pieces.append(samples.astype(np.float32))
            pieces.append(np.zeros(int(SR * pause), dtype=np.float32))
        with tempfile.NamedTemporaryFile(suffix=".wav", delete=False) as tmp:
            sf.write(tmp.name, np.concatenate(pieces), SR)
        target = os.path.join(out_dir, line["id"] + ".ogg")
        subprocess.run(["ffmpeg", "-v", "error", "-y", "-i", tmp.name, "-af",
                        "vibrato=f=5:d=0.06,aecho=0.8:0.5:40|70:0.15|0.08,loudnorm=I=-18:TP=-2",
                        "-ar", "44100", "-ac", "1", "-c:a", "libvorbis", "-q:a", "5", target], check=True)
        os.remove(tmp.name)
        print("made", target)


if __name__ == "__main__":
    main(sys.argv[1], sys.argv[2])
