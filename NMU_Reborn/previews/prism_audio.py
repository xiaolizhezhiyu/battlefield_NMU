"""Original stereo cues for the prism contest. Generates only the six event files."""
from pathlib import Path

import numpy as np
from scipy import signal
import soundfile as sf

S = 32000
rng = np.random.default_rng(90421)
out = Path(__file__).resolve().parents[1] / 'sound'
tau = 2 * np.pi


def tone(d, start, end=None, rise=.006, decay=.08, bell=.12, mod=.1):
    t = np.arange(round(d*S))/S
    end = start if end is None else end
    phase = tau * (t*end + (start-end)*d*.18*(1-np.exp(-t/(d*.18))))
    env = np.minimum(1.,t/rise)**1.5 * np.exp(-t/decay) * np.minimum(1.,(d-t)/.023)
    return env*(np.sin(phase + mod*np.sin(phase*2.01)*np.exp(-t*31))
                +bell*np.sin(phase*2.727)*np.exp(-t*16)+.1*np.sin(phase*1.997))


def air(d, lo, hi, rise, fall):
    t = np.arange(round(S*d))/S
    band = signal.butter(4, [lo,hi], fs=S, btype='bandpass', output='sos')
    x = signal.sosfilt(band, rng.normal(size=t.size))
    return x / np.std(x) * np.minimum(1.,t/rise) * np.minimum(1.,(d-t)/.015)*np.exp(-t/fall)


class Cue:
    def __init__(self, d):
        self.a = np.zeros((round(d*S),2))

    def mix(self, at, x, gain, pan=0):
        pos = round(at*S)
        n = min(len(x),len(self.a)-pos)
        self.a[pos:pos+n] += x[:n,None] * gain * np.sqrt([1.-pan,1.+pan])

    def write(self, name, rms, wet=.14):
        # Unequal early reflections plus a diffuse, short, rolled-off stereo tail.
        a = self.a.copy()
        for i,dt in enumerate([.0147,.0221,.0384,.057,.081,.121]):
            k = round(dt*S)
            a[k:]+=self.a[:-k,::-1]*wet*.72**i*np.array([1.,.48] if i%2 else [.52,1.])
        source = self.a.mean(axis=1)
        room_t = np.arange(round(S*.225))/S
        for i in range(2):
            h = rng.normal(size=len(room_t))*np.exp(-room_t*21)*np.minimum(1.,room_t/.029)
            h = signal.sosfilt(signal.butter(3,3900,fs=S,output='sos'),h)
            tail = signal.fftconvolve(source,h/np.linalg.norm(h))[:len(a)]
            a[:,i] += wet*.62*tail
        a = signal.sosfilt(signal.butter(2,72,fs=S,btype='highpass',output='sos'),a,axis=0)
        a[-1000:] *= np.linspace(1,0,1000)[:,None]**1.5
        a = .79*np.tanh(a*rms*1.56/np.sqrt(np.mean(a*a)))
        a *= min(.79/np.abs(a).max(),rms/np.sqrt(np.mean(a*a)))
        sf.write(out/(name+'.ogg'),a,S,format='OGG',subtype='VORBIS')
        decoded,rate=sf.read(out/(name+'.ogg'))
        peak=np.max(np.abs(decoded))
        energy=np.mean(decoded**2)**.5
        corr=np.corrcoef(decoded.T)[0,1]
        assert rate==S and decoded.shape==a.shape and peak<.91 and energy>.085 and .15<corr<.9998
        print(f'{name:9} {len(a)/S:.3f}s  peak {peak:.3f}  rms {energy:.3f}  channel corr {corr:.3f}')


# Split a rising crystal figure into complementary spectral bands.
c=Cue(.36)
c.mix(.000,tone(.19,384,883,.008,.054,.16,.39),.67,-.11)
c.mix(.009,tone(.206,585,1175,.019,.064),.31,.4)
c.mix(.018,tone(.225,219,293.66,.011,.092,.05),.54,.04)
c.mix(.026,air(.123,1550,5250,.031,.042),.09,-.45)
c.mix(.052,tone(.255,1760,1760,.006,.061,.07),.115,-.57)
c.write('prism',.138,.21)

# Warm, lifting D-minor sixth with a high ninth glint.
c=Cue(.79)
for i,f in enumerate([293.66,349.23,440,659.25]):
    c.mix(i*.089,tone(.5,f*.996,f,.023,.18,.08),[.53,.42,.43,.4][i],[-.1,.33,-.41,.17][i])
c.mix(.012,air(.33,470,1480,.118,.096),.075,.11)
c.mix(.278,tone(.44,1318.5,1318.5,.039,.125,.04),.12,-.36)
c.write('rescue',.155,.26)

# Three clipped carrier fragments fall away into filtered static.
c=Cue(.62)
for i,(at,f,d) in enumerate([(0,493.88,.117),(.13,369.99,.102),(.25,219.99,.26)]):
    c.mix(at,tone(d,f*1.03,f,.007,d*.83,.055,.41),.53,[.25,-.35,0][i])
    c.mix(at+.008,air(d,660,2350,.007,d*.67),.082,(-1)**i*.6)
c.mix(.26,tone(.29,220,131,.018,.128,.1,.22),.27,.17)
c.write('offline',.15,.11)

# A short detuned halo and a resonant lower answer for a tagged player.
c=Cue(.39)
for i,pan in enumerate([-.55,.55]):
    c.mix(.012*i,tone(.226,687+19*i,523+4*i,.006,.071,.18,.13),.31,pan)
c.mix(.007,tone(.25,239,174.61,.012,.09,.12,.15),.58,0)
c.mix(.102,tone(.18,390,349.23,.009,.064,.11),.28,.13)
c.mix(.014,air(.13,700,2600,.017,.04),.054,-.14)
c.write('shield',.15,.18)

# Faster and brighter than rescue: a two-step battery-ready confirmation.
c=Cue(.47)
c.mix(.000,tone(.195,660,659.25,.007,.08,.082),.39,-.24)
c.mix(.093,tone(.3,880,880,.009,.108,.09),.52,.31)
c.mix(.093,tone(.27,440,440,.01,.13,.04),.37,-.24)
c.mix(.11,tone(.19,1760,1760,.008,.072,.05),.13,-.38)
c.write('return',.143,.15)

# A quiet, rounded negative response with two asymmetric low notes.
c=Cue(.245)
c.mix(.0,tone(.088,260,232,.005,.044,.09,.23),.45,-.1)
c.mix(.084,tone(.114,201,174,.005,.053,.07,.27),.43,.13)
c.mix(.088,tone(.089,402,348,.004,.039,.06),.18,-.18)
c.write('empty',.143,.08)
