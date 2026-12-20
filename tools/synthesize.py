"""Generate original mono Foley, ambience, and periodic random fields for the spatial shader."""
from pathlib import Path
import wave
import numpy as np
from scipy import signal,ndimage
root=Path(__file__).resolve().parents[1]
dest=root/'sound'
dest.mkdir(exist_ok=True)
rng=np.random.default_rng(772)
def field(size):
    return ndimage.zoom(rng.normal(size=(size,size)),1024/size,mode='grid-wrap',grid_mode=True,order=3)
def octaves(s,N,d=.62):
    a=sum(field(s*2**k)*d**k for k in range(N))
    return (.5+.195*a/a.std()).clip(0,1)
turb=np.stack([octaves(8,7,.68),octaves(32,5,.74),octaves(128,4,.82),rng.random((1024,1024))],2)
(root/'station.bin').write_bytes((turb*255).astype('uint8').tobytes())
sr=24000
def time(t):
    return np.arange(round(sr*t))/sr
def noise(t,a,b):
    raw=rng.normal(size=len(t))
    z=signal.sosfilt(signal.butter(3,[a,b],fs=sr,output='sos',btype='bandpass'),raw)
    return z/z.std()
def tone(t,f):
    return np.sin(2*np.pi*f*t)
def fade(t,period):
    return np.minimum(1,np.minimum(t,t[-1]-t)/period)
def save(name,a,wet=0):
    if wet:
        t=time(1.45)
        ir=noise(t,350,4500)*np.exp(-5*t)
        ir[:480]=0
        ir*=wet/np.linalg.norm(ir)
        a=signal.fftconvolve(a,np.r_[1,ir])
    with wave.open(str(dest/(name+'.wav')),'wb') as out:
        out.setparams((1,2,sr,0,'NONE','NONE'))
        out.writeframes((a/max(0.02,np.max(np.abs(a)))*28000).astype('<i2').tobytes())
t=time(18)
a=.065*noise(t,38,119)+.023*noise(t,210,655)+.008*noise(t,1400,5600)+.05*tone(t,50)+.023*tone(t,100)+.009*tone(t,300)+.012*tone(t,700)
a+=.052*tone(t,78+.027*tone(t,.05555))+.012*tone(t,1030)*(.5+.5*tone(t,.22))
a+=np.exp(-((t-12)/2.4)**2)*(.14*noise(t,27,87)+.045*tone(t,184+.5*tone(t,.125)))
save('air',a*fade(t,.28))
for i in range(4):
    t=time(.42)
    a=(.7*noise(t,64,164)+.24*noise(t,220,1000)+.13*noise(t,1600,4700))*np.exp(-(21+i)*t)
    a+=(.17*noise(t,91,221)+.085*noise(t,1100,5600))*np.exp(-((t-.115)/.034)**2)
    save('step'+str(i),a*fade(t,.004),.32)
t=time(.6)
save('punch',((noise(t,1100,4870)*.32+tone(t,380)*.23+noise(t,85,260))*np.exp(-45*t)+(.32*noise(t,770,3200)+tone(t,151))*np.exp(-abs(t-.154)*56)+tone(t,1230)*.07*np.exp(-6*t))*fade(t,.002),.68)
save('drip',tone(t,655+200*t)*np.exp(-25*t)*fade(t,.006),.65)
t=time(3)
a=0*t
for i,f in enumerate([659.25,493.88,466.16]):
    u=t-.47*i
    a+=(tone(u,f)+.27*tone(u,2.004*f)+.08*tone(u,3*f))*np.where(u>0,np.exp(-2.85*u),0)
save('chime',a*fade(t,.05),.33)
t=time(1.5)
a=noise(t,300,4400)*.08+.16*tone(t,321+.85*tone(t,1))+.3*noise(t,60,140)
save('motor',a*fade(t,.15)+np.exp(-abs(t-1.36)*20)*noise(t,50,180),.39)
t=time(4)
save('pulse',(tone(t,45)+.53*tone(t,46)+.32*noise(t,46,132))*(np.exp(-np.mod(t,.5)*10)+.4*np.exp(-np.mod(t+.33,.5)*13))*fade(t,.03),.0)
t=time(2)
save('lost',(.4*noise(t,40,310)+.13*noise(t,660,2900)+tone(t,100-20*t)+.25*tone(t,122-28*t))*np.exp(-2*t)*fade(t,.012),.55)
t=time(1.25)
save('print',((noise(t,950,5400)*.21+tone(t,625)+.33*tone(t,325))*np.maximum(0,tone(t,11))*.42+noise(t,220,650)*.25)*fade(t,.06),.25)
