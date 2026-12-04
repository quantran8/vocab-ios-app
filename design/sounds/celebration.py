"""Builds one soundtrack per celebration variant, scored to the frames of `CelebrateV2` in `syllie.riv`. Needs numpy.

Rules and usage: README.md. Frames are 60 fps, counted from the start of the animation.
"""
import glob
import os
import wave

import numpy as np

HERE = os.path.dirname(os.path.abspath(__file__))
SOUNDS_DIR = os.path.join(HERE, "..", "..", "Syll", "Resources", "Sounds")
RATE = 44100
# Pure intervals above A, so chords don't beat.
RATIOS = {"A": 1, "B": 9 / 8, "C#": 5 / 4, "D": 4 / 3, "E": 3 / 2, "F#": 5 / 3, "G#": 15 / 8}


def hz(note):
    name, octave = note[:-1], int(note[-1])
    return 440 * RATIOS[name] * 2 ** (octave - 4 - (name not in "AB"))


def load(path):
    with wave.open(path) as w:
        return np.frombuffer(w.readframes(w.getnframes()), "<i2").reshape(-1, 2) / 32768


def load_instrument(name):
    notes = []
    for path in sorted(glob.glob(os.path.join(HERE, "samples", f"{name}_*.wav"))):
        x = load(path)
        notes.append((float(path[path.rindex("_") + 1 : -4]), x * 0.2 / np.sqrt((x[: int(0.3 * RATE)] ** 2).mean())))
    return notes


INSTRUMENTS = {name: load_instrument(name) for name in ("harp", "marimba", "glock")}
HITS = {name: load(os.path.join(HERE, "samples", f"{name}.wav")) for name in ("drum", "cymbal", "swell")}


