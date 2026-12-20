"""Render the original desk phone double ring and the lift machinery drone."""
from pathlib import Path
import math
import wave
import array
from random import Random

dst = Path(__file__).resolve().parents[1] / 'sound'
rng = Random(123)
rate = 24000


def make(key, duration, sample):
    frames = array.array("h")
    for n in range(int(duration * rate)):
        t = n / rate
        v = sample(t) * min(1, t * 30, (duration - t) * 10)
        frames.append(round(27000 * max(-1, min(1, v))))
    with wave.open(str(dst / (key + ".wav")), "wb") as stream:
        stream.setparams((1, 2, rate, 0, 'NONE', 'NONE'))
        stream.writeframes(frames.tobytes())


def ring(t):
    total = 0
    for i in range(7):
        age = t - (i * .061 + (.15 if i > 3 else 0))
        if age < 0:
            break
        total += math.exp(-19 * age) * sum(
            a * math.sin(math.tau * age * (freq + (i % 2) * 43))
            for freq, a in [(836, .41), (1327, .26), (2580, .22), (3106, .11)])
    return total


def drone(t):
    return (.27 * math.sin(math.tau * 48 * t) + .28 * math.sin(math.tau * 48.25 * t)
            + .15 * math.sin(math.tau * 96 * t) + .043 * math.sin(math.tau * 192 * t)
            + .041 * rng.uniform(-1, 1))


make("phone", 1.1, ring)
make("ballast", 8, drone)

# The double contact of an old relay closing, followed by a low resonant hum.
def relay(t):
    s = 0.
    for start, pitch in [(0., 138.), (.083, 83.), (.21, 196.)]:
        age = t - start
        if age < 0:
            continue
        s += .31 * math.sin(math.tau * (pitch * age + 2 * math.exp(-age * 33))) * math.exp(-age * 14)
        s += .6 * rng.uniform(-1, 1) * math.exp(-age * 93)
    s += .17 * math.sin(math.tau * 47.5 * t) * math.exp(-t * 2.1)
    s += .09 * math.sin(math.tau * 98 * t) * math.exp(-t * 3.)
    return s


make("relay", 1.7, relay)
