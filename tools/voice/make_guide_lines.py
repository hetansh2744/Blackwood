"""make_guide_lines.py - makes the guide's voice lines (the caretaker).

The voice comes from Kokoro, an open-source text-to-speech model (licence
Apache 2.0, so the audio it makes is ours to use anywhere, also commercially).
Voice: "bm_lewis" with a little "bm_george". Hetansh picked it on 27 Dec 2026:
the deepest version, with a clear British accent.

The words are in data/voice/guide.json. Every sentence of a line has a "mood"
(see MOODS below), which sets how fast, loud and deep it is said.

How to run (needs Python 3, ffmpeg and about 350 MB of model files):
    pip install kokoro-onnx soundfile praat-parselmouth
    download kokoro-v1.0.onnx and voices-v1.0.bin from
      https://github.com/thewh1teagle/kokoro-onnx/releases/tag/model-files-v1.0
    python tools/voice/make_guide_lines.py <folder with the 2 files> [line ids...]
It writes assets/audio/voice/<id>.ogg. Without ids it makes every line.
"""
import json, os, re, subprocess, sys, tempfile
import numpy as np, soundfile as sf, parselmouth
from parselmouth.praat import call
from kokoro_onnx import Kokoro
from kokoro_onnx.tokenizer import Tokenizer

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
SR = 24000
PITCH = 0.71      # how deep: 1.0 = the voice as it comes
MELODY = 1.6      # how much the voice rises, 1.0 = as it comes
CHEST = 0.90      # smaller = a bigger, older-sounding man

# mood: (speed, loudness in dB, pitch, pause after the sentence in seconds)
MOODS = {
    "calm":    (0.93,  0.0, 1.00, 0.55),
    "firm":    (1.02,  1.0, 1.00, 0.50),
    "soft":    (0.86, -2.0, 0.98, 0.70),
    "warm":    (0.90, -1.0, 1.05, 0.60),
    "slow":    (0.78, -2.0, 0.95, 0.80),
    "whisper": (0.88, -3.0, 0.94, 0.65),
}

# Kokoro reads sounds, not letters. These turn the plain British ones into the
# ones it says best, and make the "aah" in "glasshouse" long.
SOUNDS = [("ɡlˈas", "ɡlˈɑːs"), ("lˈast", "lˈɑːst"), ("lˈastɹ", "lˈɑːstɹ"), ("eɪ", "A"), ("aɪ", "I"), ("aʊ", "W"),
          ("əʊ", "Q"), ("ɔɪ", "Y"), ("tʃ", "ʧ"), ("dʒ", "ʤ")]


def sounds_of(text, tokenizer):
    result = tokenizer.phonemize(text, lang="en-gb")
    for old, new in SOUNDS:
        result = result.replace(old, new)
    return result


def deepen(samples, pitch):
    sound = parselmouth.Sound(samples.astype(np.float64), SR)
    sound = call(sound, "Change gender", 50, 220, CHEST, 0, 1, 1)
    middle = call(sound.to_pitch(0.01, 50, 220), "Get quantile", 0, 0, 0.5, "Hertz")
    if not np.isfinite(middle):
        return sound.values[0]
    work = call(sound, "To Manipulation", 0.01, 50, 220)
    tier = call(work, "Extract pitch tier")
    call(tier, "Formula", f"{middle * pitch} * (if self > {middle} then min(1.9, (self/{middle})^{MELODY}) else max(0.72, self/{middle}) fi)")
    call([work, tier], "Replace pitch tier")
    return call(work, "Get resynthesis (overlap-add)").values[0]


def main(model_dir, wanted):
    kokoro = Kokoro(os.path.join(model_dir, "kokoro-v1.0.onnx"), os.path.join(model_dir, "voices-v1.0.bin"))
    tokenizer = Tokenizer()
    voice = (0.85 * kokoro.get_voice_style("bm_lewis") + 0.15 * kokoro.get_voice_style("bm_george")).astype(np.float32)
    out_dir = os.path.join(ROOT, "assets/audio/voice")
    os.makedirs(out_dir, exist_ok=True)
    for line in json.load(open(os.path.join(ROOT, "data/voice/guide.json"), encoding="utf-8")):
        if wanted and line["id"] not in wanted:
            continue
        sentences = re.split(r"(?<=[.!?])\s+", line["text"])
        assert len(sentences) == len(line["mood"]), "One mood per sentence: " + line["id"]
        pieces = [np.zeros(int(SR * 0.05))]
        for i, (sentence, mood) in enumerate(zip(sentences, line["mood"])):
            speed, loudness, pitch, pause = MOODS[mood]
            samples, _ = kokoro.create(sounds_of(sentence, tokenizer), voice=voice, speed=speed, is_phonemes=True)
            samples = deepen(samples, PITCH * pitch)
            samples = samples / np.sqrt((samples ** 2).mean()) * 0.08 * 10 ** (loudness / 20)
            pieces += [samples, np.zeros(int(SR * (pause if i < len(sentences) - 1 else 0.15)))]
        with tempfile.NamedTemporaryFile(suffix=".wav") as raw:
            sf.write(raw.name, np.concatenate(pieces), SR)
            subprocess.run(["ffmpeg", "-y", "-v", "error", "-i", raw.name, "-af",
                "highpass=f=50,equalizer=f=130:t=q:w=1:g=2,equalizer=f=3000:t=q:w=1:g=2.5,"
                "acompressor=threshold=-18dB:ratio=1.8:attack=10:release=150,volume=3dB,alimiter=limit=0.8:level=false",
                "-ar", "44100", "-c:a", "libvorbis", "-q:a", "4", os.path.join(out_dir, line["id"] + ".ogg")], check=True)
        print(line["id"], "%.1f s" % (sum(map(len, pieces)) / SR), flush=True)


if __name__ == "__main__":
    main(sys.argv[1], sys.argv[2:])
