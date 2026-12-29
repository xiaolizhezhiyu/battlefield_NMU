"""Generate the original stereo water clips and a deterministic QA mix.

Run with Python + scipy + soundfile, then run swim_pack.gd in Godot. Intermediate
OGGs are kept in previews, which is excluded from both imports and releases.
"""
from pathlib import Path
import numpy as np
from scipy import signal
import soundfile as sf

R = 32000
HERE = Path(__file__).resolve().parent
rng = np.random.default_rng(72112026)
tau = 2*np.pi
clips = {}

def band(dur, lo, hi):
    t = np.arange(round(R*dur))/R
    sos = signal.butter(3, [lo, hi], btype='bandpass', fs=R, output='sos')
    noise = signal.sosfilt(sos, rng.normal(size=t.size))
    return noise / noise.std()

def wash(d, lo, hi, onset, body, fade):
    t = np.arange(round(d*R))/R
    env = (1-np.exp(-t/onset)) * np.exp(-np.maximum(0,t-body)/fade)
    return band(d,lo,hi)*env

def bubble(f, strength):
    life = np.clip(10 / f, .003, .045)*rng.uniform(.6,1.2)
    t = np.arange(round(6*life*R))/R
    slope = rng.uniform(.11,.29)
    phase = tau*f*(t + slope*(t-life*(1-np.exp(-t/life))))
    sound = np.sin(phase)+.09*np.sin(phase*2.08)
    return strength*(1-np.exp(-t/(life*.13)))*sound*np.exp(-t/life)

class Scene:
    def __init__(self, seconds):
        self.seconds = seconds
        self.data = np.zeros((round(seconds*R),2))

    def add(self, when, x, gain, pan=0.):
        a = round(when*R)
        n = min(len(x),len(self.data)-a)
        if n<1:
            return
        pan = np.clip(pan,-.98,.98)
        self.data[a:a+n] += x[:n,None]*gain*np.sqrt([1-pan,1+pan])

    def foam(self, at, duration, n, low, high, gain, pan=0., trail=False):
        for _ in range(n):
            u = rng.uniform()**(1.65 if trail else 1.)
            f = np.exp(rng.uniform(np.log(low),np.log(high)))
            self.add(at+u*duration,bubble(f,rng.uniform(.28,1.)*(low/f)**.17),
                     gain*np.exp(-2.2*u if trail else 0.),pan+rng.uniform(-.65,.65))

    def finish(self, name, target, loop=False):
        a = self.data.copy()
        # Stagger the early reflections. Wet shoreline echoes are deliberately
        # short, while submerged transients get a darker, diffuse tail.
        for j,sec in enumerate([.0061,.0139,.036,.061,.098,.153]):
            k = round(sec*R)
            a[k:] += self.data[:-k,::-1]*(.12*.73**j)*([1.,.47] if j%2 else [.6,1.])
        a = signal.sosfilt(signal.butter(2,39,btype='highpass',fs=R,output='sos'),a,axis=0)
        if loop:
            # Equal-power overlap. The end of the file feeds the first sample
            # of the additional second, so the loop preserves noise phase.
            blend = np.linspace(0,np.pi/2,R,endpoint=True)[:,None]
            a[:R] = a[-R:]*np.cos(blend)+a[:R]*np.sin(blend)
            a = a[:-R]
        else:
            a[:200] *= np.linspace(0,1,200)[:,None]**1.6
            a[-2400:] *= np.linspace(1,0,2400)[:,None]**2
        a = .78*np.tanh(a*(target*1.46)/np.sqrt(np.mean(a*a)))
        a *= min(.76/np.abs(a).max(),target/np.sqrt(np.mean(a*a)))
        path = HERE/f'swim_{name}.ogg'
        sf.write(path,a,R,format="OGG",subtype="VORBIS")
        x,rate=sf.read(path)
        rms = np.sqrt(np.mean(x*x))
        peak = np.abs(x).max()
        corr = np.corrcoef(x.T)[0,1]
        seam = np.max(np.abs(x[0]-x[-1]))/np.sqrt(np.mean(np.diff(x,axis=0)**2))
        assert rate==R and x.shape==a.shape and .065<rms<.19 and peak<.94 and -.1<corr<.999
        if loop:
            assert seam<4.
        print(f'{name:10} {len(x)/R:5.2f}s rms={rms:.3f} peak={peak:.3f} correlation={corr:.3f} seam={seam:.2f}')
        clips[name]=x

