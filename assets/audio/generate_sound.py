"""Rebuild original music and sound effects with NumPy, SciPy, and FFmpeg."""

from pathlib import Path
import subprocess
import wave

import numpy as np
from scipy.signal import butter, sosfilt


DEST = Path(__file__).resolve().parent
RATE = 24000
RANDOM = np.random.default_rng(143)


def time(seconds):
    return np.arange(round(seconds * RATE)) / RATE


def frequency(note):
    return 440 * 2 ** ((note - 69) / 12)


def clip_envelope(t, attack, decay):
    return np.minimum(1, t / attack) * np.exp(-t / decay)


def noise(t, low, high):
    source = RANDOM.standard_normal(t.size)
    return sosfilt(butter(2, [low, high], btype="bandpass", fs=RATE, output="sos"), source)


def wave_at(t, hz):
    return np.sin(2 * np.pi * hz * t)


def sweep(t, start, end):
    rate = (end - start) / max(t[-1], 1 / RATE)
    return np.sin(2 * np.pi * (start * t + rate * t * t / 2))


def bell(t, root, decay=0.43):
    return clip_envelope(t, 0.012, decay) * (
        wave_at(t, root) + 0.26 * wave_at(t, 2.01 * root) * np.exp(-5 * t)
        + 0.12 * wave_at(t, 3.002 * root) * np.exp(-9 * t)
    )


def pad(t, root):
    attack = np.minimum(1, t / 0.53)
    off = np.minimum(1, t[::-1] / 0.65)
    return attack * off * (
        0.62 * wave_at(t, root) + 0.21 * wave_at(t, root * 1.003)
        + 0.12 * wave_at(t, root * 2.003) + 0.05 * wave_at(t, root * 3)
    )


def place(destination, source, seconds, pan=0):
    tick = round(seconds * RATE)
    samples = (np.arange(source.size) + tick) % len(destination)
    if destination.ndim == 1:
        destination[samples] += source
    else:
        angle = (pan + 1.0) * np.pi / 4.0
        destination[samples, 0] += source * np.cos(angle)
        destination[samples, 1] += source * np.sin(angle)


def pcm(audio, level):
    stereo = audio.ndim == 2
    normalized = audio * (level / max(0.001, np.max(np.abs(audio))))
    if not stereo:
        normalized *= np.minimum(1, time(len(audio) / RATE)[::-1] / 0.016)
    return np.round(np.clip(normalized, -1, 1) * 32767).astype("<i2")


def wav(name, audio):
    with wave.open(str(DEST / "sfx" / f"{name}.wav"), "wb") as data:
        data.setnchannels(1)
        data.setsampwidth(2)
        data.setframerate(RATE)
        data.writeframes(pcm(audio, 0.78).tobytes())


def ogg(name, audio):
    subprocess.run(
        ["ffmpeg", "-v", "error", "-y", "-f", "s16le", "-ar", str(RATE), "-ac", "2",
         "-i", "pipe:0", "-c:a", "libvorbis", "-q:a", "4", str(DEST / "music" / f"{name}.ogg")],
        input=pcm(audio, 0.67).tobytes(),
        check=True,
    )


def music():
    arrangements = {
        "depths": (82, [(38, 53, 57, 60), (34, 50, 57, 60), (41, 53, 55, 60), (36, 52, 55, 58)],
                   [(0, 69), (1.5, 64), (2.25, 65), (3.1, 72)], 0.36),
        "instability": (96, [(38, 53, 56, 60), (38, 50, 55, 58), (34, 53, 57, 61), (37, 52, 57, 62)],
                        [(0, 65), (1.5, 68), (2.5, 60)], 0.60),
        "workshop": (104, [(38, 53, 57, 62), (34, 53, 57, 60), (41, 53, 57, 64), (36, 52, 55, 62)],
                     [(0, 74), (0.5, 69), (1.5, 76), (2.0, 72), (3.0, 65)], 0.42),
        "first_oil": (110, [(38, 54, 57, 62), (31, 55, 59, 62), (33, 52, 57, 61), (35, 54, 57, 62)],
                      [(0, 74), (1, 78), (1.5, 76), (2.5, 81), (3.25, 78)], 0.53),
        "emergency": (120, [(37, 52, 55, 62), (34, 50, 55, 61), (37, 50, 56, 62), (36, 51, 55, 61)],
                      [(0, 67), (0.75, 74), (2.5, 65), (3.5, 62)], 0.64),
    }
    for name, (tempo, chords, melody, urgency) in arrangements.items():
        beat = 60 / tempo
        audio = np.zeros((round(16 * beat * RATE), 2))
        for i, chord in enumerate(chords):
            bar = i * 4 * beat
            for index, note in enumerate(chord):
                position = (-0.55, -0.22, 0.26, 0.5)[index]
                place(audio, pad(time(5.0 * beat), frequency(note)) * 0.13, bar - 0.50 * beat, position)
            for pulse in range(4):
                offset = bar + pulse * beat
                t = time(0.5 * beat)
                thump = clip_envelope(t, 0.008, 0.11) * sweep(t, 75, 43)
                place(audio, thump * (0.19 if pulse % 2 else 0.27) * urgency, offset)
                t = time(0.23 * beat)
                tick = clip_envelope(t, 0.005, 0.045) * noise(t, 1300, 4700)
                place(audio, tick * 0.064 * urgency, offset + 0.5 * beat, -0.32)
            transposition = (0, -2, 0, -5)[i] if name != "first_oil" else (0, -2, 2, -2)[i]
            for index, (offset, note) in enumerate(melody):
                t = time(1.1)
                tone = bell(t, frequency(note + transposition), 0.33) * (0.10 if index % 2 else 0.15)
                pan = -0.35 if index % 2 else 0.28
                place(audio, tone, bar + offset * beat, pan)
                place(audio, tone * 0.23, bar + offset * beat + 0.34 * beat, -pan)
                place(audio, tone * 0.12, bar + offset * beat + 0.66 * beat, 0.55 * pan)
        ogg(name, audio)


