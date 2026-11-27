"""Render the original Oily dialogue from local Piper models with FFmpeg.

Run this script with Piper 1.8+ installed and pass a folder containing both
model files and their .onnx.json sidecars. The game loads the rendered audio.
"""

from pathlib import Path
import re
import subprocess
import sys
import tempfile
import wave

from piper import PiperVoice, SynthesisConfig


ROOT = Path(__file__).resolve().parents[2]
DIALOGUE = ROOT / "scripts/gameplay/stages.gd"
MODELS = {
    "en": "en_US-joe-medium.onnx",
    "ar": "ar_JO-kareem-medium.onnx",
}
PITCH = (1.24, 1.25, 1.17, 1.23, 1.22, 1.19, 1.18, 1.17, 1.25, 1.20, 1.27)
PACE = (0.99, 0.92, 1.03, 0.98, 1.03, 0.98, 1.03, 1.01, 0.95, 0.92, 0.96)


def render(models_dir: Path) -> None:
    lines = re.findall(r'"dialogue": "(.+?)",', DIALOGUE.read_text(encoding="utf-8"))
    if len(lines) != 22:
        raise RuntimeError("Expected eleven lines for each locale in stages.gd")
    for locale_index, (locale, model) in enumerate(MODELS.items()):
        voice = PiperVoice.load(models_dir / model)
        target = ROOT / "assets/audio/voices" / locale
        target.mkdir(parents=True, exist_ok=True)
        for i, line in enumerate(lines[locale_index * 11 : (locale_index + 1) * 11]):
            with tempfile.TemporaryDirectory() as temp:
                original = Path(temp) / "line.wav"
                pitch = PITCH[i] - (0.04 if locale == "ar" else 0.0)
                config = SynthesisConfig(
                    length_scale=PACE[i], noise_scale=0.42, noise_w_scale=0.37
                )
                with wave.open(str(original), "wb") as output:
                    voice.synthesize_wav(line, output, syn_config=config)
                subprocess.run(
                    [
                        "ffmpeg", "-v", "error", "-y", "-i", str(original),
                        "-af", f"rubberband=pitch={pitch}:transients=crisp,highpass=f=110,acompressor=threshold=0.12:ratio=2:attack=12:release=80,volume=0.74",
                        "-ac", "1", "-ar", "24000", "-c:a", "libvorbis", "-q:a", "3",
                        str(target / f"{i + 1:02}.ogg"),
                    ],
                    check=True,
                )
                print(f"Rendered {locale}/{i + 1:02}.ogg", flush=True)


if __name__ == "__main__":
    render(Path(sys.argv[1]))
