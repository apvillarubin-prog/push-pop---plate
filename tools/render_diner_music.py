"""Render the original, sample-aligned diner loops and rush bell."""
import math
import random
import wave
from array import array
from pathlib import Path

RATE = 22050
OUTPUT = Path(__file__).resolve().parents[1] / "assets" / "audio" / "music"
TAU = math.tau
CHORDS = [(48, 52, 55, 59), (45, 48, 52, 55), (50, 53, 57, 60),
          (43, 47, 50, 53), (48, 52, 55, 59), (45, 48, 52, 55),
          (50, 53, 57, 60), (43, 47, 50, 53)]
DINER = [(0, 64), (.75, 67), (1.5, 69), (2.5, 71), (3.25, 67),
         (4.5, 64), (5.25, 62), (6, 60), (7.5, 67), (8, 65),
         (8.75, 69), (9.5, 72), (10.5, 69), (12, 67), (13, 65),
         (14, 62), (15.5, 59)]
ARRANGEMENTS = [
    ("title", 84, "keys", "round", "brush"),
    ("cozy_diner", 102, "keys", "round", "brush"),
    ("pizza_bistro", 120, "pluck", "walk", "brush"),
    ("chicken_rush", 112, "guitar", "funk", "kit"),
    ("fryer_frenzy", 124, "pluck", "funk", "kitchen"),
    ("dinner_crowd", 130, "piano", "walk", "kit"),
    ("final_shift", 126, "piano", "funk", "full"),
]


def write(name, samples):
    peak = max(1.0, max(map(abs, samples)) / .85)
    with wave.open(str(OUTPUT / (name + ".wav")), "wb") as stream:
        stream.setparams((1, 2, RATE, 0, "NONE", "not compressed"))
        stream.writeframes(array("h", (int(32767 * sample / peak) for sample in samples)))


def add(samples, start, duration, voice, note, gain, rng, wrap=True):
    length = int(duration * RATE)
    offset = round(start * RATE)
    hz = 440 * 2 ** ((note - 69) / 12)
    for i in range(length):
        t = i / RATE
        p = TAU * hz * t
        attack = min(1, t / .008)
        release = min(1, (length - i - 1) / (RATE * .045))
        if voice == "keys":
            tone = math.sin(p + .9 * math.sin(p * 2) * math.exp(-6 * t)) * math.exp(-2.6 * t)
        elif voice in ("piano", "pluck", "guitar"):
            decay = {"piano": 3.7, "pluck": 6.6, "guitar": 12}[voice]
            tone = (math.sin(p) + .38 * math.sin(2.002 * p) + .14 * math.sin(3.01 * p)) * math.exp(-decay * t)
        elif voice == "bass":
            tone = (math.sin(p) + .16 * math.sin(p * 2)) * math.exp(-3.2 * t)
        elif voice == "kick":
            tone = math.sin(TAU * (45 * t + 3 * (1 - math.exp(-38 * t)))) * math.exp(-20 * t)
        elif voice == "bell":
            tone = (math.sin(p) * math.exp(-5 * t) + .45 * math.sin(2.73 * p) * math.exp(-12 * t)
                    + .18 * math.sin(4.19 * p) * math.exp(-22 * t))
        else:
            decay = {"brush": 19, "hat": 49, "snare": 23, "pan": 37}[voice]
            noise = (rng.random() * 2 - 1) * (1 if i % 2 else -.8)
            tone = noise if voice != "pan" else .32 * noise + .68 * math.sin(p + 1.3 * math.sin(p * 2.71))
            tone *= math.exp(-decay * t)
        index = (offset + i) % len(samples) if wrap else offset + i
        samples[index] += gain * attack * release * tone


def arrange(index, name, bpm, chord_voice, bass_style, drums):
    beat = 60 / bpm
    samples = [0.0] * round(32 * beat * RATE)
    rng = random.Random(123 + index)

    def play(at, length, voice, pitch, level):
        add(samples, at * beat, length * beat, voice, pitch, level, rng)

    for bar, chord in enumerate(CHORDS):
        at = bar * 4
        pattern = (0, 2.58) if chord_voice == "keys" else (.52, 1.52, 2.76, 3.52)
        for offset in pattern:
            for note in chord[1:]:
                play(at + offset, 1.6 if chord_voice == "keys" else .55, chord_voice, note + 12, .049)
        root = chord[0] - 12
        next_root = CHORDS[(bar + 1) % 8][0] - 12
        bass_lines = {
            "round": [(0, root), (2, root + 7), (3.5, next_root - 2)],
            "walk": [(0, root), (1, root + 4), (2, root + 7), (3, next_root - 1)],
            "funk": [(0, root), (.75, root + 12), (1.5, root + 7), (2.5, root), (3.25, next_root - 2)],
        }
        for offset, note in bass_lines[bass_style]:
            play(at + offset, .68, "bass", note, .18)
        for hit in range(8):
            offset = hit / 2 + (.06 if hit % 2 else 0)
            play(at + offset, .22, "brush" if drums == "brush" else "hat", 76, .035 if hit % 2 else .06)
        for offset in ((0, 2) if drums == "brush" else (0, 1.75, 2.5)):
            play(at + offset, .48, "kick", 38, .075 if drums == "brush" else .15)
        for offset in (1, 3):
            play(at + offset, .45, "brush" if drums == "brush" else "snare", 44, .07 if drums == "brush" else .13)
        if drums in ("kitchen", "full"):
            for offset, pitch in ((.75, 76), (2.25, 83), (3.5, 78)):
                play(at + offset, .26, "pan", pitch, .075)

    if index in (0, 1, 6):
        for phrase in (0, 16):
            for at, note in DINER:
                play(phrase + at, .82, chord_voice, note, .135)
                if index == 6:
                    play(phrase + at, .7, "guitar", note + 12, .062)
    else:
        for bar, chord in enumerate(CHORDS):
            degrees = [(0, 1, 2, 3), (2, 1, 3, 0), (0, 2, 1, 3), (3, 2, 0, 1)][(bar + index) % 4]
            accents = [(0, 1.33, 2, 3.33), (.25, 1.5, 2.25, 3), (.5, 1.25, 2.5, 3.75), (0, .75, 2.5, 3.5)][index - 2]
            for at, degree in zip(accents, degrees):
                play(bar * 4 + at, .63, chord_voice, chord[degree] + 12, .12)
    write(name, samples)


if __name__ == "__main__":
    OUTPUT.mkdir(parents=True, exist_ok=True)
    for arrangement, parameters in enumerate(ARRANGEMENTS):
        arrange(arrangement, *parameters)
    bell = [0.0] * RATE
    add(bell, 0, .94, "bell", 81, .41, random.Random(123), wrap=False)
    add(bell, .11, .87, "bell", 88, .23, random.Random(123), wrap=False)
    write("rush_bell", bell)
