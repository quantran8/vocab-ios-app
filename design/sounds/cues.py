"""Synthesizes the practice cues: click, correct, wrong, part done. Rules and usage: README.md."""
import array
import math
import os
import wave

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.abspath(os.path.join(HERE, "..", ".."))
SOUNDS_DIR = os.path.join(ROOT, "Syll", "Resources", "Sounds")

RATE = 44100
TAU = 2 * math.pi
SEMITONES = {"C": 0, "D": 2, "E": 4, "F": 5, "G": 7, "A": 9, "B": 11}


# Notes are written in G major and sound this many semitones higher, in A major.
TRANSPOSE = 2


def hz(note):
    return 440 * 2 ** ((SEMITONES[note[0]] + ("#" in note) + 12 * (int(note[-1]) + 1) + TRANSPOSE - 69) / 12)


def smooth(x):
    x = min(1.0, max(0.0, x))
    return x * x * (3 - 2 * x)


class Clip:
    def __init__(self, duration):
        self.dry = [0.0] * int(duration * RATE)
        self.room = 0.12

    def mallet(self, at, note, level=1.0, ring=0.2, attack=0.003):
        """A small, bright wooden bar: nearly a pure tone, a short knock, and a clear octave above for sparkle."""
        f = hz(note)
        ring *= (523 / f) ** 0.4
        partials = ((1.0, 1.0, ring), (0.5, 0.05, ring), (2.0, 0.2, ring * 0.6), (3.93, 0.1, 0.02))
        start = int(at * RATE)
        for i in range(start, min(len(self.dry), start + int(ring * 9 * RATE))):
            t = (i - start) / RATE
            value = sum(a * math.sin(TAU * f * m * t) * math.exp(-t / d) for m, a, d in partials if f * m < 9000)
            self.dry[i] += level * smooth(t / attack) * value

    def render(self, peak_db):
        mixed = lowpass([d + self.room * w for d, w in zip(self.dry, reverb(self.dry))], 12000)
        factor = 32767 * 10 ** (peak_db / 20) / max(abs(x) for x in mixed)
        fade = int(len(mixed) * 0.25)
        for i in range(min(fade, int(0.25 * RATE))):
            mixed[-1 - i] *= smooth(i / min(fade, int(0.25 * RATE)))
        return array.array("h", (round(x * factor) for x in mixed))


def lowpass(samples, cutoff):
    k = 1 - math.exp(-TAU * cutoff / RATE)
    y = 0.0
    out = []
    for x in samples:
        y += k * (x - y)
        out.append(y)
    return out


def reverb(samples):
    """A small, dark room (Schroeder: damped combs, then all-passes)."""
    out = [0.0] * len(samples)
    for delay in (1307, 1499, 1693, 1871):
        line, pos, damped = [0.0] * delay, 0, 0.0
        for i, x in enumerate(samples):
            y = line[pos]
            damped += 0.35 * (y - damped)
            line[pos] = x + 0.76 * damped
            pos = (pos + 1) % delay
            out[i] += 0.5 * y
    for delay in (241, 83):
        line, pos = [0.0] * delay, 0
        for i, x in enumerate(out):
            y = line[pos]
            line[pos] = x + 0.6 * y
            out[i] = y - 0.6 * line[pos]
            pos = (pos + 1) % delay
    return out


def click(c):
    c.room = 0
    c.mallet(0, "D6", 0.6, 0.016)
    c.mallet(0, "D5", 0.3, 0.016)


def correct(c):
    c.mallet(0, "D6", 0.8, 0.13)
    c.mallet(0.12, "G6", 1.0, 0.16)
    c.mallet(0.12, "B5", 0.18, 0.16)


def wrong(c):
    c.mallet(0, "G5", 0.9, 0.1, attack=0.005)
    c.mallet(0.12, "D#5", 1.0, 0.11, attack=0.005)


def part_done(c):
    """A quick climb that stops on the note `correct` starts from: one part done, the session goes on."""
    c.mallet(0, "G5", 0.7, 0.1)
    c.mallet(0.08, "B5", 0.8, 0.1)
    c.mallet(0.16, "D6", 1.0, 0.15)


# file name: (build, duration in seconds, peak in dBFS).
CUES = {
    "click2": (click, 0.12, -8),
    "vocab_correct": (correct, 0.9, -7),
    "vocab_wrong": (wrong, 0.8, -9.5),
    "part_done": (part_done, 0.8, -10.5),
}


def main():
    for name, (build, duration, peak_db) in CUES.items():
        clip = Clip(duration)
        build(clip)
        path = os.path.join(SOUNDS_DIR, f"{name}.wav")
        with wave.open(path, "wb") as w:
            w.setnchannels(1)
            w.setsampwidth(2)
            w.setframerate(RATE)
            w.writeframes(clip.render(peak_db).tobytes())
        print(os.path.relpath(path, ROOT))


if __name__ == "__main__":
    main()
