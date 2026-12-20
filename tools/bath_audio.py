"""Generate washroom sounds with filtered noise, friction and resonant pipes."""
import math
import random
import wave
from array import array
from pathlib import Path

rng = random.Random(2357)
out = Path(__file__).resolve().parents[1] / 'sound'
rate = 24000


def sin(f):
    return math.sin(math.tau*f)


def synth(name, seconds, fn):
    low = mid = 0.
    data = array("h")
    for i in range(round(rate*seconds)):
        t = i/rate
        n = rng.uniform(-1, 1)
        mid += .38*(n-mid)
        low += .053*(n-low)
        signal = fn(t, n-mid, mid-low, low)
        data.append(round(30000*math.tanh(signal)*min(1, t*98, (seconds-t)*18)))
    with wave.open(str(out/("bath_"+name+".wav")), "wb") as wav:
        wav.setparams((1, 2, rate, 0, 'NONE', 'NONE'))
        wav.writeframes(data.tobytes())


def drain(t, h, m, l):
    base = h*.08 + m*.24 + l*.64 + sin(t*72)*.037
    for start in [.5, 1.36, 1.64, 3.2, 4.73, 5.08]:
        a = t-start
        if 0 <= a < .43:
            base += .4*sin(683*a+1192*a*a)*math.exp(-32*a)
    return base


def gasp(t, h, m, l):
    cycle = 51*t+12*math.exp(-12*t)+.087*sin(27*t)
    return (.75*l + .54*m + .15*h + .43*sin(cycle) + .21*sin(7.04*cycle) + .23*sin(13.2*cycle))*math.exp(-2.9*t)


def knock(t, h, m, l):
    value = 0
    for start, amp in [(0., 1.), (.14, .38), (.29, .18)]:
        a=t-start
        if a>=0:
            value += amp*((m+.78*sin(91*a))*math.exp(-22*a)+.21*sin(508*a)*math.exp(-7*a))
    return value


synth("flow", 6, drain)
synth("knock", 1., knock)
synth("cry", 1.7, gasp)
synth("wipe", 2., lambda t,h,m,l: (.32*m+.84*l+.06*sin(t*187+.26*sin(t*5)))*abs(sin(1.5*t)))
synth("steam", 2., lambda t,h,m,l: .38*h+.64*m+.42*l)
synth("whisper", 4., lambda t,h,m,l: (l*1.55+m*.27+.18*sin(52*t+.24*sin(t*4))+.05*sin(356*t))*(.56+.43*sin(.75*t)))
