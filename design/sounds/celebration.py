"""Builds one soundtrack per celebration variant, scored to the frames of `CelebrateShort` and the milestones'
`CelebrateCount`, `CelebrateComplete` and `CelebrateUnlock` in `syllie.riv`. Needs numpy.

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


INSTRUMENTS = {name: load_instrument(name) for name in ("harp", "marimba", "glock", "trumpet", "trumpetsus", "horn")}
HITS = {name: load(os.path.join(HERE, "samples", f"{name}.wav")) for name in ("drum", "cymbal", "timp_hit", "timp_roll")}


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

    def roll(self, frame, seconds, level):
        """Milestones only: a timpani roll on E that grows until `frame`."""
        n = int(seconds * RATE)
        x = HITS["timp_roll"][:n] * (np.linspace(0, 1, n) ** 1.8)[:, None]
        x[-200:] *= np.linspace(1, 0, 200)[:, None]
        self.add(frame - seconds * 60, x, level)

    def thump(self, frame, note, level, pan=0.0):
        """Syllie touching the ground: a soft drum with a low wooden note."""
        self.add(frame, HITS["drum"], 0.5 * level, pan)
        self.play("marimba", frame, note, level, 0.15, pan)

    def burst(self, frame):
        """A short session's colour burst: a small bright chord over a soft drum, no cymbal."""
        self.add(frame, HITS["drum"], 0.3)
        for i, (note, level) in enumerate(zip(("E5", "A5", "C#6", "E6"), (0.6, 0.85, 1.0, 0.8))):
            self.pluck(frame + 0.45 * i, note, 0.68 * level, ring=0.6, pan=(-1) ** i * 0.25)

    def fanfare(self, frame):
        """A milestone's colour burst: timpani on A and cymbal, a brass stab that holds the home chord over a horn, the
        harp rolled under it so it still sounds like the short ones."""
        self.add(frame, HITS["timp_hit"], 0.9)
        self.add(frame, HITS["cymbal"], 0.4)
        for note, pan in (("E5", -0.3), ("A5", 0.0), ("C#6", 0.3)):
            self.play("trumpet", frame, note, 0.42, 0.12, pan)
        for note, pan in (("E5", -0.35), ("A5", 0.05), ("C#6", 0.35)):
            self.play("trumpetsus", frame + 10, note, 0.36, 0.75, pan)
        for note in ("A3", "E4", "C#4"):
            self.play("horn", frame + 10, note, 0.3, 0.9)
        for i, (note, level) in enumerate(zip(("A4", "E5", "A5", "C#6", "E6", "A6"), (0.4, 0.5, 0.6, 0.7, 0.7, 0.5))):
            self.pluck(frame + 1.2 * i, note, 0.6 * level, ring=0.9, pan=(-1) ** i * 0.3)

    def sparkle(self, first, seconds, level):
        """Milestones only: the top of the chord shimmering on in glockenspiel, then fading."""
        notes = ("A6", "E6", "C#6", "E6")
        n = int(seconds * 60 / 4)
        for i in range(n):
            self.play("glock", first + 4 * i, notes[i % 4], level * (1 - i / n) ** 1.5, 0.5, 0.5 * np.sin(i * 1.3))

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


def count():
    s = Score(4.6, 2)
    # f20–120 he climbs past the number; every small firework is a note and one step of the count, climbing with him.
    s.air(10, 112, 0.8, 350, 900, peak=0.4)
    pops = (4, 12, 20, 28, 36, 44, 52, 60, 68, 76, 84, 92, 100, 108)
    notes = ("A4", "C#5", "B4", "E5", "C#5", "F#5", "E5", "A5", "F#5", "B5", "A5", "C#6", "B5", "E6")
    for i, (frame, note) in enumerate(zip(pops, notes)):
        side = 0.6 * (-1) ** i
        s.pluck(frame, note, 0.3 + 0.03 * i, 0.22, side)
        s.add(frame, HITS["drum"], 0.1, side)
        s.play("glock", frame + 1, note, 0.1, 0.3, side)
    # f108–126 the count holds a word short, on the open E; the roll carries it over.
    s.roll(127, 1.0, 0.5)
    s.fanfare(127)
    s.sparkle(140, 1.4, 0.16)
    # f142, f150 a small firework on each side of the number.
    s.pluck(142, "E6", 0.3, 0.25, -0.7)
    s.pluck(150, "A6", 0.28, 0.25, 0.7)
    s.confetti(156, 240, 18, 0.3)
    return s


def complete():
    s = Score(4.8, 12)
    s.pluck(5, "A4", 0.28)
    # f0–62 eight word tiles fly in, one after another, each from its own side; a soft wooden note as each joins the circle.
    sides = (0.8, -0.8, -0.2, 0.3, 0.4, -0.4, -0.8, 0.8)
    for i, (note, side) in enumerate(zip(("A4", "B4", "C#5", "E5", "C#5", "F#5", "E5", "A5"), sides)):
        s.air(8 + 4 * i, 30 + 4 * i, 0.35, 500, 1000, peak=0.5, pan=(side, side * 0.4))
        s.pluck(28 + 4 * i, note, 0.3, 0.18, side * 0.7)
    # f84–110 they spin up, faster and faster, into one point over his head.
    s.air(82, 111, 1.0, 400, 1300, peak=0.85, pan=(-0.5, 0.5))
    s.run((84, 90, 95, 99, 102.5, 105.5, 108), ("A4", "C#5", "E5", "F#5", "A5", "C#6", "E6"), 0.25, 0.65, 0.1, (-0.6, 0.4))
    s.roll(110, 0.9, 0.45)
    s.fanfare(110)
    s.sparkle(122, 1.4, 0.16)
    # f139 the trophy lands on his head; he dips, and it rocks until it stands.
    s.thump(139, "A4", 0.9)
    s.run((152, 164, 175), ("E5", "C#5", "A4"), 0.28, 0.16, 0.15, (0.2, -0.2))
    s.confetti(146, 250, 20, 0.26)
    return s


