"""Offline generator for Borrowed Shadows. Signed mono 24 kHz, packed like dusk.bin."""
from pathlib import Path
import struct
import numpy as np

rng = np.random.default_rng(47)
rate = 24000
tau = np.pi * 2
def track(length):
    return np.arange(int(rate*length))/rate
def noise(t, width):
    return np.convolve(rng.normal(size=t.shape), np.ones(width)/np.sqrt(width),'same')
def print_track(buf, f):
    out=np.tanh(buf*1.13)
    pcm=(out*23600).astype('<i2').tobytes()
    f.write(struct.pack('<I',len(pcm)))
    f.write(pcm)
with Path(__file__).with_name("reels.bin").open("wb") as file:
    t=track(4)
    sprocket=(t*16+.022*np.sin(t*tau*2))%1
    gear=.071*noise(t,3)*np.exp(-sprocket*9)+.065*noise(t,6)*np.exp(-abs(sprocket-.32)*26)
    print_track(gear+.061*np.sin(tau*t*48)+.04*np.sin(tau*96*t+.6*np.sin(t*tau)),file)
    t=track(16)
    moan=.147*np.sin(42*t*tau+.31*np.sin(t*tau/4))+.096*np.sin(43.25*t*tau)
    for i,hz in enumerate([86,129,171,262,345,521,702,1081]):
        bow=np.sin(hz*t*tau+(.4+i*.26)*np.sin(t*tau*(2+i)/16))
        moan+=.066*bow*(1+np.sin(t*tau*(3+i)/16))/(1+i*.32)
    print_track(moan*.79,file)
    t=track(.83)
    snap=(.55*noise(t,3)+.34*np.sin(t*tau*178))*np.exp(-49*t)
    snap+=.38*noise(t,6)*np.exp(-abs(t-.108)*92)
    print_track(snap+.3*np.sin(t*tau*932)*np.exp(-8*t),file)
    t=track(2.55)
    wind=t/2.55
    x=tau*t*(84+44*wind**3)
    stress=.22*np.sin(x)+.115*np.sin(2.013*x)+.098*np.sin(6.13*x+2*np.sin(27*t))
    print_track((stress+.19*noise(t,32))*(.2+wind*.7)*np.minimum(1,(2.55-t)*30),file)
    t=track(1.8)
    slam=(.42*noise(t,4)+.42*np.sin(t*tau*621))*np.exp(-19*t)
    print_track(slam+(.61*np.sin(t*tau*48+18*(1-np.exp(-14*t)))+.24*noise(t,41))*np.exp(-3*t),file)
