"""Cuts the notes in `samples/` from VSCO 2 CE recordings. Needs numpy and ffmpeg; only run it to change the samples.

    python3 prepare_samples.py <folder with the original .wav files> [sample names, e.g. trumpet timp_roll]

With names, only those samples are cut, so the others need not be in the folder.

Every note gets the same strike point and a softer strike: raw, they start up to 50 ms apart and jump out, then drop
15 dB in 0.3 s, which makes a chord stutter and jolt.
"""
import os
import subprocess
import sys
import wave

import numpy as np

RATE = 44100
OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "samples")
NAMES = ["C", "C#", "D", "D#", "E", "F", "F#", "G", "G#", "A", "A#", "B"]
# instrument: (file name, notes as named in the files, octaves from the name to the sound, seconds kept)
SOURCES = {
    "harp": ("KSHarp_{}_mf.wav", ("F4", "A4", "C5", "E5", "G5", "B5", "D6", "F6", "A6"), 0, 2.4),
    "marimba": ("Marimba_hit_Outrigger_{}_loud_01.wav", ("F3", "C4", "G4", "B4", "F5", "C6"), 1, 1.4),
    "glock": ("glock_medium_{}.wav", ("G4", "C5", "G5"), 1, 1.6),
    # Brass and timpani are for milestones only (README). Their files are named an octave under the sound.
    "trumpet": ("Sum_SHTrumpet_stac_{}_v2_rr1.wav", ("C3", "D#3", "F3", "G3", "A#3", "D4", "F4", "A4", "C5"), 1, 1.0),
    "trumpetsus": ("Sum_SHTrumpet_sus_{}_v3_rr1.wav", ("C3", "D#3", "G3", "A#3", "D4", "F4", "A4", "C5"), 1, 2.0),
    "horn": ("MOHorn_sus_{}_v3_1.wav", ("A#1", "F2", "A2", "C3"), 1, 2.4),
}
# Unpitched: (file name, seconds kept, filters). Taken as they are, only trimmed to the strike.
UNPITCHED = {
    "drum": ("bdrum_muted_mp_1.wav", 0.6, "highpass=f=70"),
    "cymbal": ("susp_hit_softmall_p.wav", 2.4, "highpass=f=250,lowpass=f=5000"),
    # Retuned by resampling: the hit to A3, the roll to E3. The roll is cut from its steady middle.
    "timp_hit": ("Timpani3_Hit_v4_rr2_Sum.wav", 2.6, "highpass=f=40,lowpass=f=6000,aresample=44100,asetrate=45851"),
    "timp_roll": ("Timpani3_Roll_v5_rr1_Sum.wav", 2.0,
                  "highpass=f=40,lowpass=f=6000,aresample=44100,atrim=start=4,asetrate=49542"),
}
STRIKE = int(0.006 * RATE)


def read(path, filters):
    raw = subprocess.run(
        ["ffmpeg", "-v", "error", "-i", path, "-af", filters, "-ac", "2", "-ar", str(RATE), "-f", "f32le", "-"],
        check=True, capture_output=True,
    ).stdout
    return np.frombuffer(raw, np.float32).reshape(-1, 2).astype(float)


def write(name, x):
    with wave.open(os.path.join(OUT, f"{name}.wav"), "wb") as w:
        w.setnchannels(2)
        w.setsampwidth(2)
        w.setframerate(RATE)
        w.writeframes((x * 0.6 / np.abs(x).max() * 32767).round().astype("<i2").tobytes())


def envelope(x, seconds):
    width = int(seconds * RATE)
    window = np.hanning(2 * width + 1)
    return np.sqrt(np.convolve((x**2).mean(1), window / window.sum(), "same")) + 1e-6


def prepare(path, nominal, seconds):
    x = read(path, "highpass=f=150")
    fast = envelope(x, 0.002)
    strike = int(np.argmax(fast > 0.5 * fast[: RATE // 2].max()))
    x = np.vstack([np.zeros((STRIKE, 2)), x])[strike : strike + int(seconds * RATE)]
    level = envelope(x, 0.012)
    body = np.median(level[int(0.08 * RATE) : int(0.25 * RATE)])
    x *= np.clip((body / level) ** 0.5, 0.3, 2.0)[:, None]
    x[:STRIKE] *= (0.5 - 0.5 * np.cos(np.linspace(0, np.pi, STRIKE)))[:, None]
    tail = len(x) // 3
    x[-tail:] *= (0.5 + 0.5 * np.cos(np.linspace(0, np.pi, tail)))[:, None]
    spectrum = np.abs(np.fft.rfft(x[1500:21500].mean(1) * np.hanning(20000), 1 << 19))
    freqs = np.fft.rfftfreq(1 << 19, 1 / RATE)
    near = (freqs > nominal * 0.96) & (freqs < nominal * 1.04)
    return freqs[near][spectrum[near].argmax()], x


def main():
    os.makedirs(OUT, exist_ok=True)
    only = set(sys.argv[2:])
    for instrument, (pattern, notes, octaves, seconds) in SOURCES.items():
        if only and instrument not in only:
            continue
        for note in notes:
            nominal = 440 * 2 ** ((NAMES.index(note[:-1]) + 12 * (int(note[-1]) + 1) - 69) / 12 + octaves)
            pitch, x = prepare(os.path.join(sys.argv[1], pattern.format(note)), nominal, seconds)
            write(f"{instrument}_{pitch:.1f}", x)
    for name, (file, seconds, filters) in UNPITCHED.items():
        if only and name not in only:
            continue
        x = read(os.path.join(sys.argv[1], file), filters)
        if name != "timp_roll":
            x = x[max(0, int(np.argmax(np.abs(x).max(1) > 0.1 * np.abs(x).max())) - 100) :]
        x = x[: int(seconds * RATE)].copy()
        x[:100] *= np.linspace(0, 1, 100)[:, None]
        tail = len(x) // 4
        x[-tail:] *= (0.5 + 0.5 * np.cos(np.linspace(0, np.pi, tail)))[:, None]
        write(name, x)


if __name__ == "__main__":
    main()