class Score:
    """Times are frames. `pan` is −1 (left) to 1 (right), following Syllie across the screen."""

    def __init__(self, seconds, seed):
        self.mix = np.zeros((int(seconds * RATE), 2))
        self.random = np.random.default_rng(seed)

    def add(self, frame, x, level, pan=0.0):
        start = int(frame / 60 * RATE)
        x = x[: len(self.mix) - start]
        angle = (pan * 0.7 + 1) * np.pi / 4
        self.mix[start : start + len(x)] += level * x * np.array([np.cos(angle), np.sin(angle)]) * np.sqrt(2)

    def play(self, instrument, frame, note, level, ring=0.3, pan=0.0):
        f = hz(note)
        recorded, x = min(INSTRUMENTS[instrument], key=lambda sample: abs(np.log(sample[0] / f)))
        at = np.arange(0, len(x) - 1, f / recorded)
        y = np.stack([np.interp(at, np.arange(len(x)), x[:, c]) for c in (0, 1)], 1)
        y *= np.exp(-np.maximum(0, np.arange(len(y)) / RATE - ring) / 0.12)[:, None]
        self.add(frame, y, level, pan)

    def pluck(self, frame, note, level, ring=0.3, pan=0.0):
        self.play("harp", frame, note, level, ring, pan)
        self.play("marimba", frame, note, 0.5 * level, ring, pan)

    def air(self, first, last, level, low=450, high=1100, peak=0.5, pan=(0, 0)):
        """Soft wind for a fast move: noise kept to a narrow band, rising from `low` to `high` and back with the speed."""
        n = int((last - first) / 60 * RATE)
        x = np.linspace(0, 1, n)
        swell = np.where(x < peak, x / peak, (1 - x) / (1 - peak))
        swell = np.sin(swell * np.pi / 2) ** 2
        freqs = np.fft.rfftfreq(n, 1 / RATE)
        bands = np.geomspace(low, high, 5)
        out = np.zeros(n)
        for i, centre in enumerate(bands):
            noise = np.fft.rfft(self.random.standard_normal(n))
            shape = np.exp(-0.5 * (np.log(np.maximum(freqs, 1) / centre) / 0.22) ** 2)
            band = np.fft.irfft(noise * shape, n)
            out += band / band.std() * np.exp(-0.5 * ((swell * 4 - i) / 0.8) ** 2)
        angle = (np.linspace(*pan, n) * 0.7 + 1) * np.pi / 4
        self.add(first, np.stack([np.cos(angle), np.sin(angle)], 1) * (out * swell)[:, None], 0.05 * level)

    def swell(self, frame, seconds, level):
        """A cymbal roll that grows until `frame`."""
        x = HITS["swell"][-int(seconds * RATE) :] * np.linspace(0, 1, int(seconds * RATE))[:, None] ** 1.5
        self.add(frame - seconds * 60, x, level)

    def thump(self, frame, note, level, pan=0.0):
        """Syllie touching the ground: a soft drum with a low wooden note."""
        self.add(frame, HITS["drum"], 0.5 * level, pan)
        self.play("marimba", frame, note, level, 0.15, pan)

    def burst(self, frame, size=1.0):
        """The one big moment: the colours burst out, so the home chord, the drum and the cymbal all strike here."""
        # Clearly the loudest, but close enough to the moves that it doesn't make anyone jump.
        size *= 0.68
        self.add(frame, HITS["drum"], 0.9 * size)
        self.add(frame, HITS["cymbal"], 0.35 * size)
        chord = ("A4", "E5", "A5", "C#6", "E6", "A6")
        for i, (note, level) in enumerate(zip(chord, (0.5, 0.65, 0.85, 1.0, 1.0, 0.6))):
            self.pluck(frame + 0.45 * i, note, size * level, ring=0.9, pan=(-1) ** i * 0.25)

    def confetti(self, first, last, count, level):
        """Particles drifting down: sparse bells, dense at the burst and dying away with the colours."""
        notes = ("E6", "C#6", "A5", "B5", "F#6", "E6", "A6", "C#6")
        for i in range(count):
            x = (i / count) ** 1.6
            frame = first + (last - first) * x + self.random.uniform(0, 2)
            self.play("glock", frame, notes[(i * 3) % len(notes)], level * (1 - 0.8 * x), 0.35, self.random.uniform(-0.9, 0.9))

    def run(self, frames, notes, start, end, ring=0.2, pan=(0, 0)):
        for i, (frame, note) in enumerate(zip(frames, notes)):
            x = i / max(1, len(notes) - 1)
            self.pluck(frame, note, start + (end - start) * x, ring, pan[0] + (pan[1] - pan[0]) * x)

    def render(self, loudness):
        n = len(self.mix)
        t = np.arange(int(1.1 * RATE)) / RATE
        wet = np.zeros_like(self.mix)
        for c in (0, 1):
            # A small bright hall: smooth noise that fades in 1 s, its highs first.
            noise = self.random.standard_normal(len(t))
            tail = sum(np.fft.irfft(np.fft.rfft(noise) * (np.fft.rfftfreq(len(t), 1 / RATE) < top)) * np.exp(-t / fade)
                       for top, fade in ((900, 0.2), (2500, 0.15), (6000, 0.08)))
            tail *= np.minimum(1, t / 0.012)
            tail /= np.sqrt((tail**2).sum())
            size = n + len(t)
            wet[:, c] = np.fft.irfft(np.fft.rfft(self.mix[:, c], size) * np.fft.rfft(tail, size), size)[:n]
        size = len(self.mix)
        # Takes the edge off the bells and cymbal.
        gentle = 1 / np.sqrt(1 + (np.fft.rfftfreq(size, 1 / RATE) / 5000) ** 4)
        out = np.fft.irfft(np.fft.rfft(self.mix + 0.28 * wet, axis=0) * gentle[:, None], size, axis=0)
        fade = int(0.4 * RATE)
        out[-fade:] *= (0.5 + 0.5 * np.cos(np.linspace(0, np.pi, fade)))[:, None]
        # Level the loudest 0.4 s, the part the ear judges.
        power = np.convolve((out**2).mean(1), np.ones(int(0.4 * RATE)) / int(0.4 * RATE), "valid")
        out *= 10 ** (loudness / 20) / np.sqrt(power.max())
        return out * min(1, 10 ** (-3 / 20) / np.abs(out).max())


def puff():
    s = Score(3.6, 1)
    s.pluck(4, "A4", 0.3)
    # f20–58 he breathes in and swells, faster and faster.
    s.air(18, 60, 1.0, 350, 1000, peak=0.88)
    s.run((20, 28, 35, 41, 46, 50.5, 54.5, 58), ("E4", "A4", "B4", "C#5", "E5", "F#5", "A5", "B5"), 0.25, 0.7)
    s.burst(62)
    s.confetti(66, 160, 18, 0.34)
    # f64–92 he spins once, f92–117 he floats back down and settles.
    s.air(64, 94, 0.7, 500, 1100, peak=0.35, pan=(0.6, -0.6))
    s.run((94, 101, 108), ("E6", "C#6", "B5"), 0.4, 0.28)
    s.thump(117, "A4", 0.45)
    return s


def fireworks():
    s = Score(4.6, 2)
    # f20–120 he climbs; every small firework beside him is a note, climbing with him.
    s.air(10, 112, 0.8, 350, 900, peak=0.4)
    pops = (6, 14, 22, 30, 39, 46, 54, 62, 70, 78, 86, 96, 104, 110)
    notes = ("A4", "C#5", "B4", "E5", "C#5", "F#5", "E5", "A5", "F#5", "B5", "A5", "C#6", "B5", "E6")
    for i, (frame, note) in enumerate(zip(pops, notes)):
        side = 0.6 * (-1) ** i
        s.pluck(frame, note, 0.3 + 0.03 * i, 0.22, side)
        s.add(frame, HITS["drum"], 0.1, side)
        s.play("glock", frame + 1, note, 0.1, 0.3, side)
    s.swell(127, 0.9, 0.45)
    s.burst(127, 1.1)
    s.confetti(132, 235, 26, 0.36)
    return s


