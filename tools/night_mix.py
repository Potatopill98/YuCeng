"""Rebuild the 0.18 score from the four attributed MP3s in argv[1].
Run from project root. All Foley and voices below are synthesized.
"""
import sys, subprocess
from pathlib import Path
from math import gcd
import numpy as np
import soundfile as sf
from scipy import signal as sg

H = 32000
TAU = np.pi*2
out = Path("audio/assets")
rng = np.random.default_rng(2357047)

def rms(x):
    return np.sqrt(np.mean(x*x))

def save(name, x, db):
    x = x*10**(db/20)/rms(x)
    x = .83*np.tanh(x/.83)
    subprocess.run(["ffmpeg","-v","error","-y","-f","f32le","-ar",str(H),"-ac","2","-i","pipe:0",
                    "-c:a","libvorbis","-q:a","4",str(out/(name+".ogg"))],input=x.astype("<f4").tobytes(),check=True)
    print(name,len(x)/H, round(20*np.log10(rms(x)),2))

def music(title,name,sections):
    with sf.SoundFile(Path(sys.argv[1])/(title+".mp3")) as src:
        hz=src.samplerate
        k=gcd(hz,H)
        mix=None
        n=H*2
        phase=np.linspace(0,np.pi*.5,n)[:,None]
        for pos,seconds in sections:
            src.seek(int(pos*hz))
            data=src.read(hz*seconds,always_2d=True)
            assert len(data)==seconds*hz
            x=sg.resample_poly(data,H//k,hz//k,axis=0)
            x/=rms(x)
            if mix is None: mix=x
            else:
                mix[-n:]=mix[-n:]*np.cos(phase)+x[:n]*np.sin(phase)
                mix=np.concatenate([mix,x[n:]])
        mix[:n]=mix[-n:]*np.cos(phase)+mix[:n]*np.sin(phase)
        save(name,np.roll(mix[:-n],-n,axis=0),-16)

def waveform(f):
    return np.sin(np.cumsum(f)*TAU/H)

def norm(x):
    return x/rms(x)

def noise(t,lo,hi):
    return norm(sg.sosfilt(sg.butter(3,[lo,hi],fs=H,btype='bandpass',output='sos'),rng.normal(size=len(t))))

def hit(t,start,rate,attack=.005):
    u=t-start
    return np.minimum(1,np.maximum(0,u/attack))*np.exp(-np.maximum(0,u)*rate)

def room(name,dry,tail,db):
    wet=[]
    for i in range(2):
        t=np.arange(int(H*tail))/H
        ir=noise(t,150,3900)*hit(t,.026,6/tail,.03)
        for delay,gain in [(.039,.21),(.091,-.15),(.144,.11)]:
            ir[int((delay+rng.uniform(-.004,.004))*H)]+=gain*np.linalg.norm(ir)
        reflection=sg.fftconvolve(dry,ir/np.linalg.norm(ir))
        reflection[:len(dry)]*=.47
        reflection[:len(dry)]+=dry
        wet.append(reflection)
    save(name,np.stack(wet,axis=1),db)

# Each throat has a low irregular pulse train, a torn upper register, then
# a separate material transient at the point where the camera buckles.
def attack(key,base,peak,formants,contact,metal):
    t=np.arange(int(1.48*H))/H
    s=t-contact
    strain=np.interp(s,[-.48,-.13,-.025,.06,.23,.52,.93],[.4,.71,1.,.94,.56,.39,.22])
    f=(base+peak*strain)*(1+.032*noise(t,9,42)+.02*np.sin(47*t))
    drive=np.cumsum(f)/H
    throat=sg.sawtooth(TAU*drive,.095)+.46*sg.sawtooth(np.pi*drive,.22)+.18*noise(t,110,6200)
    vel=1+.38*np.sin(drive*np.pi)+.2*noise(t,15,32)
    voice=0
    for freq,w in zip(formants,[.83,.56,.36,.20]):
        b,a=sg.iirpeak(freq,6.,fs=H)
        voice+=w*norm(sg.lfilter(b,a,throat))
    cry=np.tanh(voice*vel)*(hit(s,-.24,2.7,.23)+.5*hit(s,.14,4.,.065))
    rasp=noise(t,570,5100)*(.18*hit(t,.005,7.,.11)+.17*hit(s,-.035,6))
    shriek=.34*waveform(f*2.91+noise(t,14,80)*6)*hit(s,-.152,4.,.118)
    low=.76*waveform(42+121*np.exp(-np.maximum(0,s)*28))*hit(s,0,7)
    snap=noise(t,90,1250)*hit(s,0,27,.001)*.49
    rings=0
    for k,hz in enumerate(metal):
        delay=(-.19,.012,.093,.267)[k]
        rings+=np.sin(TAU*hz*t)*hit(s,delay,19-k*2,.001)*.27
    dry=np.tanh(1.25*(cry+rasp+low+shriek+snap+rings))*np.clip((1.48-t)*5,0,1)
    room("strike_"+key,dry,.91,-18)

def relay():
    t=np.arange(int(H*.44))/H
    x=noise(t,1300,5400)*hit(t,0,55,.002)+noise(t,400,900)*hit(t,.15,32,.002)
    room("brownout",x,.55,-23)

if __name__=="__main__":
    music("The House of Leaves","register",[(0,56),(110,39)])
    music("Gathering Darkness","current",[(2,37),(104,47)])
    music("Right Behind You","breath",[(17,61),(88,31)])
    music("Redletter","strings",[(201,46),(130,34),(49,46)])
    attack("keeper",47,132,[390,810,1620,2420],.29,[560,741,1140,380])
    attack("glass",39,231,[620,1220,2140,3260],.26,[2310,1530,3190,700])
    attack("mirror",110,368,[820,1470,2460,3620],.24,[1810,2790,1830,1040])
    attack("ticket",62,175,[430,1100,1830,2430],.31,[681,1350,1367,250])
    attack("yard",40,109,[340,620,1140,1930],.31,[198,209,461,430])
    attack("doll",91,288,[710,1540,1980,2850],.22,[470,930,340,610])
    attack("case",35,96,[280,590,1030,2260],.43,[212,327,740,410])
    relay()
