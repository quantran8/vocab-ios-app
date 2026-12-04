#!/usr/bin/env python3
"""Synthesizes the Daily Challenge sounds into Syll/Resources/Sounds (docs/daily-challenge.md §2).

Usage: python3 tools/daily_challenge_sounds.py
"""
import math
import struct
import wave
from pathlib import Path

RATE = 44100
OUT = Path(__file__).resolve().parent.parent / "Syll/Resources/Sounds"
# Marimba: the fourth harmonic gives the wooden knock and dies first.
MARIMBA = [(1, 1.0, 1.0), (3.93, 0.28, 3.5), (9.2, 0.07, 8.0)]
BELL = [(1, 1.0, 1.0), (2.0, 0.45, 1.6), (3.01, 0.22, 2.4), (5.4, 0.08, 4.0)]


def midi(note):
    return 440 * 2 ** ((note - 69) / 12)


def tone(buf, at, note, length, gain, partials=MARIMBA, decay=7.0, attack=0.003):
    start = int(at * RATE)
    for i in range(min(int(length * RATE), len(buf) - start)):
        t = i / RATE
        env = min(t / attack, 1) * min((length - t) / 0.02, 1)
        buf[start + i] += gain * env * sum(
            level * math.exp(-decay * speed * t) * math.sin(2 * math.pi * midi(note) * ratio * t)
            for ratio, level, speed in partials)


def sweep(buf, at, low, high, length, gain):
    phase = 0
    start = int(at * RATE)
    for i in range(int(length * RATE)):
        x = i / (length * RATE)
        phase += 2 * math.pi * low * (high / low) ** x / RATE
        buf[start + i] += gain * math.sin(math.pi * x) ** 2 * math.sin(phase)


def write(name, seconds, draw, peak=0.6):
    buf = [0.0] * int(seconds * RATE)
    draw(buf)
    top = max(map(abs, buf))
    frames = b"".join(struct.pack("<h", round(s / top * peak * 32767)) for s in buf)
    with wave.open(str(OUT / f"{name}.wav"), "wb") as f:
        f.setnchannels(1)
        f.setsampwidth(2)
        f.setframerate(RATE)
        f.writeframes(frames)


def segment(buf):
    sweep(buf, 0, 260, 900, 0.35, 0.25)
    tone(buf, 0.2, 67, 0.5, 0.6)
    tone(buf, 0.3, 74, 0.4, 0.6)


def pulse(buf):
    # Two low beats, like a heartbeat; the app repeats it.
    for at, gain in ((0, 1.0), (0.2, 0.65)):
        tone(buf, at, 45, 0.3, gain, [(1, 1, 1), (2, 0.5, 1.4), (3, 0.25, 2)], decay=12, attack=0.008)


def win(buf):
    for i, note in enumerate([67, 72, 76, 79, 84]):
        tone(buf, i * 0.08, note, 0.9, 0.6, BELL, decay=5)


def piece(buf):
    tone(buf, 0, 60, 0.12, 0.9, decay=30)
    tone(buf, 0.06, 79, 0.45, 0.5, BELL, decay=8)


def picture(buf):
    for at, note in ((0, 72), (0.16, 76), (0.32, 79), (0.48, 84), (0.72, 81), (0.88, 84)):
        tone(buf, at, note, 1.0, 0.5, BELL, decay=4)
    for note in (60, 67, 76, 84, 88):
        tone(buf, 1.1, note, 1.0, 0.4, BELL, decay=3)


if __name__ == "__main__":
    write("challenge_segment", 0.75, segment, 0.45)
    write("challenge_pulse", 0.55, pulse, 0.7)
    write("challenge_wager_win", 1.3, win)
    write("challenge_piece", 0.55, piece)
    write("challenge_picture", 2.15, picture)