def flip():
    s = Score(4.5, 3)
    s.pluck(6, "A4", 0.25)
    # f28–37 he crouches, f38 he springs up.
    s.thump(30, "E4", 0.4)
    s.run((38, 41, 44, 47), ("A4", "C#5", "E5", "A5"), 0.5, 0.75, 0.15)
    s.air(36, 52, 0.7, 450, 1100, peak=0.4)
    # Two turns, f48–84 and f84–120: round figures, wind passing once a turn.
    s.run((54, 62, 70, 78), ("C#6", "E6", "C#6", "A5"), 0.5, 0.45, 0.18, (-0.5, 0.5))
    s.air(50, 84, 0.9, 500, 1200, pan=(-0.8, 0.8))
    s.run((88, 96, 104, 112), ("C#6", "F#6", "E6", "B5"), 0.52, 0.5, 0.18, (0.5, -0.5))
    s.air(84, 118, 1.0, 500, 1300, pan=(0.8, -0.8))
    # f120–130 he drops.
    s.run((119, 122, 125, 128), ("A5", "F#5", "E5", "B4"), 0.45, 0.5, 0.08)
    s.burst(131, 1.05)
    s.confetti(138, 245, 22, 0.32)
    return s


def loop():
    s = Score(4.2, 4)
    # (frame, x from −1 to 1, note by height): he flies in from the left, loops twice and swings back to the middle.
    flight = ((6, -0.9, "A4"), (14, -0.6, "B4"), (22, 0.1, "C#5"), (29, 0.3, "F#5"), (36, 0.3, "B5"), (43, 0.0, "E6"),
              (50, -0.5, "C#6"), (57, -0.6, "A5"), (64, -0.4, "E5"), (71, 0.0, "B4"), (78, 0.4, "C#5"), (85, 0.6, "F#5"),
              (92, 0.4, "B5"), (99, 0.1, "A5"), (106, 0.2, "E5"), (114, 0.5, "F#5"), (124, 0.5, "A5"), (134, 0.2, "B5"))
    for i, (frame, x, note) in enumerate(flight):
        s.pluck(frame, note, 0.42 + 0.008 * i, 0.2, x)
        s.play("glock", frame + 3, note, 0.08, 0.25, x)
    s.air(2, 66, 0.9, 400, 1100, peak=0.62, pan=(-1, 0.4))
    s.air(66, 112, 0.8, 400, 1000, peak=0.5, pan=(-0.3, 0.7))
    s.thump(146, "E4", 0.3)
    s.burst(154)
    s.confetti(160, 198, 16, 0.36)
    return s


def bounce():
    s = Score(4.2, 5)
    # Two hops that land at f47 and f83, each higher than the last; a ring spreads from each.
    s.run((20, 25), ("A4", "E5"), 0.35, 0.4, 0.15)
    s.thump(47, "A4", 1.2)
    s.run((50, 54, 59), ("C#5", "E5", "A5"), 0.5, 0.45, 0.15)
    s.thump(83, "B4", 1.3)
    # f94 he shoots up off the screen, turning over at the top until f135.
    s.run((94, 97, 100, 103, 106, 109), ("A4", "C#5", "E5", "A5", "C#6", "E6"), 0.5, 0.75, 0.15)
    s.air(92, 118, 1.0, 450, 1300, peak=0.35)
    s.run((116, 122, 128), ("F#6", "E6", "F#6"), 0.3, 0.26, 0.15, (0.3, -0.3))
    # f138–150 he drops.
    s.run((137, 140.5, 143.5, 146.5), ("C#6", "A5", "F#5", "E5"), 0.45, 0.5, 0.08)
    s.air(134, 151, 0.8, 500, 1100, peak=0.85)
    s.burst(150.5, 1.1)
    s.confetti(156, 198, 16, 0.36)
    return s


VARIANTS = (puff, fireworks, flip, loop, bounce)


def main():
    for build in VARIANTS:
        x = build().render(-19.5)
        path = os.path.join(SOUNDS_DIR, f"celebrate_{build.__name__}.wav")
        with wave.open(path, "wb") as w:
            w.setnchannels(2)
            w.setsampwidth(2)
            w.setframerate(RATE)
            w.writeframes((x * 32767).round().astype("<i2").tobytes())
        print(os.path.relpath(path))


if __name__ == "__main__":
    main()
