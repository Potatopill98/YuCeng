"""Original mono effects for the unoccupied car, at 24 kHz."""
from pathlib import Path
import math
import random
import wave
from array import array

rate = 24000
rng = random.Random(47)
out = Path(__file__).resolve().parents[1] / "sound"


def sine(turns):
    return math.sin(math.tau * turns)


def render(name, length, sample):
    frames = array("h")
    wind = 0.0
    for i in range(round(length * rate)):
        t = i / rate
        grain = rng.uniform(-1, 1)
        wind = wind * .92 + grain * .08
        v = sample(t, wind, grain)
        frames.append(round(31700 * math.tanh(v) * min(1., t * 100., (length - t) * 25.)))
    with wave.open(str(out / (name + ".wav")), "wb") as stream:
        stream.setparams((1, 2, rate, 0, "NONE", "NONE"))
        stream.writeframes(frames.tobytes())


def engine(t, wind, grain):
    cycle = t * 32 + .25 * sine(t * .5) + .04 * sine(t * 3)
    piston = .4 * sine(cycle * 2) + .25 * sine(cycle * 3) + .15 * sine(cycle * 5)
    return .2 * sine(cycle) + piston * (.76 + wind) + wind * .5 + .047 * grain


def horn(t, wind, grain):
    signal = sum(sine(t * freq) / (i + 1) for i, freq in enumerate([409, 516, 818, 1032, 1227]))
    return (signal * .45 + .05 * grain) * min(1., math.exp(-6 * (t - .39)))


def impact(t, wind, grain):
    v = 0.
    for start in [0, .083, .193, .353, .439]:
        a = t - start
        if a >= 0:
            v += (grain + .48 * sine(a * 144) + .4 * sine(a * 745)) * math.exp(-25 * a)
            v += .14 * sine(a * 414) * math.exp(-6 * a)
    return v


render("garage_engine", 4., engine)
render("garage_horn", 1.32, horn)
render("garage_cart", 1.6, impact)
render("garage_bell", .65, lambda t, w, g: (.38 * sine(865*t) + .16 * sine(1730*t)) * min(1, math.exp(-14*(t-.16))))


def taps(t, wind, grain):
    total = 0
    for start in (0., .16, .55):
        a = t - start
        if a >= 0:
            total += (.74*sine(148*a) + .35*sine(733*a) + .33*grain)*math.exp(-26*a)
            total += .09*sine(1034*a)*math.exp(-5*a)
    return total


def inhale(t, wind, grain):
    swell = max(0., sine(t*.25))**2
    return (wind*1.6 + .22*grain + .18*sine(66*t + sine(t*.5))) * swell + .13*sine(48*t)


def snatch(t, wind, grain):
    phase = 86*t + 12*(1-math.exp(-10*t)) + .12*sine(16*t)
    return math.exp(-3*t) * (.65*sine(phase)+.21*sine(phase*4.08)+.29*sine(phase*7)+wind+grain*.31)


render("window_tap", 1.44, taps)
render("window_breath", 4., inhale)
render("window_catch", 1.29, snatch)