def swell(scene,lo,hi,gain,rate,pan):
    t = np.arange(len(scene.data))/R
    phase = rng.uniform(-np.pi,np.pi)
    movement = .68+.23*np.sin(t*tau*rate+phase)+.09*np.sin(t*tau*rate*2.675-phase)
    scene.add(0,band(scene.seconds,lo,hi)*movement,gain,pan)

# A quiet stream near the ears: two slow surges under scattered tiny eddies.
s=Scene(14.5)
swell(s,105,360,.16,.23,0)
for pan in [-.83,.83]:
    swell(s,380,1370,.076,rng.uniform(.19,.28),pan)
    swell(s,1750,4350,.024,rng.uniform(.3,.55),pan)
    for _ in range(24):
        at=rng.uniform(0,s.seconds-.35)
        s.add(at,wash(.71,130,730,.067,.091,.16),rng.uniform(.06,.16),pan)
        s.foam(at,.42,21,360,3200,.68,pan*.68,True)
s.foam(0,s.seconds,530,250,1200,.26)
s.finish('surface',.129,True)

# Deep, slow pressure movement and distant glassy exhalations.
s=Scene(16.)
swell(s,51,149,.37,.139,0.)
for pan in [-.81,.81]:
    swell(s,79,227,.15,.276,pan)
    swell(s,260,524,.038,.22,pan)
    for _ in range(11):
        at=rng.uniform(.04,s.seconds-.65)
        s.foam(at,.64,30,96,580,.60,pan*.66,True)
        s.add(at,wash(.9,100,370,.073,.12,.206),.11,pan)
s.finish('depth',.153,True)

# Movement heard through water, independent of the slow background loop.
s=Scene(9.5)
for pan in [-.71,.71]:
    swell(s,113,438,.21,.53,pan)
    swell(s,356,795,.05,.7,pan)
    s.foam(0,s.seconds,410,113,950,.45,pan*.75)
s.finish('wake',.126,True)

# A full entry is a low pressure impact, a short high splash, then droplets.
s=Scene(1.51)
s.add(0,wash(.9,62,205,.012,.079,.166),.43)
s.add(.013,wash(.64,240,1250,.009,.072,.144),.32)
for pan in [-.74,.74]:
    s.add(.025,wash(.68,1370,5640,.02,.081,.092),.17,pan)
    s.add(.093,wash(.86,198,760,.036,.116,.166),.179,pan)
    s.foam(.035,1.31,370,142,4580,1.07,pan*.62,True)
    s.foam(.48,.85,46,700,3650,.76,pan*.74)
s.finish('entry',.145)

# Breaking the surface and stepping back onto land.
s=Scene(1.12)
s.add(0,wash(.68,156,530,.026,.045,.172),.3)
for pan in [-.81,.81]:
    s.add(.032,wash(.72,770,3380,.023,.09,.125),.126,pan)
    s.foam(.043,.99,120,390,3880,.89,pan*.78,True)
s.foam(.32,.67,15,700,3200,.63)
s.finish('rise',.114)

# The first pocket of trapped air as the camera passes under water.
s=Scene(1.27)
s.add(0,wash(1.1,52,180,.012,.096,.246),.4)
s.add(.026,wash(.82,95,495,.062,.12,.137),.25)
for pan in [-.7,.7]:
    s.foam(.032,1.14,165,112,724,1.12,pan*.7,True)
s.finish('sink',.154)

for side,pan in [('left',-.49),('right',.49)]:
    s=Scene(.88)
    s.add(0,wash(.64,98,336,.027,.071,.14),.263,pan*.43)
    s.add(.019,wash(.67,326,1120,.024,.105,.098),.29,pan)
    s.add(.051,wash(.5,1460,5150,.063,.102,.067),.101,pan)
    s.foam(.023,.77,165,190,2270,.86,pan,True)
    s.foam(.217,.58,66,545,4360,.75,pan*.29,True)
    s.finish(side,.127)
