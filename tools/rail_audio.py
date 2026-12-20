"""04 line. Generate the station's original sounds with Python's standard library."""
import math
import random
import wave
from pathlib import Path
from array import array

rng = random.Random(4704)
rate = 24000
out = Path(__file__).resolve().parents[1] / 'sound'


def s(x):
    return math.sin(x*math.tau)


def render(name, duration, signal):
    samples = array('h')
    bass = tone = 0.
    for i in range(round(rate*duration)):
        white = rng.uniform(-1, 1)
        tone += .39*(white-tone)
        bass += .043*(white-bass)
        t = i/rate
        y = signal(t, bass, tone-bass, white-tone)
        samples.append(round(31000*math.tanh(y)*min(1., t*108, (duration-t)*17)))
    with wave.open(str(out/f"rail_{name}.wav"), "wb") as f:
        f.setparams((1, 2, rate, 0, 'NONE', 'NONE'))
        f.writeframes(samples.tobytes())


def strike(t, l, m, h):
    y = 0
    for hit, amp in [(0., 1.), (.09, .5), (.23, .18), (.39, .09)]:
        a = t-hit
        if a >= 0:
            y += amp*((l*3+m*2+h*.5)*math.exp(-42*a) + .9*s(48*a-1.2*math.exp(-24*a))*math.exp(-9*a)
                      + sum(.14*s(f*a)*math.exp(-4*a) for f in [337, 350, 892]))
    return y


def train(t, l, m, h):
    f = 83*t-4*t*t
    return (.41*s(f)+.12*s(f*2.03)+2.4*l+.33*m)*min(1, t*.4, max(0, 5-t))*(.73+.27*s(1.21*t)) + (
        .083*s(859*t-27*t*t+s(8*t)*.26)+.091*s(915*t-34*t*t)+.19*h)*math.exp(-((t-3.68)/.7)**2)


def choir(t, l, m, h):
    a = 54*t+3*s(.43*t)+.041*s(23*t)
    return (.46*s(a)+.2*s(a*1.07)+.19*s(4.97*a)+.14*s(a*7.11)+.074*s(11.1*a)+.95*l+.27*m)*(.4+.4*s(.38*t))


def buzzer(t, l, m, h):
    return sum((.54*s((t-start)*f)+.09*s((t-start)*f*3.02))*math.exp(-3.5*(t-start))
               for start, f in [(0, 698), (.29, 523), (.61, 466)] if t>start)


render('glass', 1.5, strike)
render('arrive', 5.4, train)
render('names', 5, choir)
render('doors', 1.9, buzzer)
render('rip', 1.4, lambda t,l,m,h: (2*l+.8*m+.46*h+.36*s(70*t+8*t*t))*(.64+.35*s(34*t))*math.exp(-2.7*t))
render('scream', 1.6, lambda t,l,m,h: (2*l+.7*m+.22*h+sum(.3*s(f*(130*t-32*t*t+.087*s(26*t))) for f in [1,1.46,4.07,7.19,9.1]))*math.exp(-2.52*t))
render('tunnel', 8, lambda t,l,m,h: 1.45*l+.084*m+.26*s(41*t)+.16*s(40.63*t)+.12*s(167*t+s(.54*t))*(.6+.39*s(.25*t)))
