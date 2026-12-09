"""Render the original diner action cues from the shared synth voices."""
from array import array
from pathlib import Path
import math
import random
import wave

from render_diner_music import RATE, add

OUTPUT = Path(__file__).resolve().parents[1] / "assets" / "audio" / "effects"
CUES = {
    "logo_drop": [(0, .18, "keys", 64, .45), (0, .10, "kick", 48, .17)],
    "logo_pop": [(0, .22, "pluck", 67, .54)],
    "logo_plate": [(0, .52, "keys", 72, .35), (0, .31, "bell", 76, .16)],
    "load_tick": [(0, .06, "pan", 84, .16)],
    "load_ready": [(0, .20, "keys", 72, .27), (.07, .22, "keys", 76, .23)],
    "layer_pop": [(0, .115, "pluck", 77, .40)],
    "layer_land": [(0, .11, "pan", 66, .27), (0, .09, "keys", 58, .18)],
    "basket_clink": [(0, .30, "bell", 83, .26), (.04, .12, "pan", 74, .28)],
    "basket_lift": [(0, .15, "brush", 61, .32), (.06, .23, "pan", 80, .22)],
    "oven_door": [(0, .20, "brush", 48, .30), (.12, .15, "pan", 52, .34)],
    "service_door": [(0, .17, "brush", 47, .31), (.08, .12, "pluck", 53, .25)],
    "topping_tap": [(0, .11, "pluck", 81, .31)],
    "tile_slide": [(0, .13, "brush", 55, .42), (.03, .12, "pluck", 52, .15)],
    "tile_settle": [(0, .075, "pan", 72, .22)],
    "station_ready": [(0, .27, "bell", 76, .28), (.09, .26, "keys", 81, .24)],
    "handoff": [(0, .24, "keys", 72, .28), (.07, .25, "keys", 76, .30), (.13, .32, "bell", 79, .29)],
    "grumble": [(0, .21, "bass", 49, .43), (.1, .27, "guitar", 44, .37)],
}


def write(name, data):
    with wave.open(str(OUTPUT / (name + ".wav")), "wb") as stream:
        stream.setparams((1, 2, RATE, 0, "NONE", "not compressed"))
        stream.writeframes(array("h", (round(x * 32767) for x in data)))


if __name__ == "__main__":
    OUTPUT.mkdir(parents=True, exist_ok=True)
    rng = random.Random(123)
    for name, notes in CUES.items():
        out = [0.0] * (round(max(t + length for t, length, *_ in notes) * RATE) + 2)
        for note in notes:
            add(out, *note, rng, wrap=False)
        write(name, out)
    for name, level in [("fryer_loop", .35), ("oven_loop", .16)]:
        out = [0.0] * (2 * RATE)
        previous = 0.0
        for i in range(len(out)):
            t = i / RATE
            noise = rng.uniform(-1, 1)
            previous = .96 * previous + .04 * noise
            sound = .18 * noise + .7 * previous if name == "fryer_loop" else 1.0 * previous
            out[i] = sound * level * math.sin(math.pi * t / 2) ** .4
        write(name, out)
