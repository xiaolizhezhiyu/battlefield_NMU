"""Offline procedural score for NMU / Dusk. No samples or network dependencies.
Run with Python 3, numpy, scipy and soundfile. All time values are seconds.
"""
from pathlib import Path
import numpy as np
from scipy import signal
import soundfile as sf
import math

out = Path(__file__).resolve().parents[1] / 'sound'
out.mkdir(exist_ok=True)
S = 32000
rng = np.random.default_rng(704042)
tau = np.pi * 2
beat = 60 / 102.4
bar = beat * 4
span = bar * 16  # exact 1,200,000-sample musical period


def ts(d):
    return np.arange(round(d * S)) / S


def sine(x):
    return np.sin(tau * x)


def freq(n):
    return 440 * (2 ** ((n - 69) / 12))


def rms(a):
    return np.mean(a * a) ** .5


def filt(a, lo, hi, order=2):
    return signal.sosfilt(signal.butter(order, [lo, hi], btype='bandpass', fs=S, output='sos'), a, axis=0)


def noise(d, lo, hi):
    a = filt(rng.standard_normal(round(S*d)), lo, hi)
    return a / max(1e-6, rms(a))


def env(t, attack, release):
    return np.sin(np.minimum(t / max(.0001, attack), 1) * np.pi / 2)**2 * np.sin(np.minimum((t[-1]-t) / max(.0001,release), 1) * np.pi / 2)**2


def bus(d):
    return np.zeros((round(d*S), 2))


def add(dest, mono, off, level=1., pan=0.):
    idx = round(off * S) % len(dest)
    if mono.ndim == 1:
        mono = mono[:, None] * np.sqrt([1 - pan, 1 + pan])
    n = min(len(mono), len(dest)-idx)
    dest[idx:idx+n] += level * mono[:n]
    if n < len(mono):
        dest[:len(mono)-n] += level * mono[n:]


def ambience(a, amount=.3, duration=2., loop=False):
    # IR with irregular early reflections, later diffuse and high-frequency damped.
    outbuf = a.copy()
    for ch in [0, 1]:
        t = ts(duration)
        ir = (noise(duration, 110, 2400) + .20 * noise(duration, 300, 6600) * np.exp(-7*t)) * np.exp(-6*t/duration) * np.clip((t-.014)/.032,0,1)
        ir /= np.sqrt(np.sum(ir*ir))
        ir *= .49
        for j in range(7):
            ir[round(S*(.018+.013*j+rng.uniform(0,.009)))] += rng.uniform(.15,.36) * (-1)**j
        source = .8*a[:,ch]+.2*a[:,1-ch]
        wet = signal.fftconvolve(source, ir)
        if loop:
            wet[:len(ir)-1] += wet[len(a):]
        outbuf[:,ch] += wet[:len(a)]*amount
    return outbuf