def unlock():
    s = Score(4.4, 13)
    s.pluck(5, "A4", 0.28)
    # f44–94 twelve lights reach the point over his head, one after another: the same few notes, closing in.
    arrivals = (44, 49, 53, 58, 62, 67, 71, 76, 80, 85, 89, 94)
    notes = ("E5", "F#5", "E5", "A5", "F#5", "B5", "A5", "C#6", "B5", "E6", "C#6", "F#6")
    for i, (frame, note) in enumerate(zip(arrivals, notes)):
        s.play("glock", frame, note, 0.13 + 0.014 * i, 0.25, 0.8 * (-1) ** i * (1 - i / 14))
        s.play("harp", frame, note, 0.1 + 0.012 * i, 0.15, 0.4 * (-1) ** i)
    s.air(30, 95, 0.6, 300, 900, peak=0.95)
    # f95–102 hush: the light shrinks to a point and nothing sounds, so the roll stops there.
    s.roll(95, 0.9, 0.45)
    s.fanfare(103)
    s.sparkle(115, 1.4, 0.16)
    # f127, f148 he hops twice for joy.
    s.thump(127, "A4", 0.5)
    s.thump(148, "E4", 0.32)
    s.confetti(110, 215, 18, 0.28)
    return s


def rise():
    s = Score(2.6, 6)
    # The timeline plays at 0.7 speed in Rive; these are real 60 fps frames, i.e. timeline frames / 0.7.
    # f0–20 he shoots up from the bottom edge; the colours burst as he reaches the top.
    s.air(0, 21, 0.9, 450, 1300, peak=0.6)
    s.run((1, 6, 10.5, 15), ("A4", "C#5", "E5", "A5"), 0.35, 0.6, 0.1)
    s.burst(20)
    s.confetti(28, 60, 7, 0.24)
    # f77–89 he shrinks back into his place.
    s.air(76, 90, 0.5, 450, 900, peak=0.4)
    s.thump(89, "A4", 0.4)
    return s


def closeup():
    s = Score(2.6, 7)
    # Same rhythm as `rise`. f0–20 he rushes straight at the screen: the notes close in, faster and louder.
    s.air(0, 21, 1.0, 350, 1200, peak=0.85)
    s.run((1, 7, 11.5, 15, 17.5), ("E4", "A4", "C#5", "E5", "A5"), 0.22, 0.62, 0.08)
    s.burst(20)
    s.confetti(28, 60, 7, 0.24)
    # f77–89 he backs off into his place.
    s.air(76, 90, 0.6, 400, 900, peak=0.35)
    s.thump(89, "A4", 0.4)
    return s


def swoop():
    s = Score(2.6, 8)
    # Same rhythm as `rise`. f0–20 he flies in from the left, and the sound crosses with him.
    s.air(0, 24, 1.1, 450, 1300, peak=0.5, pan=(-1, 0.3))
    s.run((1, 6, 10.5, 15), ("E5", "C#5", "F#5", "A5"), 0.4, 0.55, 0.1, (-0.9, 0.2))
    s.burst(20)
    s.confetti(28, 60, 7, 0.24)
    s.air(76, 90, 0.5, 450, 900, peak=0.4)
    s.thump(89, "A4", 0.4)
    return s


def swoopWind():
    s = Score(2.6, 10)
    # `swoop`, with the wind blowing on past him through the hold.
    s.air(0, 24, 1.1, 450, 1300, peak=0.5, pan=(-1, 0.3))
    s.run((1, 6, 10.5, 15), ("E5", "C#5", "F#5", "A5"), 0.4, 0.55, 0.1, (-0.9, 0.2))
    s.burst(20)
    s.air(24, 76, 0.6, 400, 1000, peak=0.3, pan=(-0.6, 0.9))
    s.confetti(28, 60, 7, 0.24)
    s.air(76, 90, 0.5, 450, 900, peak=0.4)
    s.thump(89, "A4", 0.4)
    return s


def dropSoft():
    s = Score(2.6, 11)
    # Same rhythm as `rise`. f0–20 he falls from the top: one soft landing, where the colours burst, then he stands still.
    s.air(0, 20, 0.7, 1000, 450, peak=0.8)
    s.run((2, 8, 14), ("A5", "E5", "C#5"), 0.3, 0.42, 0.1)
    s.thump(20, "A4", 0.7)
    s.burst(20)
    s.confetti(28, 60, 7, 0.24)
    s.air(76, 90, 0.5, 450, 900, peak=0.4)
    s.thump(89, "A4", 0.4)
    return s


SHORT = (rise, closeup, swoop, dropSoft, swoopWind)
MILESTONES = (count, complete, unlock)


def main():
    for build in SHORT + MILESTONES:
        x = build().render(-21 if build in SHORT else -18)
        path = os.path.join(SOUNDS_DIR, f"celebrate_{build.__name__}.wav")
        with wave.open(path, "wb") as w:
            w.setnchannels(2)
            w.setsampwidth(2)
            w.setframerate(RATE)
            w.writeframes((x * 32767).round().astype("<i2").tobytes())
        print(os.path.relpath(path))


if __name__ == "__main__":
    main()