def effect_fanfare(notes, duration, interval, short=False):
    audio = np.zeros(time(duration).size)
    for i, note in enumerate(notes):
        size = max(0.1, duration - i * interval - 0.015)
        sound = bell(time(size), frequency(note), 0.16 if short else 0.40)
        place(audio, sound * (0.8 if i % 2 else 1.0), i * interval)
    return audio


def effects():
    wav("correct", effect_fanfare([76, 83], 0.53, 0.11, True))
    wav("incorrect", effect_fanfare([62, 59], 0.43, 0.1, True))
    wav("achievement", effect_fanfare([76, 81, 85, 88], 1.0, 0.11))
    wav("celebration", effect_fanfare([69, 73, 76, 81, 85, 88], 2.05, 0.14))

    t = time(0.65)
    crack = noise(t, 190, 5300) * clip_envelope(t, 0.002, 0.09)
    crack += sweep(t, 132, 38) * clip_envelope(t, 0.004, 0.24) * 0.72
    place(crack, noise(time(0.24), 110, 3000) * clip_envelope(time(0.24), 0.003, 0.06) * 0.70, 0.21)
    wav("rock_crack", crack)

    t = time(1.16)
    fall = sweep(t, 90, 39) * clip_envelope(t, 0.09, 0.38) * 0.69
    for i in range(8):
        local = time(0.27)
        debris = noise(local, 145, 2500) * clip_envelope(local, 0.002, 0.06)
        place(fall, debris * (0.63 - i * 0.055), i * 0.108)
    wav("rock_fall", fall)

    t = time(1.45)
    casing = noise(t, 350, 2700) * clip_envelope(t, 0.20, 0.9) * 0.40
    casing += sweep(t, 142, 113) * clip_envelope(t, 0.15, 0.66) * 0.33
    local = time(0.56)
    place(casing, bell(local, 220, 0.21) * 0.86, 0.77)
    wav("casing", casing)

    t = time(1.6)
    cement = noise(t, 95, 850) * clip_envelope(t, 0.18, 0.74) * (0.82 + wave_at(t, 5) * 0.18)
    cement += sweep(t, 64, 48) * clip_envelope(t, 0.055, 0.57) * 0.29
    wav("cement", cement)

    t = time(0.69)
    pulse = noise(t, 450, 5200) * clip_envelope(t, 0.010, 0.12)
    pulse += sweep(t, 229, 73) * clip_envelope(t, 0.006, 0.16) * 0.71
    wav("perforation", pulse)

    t = time(1.54)
    oil = noise(t, 65, 490) * clip_envelope(t, 0.24, 0.70) * (0.66 + 0.34 * wave_at(t, 7))
    oil += sweep(t, 84, 135) * clip_envelope(t, 0.26, 0.56) * 0.28
    wav("moving_oil", oil)

    t = time(1.15)
    water = noise(t, 310, 3400) * clip_envelope(t, 0.19, 0.48) * 0.62
    for i in range(4):
        local = time(0.22)
        glug = sweep(local, 285 + i * 54, 513 + i * 70) * clip_envelope(local, 0.016, 0.085)
        place(water, glug * 0.23, 0.13 + i * 0.16)
    wav("moving_water", water)

    t = time(1.19)
    sand = noise(t, 1600, 7100) * clip_envelope(t, 0.13, 0.56) * (0.55 + 0.45 * wave_at(t, 24))
    wav("moving_sand", sand)

    t = time(0.88)
    screen = noise(t, 510, 5500) * clip_envelope(t, 0.072, 0.26) * 0.45
    place(screen, bell(time(0.54), 322, 0.2) * 0.60, 0.25)
    wav("screen", screen)

    t = time(0.65)
    packer = noise(t, 105, 1300) * clip_envelope(t, 0.04, 0.19) * 0.62
    packer += sweep(t, 144, 71) * clip_envelope(t, 0.01, 0.17) * 0.74
    wav("packer", packer)

    t = time(0.59)
    metal = bell(t, 324, 0.19) + bell(t, 466, 0.12) * 0.31
    wav("metal", metal)

    for key, bounds in {"valve_open": (165, 317), "valve_close": (291, 75)}.items():
        t = time(0.48)
        valve = sweep(t, *bounds) * clip_envelope(t, 0.018, 0.15) * 0.54
        valve += noise(t, 660, 5100) * clip_envelope(t, 0.002, 0.045) * 0.65
        local = time(0.17)
        place(valve, bell(local, bounds[1] * 2, 0.045) * 0.3, 0.27)
        wav(key, valve)

    t = time(0.8)
    hydraulic = noise(t, 510, 5100) * clip_envelope(t, 0.07, 0.26) * 0.69
    hydraulic += sweep(t, 140, 48) * clip_envelope(t, 0.09, 0.20) * 0.47
    wav("hydraulic", hydraulic)

    alarm = np.zeros(time(2.36).size)
    for i in range(4):
        t = time(0.44)
        pulse = sweep(t, 482, 680) + 0.21 * sweep(t, 964, 1360)
        place(alarm, pulse * clip_envelope(t, 0.04, 0.63) * np.minimum(1, t[::-1] / 0.06), i * 0.56)
    wav("alarm", alarm)


if __name__ == "__main__":
    (DEST / "music").mkdir(exist_ok=True)
    (DEST / "sfx").mkdir(exist_ok=True)
    music()
    effects()