def write(name, a, target=.16, loop=False):
    a = filt(a, 29, 13900)
    if not loop:
        a[:128]*=np.linspace(0,1,128)[:,None]
        n = min(round(.055*S), len(a)//4)
        a[-n:]*=np.linspace(1,0,n)[:,None]
    else:
        # Give the filter a periodic state and remove any residual DC.
        a -= a.mean(axis=0)
        n = int(.018*S)
        a[:n] += np.linspace(1.,0.,n)[:,None]*(a[-1]-a[0])
    a *= target/max(1e-6,rms(a))
    a = .925 * np.tanh(1.08 * a)
    with sf.SoundFile(out/(name+'.ogg'), mode='w', samplerate=S, channels=2, format='OGG', subtype='VORBIS', compression_level=.55) as stream:
        for i in range(0,len(a),32768):
            stream.write(a[i:i+32768])
    print('%-12s %6.2f s %5.1f dB rms  %5.1f dB peak'%(name,len(a)/S,20*np.log10(rms(a)),20*np.log10(np.max(np.abs(a)))),flush=True)


def bowed(n,d,slow=False,low=False):
    t = ts(d)
    f = freq(n)*rng.uniform(.997,1.003)
    a = min(d*.31,.55 if slow else .045)
    vib = .0035*np.sin(tau*rng.uniform(4.45,5.35)*t)*np.minimum(1,t/.29)
    drift = rng.uniform(-.002,.002)*np.exp(-7*t)+.0009*sine(t*.81)
    phi = np.cumsum(f * (1.+vib+drift))/S
    z = np.zeros(len(t))
    for k in range(1,14 if low else 9):
        ff = f*k
        gain = (1.+.54*np.exp(-((ff-410)/140)**2) + .37*np.exp(-((ff-1370)/290)**2)) / (k**1.24)
        z += gain * sine(phi*k + rng.random() + .006*k*sine(t*rng.uniform(.61,1.55)))
    z += (.035+.05*np.exp(-18*t))*noise(d,370,2150)
    z *= env(t,a,min(d*.36,.78 if slow else .14))
    return z * (.93+.073*sine(.86*t+rng.random()))


def mallet(n,d):
    t = ts(d)
    f = freq(n)
    a = sum(g*sine(f*r*t)*np.exp(-t*dec) for r,g,dec in [(1.,.9,1.7),(1.998,.37,3.7),(3.021,.24,5.1),(4.071,.13,6.),(6.7,.056,12.)])
    a += noise(d,1300,4800)*np.exp(-80*t)*.23
    return a*env(t,.004,d*.35)


def drum(pitch=54,d=1.25):
    t=ts(d)
    phi=pitch*t+4.2*(1.-np.exp(-26.*t))
    a = sine(phi)*np.exp(-5.6*t)+.38*sine(1.565*phi)*np.exp(-9*t)+.22*sine(2.69*phi)*np.exp(-11*t)
    a += noise(d,74,340)*np.exp(-12*t)*.56+noise(d,1100,4100)*np.exp(-48*t)*.20
    return a*env(t,.002,.26)


def score():
    pad, pulse, lead, hits = (bus(span) for _ in range(4))
    # Sixteen bars. D minor with raised sixths, suspended landings and a final open fifth.
    harmony=[(38,45,53,64),(34,41,50,57),(41,48,57,64),(36,43,52,62),
             (31,38,50,58),(34,41,53,60),(38,45,52,65),(33,40,50,57)]
    tune=[(0,0,69),(0,2.75,72),(1,1.5,76),(2,.25,77),(2,3.25,74),(3,1.5,69),
          (4,.0,72),(4,1.75,69),(5,2.25,65),(6,0,67),(7,1.5,64),(8,.5,62),
          (9,2.5,65),(10,.0,72),(10,1.5,74),(11,2.25,77),(12,0,76),(12,2.75,72),
          (13,1.25,69),(14,.5,65),(14,3.,64),(15,1.75,57)]
    for j,chord in enumerate(harmony):
        off=j*bar*2
        for k,n in enumerate(chord):
            for v in range(2):
                add(pad,bowed(n,bar*2+1.3,True,k==0),off-.5+rng.uniform(-.12,.08),[.20,.105,.084,.047][k],(-1)**v*(.21+.13*k))
        t=ts(2*bar+.57)
        add(pad,sine(freq(chord[0]-12)*t)*env(t,1.,1.),off-.2,.24)
        for b in [0,1]:
            at=off+b*bar
            for i,p in enumerate([0,.75,1.5,2.,2.5,3.25,3.5]):
                note=chord[[0,1,0,0,2,1,0][i]]
                dur=beat*([.79,.47,.45,.66,.44,.32,.39][i])
                add(pulse,bowed(note,dur,False,True),at+p*beat+rng.uniform(-.012,.012),[.41,.18,.34,.28,.21,.12,.14][i],rng.uniform(-.36,.36))
            for i,q in enumerate([0,1.5,2.5,3.75] if b==1 else [0,1.75,3.]):
                if j==7 and b==1 and i>0:continue
                add(hits,drum([53,78,65,112][i]),at+q*beat,[1.12,.43,.63,.32][i],rng.uniform(-.18,.18))
            for k in range(8):
                t=ts(.19)
                a=noise(.19,2700,9700)*np.exp(-32*t)*env(t,.005,.062)
                add(hits,a,at+beat*k/2+rng.uniform(-.008,.008),rng.uniform(.025,.064),rng.uniform(-.84,.84))
        if j in (0,2,5,6):
            t=ts(2.6)
            add(hits,noise(2.6,180,4500)*env(t,1.54,1.06)*.115,off-1.54,.6,(-1)**j*.3)
    for b,frac,n in tune:
        a=mallet(n,2.7)
        for k in range(3):
            add(lead,a,bar*b+frac*beat+beat*.75*k,[.27,.091,.032][k],[-.19,.58,-.65][k])
    base=ambience(pad+.88*lead,.36,2.8,True)
    write("horizon",base,.151,True)
    write("relay",base*.73+ambience(pulse+.78*hits,.31,2.,True),.172,True)


def atmosphere():
    d=19.
    t=ts(d)
    a=bus(d)
    for j in range(2):
        wind=noise(d,65,360)*(.54+.13*sine(t*2/d)+.21*sine(t*5/d+j*.3))
        wind+=noise(d,510,2050)*(.135+.08*sine(t*3/d+j*.13)+.03*sine(t*7/d))
        wind+=noise(d,2800,5800)*(.033+.018*sine(t*7/d+j*.13))
        add(a,wind,0.,1.,[-.84,.84][j])
    write("wind",a,.13,True)
    d=3.68
    t=ts(d)
    a=bus(d)
    for j in range(2):
        s=noise(d,56,270)*.8+noise(d,370,1500)*.46+noise(d,1950,6500)*.11
        s*=env(t,2.31,1.28)*(.8+.17*sine(t*1.2+j*.11))
        s+=.29*sine(57*t+20*t*t)*env(t,2.6,1.07)
        add(a,s,0.,1.,[-.77,.77][j])
    add(a,drum(49),2.39,1.6)
    write("deploy",ambience(a,.27,1.4),.21)
    for i in range(4):
        d=.44
        t=ts(d)
        a=bus(d)
        step=drum(86+i*5,d)*np.exp(-17*t)
        step+=noise(d,120,980)*np.exp(-19*t)*env(t,.014,.15)*.6
        step+=noise(d,1800,4200)*np.exp(-24*t)*env(t,.011,.15)*.225
        add(a,step,.002,.89,(-1)**i*.14)
        add(a,noise(d,430,1700)*env(t,.017,.32)*np.exp(-22*t),.058,.29,(-1)**i*.18)
        write('step'+str(i),a,.133)
        if i>1:continue
        a=bus(.77)
        t=ts(.77)
        add(a,noise(.77,60,710)*env(t,.05,.72)+.5*noise(.77,1200,4700)*env(t,.084,.655),0.,.48)
        for k in range(47):
            tt=ts(.12)
            f=rng.uniform(210,1790)
            add(a,sine(f*tt*(1+tt*3))*env(tt,.005,.109)*np.exp(-28*tt),rng.uniform(0,.44),rng.uniform(.1,.53),rng.uniform(-.69,.69))
        write('water'+str(i),a,.14)


def stings():
    for k,seq in {'win':[50,57,62,65,69,76,77,81], 'lose':[50,57,65,64,60,57], 'claim':[69,76,81], 'click':[76,88], 'pulse':[50,62,69,74,81]}.items():
        long=k in ('win','lose')
        d=4.3 if long else {'click':.18,'pulse':1.2,'claim':1.35}[k]
        a=bus(d)
        if long:
            add(a,drum(54),0,.98)
            for j,n in enumerate(([38,45,53,62] if k=='win' else [34,41,50,57])):
                add(a,bowed(n,d-.3,True,True),.1,.22,(-1)**j*.32)
        for i,n in enumerate(seq):
            dur=2.22 if long else .74 if k!='click' else .095
            off=i*(.225 if long else .023 if k=='click' else .067)
            add(a,mallet(n,dur),off,.39,(-1)**i*.29)
        if k=='pulse':
            t=ts(d)
            add(a,sine(165*t+190*t**2)*env(t,.04,1.16),0,.19)
            add(a,noise(d,770,3600)*env(t,.07,1.13),0,.085)
        write(k,ambience(a,.42,min(d*.8,2.45)),.173)

if __name__=='__main__':
    atmosphere()
    stings()
    score()
